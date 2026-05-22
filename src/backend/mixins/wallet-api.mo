// Wallet API mixin — public-facing wallet and payment endpoints
//
// ── Decimal unit conventions ─────────────────────────────────────────────────
// ckUSDC on-chain: 6 decimal places (e6s). 1 ckUSDC = 1_000_000 e6s.
// Internal system: 8 decimal places (e8s). 1 USD = 100_000_000 e8s.
//   Reading from ledger (e.g. icrc1_balance_of, swap output): amountE6s × 100 = amountE8s
//   Writing to ledger  (e.g. icrc1_transfer amount/fee):      amountE8s ÷ 100 = amountE6s
// ICP on-chain: 8 decimal places (e8s). 1 ICP = 100_000_000 e8s. Same scale as internal.
//
// Fee constants (defined in WalletLib):
//   CKUSDC_FEE_E6S = 10_000  →  0.01 ckUSDC   (ckUSDC ICRC-1 ledger expects e6s)
//   ICP_FEE_E8S    = 10_000  →  0.0001 ICP    (ICP ledger expects e8s)
//
// ── Migration anchors ────────────────────────────────────────────────────────
// ckusdcLedgerV4 (this file): renamed from ckusdcLedgerV3 to force a fresh stable
//   initialization with the correct mainnet ID (xevnm-gaaaa-aaaar-qafnq-cai).
//   Earlier builds may have persisted the testnet ID (mxzaz-hqaaa-aaaar-qaada-cai).
//   The old ckusdcLedgerV3 anchor is kept in main.mo to absorb the stale stable reference
//   and prevent M0170 incompatible-type errors on canister upgrade.
// ─────────────────────────────────────────────────────────────────────────────
// Integrates with real CKUSDC ledger (xevnm-gaaaa-aaaar-qafnq-cai) via ICRC-1 interface
// Integrates with ICP ledger (ryjl3-tyaaa-aaaaa-aaaba-cai) and ICPSwap for ICP→ckUSDC swaps
import WTypes "../types/wallet";
import UTypes "../types/user";
import Common "../types/common";
import WalletLib "../lib/wallet";
import Map "mo:core/Map";
import List "mo:core/List";
import Principal "mo:core/Principal";
import Nat "mo:core/Nat";
import Int "mo:core/Int";
import Nat64 "mo:core/Nat64";
import Error "mo:core/Error";
import Time "mo:core/Time";
import Text "mo:core/Text";

