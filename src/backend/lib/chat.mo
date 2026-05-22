// Community chat domain logic
import CTypes "../types/chat";
import UTypes "../types/user";
import Common "../types/common";
import UserLib "../lib/user";
import Map "mo:core/Map";
import List "mo:core/List";
import Time "mo:core/Time";
import Int "mo:core/Int";

module {
  public type ChatMessage = CTypes.ChatMessage;
  public type ChatMessageView = CTypes.ChatMessageView;
  public type Error = Common.Error;

  // Per-user chat cooldown: 10 seconds between messages.
  // Key = Principal.toText(), value = last post timestamp (nanoseconds, Int from Time.now()).
  public let CHAT_COOLDOWN_NS : Int = 10_000_000_000; // 10 seconds in nanoseconds

  /// Post a new chat message. Caller must be authenticated and not suspended.
  /// Content must not exceed MAX_MESSAGE_LENGTH (500 chars).
  /// messageId is the pre-incremented ID to assign to the new message.
  /// chatCooldowns: stable Map<Text, Int> tracking last-post time per user (principal text → timestamp).
  public func postMessage(
    messages : List.List<ChatMessage>,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
    chatCooldowns : Map.Map<Text, Int>,
    caller : Common.UserId,
    content : Text,
    messageId : Nat,
  ) : Common.Result<ChatMessage, Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    // Must have a profile
    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?profile) {
        if (profile.isSuspended) return #err(#suspended);
      };
    };

    // Content must not be empty
    if (content.size() == 0) return #err(#invalidAmount);

    // Content max 500 chars
    if (content.size() > CTypes.MAX_MESSAGE_LENGTH) return #err(#messageTooLong);

    // Per-user rate limit: 1 message every 10 seconds
    let callerKey = caller.toText();
    let now = Time.now();
    switch (chatCooldowns.get(callerKey)) {
      case (?lastTime) {
        if (now - lastTime < CHAT_COOLDOWN_NS) {
          return #err(#chatTooFrequent);
        };
      };
      case null {};
    };
    // Record this post timestamp (update or insert)
    chatCooldowns.add(callerKey, now);

    let msg : ChatMessage = {
      id = messageId;
      authorId = caller;
      content = content;
      timestamp = Time.now();
    };
    messages.add(msg);
    #ok(msg);
  };

  /// Return paginated chat messages newest-first, enriched with author profiles.
  public func listMessages(
    messages : List.List<ChatMessage>,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
    offset : Nat,
    limit : Nat,
  ) : Common.Result<[ChatMessageView], Error> {
    // Clamp limit to 100
    let effectiveLimit = if (limit > 100) 100 else limit;

    // Collect all messages into array, sort newest first
    let arr = messages.toArray();
    let sorted = arr.sort(func(a : ChatMessage, b : ChatMessage) : { #less; #equal; #greater } {
      Int.compare(b.timestamp, a.timestamp)
    });

    // Slice with offset/limit
    let total = sorted.size();
    var views : [ChatMessageView] = [];
    var idx = 0;
    var count = 0;
    for (msg in sorted.values()) {
      if (idx >= offset and count < effectiveLimit) {
        switch (toView(msg, profiles)) {
          case (?v) {
            views := views.concat([v]);
            count += 1;
          };
          case null {};
        };
      };
      if (idx < total) { idx += 1 };
    };
    #ok(views);
  };

  /// Convert internal ChatMessage to shareable ChatMessageView. Returns null if author missing.
  public func toView(
    msg : ChatMessage,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  ) : ?ChatMessageView {
    switch (profiles.get(msg.authorId)) {
      case null null;
      case (?profile) {
        ?{
          id = msg.id;
          author = UserLib.toPublic(profile);
          content = msg.content;
          timestamp = msg.timestamp;
        };
      };
    };
  };
};
