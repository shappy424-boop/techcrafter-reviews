import { Variant_con_pro } from "../backend";
import type {
  backendInterface,
  BlogCategory,
  BlogFilters,
  BlogListItem,
  BlogPostPublic,
  BenchmarkScore,
  ProductReviewPublic,
  ReviewFilters,
  ProCon,
  ProductCategory,
  ProductSpecs,
  PriceRange,
  WorkloadType,
} from "../backend";

const sampleSpecs: ProductSpecs = {
  cpu: "Apple M4 Pro (14-core)",
  gpu: "Apple M4 Pro (20-core GPU)",
  ram: "24 GB unified",
  storage: "1 TB SSD",
  display: "14.2\" Liquid Retina XDR",
  price: "$1,999",
  battery: "72Wh, up to 18h",
};

const sampleBenchmarks: BenchmarkScore[] = [
  { name: "Cinebench R24 Multi", score: BigInt(1200), unit: "pts" },
  { name: "Blender BMW", score: BigInt(92), unit: "sec" },
];

const sampleProscons: ProCon[] = [
  { text: "Exceptional battery life", sentiment: Variant_con_pro.pro },
  { text: "No discrete GPU option", sentiment: Variant_con_pro.con },
];

const sampleReview: ProductReviewPublic = {
  id: "review-001",
  title: "MacBook Pro 14 M4 Pro Review",
  slug: "macbook-pro-14-m4-pro",
  summary: "The best laptop for AI content creators in 2025.",
  category: "laptop" as ProductCategory,
  priceRange: "highEnd" as PriceRange,
  recommendedFor: ["aiTraining", "videoEditing"] as WorkloadType[],
  specs: sampleSpecs,
  benchmarks: sampleBenchmarks,
  proscons: sampleProscons,
  rating: BigInt(92),
  price: BigInt(1999),
  isPublished: true,
  isFeatured: true,
  createdAt: BigInt(1700000000000000000),
  updatedAt: BigInt(1700000000000000000),
};

const samplePost: BlogPostPublic = {
  id: "post-001",
  title: "Best GPUs for AI Training in 2025",
  slug: "best-gpus-ai-training-2025",
  excerpt: "We tested 8 GPUs to find the best for AI workflows.",
  content: "# Best GPUs for AI Training\n\nFull content here...",
  category: "aiWorkflows" as BlogCategory,
  tags: ["GPU", "AI", "Hardware"],
  authorName: "TechCrafter Team",
  readTimeMinutes: BigInt(8),
  isPublished: true,
  isFeatured: true,
  createdAt: BigInt(1700000000000000000),
  updatedAt: BigInt(1700000000000000000),
};

const sampleListItem: BlogListItem = {
  id: "post-001",
  title: "Best GPUs for AI Training in 2025",
  slug: "best-gpus-ai-training-2025",
  excerpt: "We tested 8 GPUs to find the best for AI workflows.",
  category: "aiWorkflows" as BlogCategory,
  tags: ["GPU", "AI", "Hardware"],
  authorName: "TechCrafter Team",
  readTimeMinutes: BigInt(8),
  isPublished: true,
  isFeatured: true,
  createdAt: BigInt(1700000000000000000),
};

export const mockBackend: backendInterface = {
  isAdmin: async () => false,
  getAdmins: async () => [],
  addAdmin: async () => ({ __kind__: "ok", ok: null }),
  removeAdmin: async () => ({ __kind__: "ok", ok: null }),

  getReview: async (id) => ({ ...sampleReview, id }),
  getReviewBySlug: async (slug) => ({ ...sampleReview, slug }),
  listReviews: async (_filters: ReviewFilters) => [sampleReview],
  searchReviews: async () => [sampleReview],
  getFeaturedReviews: async () => [sampleReview],
  createReview: async () => ({ __kind__: "ok", ok: sampleReview }),
  updateReview: async () => ({ __kind__: "ok", ok: sampleReview }),
  deleteReview: async () => ({ __kind__: "ok", ok: null }),

  getPost: async (id) => ({ ...samplePost, id }),
  getPostBySlug: async (slug) => ({ ...samplePost, slug }),
  listPosts: async (_filters: BlogFilters) => [sampleListItem],
  searchPosts: async () => [sampleListItem],
  getFeaturedPosts: async () => [sampleListItem],
  getRelatedPosts: async () => [sampleListItem],
  createPost: async () => ({ __kind__: "ok", ok: samplePost }),
  updatePost: async () => ({ __kind__: "ok", ok: samplePost }),
  deletePost: async () => ({ __kind__: "ok", ok: null }),
};
