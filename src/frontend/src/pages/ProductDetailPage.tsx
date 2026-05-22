import { createActor } from "@/backend";
import type {
  BenchmarkScore,
  ProductCategory,
  ProductReviewPublic,
} from "@/backend";
import { Variant_con_pro } from "@/backend";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Separator } from "@/components/ui/separator";
import { Skeleton } from "@/components/ui/skeleton";
import { useActor } from "@caffeineai/core-infrastructure";
import { useQuery } from "@tanstack/react-query";
import { Link, useParams } from "@tanstack/react-router";
import {
  AlertCircle,
  BarChart3,
  Battery,
  CheckCircle2,
  ChevronRight,
  CircleCheck,
  Cpu,
  HardDrive,
  MemoryStick,
  Monitor,
  Scale,
  Tag,
  XCircle,
} from "lucide-react";
import { motion } from "motion/react";
import React from "react";
import { toast } from "sonner";

// ── Helpers ────────────────────────────────────────────────────────────────────

function getRatingColor(rating: number): string {
  if (rating >= 9) return "text-green-400";
  if (rating >= 7) return "text-primary";
  if (rating >= 5) return "text-yellow-400";
  return "text-destructive";
}

function getRatingBg(rating: number): string {
  if (rating >= 9) return "bg-green-400/10 border-green-400/30";
  if (rating >= 7) return "bg-primary/10 border-primary/30";
  if (rating >= 5) return "bg-yellow-400/10 border-yellow-400/30";
  return "bg-destructive/10 border-destructive/30";
}

function formatPriceRange(pr: string): string {
  const map: Record<string, string> = {
    budget: "Budget",
    midRange: "Mid-Range",
    highEnd: "High-End",
    flagship: "Flagship",
  };
  return map[pr] ?? pr;
}

function formatCategory(cat: ProductCategory | string): string {
  const map: Record<string, string> = { laptop: "Laptop", gpu: "GPU" };
  return map[cat as string] ?? String(cat);
}

function formatWorkload(wl: string): string {
  const map: Record<string, string> = {
    aiTraining: "AI Training",
    videoEditing: "Video Editing",
    gaming: "Gaming",
    generalCreation: "General Creation",
    rendering: "Rendering",
  };
  return map[wl] ?? wl;
}

function formatPrice(priceCents: bigint): string {
  const dollars = Number(priceCents);
  return dollars > 0 ? `$${dollars.toLocaleString()}` : "—";
}

// ── Compare logic ─────────────────────────────────────────────────────────────

const COMPARE_KEY = "compareList";
const MAX_COMPARE = 3;

function getCompareList(): string[] {
  try {
    return JSON.parse(localStorage.getItem(COMPARE_KEY) ?? "[]") as string[];
  } catch {
    return [];
  }
}

function setCompareList(list: string[]): void {
  localStorage.setItem(COMPARE_KEY, JSON.stringify(list));
}

// ── Sub-components ────────────────────────────────────────────────────────────

function BreadcrumbNav({ title }: { title: string }) {
  return (
    <nav
      aria-label="Breadcrumb"
      className="flex items-center gap-1.5 text-sm text-muted-foreground mb-6"
    >
      <Link to="/" className="hover:text-foreground transition-colors">
        Home
      </Link>
      <ChevronRight className="w-3.5 h-3.5" />
      <Link to="/products" className="hover:text-foreground transition-colors">
        Products
      </Link>
      <ChevronRight className="w-3.5 h-3.5" />
      <span
        className="text-foreground truncate max-w-[200px] sm:max-w-xs"
        aria-current="page"
      >
        {title}
      </span>
    </nav>
  );
}

function SpecRow({
  label,
  value,
  icon,
}: { label: string; value?: string; icon?: React.ReactNode }) {
  if (!value) return null;
  return (
    <tr className="comparison-row hover:bg-muted/20 transition-colors">
      <td className="px-4 py-3 text-muted-foreground text-sm">
        <span className="inline-flex items-center gap-2">
          {icon && <span className="text-primary/70">{icon}</span>}
          {label}
        </span>
      </td>
      <td className="px-4 py-3 text-foreground text-sm font-medium text-right">
        {value}
      </td>
    </tr>
  );
}

