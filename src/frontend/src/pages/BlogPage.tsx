import type { BlogListItem } from "@/backend";
import { createActor } from "@/backend";
import { Badge } from "@/components/ui/badge";
import { Skeleton } from "@/components/ui/skeleton";
import { useActor } from "@caffeineai/core-infrastructure";
import { useQuery } from "@tanstack/react-query";
import { Link } from "@tanstack/react-router";
import { motion } from "motion/react";
import { useState } from "react";
import { BlogCategory } from "../backend";

// ── Constants ─────────────────────────────────────────────────────────────────

type FilterTab = "all" | BlogCategory;

const TABS: { label: string; value: FilterTab }[] = [
  { label: "All", value: "all" },
  { label: "AI Workflows", value: BlogCategory.aiWorkflows },
  { label: "Hardware Trends", value: BlogCategory.hardwareTrends },
  { label: "Benchmarks", value: BlogCategory.benchmarks },
  { label: "Creator Guides", value: BlogCategory.creatorGuides },
  { label: "News", value: BlogCategory.news },
];

const CATEGORY_LABELS: Record<BlogCategory, string> = {
  [BlogCategory.aiWorkflows]: "AI Workflows",
  [BlogCategory.hardwareTrends]: "Hardware Trends",
  [BlogCategory.benchmarks]: "Benchmarks",
  [BlogCategory.creatorGuides]: "Creator Guides",
  [BlogCategory.news]: "News",
};

// oklch gradient stops per category
const CATEGORY_GRADIENTS: Record<BlogCategory, string> = {
  [BlogCategory.aiWorkflows]:
    "from-[oklch(0.35_0.12_200)] to-[oklch(0.22_0.08_220)]",
  [BlogCategory.hardwareTrends]:
    "from-[oklch(0.35_0.12_290)] to-[oklch(0.22_0.08_300)]",
  [BlogCategory.benchmarks]:
    "from-[oklch(0.35_0.12_150)] to-[oklch(0.22_0.08_165)]",
  [BlogCategory.creatorGuides]:
    "from-[oklch(0.45_0.14_75)] to-[oklch(0.28_0.10_80)]",
  [BlogCategory.news]: "from-[oklch(0.35_0.12_235)] to-[oklch(0.22_0.08_250)]",
};

const CATEGORY_BADGE_CLASS: Record<BlogCategory, string> = {
  [BlogCategory.aiWorkflows]:
    "bg-[oklch(0.75_0.15_190/0.15)] text-[oklch(0.75_0.15_190)] border-[oklch(0.75_0.15_190/0.3)]",
  [BlogCategory.hardwareTrends]:
    "bg-[oklch(0.72_0.14_290/0.15)] text-[oklch(0.72_0.14_290)] border-[oklch(0.72_0.14_290/0.3)]",
  [BlogCategory.benchmarks]:
    "bg-[oklch(0.72_0.18_145/0.15)] text-[oklch(0.72_0.18_145)] border-[oklch(0.72_0.18_145/0.3)]",
  [BlogCategory.creatorGuides]:
    "bg-[oklch(0.78_0.15_85/0.15)] text-[oklch(0.78_0.15_85)] border-[oklch(0.78_0.15_85/0.3)]",
  [BlogCategory.news]:
    "bg-[oklch(0.72_0.14_235/0.15)] text-[oklch(0.72_0.14_235)] border-[oklch(0.72_0.14_235/0.3)]",
};

// ── Helpers ───────────────────────────────────────────────────────────────────

function formatDate(ts: bigint): string {
  const ms = Number(ts) / 1_000_000;
  return new Intl.DateTimeFormat("en-US", {
    year: "numeric",
    month: "short",
    day: "numeric",
  }).format(new Date(ms));
}

// ── Sub-components ────────────────────────────────────────────────────────────

