// Campaign domain logic
import CTypes "../types/campaign";
import Common "../types/common";
import Map "mo:core/Map";
import Time "mo:core/Time";
import Principal "mo:core/Principal";
import Nat "mo:core/Nat";

module {
  public type Campaign = CTypes.Campaign;
  public type CampaignPublic = CTypes.CampaignPublic;
  public type CreateCampaignParams = CTypes.CreateCampaignParams;
  public type UpdateCampaignParams = CTypes.UpdateCampaignParams;
  public type Error = Common.Error;

  let MIN_BUDGET_E8S : Nat = 2_500_000_000; // $25 — 25 CKUSDC with 8 decimals
  let MIN_CPM_E8S : Nat = 200_000_000;       // $2   — 2 CKUSDC with 8 decimals (hard minimum)

  // Maximum budget cap to prevent overflow in fee calculations.
  // $1 billion in e8s = 1_000_000_000 * 100_000_000 = 100_000_000_000_000_000
  public let MAX_BUDGET_E8S : Nat = 100_000_000_000_000_000;

  // New fee structure:
  // SUBMISSION_FEE_PCT = 3%  — immediately charged at submission, non-refundable
  // PAYOUT_FEE_PCT = 18%     — charged when advertiser approves payout to creator
  // CREATOR_PAYOUT_PCT = 82% — creator receives 82% of gross payout
  let SUBMISSION_FEE_PCT : Nat = 3;

  /// Compute the 3% submission fee for a budget amount.
  /// Overflow-safe: divides before multiplying so intermediates stay small.
  func computeSubmissionFee(budgetE8s : Nat) : Nat {
    (budgetE8s / 100) * SUBMISSION_FEE_PCT + (budgetE8s % 100) * SUBMISSION_FEE_PCT / 100;
  };

  // ─── Field length limits ────────────────────────────────────────────────────
  // These are the maximum character counts allowed for free-text campaign fields.
  let MAX_TITLE_LEN         : Nat = 200;
  let MAX_DESC_LEN          : Nat = 2_000;
  let MAX_TONE_LEN          : Nat = 2_000;
  let MAX_BRIEF_LEN         : Nat = 2_000;
  let MAX_PLATFORM_REQ_LEN  : Nat = 1_000;
  let MAX_EXAMPLE_LEN       : Nat = 1_000;
  let MAX_EXAMPLES_COUNT    : Nat = 10;

  /// Validate free-text fields in a CreateCampaignParams against length limits.
  /// Returns #err(#invalidInput) with a descriptive message on the first violation,
  /// or #ok(()) if all fields are within bounds.
  public func validateCampaignFields(params : CreateCampaignParams) : Common.Result<(), Error> {
    // title
    if (params.title.size() > MAX_TITLE_LEN) {
      return #err(#invalidInput);
    };
    // summary (maps to description)
    if (params.summary.size() > MAX_DESC_LEN) {
      return #err(#invalidInput);
    };
    // instructions sub-fields
    let instr = params.instructions;
    switch (instr.toneGuidance) {
      case (?t) { if (t.size() > MAX_TONE_LEN) return #err(#invalidInput) };
      case null {};
    };
    switch (instr.additionalNotes) {
      case (?n) { if (n.size() > MAX_BRIEF_LEN) return #err(#invalidInput) };
      case null {};
    };
    switch (instr.legalRestrictions) {
      case (?r) { if (r.size() > MAX_PLATFORM_REQ_LEN) return #err(#invalidInput) };
      case null {};
    };
    switch (instr.exampleClips) {
      case (?ex) {
        if (ex.size() > MAX_EXAMPLE_LEN * MAX_EXAMPLES_COUNT) return #err(#invalidInput);
      };
      case null {};
    };
    #ok(());
  };

  /// Result type for campaign creation carrying both the public view and admin credit amount
  public type CreateResult = {
    pub : CampaignPublic;
    adminCreditE8s : Nat; // amount to immediately credit to admin wallet (3% of budget)
  };

  /// Generate a unique campaign ID from the current timestamp and caller principal.
  public func generateId(caller : Common.UserId) : Common.CampaignId {
    let ts = Time.now();
    caller.toText() # "-" # ts.toText();
  };

  /// Convert a Campaign to its public representation.
  /// includeInstructions=true exposes the full CampaignInstructions; false hides them.
  public func toPublic(campaign : Campaign, includeInstructions : Bool) : CampaignPublic {
    let remainingPayableViews : Nat = if (campaign.cpmE8s == 0) {
      0
    } else {
      // floor(escrowE8s * 1000 / cpmE8s)
      campaign.escrowE8s * 1000 / campaign.cpmE8s
    };
    {
      id = campaign.id;
      advertiserId = campaign.advertiserId;
      title = campaign.title;
      imageUrl = campaign.imageUrl;
      summary = campaign.summary;
      instructions = if (includeInstructions) ?campaign.instructions else null;
      campaignType = campaign.campaignType;
      budgetE8s = campaign.budgetE8s;
      escrowE8s = campaign.escrowE8s;
      spentE8s = campaign.spentE8s;
      cpmE8s = campaign.cpmE8s;
      eligiblePlatforms = campaign.eligiblePlatforms;
      minViewsPerSubmission = campaign.minViewsPerSubmission;
      remainingPayableViews;
      status = campaign.status;
      platformFeeE8s = campaign.platformFeeE8s;
      submissionFeeE8s = campaign.submissionFeeE8s;
      rejectionReason = campaign.rejectionReason;
      isPublic = campaign.isPublic;
      createdAt = campaign.createdAt;
      updatedAt = campaign.updatedAt;
    };
  };

  /// Like toPublic but hides isPublic field from non-owners (returns false instead)
  public func toPublicForCaller(campaign : Campaign, includeInstructions : Bool, isOwner : Bool) : CampaignPublic {
    let base = toPublic(campaign, includeInstructions);
    { base with isPublic = if (isOwner) base.isPublic else false };
  };

  /// Core campaign creation implementation (shared by createCampaign and createCampaignWithFee).
  func createCampaignCore(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    walletAvailable : Nat,
    caller : Common.UserId,
    params : CreateCampaignParams,
    feeE8s : Nat,
  ) : Common.Result<CreateResult, Error> {
    // Validate budget bounds
    if (params.budgetE8s < MIN_BUDGET_E8S) return #err(#insufficientBalance);
    if (params.budgetE8s > MAX_BUDGET_E8S) return #err(#invalidAmount);

    // Validate CPM
    if (params.cpmE8s < MIN_CPM_E8S) return #err(#invalidAmount);

    // Validate image URL if provided
    switch (params.imageUrl) {
      case (?url) {
        if (url.size() > 0 and not url.startsWith(#text "https://")) {
          return #err(#invalidInput);
        };
      };
      case null {};
    };

    // Check caller has sufficient balance for budget + fee
    let totalNeededE8s = params.budgetE8s + feeE8s;
    if (walletAvailable < totalNeededE8s) return #err(#insufficientBalance);

    // Build and store the campaign
    let now = Time.now();
    let id = generateId(caller);
    let campaign : Campaign = {
      id;
      advertiserId = caller;
      var title = params.title;
      var imageUrl = params.imageUrl;
      var summary = params.summary;
      var instructions = params.instructions;
      var campaignType = params.campaignType;
      var budgetE8s = params.budgetE8s;
      var escrowE8s = params.budgetE8s; // full budget goes into escrow
      var spentE8s = 0;
      var cpmE8s = params.cpmE8s;
      var eligiblePlatforms = params.eligiblePlatforms;
      var minViewsPerSubmission = params.minViewsPerSubmission;
      var status = #pendingReview;
      var platformFeeE8s = feeE8s;
      var submissionFeeE8s = feeE8s;
      var rejectionReason = null;
      var isPublic = params.isPublic;
      createdAt = now;
      var updatedAt = now;
    };
    campaigns.add(id, campaign);

    #ok({
      pub = toPublic(campaign, true);
      adminCreditE8s = feeE8s;
    });
  };

  public func createCampaign(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    walletAvailable : Nat,
    caller : Common.UserId,
    params : CreateCampaignParams,
  ) : Common.Result<CreateResult, Error> {
    let feeE8s = computeSubmissionFee(params.budgetE8s);
    createCampaignCore(campaigns, walletAvailable, caller, params, feeE8s);
  };

  /// Like createCampaign but with an explicit platform fee override (e.g. 0 for admin waiver).
  public func createCampaignWithFee(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    walletAvailable : Nat,
    caller : Common.UserId,
    params : CreateCampaignParams,
    overrideFeeE8s : Nat,
  ) : Common.Result<CreateResult, Error> {
    createCampaignCore(campaigns, walletAvailable, caller, params, overrideFeeE8s);
  };

  public func updateCampaign(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    submissions : Map.Map<Common.CampaignId, Bool>, // presence map: campaignId -> true
    caller : Common.UserId,
    id : Common.CampaignId,
    params : UpdateCampaignParams,
  ) : Common.Result<CampaignPublic, Error> {
    switch (campaigns.get(id)) {
      case null #err(#campaignNotFound);
      case (?campaign) {
        // Only the advertiser can update their own campaign
        if (not Principal.equal(campaign.advertiserId, caller)) return #err(#notAuthorized);
        // Can only update while campaign is pendingReview
        if (campaign.status != #pendingReview) return #err(#campaignNotPending);

        // Apply optional field updates
        switch (params.title) {
          case (?t) { campaign.title := t };
          case null {};
        };
        switch (params.summary) {
          case (?s) { campaign.summary := s };
          case null {};
        };
        switch (params.imageUrl) {
          case (?url) {
            if (url.size() > 0 and not url.startsWith(#text "https://")) {
              return #err(#invalidInput);
            };
            campaign.imageUrl := ?url;
          };
          case null {};
        };
        switch (params.instructions) {
          case (?instr) { campaign.instructions := instr };
          case null {};
        };
        switch (params.campaignType) {
          case (?ct) { campaign.campaignType := ct };
          case null {};
        };
        switch (params.cpmE8s) {
          case (?cpm) {
            // CPM can only change if no submissions exist yet
            if (submissions.containsKey(id)) return #err(#campaignLocked);
            if (cpm < MIN_CPM_E8S) return #err(#invalidAmount);
            campaign.cpmE8s := cpm;
          };
          case null {};
        };
        switch (params.eligiblePlatforms) {
          case (?ep) { campaign.eligiblePlatforms := ep };
          case null {};
        };
        switch (params.minViewsPerSubmission) {
          case (?mv) { campaign.minViewsPerSubmission := mv };
          case null {};
        };

        campaign.updatedAt := Time.now();
        #ok(toPublic(campaign, true));
      };
    };
  };

  public func getCampaign(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    id : Common.CampaignId,
    caller : ?Common.UserId,
  ) : ?CampaignPublic {
    switch (campaigns.get(id)) {
      case null null;
      case (?campaign) {
        let isOwner = switch (caller) {
          case (?c) Principal.equal(c, campaign.advertiserId);
          case null false;
        };
        let isSignedIn = switch (caller) {
          case (?c) not c.isAnonymous();
          case null false;
        };

        // Visibility rules:
        // - Owner always sees their own campaign (all statuses)
        // - Signed-in users see active campaigns
        // - Signed-out users see only active + public campaigns
        let visible = if (isOwner) {
          true
        } else if (isSignedIn) {
          campaign.status == #active
        } else {
          campaign.status == #active and campaign.isPublic
        };

        if (not visible) return null;

        // Include instructions for owner; hide for others
        let includeInstr = isOwner or isSignedIn;
        ?toPublicForCaller(campaign, includeInstr, isOwner);
      };
    };
  };

  public func listActiveCampaigns(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    offset : Nat,
    limit : Nat,
    isAuthenticated : Bool,
    caller : ?Common.UserId,
  ) : [CampaignPublic] {
    // Collect all visible active campaigns
    let results = campaigns.entries().filterMap(
      func(entry) : ?CampaignPublic {
        let campaign = entry.1;
        if (campaign.status != #active) return null;
        // Signed-out users only see public campaigns
        if (not isAuthenticated and not campaign.isPublic) return null;

        let isOwner = switch (caller) {
          case (?c) Principal.equal(c, campaign.advertiserId);
          case null false;
        };
        let includeInstr = isAuthenticated;
        ?toPublicForCaller(campaign, includeInstr, isOwner);
      }
    );

    // Apply offset + limit pagination
    let arr = results.toArray();
    let total = arr.size();
    if (offset >= total) return [];
    let end = Nat.min(offset + limit, total);
    arr.sliceToArray(offset, end);
  };

  public func listMyCampaigns(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    caller : Common.UserId,
  ) : [CampaignPublic] {
    campaigns.entries().filterMap<(Common.CampaignId, CTypes.Campaign), CampaignPublic>(
      func(entry) : ?CampaignPublic {
        let campaign = entry.1;
        if (not Principal.equal(campaign.advertiserId, caller)) return null;
        ?toPublic(campaign, true);
      }
    ).toArray();
  };

  /// Top up a campaign. Applies 3% fee to the top-up amount (non-refundable).
  /// Returns the fee amount to credit to the admin wallet.
  public type TopUpResult = {
    pub : CampaignPublic;
    adminCreditE8s : Nat;
  };

  public func topUpCampaign(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    caller : Common.UserId,
    campaignId : Common.CampaignId,
    topUpAmount : Nat,
    walletAvailable : Nat,
  ) : Common.Result<TopUpResult, Error> {
    switch (campaigns.get(campaignId)) {
      case null #err(#campaignNotFound);
      case (?campaign) {
        if (not Principal.equal(campaign.advertiserId, caller)) return #err(#notAuthorized);
        if (campaign.status == #closed) return #err(#campaignNotActive);
        if (topUpAmount == 0) return #err(#invalidAmount);

        let feeE8s = computeSubmissionFee(topUpAmount);
        let totalNeededE8s = topUpAmount + feeE8s;

        if (walletAvailable < totalNeededE8s) return #err(#insufficientBalance);

        // Update campaign
        campaign.budgetE8s += topUpAmount;
        campaign.escrowE8s += topUpAmount;
        campaign.platformFeeE8s += feeE8s;
        campaign.submissionFeeE8s += feeE8s;
        campaign.updatedAt := Time.now();

        #ok({
          pub = toPublic(campaign, true);
          adminCreditE8s = feeE8s;
        });
      };
    };
  };

  public func closeCampaign(
    campaigns : Map.Map<Common.CampaignId, Campaign>,
    caller : Common.UserId,
    campaignId : Common.CampaignId,
    hasPendingSubmissions : Bool,
  ) : Common.Result<CampaignPublic, Error> {
    switch (campaigns.get(campaignId)) {
      case null #err(#campaignNotFound);
      case (?campaign) {
        if (not Principal.equal(campaign.advertiserId, caller)) return #err(#notAuthorized);
        if (campaign.status == #closed) return #err(#campaignNotActive);

        if (hasPendingSubmissions) {
          // Move to #closing so pending submissions can still be reviewed
          campaign.status := #closing;
        } else {
          campaign.status := #closed;
        };
        campaign.updatedAt := Time.now();

        // Caller receives the remaining escrow — returned to wallet by the mixin
        #ok(toPublic(campaign, true));
      };
    };
  };
};
