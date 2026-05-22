// Messaging pricing domain types
// Per-user configurable message fee: default $0.10, min $0.10, max $100 (in CKUSDC e8s)
import Common "common";

module {
  public type UserId = Common.UserId;
  public type E8s = Common.E8s;

  // Default message price: $0.10 = 10_000_000 e8s (1 CKUSDC = 100_000_000 e8s)
  public let DEFAULT_MESSAGE_PRICE_E8S : Nat = 10_000_000;

  // Minimum message price: $0.10 = 10_000_000 e8s
  public let MIN_MESSAGE_PRICE_E8S : Nat = 10_000_000;

  // Maximum message price: $100 = 10_000_000_000 e8s
  public let MAX_MESSAGE_PRICE_E8S : Nat = 10_000_000_000;

  // Platform cut percentage on message fees: 3%
  public let PLATFORM_FEE_PCT : Nat = 3;

  // Recipient cut percentage on message fees: 97%
  public let RECIPIENT_PCT : Nat = 97;

  // Fee split result for a message payment
  public type MessageFeeSplit = {
    recipientAmountE8s : E8s; // 97% of the fee → recipient wallet
    platformAmountE8s  : E8s; // 3%  of the fee → admin wallet
    totalFeeE8s        : E8s; // full fee deducted from sender
  };
};
