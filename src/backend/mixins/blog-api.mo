// Public API mixin for the blog post domain
import Map "mo:core/Map";
import Common "../types/common";
import BTypes "../types/blog";
import BlogLib "../lib/blog";

mixin (
  posts : Map.Map<Text, BTypes.BlogPost>,
  blogState : { var nextId : Nat },
  admins : Map.Map<Common.UserId, Common.Timestamp>,
) {
  // ── Public read (query) ────────────────────────────────────────────────────

  public query func getPost(id : Text) : async ?BTypes.BlogPostPublic {
    BlogLib.getPost(posts, id);
  };

  public query func getPostBySlug(slug : Text) : async ?BTypes.BlogPostPublic {
    BlogLib.getPostBySlug(posts, slug);
  };

  public query func listPosts(filters : BTypes.BlogFilters) : async [BTypes.BlogListItem] {
    BlogLib.listPosts(posts, filters);
  };

  public query func searchPosts(searchTerm : Text) : async [BTypes.BlogListItem] {
    BlogLib.searchPosts(posts, searchTerm);
  };

  public query func getFeaturedPosts() : async [BTypes.BlogListItem] {
    BlogLib.getFeaturedPosts(posts);
  };

  public query func getRelatedPosts(category : BTypes.BlogCategory, excludeId : Text) : async [BTypes.BlogListItem] {
    BlogLib.getRelatedPosts(posts, category, excludeId);
  };

  // ── Admin mutations (update) ───────────────────────────────────────────────

  public shared ({ caller }) func createPost(
    title : Text,
    slug : Text,
    excerpt : Text,
    content : Text,
    category : BTypes.BlogCategory,
    authorName : Text,
    imageUrl : ?Text,
    tags : [Text],
    readTimeMinutes : Nat,
  ) : async Common.Result<BTypes.BlogPostPublic, Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    let post = BlogLib.createPost(
      posts, blogState, title, slug, excerpt, content, category, authorName, caller, imageUrl, tags, readTimeMinutes,
    );
    #ok(BlogLib.toPublic(post));
  };

  public shared ({ caller }) func updatePost(
    id : Text,
    title : Text,
    slug : Text,
    excerpt : Text,
    content : Text,
    category : BTypes.BlogCategory,
    authorName : Text,
    imageUrl : ?Text,
    tags : [Text],
    readTimeMinutes : Nat,
    isPublished : Bool,
    isFeatured : Bool,
  ) : async Common.Result<BTypes.BlogPostPublic, Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    switch (BlogLib.updatePost(
      posts, id, title, slug, excerpt, content, category, authorName, imageUrl, tags, readTimeMinutes, isPublished, isFeatured,
    )) {
      case null #err(#notFound);
      case (?updated) #ok(BlogLib.toPublic(updated));
    };
  };

  public shared ({ caller }) func deletePost(id : Text) : async Common.Result<(), Common.Error> {
    if (not admins.containsKey(caller)) {
      return #err(#notAuthorized);
    };
    if (BlogLib.deletePost(posts, id)) #ok(())
    else #err(#notFound);
  };
};
