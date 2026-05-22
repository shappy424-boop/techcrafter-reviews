import { createActor } from "@/backend";
import type { BlogListItem, ProductReviewPublic } from "@/backend";
import { PriceRange, ProductCategory } from "@/backend";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Skeleton } from "@/components/ui/skeleton";
import { useActor } from "@caffeineai/core-infrastructure";
import { useQuery } from "@tanstack/react-query";
import { Link } from "@tanstack/react-router";

// ── Helpers ──────────────────────────────────────────────────────────────────

function formatDate(ts: bigint): string {
  return new Date(Number(ts) / 1_000_000).toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
  });
}

function categoryLabel(cat: ProductCategory): string {
  return cat === ProductCategory.laptop ? "Laptop" : "GPU";
}

function priceRangeLabel(pr: PriceRange): string {
  const map: Record<PriceRange, string> = {
    [PriceRange.budget]: "Budget",
    [PriceRange.midRange]: "Mid-Range",
    [PriceRange.highEnd]: "High-End",
    [PriceRange.flagship]: "Flagship",
  };
  return map[pr] ?? pr;
}

function blogCategoryLabel(cat: string): string {
  const map: Record<string, string> = {
    aiWorkflows: "AI Workflows",
    hardwareTrends: "Hardware Trends",
    benchmarks: "Benchmarks",
    creatorGuides: "Creator Guides",
    news: "News",
  };
  return map[cat] ?? cat;
}

function categoryGradient(cat: ProductCategory): string {
  return cat === ProductCategory.laptop
    ? "from-primary/20 via-primary/10 to-background"
    : "from-cyan-500/20 via-primary/10 to-background";
}

// ── Sub-components ────────────────────────────────────────────────────────────

function ReviewCardSkeleton() {
  return (
    <div className="rounded-xl border border-border bg-card overflow-hidden flex flex-col">
      <Skeleton className="h-44 w-full rounded-none" />
      <div className="p-5 space-y-3 flex-1">
        <Skeleton className="h-4 w-24" />
        <Skeleton className="h-5 w-3/4" />
        <Skeleton className="h-4 w-full" />
        <Skeleton className="h-4 w-2/3" />
      </div>
    </div>
  );
}

interface ReviewCardProps {
  review: ProductReviewPublic;
  index: number;
}

