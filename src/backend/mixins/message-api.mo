// Private messaging API mixin — direct messages between users
import MTypes "../types/message";
import UTypes "../types/user";
import WTypes "../types/wallet";
import STypes "../types/submission";
import CTypes "../types/campaign";
import Common "../types/common";
import WalletLib "../lib/wallet";
import Map "mo:core/Map";
import List "mo:core/List";
import Set "mo:core/Set";
import Time "mo:core/Time";
import Principal "mo:core/Principal";
import Order "mo:core/Order";
import Nat64 "mo:core/Nat64";

mixin (
  messages : List.List<MTypes.Message>,
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  nextMessageId : { var value : Nat },
  wallets : Map.Map<Common.UserId, WTypes.WalletRecord>,
  messagePrices : Map.Map<Common.UserId, Nat>,
  submissions : Map.Map<Common.SubmissionId, STypes.Submission>,
  campaigns : Map.Map<Common.CampaignId, CTypes.Campaign>,
  adminRef : { var principal : Principal },
  canisterId : Principal,
  memoCounter : { var value : Nat64 },
) {

  // Rate limiting: track last send timestamp per (sender, recipient) pair
  // Key is "senderPrincipal:recipientPrincipal" text composite key
  let lastMessageTime = Map.empty<Text, Int>();

  // Minimum gap between messages from same sender to same recipient (2 seconds)
  let MIN_MESSAGE_INTERVAL_NS : Int = 2_000_000_000;

  // Fee constants (local to this mixin — different names to avoid collision with message-pricing-api)
  let MSG_DEFAULT_PRICE_E8S : Nat = 10_000_000; // $0.10 in e8s
  let MSG_PLATFORM_PCT : Nat = 3;
  let MSG_RECIPIENT_PCT : Nat = 97;

  // Helper: composite rate-limit key
  func rateLimitKey(sender : Common.UserId, recipient : Common.UserId) : Text {
    sender.toText() # ":" # recipient.toText();
  };

  // Helper: resolve profile or return null
  func requireProfile(userId : Common.UserId) : ?UTypes.UserProfile {
    profiles.get(userId);
  };

  // Helper: get the fee to message a recipient (their configured price or default)
  func getRecipientPrice(recipientId : Common.UserId) : Nat {
    switch (messagePrices.get(recipientId)) {
      case (?price) price;
      case null MSG_DEFAULT_PRICE_E8S;
    };
  };

  // Helper: check if the sender is an advertiser who has an open (pending/partiallyApproved)
  // submission FROM the given creator on any campaign the advertiser owns.
  func isAdvertiserWithPendingSubmission(advertiserId : Common.UserId, creatorId : Common.UserId) : Bool {
    for ((_, sub) in submissions.entries()) {
      if (Principal.equal(sub.creatorId, creatorId) and (sub.status == #pending or sub.status == #partiallyApproved)) {
        // Check if this campaign belongs to the advertiser
        switch (campaigns.get(sub.campaignId)) {
          case (?campaign) {
            if (Principal.equal(campaign.advertiserId, advertiserId)) return true;
          };
          case null {};
        };
      };
    };
    false;
  };

  // Helper: check if the sender is fee-exempt for messaging this recipient
  func isFeeExempt(sender : Common.UserId, recipient : Common.UserId) : Bool {
    // Admin sends free
    if (Principal.equal(sender, adminRef.principal)) return true;
    // Advertiser with pending submission from recipient (creator) sends free
    if (isAdvertiserWithPendingSubmission(sender, recipient)) return true;
    false;
  };

  // Helper: build a UserProfilePublic from a UserProfile
  func toPublicProfile(p : UTypes.UserProfile) : UTypes.UserProfilePublic {
    {
      principal = p.principal;
      username = p.username;
      avatarUrl = p.avatarUrl;
      headline = p.headline;
      bio = p.bio;
      connectedAccounts = p.connectedAccounts;
      createdAt = p.createdAt;
      isAdmin = p.isAdmin;
      isSuspended = p.isSuspended;
      suspensionReason = p.suspensionReason;
      messagePricingE8s = p.messagePricingE8s;
    };
  };

  // Helper: build a MessageView from a Message (both sender/recipient must exist)
  func buildView(msg : MTypes.Message) : ?MTypes.MessageView {
    let senderProfile = switch (profiles.get(msg.senderId)) {
      case (?p) p;
      case null return null;
    };
    let recipientProfile = switch (profiles.get(msg.recipientId)) {
      case (?p) p;
      case null return null;
    };
    ?{
      id = msg.id;
      sender = toPublicProfile(senderProfile);
      recipient = toPublicProfile(recipientProfile);
      content = msg.content;
      timestamp = msg.timestamp;
      isRead = msg.isRead;
      messageFeeE8s = msg.messageFeeE8s;
    };
  };

  /// Send a private message to another user.
  /// Fee logic:
  ///   - Admin sends free
  ///   - Advertiser with pending submission from recipient sends free
  ///   - Otherwise: caller pays recipient's configured fee (default $0.10)
  ///     97% goes to recipient, 3% goes to admin wallet
  /// Returns the MessageView of the sent message.
  public shared ({ caller }) func sendMessage(params : MTypes.SendMessageParams) : async Common.Result<MTypes.MessageView, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    // Caller must have a profile
    let _callerProfile = switch (requireProfile(caller)) {
      case null return #err(#userNotFound);
      case (?p) p;
    };

    // Suspended callers cannot send messages
    if (_callerProfile.isSuspended) return #err(#suspended);

    // Recipient must have a profile
    switch (requireProfile(params.recipientId)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    // Validate content
    if (params.content.size() == 0) return #err(#invalidAmount);
    if (params.content.size() > MTypes.MAX_MESSAGE_LENGTH) return #err(#messageTooLong);

    // Rate limit: enforce minimum 2-second gap per (sender, recipient) pair
    let key = rateLimitKey(caller, params.recipientId);
    let now = Time.now();
    switch (lastMessageTime.get(key)) {
      case (?lastTime) {
        if (now - lastTime < MIN_MESSAGE_INTERVAL_NS) return #err(#messageTooFrequent);
      };
      case null {};
    };
    lastMessageTime.add(key, now);

    // Fee logic
    let feeE8s : Nat = if (isFeeExempt(caller, params.recipientId)) {
      0; // free message
    } else {
      getRecipientPrice(params.recipientId);
    };

    if (feeE8s > 0) {
      // Check caller has enough balance
      let callerWallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
      if (callerWallet.availableE8s < feeE8s) return #err(#insufficientBalanceForMessage);

      // Deduct fee from sender
      callerWallet.availableE8s -= feeE8s;

      // Split fee: 97% to recipient, 3% to platform
      let recipientShare = (feeE8s * MSG_RECIPIENT_PCT) / 100;
      let platformShare = (feeE8s * MSG_PLATFORM_PCT) / 100;

      let recipientWallet = WalletLib.getOrCreateWallet(wallets, params.recipientId, canisterId, memoCounter);
      recipientWallet.availableE8s += recipientShare;
      recipientWallet.totalEarnedE8s += recipientShare;

      // 3% to admin wallet
      let adminWallet = WalletLib.getOrCreateWallet(wallets, adminRef.principal, canisterId, memoCounter);
      adminWallet.availableE8s += platformShare;
      adminWallet.totalEarnedE8s += platformShare;
    };

    let msgId = nextMessageId.value;
    nextMessageId.value += 1;

    let msg : MTypes.Message = {
      id = msgId;
      senderId = caller;
      recipientId = params.recipientId;
      content = params.content;
      timestamp = Time.now();
      var isRead = false;
      messageFeeE8s = feeE8s;
    };
    messages.add(msg);

    switch (buildView(msg)) {
      case null #err(#userNotFound);
      case (?view) #ok(view);
    };
  };

  /// Retrieve paginated messages in a conversation with a specific partner.
  /// Returns messages sorted ascending by timestamp (oldest first), with offset/limit pagination.
  /// Also marks messages sent to caller as read.
  public shared ({ caller }) func getConversation(partnerId : Common.UserId, offset : Nat, limit : Nat) : async Common.Result<[MTypes.MessageView], Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    switch (requireProfile(caller)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    // Collect all messages between caller and partner, mark as read for caller as recipient
    // First pass: gather matching messages (in insertion order = ascending timestamp)
    let matching = List.empty<MTypes.Message>();
    messages.forEach(func(msg : MTypes.Message) {
      let isBetween =
        (Principal.equal(msg.senderId, caller) and Principal.equal(msg.recipientId, partnerId)) or
        (Principal.equal(msg.senderId, partnerId) and Principal.equal(msg.recipientId, caller));
      if (isBetween) {
        // Mark as read if caller is recipient
        if (Principal.equal(msg.recipientId, caller) and not msg.isRead) {
          msg.isRead := true;
        };
        matching.add(msg);
      };
    });

    // Apply offset/limit
    let fromIdx : Int = offset;
    let toIdx : Int = offset + limit;
    let paged = matching.range(fromIdx, toIdx);

    // Build views
    let views = List.empty<MTypes.MessageView>();
    paged.forEach(func(msg : MTypes.Message) {
      switch (buildView(msg)) {
        case (?v) views.add(v);
        case null {};
      };
    });

    #ok(views.toArray());
  };

  /// List all conversation summaries for the caller, one per unique partner.
  /// Sorted by last message timestamp descending (most recent first).
  public shared ({ caller }) func listConversations() : async Common.Result<[MTypes.ConversationSummary], Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    switch (requireProfile(caller)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    // Build a set of unique partner principals
    let partnerSet = Set.empty<Common.UserId>();
    messages.forEach(func(msg : MTypes.Message) {
      if (Principal.equal(msg.senderId, caller)) {
        partnerSet.add(msg.recipientId);
      } else if (Principal.equal(msg.recipientId, caller)) {
        partnerSet.add(msg.senderId);
      };
    });

    // For each partner, find last message and unread count
    let summaries = List.empty<MTypes.ConversationSummary>();
    partnerSet.forEach(func(partnerId : Common.UserId) {
      var lastMsg : ?MTypes.Message = null;
      var unread : Nat = 0;

      messages.forEach(func(msg : MTypes.Message) {
        let isBetween =
          (Principal.equal(msg.senderId, caller) and Principal.equal(msg.recipientId, partnerId)) or
          (Principal.equal(msg.senderId, partnerId) and Principal.equal(msg.recipientId, caller));
        if (isBetween) {
          // Track unread: messages where caller is recipient and not yet read
          if (Principal.equal(msg.recipientId, caller) and not msg.isRead) {
            unread += 1;
          };
          // Track latest message
          switch (lastMsg) {
            case null { lastMsg := ?msg };
            case (?existing) {
              if (msg.timestamp > existing.timestamp) {
                lastMsg := ?msg;
              };
            };
          };
        };
      });

      let partnerProfileOpt = profiles.get(partnerId);
      switch (partnerProfileOpt) {
        case null {};
        case (?partnerProfile) {
          let lastMessageView : ?MTypes.MessageView = switch (lastMsg) {
            case null null;
            case (?m) buildView(m);
          };
          summaries.add({
            partnerId;
            partnerProfile = toPublicProfile(partnerProfile);
            lastMessage = lastMessageView;
            unreadCount = unread;
          });
        };
      };
    });

    // Sort by last message timestamp descending
    let sorted = summaries.sort(func(a : MTypes.ConversationSummary, b : MTypes.ConversationSummary) : Order.Order {
      let tsA : Int = switch (a.lastMessage) { case (?m) m.timestamp; case null 0 };
      let tsB : Int = switch (b.lastMessage) { case (?m) m.timestamp; case null 0 };
      if (tsA > tsB) #less      // #less = a comes first (descending)
      else if (tsA < tsB) #greater
      else #equal;
    });

    #ok(sorted.toArray());
  };

  /// Return the total count of unread messages for the caller.
  public shared query ({ caller }) func getUnreadCount() : async Common.Result<Nat, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    switch (requireProfile(caller)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    var count : Nat = 0;
    messages.forEach(func(msg : MTypes.Message) {
      if (Principal.equal(msg.recipientId, caller) and not msg.isRead) {
        count += 1;
      };
    });
    #ok(count);
  };

  /// Mark all messages in a conversation with the given partner as read.
  public shared ({ caller }) func markConversationRead(partnerId : Common.UserId) : async Common.Result<(), Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    switch (requireProfile(caller)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    messages.forEach(func(msg : MTypes.Message) {
      if (Principal.equal(msg.senderId, partnerId) and Principal.equal(msg.recipientId, caller) and not msg.isRead) {
        msg.isRead := true;
      };
    });
    #ok(());
  };
};
