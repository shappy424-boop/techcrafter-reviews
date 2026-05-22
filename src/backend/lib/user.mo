// User domain logic
import Types "../types/user";
import Common "../types/common";
import Map "mo:core/Map";
import Time "mo:core/Time";
import Principal "mo:core/Principal";
import Float "mo:core/Float";

module {
  public type UserProfile = Types.UserProfile;
  public type UserProfilePublic = Types.UserProfilePublic;
  public type UserStats = Types.UserStats;
  public type CreateProfileParams = Types.CreateProfileParams;
  public type UpdateProfileParams = Types.UpdateProfileParams;
  public type Error = Common.Error;

  let MAX_ACCOUNTS_PER_PLATFORM = 5;

  public func createProfile(
    profiles : Map.Map<Common.UserId, UserProfile>,
    caller : Common.UserId,
    params : CreateProfileParams,
  ) : Common.Result<UserProfilePublic, Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    // Block duplicate username (case-insensitive check)
    let lowerUsername = params.username.toLower();
    var duplicate = false;
    for ((_, p) in profiles.entries()) {
      if (p.username.toLower() == lowerUsername) { duplicate := true };
    };
    if (duplicate) return #err(#alreadyExists);

    // Already has profile?
    if (profiles.containsKey(caller)) return #err(#alreadyExists);

    // Validate connected accounts: max 5 per platform
    if (not validateConnectedAccounts(params.connectedAccounts)) {
      return #err(#invalidAmount);
    };

    // First user becomes admin if no profiles exist
    let isAdmin = profiles.isEmpty();

    let profile : UserProfile = {
      principal = caller;
      var username = params.username;
      var avatarUrl = params.avatarUrl;
      var headline = params.headline;
      var bio = params.bio;
      var connectedAccounts = params.connectedAccounts;
      createdAt = Time.now();
      var isAdmin = isAdmin;
      var isSuspended = false;
      var suspensionReason = null;
      var messagePricingE8s = 10_000_000; // default $0.10 per message
    };

    profiles.add(caller, profile);
    #ok(toPublic(profile));
  };

  public func updateProfile(
    profiles : Map.Map<Common.UserId, UserProfile>,
    caller : Common.UserId,
    params : UpdateProfileParams,
  ) : Common.Result<UserProfilePublic, Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    switch (profiles.get(caller)) {
      case null { #err(#userNotFound) };
      case (?profile) {
        // Check new username uniqueness if provided
        switch (params.username) {
          case (?newName) {
            let lowerNew = newName.toLower();
            var conflict = false;
            for ((pid, p) in profiles.entries()) {
              if (not Principal.equal(pid, caller) and p.username.toLower() == lowerNew) {
                conflict := true;
              };
            };
            if (conflict) return #err(#alreadyExists);
            profile.username := newName;
          };
          case null {};
        };

        switch (params.avatarUrl) {
          case (?url) { profile.avatarUrl := ?url };
          case null {};
        };
        switch (params.headline) {
          case (?h) { profile.headline := h };
          case null {};
        };
        switch (params.bio) {
          case (?b) { profile.bio := b };
          case null {};
        };
        switch (params.connectedAccounts) {
          case (?accounts) {
            if (not validateConnectedAccounts(accounts)) return #err(#invalidAmount);
            profile.connectedAccounts := accounts;
          };
          case null {};
        };

        #ok(toPublic(profile));
      };
    };
  };

  public func getProfile(
    profiles : Map.Map<Common.UserId, UserProfile>,
    principal : Common.UserId,
  ) : ?UserProfilePublic {
    switch (profiles.get(principal)) {
      case null null;
      case (?p) ?toPublic(p);
    };
  };

  public func toPublic(profile : UserProfile) : UserProfilePublic {
    {
      principal = profile.principal;
      username = profile.username;
      avatarUrl = profile.avatarUrl;
      headline = profile.headline;
      bio = profile.bio;
      connectedAccounts = profile.connectedAccounts;
      createdAt = profile.createdAt;
      isAdmin = profile.isAdmin;
      isSuspended = profile.isSuspended;
      suspensionReason = profile.suspensionReason;
      messagePricingE8s = profile.messagePricingE8s;
    };
  };

  public func computeStats(
    _principal : Common.UserId,
    submissionCounts : { approved : Nat; rejected : Nat; total : Nat },
    campaignCounts : { created : Nat; participated : Nat; completed : Nat; reviewed : Nat; approvedAsAdvertiser : Nat },
    amounts : { earned : Nat; budgetFunded : Nat; paidOut : Nat },
  ) : UserStats {
    let approvalRate : Float =
      if (submissionCounts.total == 0) 0.0
      else submissionCounts.approved.toInt().toFloat() / submissionCounts.total.toInt().toFloat();

    let advertiserApprovalRate : Float =
      if (campaignCounts.reviewed == 0) 0.0
      else campaignCounts.approvedAsAdvertiser.toInt().toFloat() / campaignCounts.reviewed.toInt().toFloat();

    {
      totalSubmissions = submissionCounts.total;
      approvedSubmissions = submissionCounts.approved;
      rejectedSubmissions = submissionCounts.rejected;
      approvalRate = approvalRate;
      totalEarned = amounts.earned;
      campaignsParticipated = campaignCounts.participated;
      campaignsCreated = campaignCounts.created;
      submissionsReviewed = campaignCounts.reviewed;
      advertiserApprovalRate = advertiserApprovalRate;
      totalBudgetFunded = amounts.budgetFunded;
      totalPaidOut = amounts.paidOut;
      campaignsCompleted = campaignCounts.completed;
    };
  };

  // Private helpers

  func validateConnectedAccounts(accounts : [Types.ConnectedAccount]) : Bool {
    var ytCount = 0; var ttCount = 0; var igCount = 0; var xCount = 0; var fbCount = 0;
    for (acc in accounts.values()) {
      switch (acc.platform) {
        case "YouTube"   { ytCount += 1 };
        case "TikTok"    { ttCount += 1 };
        case "Instagram" { igCount += 1 };
        case "X"         { xCount  += 1 };
        case "Facebook"  { fbCount += 1 };
        case _           {};
      };
    };
    ytCount <= MAX_ACCOUNTS_PER_PLATFORM and
    ttCount <= MAX_ACCOUNTS_PER_PLATFORM and
    igCount <= MAX_ACCOUNTS_PER_PLATFORM and
    xCount  <= MAX_ACCOUNTS_PER_PLATFORM and
    fbCount <= MAX_ACCOUNTS_PER_PLATFORM;
  };
};