function ReviewCard({ review, index }: ReviewCardProps) {
  const rating = Number(review.rating);
  const ratingColor =
    rating >= 8
      ? "text-green-400"
      : rating >= 6
        ? "text-primary"
        : "text-muted-foreground";

  return (
    <article
      className="rounded-xl border border-border bg-card overflow-hidden flex flex-col hover:border-primary/50 transition-colors duration-200"
      data-ocid={`featured_reviews.item.${index + 1}`}
    >
      <div
        className={`h-44 bg-gradient-to-br ${categoryGradient(review.category)} flex items-center justify-center relative`}
      >
        {review.category === ProductCategory.laptop ? (
          <svg
            width="64"
            height="48"
            viewBox="0 0 64 48"
            fill="none"
            aria-hidden={true}
          >
            <rect
              x="4"
              y="4"
              width="56"
              height="34"
              rx="3"
              stroke="currentColor"
              strokeWidth="2"
              className="text-primary/40"
              fill="none"
            />
            <rect
              x="10"
              y="10"
              width="44"
              height="22"
              rx="1"
              className="text-primary/20"
              fill="currentColor"
            />
            <path
              d="M0 44h64M8 44h48a2 2 0 000-4H8a2 2 0 000 4z"
              stroke="currentColor"
              strokeWidth="1.5"
              className="text-primary/40"
            />
          </svg>
        ) : (
          <svg
            width="60"
            height="52"
            viewBox="0 0 60 52"
            fill="none"
            aria-hidden={true}
          >
            <rect
              x="4"
              y="8"
              width="52"
              height="36"
              rx="4"
              stroke="currentColor"
              strokeWidth="2"
              className="text-primary/40"
              fill="none"
            />
            <rect
              x="12"
              y="16"
              width="20"
              height="20"
              rx="2"
              className="text-primary/20"
              fill="currentColor"
            />
            <circle
              cx="42"
              cy="26"
              r="7"
              stroke="currentColor"
              strokeWidth="1.5"
              className="text-primary/40"
            />
            <rect
              x="0"
              y="18"
              width="4"
              height="8"
              rx="1"
              className="text-primary/30"
              fill="currentColor"
            />
            <rect
              x="56"
              y="18"
              width="4"
              height="8"
              rx="1"
              className="text-primary/30"
              fill="currentColor"
            />
          </svg>
        )}
        <span className="absolute top-3 right-3 bg-background/80 backdrop-blur-sm border border-border rounded-md px-2 py-0.5 text-xs font-mono font-semibold">
          <span className={ratingColor}>{rating}</span>
          <span className="text-muted-foreground">/10</span>
        </span>
      </div>

      <div className="p-5 flex flex-col flex-1 gap-2">
        <div className="flex items-center gap-2 flex-wrap">
          <Badge variant="secondary" className="text-xs">
            #{categoryLabel(review.category)}
          </Badge>
          <Badge variant="outline" className="text-xs text-muted-foreground">
            {priceRangeLabel(review.priceRange)}
          </Badge>
        </div>
        <h3 className="font-display font-semibold text-foreground leading-snug line-clamp-2">
          {review.title}
        </h3>
        <p className="text-sm text-muted-foreground line-clamp-2 flex-1">
          {review.summary}
        </p>
        <Link
          to="/products/$slug"
          params={{ slug: review.slug }}
          className="text-primary text-sm font-semibold hover:text-primary/80 transition-colors flex items-center gap-1 mt-1"
          data-ocid={`featured_reviews.read_link.${index + 1}`}
        >
          Read Review
          <svg
            width="14"
            height="14"
            viewBox="0 0 14 14"
            fill="none"
            aria-hidden={true}
          >
            <path
              d="M3 7h8M8 4l3 3-3 3"
              stroke="currentColor"
              strokeWidth="1.5"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
        </Link>
      </div>
    </article>
  );
}

function BlogCardSkeleton() {
  return (
    <div className="blog-post-card flex flex-col">
      <Skeleton className="h-48 w-full rounded-none" />
      <div className="p-6 space-y-3">
        <Skeleton className="h-4 w-20" />
        <Skeleton className="h-5 w-3/4" />
        <Skeleton className="h-4 w-full" />
        <Skeleton className="h-4 w-2/3" />
      </div>
    </div>
  );
}

interface BlogCardProps {
  post: BlogListItem;
  index: number;
}

function BlogCard({ post, index }: BlogCardProps) {
  return (
    <article
      className="blog-post-card flex flex-col group"
      data-ocid={`blog_posts.item.${index + 1}`}
    >
      <div className="blog-post-header flex items-center justify-center bg-gradient-to-br from-primary/15 via-primary/5 to-background">
        <svg
          width="48"
          height="48"
          viewBox="0 0 48 48"
          fill="none"
          aria-hidden={true}
        >
          <rect
            x="6"
            y="8"
            width="36"
            height="32"
            rx="3"
            stroke="currentColor"
            strokeWidth="1.5"
            className="text-primary/30"
            fill="none"
          />
          <path
            d="M13 17h22M13 23h22M13 29h14"
            stroke="currentColor"
            strokeWidth="1.5"
            strokeLinecap="round"
            className="text-primary/40"
          />
        </svg>
      </div>

      <div className="blog-post-content flex-1 flex flex-col">
        <span className="blog-post-date mb-1">
          {blogCategoryLabel(post.category)}
        </span>
        <h3 className="blog-post-title line-clamp-2">{post.title}</h3>
        <p className="blog-post-excerpt flex-1">{post.excerpt}</p>
        <div className="blog-post-author mt-auto">
          <span className="w-6 h-6 rounded-full bg-primary/20 flex items-center justify-center text-xs font-semibold text-primary flex-shrink-0">
            {post.authorName.charAt(0).toUpperCase()}
          </span>
          <span>{post.authorName}</span>
          <span className="ml-auto flex items-center gap-1">
            <svg
              width="12"
              height="12"
              viewBox="0 0 12 12"
              fill="none"
              aria-hidden={true}
            >
              <circle
                cx="6"
                cy="6"
                r="5"
                stroke="currentColor"
                strokeWidth="1.2"
              />
              <path
                d="M6 3v3l2 1"
                stroke="currentColor"
                strokeWidth="1.2"
                strokeLinecap="round"
              />
            </svg>
            {Number(post.readTimeMinutes)} min
          </span>
          <span>·</span>
          <span>{formatDate(post.createdAt)}</span>
        </div>
        <Link
          to="/blog/$slug"
          params={{ slug: post.slug }}
          className="mt-4 text-primary text-sm font-semibold hover:text-primary/80 transition-colors flex items-center gap-1"
          data-ocid={`blog_posts.read_link.${index + 1}`}
        >
          Read More
          <svg
            width="14"
            height="14"
            viewBox="0 0 14 14"
            fill="none"
            aria-hidden={true}
          >
            <path
              d="M3 7h8M8 4l3 3-3 3"
              stroke="currentColor"
              strokeWidth="1.5"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
        </Link>
      </div>
    </article>
  );
}

