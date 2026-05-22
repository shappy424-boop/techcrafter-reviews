// Wallet domain logic
//
// ── Decimal unit conventions ─────────────────────────────────────────────────
// ckUSDC on-chain: 6 decimal places (e6s). 1 ckUSDC = 1_000_000 e6s.
// Internal system: 8 decimal places (e8s). 1 USD = 100_000_000 e8s.
//   Reading from ledger:  amountE6s × 100 = amountE8s  (scale up)
//   Writing to ledger:    amountE8s ÷ 100 = amountE6s  (scale down)
// ICP on-chain: 8 decimal places (e8s). 1 ICP = 100_000_000 e8s. Same scale as internal.
//
// Fee constants:
//   CKUSDC_FEE_E6S = 10_000  →  0.01 ckUSDC   (passed to ckUSDC ICRC-1 ledger in e6s)
//   ICP_FEE_E8S    = 10_000  →  0.0001 ICP    (passed to ICP ledger in e8s)
// ─────────────────────────────────────────────────────────────────────────────
import WTypes "../types/wallet";
import Common "../types/common";
import Map "mo:core/Map";
import List "mo:core/List";
import Time "mo:core/Time";
import Nat "mo:core/Nat";
import Nat8 "mo:core/Nat8";
import Nat64 "mo:core/Nat64";
import Blob "mo:core/Blob";
import Array "mo:core/Array";
import Principal "mo:core/Principal";
import Char "mo:core/Char";

