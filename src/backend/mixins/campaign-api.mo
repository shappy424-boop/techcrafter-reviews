// Campaign API mixin — public-facing campaign management endpoints
import CTypes "../types/campaign";
import STypes "../types/submission";
import WTypes "../types/wallet";
import UTypes "../types/user";
import Common "../types/common";
import CampaignLib "../lib/campaign";
import WalletLib "../lib/wallet";
import Map "mo:core/Map";
import Principal "mo:core/Principal";
import Time "mo:core/Time";
import Nat64 "mo:core/Nat64";

mixin (
  campaigns : Map.Map<Common.CampaignId, CTypes.Campaign>,
  submissions : Map.Map<Common.SubmissionId, STypes.Submission>,
  wallets : Map.Map<Common.UserId, WTypes.WalletRecord>,
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  adminRef : { var principal : Principal },
  canisterId : Principal,
  memoCounter : { var value : Nat64 },
  totalPlatformFeesCollectedE8s : { var value : Nat },
) {

  /// Build a presence map of campaignIds that have at least one submission.
  /// Used to gate CPM updates after submissions arrive.
  func campaignHasSubmissions() : Map.Map<Common.CampaignId, Bool> {
    let result = Map.empty<Common.CampaignId, Bool>();
    for ((_, sub) in submissions.entries()) {
      result.add(sub.campaignId, true);
    };
    result;
  };

  /// Check if the caller is suspended.
  func isCallerSuspended(caller : Principal) : Bool {
    switch (profiles.get(caller)) {
      case (?p) p.isSuspended;
      case null false;
    };
  };

  /// Check if the caller has admin privileges.
  func isCampaignCallerAdmin(caller : Principal) : Bool {
    switch (profiles.get(caller)) {
      case (?p) p.isAdmin;
      case null false;
    };
  };

  public shared ({ caller }) func createCampaign(params : CTypes.CreateCampaignParams) : async Common.Result<CTypes.CampaignPublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);
    if (isCallerSuspended(caller)) return #err(#suspended);

    // Caller must have a profile
    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    // Validate free-text field lengths before any business logic
    switch (CampaignLib.validateCampaignFields(params)) {
      case (#err(e)) return #err(e);
      case (#ok(())) {};
    };

    let callerIsAdmin = isCampaignCallerAdmin(caller);

    // Get or create wallet
    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);

    // Compute fee (waived for admin)
    let feeE8s : Nat = if (callerIsAdmin) 0 else (params.budgetE8s / 100) * 3 + (params.budgetE8s % 100) * 3 / 100;

    // Attempt campaign creation
    let result = CampaignLib.createCampaignWithFee(
      campaigns,
      wallet.availableE8s,
      caller,
      params,
      feeE8s,
    );

    switch (result) {
      case (#err(e)) #err(e);
      case (#ok(cr)) {
        // Deduct budget + fee from caller wallet
        let totalDebit = params.budgetE8s + cr.adminCreditE8s;
        wallet.availableE8s -= totalDebit;
        // Budget goes into escrow
        wallet.escrowedE8s += params.budgetE8s;

        // Credit fee immediately to admin wallet (if non-zero)
        if (cr.adminCreditE8s > 0) {
          let adminWallet = WalletLib.getOrCreateWallet(wallets, adminRef.principal, canisterId, memoCounter);
          adminWallet.availableE8s += cr.adminCreditE8s;
          adminWallet.totalEarnedE8s += cr.adminCreditE8s;
          // Accumulate into platform fees total
          totalPlatformFeesCollectedE8s.value += cr.adminCreditE8s;
        };

        #ok(cr.pub);
      };
    };
  };

  public shared ({ caller }) func updateCampaign(id : Common.CampaignId, params : CTypes.UpdateCampaignParams) : async Common.Result<CTypes.CampaignPublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);
    if (isCallerSuspended(caller)) return #err(#suspended);

    let presenceMap = campaignHasSubmissions();
    CampaignLib.updateCampaign(campaigns, presenceMap, caller, id, params);
  };

  public shared query ({ caller }) func getCampaign(id : Common.CampaignId) : async ?CTypes.CampaignPublic {
    let callerOpt : ?Common.UserId = if (caller.isAnonymous()) null else ?caller;
    CampaignLib.getCampaign(campaigns, id, callerOpt);
  };

  public shared query ({ caller }) func listActiveCampaigns(offset : Nat, limit : Nat) : async [CTypes.CampaignPublic] {
    let isAuthenticated = not caller.isAnonymous();
    let callerOpt : ?Common.UserId = if (isAuthenticated) ?caller else null;
    CampaignLib.listActiveCampaigns(campaigns, offset, limit, isAuthenticated, callerOpt);
  };

  public shared query ({ caller }) func listMyCampaigns() : async [CTypes.CampaignPublic] {
    if (caller.isAnonymous()) return [];
    CampaignLib.listMyCampaigns(campaigns, caller);
  };

  public shared ({ caller }) func topUpCampaign(campaignId : Common.CampaignId, topUpAmount : Nat) : async Common.Result<CTypes.CampaignPublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);
    if (isCallerSuspended(caller)) return #err(#suspended);

    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    let callerIsAdmin = isCampaignCallerAdmin(caller);
    let feeE8s : Nat = if (callerIsAdmin) 0 else (topUpAmount / 100) * 3 + (topUpAmount % 100) * 3 / 100;
    let totalNeeded = topUpAmount + feeE8s;

    if (wallet.availableE8s < totalNeeded) return #err(#insufficientBalance);

    let result = CampaignLib.topUpCampaign(campaigns, caller, campaignId, topUpAmount, wallet.availableE8s);
    switch (result) {
      case (#err(e)) #err(e);
      case (#ok(tr)) {
        // Deduct from wallet
        wallet.availableE8s -= (topUpAmount + tr.adminCreditE8s);
        wallet.escrowedE8s += topUpAmount;

        // Credit fee to admin wallet
        if (tr.adminCreditE8s > 0) {
          let adminWallet = WalletLib.getOrCreateWallet(wallets, adminRef.principal, canisterId, memoCounter);
          adminWallet.availableE8s += tr.adminCreditE8s;
          adminWallet.totalEarnedE8s += tr.adminCreditE8s;
          // Accumulate into platform fees total
          totalPlatformFeesCollectedE8s.value += tr.adminCreditE8s;
        };

        #ok(tr.pub);
      };
    };
  };

  public shared ({ caller }) func closeCampaign(campaignId : Common.CampaignId) : async Common.Result<CTypes.CampaignPublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);
    if (isCallerSuspended(caller)) return #err(#suspended);

    // Check if campaign has pending submissions
    var hasPending = false;
    for ((_, sub) in submissions.entries()) {
      if (sub.campaignId == campaignId and sub.status == #pending) {
        hasPending := true;
      };
    };

    // Snapshot the current campaign escrow before calling lib (it mutates status)
    let escrowBefore : Nat = switch (campaigns.get(campaignId)) {
      case (?c) c.escrowE8s;
      case null 0;
    };

    let result = CampaignLib.closeCampaign(campaigns, caller, campaignId, hasPending);
    switch (result) {
      case (#err(e)) #err(e);
      case (#ok(pub)) {
        // Return remaining escrow to advertiser's wallet only when fully closed
        if (pub.status == #closed and escrowBefore > 0) {
          let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
          wallet.availableE8s += escrowBefore;
          if (wallet.escrowedE8s >= escrowBefore) {
            wallet.escrowedE8s -= escrowBefore;
          } else {
            wallet.escrowedE8s := 0;
          };
        };
        #ok(pub);
      };
    };
  };
};
