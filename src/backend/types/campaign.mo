// Campaign domain types
import Common "common";

module {
  public type UserId = Common.UserId;
  public type Timestamp = Common.Timestamp;
  public type E8s = Common.E8s;
  public type CampaignId = Common.CampaignId;

  public type CampaignStatus = {
    #pendingReview;
    #active;
    #closing;
    #closed;
  };

  /// Which kind of content creators are expected to produce for this campaign.
  /// - #clippingOnly:        Creators clip/share excerpts from advertiser-provided source content.
  /// - #originalContentOnly: Creators produce new content; no source clip is expected.
  /// - #hybrid:              Either clipping or original content is accepted.
  public type CampaignType = {
    #clippingOnly;
    #originalContentOnly;
    #hybrid;
  };

  public type CampaignInstructions = {
    brandName : Text;
    objective : Text;
    sourceContentLink : ?Text;   // Optional for ALL campaign types — never enforced as required
    mediaFolderLink : ?Text;
    clipType : ?Text;            // Optional — relevant for clipping campaigns; may be absent for originalContentOnly
    excludedContent : ?Text;     // Optional — relevant for clipping campaigns; may be absent for originalContentOnly
    brandingRules : Text;
    callToAction : ?Text;
    legalRestrictions : ?Text;
    toneGuidance : ?Text;
    clipLength : ?Text;
    exampleClips : ?Text;
    hashtags : ?Text;
    thumbnailGuidance : ?Text;
    audienceTarget : ?Text;
    additionalNotes : ?Text;
  };

  public type Campaign = {
    id : CampaignId;
    advertiserId : UserId;
    var title : Text;
    var imageUrl : ?Text;
    var summary : Text;
    var instructions : CampaignInstructions;
    var campaignType : CampaignType;   // NEW — defaults to #hybrid for existing records
    var budgetE8s : E8s;
    var escrowE8s : E8s;
    var spentE8s : E8s;
    var cpmE8s : E8s;
    var eligiblePlatforms : [Text];
    var minViewsPerSubmission : Nat;
    var status : CampaignStatus;
    var platformFeeE8s : E8s;    // 3% submission fee sent to admin immediately
    var submissionFeeE8s : E8s;  // same as platformFeeE8s (kept for compatibility)
    var rejectionReason : ?Text;
    var isPublic : Bool;         // true = visible to signed-out users; false = signed-in only
    createdAt : Timestamp;
    var updatedAt : Timestamp;
  };

  // Shared/public version (no var fields, instructions hidden from non-owners in logic layer)
  public type CampaignPublic = {
    id : CampaignId;
    advertiserId : UserId;
    title : Text;
    imageUrl : ?Text;
    summary : Text;
    instructions : ?CampaignInstructions; // null for public listing, set for owner/creator
    campaignType : CampaignType;          // NEW
    budgetE8s : E8s;
    escrowE8s : E8s;
    spentE8s : E8s;
    cpmE8s : E8s;
    eligiblePlatforms : [Text];
    minViewsPerSubmission : Nat;
    remainingPayableViews : Nat; // floor(escrowE8s * 1000 / cpmE8s)
    status : CampaignStatus;
    platformFeeE8s : E8s;      // 3% submission fee (non-refundable)
    submissionFeeE8s : E8s;    // same as platformFeeE8s
    rejectionReason : ?Text;
    isPublic : Bool;           // true = visible to signed-out users; false = signed-in only
    createdAt : Timestamp;
    updatedAt : Timestamp;
  };

  public type CreateCampaignParams = {
    title : Text;
    imageUrl : ?Text;
    summary : Text;
    instructions : CampaignInstructions;
    campaignType : CampaignType;  // NEW
    budgetE8s : E8s;
    cpmE8s : E8s;
    eligiblePlatforms : [Text];
    minViewsPerSubmission : Nat;
    isPublic : Bool; // advertiser's requested visibility
  };

  public type UpdateCampaignParams = {
    title : ?Text;
    imageUrl : ?Text;
    summary : ?Text;
    instructions : ?CampaignInstructions;
    campaignType : ?CampaignType;  // NEW
    cpmE8s : ?E8s;
    eligiblePlatforms : ?[Text];
    minViewsPerSubmission : ?Nat;
  };
};
