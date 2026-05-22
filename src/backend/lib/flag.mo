// Flag domain logic
import FTypes "../types/flag";
import UTypes "../types/user";
import Common "../types/common";
import UserLib "../lib/user";
import Map "mo:core/Map";
import List "mo:core/List";
import Principal "mo:core/Principal";
import Time "mo:core/Time";
import Nat "mo:core/Nat";

module {
  public type FlagReport = FTypes.FlagReport;
  public type FlagReportView = FTypes.FlagReportView;
  public type Error = Common.Error;

  // Maximum flags a single user may submit per calendar day.
  public let MAX_FLAGS_PER_DAY : Nat = 10;

  // Day index = nanosecond timestamp ÷ nanoseconds-per-day.
  // Time.now() returns Int (nanoseconds); we convert to Nat for the day index.
  // 86_400_000_000_000 nanoseconds = 1 day.
  let NANOS_PER_DAY : Nat = 86_400_000_000_000;

  /// Compute the current day index from the current wall-clock time.
  public func currentDay() : Nat {
    let nowNs = Time.now(); // Int
    // Time.now() is always non-negative in practice (IC epoch)
    let nowNat = if (nowNs >= 0) nowNs.toNat() else 0;
    nowNat / NANOS_PER_DAY;
  };

  /// Flag a user's profile.
  /// Caller cannot flag themselves. Returns err if already flagged (active flag from same user).
  /// Enforces a maximum of MAX_FLAGS_PER_DAY per user per calendar day.
  ///
  /// flagDailyCounts: Map<UserId, (day: Nat, count: Nat)>
  ///   — tracks (current-day-index, flags-submitted-today) per flagger.
  ///   — if stored day != current day, count is reset to 0 before checking.
  public func flagProfile(
    flags : List.List<FlagReport>,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
    flagDailyCounts : Map.Map<Common.UserId, (Nat, Nat)>,
    caller : Common.UserId,
    targetUserId : Common.UserId,
    reason : Text,
    flagId : Nat,
  ) : Common.Result<(), Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);
    if (Principal.equal(caller, targetUserId)) return #err(#cannotFlagSelf);

    // Caller must have a profile
    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?callerProfile) {
        if (callerProfile.isSuspended) return #err(#suspended);
      };
    };

    // Target must exist and must not be suspended
    switch (profiles.get(targetUserId)) {
      case null return #err(#userNotFound);
      case (?targetProfile) {
        if (targetProfile.isSuspended) return #err(#suspended);
      };
    };

    // ── Daily flag cap ───────────────────────────────────────────────────────
    let today = currentDay();
    let (storedDay, storedCount) = switch (flagDailyCounts.get(caller)) {
      case null (0, 0);
      case (?(d, c)) (d, c);
    };
    // If stored day is stale (new calendar day), reset the count
    let usedToday : Nat = if (storedDay == today) storedCount else 0;
    if (usedToday >= MAX_FLAGS_PER_DAY) return #err(#flagLimitReached);
    // ────────────────────────────────────────────────────────────────────────

    // Check if caller has already filed an active flag against this user
    let alreadyFlagged = flags.any(func(f : FlagReport) : Bool {
      Principal.equal(f.flaggedByUserId, caller) and
      Principal.equal(f.flaggedUserId, targetUserId) and
      f.status == #active
    });
    if (alreadyFlagged) return #err(#alreadyFlagged);

    // All checks passed — record the flag and increment the daily counter
    let report : FlagReport = {
      id = flagId;
      flaggedUserId = targetUserId;
      flaggedByUserId = caller;
      reason = reason;
      timestamp = Time.now();
      var status = #active;
    };
    flags.add(report);

    // Update daily count (reset if day changed, then increment)
    flagDailyCounts.add(caller, (today, usedToday + 1));

    #ok(());
  };

  /// Return how many flags the caller has submitted today (0–MAX_FLAGS_PER_DAY).
  /// Callers can use this to show remaining quota: MAX_FLAGS_PER_DAY - result.
  public func flagsUsedToday(
    flagDailyCounts : Map.Map<Common.UserId, (Nat, Nat)>,
    caller : Common.UserId,
  ) : Nat {
    let today = currentDay();
    switch (flagDailyCounts.get(caller)) {
      case null 0;
      case (?(storedDay, storedCount)) {
        if (storedDay == today) storedCount else 0;
      };
    };
  };

  /// Dismiss an active flag. Admin only (enforced in mixin).
  public func dismissFlag(
    flags : List.List<FlagReport>,
    flagId : Nat,
  ) : Common.Result<(), Error> {
    let flagOpt = flags.find(func(f : FlagReport) : Bool { f.id == flagId });
    switch (flagOpt) {
      case null #err(#flagNotFound);
      case (?flag) {
        flag.status := #dismissed;
        #ok(());
      };
    };
  };

  /// Return all flag reports (active and dismissed) enriched with user profiles. Admin only.
  public func listFlagReports(
    flags : List.List<FlagReport>,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  ) : Common.Result<[FlagReportView], Error> {
    let views = flags.filterMap<FlagReport, FlagReportView>(
      func(f) { toView(f, profiles) }
    );
    #ok(views.toArray());
  };

  /// Suspend the flagged user and dismiss the flag in one atomic step. Admin only.
  public func suspendAndDismissFlag(
    flags : List.List<FlagReport>,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
    flagId : Nat,
  ) : Common.Result<(), Error> {
    let flagOpt = flags.find(func(f : FlagReport) : Bool { f.id == flagId });
    switch (flagOpt) {
      case null #err(#flagNotFound);
      case (?flag) {
        // Suspend the flagged user
        switch (profiles.get(flag.flaggedUserId)) {
          case null return #err(#userNotFound);
          case (?profile) {
            profile.isSuspended := true;
          };
        };
        // Dismiss the flag
        flag.status := #dismissed;
        #ok(());
      };
    };
  };

  /// Convert internal FlagReport to shareable FlagReportView. Returns null if profiles missing.
  public func toView(
    flag : FlagReport,
    profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  ) : ?FlagReportView {
    let flaggedUser = switch (profiles.get(flag.flaggedUserId)) {
      case null return null;
      case (?p) UserLib.toPublic(p);
    };
    let flaggedByUser = switch (profiles.get(flag.flaggedByUserId)) {
      case null return null;
      case (?p) UserLib.toPublic(p);
    };
    ?{
      id = flag.id;
      flaggedUser;
      flaggedByUser;
      reason = flag.reason;
      timestamp = flag.timestamp;
      status = flag.status;
    };
  };
};
