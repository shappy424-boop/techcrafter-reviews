// Blog post domain types
import Common "common";

module {
  public type BlogCategory = {
    #aiWorkflows;
    #hardwareTrends;
    #benchmarks;
    #creatorGuides;
    #news;
  };

  public type BlogPost = {
    id : Text;
    title : Text;
    slug : Text;
    excerpt : Text;
    content : Text; // markdown
    category : BlogCategory;
    authorName : Text;
    authorId : Common.UserId;
    imageUrl : ?Text;
    tags : [Text];
    readTimeMinutes : Nat;
    isPublished : Bool;
    isFeatured : Bool;
    createdAt : Common.Timestamp;
    updatedAt : Common.Timestamp;
  };

  public type BlogPostPublic = {
    id : Text;
    title : Text;
    slug : Text;
    excerpt : Text;
    content : Text;
    category : BlogCategory;
    authorName : Text;
    imageUrl : ?Text;
    tags : [Text];
    readTimeMinutes : Nat;
    isPublished : Bool;
    isFeatured : Bool;
    createdAt : Common.Timestamp;
    updatedAt : Common.Timestamp;
  };

  public type BlogListItem = {
    id : Text;
    title : Text;
    slug : Text;
    excerpt : Text;
    category : BlogCategory;
    authorName : Text;
    imageUrl : ?Text;
    tags : [Text];
    readTimeMinutes : Nat;
    isPublished : Bool;
    isFeatured : Bool;
    createdAt : Common.Timestamp;
  };

  public type BlogFilters = {
    category : ?BlogCategory;
    published : ?Bool;
    featured : ?Bool;
  };
};
