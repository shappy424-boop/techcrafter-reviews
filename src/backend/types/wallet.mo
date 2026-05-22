// Wallet domain types
//
// ── Decimal unit conventions ─────────────────────────────────────────────────
// ckUSDC on-chain: 6 decimal places (e6s). 1 ckUSDC = 1_000_000 e6s.
// Internal system: 8 decimal places (e8s). 1 USD = 100_000_000 e8s.
//   Conversion: e6s × 100 = e8s  (multiply when reading from ledger)
//               e8s ÷ 100 = e6s  (divide when writing to ledger)
// ICP on-chain:  8 decimal places (e8s). 1 ICP = 100_000_000 e8s. Same scale as internal.
//
// Fee constants (defined in lib/wallet.mo, used throughout):
//   CKUSDC_FEE_E6S = 10_000  →  0.01 ckUSDC  (passed to ckUSDC ICRC-1 ledger in e6s)
//   ICP_FEE_E8S    = 10_000  →  0.0001 ICP   (passed to ICP ledger in e8s)
// ─────────────────────────────────────────────────────────────────────────────
import Common "common";

module {
  public type UserId = Common.UserId;
  public type Timestamp = Common.Timestamp;
  public type E8s = Common.E8s;
  public type TxId = Common.TxId;

  public type WalletRecord = {
    principal : UserId;
    var availableE8s : E8s;      // user's spendable balance (internal e8s: 1 USD = 100_000_000)
    var escrowedE8s : E8s;       // funds locked in active campaign budgets (internal e8s)
    var totalEarnedE8s : E8s;    // cumulative creator earnings (internal e8s)
    var totalWithdrawnE8s : E8s; // cumulative ckUSDC withdrawn (internal e8s)
    depositAddress : Text; // platform canister principal (same for all users)
    depositMemo : Nat64;   // unique per-user memo to include with deposits
    var lastKnownBalanceE8s : E8s; // ckUSDC subaccount sweep watermark — stored in e6s to match on-chain balance
    var lastProcessedTxIndex : Nat; // last ckUSDC ledger tx index scanned for this user
    var icpBalance : E8s;           // ICP held in user's canister subaccount (ICP e8s = same scale as internal e8s)
    var lastProcessedIcpTxIndex : Nat; // last ICP ledger tx index scanned for this user
    var hasCompletedSwap : Bool;    // true once the user has successfully swapped ICP → ckUSDC
  };

  // Shared version (no var fields) — V3 with ICP fields
  public type WalletRecordPublic = {
    principal : UserId;
    availableE8s : E8s;      // internal e8s (1 USD = 100_000_000)
    escrowedE8s : E8s;       // internal e8s
    totalEarnedE8s : E8s;    // internal e8s
    totalWithdrawnE8s : E8s; // internal e8s
    depositAddress : Text;
    depositMemo : Nat64;
    icpBalance : E8s;        // ICP e8s (1 ICP = 100_000_000 e8s)
    hasCompletedSwap : Bool;
  };

  public type WithdrawalStatus = {
    #pending;
    #completed;
    #failed;
  };

  public type DepositRecord = {
    id : Text;
    principal : UserId;
    amountE8s : E8s; // gross deposit (= netE8s; no fee taken at deposit time)
    feeE8s : E8s; // always 0 — platform fee is charged at campaign submission, not deposit
    netE8s : E8s; // amount credited to user (= amountE8s)
    timestamp : Timestamp;
    txId : ?TxId;
  };

  public type WithdrawalRecord = {
    id : Text;
    principal : UserId;
    amountE8s : E8s;
    toAddress : Text;
    timestamp : Timestamp;
    var status : WithdrawalStatus;
    var txId : ?TxId;
  };

  // Shared version of WithdrawalRecord (no var fields)
  public type WithdrawalRecordPublic = {
    id : Text;
    principal : UserId;
    amountE8s : E8s;
    toAddress : Text;
    timestamp : Timestamp;
    status : WithdrawalStatus;
    txId : ?TxId;
  };

  /// Record of a manual balance adjustment made by the admin.
  /// adjustmentType:
  ///   #credit    — positive credit added to user balance from canister pool
  ///   #deduction — negative adjustment reducing user balance back to canister pool
  ///   #transfer  — balance moved between two user accounts
  /// amountE8s is stored as Int: positive for credits/transfers, negative for deductions.
  public type AdjustmentRecord = {
    id : Nat;
    adjustmentType : { #credit; #deduction; #transfer };
    adminId : UserId;
    targetUserId : UserId;
    fromUserId : ?UserId;
    amountE8s : Int;
    reason : Text;
    timestamp : Int;
  };

  public type PlatformStats = {
    totalUsers : Nat;
    totalDepositsE8s : E8s;
    totalFeesCollectedE8s : E8s;
    totalWithdrawalsE8s : E8s;
    totalEscrowedE8s : E8s;
    totalWallets : Nat;
  };

  /// Structured deposit information returned to the frontend.
  /// `address` = platform canister principal (single shared address for all users)
  /// `memo`    = unique per-user Nat64 — MUST be included in every deposit transfer
  public type DepositInfo = {
    address : Text; // canister principal text — send ckUSDC here
    memo : Nat64;   // include this memo in every transfer so the platform credits the right user
  };

  /// ICP deposit info — user gets a unique account identifier to send ICP directly to.
  /// No memo needed; the subaccount itself routes funds to the correct user.
  public type IcpDepositInfo = {
    accountId : Text; // hex-encoded AccountIdentifier (canister + user subaccount)
    icpBalance : E8s; // current ICP balance in e8s
  };

  // ── ICP ledger legacy transfer types ─────────────────────────────────────────
  // The ICP ledger exposes a legacy `transfer` endpoint that accepts raw
  // AccountIdentifier (32-byte blob) directly, without needing a Principal.

  /// 32-byte account identifier blob (CRC32 checksum + domain separator + canister + subaccount)
  public type IcpAccountIdentifier = Blob;

  public type IcpTransferArg = {
    to : IcpAccountIdentifier; // 32-byte account identifier
    amount : { e8s : Nat64 };
    fee : { e8s : Nat64 };
    memo : Nat64;
    from_subaccount : ?Blob;
    created_at_time : ?{ timestamp_nanos : Nat64 };
  };

  public type IcpTransferError = {
    #BadFee : { expected_fee : { e8s : Nat64 } };
    #InsufficientFunds : { balance : { e8s : Nat64 } };
    #TxTooOld : { allowed_window_nanos : Nat64 };
    #TxCreatedInFuture;
    #TxDuplicate : { duplicate_of : Nat64 };
  };

  public type IcpTransferResult = { #Ok : Nat64; #Err : IcpTransferError };

  // ICRC-1 types for CKUSDC ledger calls
  public type Subaccount = Blob;

  public type IcrcAccount = {
    owner : Principal;
    subaccount : ?Subaccount;
  };

  public type IcrcTransferArg = {
    from_subaccount : ?Subaccount;
    to : IcrcAccount;
    amount : Nat;
    fee : ?Nat;
    memo : ?Blob;
    created_at_time : ?Nat64;
  };

  public type IcrcTransferError = {
    #BadFee : { expected_fee : Nat };
    #BadBurn : { min_burn_amount : Nat };
    #InsufficientFunds : { balance : Nat };
    #TooOld;
    #CreatedInFuture : { ledger_time : Nat64 };
    #Duplicate : { duplicate_of : Nat };
    #TemporarilyUnavailable;
    #GenericError : { error_code : Nat; message : Text };
  };

  public type IcrcTransferResult = { #Ok : Nat; #Err : IcrcTransferError };

  // ICRC-1 get_transactions types
  public type GetTransactionsRequest = {
    start : Nat;
    length : Nat;
  };

  public type IcrcTransfer = {
    from : IcrcAccount;
    to : IcrcAccount;
    amount : Nat;
    fee : ?Nat;
    memo : ?Blob;
    created_at_time : ?Nat64;
  };

  public type Transaction = {
    kind : Text;
    timestamp : Nat64;
    transfer : ?IcrcTransfer;
    mint : ?{ to : IcrcAccount; amount : Nat; memo : ?Blob; created_at_time : ?Nat64 };
    burn : ?{ from : IcrcAccount; amount : Nat; memo : ?Blob; created_at_time : ?Nat64 };
    approve : ?{ from : IcrcAccount; spender : IcrcAccount; amount : Nat; fee : ?Nat; memo : ?Blob; expires_at : ?Nat64; created_at_time : ?Nat64 };
  };

  public type GetTransactionsResponse = {
    first_index : Nat;
    log_length : Nat;
    transactions : [Transaction];
    archived_transactions : [{ start : Nat; length : Nat }];
  };

  // ── ICPSwap SwapPool interface types ─────────────────────────────────────────

  public type SwapArgs = {
    zeroForOne : Bool;
    amountIn : Text;
    amountOutMinimum : Text;
  };

  public type DepositArgs = {
    fee : Nat;
    token : Text;
    amount : Nat;
  };

  public type WithdrawArgs = {
    fee : Nat;
    token : Text;
    amount : Nat;
  };

  public type SwapPoolError = {
    #InternalError : Text;
    #InsufficientFunds;
    #InvalidToken : Text;
    #UnsupportedToken : Text;
    #SlippageError;
    #NotAllowed;
    #Expired;
    #CommonError;
  };

  public type SwapResult = { #ok : Int; #err : SwapPoolError };
  public type DepositResult = { #ok : Nat; #err : SwapPoolError };
  public type WithdrawResult = { #ok : Nat; #err : SwapPoolError };

  public type PoolMetadataResult = {
    #ok : { token0 : { address : Text; standard : Text }; token1 : { address : Text; standard : Text } };
    #err : SwapPoolError;
  };

  public type UnusedBalance = { balance0 : Nat; balance1 : Nat };
  public type UnusedBalanceResult = { #ok : UnusedBalance; #err : SwapPoolError };
};
