// Submission domain logic
import STypes "../types/submission";
import CTypes "../types/campaign";
import Common "../types/common";
import Map "mo:core/Map";
import List "mo:core/List";
import Set "mo:core/Set";
import Array "mo:core/Array";
import Time "mo:core/Time";
import Int "mo:core/Int";
import Text "mo:core/Text";
import Principal "mo:core/Principal";

module {
  public type Submission = STypes.Submission;
  public type SubmissionPublic = STypes.SubmissionPublic;
  public type SubmitVideoInput = STypes.SubmitVideoInput;
  public type VideoDecision = STypes.VideoDecision;
  public type VideoItem = STypes.VideoItem;
  public type Error = Common.Error;

  // Payout fee structure:
  // PAYOUT_FEE_PCT = 18%  — platform fee on approved payouts, sent to admin wallet
  // CREATOR_PCT    = 82%  — creator receives 82% of gross payout
  public let PAYOUT_FEE_PCT : Nat = 18;
  public let CREATOR_PCT : Nat = 82;

  // Hard caps enforced at both submission and approval time.
  public let MAX_VIEW_COUNT : Nat = 1_000_000;
  public let MAX_BATCH_VIEWS : Nat = 1_000_000;

  // Compute gross payout: floor(viewCount * cpmE8s / 1000)
  // Overflow-safe: avoids the large intermediate `viewCount * cpmE8s` by splitting
  // into quotient and remainder parts so neither operand explodes at max inputs.
  // At MAX_VIEW_COUNT=1_000_000 and a realistic cpmE8s ≤ 1_000_000_000_000 this
  // stays well within Nat bounds.
  public func computeGrossPayout(viewCount : Nat, cpmE8s : Nat) : Nat {
    (viewCount / 1_000) * cpmE8s + (viewCount % 1_000) * cpmE8s / 1_000;
  };

  // Compute payout (kept as alias for backwards compatibility in escrow checks)
  public func computePayout(viewCount : Nat, cpmE8s : Nat) : Nat {
    computeGrossPayout(viewCount, cpmE8s);
  };

  // Compute creator payout (82% of gross)
  public func computeCreatorPayout(grossE8s : Nat) : Nat {
    grossE8s * CREATOR_PCT / 100;
  };

  // Compute platform fee on payout (18% of gross)
  public func computePayoutFee(grossE8s : Nat) : Nat {
    grossE8s * PAYOUT_FEE_PCT / 100;
  };

  // Convert internal VideoItem to shareable VideoItemPublic
  public func videoToPublic(v : VideoItem) : STypes.VideoItemPublic {
    {
      url = v.url;
      viewCount = v.viewCount;
      status = v.status;
      rejectionReason = v.rejectionReason;
      payoutE8s = v.payoutE8s;
    };
  };

  // Convert internal Submission to shareable SubmissionPublic
  public func toPublic(s : Submission) : SubmissionPublic {
    {
      id = s.id;
      campaignId = s.campaignId;
      creatorId = s.creatorId;
      videos = s.videos.map<VideoItem, STypes.VideoItemPublic>(videoToPublic);
      totalViews = s.totalViews;
      estimatedPayoutE8s = s.estimatedPayoutE8s;
      status = s.status;
      submittedAt = s.submittedAt;
      reviewedAt = s.reviewedAt;
    };
  };

  public func submitBatch(
    submissions : Map.Map<Common.SubmissionId, Submission>,
    usedVideoUrls : Map.Map<Common.CampaignId, Set.Set<Text>>,
    campaign : CTypes.Campaign,
    caller : Common.UserId,
    videos : [SubmitVideoInput],
  ) : Common.Result<SubmissionPublic, Error> {
    // Must be authenticated
    if (caller.isAnonymous()) return #err(#notAuthorized);

    // Campaign must be active
    if (campaign.status != #active) return #err(#campaignNotActive);

    // Max 20 videos per batch
    if (videos.size() > 20) return #err(#tooManyVideos);

    // View count caps: 1 million per video, 1 million per batch
    let MAX_SINGLE_VIEW : Nat = 1_000_000;
    let MAX_BATCH_VIEWS : Nat = 1_000_000;
    // Minimum views per individual video to count toward submission total
    let MIN_VIDEO_VIEWS : Nat = 3_000;

    // Validate per-video cap first, then compute qualifying total
    var totalViews : Nat = 0;
    for (v in videos.values()) {
      if (v.viewCount > MAX_SINGLE_VIEW) return #err(#viewCountTooHigh);
      // Only count videos with >= 3,000 views toward the submission total
      if (v.viewCount >= MIN_VIDEO_VIEWS) {
        totalViews += v.viewCount;
      };
    };
    if (totalViews > MAX_BATCH_VIEWS) return #err(#viewCountTooHigh);
    if (totalViews < campaign.minViewsPerSubmission) return #err(#belowMinViewThreshold);

    // Get or create the URL set for this campaign
    let urlSet : Set.Set<Text> = switch (usedVideoUrls.get(campaign.id)) {
      case (?s) s;
      case null Set.empty<Text>();
    };

    // Check each URL for duplicates BEFORE committing any (across all creators)
    for (video in videos.values()) {
      if (urlSet.contains(video.url)) return #err(#duplicateVideoUrl);
    };

    // Also check for duplicates within the batch itself
    let batchSet = Set.empty<Text>();
    for (video in videos.values()) {
      if (batchSet.contains(video.url)) return #err(#duplicateVideoUrl);
      batchSet.add(video.url);
    };

    // Commit all URLs atomically
    for (video in videos.values()) {
      urlSet.add(video.url);
    };
    usedVideoUrls.add(campaign.id, urlSet);

    // Build video items with gross payout pre-computed (creator actually gets 82%)
    var estimatedPayoutE8s : Nat = 0;
    let videoItems = videos.map<SubmitVideoInput, VideoItem>(
      func(v) {
        let grossPayout = computeGrossPayout(v.viewCount, campaign.cpmE8s);
        let creatorPayout = computeCreatorPayout(grossPayout);
        estimatedPayoutE8s += creatorPayout;
        {
          url = v.url;
          viewCount = v.viewCount;
          var status = #pending;
          var rejectionReason = null;
          var payoutE8s = creatorPayout; // store 82% (creator's amount)
        };
      }
    );

    let now = Time.now();
    // Generate ID from caller + timestamp for uniqueness
    let id = caller.toText() # "-" # now.toText();

    let submission : Submission = {
      id = id;
      campaignId = campaign.id;
      creatorId = caller;
      var videos = videoItems;
      var totalViews = totalViews;
      var estimatedPayoutE8s = estimatedPayoutE8s;
      var status = #pending;
      submittedAt = now;
      var reviewedAt = null;
    };

    submissions.add(id, submission);
    #ok(toPublic(submission));
  };

  /// Returns approved payout split: creator amount and platform fee amount
  public type PayoutSplit = {
    creatorPayoutE8s : Nat;   // 82% of gross
    platformFeeE8s : Nat;     // 18% of gross
    totalEscrowDebitE8s : Nat; // full gross (deducted from campaign escrow)
  };

  public func reviewSubmission(
    submissions : Map.Map<Common.SubmissionId, Submission>,
    submissionId : Common.SubmissionId,
    caller : Common.UserId,
    campaignAdvertiserId : Common.UserId,
    campaignEscrowE8s : Nat,
    campaign : CTypes.Campaign,
    videoDecisions : [VideoDecision],
  ) : Common.Result<{ submission : SubmissionPublic; payoutSplit : PayoutSplit }, Error> {
    // Only campaign advertiser can review
    if (not Principal.equal(caller, campaignAdvertiserId)) return #err(#notAuthorized);

    let submission = switch (submissions.get(submissionId)) {
      case (?s) s;
      case null return #err(#submissionNotFound);
    };

    // Submission must be pending or partiallyApproved
    switch (submission.status) {
      case (#pending) {};
      case (#partiallyApproved) {};
      case (_) return #err(#notAuthorized);
    };

    // Validate all decisions — rejected ones must have a reason
    for (decision in videoDecisions.values()) {
      if (not decision.approved) {
        switch (decision.rejectionReason) {
          case (null) return #err(#invalidAmount);
          case (?_) {};
        };
      };
    };

    // Re-validate view count caps at approval time (guards against any manipulation).
    // Any video exceeding the per-video cap or a batch total over the batch cap is rejected.
    var batchTotalViews : Nat = 0;
    for (video in submission.videos.values()) {
      if (video.viewCount > MAX_VIEW_COUNT) return #err(#viewCountTooHigh);
      batchTotalViews += video.viewCount;
    };
    if (batchTotalViews > MAX_BATCH_VIEWS) return #err(#viewCountTooHigh);

    // Build a lookup of url → decision
    let decisionMap = Map.empty<Text, STypes.VideoDecision>();
    for (d in videoDecisions.values()) {
      decisionMap.add(d.url, d);
    };

    // Compute total gross payout for approved videos
    var totalGrossE8s : Nat = 0;
    for (video in submission.videos.values()) {
      switch (decisionMap.get(video.url)) {
        case (?d) {
          if (d.approved) {
            totalGrossE8s += computeGrossPayout(video.viewCount, campaign.cpmE8s);
          };
        };
        case (null) {};
      };
    };

    // Escrow must fully cover ALL gross payouts (budget covers the full gross amount)
    if (campaignEscrowE8s < totalGrossE8s) return #err(#insufficientEscrow);

    // Compute split: 82% to creator, 18% to platform
    let creatorPayoutE8s = computeCreatorPayout(totalGrossE8s);
    let platformFeeE8s = computePayoutFee(totalGrossE8s);

    // Apply decisions to each video item and track counts
    var approvedCount : Nat = 0;
    var rejectedCount : Nat = 0;
    let totalCount = submission.videos.size();

    let updatedVideos = submission.videos.map(
      func(video : VideoItem) : VideoItem {
        switch (decisionMap.get(video.url)) {
          case (?d) {
            if (d.approved) {
              approvedCount += 1;
              let gross = computeGrossPayout(video.viewCount, campaign.cpmE8s);
              let creatorAmt = computeCreatorPayout(gross);
              {
                url = video.url;
                viewCount = video.viewCount;
                var status = #approved : STypes.VideoStatus;
                var rejectionReason = null : ?STypes.RejectionReason;
                var payoutE8s = creatorAmt; // store creator's 82%
              };
            } else {
              rejectedCount += 1;
              {
                url = video.url;
                viewCount = video.viewCount;
                var status = #rejected : STypes.VideoStatus;
                var rejectionReason = d.rejectionReason;
                var payoutE8s = 0;
              };
            };
          };
          case (null) {
            // No decision provided — keep video as-is (still pending)
            video;
          };
        };
      }
    );

    submission.videos := updatedVideos;
    submission.reviewedAt := ?Time.now();

    // Determine final submission status based on outcomes
    if (approvedCount == totalCount) {
      submission.status := #approved;
    } else if (rejectedCount == totalCount) {
      submission.status := #rejected;
    } else {
      submission.status := #partiallyApproved;
    };

    let split : PayoutSplit = {
      creatorPayoutE8s;
      platformFeeE8s;
      totalEscrowDebitE8s = totalGrossE8s;
    };

    #ok({ submission = toPublic(submission); payoutSplit = split });
  };

  public func getSubmission(
    submissions : Map.Map<Common.SubmissionId, Submission>,
    id : Common.SubmissionId,
    caller : Common.UserId,
    campaigns : Map.Map<Common.CampaignId, CTypes.Campaign>,
  ) : ?SubmissionPublic {
    switch (submissions.get(id)) {
      case (null) null;
      case (?s) {
        // Allow if caller is creator
        if (Principal.equal(caller, s.creatorId)) return ?toPublic(s);
        // Allow if caller is campaign advertiser
        switch (campaigns.get(s.campaignId)) {
          case (?c) {
            if (Principal.equal(caller, c.advertiserId)) ?toPublic(s) else null;
          };
          case (null) null;
        };
      };
    };
  };

  public func listCampaignSubmissions(
    submissions : Map.Map<Common.SubmissionId, Submission>,
    campaignId : Common.CampaignId,
  ) : [SubmissionPublic] {
    let results = List.empty<SubmissionPublic>();
    for ((_, s) in submissions.entries()) {
      if (s.campaignId == campaignId) {
        results.add(toPublic(s));
      };
    };
    // Sort oldest first by submittedAt (ascending) so advertisers review in order received
    let arr = results.toArray();
    arr.sort(func(a, b) = Int.compare(a.submittedAt, b.submittedAt));
  };

  public func listMySubmissions(
    submissions : Map.Map<Common.SubmissionId, Submission>,
    caller : Common.UserId,
  ) : [SubmissionPublic] {
    let results = List.empty<SubmissionPublic>();
    for ((_, s) in submissions.entries()) {
      if (Principal.equal(s.creatorId, caller)) {
        results.add(toPublic(s));
      };
    };
    let arr = results.toArray();
    arr.sort(func(a, b) = Int.compare(b.submittedAt, a.submittedAt));
  };

  /// Returns how many pending submissions exist for a given campaign.
  /// Any authenticated user may call this to see if others have already submitted.
  public func getPendingSubmissionCount(
    submissions : Map.Map<Common.SubmissionId, Submission>,
    campaignId : Common.CampaignId,
  ) : Nat {
    var count : Nat = 0;
    for ((_, s) in submissions.entries()) {
      if (s.campaignId == campaignId) {
        switch (s.status) {
          case (#pending or #partiallyApproved) { count += 1 };
          case (_) {};
        };
      };
    };
    count;
  };
};
