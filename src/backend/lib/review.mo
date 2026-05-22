// Product review domain logic
import Map "mo:core/Map";
import Time "mo:core/Time";
import Common "../types/common";
import RTypes "../types/review";

module {
  public func createReview(
    reviews : Map.Map<Text, RTypes.ProductReview>,
    state : { var nextId : Nat },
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
    authorId : Common.UserId,
  ) : RTypes.ProductReview {
    let id = state.nextId.toText();
    state.nextId += 1;
    let now = Time.now();
    let review : RTypes.ProductReview = {
      id;
      title;
      slug;
      category;
      summary;
      specs;
      benchmarks;
      proscons;
      recommendedFor;
      price;
      priceRange;
      imageUrl;
      rating;
      isPublished = false;
      isFeatured = false;
      createdAt = now;
      updatedAt = now;
      authorId;
    };
    reviews.add(id, review);
    review;
  };

  public func updateReview(
    reviews : Map.Map<Text, RTypes.ProductReview>,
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
  ) : ?RTypes.ProductReview {
    switch (reviews.get(id)) {
      case null null;
      case (?existing) {
        let updated : RTypes.ProductReview = {
          existing with
          title;
          slug;
          category;
          summary;
          specs;
          benchmarks;
          proscons;
          recommendedFor;
          price;
          priceRange;
          imageUrl;
          rating;
          isPublished;
          isFeatured;
          updatedAt = Time.now();
        };
        reviews.add(id, updated);
        ?updated;
      };
    };
  };

  public func deleteReview(
    reviews : Map.Map<Text, RTypes.ProductReview>,
    id : Text,
  ) : Bool {
    let exists = reviews.get(id) != null;
    if (exists) { reviews.remove(id) };
    exists;
  };

  public func getReview(
    reviews : Map.Map<Text, RTypes.ProductReview>,
    id : Text,
  ) : ?RTypes.ProductReviewPublic {
    switch (reviews.get(id)) {
      case null null;
      case (?r) ?toPublic(r);
    };
  };

  public func getReviewBySlug(
    reviews : Map.Map<Text, RTypes.ProductReview>,
    slug : Text,
  ) : ?RTypes.ProductReviewPublic {
    switch (reviews.values().find(func(r : RTypes.ProductReview) : Bool { r.slug == slug })) {
      case null null;
      case (?r) ?toPublic(r);
    };
  };

  public func listReviews(
    reviews : Map.Map<Text, RTypes.ProductReview>,
    filters : RTypes.ReviewFilters,
  ) : [RTypes.ProductReviewPublic] {
    reviews.values()
      .filter(func(r : RTypes.ProductReview) : Bool {
        let catOk = switch (filters.category) {
          case null true;
          case (?c) r.category == c;
        };
        let priceOk = switch (filters.priceRange) {
          case null true;
          case (?p) r.priceRange == p;
        };
        let workOk = switch (filters.workloadType) {
          case null true;
          case (?w) r.recommendedFor.find(func(wt : RTypes.WorkloadType) : Bool { wt == w }) != null;
        };
        let featOk = switch (filters.featured) {
          case null true;
          case (?f) r.isFeatured == f;
        };
        let pubOk = switch (filters.published) {
          case null true;
          case (?pub) r.isPublished == pub;
        };
        catOk and priceOk and workOk and featOk and pubOk;
      })
      .map<RTypes.ProductReview, RTypes.ProductReviewPublic>(func(r) { toPublic(r) })
      .toArray();
  };

  public func searchReviews(
    reviews : Map.Map<Text, RTypes.ProductReview>,
    searchTerm : Text,
  ) : [RTypes.ProductReviewPublic] {
    let term = searchTerm.toLower();
    reviews.values()
      .filter(func(r : RTypes.ProductReview) : Bool {
        r.title.toLower().contains(#text term) or
        r.summary.toLower().contains(#text term) or
        r.specs.cpu.toLower().contains(#text term) or
        r.specs.gpu.toLower().contains(#text term);
      })
      .map<RTypes.ProductReview, RTypes.ProductReviewPublic>(func(r) { toPublic(r) })
      .toArray();
  };

  public func getFeaturedReviews(
    reviews : Map.Map<Text, RTypes.ProductReview>,
  ) : [RTypes.ProductReviewPublic] {
    reviews.values()
      .filter(func(r : RTypes.ProductReview) : Bool { r.isFeatured and r.isPublished })
      .map<RTypes.ProductReview, RTypes.ProductReviewPublic>(func(r) { toPublic(r) })
      .toArray();
  };

  public func toPublic(review : RTypes.ProductReview) : RTypes.ProductReviewPublic {
    {
      id = review.id;
      title = review.title;
      slug = review.slug;
      category = review.category;
      summary = review.summary;
      specs = review.specs;
      benchmarks = review.benchmarks;
      proscons = review.proscons;
      recommendedFor = review.recommendedFor;
      price = review.price;
      priceRange = review.priceRange;
      imageUrl = review.imageUrl;
      rating = review.rating;
      isPublished = review.isPublished;
      isFeatured = review.isFeatured;
      createdAt = review.createdAt;
      updatedAt = review.updatedAt;
    };
  };
};
