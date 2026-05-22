import type { BlogListItem, BlogPostPublic } from "@/backend";
import { BlogCategory } from "@/backend";
import { Badge } from "@/components/ui/badge";
import { Skeleton } from "@/components/ui/skeleton";
import { createActor } from "@/lib/backend";
import { useActor } from "@caffeineai/core-infrastructure";
import { useQuery } from "@tanstack/react-query";
import { Link } from "@tanstack/react-router";
import { useParams } from "@tanstack/react-router";
import { ArrowLeft, Calendar, ChevronRight, Clock, User } from "lucide-react";
import { Fragment } from "react";

// ── Category metadata ──────────────────────────────────────────────────────────
const CATEGORY_META: Record<
  BlogCategory,
  { label: string; className: string }
> = {
  [BlogCategory.aiWorkflows]: {
    label: "AI Workflows",
    className: "bg-primary/15 text-primary border-primary/30",
  },
  [BlogCategory.hardwareTrends]: {
    label: "Hardware Trends",
    className: "bg-accent/15 text-accent border-accent/30",
  },
  [BlogCategory.benchmarks]: {
    label: "Benchmarks",
    className: "bg-chart-3/15 text-chart-3 border-chart-3/30",
  },
  [BlogCategory.creatorGuides]: {
    label: "Creator Guides",
    className: "bg-chart-2/15 text-chart-2 border-chart-2/30",
  },
  [BlogCategory.news]: {
    label: "News",
    className: "bg-chart-4/15 text-chart-4 border-chart-4/30",
  },
};

// ── Hero gradient map per category ────────────────────────────────────────────
const HERO_GRADIENT: Record<BlogCategory, string> = {
  [BlogCategory.aiWorkflows]: "from-primary/20 via-background to-background",
  [BlogCategory.hardwareTrends]: "from-accent/20 via-background to-background",
  [BlogCategory.benchmarks]: "from-chart-3/20 via-background to-background",
  [BlogCategory.creatorGuides]: "from-chart-2/20 via-background to-background",
  [BlogCategory.news]: "from-chart-4/20 via-background to-background",
};

