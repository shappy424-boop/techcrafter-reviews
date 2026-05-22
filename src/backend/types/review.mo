// Product review domain types
import Common "common";

module {
  public type ProductCategory = {
    #laptop;
    #gpu;
  };

  public type PriceRange = {
    #budget;
    #midRange;
    #highEnd;
    #flagship;
  };

  public type WorkloadType = {
    #aiTraining;
    #videoEditing;
    #gaming;
    #generalCreation;
    #rendering;
  };

  public type ProductSpecs = {
    cpu : Text;
    gpu : Text;
    ram : Text;
    storage : Text;
    display : Text;
    battery : Text;
    price : Text;
  };

  public type BenchmarkScore = {
    name : Text;
    score : Nat;
    unit : Text;
    notes : ?Text;
  };

  public type ProCon = {
    text : Text;
    sentiment : { #pro; #con };
  };

  public type ProductReview = {
    id : Text;
    title : Text;
    slug : Text;
    category : ProductCategory;
    summary : Text;
    specs : ProductSpecs;
    benchmarks : [BenchmarkScore];
    proscons : [ProCon];
    recommendedFor : [WorkloadType];
    price : Nat;
    priceRange : PriceRange;
    imageUrl : ?Text;
    rating : Nat; // 1-10
    isPublished : Bool;
    isFeatured : Bool;
    createdAt : Common.Timestamp;
    updatedAt : Common.Timestamp;
    authorId : Common.UserId;
  };

  public type ProductReviewPublic = {
    id : Text;
    title : Text;
    slug : Text;
    category : ProductCategory;
    summary : Text;
    specs : ProductSpecs;
    benchmarks : [BenchmarkScore];
    proscons : [ProCon];
    recommendedFor : [WorkloadType];
    price : Nat;
    priceRange : PriceRange;
    imageUrl : ?Text;
    rating : Nat;
    isPublished : Bool;
    isFeatured : Bool;
    createdAt : Common.Timestamp;
    updatedAt : Common.Timestamp;
  };

  public type ReviewFilters = {
    category : ?ProductCategory;
    priceRange : ?PriceRange;
    workloadType : ?WorkloadType;
    featured : ?Bool;
    published : ?Bool;
  };
};
