// ── Tech Review Website Types ─────────────────────────────────────────────────
// Frontend-side representations. Backend Motoko variants become strings in TS.

export type ProductCategory = "laptop" | "gpu";

export type PriceRange = "budget" | "midRange" | "highEnd" | "flagship";

export type WorkloadType =
  | "aiTraining"
  | "videoEditing"
  | "gaming"
  | "generalCreation"
  | "rendering";

export interface ProductSpecs {
  cpu?: string;
  gpu?: string;
  ram?: string;
  storage?: string;
  display?: string;
  battery?: string;
  price: string;
  releaseDate?: string;
  weight?: string;
  connectivity?: string;
}

export interface BenchmarkScore {
  name: string;
  score: number;
  unit: string;
  notes?: string;
}

export interface ProCon {
  text: string;
  sentiment: "pro" | "con";
}

export interface ProductReviewPublic {
  id: string;
  slug: string;
  title: string;
  summary: string;
  category: ProductCategory;
  priceRange: PriceRange;
  workloadTypes: WorkloadType[];
  specs: ProductSpecs;
  benchmarks: BenchmarkScore[];
  prosAndCons: ProCon[];
  overallScore: number; // 1–100
  verdict: string;
  imageUrl?: string;
  authorId: string;
  authorName: string;
  publishedAt: bigint;
  updatedAt: bigint;
  isFeatured: boolean;
  affiliateUrl?: string;
  priceUsd: number;
}

export type BlogCategory =
  | "aiWorkflows"
  | "hardwareTrends"
  | "benchmarks"
  | "creatorGuides"
  | "news";

export interface BlogPostPublic {
  id: string;
  slug: string;
  title: string;
  summary: string;
  content: string; // rich text / markdown
  category: BlogCategory;
  tags: string[];
  imageUrl?: string;
  authorId: string;
  authorName: string;
  publishedAt: bigint;
  updatedAt: bigint;
  isFeatured: boolean;
  readTimeMinutes: number;
}

/** Lightweight type for listing pages — no full content or benchmarks */
export interface BlogListItem {
  id: string;
  slug: string;
  title: string;
  summary: string;
  category: BlogCategory;
  tags: string[];
  imageUrl?: string;
  authorName: string;
  publishedAt: bigint;
  isFeatured: boolean;
  readTimeMinutes: number;
}

export interface ReviewFilters {
  category?: ProductCategory;
  priceRange?: PriceRange;
  workloadType?: WorkloadType;
  search?: string;
}

export interface BlogFilters {
  category?: BlogCategory;
  tag?: string;
  search?: string;
}

// ── Backend types re-exported for consumers ─────────────────────────────────
export type {
  UserId,
  Timestamp,
  Error_,
} from "../backend.d.ts";
