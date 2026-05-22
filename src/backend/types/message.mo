// Private messaging domain types
import Common "common";
import UTypes "user";

module {
  public type UserId = Common.UserId;
  public type Timestamp = Common.Timestamp;
  public type MessageId = Nat;

  // Internal mutable message record
  public type Message = {
    id : MessageId;
    senderId : UserId;
    recipientId : UserId;
    content : Text;
    timestamp : Timestamp;
    var isRead : Bool;
    messageFeeE8s : Nat; // fee paid to send this message (0 for exempt/admin messages)
  };

  // Shared/public version (no var fields) — enriched with profile snapshots
  public type MessageView = {
    id : MessageId;
    sender : UTypes.UserProfilePublic;
    recipient : UTypes.UserProfilePublic;
    content : Text;
    timestamp : Timestamp;
    isRead : Bool;
    messageFeeE8s : Nat; // fee paid to send this message
  };

  // Summary of a conversation thread between the caller and one partner
  public type ConversationSummary = {
    partnerId : UserId;
    partnerProfile : UTypes.UserProfilePublic;
    lastMessage : ?MessageView;
    unreadCount : Nat;
  };

  public type SendMessageParams = {
    recipientId : UserId;
    content : Text;
  };

  public let MAX_MESSAGE_LENGTH : Nat = 2000;
};
