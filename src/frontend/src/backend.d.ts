import type { Principal } from "@icp-sdk/core/principal";
export interface Some<T> {
    __kind__: "Some";
    value: T;
}
export interface None {
    __kind__: "None";
}
export type Option<T> = Some<T> | None;
export type Timestamp = bigint;
export type Result_2 = {
    __kind__: "ok";
    ok: null;
} | {
    __kind__: "err";
    err: Error_;
};
export interface BlogFilters {
    featured?: boolean;
    published?: boolean;
    category?: BlogCategory;
}
export interface ReviewFilters {
    featured?: boolean;
    published?: boolean;
    priceRange?: PriceRange;
    category?: ProductCategory;
    workloadType?: WorkloadType;
}
export type Error_ = {
    __kind__: "notAuthorized";
    notAuthorized: null;
} | {
    __kind__: "other";
    other: string;
} | {
    __kind__: "alreadyExists";
    alreadyExists: null;
} | {
    __kind__: "invalidInput";
    invalidInput: null;
} | {
    __kind__: "notFound";
    notFound: null;
};
export interface ProCon {
    text: string;
    sentiment: Variant_con_pro;
}
export type Result_1 = {
    __kind__: "ok";
    ok: BlogPostPublic;
} | {
    __kind__: "err";
    err: Error_;
};
export interface ProductSpecs {
    cpu: string;
    gpu: string;
    ram: string;
    storage: string;
    display: string;
    price: string;
    battery: string;
}
export interface ProductReviewPublic {
    id: string;
    recommendedFor: Array<WorkloadType>;
    title: string;
    benchmarks: Array<BenchmarkScore>;
    isPublished: boolean;
    createdAt: Timestamp;
    slug: string;
    proscons: Array<ProCon>;
    priceRange: PriceRange;
    summary: string;
    specs: ProductSpecs;
    updatedAt: Timestamp;
    imageUrl?: string;
    isFeatured: boolean;
    category: ProductCategory;
    rating: bigint;
    price: bigint;
}
export type UserId = Principal;
export type Result = {
    __kind__: "ok";
    ok: ProductReviewPublic;
} | {
    __kind__: "err";
    err: Error_;
};
export interface BlogListItem {
    id: string;
    title: string;
    isPublished: boolean;
    createdAt: Timestamp;
    slug: string;
    tags: Array<string>;
    authorName: string;
    imageUrl?: string;
    isFeatured: boolean;
    excerpt: string;
    category: BlogCategory;
    readTimeMinutes: bigint;
}
export interface BenchmarkScore {
    name: string;
    unit: string;
    score: bigint;
    notes?: string;
}
export interface BlogPostPublic {
    id: string;
    title: string;
    content: string;
    isPublished: boolean;
    createdAt: Timestamp;
    slug: string;
    tags: Array<string>;
    authorName: string;
    updatedAt: Timestamp;
    imageUrl?: string;
    isFeatured: boolean;
    excerpt: string;
    category: BlogCategory;
    readTimeMinutes: bigint;
}
export enum BlogCategory {
    benchmarks = "benchmarks",
    news = "news",
    aiWorkflows = "aiWorkflows",
    hardwareTrends = "hardwareTrends",
    creatorGuides = "creatorGuides"
}
export enum PriceRange {
    highEnd = "highEnd",
    flagship = "flagship",
    budget = "budget",
    midRange = "midRange"
}
export enum ProductCategory {
    gpu = "gpu",
    laptop = "laptop"
}
export enum Variant_con_pro {
    con = "con",
    pro = "pro"
}
export enum WorkloadType {
    aiTraining = "aiTraining",
    videoEditing = "videoEditing",
    gaming = "gaming",
    rendering = "rendering",
    generalCreation = "generalCreation"
}
export interface backendInterface {
    addAdmin(userId: UserId): Promise<Result_2>;
    createPost(title: string, slug: string, excerpt: string, content: string, category: BlogCategory, authorName: string, imageUrl: string | null, tags: Array<string>, readTimeMinutes: bigint): Promise<Result_1>;
    createReview(title: string, slug: string, category: ProductCategory, summary: string, specs: ProductSpecs, benchmarks: Array<BenchmarkScore>, proscons: Array<ProCon>, recommendedFor: Array<WorkloadType>, price: bigint, priceRange: PriceRange, imageUrl: string | null, rating: bigint): Promise<Result>;
    deletePost(id: string): Promise<Result_2>;
    deleteReview(id: string): Promise<Result_2>;
    getAdmins(): Promise<Array<UserId>>;
    getFeaturedPosts(): Promise<Array<BlogListItem>>;
    getFeaturedReviews(): Promise<Array<ProductReviewPublic>>;
    getPost(id: string): Promise<BlogPostPublic | null>;
    getPostBySlug(slug: string): Promise<BlogPostPublic | null>;
    getRelatedPosts(category: BlogCategory, excludeId: string): Promise<Array<BlogListItem>>;
    getReview(id: string): Promise<ProductReviewPublic | null>;
    getReviewBySlug(slug: string): Promise<ProductReviewPublic | null>;
    isAdmin(): Promise<boolean>;
    listPosts(filters: BlogFilters): Promise<Array<BlogListItem>>;
    listReviews(filters: ReviewFilters): Promise<Array<ProductReviewPublic>>;
    removeAdmin(userId: UserId): Promise<Result_2>;
    searchPosts(searchTerm: string): Promise<Array<BlogListItem>>;
    searchReviews(searchTerm: string): Promise<Array<ProductReviewPublic>>;
    updatePost(id: string, title: string, slug: string, excerpt: string, content: string, category: BlogCategory, authorName: string, imageUrl: string | null, tags: Array<string>, readTimeMinutes: bigint, isPublished: boolean, isFeatured: boolean): Promise<Result_1>;
    updateReview(id: string, title: string, slug: string, category: ProductCategory, summary: string, specs: ProductSpecs, benchmarks: Array<BenchmarkScore>, proscons: Array<ProCon>, recommendedFor: Array<WorkloadType>, price: bigint, priceRange: PriceRange, imageUrl: string | null, rating: bigint, isPublished: boolean, isFeatured: boolean): Promise<Result>;
}