module {
  public type WalletRecord = WTypes.WalletRecord;
  public type WalletRecordPublic = WTypes.WalletRecordPublic;
  public type DepositRecord = WTypes.DepositRecord;
  public type WithdrawalRecord = WTypes.WithdrawalRecord;
  public type WithdrawalRecordPublic = WTypes.WithdrawalRecordPublic;
  public type PlatformStats = WTypes.PlatformStats;
  public type Error = Common.Error;

  // ckUSDC ledger transfer fee (mainnet).
  // ckUSDC uses 6 decimal places (e6s): 10_000 e6s = 0.01 ckUSDC.
  // This fee is passed directly to the ckUSDC ICRC-1 ledger in e6s units.
  // Ledger expected fee: 10000 e6s.
  public let CKUSDC_FEE_E6S : Nat = 10_000;

  // ICP ledger transfer fee (0.0001 ICP = 10_000 e8s)
  public let ICP_FEE_E8S : Nat = 10_000;

  // How many transactions to fetch per processDeposit call
  let _TX_SCAN_BATCH : Nat = 100;

  /// Encode a Nat64 value as an 8-byte big-endian Blob
  /// This matches the ICRC-1 memo encoding convention.
  public func encodeMemo(memo : Nat64) : Blob {
    let b0 = Nat.fromNat64((memo >> 56) & 0xFF).toNat8();
    let b1 = Nat.fromNat64((memo >> 48) & 0xFF).toNat8();
    let b2 = Nat.fromNat64((memo >> 40) & 0xFF).toNat8();
    let b3 = Nat.fromNat64((memo >> 32) & 0xFF).toNat8();
    let b4 = Nat.fromNat64((memo >> 24) & 0xFF).toNat8();
    let b5 = Nat.fromNat64((memo >> 16) & 0xFF).toNat8();
    let b6 = Nat.fromNat64((memo >> 8) & 0xFF).toNat8();
    let b7 = Nat.fromNat64(memo & 0xFF).toNat8();
    Blob.fromArray([b0, b1, b2, b3, b4, b5, b6, b7]);
  };

  /// Decode the first 8 bytes of a Blob as a big-endian Nat64.
  /// Returns null if the blob is shorter than 8 bytes.
  public func decodeMemo(b : Blob) : ?Nat64 {
    let bytes = b.toArray();
    if (bytes.size() < 8) return null;
    let v : Nat64 =
      (Nat64.fromNat(Nat.fromNat8(bytes[0])) << 56) |
      (Nat64.fromNat(Nat.fromNat8(bytes[1])) << 48) |
      (Nat64.fromNat(Nat.fromNat8(bytes[2])) << 40) |
      (Nat64.fromNat(Nat.fromNat8(bytes[3])) << 32) |
      (Nat64.fromNat(Nat.fromNat8(bytes[4])) << 24) |
      (Nat64.fromNat(Nat.fromNat8(bytes[5])) << 16) |
      (Nat64.fromNat(Nat.fromNat8(bytes[6])) << 8) |
      Nat64.fromNat(Nat.fromNat8(bytes[7]));
    ?v;
  };

  /// Derive a 32-byte subaccount from a Principal.
  /// Encoding: [len, b0, b1, ..., b(len-1), 0, 0, ..., 0]  (length-prefixed, zero-padded to 32 bytes)
  /// This is the standard ICP subaccount derivation used by wallets and exchanges.
  public func principalToSubaccount(p : Principal) : Blob {
    let bytes = p.toBlob().toArray();
    let len = bytes.size();
    // Build 32-byte array: first byte is the principal length, then the principal bytes, rest are zeros
    let sub = Array.tabulate(32, func(i : Nat) : Nat8 {
      if (i == 0) {
        len.toNat8()
      } else if (i <= len) {
        bytes[i - 1]
      } else {
        0
      }
    });
    Blob.fromArray(sub)
  };

  /// Compute the ICP AccountIdentifier for our canister's subaccount for a given user.
  /// AccountIdentifier = CRC32(0x0a # "account-id" # canister_principal # subaccount) # canister_principal # subaccount
  /// Returns the hex-encoded 32-byte account identifier.
  public func computeIcpAccountId(canisterId : Principal, userPrincipal : Principal) : Text {
    let subaccount = principalToSubaccount(userPrincipal);
    // Use Principal.toLedgerAccount which computes the standard AccountIdentifier
    let accountBlob = canisterId.toLedgerAccount(?subaccount);
    blobToHex(accountBlob)
  };

  /// Check if a text string looks like a 64-char hex ICP account identifier.
  /// Returns true if the string is exactly 64 characters, all lowercase hex digits.
  public func isHexAccountId(s : Text) : Bool {
    if (s.size() != 64) return false;
    let chars = s.toArray();
    var i = 0;
    while (i < chars.size()) {
      let c = chars[i];
      let valid = (c >= '0' and c <= '9') or (c >= 'a' and c <= 'f');
      if (not valid) return false;
      i += 1;
    };
    true
  };

  /// Decode a 64-char lowercase hex string into a 32-byte Blob.
  /// Returns null if the string is not valid 64-char hex.
  public func hexToBlob(s : Text) : ?Blob {
    if (not isHexAccountId(s)) return null;
    let chars = s.toArray();
    let bytes = Array.tabulate(32, func(i : Nat) : Nat8 {
      let hi = hexCharToNibble(chars[i * 2]);
      let lo = hexCharToNibble(chars[i * 2 + 1]);
      ((hi * 16) + lo).toNat8()
    });
    ?Blob.fromArray(bytes)
  };

  /// Convert a single hex character to its numeric value (0–15).
  func hexCharToNibble(c : Char) : Nat {
    if (c >= '0' and c <= '9') {
      Nat.fromNat32(c.toNat32() - '0'.toNat32())
    } else if (c >= 'a' and c <= 'f') {
      Nat.fromNat32(c.toNat32() - 'a'.toNat32()) + 10
    } else {
      0 // should not happen if isHexAccountId passed
    }
  };

  /// Convert a Blob to a lowercase hex string
  func blobToHex(b : Blob) : Text {
    let bytes = b.toArray();
    var result = "";
    for (byte in bytes.vals()) {
      let n = Nat.fromNat8(byte);
      let hi = n / 16;
      let lo = n % 16;
      result := result # nibbleToHex(hi) # nibbleToHex(lo);
    };
    result
  };

  func nibbleToHex(n : Nat) : Text {
    if (n < 10) { n.toText() }
    else if (n == 10) { "a" }
    else if (n == 11) { "b" }
    else if (n == 12) { "c" }
    else if (n == 13) { "d" }
    else if (n == 14) { "e" }
    else { "f" }
  };

  /// Get or create a wallet for a principal. Creates with zero balances and assigns a unique memo.
  public func getOrCreateWallet(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
  ) : WalletRecord {
    switch (wallets.get(principal)) {
      case (?w) w;
      case null {
        memoCounter.value += 1;
        let w : WalletRecord = {
          principal;
          var availableE8s = 0;
          var escrowedE8s = 0;
          var totalEarnedE8s = 0;
          var totalWithdrawnE8s = 0;
          depositAddress = canisterId.toText();
          depositMemo = memoCounter.value;
          var lastKnownBalanceE8s = 0;
          var lastProcessedTxIndex = 0;
          var icpBalance = 0;
          var lastProcessedIcpTxIndex = 0;
          var hasCompletedSwap = false;
        };
        wallets.add(principal, w);
        w;
      };
    };
  };

  /// Return the shareable (no var) version of a wallet record
  public func toPublic(wallet : WalletRecord) : WalletRecordPublic {
    {
      principal = wallet.principal;
      availableE8s = wallet.availableE8s;
      escrowedE8s = wallet.escrowedE8s;
      totalEarnedE8s = wallet.totalEarnedE8s;
      totalWithdrawnE8s = wallet.totalWithdrawnE8s;
      depositAddress = wallet.depositAddress;
      depositMemo = wallet.depositMemo;
      icpBalance = wallet.icpBalance;
      hasCompletedSwap = wallet.hasCompletedSwap;
    };
  };

  /// Get the public wallet for a principal (creates if missing)
  public func getWalletPublic(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
  ) : WalletRecordPublic {
    toPublic(getOrCreateWallet(wallets, principal, canisterId, memoCounter));
  };

  /// Return deposit info: the platform canister address and the user's unique memo.
  public func getDepositInfo(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
  ) : WTypes.DepositInfo {
    let wallet = getOrCreateWallet(wallets, principal, canisterId, memoCounter);
    {
      address = canisterId.toText();
      memo = wallet.depositMemo;
    };
  };

  /// Return ICP deposit info: the user's unique AccountIdentifier and current ICP balance.
  public func getIcpDepositInfo(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
  ) : WTypes.IcpDepositInfo {
    let wallet = getOrCreateWallet(wallets, principal, canisterId, memoCounter);
    {
      accountId = computeIcpAccountId(canisterId, principal);
      icpBalance = wallet.icpBalance;
    };
  };

  /// Credit the user's wallet for matching transactions found by the caller (wallet-api).
  /// txAmounts: list of (txIndex, amountE8s) pairs that matched this user's memo.
  /// Credits 100% of each matched amount — no fee at deposit time.
  public func creditMatchedDeposits(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    deposits : List.List<DepositRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
    txAmounts : [(Nat, Nat)], // (txIndex, amountE8s)
    newLastIndex : Nat,
  ) : Common.Result<WalletRecordPublic, Error> {
    let wallet = getOrCreateWallet(wallets, principal, canisterId, memoCounter);

    var totalCredited : Nat = 0;
    var lastTxId : ?TxId = null;

    for ((txIndex, amountE8s) in txAmounts.vals()) {
      wallet.availableE8s += amountE8s;
      totalCredited += amountE8s;
      lastTxId := ?(txIndex.toText());
    };

    // Update scan progress
    if (newLastIndex > wallet.lastProcessedTxIndex) {
      wallet.lastProcessedTxIndex := newLastIndex;
    };

    if (totalCredited == 0) {
      return #err(#invalidAmount);
    };

    // Record a single deposit entry for the batch
    let depositId = principal.toText() # "-dep-" # Time.now().toText();
    let record : DepositRecord = {
      id = depositId;
      principal;
      amountE8s = totalCredited;
      feeE8s = 0;
      netE8s = totalCredited;
      timestamp = Time.now();
      txId = lastTxId;
    };
    deposits.add(record);

    #ok(toPublic(wallet));
  };

  /// Credit ICP to a user's icpBalance (called after scanning ICP ledger).
  public func creditIcpDeposits(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
    totalIcpE8s : Nat,
    newLastIndex : Nat,
  ) {
    let wallet = getOrCreateWallet(wallets, principal, canisterId, memoCounter);
    wallet.icpBalance += totalIcpE8s;
    if (newLastIndex > wallet.lastProcessedIcpTxIndex) {
      wallet.lastProcessedIcpTxIndex := newLastIndex;
    };
  };

  /// Credit ckUSDC that arrived in the user's subaccount at the platform canister.
  /// Uses lastKnownBalanceE8s as the "already swept" watermark to prevent double-crediting.
  /// deltaE6s: the on-chain ckUSDC delta in e6s (used to advance the sweep watermark).
  /// deltaE8s: the same amount converted to internal e8s (deltaE6s × 100), credited to availableE8s.
  /// ckUSDC on-chain uses 6 decimal places (1 ckUSDC = 1_000_000 e6s).
  /// Internal availableE8s uses 8 decimal places (1 ckUSDC = 100_000_000 e8s).
  public func creditCkusdcSubaccountDeposit(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    deposits : List.List<DepositRecord>,
    principal : Common.UserId,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
    deltaE6s : Nat,
    deltaE8s : Nat,
  ) {
    let wallet = getOrCreateWallet(wallets, principal, canisterId, memoCounter);
    wallet.availableE8s += deltaE8s;
    wallet.lastKnownBalanceE8s += deltaE6s; // watermark stays in e6s to match on-chain balance

    let depositId = principal.toText() # "-ckusdc-sub-" # Time.now().toText();
    let record : DepositRecord = {
      id = depositId;
      principal;
      amountE8s = deltaE8s;
      feeE8s = 0;
      netE8s = deltaE8s;
      timestamp = Time.now();
      txId = null;
    };
    deposits.add(record);
  };

  /// Update lastProcessedTxIndex without crediting (used when no matching txs found but we scanned forward).
  public func advanceTxIndex(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    newLastIndex : Nat,
  ) {
    switch (wallets.get(principal)) {
      case (?wallet) {
        if (newLastIndex > wallet.lastProcessedTxIndex) {
          wallet.lastProcessedTxIndex := newLastIndex;
        };
      };
      case null {};
    };
  };

  /// Update lastProcessedIcpTxIndex without crediting (advance scan index when no new ICP found).
  public func advanceIcpTxIndex(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    principal : Common.UserId,
    newLastIndex : Nat,
  ) {
    switch (wallets.get(principal)) {
      case (?wallet) {
        if (newLastIndex > wallet.lastProcessedIcpTxIndex) {
          wallet.lastProcessedIcpTxIndex := newLastIndex;
        };
      };
      case null {};
    };
  };

  // Type alias for TxId used internally
  type TxId = Common.TxId;

  /// Prepare a withdrawal: deduct from availableE8s optimistically.
  /// Returns the WithdrawalRecord. Caller must finalize (call ledger) and then either
  /// call finalizeWithdrawal (success) or reverseWithdrawal (failure).
  public func prepareWithdrawal(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    withdrawals : List.List<WithdrawalRecord>,
    principal : Common.UserId,
    amountE8s : Nat,
    toAddress : Text,
    canisterId : Principal,
    memoCounter : { var value : Nat64 },
  ) : Common.Result<WithdrawalRecord, Error> {
    if (amountE8s == 0) return #err(#invalidAmount);

    let wallet = getOrCreateWallet(wallets, principal, canisterId, memoCounter);
    if (wallet.availableE8s < amountE8s) return #err(#insufficientBalance);

    // Optimistic deduction
    wallet.availableE8s -= amountE8s;
    wallet.totalWithdrawnE8s += amountE8s;

    let wdId = principal.toText() # "-wd-" # Time.now().toText();
    let record : WithdrawalRecord = {
      id = wdId;
      principal;
      amountE8s;
      toAddress;
      timestamp = Time.now();
      var status = #pending;
      var txId = null;
    };
    withdrawals.add(record);
    #ok(record);
  };

  /// Mark a pending withdrawal as completed with a ledger tx id
  public func finalizeWithdrawal(record : WithdrawalRecord, txId : Text) {
    record.status := #completed;
    record.txId := ?txId;
  };

  /// Reverse a pending withdrawal on ledger failure — refund available balance
  public func reverseWithdrawal(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    record : WithdrawalRecord,
  ) {
    record.status := #failed;
    switch (wallets.get(record.principal)) {
      case (?wallet) {
        wallet.availableE8s += record.amountE8s;
        wallet.totalWithdrawnE8s -= record.amountE8s;
      };
      case null {};
    };
  };

  /// Move amountE8s from availableE8s to escrowedE8s
  public func escrow(
    wallet : WalletRecord,
    amountE8s : Nat,
  ) : Common.Result<(), Error> {
    if (wallet.availableE8s < amountE8s) return #err(#insufficientBalance);
    wallet.availableE8s -= amountE8s;
    wallet.escrowedE8s += amountE8s;
    #ok(());
  };

  /// Move amountE8s from escrowedE8s back to availableE8s
  public func releaseEscrow(
    wallet : WalletRecord,
    amountE8s : Nat,
  ) {
    let actual = Nat.min(wallet.escrowedE8s, amountE8s);
    wallet.escrowedE8s -= actual;
    wallet.availableE8s += actual;
  };

  /// Add to available + totalEarned (creator payout from campaign)
  public func creditEarnings(
    wallet : WalletRecord,
    amountE8s : Nat,
  ) {
    wallet.availableE8s += amountE8s;
    wallet.totalEarnedE8s += amountE8s;
  };

  /// Deduct from escrow without returning to available (used when paying creator)
  public func debitEscrow(
    wallet : WalletRecord,
    amountE8s : Nat,
  ) : Common.Result<(), Error> {
    if (wallet.escrowedE8s < amountE8s) return #err(#insufficientEscrow);
    wallet.escrowedE8s -= amountE8s;
    #ok(());
  };

  /// Aggregate platform stats from all wallets and deposit/withdrawal lists
  public func getPlatformStats(
    wallets : Map.Map<Common.UserId, WalletRecord>,
    deposits : List.List<DepositRecord>,
    withdrawals : List.List<WithdrawalRecord>,
    totalPlatformFeesE8s : Nat,
  ) : PlatformStats {
    var totalDepositsE8s : Nat = 0;
    var totalWithdrawalsE8s : Nat = 0;
    var totalEscrowedE8s : Nat = 0;

    deposits.forEach(func(d) {
      totalDepositsE8s += d.amountE8s;
    });

    withdrawals.forEach(func(w) {
      switch (w.status) {
        case (#completed) { totalWithdrawalsE8s += w.amountE8s };
        case (_) {};
      };
    });

    wallets.forEach(func(_p, w) {
      totalEscrowedE8s += w.escrowedE8s;
    });

    {
      totalWallets = wallets.size();
      totalDepositsE8s;
      totalFeesCollectedE8s = totalPlatformFeesE8s;
      totalWithdrawalsE8s;
      totalEscrowedE8s;
      totalUsers = wallets.size();
    };
  };
};
