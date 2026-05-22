// User API mixin — public-facing user management endpoints
import UTypes "../types/user";
import STypes "../types/submission";
import CTypes "../types/campaign";
import Common "../types/common";
import UserLib "../lib/user";
import Map "mo:core/Map";
import List "mo:core/List";
import Principal "mo:core/Principal";

mixin (
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  submissions : Map.Map<Common.SubmissionId, STypes.Submission>,
  campaigns : Map.Map<Common.CampaignId, CTypes.Campaign>,
  adminRef : { var principal : Principal },
) {

  public shared ({ caller }) func createProfile(params : UTypes.CreateProfileParams) : async Common.Result<UTypes.UserProfilePublic, Common.Error> {
    // First user to create a profile becomes admin — capture their principal
    let isFirstUser = profiles.isEmpty();
    let result = UserLib.createProfile(profiles, caller, params);
    // If this was the first user (now admin), update the adminRef so fees route correctly
    if (isFirstUser) {
      switch (result) {
        case (#ok(_)) { adminRef.principal := caller };
        case (#err(_)) {};
      };
    };
    result;
  };

  public shared ({ caller }) func updateProfile(params : UTypes.UpdateProfileParams) : async Common.Result<UTypes.UserProfilePublic, Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);
    // Suspension check — suspended users cannot update their profile
    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?p) { if (p.isSuspended) return #err(#suspended) };
    };
    UserLib.updateProfile(profiles, caller, params);
  };

  public query func getProfile(principal : Common.UserId) : async ?UTypes.UserProfilePublic {
    UserLib.getProfile(profiles, principal);
  };

  public shared query ({ caller }) func getMyProfile() : async ?UTypes.UserProfilePublic {
    UserLib.getProfile(profiles, caller);
  };

  public query func getUserStats(principal : Common.UserId) : async UTypes.UserStats {
    // Count creator stats by scanning submissions
    var totalSubs = 0;
    var approvedSubs = 0;
    var rejectedSubs = 0;
    var earnedE8s : Nat = 0;
    let participatedCampaigns = Map.empty<Common.CampaignId, Bool>();

    for ((_, sub) in submissions.entries()) {
      if (Principal.equal(sub.creatorId, principal)) {
        totalSubs += 1;
        participatedCampaigns.add(sub.campaignId, true);
        switch (sub.status) {
          case (#approved) {
            approvedSubs += 1;
            for (v in sub.videos.values()) {
              if (v.status == #approved) {
                earnedE8s += v.payoutE8s;
              };
            };
          };
          case (#partiallyApproved) {
            approvedSubs += 1;
            for (v in sub.videos.values()) {
              if (v.status == #approved) {
                earnedE8s += v.payoutE8s;
              };
            };
          };
          case (#rejected) { rejectedSubs += 1 };
          case (#pending) {};
        };
      };
    };

    // Count advertiser stats from campaigns
    var campaignsCreated = 0;
    var campaignsCompleted = 0;
    var budgetFundedE8s : Nat = 0;
    var totalPaidOutE8s : Nat = 0;

    for ((_, c) in campaigns.entries()) {
      if (Principal.equal(c.advertiserId, principal)) {
        campaignsCreated += 1;
        budgetFundedE8s += c.budgetE8s;
        totalPaidOutE8s += c.spentE8s;
        if (c.status == #closed) { campaignsCompleted += 1 };
      };
    };

    // Count submissions reviewed on advertiser's campaigns
    var submissionsReviewed = 0;
    var approvedByAdvertiser = 0;

    for ((_, sub) in submissions.entries()) {
      let isMyCampaign = switch (campaigns.get(sub.campaignId)) {
        case (?c) Principal.equal(c.advertiserId, principal);
        case null false;
      };
      if (isMyCampaign) {
        switch (sub.status) {
          case (#approved) {
            submissionsReviewed += 1;
            approvedByAdvertiser += 1;
          };
          case (#partiallyApproved) {
            submissionsReviewed += 1;
            approvedByAdvertiser += 1;
          };
          case (#rejected) {
            submissionsReviewed += 1;
          };
          case (#pending) {};
        };
      };
    };

    UserLib.computeStats(
      principal,
      { approved = approvedSubs; rejected = rejectedSubs; total = totalSubs },
      {
        created = campaignsCreated;
        participated = participatedCampaigns.size();
        completed = campaignsCompleted;
        reviewed = submissionsReviewed;
        approvedAsAdvertiser = approvedByAdvertiser;
      },
      { earned = earnedE8s; budgetFunded = budgetFundedE8s; paidOut = totalPaidOutE8s },
    );
  };

  // Returns top creators sorted descending by total earned. Excludes suspended users.
  // offset/limit enables pagination (first call: offset=0 limit=10, Load More: offset=10 limit=10).
  public query func getTopCreators(offset : Nat, limit : Nat) : async [UTypes.LeaderboardEntry] {
    // Accumulate earned per creator principal
    let earnedMap = Map.empty<Common.UserId, Nat>();
    for ((_, sub) in submissions.entries()) {
      let isApproved = sub.status == #approved or sub.status == #partiallyApproved;
      if (isApproved) {
        var subEarned : Nat = 0;
        for (v in sub.videos.values()) {
          if (v.status == #approved) { subEarned += v.payoutE8s };
        };
        if (subEarned > 0) {
          let prev = switch (earnedMap.get(sub.creatorId)) { case (?n) n; case null 0 };
          earnedMap.add(sub.creatorId, prev + subEarned);
        };
      };
    };

    // Build entries (only users with a profile, not suspended)
    let entries = List.empty<UTypes.LeaderboardEntry>();
    for ((userId, earned) in earnedMap.entries()) {
      switch (profiles.get(userId)) {
        case (?p) {
          if (not p.isSuspended) {
            entries.add({
              userId = userId.toText();
              username = p.username;
              avatarUrl = p.avatarUrl;
              totalEarnedE8s = earned;
              totalSpentE8s = 0;
            });
          };
        };
        case null {};
      };
    };

    // Sort descending by totalEarnedE8s
    let sorted = entries.sort(func(a : UTypes.LeaderboardEntry, b : UTypes.LeaderboardEntry) : { #less; #equal; #greater } {
      if (a.totalEarnedE8s > b.totalEarnedE8s) #less
      else if (a.totalEarnedE8s < b.totalEarnedE8s) #greater
      else #equal
    });

    // Apply pagination
    let total = sorted.size();
    if (offset >= total) return [];
    let endIdx : Int = if (offset + limit > total) total else offset + limit;
    sorted.sliceToArray(offset, endIdx);
  };

  // Returns top advertisers sorted descending by total spent. Excludes suspended users.
  public query func getTopAdvertisers(offset : Nat, limit : Nat) : async [UTypes.LeaderboardEntry] {
    // Accumulate spent per advertiser principal
    let spentMap = Map.empty<Common.UserId, Nat>();
    for ((_, c) in campaigns.entries()) {
      if (c.spentE8s > 0) {
        let prev = switch (spentMap.get(c.advertiserId)) { case (?n) n; case null 0 };
        spentMap.add(c.advertiserId, prev + c.spentE8s);
      };
    };

    // Build entries (only users with a profile, not suspended)
    let entries = List.empty<UTypes.LeaderboardEntry>();
    for ((userId, spent) in spentMap.entries()) {
      switch (profiles.get(userId)) {
        case (?p) {
          if (not p.isSuspended) {
            entries.add({
              userId = userId.toText();
              username = p.username;
              avatarUrl = p.avatarUrl;
              totalEarnedE8s = 0;
              totalSpentE8s = spent;
            });
          };
        };
        case null {};
      };
    };

    // Sort descending by totalSpentE8s
    let sorted = entries.sort(func(a : UTypes.LeaderboardEntry, b : UTypes.LeaderboardEntry) : { #less; #equal; #greater } {
      if (a.totalSpentE8s > b.totalSpentE8s) #less
      else if (a.totalSpentE8s < b.totalSpentE8s) #greater
      else #equal
    });

    // Apply pagination
    let total = sorted.size();
    if (offset >= total) return [];
    let endIdx : Int = if (offset + limit > total) total else offset + limit;
    sorted.sliceToArray(offset, endIdx);
  };
};