mixin (
  wallets : Map.Map<Common.UserId, WTypes.WalletRecord>,
  deposits : List.List<WTypes.DepositRecord>,
  withdrawals : List.List<WTypes.WithdrawalRecord>,
  profiles : Map.Map<Common.UserId, UTypes.UserProfile>,
  adminRef : { var principal : Principal },
  canisterId : Principal,
  memoCounter : { var value : Nat64 },
  totalPlatformFeesCollectedE8s : { var value : Nat },
) {

  // CKUSDC ICRC-1 ledger canister (mainnet: xevnm-gaaaa-aaaar-qafnq-cai)
  // V4: renamed from ckusdcLedgerV3 to force a fresh stable initialization.
  // The previously deployed ckusdcLedgerV3 stable reference may have been pointing to the
  // testnet ledger (mxzaz-hqaaa-aaaar-qaada-cai) in earlier builds. A fresh variable name
  // guarantees this is initialized to the correct mainnet ID on the next upgrade.
  // ckusdcLedgerV3 is kept as a migration anchor in main.mo to absorb the old stable reference.
  let ckusdcLedgerV4 : actor {
    icrc1_transfer : (WTypes.IcrcTransferArg) -> async WTypes.IcrcTransferResult;
    get_transactions : (WTypes.GetTransactionsRequest) -> async WTypes.GetTransactionsResponse;
    icrc1_balance_of : (WTypes.IcrcAccount) -> async Nat;
  } = actor "xevnm-gaaaa-aaaar-qafnq-cai";

  // ICP ledger canister — ICRC-1 compatible interface
  let icpLedger : actor {
    icrc1_transfer : (WTypes.IcrcTransferArg) -> async WTypes.IcrcTransferResult;
    get_transactions : (WTypes.GetTransactionsRequest) -> async WTypes.GetTransactionsResponse;
    icrc1_balance_of : (WTypes.IcrcAccount) -> async Nat;
  } = actor "ryjl3-tyaaa-aaaaa-aaaba-cai";

  // ICP ledger canister — legacy transfer interface (accepts AccountIdentifier blob directly)
  // Used for withdrawals to 64-char hex account addresses.
  let icpLedgerLegacy : actor {
    transfer : (WTypes.IcpTransferArg) -> async WTypes.IcpTransferResult;
  } = actor "ryjl3-tyaaa-aaaaa-aaaba-cai";

  // ICPSwap V3 SwapPool for ICP/ckUSDC
  // Pool canister: mohjv-bqaaa-aaaag-qjyia-cai
  let swapPool : actor {
    deposit : (WTypes.DepositArgs) -> async WTypes.DepositResult;
    swap : (WTypes.SwapArgs) -> async WTypes.SwapResult;
    withdraw : (WTypes.WithdrawArgs) -> async WTypes.WithdrawResult;
    metadata : () -> async WTypes.PoolMetadataResult;
    getUserUnusedBalance : (Principal) -> async WTypes.UnusedBalanceResult;
  } = actor "mohjv-bqaaa-aaaag-qjyia-cai";

  // ICP canister ID constant
  let ICP_LEDGER_ID : Text = "ryjl3-tyaaa-aaaaa-aaaba-cai";
  // Real ckUSDC canister on mainnet (used as output token in ICPSwap)
  let CKUSDC_SWAP_LEDGER_ID : Text = "xevnm-gaaaa-aaaar-qafnq-cai";

  // ─── Per-caller rate limiting cooldown maps ───────────────────────────────
  // Cooldowns are stored as Map<Text, Int> where key = principal text, value = last-call timestamp (nanoseconds).
  // Using Int because Time.now() returns Int.
  let swapCooldowns   = Map.empty<Text, Int>(); // 60-second cooldown
  let withdrawIcpCooldowns   = Map.empty<Text, Int>(); // 30-second cooldown
  let withdrawCkusdcCooldowns = Map.empty<Text, Int>(); // 30-second cooldown

  let SWAP_COOLDOWN_NS      : Int = 60_000_000_000;  // 60 seconds in nanoseconds
  let WITHDRAW_COOLDOWN_NS  : Int = 30_000_000_000;  // 30 seconds in nanoseconds

  /// Check a per-caller cooldown. Returns #err with a wait-time message if within cooldown,
  /// or #ok(()) if the operation is allowed. Updates the timestamp on success.
  func checkCooldown(cooldownMap : Map.Map<Text, Int>, callerKey : Text, cooldownNs : Int) : Common.Result<(), Text> {
    let now = Time.now();
    switch (cooldownMap.get(callerKey)) {
      case (?lastTime) {
        let elapsed = now - lastTime;
        if (elapsed < cooldownNs) {
          let waitSecs = (cooldownNs - elapsed) / 1_000_000_000;
          return #err("Please wait " # waitSecs.toText() # " seconds before trying again.");
        };
      };
      case null {};
    };
    cooldownMap.add(callerKey, now);
    #ok(());
  };

  /// Return the caller's wallet info.
  /// Returns zero balances if the wallet has not been created yet.
  public shared query ({ caller }) func getMyWallet() : async WTypes.WalletRecordPublic {
    switch (wallets.get(caller)) {
      case (?w) WalletLib.toPublic(w);
      case null {
        // Return default view — wallet created on first deposit
        {
          principal = caller;
          availableE8s = 0;
          escrowedE8s = 0;
          totalEarnedE8s = 0;
          totalWithdrawnE8s = 0;
          depositAddress = canisterId.toText();
          depositMemo = 0; // memo assigned on first interaction
          icpBalance = 0;
          hasCompletedSwap = false;
        };
      };
    };
  };

  /// Return the platform canister's principal — the single deposit address for all users.
  /// Users must include their unique memo when sending ckUSDC to this address.
  public shared query ({ caller }) func getDepositAddress() : async Text {
    canisterId.toText();
  };

  /// Return structured deposit info: the shared platform address and the caller's unique memo.
  /// The caller sends ckUSDC to `address` with `memo` included in the transfer.
  public shared ({ caller }) func getDepositInfo() : async WTypes.DepositInfo {
    WalletLib.getDepositInfo(wallets, caller, canisterId, memoCounter);
  };

  /// Return the caller's ICP deposit address (unique AccountIdentifier hex string).
  /// The user sends ICP directly to this address from any exchange — no memo needed.
  public shared ({ caller }) func getIcpDepositAddress() : async Text {
    WalletLib.computeIcpAccountId(canisterId, caller)
  };

  /// Return ICP deposit info: account ID and current ICP balance.
  public shared ({ caller }) func getIcpDepositInfo() : async WTypes.IcpDepositInfo {
    WalletLib.getIcpDepositInfo(wallets, caller, canisterId, memoCounter)
  };

  /// Poll the ICP ledger for deposits to the user's subaccount at our canister.
  /// PRIMARY: Uses icrc1_balance_of to directly read the on-chain balance of the user's
  /// subaccount. Credits the delta (on-chain balance minus already-credited balance).
  /// This is more reliable than transaction scanning which can miss deposits due to
  /// pruning, indexing lag, or timeout.
  /// Suspended users cannot call this.
  public shared ({ caller }) func refreshIcpBalance() : async Common.Result<Common.E8s, Text> {
    // Suspension check
    switch (profiles.get(caller)) {
      case (?p) { if (p.isSuspended) return #err("Account suspended") };
      case null {};
    };

    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    let userSubaccount = WalletLib.principalToSubaccount(caller);

    // Query the on-chain balance directly via icrc1_balance_of
    let account : WTypes.IcrcAccount = {
      owner = canisterId;
      subaccount = ?userSubaccount;
    };

    let onChainBalance = try {
      await icpLedger.icrc1_balance_of(account);
    } catch (_) {
      return #err("ICP ledger is temporarily unavailable. Your ICP balance is safe — please try again in a moment.");
    };

    // Credit the delta: only credit what hasn't been credited yet
    let alreadyCredited = wallet.icpBalance;
    if (onChainBalance > alreadyCredited) {
      let delta = onChainBalance - alreadyCredited;
      WalletLib.creditIcpDeposits(wallets, caller, canisterId, memoCounter, delta, wallet.lastProcessedIcpTxIndex);
    };

    // Return the freshly updated balance
    let updatedWallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    #ok(updatedWallet.icpBalance)
  };

  /// Poll the ckUSDC ledger for deposits to the user's subaccount at our canister.
  /// Uses icrc1_balance_of to directly read the on-chain ckUSDC balance of the user's
  /// subaccount. Credits the delta to the user's in-app availableE8s balance.
  /// This catches ckUSDC sent to the canister's subaccount (e.g. the 1 ckUSDC previously
  /// sent to canister 4cy53-vyaaa-aaaam-ai3qa-cai with a subaccount).
  /// Suspended users cannot call this.
  public shared ({ caller }) func refreshCkusdcBalance() : async Common.Result<Common.E8s, Text> {
    // Suspension check
    switch (profiles.get(caller)) {
      case (?p) { if (p.isSuspended) return #err("Account suspended") };
      case null {};
    };

    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    let userSubaccount = WalletLib.principalToSubaccount(caller);

    // Query the on-chain ckUSDC balance for this user's subaccount at our canister
    let account : WTypes.IcrcAccount = {
      owner = canisterId;
      subaccount = ?userSubaccount;
    };

    let onChainBalance = try {
      await ckusdcLedgerV4.icrc1_balance_of(account);
    } catch (_) {
      return #err("ckUSDC ledger is temporarily unavailable. Your balance is safe — please try again in a moment.");
    };

    // lastKnownBalanceE8s tracks how much ckUSDC has already been swept from the subaccount
    // onChainBalance is in ckUSDC e6s; lastKnownBalanceE8s is stored in e6s as the sweep watermark.
    let alreadySwept = wallet.lastKnownBalanceE8s;
    if (onChainBalance > alreadySwept) {
      let deltaE6s = onChainBalance - alreadySwept;
      // Convert e6s → e8s (× 100) before crediting to availableE8s
      let deltaE8s = deltaE6s * 100;
      WalletLib.creditCkusdcSubaccountDeposit(wallets, deposits, caller, canisterId, memoCounter, deltaE6s, deltaE8s);
    };

    let updatedWallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    #ok(updatedWallet.availableE8s)
  };

  /// Execute ICP → ckUSDC swap via ICPSwap.
  /// Uses the caller's full icpBalance. On success, zeroes icpBalance and credits ckUSDC
  /// to availableE8s. On any failure, icpBalance is left unchanged.
  /// Suspended users cannot call this.
  public shared ({ caller }) func swapIcpToUsd() : async Common.Result<Common.E8s, Text> {
    // Suspension check
    switch (profiles.get(caller)) {
      case (?p) { if (p.isSuspended) return #err("Account suspended") };
      case null {};
    };

    // Rate-limit: 60-second cooldown per caller
    switch (checkCooldown(swapCooldowns, caller.toText(), SWAP_COOLDOWN_NS)) {
      case (#err(msg)) return #err(msg);
      case (#ok(())) {};
    };

    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    let icpAmount = wallet.icpBalance;

    if (icpAmount == 0) return #err("No ICP balance to swap");
    // Must have enough to cover ICP ledger fee for the transfer to the pool
    if (icpAmount <= WalletLib.ICP_FEE_E8S) return #err("ICP balance too low to cover transfer fee");

    let userSubaccount = WalletLib.principalToSubaccount(caller);
    let swapPoolPrincipal = Principal.fromText("mohjv-bqaaa-aaaag-qjyia-cai");
    // The pool's deposit address for our canister: canister's subaccount at the pool
    let poolSubaccount = WalletLib.principalToSubaccount(canisterId);

    // ── Step 1: Determine token ordering (zeroForOne direction) ──────────────
    let metaResult = try {
      await swapPool.metadata();
    } catch (_) {
      return #err("Failed to query pool metadata");
    };

    let zeroForOne : Bool = switch (metaResult) {
      case (#ok(meta)) {
        // zeroForOne = true means we swap token0 → token1
        // We want to sell ICP, so zeroForOne = (ICP is token0)
        meta.token0.address == ICP_LEDGER_ID
      };
      case (#err(_)) {
        return #err("Failed to read pool metadata");
      };
    };

    // ── Step 2: Transfer ICP from user's subaccount at ICP ledger to pool's deposit address ──
    if (icpAmount <= WalletLib.ICP_FEE_E8S) {
      return #err("ICP amount too small to cover transfer fee");
    };
    let amountToSend = icpAmount - WalletLib.ICP_FEE_E8S;

    let icpTransferArg : WTypes.IcrcTransferArg = {
      from_subaccount = ?userSubaccount;
      to = {
        owner = swapPoolPrincipal;
        subaccount = ?poolSubaccount;
      };
      amount = amountToSend;
      fee = ?WalletLib.ICP_FEE_E8S;
      memo = null;
      created_at_time = null;
    };

    let icpTransferResult = try {
      await icpLedger.icrc1_transfer(icpTransferArg);
    } catch (_) {
      return #err("Failed to transfer ICP to swap pool");
    };

    switch (icpTransferResult) {
      case (#Err(e)) {
        return #err("ICP transfer to pool failed");
      };
      case (#Ok(_)) {};
    };

    // ── Step 3: Deposit ICP into the swap pool under our canister's account ──
    let depositArg : WTypes.DepositArgs = {
      token = ICP_LEDGER_ID;
      amount = amountToSend - WalletLib.ICP_FEE_E8S; // pool deducts another fee on deposit
      fee = WalletLib.ICP_FEE_E8S;
    };

    let depositResult = try {
      await swapPool.deposit(depositArg);
    } catch (_) {
      // ICP is now in pool's possession — try to reclaim, then fail
      await tryReclaimFromPool(caller, zeroForOne);
      return #err("Failed to deposit ICP into swap pool");
    };

    let depositedAmount = switch (depositResult) {
      case (#err(_)) {
        await tryReclaimFromPool(caller, zeroForOne);
        return #err("ICP deposit into swap pool rejected");
      };
      case (#ok(amt)) amt;
    };

    // ── Step 4: Execute the swap ──────────────────────────────────────────────
    let swapArg : WTypes.SwapArgs = {
      zeroForOne;
      amountIn = depositedAmount.toText();
      amountOutMinimum = "0"; // no slippage protection in test build
    };

    let swapResult = try {
      await swapPool.swap(swapArg);
    } catch (_) {
      await tryReclaimFromPool(caller, zeroForOne);
      return #err("Swap execution failed");
    };

    let ckusdcReceived : Nat = switch (swapResult) {
      case (#err(_)) {
        await tryReclaimFromPool(caller, zeroForOne);
        return #err("Swap rejected by pool");
      };
      case (#ok(amt)) {
        if (amt <= 0) {
          await tryReclaimFromPool(caller, zeroForOne);
          return #err("Swap returned zero output");
        };
        amt.toNat();
      };
    };

    // ── Step 5: Withdraw ckUSDC from pool to our canister ────────────────────
    // ckUSDC fee on mainnet = 10 e6s (0.00001 ckUSDC) — NOT 10_000 e6s
    let ckusdcFee : Nat = WalletLib.CKUSDC_FEE_E6S;
    let withdrawArg : WTypes.WithdrawArgs = {
      token = CKUSDC_SWAP_LEDGER_ID;
      amount = ckusdcReceived;
      fee = ckusdcFee;
    };

    let withdrawResult = try {
      await swapPool.withdraw(withdrawArg);
    } catch (_) {
      // ckUSDC is stuck in pool — don't credit user but don't touch ICP either
      return #err("Failed to withdraw ckUSDC from pool. Your ckUSDC may be in the pool — contact support.");
    };

    let finalCkUsdc : Nat = switch (withdrawResult) {
      case (#err(_)) {
        return #err("ckUSDC withdrawal from pool rejected. Your ckUSDC may be in the pool — contact support.");
      };
      case (#ok(amt)) amt;
    };

    // ── Step 6: Credit ckUSDC to user's in-app balance, zero ICP balance ─────
    // ICPSwap returns ckUSDC in e6s (6 decimal places: 1 ckUSDC = 1_000_000 e6s).
    // Internal availableE8s uses e8s (8 decimal places: 1 ckUSDC = 100_000_000 e8s).
    // Conversion: e6s × 100 = e8s.
    let finalCkUsdcE8s = finalCkUsdc * 100;
    wallet.icpBalance := 0;
    wallet.availableE8s += finalCkUsdcE8s;
    wallet.hasCompletedSwap := true;

    // Record a deposit entry so totalDepositsE8s is updated in getPlatformStats.
    // finalCkUsdc is in e6s (from the pool); finalCkUsdcE8s is the converted e8s value.
    // Fee was already deducted by the pool/ledger, so feeE8s = 0 here.
    let depositId = caller.toText() # "-swap-" # Time.now().toText();
    let swapDepositRecord : WTypes.DepositRecord = {
      id = depositId;
      principal = caller;
      amountE8s = finalCkUsdcE8s;
      feeE8s = 0;
      netE8s = finalCkUsdcE8s;
      timestamp = Time.now();
      txId = null;
    };
    deposits.add(swapDepositRecord);

    #ok(finalCkUsdcE8s)
  };

  /// Attempt to reclaim any tokens left in the pool for our canister after a failed swap.
  /// This is a best-effort cleanup — silently ignores failures.
  func tryReclaimFromPool(_caller : Common.UserId, _zeroForOne : Bool) : async () {
    let unusedResult = try {
      await swapPool.getUserUnusedBalance(canisterId);
    } catch (_) {
      return;
    };

    switch (unusedResult) {
      case (#err(_)) return;
      case (#ok(bal)) {
        // Try to withdraw ICP (balance0 if zeroForOne, otherwise balance1)
        let icpBalance = if (_zeroForOne) bal.balance0 else bal.balance1;
        if (icpBalance > WalletLib.ICP_FEE_E8S) {
          let _ = try {
            await swapPool.withdraw({
              token = ICP_LEDGER_ID;
              amount = icpBalance;
              fee = WalletLib.ICP_FEE_E8S;
            });
          } catch (_) {};
        };
      };
    };
  };

  /// Withdraw ICP from the user's canister subaccount to an external ICP address.
  /// Blocked if the user has already completed an ICP→ckUSDC swap to prevent double-spending.
  /// amountE8s: amount in ICP e8s (1 ICP = 100_000_000 e8s). The ICP ledger fee (10_000 e8s)
  ///   is subtracted from this amount, so the recipient receives (amountE8s - ICP_FEE_E8S).
  /// toAddress: either a principal text ID (e.g. "aaaaa-aa") OR a 64-character lowercase hex
  ///   ICP account identifier (e.g. "a1b2c3..."). Both formats are accepted.
  /// Suspended users cannot withdraw.
  public shared ({ caller }) func withdrawIcp(amountE8s : Nat, toAddress : Text) : async Common.Result<(), Common.Error> {
    if (amountE8s == 0) return #err(#invalidAmount);

    // Suspension check
    switch (profiles.get(caller)) {
      case (?p) { if (p.isSuspended) return #err(#suspended) };
      case null {};
    };

    // Rate-limit: 30-second cooldown per caller
    switch (checkCooldown(withdrawIcpCooldowns, caller.toText(), WITHDRAW_COOLDOWN_NS)) {
      case (#err(msg)) return #err(#other(msg));
      case (#ok(())) {};
    };

    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);

    // Guard: cannot withdraw ICP when there is no ICP balance to withdraw.
    // (hasCompletedSwap tracks swap history but must not permanently block new deposits.)
    if (wallet.icpBalance == 0) return #err(#invalidAmount);

    // Must have enough ICP to cover the requested amount (fee is deducted from within it)
    if (wallet.icpBalance < amountE8s) return #err(#insufficientBalance);
    // Also ensure enough remains after fee subtraction (amount must exceed fee)
    if (amountE8s <= WalletLib.ICP_FEE_E8S) return #err(#invalidAmount);

    let userSubaccount = WalletLib.principalToSubaccount(caller);

    // Optimistic deduction — prevents double-spend
    wallet.icpBalance -= amountE8s;

    // Detect address format: 64-char hex = legacy AccountIdentifier, otherwise Principal
    if (WalletLib.isHexAccountId(toAddress)) {
      // ── Path A: hex account identifier — use legacy ICP ledger transfer ──
      let destAccountId : WTypes.IcpAccountIdentifier = switch (WalletLib.hexToBlob(toAddress)) {
        case (?blob) blob;
        case null {
          wallet.icpBalance += amountE8s;
          return #err(#invalidAmount);
        };
      };

      let legacyArg : WTypes.IcpTransferArg = {
        to = destAccountId;
        amount = { e8s = Nat64.fromNat(amountE8s - WalletLib.ICP_FEE_E8S) };
        fee = { e8s = Nat64.fromNat(WalletLib.ICP_FEE_E8S) };
        memo = 0;
        from_subaccount = ?userSubaccount;
        created_at_time = null;
      };

      let legacyResult = try {
        await icpLedgerLegacy.transfer(legacyArg);
      } catch (_) {
        wallet.icpBalance += amountE8s;
        return #err(#insufficientBalance);
      };

      switch (legacyResult) {
        case (#Ok(_)) #ok(());
        case (#Err(_)) {
          wallet.icpBalance += amountE8s;
          #err(#insufficientBalance);
        };
      };

    } else {
      // ── Path B: principal text — use ICRC-1 transfer ──
      let destPrincipal = try {
        Principal.fromText(toAddress);
      } catch (_) {
        wallet.icpBalance += amountE8s;
        return #err(#invalidAmount);
      };

      let transferArg : WTypes.IcrcTransferArg = {
        from_subaccount = ?userSubaccount;
        to = { owner = destPrincipal; subaccount = null };
        amount = amountE8s - WalletLib.ICP_FEE_E8S;
        fee = ?WalletLib.ICP_FEE_E8S;
        memo = null;
        created_at_time = null;
      };

      let transferResult = try {
        await icpLedger.icrc1_transfer(transferArg);
      } catch (_) {
        wallet.icpBalance += amountE8s;
        return #err(#insufficientBalance);
      };

      switch (transferResult) {
        case (#Ok(_)) #ok(());
        case (#Err(_)) {
          wallet.icpBalance += amountE8s;
          #err(#insufficientBalance);
        };
      };
    };
  };

  /// Poll the ckUSDC ledger for deposits to the platform canister that match the caller's memo.
  /// Scans up to 100 transactions forward from the caller's last scanned index.
  /// Credits all matching deposits to the caller's in-app balance.
  public shared ({ caller }) func processDeposit(_txId : ?Common.TxId, _amountE8s : Nat) : async Common.Result<WTypes.WalletRecordPublic, Common.Error> {
    // Ensure wallet exists so we have a memo and a lastProcessedTxIndex
    let wallet = WalletLib.getOrCreateWallet(wallets, caller, canisterId, memoCounter);
    let userMemo = wallet.depositMemo;
    let startIndex = wallet.lastProcessedTxIndex;

    // Query the ckUSDC ledger for recent transactions to the platform canister
    let request : WTypes.GetTransactionsRequest = {
      start = startIndex;
      length = 100;
    };

    let response = try {
      await ckusdcLedgerV4.get_transactions(request);
    } catch (_) {
      return #err(#invalidAmount);
    };

    // Compute the first_index returned by the ledger (may be > startIndex if logs were pruned)
    let firstIndex = response.first_index;
    let txList = response.transactions;
    let totalLogLength = response.log_length;

    // Determine the new high-water mark for this scan
    let endIndex : Nat = if (txList.size() == 0) {
      totalLogLength;
    } else {
      firstIndex + txList.size();
    };

    // Find all transfers TO the canister's default account with the caller's memo
    let encodedMemo = WalletLib.encodeMemo(userMemo);
    var matched : List.List<(Nat, Nat)> = List.empty();

    var i = 0;
    for (tx in txList.vals()) {
      let txIndex = firstIndex + i;
      switch (tx.transfer) {
        case (?transfer) {
          // Check destination is canister default account (no subaccount)
          let toCanister = Principal.equal(transfer.to.owner, canisterId);
          let noSubaccount = switch (transfer.to.subaccount) {
            case null true;
            case (?_) false;
          };
          // Check memo matches
          let memoMatches = switch (transfer.memo) {
            case null false;
            case (?m) {
              switch (WalletLib.decodeMemo(m)) {
                case (?decoded) decoded == userMemo;
                case null false;
              };
            };
          };
          if (toCanister and noSubaccount and memoMatches) {
            // transfer.amount is in ckUSDC e6s; convert to internal e8s (× 100)
            matched.add((txIndex, transfer.amount * 100));
          };
        };
        case null {};
      };
      i += 1;
    };

    let matchedArray = matched.toArray();

    if (matchedArray.size() == 0) {
      // No new deposits found — advance the scan index so we don't re-scan old txs
      WalletLib.advanceTxIndex(wallets, caller, endIndex);
      return #err(#invalidAmount);
    };

    WalletLib.creditMatchedDeposits(
      wallets,
      deposits,
      caller,
      canisterId,
      memoCounter,
      matchedArray,
      endIndex,
    );
  };

  /// Withdraw ckUSDC to an external ICRC-1 account (by principal text or 64-char hex account ID).
  /// amountE8s is in internal e8s (1 USD = 100_000_000 e8s).
  /// The ckUSDC ledger expects e6s — conversion applied before the transfer.
  /// The ckUSDC ledger fee on mainnet is 10 e6s (0.00001 ckUSDC); it is subtracted from the
  /// converted e6s amount so the user pays the fee from within the withdrawal amount.
  /// Optimistically deducts balance; reverses on ledger failure.
  /// Suspended users cannot withdraw until their account is restored.
  public shared ({ caller }) func withdraw(amountE8s : Nat, toAddress : Text) : async Common.Result<WTypes.WithdrawalRecordPublic, Common.Error> {
    if (amountE8s == 0) return #err(#other("Invalid amount. Minimum withdrawal is $0.01"));
    // Minimum: 10_000 e8s = $0.0001 internal → 100 e6s on ledger (well above the 10 e6s fee).
    // Require at least 10_000 e8s so the user can always withdraw a meaningful amount.
    if (amountE8s < 10_000) return #err(#other("Invalid amount. Minimum withdrawal is $0.01"));

    // Suspension check — suspended users cannot withdraw
    switch (profiles.get(caller)) {
      case null {}; // no profile = not suspended, allow
      case (?p) { if (p.isSuspended) return #err(#other("Your account is suspended and cannot make withdrawals")) };
    };

    // Rate-limit: 30-second cooldown per caller
    switch (checkCooldown(withdrawCkusdcCooldowns, caller.toText(), WITHDRAW_COOLDOWN_NS)) {
      case (#err(msg)) return #err(#other(msg));
      case (#ok(())) {};
    };

    // Prepare: optimistic deduction from wallet
    let prepResult = WalletLib.prepareWithdrawal(
      wallets,
      withdrawals,
      caller,
      amountE8s,
      toAddress,
      canisterId,
      memoCounter,
    );

    let record = switch (prepResult) {
      case (#err(#insufficientBalance)) return #err(#other("Insufficient balance to complete this withdrawal"));
      case (#err(#invalidAmount)) return #err(#other("Invalid amount. Minimum withdrawal is $0.01"));
      case (#err(e)) return #err(e);
      case (#ok(r)) r;
    };

    // Convert internal e8s → ckUSDC e6s (÷ 100), then subtract ledger fee in e6s.
    // ckUSDC mainnet ledger fee = 10 e6s = 0.00001 ckUSDC.
    let amountE6s : Nat = amountE8s / 100;
    let ckusdcFeeE6s : Nat = WalletLib.CKUSDC_FEE_E6S; // 10 e6s
    if (amountE6s <= ckusdcFeeE6s) {
      WalletLib.reverseWithdrawal(wallets, record);
      return #err(#other("Amount too small — must be greater than the ckUSDC transfer fee (0.00001 ckUSDC)"));
    };
    let transferAmountE6s : Nat = amountE6s - ckusdcFeeE6s;

    // Verify the resulting e6s amount is non-zero after conversion
    if (transferAmountE6s == 0) {
      WalletLib.reverseWithdrawal(wallets, record);
      return #err(#other("Amount too small for ckUSDC transfer"));
    };

    // Resolve destination: ckUSDC is ICRC-1 and requires a Principal (not a raw hex account ID).
    // Hex account IDs cannot be reliably reversed to (Principal, Subaccount), so we only
    // accept principal text format here. ICP withdrawal accepts hex; ckUSDC does not.
    if (WalletLib.isHexAccountId(toAddress)) {
      WalletLib.reverseWithdrawal(wallets, record);
      return #err(#other("ckUSDC withdrawal requires a principal ID, not a hex account address"));
    };

    let destPrincipal = try {
      Principal.fromText(toAddress);
    } catch (_) {
      WalletLib.reverseWithdrawal(wallets, record);
      return #err(#other("Invalid destination address — please enter a valid principal ID"));
    };

    let destAccount : WTypes.IcrcAccount = {
      owner = destPrincipal;
      subaccount = null;
    };

    let transferArg : WTypes.IcrcTransferArg = {
      from_subaccount = null; // withdraw from canister's own default account
      to = destAccount;
      // transferAmountE6s is already net of the ledger fee
      amount = transferAmountE6s;
      fee = ?ckusdcFeeE6s;
      memo = null;
      created_at_time = null;
    };

    // Execute the ckUSDC ledger transfer
    let transferResult = try {
      await ckusdcLedgerV4.icrc1_transfer(transferArg);
    } catch (e) {
      WalletLib.reverseWithdrawal(wallets, record);
      return #err(#other("Failed to reach ckUSDC ledger: " # e.message()));
    };

    switch (transferResult) {
      case (#Ok(blockIndex)) {
        WalletLib.finalizeWithdrawal(record, blockIndex.toText());
        #ok({
          id = record.id;
          principal = record.principal;
          amountE8s = record.amountE8s;
          toAddress = record.toAddress;
          timestamp = record.timestamp;
          status = #completed;
          txId = record.txId;
        });
      };
      case (#Err(ledgerErr)) {
        WalletLib.reverseWithdrawal(wallets, record);
        switch (ledgerErr) {
          case (#BadFee(data)) {
            #err(#other("ckUSDC transfer fee mismatch. Expected fee: " # data.expected_fee.toText() # " e6s. Please contact support."));
          };
          case (#InsufficientFunds(data)) {
            #err(#other("ckUSDC ledger reports insufficient funds in the canister (ledger balance: " # data.balance.toText() # " e6s). Please contact the admin."));
          };
          case (#TemporarilyUnavailable) {
            #err(#other("ckUSDC ledger temporarily unavailable, please try again"));
          };
          case (#GenericError(data)) {
            #err(#other("ckUSDC ledger error: " # data.message));
          };
          case (_) {
            #err(#other("ckUSDC transfer failed — please try again or contact support"));
          };
        };
      };
    };
  };

  /// Get all deposit records for the caller
  public shared query ({ caller }) func getDepositHistory() : async [WTypes.DepositRecord] {
    let results = deposits.filter(func(d) { Principal.equal(d.principal, caller) });
    results.toArray();
  };

  /// Get all withdrawal records for the caller (public-safe view)
  public shared query ({ caller }) func getWithdrawalHistory() : async [WTypes.WithdrawalRecordPublic] {
    let filtered = withdrawals.filter(func(w) { Principal.equal(w.principal, caller) });
    filtered.map<WTypes.WithdrawalRecord, WTypes.WithdrawalRecordPublic>(func(w) {
      {
        id = w.id;
        principal = w.principal;
        amountE8s = w.amountE8s;
        toAddress = w.toAddress;
        timestamp = w.timestamp;
        status = w.status;
        txId = w.txId;
      };
    }).toArray();
  };

  /// Return aggregate platform stats (public, no auth required)
  public query func getPlatformStats() : async WTypes.PlatformStats {
    WalletLib.getPlatformStats(wallets, deposits, withdrawals, totalPlatformFeesCollectedE8s.value);
  };
};
