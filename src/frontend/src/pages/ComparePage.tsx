import { createActor } from "@/backend";
import type { BenchmarkScore, ProductReviewPublic } from "@/backend";
import { Variant_con_pro } from "@/backend";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Skeleton } from "@/components/ui/skeleton";
import { useActor } from "@caffeineai/core-infrastructure";
import { useQueries } from "@tanstack/react-query";
import { Link } from "@tanstack/react-router";
import { ArrowLeft, Layers, Plus, Trash2, X } from "lucide-react";
import { useCallback, useMemo, useState } from "react";

// ── Helpers ──────────────────────────────────────────────────────────────────

const WORKLOAD_LABELS: Record<string, string> = {
  aiTraining: "AI Training",
  videoEditing: "Video Editing",
  gaming: "Gaming",
  rendering: "3D Rendering",
  generalCreation: "Content Creation",
};

const PRICE_RANGE_LABELS: Record<string, string> = {
  budget: "Budget",
  midRange: "Mid-Range",
  highEnd: "High-End",
  flagship: "Flagship",
};

function parsePrice(text: string): number | null {
  const match = text.replace(/,/g, "").match(/\d+(\.\d+)?/);
  return match ? Number.parseFloat(match[0]) : null;
}

function formatRating(rating: bigint): string {
  return Number(rating).toFixed(1);
}

// ── Subcomponents ─────────────────────────────────────────────────────────────

function ProductColumnHeader({
  review,
  onRemove,
  index,
}: {
  review: ProductReviewPublic;
  onRemove: () => void;
  index: number;
}) {
  return (
    <th
      className="min-w-[200px] max-w-[260px] align-top"
      data-ocid={`compare.column.${index + 1}`}
    >
      <div className="flex flex-col gap-3 p-4">
        <div className="relative">
          <div className="w-full h-32 rounded-lg bg-muted/30 border border-border flex items-center justify-center overflow-hidden">
            {review.imageUrl ? (
              <img
                src={review.imageUrl}
                alt={review.title}
                className="w-full h-full object-cover"
              />
            ) : (
              <Layers className="w-10 h-10 text-muted-foreground/40" />
            )}
          </div>
          <button
            type="button"
            onClick={onRemove}
            aria-label={`Remove ${review.title}`}
            data-ocid={`compare.remove_button.${index + 1}`}
            className="absolute -top-2 -right-2 w-6 h-6 rounded-full bg-destructive text-destructive-foreground flex items-center justify-center hover:opacity-90 transition-opacity shadow-md"
          >
            <X className="w-3.5 h-3.5" />
          </button>
        </div>
        <div className="space-y-1">
          <p className="font-display font-semibold text-foreground text-sm leading-snug line-clamp-2">
            {review.title}
          </p>
          <div className="flex items-center gap-1.5 flex-wrap">
            <Badge variant="outline" className="text-[10px] py-0 px-1.5">
              {review.category}
            </Badge>
            <span className="font-mono text-xs text-primary font-semibold">
              {formatRating(review.rating)}/10
            </span>
          </div>
        </div>
      </div>
    </th>
  );
}

function AddProductSlot({ index }: { index: number }) {
  return (
    <th
      className="min-w-[200px] max-w-[260px] align-top"
      data-ocid={`compare.add_slot.${index + 1}`}
    >
      <div className="p-4">
        <Link to="/products">
          <div className="w-full h-32 rounded-lg border-2 border-dashed border-border hover:border-primary/50 flex flex-col items-center justify-center gap-2 transition-colors cursor-pointer group">
            <Plus className="w-7 h-7 text-muted-foreground group-hover:text-primary transition-colors" />
            <span className="text-xs text-muted-foreground group-hover:text-primary transition-colors font-medium">
              Add Product
            </span>
          </div>
          <p className="text-[11px] text-muted-foreground mt-2 text-center px-1 leading-tight">
            Select products from the reviews page
          </p>
        </Link>
      </div>
    </th>
  );
}

function CompareCell({
  value,
  isWinner = false,
}: { value: React.ReactNode; isWinner?: boolean }) {
  return (
    <td className={`comparison-value${isWinner ? " winner" : ""}`}>
      {value != null && value !== "" ? (
        value
      ) : (
        <span className="text-muted-foreground/40">—</span>
      )}
    </td>
  );
}