function BenchmarkCard({
  bench,
  index,
}: { bench: BenchmarkScore; index: number }) {
  const score = Number(bench.score);
  return (
    <motion.div
      initial={{ opacity: 0, y: 12 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ delay: index * 0.07 }}
      className="bg-card border border-border rounded-xl p-5 flex flex-col gap-3 hover:border-primary/40 transition-colors"
      data-ocid={`product-detail.benchmark.item.${index + 1}`}
    >
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <p className="text-sm text-muted-foreground font-medium">
            {bench.name}
          </p>
          {bench.notes && (
            <p className="text-xs text-muted-foreground/70 mt-1 leading-snug">
              {bench.notes}
            </p>
          )}
        </div>
        <div className="text-right shrink-0">
          <span className="font-mono text-3xl font-bold text-primary leading-none">
            {score.toLocaleString()}
          </span>
          <p className="text-xs text-muted-foreground mt-1">{bench.unit}</p>
        </div>
      </div>
    </motion.div>
  );
}

function RelatedCard({ review }: { review: ProductReviewPublic }) {
  const rating = Number(review.rating);
  const ratingColor = getRatingColor(rating);

  return (
    <Link
      to="/products/$slug"
      params={{ slug: review.slug }}
      className="block bg-card border border-border rounded-xl overflow-hidden hover:border-primary/40 transition-all duration-200 hover:-translate-y-0.5"
      data-ocid="product-detail.related.item"
    >
      <div className="h-36 bg-gradient-to-br from-muted/60 to-muted/20 relative overflow-hidden">
        {review.imageUrl ? (
          <img
            src={review.imageUrl}
            alt={review.title}
            className="w-full h-full object-cover"
          />
        ) : (
          <div className="w-full h-full flex items-center justify-center">
            <span className="text-4xl font-display font-bold text-muted-foreground/20">
              {review.title.charAt(0)}
            </span>
          </div>
        )}
        <div className="absolute top-3 right-3">
          <span
            className={`font-mono text-sm font-bold ${ratingColor} bg-card/90 backdrop-blur-sm rounded-md px-2 py-1 border border-border/50`}
          >
            {rating}/10
          </span>
        </div>
      </div>
      <div className="p-4">
        <p className="text-xs text-muted-foreground mb-1">
          {formatCategory(review.category)}
        </p>
        <h4 className="font-display font-semibold text-sm text-foreground line-clamp-2 leading-snug">
          {review.title}
        </h4>
        <p className="text-xs text-muted-foreground mt-2 line-clamp-2">
          {review.summary}
        </p>
      </div>
    </Link>
  );
}

function ProductDetailSkeleton() {
  return (
    <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-8">
      <Skeleton className="h-4 w-64" />
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        <Skeleton className="h-80 rounded-xl" />
        <div className="space-y-4">
          <Skeleton className="h-6 w-32" />
          <Skeleton className="h-9 w-3/4" />
          <Skeleton className="h-16 w-full" />
          <div className="flex gap-3">
            <Skeleton className="h-12 w-24 rounded-xl" />
            <Skeleton className="h-10 w-36" />
          </div>
          <Skeleton className="h-10 w-full" />
        </div>
      </div>
      <Skeleton className="h-48 rounded-xl" />
      <div className="grid grid-cols-2 sm:grid-cols-3 gap-4">
        {Array.from({ length: 6 }).map((_, i) => (
          // biome-ignore lint/suspicious/noArrayIndexKey: static skeleton
          <Skeleton key={i} className="h-28 rounded-xl" />
        ))}
      </div>
    </div>
  );
}

function CompareBar({ compareVersion }: { compareVersion: number }) {
  const list = getCompareList();
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  void compareVersion;

  if (list.length === 0) return null;

  return (
    <motion.div
      initial={{ y: 80, opacity: 0 }}
      animate={{ y: 0, opacity: 1 }}
      className="fixed bottom-0 inset-x-0 z-50"
      data-ocid="product-detail.compare_bar"
    >
      <div className="max-w-5xl mx-auto px-4 sm:px-6 pb-4">
        <div className="bg-card border border-primary/30 shadow-lg rounded-xl px-5 py-3 flex items-center justify-between gap-4">
          <div className="flex items-center gap-3 min-w-0">
            <Scale className="w-4 h-4 text-primary shrink-0" />
            <span className="text-sm font-medium text-foreground">
              Comparing{" "}
              <span className="font-mono font-bold text-primary">
                {list.length}
              </span>{" "}
              of {MAX_COMPARE} products
            </span>
          </div>
          <Link to="/products/compare">
            <Button
              size="sm"
              className="shrink-0"
              data-ocid="product-detail.compare_bar.view_button"
            >
              View Comparison
            </Button>
          </Link>
        </div>
      </div>
    </motion.div>
  );
}

// ── Main Component ────────────────────────────────────────────────────────────

