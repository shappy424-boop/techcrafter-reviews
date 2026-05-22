// Messaging pricing domain logic
// Handles per-user message pricing, fee exemption checks, and fee split calculation.
import MPTypes "../types/messaging-pricing";
import STypes  "../types/submission";
import CTypes  "../types/campaign";
import Common  "../types/common";
import Map     "mo:core/Map";
import Set     "mo:core/Set";
import Principal "mo:core/Principal";

module {
  public type MessageFeeSplit = MPTypes.MessageFeeSplit;

  // ---------------------------------------------------------------------------
  // Fee helpers
  // ---------------------------------------------------------------------------

  /// Compute the fee split for a given total fee amount.
  /// recipientAmountE8s = floor(fee * 97 / 100)
  /// platformAmountE8s  = totalFeeE8s - recipientAmountE8s  (avoids rounding loss)
  public func computeFeeSplit(feeE8s : Nat) : MessageFeeSplit {
    let recipientAmt = feeE8s * MPTypes.RECIPIENT_PCT / 100;
    let platformAmt  = feeE8s - recipientAmt;
    {
      recipientAmountE8s = recipientAmt;
      platformAmountE8s  = platformAmt;
      totalFeeE8s        = feeE8s;
    };
  };

  /// Return the effective message price for a recipient.
  /// Falls back to DEFAULT_MESSAGE_PRICE_E8S if the user has not set a custom price.
  public func getRecipientPrice(
    messagePrices : Map.Map<Common.UserId, Nat>,
    recipientId   : Common.UserId,
  ) : Nat {
    switch (messagePrices.get(recipientId)) {
      case (?price) price;
      case null     MPTypes.DEFAULT_MESSAGE_PRICE_E8S;
    };
  };

  /// Validate and clamp a user-supplied price value.
  /// Returns #err(#invalidAmount) if outside the allowed range.
  public func validatePrice(priceE8s : Nat) : Common.Result<Nat, Common.Error> {
    if (priceE8s < MPTypes.MIN_MESSAGE_PRICE_E8S) return #err(#invalidAmount);
    if (priceE8s > MPTypes.MAX_MESSAGE_PRICE_E8S) return #err(#invalidAmount);
    #ok(priceE8s);
  };

  // ---------------------------------------------------------------------------
  // Fee exemption logic
  // ---------------------------------------------------------------------------

  /// Check whether a sender should be exempt from paying a message fee.
  ///
  /// Exemption rules (in priority order):
  ///   1. sender == adminPrincipal → always free
  ///   2. sender is an advertiser who has at least one PENDING submission from
  ///      the recipient creator on any of the sender's campaigns → free
  ///   3. All other cases → fee applies
  public func isFeeExempt(
    sender          : Common.UserId,
    recipient       : Common.UserId,
    adminPrincipal  : Common.UserId,
    submissions     : Map.Map<Common.SubmissionId, STypes.Submission>,
    campaigns       : Map.Map<Common.CampaignId, CTypes.Campaign>,
  ) : Bool {
    // Rule 1: admin always sends free
    if (Principal.equal(sender, adminPrincipal)) return true;

    // Rule 2: advertiser with a pending submission from this creator
    isAdvertiserWithPendingSubmission(sender, recipient, submissions, campaigns);
  };

  /// Returns true if `advertiserId` has any pending (or partiallyApproved) submission
  /// from `creatorId` across any campaign that `advertiserId` owns.
  public func isAdvertiserWithPendingSubmission(
    advertiserId : Common.UserId,
    creatorId    : Common.UserId,
    submissions  : Map.Map<Common.SubmissionId, STypes.Submission>,
    campaigns    : Map.Map<Common.CampaignId, CTypes.Campaign>,
  ) : Bool {
    // Collect the IDs of all campaigns owned by the advertiser
    let advertiserCampaigns = Set.empty<Common.CampaignId>();
    for ((_, c) in campaigns.entries()) {
      if (Principal.equal(c.advertiserId, advertiserId)) {
        advertiserCampaigns.add(c.id);
      };
    };

    // Check if any pending/partiallyApproved submission from creatorId belongs to one of those campaigns
    for ((_, s) in submissions.entries()) {
      if (
        Principal.equal(s.creatorId, creatorId) and
        advertiserCampaigns.contains(s.campaignId)
      ) {
        switch (s.status) {
          case (#pending or #partiallyApproved) return true;
          case (_) {};
        };
      };
    };
    false;
  };
};