function SectionHeader({ label, cols }: { label: string; cols: number }) {
  return (
    <tr className="bg-muted/20">
      <td colSpan={cols + 2} className="px-4 py-2">
        <span className="font-mono text-xs font-semibold text-muted-foreground uppercase tracking-wider">
          {label}
        </span>
      </td>
    </tr>
  );
}

function SpecRow({
  label,
  values,
  winnerIndex = -1,
  reviewIds,
}: {
  label: string;
  values: (string | number | null | undefined)[];
  winnerIndex?: number;
  reviewIds: string[];
}) {
  return (
    <tr className="comparison-row">
      <td className="comparison-spec-name min-w-[140px] sticky left-0 z-10">
        {label}
      </td>
      {values.map((v, i) => (
        <CompareCell
          key={reviewIds[i] ?? `${label}-${i}`}
          value={v != null && v !== "" ? String(v) : null}
          isWinner={winnerIndex === i}
        />
      ))}
    </tr>
  );
}

// ── Main Page ─────────────────────────────────────────────────────────────────

export default function ComparePage() {
  const { actor, isFetching } = useActor(createActor);

  const [slugs, setSlugs] = useState<string[]>(() => {
    try {
      const raw = localStorage.getItem("compareList");
      if (!raw) return [];
      const parsed = JSON.parse(raw) as unknown;
      if (Array.isArray(parsed))
        return (parsed as unknown[])
          .filter((s): s is string => typeof s === "string")
          .slice(0, 3);
    } catch {
      /* ignore */
    }
    return [];
  });

  const persistSlugs = useCallback((next: string[]) => {
    setSlugs(next);
    localStorage.setItem("compareList", JSON.stringify(next));
  }, []);

  const removeSlug = useCallback(
    (slug: string) => persistSlugs(slugs.filter((s) => s !== slug)),
    [slugs, persistSlugs],
  );

  const clearAll = useCallback(() => persistSlugs([]), [persistSlugs]);

  const queryResults = useQueries({
    queries: slugs.map((slug) => ({
      queryKey: ["review-by-slug", slug],
      queryFn: async (): Promise<ProductReviewPublic | null> => {
        if (!actor) return null;
        return actor.getReviewBySlug(slug);
      },
      enabled: !!actor && !isFetching && slug.length > 0,
      staleTime: 60_000,
    })),
  });

  const reviews = useMemo(
    () =>
      queryResults
        .map((r) => r.data ?? null)
        .filter((r): r is ProductReviewPublic => r !== null),
    [queryResults],
  );

  const isLoading =
    queryResults.some((q) => q.isLoading) || (slugs.length > 0 && isFetching);
  const cols = reviews.length;

  const allBenchmarkNames = useMemo(() => {
    const names = new Set<string>();
    for (const r of reviews) {
      for (const b of r.benchmarks) {
        names.add(b.name);
      }
    }
    return Array.from(names);
  }, [reviews]);

  const getBenchmark = useCallback(
    (review: ProductReviewPublic, name: string): BenchmarkScore | undefined =>
      review.benchmarks.find((b) => b.name === name),
    [],
  );

  const benchmarkWinner = useCallback(
    (name: string): number => {
      let best = Number.NEGATIVE_INFINITY;
      let bestIdx = -1;
      reviews.forEach((r, i) => {
        const b = getBenchmark(r, name);
        if (b && Number(b.score) > best) {
          best = Number(b.score);
          bestIdx = i;
        }
      });
      return bestIdx;
    },
    [reviews, getBenchmark],
  );

  const ratingWinner = useMemo(() => {
    if (cols === 0) return -1;
    let best = -1;
    let bestIdx = -1;
    reviews.forEach((r, i) => {
      if (Number(r.rating) > best) {
        best = Number(r.rating);
        bestIdx = i;
      }
    });
    return bestIdx;
  }, [reviews, cols]);

  const priceWinner = useMemo(() => {
    if (cols === 0) return -1;
    const prices = reviews.map((r) => parsePrice(r.specs.price));
    const valid = prices.filter((p): p is number => p !== null);
    if (valid.length < 2) return -1;
    const min = Math.min(...valid);
    return prices.findIndex((p) => p === min);
  }, [reviews, cols]);

  const reviewIds = useMemo(() => reviews.map((r) => r.id), [reviews]);

  // ── Empty state ─────────────────────────────────────────────────────────────
  if (slugs.length === 0 && !isLoading) {
    return (
      <div
        className="flex-1 flex flex-col items-center justify-center gap-6 py-24 px-4"
        data-ocid="compare.empty_state"
      >
        <div className="w-16 h-16 rounded-2xl bg-primary/10 flex items-center justify-center">
          <Layers className="w-8 h-8 text-primary" />
        </div>
        <div className="text-center space-y-2 max-w-sm">
          <h2 className="font-display text-xl font-bold text-foreground">
            No Products Selected
          </h2>
          <p className="text-muted-foreground text-sm">
            Add products to compare from the reviews page. You can compare up to
            3 products side-by-side.
          </p>
        </div>
        <Link to="/products">
          <Button data-ocid="compare.browse_button" className="gap-2">
            <ArrowLeft className="w-4 h-4" />
            Browse Reviews
          </Button>
        </Link>
      </div>
    );
  }

  return (
    <div className="flex-1 bg-background" data-ocid="compare.page">
      {/* Page header */}
      <div className="bg-card border-b border-border">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6">
          <div className="flex items-start justify-between gap-4">
            <div className="space-y-1">
              <div className="flex items-center gap-2">
                <Link
                  to="/products"
                  className="text-muted-foreground hover:text-foreground transition-colors"
                  data-ocid="compare.back_link"
                >
                  <ArrowLeft className="w-4 h-4" />
                </Link>
                <h1 className="font-display text-2xl font-bold text-foreground">
                  Compare Products
                </h1>
              </div>
              <p className="text-muted-foreground text-sm pl-6">
                Side-by-side comparison of up to 3 products
              </p>
            </div>
            {slugs.length > 0 && (
              <Button
                variant="outline"
                size="sm"
                onClick={clearAll}
                className="gap-1.5 shrink-0"
                data-ocid="compare.clear_all_button"
              >
                <Trash2 className="w-3.5 h-3.5" />
                Clear All
              </Button>
            )}
          </div>
        </div>
      </div>

      {/* Comparison table */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        <div
          className="overflow-x-auto rounded-lg border border-border"
          data-ocid="compare.table"
        >
          <table className="w-full border-collapse text-sm">
            <thead>
              <tr className="bg-card border-b border-border">
                <th className="min-w-[140px] sticky left-0 z-20 bg-card" />
                {isLoading
                  ? slugs.map((slug) => (
                      <th key={slug} className="min-w-[200px] p-4">
                        <div className="space-y-3">
                          <Skeleton className="w-full h-32 rounded-lg" />
                          <Skeleton className="w-3/4 h-4 rounded" />
                          <Skeleton className="w-1/2 h-3 rounded" />
                        </div>
                      </th>
                    ))
                  : [
                      ...reviews.map((review, i) => (
                        <ProductColumnHeader
                          key={review.id}
                          review={review}
                          onRemove={() => removeSlug(review.slug)}
                          index={i}
                        />
                      )),
                      slugs.length < 3 && (
                        <AddProductSlot key="add" index={reviews.length} />
                      ),
                    ]}
              </tr>
            </thead>

            <tbody>
              {isLoading ? (
                <tr>
                  <td
                    colSpan={4}
                    className="py-12 text-center text-muted-foreground"
                  >
                    <div className="flex items-center justify-center gap-2">
                      <div className="w-4 h-4 border-2 border-primary border-t-transparent rounded-full animate-spin" />
                      Loading product data…
                    </div>
                  </td>
                </tr>
              ) : (
                <>
                  <SectionHeader label="Core Specs" cols={cols} />

                  <SpecRow
                    label="Rating"
                    values={reviews.map(
                      (r) => `${formatRating(r.rating)} / 10`,
                    )}
                    winnerIndex={ratingWinner}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="Category"
                    values={reviews.map((r) => r.category)}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="Price Range"
                    values={reviews.map(
                      (r) => PRICE_RANGE_LABELS[r.priceRange] ?? r.priceRange,
                    )}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="Price"
                    values={reviews.map((r) => r.specs.price)}
                    winnerIndex={priceWinner}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="CPU"
                    values={reviews.map((r) => r.specs.cpu)}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="GPU"
                    values={reviews.map((r) => r.specs.gpu)}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="RAM"
                    values={reviews.map((r) => r.specs.ram)}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="Storage"
                    values={reviews.map((r) => r.specs.storage)}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="Display"
                    values={reviews.map((r) => r.specs.display)}
                    reviewIds={reviewIds}
                  />
                  <SpecRow
                    label="Battery"
                    values={reviews.map((r) => r.specs.battery)}
                    reviewIds={reviewIds}
                  />

                  {allBenchmarkNames.length > 0 && (
                    <>
                      <SectionHeader label="Benchmarks" cols={cols} />
                      {allBenchmarkNames.map((name) => {
                        const winner = benchmarkWinner(name);
                        return (
                          <tr key={name} className="comparison-row">
                            <td className="comparison-spec-name min-w-[140px] sticky left-0 z-10">
                              {name}
                            </td>
                            {reviews.map((r, i) => {
                              const b = getBenchmark(r, name);
                              return (
                                <td
                                  key={r.id}
                                  className={`comparison-value${winner === i ? " winner" : ""}`}
                                >
                                  {b ? (
                                    <span className="font-mono">
                                      {Number(b.score).toLocaleString()}
                                      <span className="text-muted-foreground text-xs ml-1">
                                        {b.unit}
                                      </span>
                                    </span>
                                  ) : (
                                    <span className="text-muted-foreground/40">
                                      —
                                    </span>
                                  )}
                                </td>
                              );
                            })}
                          </tr>
                        );
                      })}
                    </>
                  )}

                  <SectionHeader label="Recommended For" cols={cols} />
                  <tr className="comparison-row">
                    <td className="comparison-spec-name min-w-[140px] sticky left-0 z-10">
                      Workloads
                    </td>
                    {reviews.map((r) => (
                      <td key={r.id} className="comparison-value">
                        <div className="flex flex-wrap gap-1 justify-center">
                          {r.recommendedFor.length > 0 ? (
                            r.recommendedFor.map((w) => {
                              const key = typeof w === "string" ? w : String(w);
                              return (
                                <span
                                  key={key}
                                  className="inline-block px-1.5 py-0.5 rounded text-[10px] font-medium bg-primary/10 text-primary"
                                >
                                  {WORKLOAD_LABELS[key] ?? key}
                                </span>
                              );
                            })
                          ) : (
                            <span className="text-muted-foreground/40">—</span>
                          )}
                        </div>
                      </td>
                    ))}
                  </tr>

                  <SectionHeader label="Top Pros" cols={cols} />
                  <tr className="comparison-row">
                    <td className="comparison-spec-name min-w-[140px] sticky left-0 z-10">
                      Pros
                    </td>
                    {reviews.map((r) => {
                      const pros = r.proscons
                        .filter((p) => p.sentiment === Variant_con_pro.pro)
                        .slice(0, 3);
                      return (
                        <td key={r.id} className="comparison-value">
                          <ul className="space-y-1 text-left">
                            {pros.length > 0 ? (
                              pros.map((p) => (
                                <li
                                  key={p.text.slice(0, 32)}
                                  className="flex items-start gap-1.5 text-xs"
                                >
                                  <span className="text-green-400 mt-0.5 shrink-0">
                                    +
                                  </span>
                                  <span className="text-foreground/80 leading-snug">
                                    {p.text}
                                  </span>
                                </li>
                              ))
                            ) : (
                              <li className="text-muted-foreground/40 text-xs">
                                —
                              </li>
                            )}
                          </ul>
                        </td>
                      );
                    })}
                  </tr>
                </>
              )}
            </tbody>
          </table>
        </div>

        {!isLoading && cols > 0 && (
          <p className="text-xs text-muted-foreground mt-4 text-center">
            <span className="badge-success inline mr-1">Green</span> highlight =
            best value in that row. Lower price = better; higher rating =
            better.
          </p>
        )}
      </div>
    </div>
  );
}
