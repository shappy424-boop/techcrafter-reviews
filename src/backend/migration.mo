// Migration: Marketplace → Tech Review Site
// Consumes all old marketplace stable fields and produces empty state.
// The new actor uses enhanced orthogonal persistence with no stable variables.
module {
  // ── Old type aliases (from .old/src/backend/dist/backend.most) ─────────────
  type Nat_ = Nat;
  type Int_ = Int;
  type Bool_ = Bool;
  type Principal_ = Principal;
  type Text_ = Text;

  // Generic internal tree node shapes (opaque — we just need the types to match)
  type Data_<T> = { var count : Nat_; elements : [var ?T] };
  type DataKV_<K, V> = { var count : Nat_; kvs : [var ?(K, V)] };
  type Leaf_<T> = { data : Data_<T> };
  type LeafKV_<K, V> = { data : DataKV_<K, V> };
  type Internal_<T> = { children : [var ?Node_<T>]; data : Data_<T> };
  type InternalKV_<K, V> = { children : [var ?NodeKV_<K, V>]; data : DataKV_<K, V> };
  type Node_<T> = { #internal : Internal_<T>; #leaf : Leaf_<T> };
  type NodeKV_<K, V> = { #internal : InternalKV_<K, V>; #leaf : LeafKV_<K, V> };

  type Map_<K, V> = { var root : NodeKV_<K, V>; var size : Nat_ };
  type Set_<T> = { var root : Node_<T>; var size : Nat_ };
  type Queue_<T> = {
    var blockIndex : Nat_;
    var blocks : [var [var ?T]];
    var elementIndex : Nat_
  };

  // ── Old domain types ────────────────────────────────────────────────────────
  type UserId = Principal_;
  type Timestamp = Int_;
  type E8s = Nat_;
  type CampaignId = Text_;
  type SubmissionId = Text_;
  type TxId = Text_;
  type MessageId = Nat_;
  type Nat64_ = Nat64;

  type ConnectedAccount = { platform : Text_; url : Text_ };
  type UserProfile = {
    var avatarUrl : ?Text_;
    var bio : Text_;
    var connectedAccounts : [ConnectedAccount];
    createdAt : Timestamp;
    var headline : Text_;
    var isAdmin : Bool_;
    var isSuspended : Bool_;
    var messagePricingE8s : Nat_;
    principal : UserId;
    var suspensionReason : ?Text_;
    var username : Text_
  };
  type CampaignInstructions = {
    additionalNotes : ?Text_;
    audienceTarget : ?Text_;
    brandName : Text_;
    brandingRules : Text_;
    callToAction : ?Text_;
    clipLength : ?Text_;
    clipType : ?Text_;
    exampleClips : ?Text_;
    excludedContent : ?Text_;
    hashtags : ?Text_;
    legalRestrictions : ?Text_;
    mediaFolderLink : ?Text_;
    objective : Text_;
    sourceContentLink : ?Text_;
    thumbnailGuidance : ?Text_;
    toneGuidance : ?Text_
  };
  type CampaignStatus = { #active; #closed; #closing; #pendingReview };
  type CampaignType = { #clippingOnly; #hybrid; #originalContentOnly };
  type Campaign = {
    advertiserId : UserId;
    var budgetE8s : E8s;
    var campaignType : CampaignType;
    var cpmE8s : E8s;
    createdAt : Timestamp;
    var eligiblePlatforms : [Text_];
    var escrowE8s : E8s;
    id : CampaignId;
    var imageUrl : ?Text_;
    var instructions : CampaignInstructions;
    var isPublic : Bool_;
    var minViewsPerSubmission : Nat_;
    var platformFeeE8s : E8s;
    var rejectionReason : ?Text_;
    var spentE8s : E8s;
    var status : CampaignStatus;
    var submissionFeeE8s : E8s;
    var summary : Text_;
    var title : Text_;
    var updatedAt : Timestamp
  };
  type VideoStatus = { #approved; #pending; #rejected };
  type RejectionReason = {
    #brokenLink;
    #didNotFollowInstructions;
    #duplicateContent;
    #insufficientEscrow;
    #missingBranding;
    #other : Text_;
    #suspiciousViews;
    #wrongContent;
    #wrongPlatform
  };
  type VideoItem = {
    var payoutE8s : E8s;
    var rejectionReason : ?RejectionReason;
    var status : VideoStatus;
    url : Text_;
    viewCount : Nat_
  };
  type SubmissionStatus = { #approved; #partiallyApproved; #pending; #rejected };
  type Submission = {
    campaignId : CampaignId;
    creatorId : UserId;
    var estimatedPayoutE8s : E8s;
    id : SubmissionId;
    var reviewedAt : ?Timestamp;
    var status : SubmissionStatus;
    submittedAt : Timestamp;
    var totalViews : Nat_;
    var videos : [VideoItem]
  };
  type FlagStatus = { #active; #dismissed };
  type FlagReport = {
    flaggedByUserId : UserId;
    flaggedUserId : UserId;
    id : Nat_;
    reason : Text_;
    var status : FlagStatus;
    timestamp : Timestamp
  };
  type AppealStatus = { #approved; #pending; #rejected };
  type Appeal = {
    var adminNote : ?Text_;
    createdAt : Timestamp;
    id : Nat_;
    message : Text_;
    var resolvedAt : ?Timestamp;
    var status : AppealStatus;
    userId : UserId
  };
  type AdjustmentRecordV1 = {
    adjustmentType : { #credit; #transfer };
    adminId : UserId;
    amountE8s : E8s;
    fromUserId : ?UserId;
    id : Nat_;
    reason : Text_;
    targetUserId : UserId;
    timestamp : Int_
  };
  type AdjustmentRecord = {
    adjustmentType : { #credit; #deduction; #transfer };
    adminId : UserId;
    amountE8s : Int_;
    fromUserId : ?UserId;
    id : Nat_;
    reason : Text_;
    targetUserId : UserId;
    timestamp : Int_
  };
  type ChatMessage = {
    authorId : UserId;
    content : Text_;
    id : Nat_;
    timestamp : Timestamp
  };
  type Message = {
    content : Text_;
    id : MessageId;
    var isRead : Bool_;
    messageFeeE8s : Nat_;
    recipientId : UserId;
    senderId : UserId;
    timestamp : Timestamp
  };
  type WalletRecordV1 = {
    var availableE8s : E8s;
    depositAddress : Text_;
    var escrowedE8s : E8s;
    var lastKnownBalanceE8s : E8s;
    principal : UserId;
    var totalEarnedE8s : E8s;
    var totalWithdrawnE8s : E8s
  };
  type WalletRecordV2 = {
    var availableE8s : E8s;
    depositAddress : Text_;
    depositMemo : Nat64_;
    var escrowedE8s : E8s;
    var lastKnownBalanceE8s : E8s;
    var lastProcessedTxIndex : Nat_;
    principal : UserId;
    var totalEarnedE8s : E8s;
    var totalWithdrawnE8s : E8s
  };
  type WalletRecordV3 = {
    var availableE8s : E8s;
    depositAddress : Text_;
    depositMemo : Nat64_;
    var escrowedE8s : E8s;
    var icpBalance : E8s;
    var lastKnownBalanceE8s : E8s;
    var lastProcessedIcpTxIndex : Nat_;
    var lastProcessedTxIndex : Nat_;
    principal : UserId;
    var totalEarnedE8s : E8s;
    var totalWithdrawnE8s : E8s
  };
  type WalletRecord = {
    var availableE8s : E8s;
    depositAddress : Text_;
    depositMemo : Nat64_;
    var escrowedE8s : E8s;
    var hasCompletedSwap : Bool_;
    var icpBalance : E8s;
    var lastKnownBalanceE8s : E8s;
    var lastProcessedIcpTxIndex : Nat_;
    var lastProcessedTxIndex : Nat_;
    principal : UserId;
    var totalEarnedE8s : E8s;
    var totalWithdrawnE8s : E8s
  };
  type WithdrawalStatus = { #completed; #failed; #pending };
  type WithdrawalRecord = {
    amountE8s : E8s;
    id : Text_;
    principal : UserId;
    var status : WithdrawalStatus;
    timestamp : Timestamp;
    toAddress : Text_;
    var txId : ?TxId
  };
  type DepositRecord = {
    amountE8s : E8s;
    feeE8s : E8s;
    id : Text_;
    netE8s : E8s;
    principal : UserId;
    timestamp : Timestamp;
    txId : ?TxId
  };

  // Ledger actor types (opaque — just need the stable reference shape)
  type IcrcAccount = { owner : Principal_; subaccount : ?Blob };
  type IcrcTransferArg = {
    amount : Nat_;
    created_at_time : ?Nat64_;
    fee : ?Nat_;
    from_subaccount : ?Blob;
    memo : ?Blob;
    to : IcrcAccount
  };
  type IcrcTransferError = {
    #BadBurn : { min_burn_amount : Nat_ };
    #BadFee : { expected_fee : Nat_ };
    #CreatedInFuture : { ledger_time : Nat64_ };
    #Duplicate : { duplicate_of : Nat_ };
    #GenericError : { error_code : Nat_; message : Text_ };
    #InsufficientFunds : { balance : Nat_ };
    #TemporarilyUnavailable;
    #TooOld
  };
  type IcrcTransferResult = { #Err : IcrcTransferError; #Ok : Nat_ };
  type GetTransactionsRequest = { length : Nat_; start : Nat_ };
  type IcrcTransfer = {
    amount : Nat_;
    created_at_time : ?Nat64_;
    fee : ?Nat_;
    from : IcrcAccount;
    memo : ?Blob;
    to : IcrcAccount
  };
  type Transaction = {
    approve : ?{
      amount : Nat_;
      created_at_time : ?Nat64_;
      expires_at : ?Nat64_;
      fee : ?Nat_;
      from : IcrcAccount;
      memo : ?Blob;
      spender : IcrcAccount
    };
    burn : ?{
      amount : Nat_;
      created_at_time : ?Nat64_;
      from : IcrcAccount;
      memo : ?Blob
    };
    kind : Text_;
    mint : ?{
      amount : Nat_;
      created_at_time : ?Nat64_;
      memo : ?Blob;
      to : IcrcAccount
    };
    timestamp : Nat64_;
    transfer : ?IcrcTransfer
  };
  type GetTransactionsResponse = {
    archived_transactions : [{ length : Nat_; start : Nat_ }];
    first_index : Nat_;
    log_length : Nat_;
    transactions : [Transaction]
  };
  type SwapPoolError = {
    #CommonError;
    #Expired;
    #InsufficientFunds;
    #InternalError : Text_;
    #InvalidToken : Text_;
    #NotAllowed;
    #SlippageError;
    #UnsupportedToken : Text_
  };
  type DepositArgs = { amount : Nat_; fee : Nat_; token : Text_ };
  type DepositResult = { #err : SwapPoolError; #ok : Nat_ };
  type UnusedBalance = { balance0 : Nat_; balance1 : Nat_ };
  type UnusedBalanceResult = { #err : SwapPoolError; #ok : UnusedBalance };
  type SwapArgs = { amountIn : Text_; amountOutMinimum : Text_; zeroForOne : Bool_ };
  type SwapResult = { #err : SwapPoolError; #ok : Int_ };
  type WithdrawArgs = { amount : Nat_; fee : Nat_; token : Text_ };
  type WithdrawResult = { #err : SwapPoolError; #ok : Nat_ };
  type PoolMetadataResult = {
    #err : SwapPoolError;
    #ok : {
      token0 : { address : Text_; standard : Text_ };
      token1 : { address : Text_; standard : Text_ }
    }
  };
  type IcpAccountIdentifier = Blob;
  type IcpTransferArg = {
    amount : { e8s : Nat64_ };
    created_at_time : ?{ timestamp_nanos : Nat64_ };
    fee : { e8s : Nat64_ };
    from_subaccount : ?Blob;
    memo : Nat64_;
    to : IcpAccountIdentifier
  };
  type IcpTransferError = {
    #BadFee : { expected_fee : { e8s : Nat64_ } };
    #InsufficientFunds : { balance : { e8s : Nat64_ } };
    #TxCreatedInFuture;
    #TxDuplicate : { duplicate_of : Nat64_ };
    #TxTooOld : { allowed_window_nanos : Nat64_ }
  };
  type IcpTransferResult = { #Err : IcpTransferError; #Ok : Nat64_ };

  // ── Old actor stable signature ───────────────────────────────────────────────
  type OldActor = {
    APPEAL_FEE_E8S : Nat_;
    CKUSDC_SWAP_LEDGER_ID : Text_;
    DEFAULT_MESSAGE_PRICE_E8S : Nat_;
    ICP_LEDGER_ID : Text_;
    MAX_MESSAGE_PRICE_E8S : Nat_;
    MIN_MESSAGE_INTERVAL_NS : Int_;
    MIN_MESSAGE_PRICE_E8S : Nat_;
    MSG_DEFAULT_PRICE_E8S : Nat_;
    MSG_PLATFORM_PCT : Nat_;
    MSG_RECIPIENT_PCT : Nat_;
    SWAP_COOLDOWN_NS : Int_;
    WITHDRAW_COOLDOWN_NS : Int_;
    adjustmentLog : Queue_<AdjustmentRecordV1>;
    adjustmentLogV2 : Queue_<AdjustmentRecord>;
    adminRef : { var principal : Principal_ };
    appeals : Queue_<Appeal>;
    campaigns : Map_<CampaignId, Campaign>;
    canisterId : Principal_;
    chatCooldowns : Map_<Text_, Int_>;
    chatMessages : Queue_<ChatMessage>;
    ckusdcLedger : actor {
      icrc1_balance_of : shared IcrcAccount -> async Nat_;
      icrc1_transfer : shared IcrcTransferArg -> async IcrcTransferResult
    };
    ckusdcLedgerAdmin : actor {
      icrc1_balance_of : shared IcrcAccount -> async Nat_
    };
    ckusdcLedgerAdminV2 : actor {
      icrc1_balance_of : shared IcrcAccount -> async Nat_
    };
    ckusdcLedgerV2 : actor {
      get_transactions : shared GetTransactionsRequest -> async GetTransactionsResponse;
      icrc1_transfer : shared IcrcTransferArg -> async IcrcTransferResult
    };
    ckusdcLedgerV3 : actor {
      get_transactions : shared GetTransactionsRequest -> async GetTransactionsResponse;
      icrc1_balance_of : shared IcrcAccount -> async Nat_;
      icrc1_transfer : shared IcrcTransferArg -> async IcrcTransferResult
    };
    ckusdcLedgerV4 : actor {
      get_transactions : shared GetTransactionsRequest -> async GetTransactionsResponse;
      icrc1_balance_of : shared IcrcAccount -> async Nat_;
      icrc1_transfer : shared IcrcTransferArg -> async IcrcTransferResult
    };
    deposits : Queue_<DepositRecord>;
    flagDailyCounts : Map_<UserId, (Nat_, Nat_)>;
    flags : Queue_<FlagReport>;
    icpLedger : actor {
      get_transactions : shared GetTransactionsRequest -> async GetTransactionsResponse;
      icrc1_balance_of : shared IcrcAccount -> async Nat_;
      icrc1_transfer : shared IcrcTransferArg -> async IcrcTransferResult
    };
    icpLedgerLegacy : actor {
      transfer : shared IcpTransferArg -> async IcpTransferResult
    };
    lastMessageTime : Map_<Text_, Int_>;
    memoCounter : { var value : Nat64_ };
    messagePrices : Map_<UserId, Nat_>;
    migrationDone : { var value : Bool_ };
    nextAdjustmentId : { var value : Nat_ };
    nextAppealId : { var value : Nat_ };
    nextChatMessageId : { var value : Nat_ };
    nextFlagId : { var value : Nat_ };
    nextPrivateMessageId : { var value : Nat_ };
    privateMessages : Queue_<Message>;
    profiles : Map_<UserId, UserProfile>;
    submissions : Map_<SubmissionId, Submission>;
    swapCooldowns : Map_<Text_, Int_>;
    swapPool : actor {
      deposit : shared DepositArgs -> async DepositResult;
      getUserUnusedBalance : shared Principal_ -> async UnusedBalanceResult;
      metadata : shared () -> async PoolMetadataResult;
      swap : shared SwapArgs -> async SwapResult;
      withdraw : shared WithdrawArgs -> async WithdrawResult
    };
    totalAdminDeductionsE8s : { var value : Nat_ };
    totalPlatformFeesCollectedE8s : { var value : Nat_ };
    usedVideoUrls : Map_<CampaignId, Set_<Text_>>;
    wallets : Map_<UserId, WalletRecordV1>;
    walletsV2 : Map_<UserId, WalletRecordV2>;
    walletsV3 : Map_<UserId, WalletRecordV3>;
    walletsV4 : Map_<UserId, WalletRecord>;
    withdrawCkusdcCooldowns : Map_<Text_, Int_>;
    withdrawIcpCooldowns : Map_<Text_, Int_>;
    withdrawals : Queue_<WithdrawalRecord>
  };

  // The new actor has no stable fields — enhanced orthogonal persistence.
  type NewActor = {};

  public func run(_old : OldActor) : NewActor { {} };
};
