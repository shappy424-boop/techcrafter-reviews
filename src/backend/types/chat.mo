// Community chat domain types
import Common "common";
import UTypes "user";

module {
  public type UserId = Common.UserId;
  public type Timestamp = Common.Timestamp;

  public let MAX_MESSAGE_LENGTH : Nat = 500;

  public type ChatMessage = {
    id : Nat;
    authorId : UserId;
    content : Text;
    timestamp : Timestamp;
  };

  // Enriched view with full author profile
  public type ChatMessageView = {
    id : Nat;
    author : UTypes.UserProfilePublic;
    content : Text;
    timestamp : Timestamp;
  };
};