// ── Main Page ─────────────────────────────────────────────────────────────────

export default function HomePage() {
  const { actor, isFetching } = useActor(createActor);

  const reviewsQuery = useQuery<ProductReviewPublic[]>({
    queryKey: ["featured-reviews"],
    queryFn: async () => {
      if (!actor) return [];
      return actor.getFeaturedReviews();
    },
    enabled: !!actor && !isFetching,
  });

  const postsQuery = useQuery<BlogListItem[]>({
    queryKey: ["featured-posts"],
    queryFn: async () => {
      if (!actor) return [];
      return actor.getFeaturedPosts();
    },
    enabled: !!actor && !isFetching,
  });

  const reviews = reviewsQuery.data ?? [];
  const posts = postsQuery.data ?? [];

  const laptopCount = reviews.filter(
    (r) => r.category === ProductCategory.laptop,
  ).length;
  const gpuCount = reviews.filter(
    (r) => r.category === ProductCategory.gpu,
  ).length;

  return (
    <>
      {/* ── Hero ──────────────────────────────────────────────────────────── */}
      <section
        className="relative overflow-hidden bg-background border-b border-border"
        data-ocid="hero.section"
      >
        <div
          aria-hidden={true}
          className="pointer-events-none absolute inset-0"
          style={{
            backgroundImage:
              "linear-gradient(oklch(var(--border)) 1px, transparent 1px), linear-gradient(90deg, oklch(var(--border)) 1px, transparent 1px)",
            backgroundSize: "48px 48px",
            opacity: 0.35,
          }}
        />
        <div
          aria-hidden={true}
          className="pointer-events-none absolute top-0 left-1/2 -translate-x-1/2 w-[800px] h-[400px] rounded-full"
          style={{
            background:
              "radial-gradient(ellipse at center, oklch(var(--primary) / 0.12) 0%, transparent 70%)",
          }}
        />

        <div className="relative max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-24 sm:py-32 text-center">
          <div className="inline-flex items-center gap-2 bg-primary/10 border border-primary/20 rounded-full px-4 py-1.5 mb-6">
            <span className="w-2 h-2 rounded-full bg-primary animate-pulse" />
            <span className="text-xs font-mono text-primary font-medium">
              Expert Hardware Reviews
            </span>
          </div>

          <h1 className="font-display text-4xl sm:text-5xl lg:text-6xl font-bold text-foreground tracking-tight leading-tight mb-6">
            The Best Hardware for{" "}
            <span style={{ color: "oklch(var(--primary))" }}>
              AI Content Creators
            </span>
          </h1>

          <p className="text-lg sm:text-xl text-muted-foreground max-w-2xl mx-auto mb-10 leading-relaxed">
            Expert reviews and comparisons of laptops and GPUs built for AI
            workflows, video editing, and content creation
          </p>

          <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
            <Button
              asChild
              size="lg"
              className="font-semibold min-w-[160px]"
              data-ocid="hero.primary_button"
            >
              <Link to="/products">Browse Reviews</Link>
            </Button>
            <Button
              asChild
              variant="outline"
              size="lg"
              className="font-semibold min-w-[160px]"
              data-ocid="hero.secondary_button"
            >
              <Link to="/blog">Read the Blog</Link>
            </Button>
          </div>

          <div className="flex items-center justify-center gap-8 mt-12 text-center">
            {[
              { value: "100+", label: "Reviews" },
              { value: "10", label: "Point Scale" },
              { value: "AI", label: "Workflow Focus" },
            ].map((stat) => (
              <div key={stat.label} className="flex flex-col gap-0.5">
                <span
                  className="font-mono font-bold text-xl"
                  style={{ color: "oklch(var(--primary))" }}
                >
                  {stat.value}
                </span>
                <span className="text-xs text-muted-foreground">
                  {stat.label}
                </span>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ── Featured Reviews ──────────────────────────────────────────────── */}
      <section
        className="bg-background py-16 sm:py-20"
        data-ocid="featured_reviews.section"
      >
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-end justify-between mb-10">
            <div>
              <p className="text-xs font-mono text-primary mb-1 uppercase tracking-widest">
                Curated
              </p>
              <h2 className="font-display text-2xl sm:text-3xl font-bold text-foreground">
                Featured Reviews
              </h2>
            </div>
            <Link
              to="/products"
              className="text-sm text-primary font-semibold hover:text-primary/80 transition-colors hidden sm:flex items-center gap-1"
              data-ocid="featured_reviews.view_all_link"
            >
              View all
              <svg
                width="14"
                height="14"
                viewBox="0 0 14 14"
                fill="none"
                aria-hidden={true}
              >
                <path
                  d="M3 7h8M8 4l3 3-3 3"
                  stroke="currentColor"
                  strokeWidth="1.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              </svg>
            </Link>
          </div>

          {reviewsQuery.isError && (
            <div
              className="text-center py-12 text-muted-foreground"
              data-ocid="featured_reviews.error_state"
            >
              Failed to load reviews. Please try again later.
            </div>
          )}

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
            {reviewsQuery.isLoading
              ? [0, 1, 2, 3, 4, 5].map((n) => <ReviewCardSkeleton key={n} />)
              : reviews
                  .slice(0, 6)
                  .map((review, i) => (
                    <ReviewCard key={review.id} review={review} index={i} />
                  ))}
          </div>

          {!reviewsQuery.isLoading &&
            reviews.length === 0 &&
            !reviewsQuery.isError && (
              <div
                className="text-center py-16 text-muted-foreground"
                data-ocid="featured_reviews.empty_state"
              >
                <p className="text-lg font-semibold mb-1">
                  No featured reviews yet
                </p>
                <p className="text-sm">Check back soon for our latest picks.</p>
              </div>
            )}
        </div>
      </section>

      {/* ── Category Quick-links ──────────────────────────────────────────── */}
      <section
        className="bg-muted/30 border-y border-border py-12 sm:py-16"
        data-ocid="categories.section"
      >
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="font-display text-2xl sm:text-3xl font-bold text-foreground mb-8 text-center">
            Browse by Category
          </h2>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-6 max-w-3xl mx-auto">
            <Link
              to="/products"
              search={{ category: "laptop" }}
              className="rounded-xl border border-border bg-card hover:border-primary/50 transition-colors duration-200 p-8 flex flex-col items-center gap-4 group"
              data-ocid="categories.laptop_card"
            >
              <div className="w-16 h-16 rounded-2xl bg-primary/10 flex items-center justify-center">
                <svg
                  width="36"
                  height="28"
                  viewBox="0 0 36 28"
                  fill="none"
                  aria-hidden={true}
                >
                  <rect
                    x="2"
                    y="2"
                    width="32"
                    height="20"
                    rx="2"
                    stroke="currentColor"
                    strokeWidth="1.75"
                    className="text-primary"
                  />
                  <rect
                    x="6"
                    y="5"
                    width="24"
                    height="14"
                    rx="1"
                    fill="currentColor"
                    className="text-primary/20"
                  />
                  <path
                    d="M0 26h36M6 26h24a1 1 0 000-2H6a1 1 0 000 2z"
                    stroke="currentColor"
                    strokeWidth="1.5"
                    className="text-primary"
                  />
                </svg>
              </div>
              <div className="text-center">
                <h3 className="font-display font-bold text-xl text-foreground mb-1 group-hover:text-primary transition-colors">
                  Laptops
                </h3>
                <p className="text-sm text-muted-foreground">
                  {laptopCount > 0
                    ? `${laptopCount} reviews`
                    : "AI-focused workstations"}
                </p>
              </div>
              <span className="text-xs font-mono font-semibold text-primary opacity-0 group-hover:opacity-100 transition-opacity">
                Browse laptops →
              </span>
            </Link>

            <Link
              to="/products"
              search={{ category: "gpu" }}
              className="rounded-xl border border-border bg-card hover:border-primary/50 transition-colors duration-200 p-8 flex flex-col items-center gap-4 group"
              data-ocid="categories.gpu_card"
            >
              <div className="w-16 h-16 rounded-2xl bg-primary/10 flex items-center justify-center">
                <svg
                  width="36"
                  height="32"
                  viewBox="0 0 36 32"
                  fill="none"
                  aria-hidden={true}
                >
                  <rect
                    x="2"
                    y="5"
                    width="32"
                    height="22"
                    rx="3"
                    stroke="currentColor"
                    strokeWidth="1.75"
                    className="text-primary"
                  />
                  <rect
                    x="8"
                    y="10"
                    width="12"
                    height="12"
                    rx="1.5"
                    fill="currentColor"
                    className="text-primary/20"
                    stroke="currentColor"
                    strokeWidth="1.2"
                  />
                  <circle
                    cx="26"
                    cy="16"
                    r="4"
                    stroke="currentColor"
                    strokeWidth="1.5"
                    className="text-primary"
                  />
                  <rect
                    x="0"
                    y="10"
                    width="2"
                    height="5"
                    rx="1"
                    fill="currentColor"
                    className="text-primary/40"
                  />
                  <rect
                    x="34"
                    y="10"
                    width="2"
                    height="5"
                    rx="1"
                    fill="currentColor"
                    className="text-primary/40"
                  />
                  <path
                    d="M8 28v3M16 28v3M24 28v3"
                    stroke="currentColor"
                    strokeWidth="1.5"
                    strokeLinecap="round"
                    className="text-primary/50"
                  />
                </svg>
              </div>
              <div className="text-center">
                <h3 className="font-display font-bold text-xl text-foreground mb-1 group-hover:text-primary transition-colors">
                  GPUs
                </h3>
                <p className="text-sm text-muted-foreground">
                  {gpuCount > 0
                    ? `${gpuCount} reviews`
                    : "Rendering & AI acceleration"}
                </p>
              </div>
              <span className="text-xs font-mono font-semibold text-primary opacity-0 group-hover:opacity-100 transition-opacity">
                Browse GPUs →
              </span>
            </Link>
          </div>
        </div>
      </section>

      {/* ── Latest Blog Posts ─────────────────────────────────────────────── */}
      <section
        className="bg-background py-16 sm:py-20"
        data-ocid="blog_posts.section"
      >
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-end justify-between mb-10">
            <div>
              <p className="text-xs font-mono text-primary mb-1 uppercase tracking-widest">
                Editorial
              </p>
              <h2 className="font-display text-2xl sm:text-3xl font-bold text-foreground">
                From the Blog
              </h2>
            </div>
            <Link
              to="/blog"
              className="text-sm text-primary font-semibold hover:text-primary/80 transition-colors hidden sm:flex items-center gap-1"
              data-ocid="blog_posts.view_all_link"
            >
              View all posts
              <svg
                width="14"
                height="14"
                viewBox="0 0 14 14"
                fill="none"
                aria-hidden={true}
              >
                <path
                  d="M3 7h8M8 4l3 3-3 3"
                  stroke="currentColor"
                  strokeWidth="1.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              </svg>
            </Link>
          </div>

          {postsQuery.isError && (
            <div
              className="text-center py-12 text-muted-foreground"
              data-ocid="blog_posts.error_state"
            >
              Failed to load posts. Please try again later.
            </div>
          )}

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
            {postsQuery.isLoading
              ? [0, 1, 2].map((n) => <BlogCardSkeleton key={n} />)
              : posts
                  .slice(0, 3)
                  .map((post, i) => (
                    <BlogCard key={post.id} post={post} index={i} />
                  ))}
          </div>

          {!postsQuery.isLoading &&
            posts.length === 0 &&
            !postsQuery.isError && (
              <div
                className="text-center py-16 text-muted-foreground"
                data-ocid="blog_posts.empty_state"
              >
                <p className="text-lg font-semibold mb-1">No posts yet</p>
                <p className="text-sm">Check back soon for expert insights.</p>
              </div>
            )}

          <div className="text-center mt-10 sm:hidden">
            <Button
              asChild
              variant="outline"
              data-ocid="blog_posts.view_all_button"
            >
              <Link to="/blog">View all posts</Link>
            </Button>
          </div>
        </div>
      </section>

      {/* ── Value Proposition Strip ───────────────────────────────────────── */}
      <section
        className="bg-muted/30 border-t border-border py-12 sm:py-16"
        data-ocid="value_props.section"
      >
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-8">
            {[
              {
                icon: (
                  <svg
                    width="28"
                    height="28"
                    viewBox="0 0 28 28"
                    fill="none"
                    aria-hidden={true}
                  >
                    <path
                      d="M5 4h18v20H5z"
                      stroke="currentColor"
                      strokeWidth="1.5"
                      strokeLinejoin="round"
                    />
                    <path
                      d="M9 10h10M9 14h10M9 18h6"
                      stroke="currentColor"
                      strokeWidth="1.5"
                      strokeLinecap="round"
                    />
                  </svg>
                ),
                title: "In-Depth Specs",
                desc: "Every review covers CPU, GPU, RAM, thermal performance, and connectivity — the full technical picture.",
              },
              {
                icon: (
                  <svg
                    width="28"
                    height="28"
                    viewBox="0 0 28 28"
                    fill="none"
                    aria-hidden={true}
                  >
                    <rect
                      x="3"
                      y="3"
                      width="22"
                      height="22"
                      rx="3"
                      stroke="currentColor"
                      strokeWidth="1.5"
                    />
                    <path
                      d="M7 20l4-6 4 4 4-8"
                      stroke="currentColor"
                      strokeWidth="1.5"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                    />
                  </svg>
                ),
                title: "Real Benchmarks",
                desc: "Scored on reproducible, real-world benchmarks — not synthetic tests designed to flatter hardware.",
              },
              {
                icon: (
                  <svg
                    width="28"
                    height="28"
                    viewBox="0 0 28 28"
                    fill="none"
                    aria-hidden={true}
                  >
                    <circle
                      cx="14"
                      cy="14"
                      r="10"
                      stroke="currentColor"
                      strokeWidth="1.5"
                    />
                    <path
                      d="M14 8v6l4 2"
                      stroke="currentColor"
                      strokeWidth="1.5"
                      strokeLinecap="round"
                    />
                    <circle cx="14" cy="14" r="2" fill="currentColor" />
                  </svg>
                ),
                title: "AI Workflow Focus",
                desc: "Tests prioritize inference speed, VRAM headroom, and sustained throughput for real AI creator pipelines.",
              },
            ].map((prop, i) => (
              <div
                key={prop.title}
                className="flex flex-col items-center sm:items-start text-center sm:text-left gap-3"
                data-ocid={`value_props.item.${i + 1}`}
              >
                <div
                  className="w-12 h-12 rounded-xl flex items-center justify-center flex-shrink-0"
                  style={{
                    background: "oklch(var(--primary) / 0.1)",
                    color: "oklch(var(--primary))",
                  }}
                >
                  {prop.icon}
                </div>
                <div>
                  <h3 className="font-display font-bold text-foreground mb-1">
                    {prop.title}
                  </h3>
                  <p className="text-sm text-muted-foreground leading-relaxed">
                    {prop.desc}
                  </p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>
    </>
  );
}
