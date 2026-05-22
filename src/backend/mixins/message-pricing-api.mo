// Message pricing API mixin — lets users set their own per-message fee
import UTypes "../types/user";
import Common "../types/common";
import Map "mo:core/Map";
import Principal "mo:core/Principal";

mixin (
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  messagePrices : Map.Map<Common.UserId, Nat>,
) {

  // Price constants
  let DEFAULT_MESSAGE_PRICE_E8S : Nat = 10_000_000;  // $0.10 in e8s
  let MIN_MESSAGE_PRICE_E8S : Nat = 10_000_000;       // $0.10 minimum
  let MAX_MESSAGE_PRICE_E8S : Nat = 10_000_000_000;   // $100 maximum

  /// Get the fee required to send a DM to a given recipient.
  /// Returns the recipient's configured price, or the default if not set.
  public shared query func getMessagePrice(recipientId : Common.UserId) : async Nat {
    switch (messagePrices.get(recipientId)) {
      case (?price) price;
      case null DEFAULT_MESSAGE_PRICE_E8S;
    };
  };

  /// Set the caller's own per-message pricing.
  /// Must be between MIN_MESSAGE_PRICE_E8S and MAX_MESSAGE_PRICE_E8S.
  public shared ({ caller }) func setMessagePrice(priceE8s : Nat) : async Common.Result<(), Common.Error> {
    if (caller.isAnonymous()) return #err(#notAuthorized);

    switch (profiles.get(caller)) {
      case null return #err(#userNotFound);
      case (?_) {};
    };

    if (priceE8s < MIN_MESSAGE_PRICE_E8S) return #err(#invalidAmount);
    if (priceE8s > MAX_MESSAGE_PRICE_E8S) return #err(#invalidAmount);

    messagePrices.add(caller, priceE8s);
    #ok(());
  };
};