function CategoryBadge({ category }: { category: BlogCategory }) {
  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded-md text-xs font-semibold border ${
        CATEGORY_BADGE_CLASS[category]
      }`}
    >
      {CATEGORY_LABELS[category]}
    </span>
  );
}

function CardSkeleton() {
  return (
    <div className="blog-post-card">
      <Skeleton className="h-48 w-full rounded-none" />
      <div className="p-6 space-y-3">
        <Skeleton className="h-4 w-24" />
        <Skeleton className="h-5 w-full" />
        <Skeleton className="h-4 w-5/6" />
        <Skeleton className="h-4 w-4/6" />
        <div className="pt-3 border-t border-border flex gap-2">
          <Skeleton className="h-3 w-28" />
          <Skeleton className="h-3 w-16" />
        </div>
      </div>
    </div>
  );
}

function PostImagePlaceholder({ category }: { category: BlogCategory }) {
  const gradient = CATEGORY_GRADIENTS[category];
  return (
    <div
      className={`blog-post-header bg-gradient-to-br ${gradient} flex items-center justify-center`}
    >
      <span className="font-display text-xs font-semibold uppercase tracking-widest text-foreground/30">
        {CATEGORY_LABELS[category]}
      </span>
    </div>
  );
}

function PostCard({
  post,
  index,
}: {
  post: BlogListItem;
  index: number;
}) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 20 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.3, delay: index * 0.06 }}
    >
      <Link
        to="/blog/$slug"
        params={{ slug: post.slug }}
        className="block blog-post-card hover:shadow-lg transition-shadow duration-200 group"
        data-ocid={`blog.item.${index + 1}`}
      >
        <PostImagePlaceholder category={post.category} />
        <div className="blog-post-content">
          <div className="flex items-center gap-2">
            <CategoryBadge category={post.category} />
            {post.isFeatured && (
              <Badge
                variant="secondary"
                className="text-xs px-2 py-0.5 font-semibold"
              >
                Featured
              </Badge>
            )}
          </div>
          <h3 className="blog-post-title line-clamp-2">{post.title}</h3>
          <p className="blog-post-excerpt line-clamp-3">{post.excerpt}</p>
          <div className="blog-post-author">
            <span className="font-semibold text-foreground/70">
              {post.authorName}
            </span>
            <span className="text-muted-foreground/50">·</span>
            <span>{formatDate(post.createdAt)}</span>
            <span className="ml-auto font-mono">
              {Number(post.readTimeMinutes)} min read
            </span>
          </div>
        </div>
      </Link>
    </motion.div>
  );
}

function FeaturedPost({ post }: { post: BlogListItem }) {
  const gradient = CATEGORY_GRADIENTS[post.category];
  return (
    <motion.div
      initial={{ opacity: 0, y: 24 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.4 }}
    >
      <Link
        to="/blog/$slug"
        params={{ slug: post.slug }}
        className="block blog-post-card hover:shadow-xl transition-shadow duration-200 group"
        data-ocid="blog.featured_post"
      >
        <div
          className={`h-64 md:h-80 bg-gradient-to-br ${gradient} flex items-end p-6 relative overflow-hidden`}
        >
          {/* subtle grid overlay */}
          <div
            className="absolute inset-0 opacity-[0.06]"
            style={{
              backgroundImage:
                "linear-gradient(rgba(255,255,255,0.4) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.4) 1px, transparent 1px)",
              backgroundSize: "32px 32px",
            }}
          />
          <div className="relative z-10 flex flex-col gap-2">
            <CategoryBadge category={post.category} />
            <h2 className="font-display text-2xl md:text-3xl font-bold text-foreground max-w-2xl leading-tight">
              {post.title}
            </h2>
          </div>
        </div>
        <div className="blog-post-content">
          <p className="text-muted-foreground leading-relaxed line-clamp-3">
            {post.excerpt}
          </p>
          <div className="blog-post-author">
            <span className="font-semibold text-foreground/70">
              {post.authorName}
            </span>
            <span className="text-muted-foreground/50">·</span>
            <span>{formatDate(post.createdAt)}</span>
            <span className="ml-auto font-mono text-primary">
              {Number(post.readTimeMinutes)} min read
            </span>
          </div>
        </div>
      </Link>
    </motion.div>
  );
}

// ── Main Page ─────────────────────────────────────────────────────────────────

export default function BlogPage() {
  const [activeTab, setActiveTab] = useState<FilterTab>("all");
  const { actor, isFetching: actorFetching } = useActor(createActor);

  const { data: posts, isLoading } = useQuery<BlogListItem[]>({
    queryKey: ["posts", "published"],
    queryFn: async () => {
      if (!actor) return [];
      return actor.listPosts({ published: true });
    },
    enabled: !!actor && !actorFetching,
    staleTime: 60_000,
  });

  const featured = posts?.find((p) => p.isFeatured) ?? null;
  const filteredPosts = (posts ?? []).filter((p) => {
    if (p.isFeatured) return false; // featured post shown separately
    return activeTab === "all" || p.category === activeTab;
  });

  const showFeatured =
    (activeTab === "all" || (featured && featured.category === activeTab)) &&
    featured !== null;

  return (
    <div data-ocid="blog.page" className="min-h-screen bg-background">
      {/* Page header */}
      <div className="bg-card border-b border-border">
        <div className="max-w-5xl mx-auto px-4 py-12">
          <motion.div
            initial={{ opacity: 0, y: -10 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.35 }}
          >
            <h1 className="font-display text-4xl md:text-5xl font-bold tracking-tight">
              The TechCrafter Blog
            </h1>
            <p className="mt-3 text-muted-foreground text-lg max-w-xl">
              Guides, benchmarks, and analysis for AI content creators
            </p>
          </motion.div>

          {/* Category filter tabs */}
          <div
            className="mt-8 flex flex-wrap gap-2"
            role="tablist"
            aria-label="Blog categories"
          >
            {TABS.map((tab) => (
              <button
                key={tab.value}
                type="button"
                role="tab"
                aria-selected={activeTab === tab.value}
                data-ocid={`blog.filter.${tab.value}`}
                onClick={() => setActiveTab(tab.value)}
                className={[
                  "px-4 py-1.5 rounded-full text-sm font-semibold transition-colors duration-200 border",
                  activeTab === tab.value
                    ? "bg-primary text-primary-foreground border-primary shadow-sm"
                    : "bg-muted/30 text-muted-foreground border-border hover:border-primary/40 hover:text-foreground",
                ].join(" ")}
              >
                {tab.label}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Content */}
      <div className="max-w-5xl mx-auto px-4 py-10 space-y-10">
        {/* Loading skeletons */}
        {isLoading && (
          <div data-ocid="blog.loading_state" className="space-y-8">
            <Skeleton className="h-80 w-full rounded-lg" />
            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              {Array.from({ length: 4 }).map((_, i) => (
                // biome-ignore lint/suspicious/noArrayIndexKey: skeleton list
                <CardSkeleton key={i} />
              ))}
            </div>
          </div>
        )}

        {/* Featured post */}
        {!isLoading && showFeatured && featured && (
          <FeaturedPost post={featured} />
        )}

        {/* Post grid */}
        {!isLoading && filteredPosts.length > 0 && (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {filteredPosts.map((post, i) => (
              <PostCard key={post.id} post={post} index={i} />
            ))}
          </div>
        )}

        {/* Empty state */}
        {!isLoading && filteredPosts.length === 0 && !showFeatured && (
          <motion.div
            data-ocid="blog.empty_state"
            initial={{ opacity: 0, scale: 0.97 }}
            animate={{ opacity: 1, scale: 1 }}
            transition={{ duration: 0.3 }}
            className="flex flex-col items-center justify-center py-24 px-4 text-center rounded-lg border border-dashed border-border bg-muted/20"
          >
            <span className="text-5xl mb-4">📭</span>
            <h3 className="font-display text-xl font-semibold mb-2">
              No posts in this category yet
            </h3>
            <p className="text-muted-foreground text-sm max-w-xs">
              Check back soon — new content is published regularly.
            </p>
            <button
              type="button"
              onClick={() => setActiveTab("all")}
              className="mt-6 px-5 py-2 rounded-full text-sm font-semibold border border-primary/40 text-primary hover:bg-primary/10 transition-colors duration-200"
              data-ocid="blog.empty_state.back_button"
            >
              View all posts
            </button>
          </motion.div>
        )}
      </div>
    </div>
  );
}
