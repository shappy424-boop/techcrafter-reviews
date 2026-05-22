// Admin API mixin — admin management for the tech review website
import Map "mo:core/Map";
import Time "mo:core/Time";
import Common "../types/common";

mixin (
  admins : Map.Map<Common.UserId, Common.Timestamp>,
) {

  public query ({ caller }) func isAdmin() : async Bool {
    admins.containsKey(caller);
  };

  public shared ({ caller }) func addAdmin(userId : Common.UserId) : async Common.Result<(), Common.Error> {
    if (admins.size() > 0 and not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    admins.add(userId, Time.now());
    #ok(());
  };

  public shared ({ caller }) func removeAdmin(userId : Common.UserId) : async Common.Result<(), Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    admins.remove(userId);
    #ok(());
  };

  public query ({ caller }) func getAdmins() : async [Common.UserId] {
    admins.keys().toArray();
  };
};
