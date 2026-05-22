// Public API mixin for the product review domain
import Map "mo:core/Map";
import Common "../types/common";
import RTypes "../types/review";
import ReviewLib "../lib/review";

mixin (
  reviews : Map.Map<Text, RTypes.ProductReview>,
  reviewState : { var nextId : Nat },
  admins : Map.Map<Common.UserId, Common.Timestamp>,
) {
  // ── Public read (query) ────────────────────────────────────────────────────

  public query func getReview(id : Text) : async ?RTypes.ProductReviewPublic {
    ReviewLib.getReview(reviews, id);
  };

  public query func getReviewBySlug(slug : Text) : async ?RTypes.ProductReviewPublic {
    ReviewLib.getReviewBySlug(reviews, slug);
  };

  public query func listReviews(filters : RTypes.ReviewFilters) : async [RTypes.ProductReviewPublic] {
    ReviewLib.listReviews(reviews, filters);
  };

  public query func searchReviews(searchTerm : Text) : async [RTypes.ProductReviewPublic] {
    ReviewLib.searchReviews(reviews, searchTerm);
  };

  public query func getFeaturedReviews() : async [RTypes.ProductReviewPublic] {
    ReviewLib.getFeaturedReviews(reviews);
  };

  // ── Admin mutations (update) ───────────────────────────────────────────────

  public shared ({ caller }) func createReview(
    title : Text,
    slug : Text,
    category : RTypes.ProductCategory,
    summary : Text,
    specs : RTypes.ProductSpecs,
    benchmarks : [RTypes.BenchmarkScore],
    proscons : [RTypes.ProCon],
    recommendedFor : [RTypes.WorkloadType],
    price : Nat,
    priceRange : RTypes.PriceRange,
    imageUrl : ?Text,
    rating : Nat,
  ) : async Common.Result<RTypes.ProductReviewPublic, Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    if (rating < 1 or rating > 10) {
      return #err(#invalidInput);
    };
    let review = ReviewLib.createReview(
      reviews, reviewState, title, slug, category, summary,
      specs, benchmarks, proscons, recommendedFor, price, priceRange, imageUrl, rating, caller,
    );
    #ok(ReviewLib.toPublic(review));
  };

  public shared ({ caller }) func updateReview(
    id : Text,
    title : Text,
    slug : Text,
    category : RTypes.ProductCategory,
    summary : Text,
    specs : RTypes.ProductSpecs,
    benchmarks : [RTypes.BenchmarkScore],
    proscons : [RTypes.ProCon],
    recommendedFor : [RTypes.WorkloadType],
    price : Nat,
    priceRange : RTypes.PriceRange,
    imageUrl : ?Text,
    rating : Nat,
    isPublished : Bool,
    isFeatured : Bool,
  ) : async Common.Result<RTypes.ProductReviewPublic, Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    switch (ReviewLib.updateReview(
      reviews, id, title, slug, category, summary,
      specs, benchmarks, proscons, recommendedFor, price, priceRange, imageUrl, rating, isPublished, isFeatured,
    )) {
      case null #err(#notFound);
      case (?updated) #ok(ReviewLib.toPublic(updated));
    };
  };

  public shared ({ caller }) func deleteReview(id : Text) : async Common.Result<(), Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    if (ReviewLib.deleteReview(reviews, id)) #ok(())
    else #err(#notFound);
  };
};