// ── Inline markdown renderer ──────────────────────────────────────────────────
function renderMarkdown(content: string): React.ReactNode[] {
  const blocks = content.split(/\n\n+/);
  return blocks.map((block) => {
    const trimmed = block.trim();
    if (!trimmed) return null;
    const keyBase = trimmed.slice(0, 32);

    // Heading h2: # ...
    if (/^# /.test(trimmed)) {
      return <h2 key={keyBase}>{inlineFormat(trimmed.replace(/^# /, ""))}</h2>;
    }
    // Heading h3: ## ...
    if (/^## /.test(trimmed)) {
      return <h3 key={keyBase}>{inlineFormat(trimmed.replace(/^## /, ""))}</h3>;
    }
    // Unordered list: lines starting with "- "
    const listLines = trimmed
      .split("\n")
      .filter((l) => l.trimStart().startsWith("- "));
    const isAllList =
      listLines.length > 0 &&
      trimmed
        .split("\n")
        .every((l) => l.trim() === "" || l.trimStart().startsWith("- "));
    if (isAllList) {
      return (
        <ul key={keyBase}>
          {listLines.map((line) => (
            <li key={line.slice(0, 32)}>
              {inlineFormat(line.replace(/^\s*- /, ""))}
            </li>
          ))}
        </ul>
      );
    }
    // Normal paragraph
    return <p key={keyBase}>{inlineFormat(trimmed)}</p>;
  });
}

function inlineFormat(text: string): React.ReactNode[] {
  // Split by **bold** markers
  const parts = text.split(/(\*\*[^*]+\*\*)/u);
  return parts.map((part) => {
    if (part.startsWith("**") && part.endsWith("**")) {
      const inner = part.slice(2, -2);
      return <strong key={inner}>{inner}</strong>;
    }
    return <Fragment key={part}>{part}</Fragment>;
  });
}

// ── Hooks ─────────────────────────────────────────────────────────────────────
function usePostBySlug(slug: string) {
  const { actor, isFetching } = useActor(createActor);
  return useQuery<BlogPostPublic | null>({
    queryKey: ["blog-post", slug],
    queryFn: async () => {
      if (!actor) return null;
      return actor.getPostBySlug(slug);
    },
    enabled: !!actor && !isFetching,
  });
}

function useRelatedPosts(
  category: BlogCategory | undefined,
  excludeId: string | undefined,
) {
  const { actor, isFetching } = useActor(createActor);
  return useQuery<BlogListItem[]>({
    queryKey: ["related-posts", category, excludeId],
    queryFn: async () => {
      if (!actor || !category || !excludeId) return [];
      return actor.getRelatedPosts(category, excludeId);
    },
    enabled: !!actor && !isFetching && !!category && !!excludeId,
  });
}

// ── Skeleton Loading ──────────────────────────────────────────────────────────
function PostSkeleton() {
  return (
    <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-8">
      <Skeleton className="h-4 w-64" />
      <div className="space-y-4">
        <Skeleton className="h-6 w-24" />
        <Skeleton className="h-12 w-full" />
        <Skeleton className="h-12 w-3/4" />
        <Skeleton className="h-4 w-56" />
      </div>
      <Skeleton className="w-full" style={{ aspectRatio: "16/9" }} />
      <div className="space-y-3">
        {[1, 2, 3, 4, 5].map((n) => (
          <Skeleton key={n} className="h-4 w-full" />
        ))}
        <Skeleton className="h-4 w-2/3" />
      </div>
    </div>
  );
}

// ── Related Post Card ─────────────────────────────────────────────────────────
function RelatedPostCard({
  post,
  index,
}: {
  post: BlogListItem;
  index: number;
}) {
  const meta = CATEGORY_META[post.category] ?? CATEGORY_META[BlogCategory.news];
  const dateStr = new Date(
    Number(post.createdAt) / 1_000_000,
  ).toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
  });

  return (
    <Link
      to="/blog/$slug"
      params={{ slug: post.slug }}
      data-ocid={`blog-post.related.item.${index + 1}`}
      className="flex gap-4 p-4 rounded-lg border border-border bg-card hover:border-primary/40 transition-colors duration-200 group"
    >
      {/* Color accent strip */}
      <div
        className="w-1 rounded-full flex-shrink-0 bg-primary/40"
        aria-hidden
      />
      <div className="flex-1 min-w-0 space-y-1.5">
        <Badge
          variant="outline"
          className={`text-[10px] px-1.5 py-0.5 ${meta.className}`}
        >
          {meta.label}
        </Badge>
        <p className="font-display text-sm font-semibold text-foreground group-hover:text-primary transition-colors line-clamp-2">
          {post.title}
        </p>
        <div className="flex items-center gap-3 text-xs font-mono text-muted-foreground">
          <span className="flex items-center gap-1">
            <Clock className="w-3 h-3" />
            {Number(post.readTimeMinutes)} min
          </span>
          <span>{dateStr}</span>
        </div>
      </div>
    </Link>
  );
}

// ── Main Component ────────────────────────────────────────────────────────────
export default function BlogPostPage() {
  const { slug } = useParams({ from: "/blog/$slug" });
  const { data: post, isLoading } = usePostBySlug(slug);
  const { data: related = [] } = useRelatedPosts(post?.category, post?.id);

  if (isLoading) return <PostSkeleton />;

  if (!post) {
    return (
      <div
        data-ocid="blog-post.error_state"
        className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-24 text-center space-y-6"
      >
        <p className="text-6xl">📄</p>
        <h1 className="font-display text-2xl font-bold text-foreground">
          Post not found
        </h1>
        <p className="text-muted-foreground">
          The article you're looking for doesn't exist or may have been removed.
        </p>
        <Link
          to="/blog"
          data-ocid="blog-post.back_link"
          className="inline-flex items-center gap-2 text-primary hover:text-primary/80 transition-colors font-semibold"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to Blog
        </Link>
      </div>
    );
  }

  const categoryMeta =
    CATEGORY_META[post.category] ?? CATEGORY_META[BlogCategory.news];
  const heroGradient =
    HERO_GRADIENT[post.category] ?? HERO_GRADIENT[BlogCategory.news];
  const publishedDate = new Date(
    Number(post.createdAt) / 1_000_000,
  ).toLocaleDateString("en-US", {
    month: "long",
    day: "numeric",
    year: "numeric",
  });
  const initials = post.authorName
    .split(" ")
    .slice(0, 2)
    .map((w) => w[0])
    .join("")
    .toUpperCase();

  return (
    <article data-ocid="blog-post.page">
      {/* ── Top back link ── */}
      <div className="border-b border-border bg-card">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-3 flex items-center justify-between">
          <Link
            to="/blog"
            data-ocid="blog-post.back_link_top"
            className="inline-flex items-center gap-1.5 text-sm text-muted-foreground hover:text-foreground transition-colors"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            Back to Blog
          </Link>
          {/* Breadcrumb */}
          <nav
            aria-label="Breadcrumb"
            data-ocid="blog-post.breadcrumb"
            className="hidden sm:flex items-center gap-1.5 text-xs text-muted-foreground font-mono"
          >
            <Link to="/" className="hover:text-foreground transition-colors">
              Home
            </Link>
            <ChevronRight className="w-3 h-3" />
            <Link
              to="/blog"
              className="hover:text-foreground transition-colors"
            >
              Blog
            </Link>
            <ChevronRight className="w-3 h-3" />
            <span
              className="text-foreground max-w-[200px] truncate"
              title={post.title}
            >
              {post.title}
            </span>
          </nav>
        </div>
      </div>

      {/* ── Post header ── */}
      <header className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 pt-10 pb-6 space-y-5">
        <Badge
          variant="outline"
          className={`text-xs px-2.5 py-1 ${categoryMeta.className}`}
          data-ocid="blog-post.category_badge"
        >
          {categoryMeta.label}
        </Badge>

        <h1
          className="font-display text-3xl sm:text-4xl lg:text-5xl font-bold text-foreground leading-tight"
          data-ocid="blog-post.title"
        >
          {post.title}
        </h1>

        {/* Metadata row */}
        <div
          className="flex flex-wrap items-center gap-x-5 gap-y-2 font-mono text-sm text-muted-foreground"
          data-ocid="blog-post.meta_row"
        >
          <span className="flex items-center gap-1.5">
            <User className="w-3.5 h-3.5" />
            {post.authorName}
          </span>
          <span className="flex items-center gap-1.5">
            <Calendar className="w-3.5 h-3.5" />
            {publishedDate}
          </span>
          <span className="flex items-center gap-1.5">
            <Clock className="w-3.5 h-3.5" />
            {Number(post.readTimeMinutes)} min read
          </span>
        </div>

        {/* Hero image — full-width 16:9 gradient */}
        <div
          className={`w-full rounded-xl overflow-hidden bg-gradient-to-br ${heroGradient} border border-border`}
          style={{ aspectRatio: "16/9" }}
          role="img"
          aria-label={`Hero image for article: ${post.title}`}
          data-ocid="blog-post.hero_image"
        >
          <div className="w-full h-full flex items-center justify-center">
            <span
              className="font-display text-7xl sm:text-9xl font-black opacity-10 select-none"
              aria-hidden
            >
              {categoryMeta.label[0]}
            </span>
          </div>
        </div>
      </header>

      {/* ── Post content ── */}
      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 pb-10">
        <div
          className="prose prose-invert max-w-none"
          data-ocid="blog-post.content"
        >
          {renderMarkdown(post.content)}
        </div>

        {/* Tags */}
        {post.tags.length > 0 && (
          <div className="mt-8 flex flex-wrap gap-2">
            {post.tags.map((tag) => (
              <Badge
                key={tag}
                variant="secondary"
                className="text-xs font-mono"
              >
                #{tag}
              </Badge>
            ))}
          </div>
        )}
      </div>

      {/* ── Author callout ── */}
      <div className="bg-muted/30 border-y border-border">
        <div
          className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8"
          data-ocid="blog-post.author_callout"
        >
          <div className="flex items-start gap-4">
            <div
              className="w-12 h-12 rounded-full bg-primary/20 border border-primary/30 flex items-center justify-center flex-shrink-0"
              aria-hidden
            >
              <span className="font-mono text-sm font-bold text-primary">
                {initials}
              </span>
            </div>
            <div className="space-y-1">
              <p className="font-display font-semibold text-foreground">
                Written by {post.authorName}
              </p>
              <p className="text-sm text-muted-foreground">
                TechCrafter reviewer specializing in AI hardware and content
                creation workflows
              </p>
            </div>
          </div>
        </div>
      </div>

      {/* ── Related posts ── */}
      {related.length > 0 && (
        <section
          className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-12"
          data-ocid="blog-post.related_section"
        >
          <h2 className="font-display text-xl font-bold text-foreground mb-6">
            More from the Blog
          </h2>
          <div className="flex flex-col gap-3">
            {related.slice(0, 3).map((item, i) => (
              <RelatedPostCard key={item.id} post={item} index={i} />
            ))}
          </div>
        </section>
      )}

      {/* ── Bottom back link ── */}
      <div className="bg-muted/20 border-t border-border">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-6">
          <Link
            to="/blog"
            data-ocid="blog-post.back_link_bottom"
            className="inline-flex items-center gap-2 text-primary hover:text-primary/80 transition-colors font-semibold"
          >
            <ArrowLeft className="w-4 h-4" />
            Back to Blog
          </Link>
        </div>
      </div>
    </article>
  );
}
