// Chat API mixin — community chat endpoints (public posting with profiles)
import CTypes "../types/chat";
import UTypes "../types/user";
import Common "../types/common";
import ChatLib "../lib/chat";
import Map "mo:core/Map";
import List "mo:core/List";

mixin (
  messages : List.List<CTypes.ChatMessage>,
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  nextMessageId : { var value : Nat },
  // Per-user chat cooldown map. Key = principal text, value = last post timestamp (nanoseconds).
  // One message allowed every 10 seconds per user. Map persists across calls within a session.
  chatCooldowns : Map.Map<Text, Int>,
) {

  /// Post a message to the community chat.
  /// Requires authenticated, non-suspended user. Content max 500 chars.
  /// Rate limited: 1 message per user every 10 seconds. Returns #err(#chatTooFrequent) if too fast.
  public shared ({ caller }) func postChatMessage(
    content : Text,
  ) : async Common.Result<CTypes.ChatMessage, Common.Error> {
    let id = nextMessageId.value;
    nextMessageId.value += 1;
    ChatLib.postMessage(messages, profiles, chatCooldowns, caller, content, id);
  };

  /// List community chat messages, paginated, newest first.
  /// Public — no authentication required.
  public query func listChatMessages(
    offset : Nat,
    limit : Nat,
  ) : async Common.Result<[CTypes.ChatMessageView], Common.Error> {
    ChatLib.listMessages(messages, profiles, offset, limit);
  };
};
