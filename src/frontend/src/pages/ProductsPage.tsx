import { createActor } from "@/backend";
import type { ProductReviewPublic } from "@/backend";
import { PriceRange, ProductCategory, WorkloadType } from "@/backend";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Sheet, SheetContent, SheetTrigger } from "@/components/ui/sheet";
import { Skeleton } from "@/components/ui/skeleton";
import { useActor } from "@caffeineai/core-infrastructure";
import { useQuery } from "@tanstack/react-query";
import { Link } from "@tanstack/react-router";
import {
  ChevronDown,
  RotateCcw,
  Search,
  SlidersHorizontal,
  Star,
  X,
} from "lucide-react";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";

// ── Display maps ─────────────────────────────────────────────────────────────

const PRICE_RANGE_LABELS: Record<PriceRange, string> = {
  [PriceRange.budget]: "$0\u2013$500",
  [PriceRange.midRange]: "$500\u2013$1,000",
  [PriceRange.highEnd]: "$1,000\u2013$2,500",
  [PriceRange.flagship]: "$2,500+",
};

const WORKLOAD_LABELS: Record<WorkloadType, string> = {
  [WorkloadType.aiTraining]: "AI Training",
  [WorkloadType.videoEditing]: "Video Editing",
  [WorkloadType.gaming]: "Gaming",
  [WorkloadType.generalCreation]: "General Creation",
  [WorkloadType.rendering]: "Rendering",
};

const CATEGORY_LABELS: Record<ProductCategory, string> = {
  [ProductCategory.laptop]: "Laptop",
  [ProductCategory.gpu]: "GPU",
};

// ── Types ─────────────────────────────────────────────────────────────────────

type SortOption = "rating-desc" | "price-asc" | "price-desc";

interface ActiveFilters {
  category: ProductCategory | "all";
  priceRanges: Set<PriceRange>;
  workloads: Set<WorkloadType>;
}

const DEFAULT_FILTERS: ActiveFilters = {
  category: "all",
  priceRanges: new Set(),
  workloads: new Set(),
};

// ── Rating helpers ────────────────────────────────────────────────────────────

function ratingBgClass(rating: number): string {
  if (rating >= 9) return "bg-green-500/15 text-green-400";
  if (rating >= 7) return "bg-primary/15 text-primary";
  if (rating >= 5) return "bg-yellow-500/15 text-yellow-400";
  return "bg-muted/40 text-muted-foreground";
}

// ── Gradient by category ─────────────────────────────────────────────────────

function cardGradient(category: ProductCategory): string {
  return category === ProductCategory.laptop
    ? "from-primary/20 via-primary/5 to-secondary/20"
    : "from-violet-500/20 via-violet-500/5 to-secondary/20";
}

// ── Active filter count ───────────────────────────────────────────────────────

function countActiveFilters(f: ActiveFilters): number {
  let count = 0;
  if (f.category !== "all") count++;
  count += f.priceRanges.size;
  count += f.workloads.size;
  return count;
}

// ── Sort helper ───────────────────────────────────────────────────────────────

function sortReviews(
  reviews: ProductReviewPublic[],
  sort: SortOption,
): ProductReviewPublic[] {
  return [...reviews].sort((a, b) => {
    if (sort === "rating-desc") return Number(b.rating) - Number(a.rating);
    if (sort === "price-asc") return Number(a.price) - Number(b.price);
    return Number(b.price) - Number(a.price);
  });
}

// ── Product Card ─────────────────────────────────────────────────────────────