export default function ProductDetailPage() {
  const { slug } = useParams({ from: "/products/$slug" });
  const { actor, isFetching } = useActor(createActor);
  const [compareVersion, setCompareVersion] = React.useState(0);

  const {
    data: review,
    isLoading,
    isError,
  } = useQuery<ProductReviewPublic | null>({
    queryKey: ["review", slug],
    queryFn: async () => {
      if (!actor) return null;
      return actor.getReviewBySlug(slug);
    },
    enabled: !!actor && !isFetching,
  });

  const { data: relatedReviews } = useQuery<ProductReviewPublic[]>({
    queryKey: ["related-reviews", review?.category, review?.id],
    queryFn: async () => {
      if (!actor || !review) return [];
      const all = await actor.listReviews({
        category: review.category,
        published: true,
      });
      return all.filter((r) => r.id !== review.id).slice(0, 3);
    },
    enabled: !!actor && !isFetching && !!review,
  });

  function handleCompareToggle() {
    const current = getCompareList();
    const idx = current.indexOf(slug);
    if (idx !== -1) {
      setCompareList(current.filter((s) => s !== slug));
      toast.info("Removed from compare list");
    } else {
      if (current.length >= MAX_COMPARE) {
        toast.error("Compare list full", {
          description: "Remove a product first to add another.",
        });
        return;
      }
      setCompareList([...current, slug]);
      toast.success("Added to compare list");
    }
    setCompareVersion((v) => v + 1);
  }

  const currentCompare = getCompareList();
  const currentlyInCompare = currentCompare.includes(slug);

  if (isLoading) return <ProductDetailSkeleton />;

  if (isError || review === undefined) {
    return (
      <div
        className="max-w-5xl mx-auto px-4 sm:px-6 py-24 text-center space-y-4"
        data-ocid="product-detail.error_state"
      >
        <AlertCircle className="w-12 h-12 text-muted-foreground mx-auto" />
        <h2 className="font-display text-xl font-semibold">
          Failed to load product
        </h2>
        <p className="text-muted-foreground text-sm">Please try again later.</p>
        <Link to="/products">
          <Button variant="outline" data-ocid="product-detail.back_button">
            Back to Products
          </Button>
        </Link>
      </div>
    );
  }

  if (review === null) {
    return (
      <div
        className="max-w-5xl mx-auto px-4 sm:px-6 py-24 text-center space-y-4"
        data-ocid="product-detail.not_found"
      >
        <AlertCircle className="w-12 h-12 text-muted-foreground mx-auto" />
        <h2 className="font-display text-2xl font-bold">Product not found</h2>
        <p className="text-muted-foreground">
          No review found for &ldquo;{slug}&rdquo;.
        </p>
        <Link to="/products">
          <Button data-ocid="product-detail.back_button">
            Browse Products
          </Button>
        </Link>
      </div>
    );
  }

  const rating = Number(review.rating);
  const ratingColor = getRatingColor(rating);
  const ratingBg = getRatingBg(rating);
  const pros = review.proscons.filter(
    (p) => p.sentiment === Variant_con_pro.pro,
  );
  const cons = review.proscons.filter(
    (p) => p.sentiment === Variant_con_pro.con,
  );

  return (
    <div className="min-h-screen bg-background" data-ocid="product-detail.page">
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Breadcrumb */}
        <BreadcrumbNav title={review.title} />

        {/* Hero */}
        <section
          className="grid grid-cols-1 lg:grid-cols-2 gap-8 mb-12"
          data-ocid="product-detail.hero"
        >
          {/* Image */}
          <motion.div
            initial={{ opacity: 0, x: -20 }}
            animate={{ opacity: 1, x: 0 }}
            transition={{ duration: 0.4 }}
            className="relative rounded-xl overflow-hidden bg-gradient-to-br from-card via-muted/30 to-muted/10 border border-border h-72 lg:h-auto min-h-[280px] flex items-center justify-center"
          >
            {review.imageUrl ? (
              <img
                src={review.imageUrl}
                alt={review.title}
                className="w-full h-full object-cover absolute inset-0"
              />
            ) : (
              <div className="flex flex-col items-center justify-center gap-4 text-muted-foreground/30 select-none">
                {String(review.category) === "laptop" ? (
                  <Monitor className="w-24 h-24" />
                ) : (
                  <Cpu className="w-24 h-24" />
                )}
                <span className="font-display font-bold text-xl">
                  {formatCategory(review.category)}
                </span>
              </div>
            )}
            <div className="absolute inset-0 bg-gradient-to-t from-card/60 to-transparent pointer-events-none" />
            {Number(review.price) > 0 && (
              <div className="absolute bottom-4 left-4">
                <span className="font-mono text-lg font-bold text-foreground bg-card/90 backdrop-blur-sm rounded-lg px-3 py-1.5 border border-border/50">
                  {formatPrice(review.price)}
                </span>
              </div>
            )}
          </motion.div>

          {/* Info */}
          <motion.div
            initial={{ opacity: 0, x: 20 }}
            animate={{ opacity: 1, x: 0 }}
            transition={{ duration: 0.4, delay: 0.08 }}
            className="flex flex-col gap-4"
          >
            <div className="flex items-center gap-2 flex-wrap">
              <Badge variant="outline" className="font-mono text-xs">
                {formatCategory(review.category)}
              </Badge>
              <Badge variant="outline" className="text-xs">
                {formatPriceRange(review.priceRange)}
              </Badge>
              {review.isFeatured && (
                <Badge className="text-xs bg-primary/20 text-primary border-primary/30 hover:bg-primary/30">
                  Featured
                </Badge>
              )}
            </div>

            <h1 className="font-display text-2xl sm:text-3xl font-bold text-foreground leading-tight">
              {review.title}
            </h1>

            <p className="text-muted-foreground text-sm leading-relaxed">
              {review.summary}
            </p>

            <div className="flex items-center gap-4 flex-wrap">
              <div
                className={`inline-flex items-baseline gap-1 border rounded-xl px-4 py-2 ${ratingBg}`}
                data-ocid="product-detail.rating_badge"
              >
                <span
                  className={`font-mono text-3xl font-bold leading-none ${ratingColor}`}
                >
                  {rating}
                </span>
                <span
                  className={`font-mono text-base font-semibold opacity-60 ${ratingColor}`}
                >
                  /10
                </span>
              </div>
              <div className="text-sm">
                <span className="text-muted-foreground">MSRP </span>
                <span className="font-semibold text-foreground">
                  {review.specs.price}
                </span>
              </div>
            </div>

            <div className="flex items-center gap-3 flex-wrap">
              <Button
                onClick={handleCompareToggle}
                variant={currentlyInCompare ? "default" : "outline"}
                className="gap-2"
                data-ocid="product-detail.compare_button"
              >
                <Scale className="w-4 h-4" />
                {currentlyInCompare ? "In Compare List" : "Add to Compare"}
              </Button>
            </div>

            {review.recommendedFor.length > 0 && (
              <div>
                <p className="text-xs text-muted-foreground font-semibold uppercase tracking-wider mb-2">
                  Recommended For
                </p>
                <div className="flex flex-wrap gap-2">
                  {review.recommendedFor.map((wl) => (
                    <span
                      key={String(wl)}
                      className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-primary/10 border border-primary/20 text-primary text-xs font-medium"
                    >
                      <CircleCheck className="w-3 h-3" />
                      {formatWorkload(String(wl))}
                    </span>
                  ))}
                </div>
              </div>
            )}
          </motion.div>
        </section>

        {/* Specs Table */}
        <motion.section
          initial={{ opacity: 0, y: 16 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.35 }}
          className="mb-12"
          data-ocid="product-detail.specs_section"
        >
          <h2 className="font-display text-xl font-bold mb-4 flex items-center gap-2">
            <HardDrive className="w-5 h-5 text-primary" />
            Specifications
          </h2>
          <div className="bg-card border border-border rounded-xl overflow-hidden">
            <table className="spec-table">
              <thead>
                <tr>
                  <th>Specification</th>
                  <th className="text-right">Value</th>
                </tr>
              </thead>
              <tbody>
                <SpecRow
                  label="CPU"
                  value={review.specs.cpu}
                  icon={<Cpu className="w-3.5 h-3.5" />}
                />
                <SpecRow
                  label="GPU"
                  value={review.specs.gpu}
                  icon={<Monitor className="w-3.5 h-3.5" />}
                />
                <SpecRow
                  label="RAM"
                  value={review.specs.ram}
                  icon={<MemoryStick className="w-3.5 h-3.5" />}
                />
                <SpecRow
                  label="Storage"
                  value={review.specs.storage}
                  icon={<HardDrive className="w-3.5 h-3.5" />}
                />
                <SpecRow
                  label="Display"
                  value={review.specs.display}
                  icon={<Monitor className="w-3.5 h-3.5" />}
                />
                <SpecRow
                  label="Battery"
                  value={review.specs.battery}
                  icon={<Battery className="w-3.5 h-3.5" />}
                />
                <SpecRow
                  label="Price"
                  value={review.specs.price}
                  icon={<Tag className="w-3.5 h-3.5" />}
                />
              </tbody>
            </table>
          </div>
        </motion.section>

        {/* Benchmarks */}
        <motion.section
          initial={{ opacity: 0, y: 16 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.35, delay: 0.05 }}
          className="mb-12"
          data-ocid="product-detail.benchmarks_section"
        >
          <h2 className="font-display text-xl font-bold mb-4 flex items-center gap-2">
            <BarChart3 className="w-5 h-5 text-primary" />
            Benchmark Results
          </h2>
          {review.benchmarks.length === 0 ? (
            <div
              className="bg-card border border-border rounded-xl p-8 text-center"
              data-ocid="product-detail.benchmarks.empty_state"
            >
              <BarChart3 className="w-10 h-10 text-muted-foreground/40 mx-auto mb-3" />
              <p className="text-muted-foreground text-sm font-medium">
                Benchmarks coming soon
              </p>
              <p className="text-xs text-muted-foreground/60 mt-1">
                We&apos;re running comprehensive tests on this unit.
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {review.benchmarks.map((bench, i) => (
                <BenchmarkCard key={bench.name} bench={bench} index={i} />
              ))}
            </div>
          )}
        </motion.section>

        {/* Pros & Cons */}
        {(pros.length > 0 || cons.length > 0) && (
          <motion.section
            initial={{ opacity: 0, y: 16 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ duration: 0.35, delay: 0.05 }}
            className="mb-12"
            data-ocid="product-detail.proscons_section"
          >
            <h2 className="font-display text-xl font-bold mb-4">
              Pros &amp; Cons
            </h2>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div className="bg-card border border-green-500/20 rounded-xl p-5">
                <h3 className="text-sm font-semibold text-green-400 uppercase tracking-wider mb-3 flex items-center gap-2">
                  <CheckCircle2 className="w-4 h-4" />
                  Pros
                </h3>
                {pros.length === 0 ? (
                  <p className="text-muted-foreground text-sm italic">
                    No pros listed.
                  </p>
                ) : (
                  <ul className="space-y-2">
                    {pros.map((p, i) => (
                      <li
                        key={p.text}
                        className="flex items-start gap-2.5 text-sm text-foreground"
                        data-ocid={`product-detail.pro.item.${i + 1}`}
                      >
                        <CheckCircle2 className="w-4 h-4 text-green-400 mt-0.5 shrink-0" />
                        <span>{p.text}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
              <div className="bg-card border border-destructive/20 rounded-xl p-5">
                <h3 className="text-sm font-semibold text-destructive uppercase tracking-wider mb-3 flex items-center gap-2">
                  <XCircle className="w-4 h-4" />
                  Cons
                </h3>
                {cons.length === 0 ? (
                  <p className="text-muted-foreground text-sm italic">
                    No cons listed.
                  </p>
                ) : (
                  <ul className="space-y-2">
                    {cons.map((c, i) => (
                      <li
                        key={c.text}
                        className="flex items-start gap-2.5 text-sm text-foreground"
                        data-ocid={`product-detail.con.item.${i + 1}`}
                      >
                        <XCircle className="w-4 h-4 text-destructive mt-0.5 shrink-0" />
                        <span>{c.text}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
            </div>
          </motion.section>
        )}

        {/* Methodology Note */}
        <motion.section
          initial={{ opacity: 0, y: 12 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.3 }}
          className="mb-12"
          data-ocid="product-detail.methodology_note"
        >
          <div className="bg-muted/30 border border-border rounded-xl px-5 py-4 flex items-start gap-3">
            <AlertCircle className="w-4 h-4 text-muted-foreground mt-0.5 shrink-0" />
            <p className="text-xs text-muted-foreground leading-relaxed">
              <span className="font-semibold text-foreground">
                Our testing methodology:
              </span>{" "}
              benchmarks are run on production retail units under controlled
              thermal and workload conditions. Scores reflect sustained
              performance, not burst peaks. Performance may vary by workload
              configuration, ambient temperature, and driver version.
            </p>
          </div>
        </motion.section>

        {/* Related Products */}
        {relatedReviews && relatedReviews.length > 0 && (
          <motion.section
            initial={{ opacity: 0, y: 16 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ duration: 0.35 }}
            className="mb-8"
            data-ocid="product-detail.related_section"
          >
            <Separator className="mb-10" />
            <h2 className="font-display text-xl font-bold mb-6">
              You Might Also Like
            </h2>
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              {relatedReviews.map((r) => (
                <RelatedCard key={r.id} review={r} />
              ))}
            </div>
          </motion.section>
        )}
      </div>

      {/* Floating Compare Bar */}
      <CompareBar compareVersion={compareVersion} />
    </div>
  );
}
