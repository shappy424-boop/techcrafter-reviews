// Flag/report domain types — profile flagging and community moderation
import Common "common";
import UTypes "user";

module {
  public type UserId = Common.UserId;
  public type Timestamp = Common.Timestamp;

  public type FlagStatus = {
    #active;
    #dismissed;
  };

  public type FlagReport = {
    id : Nat;
    flaggedUserId : UserId;
    flaggedByUserId : UserId;
    reason : Text;
    timestamp : Timestamp;
    var status : FlagStatus;
  };

  // Shared/public version (no var fields, enriched with UserProfile snapshots)
  public type FlagReportView = {
    id : Nat;
    flaggedUser : UTypes.UserProfilePublic;
    flaggedByUser : UTypes.UserProfilePublic;
    reason : Text;
    timestamp : Timestamp;
    status : FlagStatus;
  };
};
