// Submission domain types
import Common "common";

module {
  public type UserId = Common.UserId;
  public type Timestamp = Common.Timestamp;
  public type E8s = Common.E8s;
  public type CampaignId = Common.CampaignId;
  public type SubmissionId = Common.SubmissionId;

  public type RejectionReason = {
    #wrongContent;
    #didNotFollowInstructions;
    #missingBranding;
    #suspiciousViews;
    #brokenLink;
    #wrongPlatform;
    #duplicateContent;
    #insufficientEscrow;
    #other : Text;
  };

  public type VideoStatus = {
    #pending;
    #approved;
    #rejected;
  };

  public type VideoItem = {
    url : Text;
    viewCount : Nat;
    var status : VideoStatus;
    var rejectionReason : ?RejectionReason;
    var payoutE8s : E8s;
  };

  // Shared version (no var fields)
  public type VideoItemPublic = {
    url : Text;
    viewCount : Nat;
    status : VideoStatus;
    rejectionReason : ?RejectionReason;
    payoutE8s : E8s;
  };

  public type SubmissionStatus = {
    #pending;
    #partiallyApproved;
    #approved;
    #rejected;
  };

  public type Submission = {
    id : SubmissionId;
    campaignId : CampaignId;
    creatorId : UserId;
    var videos : [VideoItem];
    var totalViews : Nat;
    var estimatedPayoutE8s : E8s;
    var status : SubmissionStatus;
    submittedAt : Timestamp;
    var reviewedAt : ?Timestamp;
  };

  // Shared version (no var fields)
  public type SubmissionPublic = {
    id : SubmissionId;
    campaignId : CampaignId;
    creatorId : UserId;
    videos : [VideoItemPublic];
    totalViews : Nat;
    estimatedPayoutE8s : E8s;
    status : SubmissionStatus;
    submittedAt : Timestamp;
    reviewedAt : ?Timestamp;
  };

  public type SubmitVideoInput = {
    url : Text;
    viewCount : Nat;
  };

  public type VideoDecision = {
    url : Text;
    approved : Bool;
    rejectionReason : ?RejectionReason;
  };
};
