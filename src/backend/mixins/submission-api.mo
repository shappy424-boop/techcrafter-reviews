// Submission API mixin — public-facing submission management endpoints
import STypes "../types/submission";
import CTypes "../types/campaign";
import WTypes "../types/wallet";
import UTypes "../types/user";
import Common "../types/common";
import SubmissionLib "../lib/submission";
import WalletLib "../lib/wallet";
import Map "mo:core/Map";
import Set "mo:core/Set";
import Principal "mo:core/Principal";
import Nat64 "mo:core/Nat64";

mixin (
  submissions : Map.Map<Common.SubmissionId, STypes.Submission>,
  campaigns : Map.Map<Common.CampaignId, CTypes.Campaign>,
  wallets : Map.Map<Common.UserId, WTypes.WalletRecord>,
  usedVideoUrls : Map.Map<Common.CampaignId, Set.Set<Text>>,
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  adminRef : { var principal : Principal },
  canisterId : Principal,
  memoCounter : { var value : Nat64 },
  totalPlatformFeesCollectedE8s : { var value : Nat },
) {

  public shared ({ caller }) func submitBatch(
    campaignId : Common.CampaignId,
    videos : [STypes.SubmitVideoInput],
  ) : async Common.Result<STypes.SubmissionPublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    // Suspension check — suspended users cannot submit
    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?p) { if (p.isSuspended) return #err(#suspended) };
    };

    let campaign = switch (campaigns.get(campaignId)) {
      case (?c) c;
      case null return #err(#campaignNotFound);
    };
    SubmissionLib.submitBatch(submissions, usedVideoUrls, campaign, caller, videos);
  };

  public shared ({ caller }) func reviewSubmission(
    submissionId : Common.SubmissionId,
    videoDecisions : [STypes.VideoDecision],
  ) : async Common.Result<STypes.SubmissionPublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    // Suspension check — suspended users cannot review submissions
    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?p) { if (p.isSuspended) return #err(#suspended) };
    };

    let submission = switch (submissions.get(submissionId)) {
      case (?s) s;
      case null return #err(#submissionNotFound);
    };

    let campaign = switch (campaigns.get(submission.campaignId)) {
      case (?c) c;
      case null return #err(#campaignNotFound);
    };

    // Call lib — returns payout split (82% creator / 18% platform)
    let result = SubmissionLib.reviewSubmission(
      submissions,
      submissionId,
      caller,
      campaign.advertiserId,
      campaign.escrowE8s,
      campaign,
      videoDecisions,
    );

    switch (result) {
      case (#err(e)) #err(e);
      case (#ok({ submission = sub; payoutSplit })) {
        let grossE8s = payoutSplit.totalEscrowDebitE8s;
        let creatorPayoutE8s = payoutSplit.creatorPayoutE8s;
        let platformFeeE8s = payoutSplit.platformFeeE8s;

        if (grossE8s > 0) {
          // Deduct full gross from campaign escrow (budget covers gross amount)
          campaign.escrowE8s -= grossE8s;
          campaign.spentE8s += grossE8s;

          // Reduce advertiser's escrowed wallet balance by gross amount
          switch (wallets.get(campaign.advertiserId)) {
            case (?advertiserWallet) {
              if (advertiserWallet.escrowedE8s >= grossE8s) {
                advertiserWallet.escrowedE8s -= grossE8s;
              } else {
                advertiserWallet.escrowedE8s := 0;
              };
            };
            case null {};
          };

          // Credit 82% to creator wallet
          if (creatorPayoutE8s > 0) {
            let creatorWallet = WalletLib.getOrCreateWallet(wallets, submission.creatorId, canisterId, memoCounter);
            creatorWallet.availableE8s += creatorPayoutE8s;
            creatorWallet.totalEarnedE8s += creatorPayoutE8s;
          };

          // Credit 18% to admin wallet individually
          if (platformFeeE8s > 0) {
            let adminWallet = WalletLib.getOrCreateWallet(wallets, adminRef.principal, canisterId, memoCounter);
            adminWallet.availableE8s += platformFeeE8s;
            adminWallet.totalEarnedE8s += platformFeeE8s;
            // Accumulate into platform fees total
            totalPlatformFeesCollectedE8s.value += platformFeeE8s;
          };
        };

        #ok(sub);
      };
    };
  };

  public shared query ({ caller }) func getSubmission(
    id : Common.SubmissionId,
  ) : async ?STypes.SubmissionPublic {
    SubmissionLib.getSubmission(submissions, id, caller, campaigns);
  };

  public shared query ({ caller }) func listCampaignSubmissions(
    campaignId : Common.CampaignId,
  ) : async [STypes.SubmissionPublic] {
    // Only the campaign advertiser may list submissions
    let campaign = switch (campaigns.get(campaignId)) {
      case (?c) c;
      case null return [];
    };
    if (not Principal.equal(caller, campaign.advertiserId)) return [];
    SubmissionLib.listCampaignSubmissions(submissions, campaignId);
  };

  public shared query ({ caller }) func listMySubmissions() : async [STypes.SubmissionPublic] {
    if (caller.isAnonymous()) return [];
    SubmissionLib.listMySubmissions(submissions, caller);
  };

  /// Returns the count of pending (unreviewed) submissions for a campaign.
  /// Accessible to any authenticated user so they can see if others have already submitted.
  public shared query ({ caller }) func getPendingSubmissionCount(
    campaignId : Common.CampaignId,
  ) : async Nat {
    if (caller.isAnonymous()) return 0;
    SubmissionLib.getPendingSubmissionCount(submissions, campaignId);
  };
};