function ProductCard({
  review,
  index,
}: { review: ProductReviewPublic; index: number }) {
  const rating = Number(review.rating);
  const priceUsd = Number(review.price);
  const priceLabel = PRICE_RANGE_LABELS[review.priceRange] ?? review.priceRange;
  const categoryLabel = CATEGORY_LABELS[review.category] ?? review.category;

  return (
    <article
      data-ocid={`products.item.${index + 1}`}
      className="group flex flex-col rounded-xl border border-border bg-card overflow-hidden hover:border-primary/50 hover:shadow-lg hover:-translate-y-0.5 transition-all duration-200"
    >
      {/* Image / gradient header */}
      <div
        className={`h-44 bg-gradient-to-br ${cardGradient(review.category)} relative overflow-hidden flex items-center justify-center`}
      >
        {review.imageUrl ? (
          <img
            src={review.imageUrl}
            alt={review.title}
            className="w-full h-full object-cover"
          />
        ) : (
          <div className="flex flex-col items-center gap-2 opacity-40">
            <div className="w-16 h-16 rounded-xl border-2 border-current" />
            <span className="text-xs font-mono uppercase tracking-wider">
              {categoryLabel}
            </span>
          </div>
        )}
        <div className="absolute top-3 left-3">
          <span className="px-2 py-0.5 rounded-md text-xs font-semibold bg-background/80 text-foreground backdrop-blur-sm border border-border/60">
            {categoryLabel}
          </span>
        </div>
        <div className="absolute top-3 right-3">
          <span className="px-2 py-0.5 rounded-md text-xs font-semibold bg-background/80 text-muted-foreground backdrop-blur-sm border border-border/60">
            {priceLabel}
          </span>
        </div>
      </div>

      {/* Body */}
      <div className="flex flex-col flex-1 p-5 gap-3">
        <div className="flex items-start justify-between gap-2">
          <h3 className="font-display font-semibold text-foreground text-base leading-snug line-clamp-2 flex-1 min-w-0">
            {review.title}
          </h3>
          <div
            className={`shrink-0 flex items-center gap-0.5 px-2 py-1 rounded-md text-sm font-bold font-mono ${ratingBgClass(rating)}`}
          >
            <Star className="w-3.5 h-3.5" />
            {rating}
          </div>
        </div>

        <p className="text-sm text-muted-foreground line-clamp-2 leading-relaxed">
          {review.summary}
        </p>

        {review.recommendedFor.length > 0 && (
          <div className="flex flex-wrap gap-1">
            {review.recommendedFor.slice(0, 3).map((w) => (
              <span
                key={w}
                className="px-2 py-0.5 rounded-full text-xs bg-muted/60 text-muted-foreground border border-border/50"
              >
                {WORKLOAD_LABELS[w] ?? w}
              </span>
            ))}
            {review.recommendedFor.length > 3 && (
              <span className="px-2 py-0.5 rounded-full text-xs bg-muted/60 text-muted-foreground border border-border/50">
                +{review.recommendedFor.length - 3}
              </span>
            )}
          </div>
        )}

        <div className="mt-auto pt-3 border-t border-border flex items-center justify-between">
          <span className="font-mono font-semibold text-foreground text-sm">
            {priceUsd > 0 ? `$${priceUsd.toLocaleString()}` : priceLabel}
          </span>
          <Button
            asChild
            size="sm"
            variant="outline"
            className="text-xs hover:bg-primary hover:text-primary-foreground hover:border-primary transition-all duration-200"
          >
            <Link
              to="/products/$slug"
              params={{ slug: review.slug }}
              data-ocid={`products.item.${index + 1}.link`}
            >
              View Review
            </Link>
          </Button>
        </div>
      </div>
    </article>
  );
}

// ── Skeleton card ─────────────────────────────────────────────────────────────

function ProductCardSkeleton() {
  return (
    <div className="rounded-xl border border-border bg-card overflow-hidden">
      <Skeleton className="h-44 w-full rounded-none" />
      <div className="p-5 space-y-3">
        <div className="flex justify-between gap-2">
          <Skeleton className="h-5 flex-1 rounded" />
          <Skeleton className="h-7 w-12 rounded-md" />
        </div>
        <Skeleton className="h-4 w-full rounded" />
        <Skeleton className="h-4 w-3/4 rounded" />
        <div className="flex gap-1">
          <Skeleton className="h-5 w-20 rounded-full" />
          <Skeleton className="h-5 w-16 rounded-full" />
        </div>
        <div className="flex justify-between pt-3 border-t border-border">
          <Skeleton className="h-5 w-20 rounded" />
          <Skeleton className="h-8 w-24 rounded" />
        </div>
      </div>
    </div>
  );
}

