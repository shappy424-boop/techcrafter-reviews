// Flag API mixin — profile flagging and admin moderation endpoints
import FTypes "../types/flag";
import UTypes "../types/user";
import Common "../types/common";
import FlagLib "../lib/flag";
import Map "mo:core/Map";
import List "mo:core/List";

mixin (
  flags : List.List<FTypes.FlagReport>,
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  nextFlagId : { var value : Nat },
  // Per-user daily flag count map.
  // Key = UserId (Principal), value = (day-index: Nat, count: Nat).
  // day-index = floor(Time.now() / 86_400_000_000_000).
  // When the stored day-index differs from today, the count resets to 0.
  flagDailyCounts : Map.Map<Common.UserId, (Nat, Nat)>,
) {

  // Helper: check if the caller has admin privileges
  func isFlagCallerAdmin(caller : Common.UserId) : Bool {
    switch (profiles.get(caller)) {
      case (?p) p.isAdmin;
      case null false;
    };
  };

  /// Flag a user's profile. Any authenticated non-suspended user can flag.
  /// Cannot flag yourself. Returns #err(#alreadyFlagged) if active flag from same user exists.
  /// Returns #err(#flagLimitReached) if the caller has already submitted 10 flags today.
  public shared ({ caller }) func flagProfile(
    targetUserId : Common.UserId,
    reason : Text,
  ) : async Common.Result<(), Common.Error> {
    let id = nextFlagId.value;
    nextFlagId.value += 1;
    FlagLib.flagProfile(flags, profiles, flagDailyCounts, caller, targetUserId, reason, id);
  };

  /// Return how many flags the calling user has left to submit today.
  /// Returns 10 - used count (0 means daily limit reached).
  public shared query ({ caller }) func getFlagCountToday() : async Nat {
    if (caller.isAnonymous()) return 0;
    let used = FlagLib.flagsUsedToday(flagDailyCounts, caller);
    if (used >= FlagLib.MAX_FLAGS_PER_DAY) 0
    else FlagLib.MAX_FLAGS_PER_DAY - used;
  };

  /// Dismiss an active flag without taking action against the user. Admin only.
  public shared ({ caller }) func dismissFlag(
    flagId : Nat,
  ) : async Common.Result<(), Common.Error> {
    if (not isFlagCallerAdmin(caller)) return #err(#unauthorized);
    FlagLib.dismissFlag(flags, flagId);
  };

  /// Return all flag reports with enriched user profiles. Admin only.
  public shared query ({ caller }) func listFlagReports() : async Common.Result<[FTypes.FlagReportView], Common.Error> {
    if (not isFlagCallerAdmin(caller)) return #err(#unauthorized);
    FlagLib.listFlagReports(flags, profiles);
  };

  /// Suspend the flagged user and dismiss the flag atomically. Admin only.
  public shared ({ caller }) func suspendAndDismissFlag(
    flagId : Nat,
  ) : async Common.Result<(), Common.Error> {
    if (not isFlagCallerAdmin(caller)) return #err(#unauthorized);
    FlagLib.suspendAndDismissFlag(flags, profiles, flagId);
  };
};
