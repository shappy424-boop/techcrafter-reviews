// Blog post domain logic
import Map "mo:core/Map";
import Time "mo:core/Time";
import Common "../types/common";
import BTypes "../types/blog";

module {
  public func createPost(
    posts : Map.Map<Text, BTypes.BlogPost>,
    state : { var nextId : Nat },
    title : Text,
    slug : Text,
    excerpt : Text,
    content : Text,
    category : BTypes.BlogCategory,
    authorName : Text,
    authorId : Common.UserId,
    imageUrl : ?Text,
    tags : [Text],
    readTimeMinutes : Nat,
  ) : BTypes.BlogPost {
    let id = state.nextId.toText();
    state.nextId += 1;
    let now = Time.now();
    let post : BTypes.BlogPost = {
      id;
      title;
      slug;
      excerpt;
      content;
      category;
      authorName;
      authorId;
      imageUrl;
      tags;
      readTimeMinutes;
      isPublished = false;
      isFeatured = false;
      createdAt = now;
      updatedAt = now;
    };
    posts.add(id, post);
    post;
  };

  public func updatePost(
    posts : Map.Map<Text, BTypes.BlogPost>,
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
  ) : ?BTypes.BlogPost {
    switch (posts.get(id)) {
      case null null;
      case (?existing) {
        let updated : BTypes.BlogPost = {
          existing with
          title;
          slug;
          excerpt;
          content;
          category;
          authorName;
          imageUrl;
          tags;
          readTimeMinutes;
          isPublished;
          isFeatured;
          updatedAt = Time.now();
        };
        posts.add(id, updated);
        ?updated;
      };
    };
  };

  public func deletePost(
    posts : Map.Map<Text, BTypes.BlogPost>,
    id : Text,
  ) : Bool {
    let exists = posts.get(id) != null;
    if (exists) { posts.remove(id) };
    exists;
  };

  public func getPost(
    posts : Map.Map<Text, BTypes.BlogPost>,
    id : Text,
  ) : ?BTypes.BlogPostPublic {
    switch (posts.get(id)) {
      case null null;
      case (?p) ?toPublic(p);
    };
  };

  public func getPostBySlug(
    posts : Map.Map<Text, BTypes.BlogPost>,
    slug : Text,
  ) : ?BTypes.BlogPostPublic {
    switch (posts.values().find(func(p : BTypes.BlogPost) : Bool { p.slug == slug })) {
      case null null;
      case (?p) ?toPublic(p);
    };
  };

  public func listPosts(
    posts : Map.Map<Text, BTypes.BlogPost>,
    filters : BTypes.BlogFilters,
  ) : [BTypes.BlogListItem] {
    posts.values()
      .filter(func(p : BTypes.BlogPost) : Bool {
        let catOk = switch (filters.category) {
          case null true;
          case (?c) p.category == c;
        };
        let pubOk = switch (filters.published) {
          case null true;
          case (?pub) p.isPublished == pub;
        };
        let featOk = switch (filters.featured) {
          case null true;
          case (?f) p.isFeatured == f;
        };
        catOk and pubOk and featOk;
      })
      .map<BTypes.BlogPost, BTypes.BlogListItem>(func(p) { toListItem(p) })
      .toArray();
  };

  public func searchPosts(
    posts : Map.Map<Text, BTypes.BlogPost>,
    searchTerm : Text,
  ) : [BTypes.BlogListItem] {
    let term = searchTerm.toLower();
    posts.values()
      .filter(func(p : BTypes.BlogPost) : Bool {
        p.title.toLower().contains(#text term) or
        p.excerpt.toLower().contains(#text term) or
        p.tags.find(func(t : Text) : Bool { t.toLower().contains(#text term) }) != null;
      })
      .map<BTypes.BlogPost, BTypes.BlogListItem>(func(p) { toListItem(p) })
      .toArray();
  };

  public func getFeaturedPosts(
    posts : Map.Map<Text, BTypes.BlogPost>,
  ) : [BTypes.BlogListItem] {
    posts.values()
      .filter(func(p : BTypes.BlogPost) : Bool { p.isFeatured and p.isPublished })
      .map<BTypes.BlogPost, BTypes.BlogListItem>(func(p) { toListItem(p) })
      .toArray();
  };

  public func getRelatedPosts(
    posts : Map.Map<Text, BTypes.BlogPost>,
    category : BTypes.BlogCategory,
    excludeId : Text,
  ) : [BTypes.BlogListItem] {
    posts.values()
      .filter(func(p : BTypes.BlogPost) : Bool {
        p.category == category and p.id != excludeId and p.isPublished;
      })
      .take(4)
      .map<BTypes.BlogPost, BTypes.BlogListItem>(func(p) { toListItem(p) })
      .toArray();
  };

  public func toPublic(post : BTypes.BlogPost) : BTypes.BlogPostPublic {
    {
      id = post.id;
      title = post.title;
      slug = post.slug;
      excerpt = post.excerpt;
      content = post.content;
      category = post.category;
      authorName = post.authorName;
      imageUrl = post.imageUrl;
      tags = post.tags;
      readTimeMinutes = post.readTimeMinutes;
      isPublished = post.isPublished;
      isFeatured = post.isFeatured;
      createdAt = post.createdAt;
      updatedAt = post.updatedAt;
    };
  };

  public func toListItem(post : BTypes.BlogPost) : BTypes.BlogListItem {
    {
      id = post.id;
      title = post.title;
      slug = post.slug;
      excerpt = post.excerpt;
      category = post.category;
      authorName = post.authorName;
      imageUrl = post.imageUrl;
      tags = post.tags;
      readTimeMinutes = post.readTimeMinutes;
      isPublished = post.isPublished;
      isFeatured = post.isFeatured;
      createdAt = post.createdAt;
    };
  };
};