// ── Filter Panel ─────────────────────────────────────────────────────────────

function FilterPanel({
  filters,
  onChange,
  onReset,
}: {
  filters: ActiveFilters;
  onChange: (f: ActiveFilters) => void;
  onReset: () => void;
}) {
  function togglePriceRange(pr: PriceRange) {
    const next = new Set(filters.priceRanges);
    next.has(pr) ? next.delete(pr) : next.add(pr);
    onChange({ ...filters, priceRanges: next });
  }

  function toggleWorkload(wt: WorkloadType) {
    const next = new Set(filters.workloads);
    next.has(wt) ? next.delete(wt) : next.add(wt);
    onChange({ ...filters, workloads: next });
  }

  const activeCount = countActiveFilters(filters);

  return (
    <div className="flex flex-col gap-6">
      <div>
        <p className="text-xs font-semibold uppercase tracking-wider text-muted-foreground mb-3">
          Category
        </p>
        <div className="flex flex-col gap-1">
          {(["all", ProductCategory.laptop, ProductCategory.gpu] as const).map(
            (cat) => (
              <button
                key={cat}
                type="button"
                data-ocid={`products.filter.category.${cat}`}
                onClick={() => onChange({ ...filters, category: cat })}
                className={`flex items-center gap-2 px-3 py-2 rounded-lg text-sm font-medium transition-colors duration-150 text-left ${
                  filters.category === cat
                    ? "bg-primary/15 text-primary"
                    : "text-muted-foreground hover:text-foreground hover:bg-muted/60"
                }`}
              >
                {cat === "all" ? "All Products" : CATEGORY_LABELS[cat]}
              </button>
            ),
          )}
        </div>
      </div>

      <div>
        <p className="text-xs font-semibold uppercase tracking-wider text-muted-foreground mb-3">
          Price Range
        </p>
        <div className="flex flex-col gap-1.5">
          {Object.values(PriceRange).map((pr) => (
            <label
              key={pr}
              className="flex items-center gap-2.5 cursor-pointer"
            >
              <input
                type="checkbox"
                data-ocid={`products.filter.price.${pr}`}
                checked={filters.priceRanges.has(pr)}
                onChange={() => togglePriceRange(pr)}
                className="rounded border-border accent-primary w-4 h-4"
              />
              <span
                className={`text-sm ${filters.priceRanges.has(pr) ? "text-foreground font-medium" : "text-muted-foreground"}`}
              >
                {PRICE_RANGE_LABELS[pr]}
              </span>
            </label>
          ))}
        </div>
      </div>

      <div>
        <p className="text-xs font-semibold uppercase tracking-wider text-muted-foreground mb-3">
          Workload Type
        </p>
        <div className="flex flex-col gap-1.5">
          {Object.values(WorkloadType).map((wt) => (
            <label
              key={wt}
              className="flex items-center gap-2.5 cursor-pointer"
            >
              <input
                type="checkbox"
                data-ocid={`products.filter.workload.${wt}`}
                checked={filters.workloads.has(wt)}
                onChange={() => toggleWorkload(wt)}
                className="rounded border-border accent-primary w-4 h-4"
              />
              <span
                className={`text-sm ${filters.workloads.has(wt) ? "text-foreground font-medium" : "text-muted-foreground"}`}
              >
                {WORKLOAD_LABELS[wt]}
              </span>
            </label>
          ))}
        </div>
      </div>

      {activeCount > 0 && (
        <Button
          variant="ghost"
          size="sm"
          type="button"
          data-ocid="products.filter.reset_button"
          onClick={onReset}
          className="justify-start gap-2 text-muted-foreground hover:text-foreground w-full"
        >
          <RotateCcw className="w-3.5 h-3.5" />
          Reset Filters
        </Button>
      )}
    </div>
  );
}

// ── Sort select ───────────────────────────────────────────────────────────────

function SortSelect({
  value,
  onChange,
}: { value: SortOption; onChange: (v: SortOption) => void }) {
  return (
    <div className="relative">
      <select
        data-ocid="products.sort.select"
        value={value}
        onChange={(e) => onChange(e.target.value as SortOption)}
        className="appearance-none bg-card border border-border rounded-lg pl-3 pr-8 py-2 text-sm text-foreground cursor-pointer focus:outline-none focus:ring-2 focus:ring-primary/40"
      >
        <option value="rating-desc">Top Rated</option>
        <option value="price-asc">Price: Low to High</option>
        <option value="price-desc">Price: High to Low</option>
      </select>
      <ChevronDown className="w-4 h-4 absolute right-2 top-1/2 -translate-y-1/2 pointer-events-none text-muted-foreground" />
    </div>
  );
}

// ── Main Page ─────────────────────────────────────────────────────────────────

export default function ProductsPage() {
  const { actor, isFetching: actorFetching } = useActor(createActor);

  const [searchInput, setSearchInput] = useState("");
  const [debouncedSearch, setDebouncedSearch] = useState("");
  const [filters, setFilters] = useState<ActiveFilters>(DEFAULT_FILTERS);
  const [sort, setSort] = useState<SortOption>("rating-desc");
  const debounceRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    if (debounceRef.current) clearTimeout(debounceRef.current);
    debounceRef.current = setTimeout(
      () => setDebouncedSearch(searchInput.trim()),
      300,
    );
    return () => {
      if (debounceRef.current) clearTimeout(debounceRef.current);
    };
  }, [searchInput]);

  const backendFilters = useMemo(
    () => ({
      published: true as boolean,
      ...(filters.category !== "all" ? { category: filters.category } : {}),
      ...(filters.priceRanges.size === 1
        ? { priceRange: [...filters.priceRanges][0] }
        : {}),
      ...(filters.workloads.size === 1
        ? { workloadType: [...filters.workloads][0] }
        : {}),
    }),
    [filters],
  );

  const isSearchMode = debouncedSearch.length > 0;

  const { data: reviews = [], isLoading } = useQuery<ProductReviewPublic[]>({
    queryKey: isSearchMode
      ? ["search-reviews", debouncedSearch]
      : ["list-reviews", backendFilters],
    queryFn: async () => {
      if (!actor) return [];
      if (isSearchMode) return actor.searchReviews(debouncedSearch);
      return actor.listReviews(backendFilters);
    },
    enabled: !!actor && !actorFetching,
  });

  const filtered = useMemo(() => {
    let result = reviews;
    if (filters.priceRanges.size > 1) {
      result = result.filter((r) => filters.priceRanges.has(r.priceRange));
    }
    if (filters.workloads.size > 1) {
      result = result.filter((r) =>
        [...filters.workloads].some((w) => r.recommendedFor.includes(w)),
      );
    }
    return result;
  }, [reviews, filters]);

  const sorted = useMemo(() => sortReviews(filtered, sort), [filtered, sort]);

  const handleReset = useCallback(() => {
    setFilters(DEFAULT_FILTERS);
    setSearchInput("");
    setDebouncedSearch("");
  }, []);

  const activeFilterCount = countActiveFilters(filters);

  return (
    <>
      {/* Page header */}
      <div className="bg-card border-b border-border">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-10">
          <p className="text-xs font-mono text-primary uppercase tracking-widest mb-2">
            Reviews
          </p>
          <h1 className="font-display text-3xl font-bold text-foreground">
            Product Reviews
          </h1>
          <p className="text-muted-foreground mt-1.5 text-sm">
            Expert reviews of laptops and GPUs for AI content creators
          </p>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8 w-full">
        <div className="flex gap-8">
          {/* Sidebar — desktop */}
          <aside className="hidden lg:block w-56 shrink-0">
            <div className="sticky top-6">
              <p className="font-display font-semibold text-foreground mb-5">
                Filters
              </p>
              <FilterPanel
                filters={filters}
                onChange={setFilters}
                onReset={handleReset}
              />
            </div>
          </aside>

          {/* Main content */}
          <div className="flex-1 min-w-0">
            {/* Toolbar */}
            <div className="flex flex-col sm:flex-row gap-3 mb-6">
              <div className="relative flex-1">
                <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground pointer-events-none" />
                <Input
                  data-ocid="products.search_input"
                  type="search"
                  placeholder="Search laptops, GPUs\u2026"
                  value={searchInput}
                  onChange={(e) => setSearchInput(e.target.value)}
                  className="pl-9 pr-9 bg-card border-border"
                />
                {searchInput && (
                  <button
                    type="button"
                    onClick={() => {
                      setSearchInput("");
                      setDebouncedSearch("");
                    }}
                    className="absolute right-3 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground transition-colors"
                    aria-label="Clear search"
                  >
                    <X className="w-4 h-4" />
                  </button>
                )}
              </div>

              <div className="flex items-center gap-2 shrink-0">
                <Sheet>
                  <SheetTrigger asChild>
                    <Button
                      variant="outline"
                      size="sm"
                      type="button"
                      data-ocid="products.filter.open_modal_button"
                      className="lg:hidden gap-2"
                    >
                      <SlidersHorizontal className="w-4 h-4" />
                      Filters
                      {activeFilterCount > 0 && (
                        <span className="ml-1 px-1.5 py-0.5 rounded-full bg-primary text-primary-foreground text-xs font-bold">
                          {activeFilterCount}
                        </span>
                      )}
                    </Button>
                  </SheetTrigger>
                  <SheetContent side="left" className="w-72 bg-card">
                    <div className="pt-6">
                      <p className="font-display font-semibold text-foreground mb-5">
                        Filters
                      </p>
                      <FilterPanel
                        filters={filters}
                        onChange={setFilters}
                        onReset={handleReset}
                      />
                    </div>
                  </SheetContent>
                </Sheet>

                <SortSelect value={sort} onChange={setSort} />
              </div>
            </div>

            {/* Result count */}
            <div className="flex items-center justify-between mb-5">
              <p className="text-sm text-muted-foreground">
                {isLoading ? (
                  <Skeleton className="h-4 w-32 inline-block rounded" />
                ) : (
                  <span>
                    <span className="text-foreground font-medium">
                      {sorted.length}
                    </span>{" "}
                    {sorted.length === 1 ? "product" : "products"}
                    {isSearchMode && ` for "${debouncedSearch}"`}
                  </span>
                )}
              </p>
            </div>

            {/* Grid */}
            {isLoading ? (
              <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-5">
                {Array.from({ length: 6 }).map((_, i) => (
                  // biome-ignore lint/suspicious/noArrayIndexKey: skeleton list
                  <ProductCardSkeleton key={i} />
                ))}
              </div>
            ) : sorted.length === 0 ? (
              <div
                data-ocid="products.empty_state"
                className="flex flex-col items-center justify-center py-24 px-6 rounded-xl border border-dashed border-border bg-muted/10 text-center"
              >
                <div className="w-14 h-14 rounded-full bg-muted/40 flex items-center justify-center mb-4">
                  <Search className="w-6 h-6 text-muted-foreground" />
                </div>
                <h3 className="font-display font-semibold text-foreground text-lg mb-1">
                  No products match your filters
                </h3>
                <p className="text-sm text-muted-foreground mb-5 max-w-xs">
                  Try adjusting your search or clearing filters to see more
                  results.
                </p>
                <Button
                  type="button"
                  variant="outline"
                  size="sm"
                  data-ocid="products.empty_state.reset_button"
                  onClick={handleReset}
                  className="gap-2"
                >
                  <RotateCcw className="w-3.5 h-3.5" />
                  Reset Filters
                </Button>
              </div>
            ) : (
              <div
                data-ocid="products.list"
                className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-3 gap-5"
              >
                {sorted.map((review, index) => (
                  <ProductCard key={review.id} review={review} index={index} />
                ))}
              </div>
            )}
          </div>
        </div>
      </div>
    </>
  );
}
