import { useActor } from "@caffeineai/core-infrastructure";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  ChevronDown,
  ChevronUp,
  Loader2,
  Pencil,
  Plus,
  Trash2,
  X,
} from "lucide-react";
import { useState } from "react";
import { toast } from "sonner";
import { createActor } from "../../backend";
import type {
  BenchmarkScore,
  PriceRange,
  ProCon,
  ProductCategory,
  ProductReviewPublic,
  ProductSpecs,
  WorkloadType,
} from "../../backend";
import { Variant_con_pro } from "../../backend";
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from "../ui/alert-dialog";
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Input } from "../ui/input";
import { Label } from "../ui/label";
import { Switch } from "../ui/switch";
import { Textarea } from "../ui/textarea";

const WORKLOAD_OPTIONS: { value: WorkloadType; label: string }[] = [
  { value: "aiTraining" as WorkloadType, label: "AI Training" },
  { value: "videoEditing" as WorkloadType, label: "Video Editing" },
  { value: "gaming" as WorkloadType, label: "Gaming" },
  { value: "generalCreation" as WorkloadType, label: "General Creation" },
  { value: "rendering" as WorkloadType, label: "Rendering" },
];

const PRICE_RANGE_OPTIONS: { value: PriceRange; label: string }[] = [
  { value: "budget" as PriceRange, label: "Budget" },
  { value: "midRange" as PriceRange, label: "Mid-Range" },
  { value: "highEnd" as PriceRange, label: "High-End" },
  { value: "flagship" as PriceRange, label: "Flagship" },
];

const CATEGORY_OPTIONS: { value: ProductCategory; label: string }[] = [
  { value: "laptop" as ProductCategory, label: "Laptop" },
  { value: "gpu" as ProductCategory, label: "GPU" },
];

interface ReviewFormState {
  title: string;
  slug: string;
  category: ProductCategory;
  summary: string;
  price: string;
  priceRange: PriceRange;
  rating: string;
  imageUrl: string;
  recommendedFor: WorkloadType[];
  specs: ProductSpecs;
  benchmarks: Array<{
    name: string;
    score: string;
    unit: string;
    notes: string;
  }>;
  proscons: Array<{ text: string; sentiment: "pro" | "con" }>;
  isPublished: boolean;
  isFeatured: boolean;
}

const defaultSpecs = (): ProductSpecs => ({
  cpu: "",
  gpu: "",
  ram: "",
  storage: "",
  display: "",
  battery: "",
  price: "",
});

const defaultForm = (): ReviewFormState => ({
  title: "",
  slug: "",
  category: "laptop" as ProductCategory,
  summary: "",
  price: "",
  priceRange: "midRange" as PriceRange,
  rating: "7",
  imageUrl: "",
  recommendedFor: [],
  specs: defaultSpecs(),
  benchmarks: [],
  proscons: [],
  isPublished: false,
  isFeatured: false,
});

function slugify(title: string) {
  return title
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/(^-|-$)/g, "");
}

function priceRangeLabel(r: PriceRange): string {
  return PRICE_RANGE_OPTIONS.find((o) => o.value === r)?.label ?? r;
}

function categoryLabel(c: ProductCategory): string {
  return CATEGORY_OPTIONS.find((o) => o.value === c)?.label ?? c;
}

export function ReviewsTab() {
  const { actor } = useActor(createActor);
  const qc = useQueryClient();

  const { data: reviews = [], isLoading } = useQuery<ProductReviewPublic[]>({
    queryKey: ["admin", "reviews"],
    queryFn: async () => {
      if (!actor) return [];
      return actor.listReviews({});
    },
    enabled: !!actor,
  });

  const [showForm, setShowForm] = useState(false);
  const [editId, setEditId] = useState<string | null>(null);
  const [form, setForm] = useState<ReviewFormState>(defaultForm());
  const [deleteId, setDeleteId] = useState<string | null>(null);

  const createMutation = useMutation({
    mutationFn: async (f: ReviewFormState) => {
      if (!actor) throw new Error("Not connected");
      const result = await actor.createReview(
        f.title,
        f.slug,
        f.category,
        f.summary,
        f.specs,
        f.benchmarks.map((b) => ({
          name: b.name,
          score: BigInt(b.score || "0"),
          unit: b.unit,
          notes: b.notes || undefined,
        })),
        f.proscons.map((p) => ({
          text: p.text,
          sentiment:
            p.sentiment === "pro" ? Variant_con_pro.pro : Variant_con_pro.con,
        })),
        f.recommendedFor,
        BigInt(f.price || "0"),
        f.priceRange,
        f.imageUrl.trim() || null,
        BigInt(f.rating || "7"),
      );
      if (result.__kind__ === "err") throw new Error(result.err.__kind__);
      return result;
    },
    onSuccess: () => {
      toast.success("Review created successfully");
      qc.invalidateQueries({ queryKey: ["admin", "reviews"] });
      qc.invalidateQueries({ queryKey: ["reviews"] });
      setShowForm(false);
      setForm(defaultForm());
    },
    onError: (e: Error) => toast.error(`Failed to create: ${e.message}`),
  });

  const updateMutation = useMutation({
    mutationFn: async ({ id, f }: { id: string; f: ReviewFormState }) => {
      if (!actor) throw new Error("Not connected");
      const result = await actor.updateReview(
        id,
        f.title,
        f.slug,
        f.category,
        f.summary,
        f.specs,
        f.benchmarks.map((b) => ({
          name: b.name,
          score: BigInt(b.score || "0"),
          unit: b.unit,
          notes: b.notes || undefined,
        })),
        f.proscons.map((p) => ({
          text: p.text,
          sentiment:
            p.sentiment === "pro" ? Variant_con_pro.pro : Variant_con_pro.con,
        })),
        f.recommendedFor,
        BigInt(f.price || "0"),
        f.priceRange,
        f.imageUrl.trim() || null,
        BigInt(f.rating || "7"),
        f.isPublished,
        f.isFeatured,
      );
      if (result.__kind__ === "err") throw new Error(result.err.__kind__);
      return result;
    },
    onSuccess: () => {
      toast.success("Review updated");
      qc.invalidateQueries({ queryKey: ["admin", "reviews"] });
      qc.invalidateQueries({ queryKey: ["reviews"] });
      setShowForm(false);
      setEditId(null);
      setForm(defaultForm());
    },
    onError: (e: Error) => toast.error(`Failed to update: ${e.message}`),
  });

  const deleteMutation = useMutation({
    mutationFn: async (id: string) => {
      if (!actor) throw new Error("Not connected");
      const result = await actor.deleteReview(id);
      if (result.__kind__ === "err") throw new Error(result.err.__kind__);
    },
    onSuccess: () => {
      toast.success("Review deleted");
      qc.invalidateQueries({ queryKey: ["admin", "reviews"] });
      qc.invalidateQueries({ queryKey: ["reviews"] });
      setDeleteId(null);
    },
    onError: (e: Error) => toast.error(`Failed to delete: ${e.message}`),
  });

  function openAdd() {
    setEditId(null);
    setForm(defaultForm());
    setShowForm(true);
  }

  function openEdit(r: ProductReviewPublic) {
    setEditId(r.id);
    setForm({
      title: r.title,
      slug: r.slug,
      category: r.category,
      summary: r.summary,
      price: r.price.toString(),
      priceRange: r.priceRange,
      rating: r.rating.toString(),
      imageUrl: r.imageUrl ?? "",
      recommendedFor: r.recommendedFor,
      specs: r.specs,
      benchmarks: r.benchmarks.map((b) => ({
        name: b.name,
        score: b.score.toString(),
        unit: b.unit,
        notes: b.notes ?? "",
      })),
      proscons: r.proscons.map((p) => ({
        text: p.text,
        sentiment: p.sentiment === Variant_con_pro.pro ? "pro" : "con",
      })),
      isPublished: r.isPublished,
      isFeatured: r.isFeatured,
    });
    setShowForm(true);
  }

  function handleTitleChange(title: string) {
    setForm((f) => ({
      ...f,
      title,
      slug: editId ? f.slug : slugify(title),
    }));
  }

  function handleSubmit() {
    if (editId) {
      updateMutation.mutate({ id: editId, f: form });
    } else {
      createMutation.mutate(form);
    }
  }

  const isSaving = createMutation.isPending || updateMutation.isPending;

  return (
    <div data-ocid="admin.reviews.panel">
      <div className="flex items-center justify-between mb-4">
        <p className="text-sm text-muted-foreground">
          {reviews.length} review{reviews.length !== 1 ? "s" : ""} total
        </p>
        <Button
          onClick={
            showForm
              ? () => {
                  setShowForm(false);
                  setEditId(null);
                }
              : openAdd
          }
          variant="outline"
          size="sm"
          data-ocid="admin.reviews.open_modal_button"
        >
          {showForm ? (
            <>
              <X className="w-4 h-4 mr-1" />
              Cancel
            </>
          ) : (
            <>
              <Plus className="w-4 h-4 mr-1" />
              Add New Review
            </>
          )}
        </Button>
      </div>

      {showForm && (
        <div
          className="bg-card border border-border rounded-xl p-6 mb-6 space-y-6"
          data-ocid="admin.reviews.dialog"
        >
          <h2 className="font-display font-semibold text-lg text-foreground">
            {editId ? "Edit Review" : "New Product Review"}
          </h2>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div className="space-y-1.5">
              <Label htmlFor="r-title">Title</Label>
              <Input
                id="r-title"
                value={form.title}
                onChange={(e) => handleTitleChange(e.target.value)}
                placeholder="ASUS ProArt Studiobook 16"
                data-ocid="admin.reviews.input"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="r-slug">Slug</Label>
              <Input
                id="r-slug"
                value={form.slug}
                onChange={(e) =>
                  setForm((f) => ({ ...f, slug: e.target.value }))
                }
                placeholder="asus-proart-studiobook-16"
                data-ocid="admin.reviews.input"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div className="space-y-1.5">
              <Label htmlFor="r-category">Category</Label>
              <select
                id="r-category"
                value={form.category}
                onChange={(e) =>
                  setForm((f) => ({
                    ...f,
                    category: e.target.value as ProductCategory,
                  }))
                }
                className="w-full h-9 rounded-md border border-input bg-background px-3 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
                data-ocid="admin.reviews.select"
              >
                {CATEGORY_OPTIONS.map((o) => (
                  <option key={o.value} value={o.value}>
                    {o.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="r-pricerange">Price Range</Label>
              <select
                id="r-pricerange"
                value={form.priceRange}
                onChange={(e) =>
                  setForm((f) => ({
                    ...f,
                    priceRange: e.target.value as PriceRange,
                  }))
                }
                className="w-full h-9 rounded-md border border-input bg-background px-3 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
                data-ocid="admin.reviews.select"
              >
                {PRICE_RANGE_OPTIONS.map((o) => (
                  <option key={o.value} value={o.value}>
                    {o.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="r-rating">Rating (1–10)</Label>
              <Input
                id="r-rating"
                type="number"
                min={1}
                max={10}
                value={form.rating}
                onChange={(e) =>
                  setForm((f) => ({ ...f, rating: e.target.value }))
                }
                data-ocid="admin.reviews.input"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div className="space-y-1.5">
              <Label htmlFor="r-price">Price (USD, whole number)</Label>
              <Input
                id="r-price"
                type="number"
                min={0}
                value={form.price}
                onChange={(e) =>
                  setForm((f) => ({ ...f, price: e.target.value }))
                }
                placeholder="1499"
                data-ocid="admin.reviews.input"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="r-imageurl">Image URL (optional)</Label>
              <Input
                id="r-imageurl"
                value={form.imageUrl}
                onChange={(e) =>
                  setForm((f) => ({ ...f, imageUrl: e.target.value }))
                }
                placeholder="https://..."
                data-ocid="admin.reviews.input"
              />
            </div>
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="r-summary">Summary</Label>
            <Textarea
              id="r-summary"
              rows={3}
              value={form.summary}
              onChange={(e) =>
                setForm((f) => ({ ...f, summary: e.target.value }))
              }
              placeholder="A concise review summary..."
              data-ocid="admin.reviews.textarea"
            />
          </div>

          {/* Recommended For */}
          <div className="space-y-2">
            <Label>Recommended For</Label>
            <div className="flex flex-wrap gap-2">
              {WORKLOAD_OPTIONS.map((o) => (
                <label
                  key={o.value}
                  className="flex items-center gap-1.5 cursor-pointer select-none text-sm"
                >
                  <input
                    type="checkbox"
                    checked={form.recommendedFor.includes(o.value)}
                    onChange={(e) =>
                      setForm((f) => ({
                        ...f,
                        recommendedFor: e.target.checked
                          ? [...f.recommendedFor, o.value]
                          : f.recommendedFor.filter((v) => v !== o.value),
                      }))
                    }
                    data-ocid="admin.reviews.checkbox"
                    className="rounded border-border"
                  />
                  {o.label}
                </label>
              ))}
            </div>
          </div>

          {/* Specs */}
          <div className="space-y-3">
            <Label>Specifications</Label>
            <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-3">
              {(
                [
                  "cpu",
                  "gpu",
                  "ram",
                  "storage",
                  "display",
                  "battery",
                  "price",
                ] as const
              ).map((key) => (
                <div key={key} className="space-y-1">
                  <Label
                    htmlFor={`spec-${key}`}
                    className="text-xs text-muted-foreground capitalize"
                  >
                    {key}
                  </Label>
                  <Input
                    id={`spec-${key}`}
                    value={form.specs[key]}
                    onChange={(e) =>
                      setForm((f) => ({
                        ...f,
                        specs: { ...f.specs, [key]: e.target.value },
                      }))
                    }
                    placeholder={key === "price" ? "$1,499" : key.toUpperCase()}
                    data-ocid="admin.reviews.input"
                  />
                </div>
              ))}
            </div>
          </div>

          {/* Benchmarks */}
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <Label>Benchmarks</Label>
              <Button
                type="button"
                variant="ghost"
                size="sm"
                onClick={() =>
                  setForm((f) => ({
                    ...f,
                    benchmarks: [
                      ...f.benchmarks,
                      { name: "", score: "", unit: "", notes: "" },
                    ],
                  }))
                }
                data-ocid="admin.reviews.button"
              >
                <Plus className="w-3.5 h-3.5 mr-1" />
                Add
              </Button>
            </div>

            {form.benchmarks.map((b, i) => (
              <div
                key={`bm-${b.name || b.unit || b.score}`}
                className="grid grid-cols-4 gap-2 items-end"
                data-ocid={`admin.reviews.item.${i + 1}`}
              >
                <Input
                  value={b.name}
                  placeholder="Name"
                  onChange={(e) =>
                    setForm((f) => {
                      const bm = [...f.benchmarks];
                      bm[i] = { ...bm[i], name: e.target.value };
                      return { ...f, benchmarks: bm };
                    })
                  }
                />
                <Input
                  type="number"
                  value={b.score}
                  placeholder="Score"
                  onChange={(e) =>
                    setForm((f) => {
                      const bm = [...f.benchmarks];
                      bm[i] = { ...bm[i], score: e.target.value };
                      return { ...f, benchmarks: bm };
                    })
                  }
                />
                <Input
                  value={b.unit}
                  placeholder="Unit (fps, pts)"
                  onChange={(e) =>
                    setForm((f) => {
                      const bm = [...f.benchmarks];
                      bm[i] = { ...bm[i], unit: e.target.value };
                      return { ...f, benchmarks: bm };
                    })
                  }
                />
                <Button
                  type="button"
                  variant="ghost"
                  size="icon"
                  className="text-destructive"
                  onClick={() =>
                    setForm((f) => ({
                      ...f,
                      benchmarks: f.benchmarks.filter((_, j) => j !== i),
                    }))
                  }
                  data-ocid="admin.reviews.delete_button"
                >
                  <Trash2 className="w-4 h-4" />
                </Button>
              </div>
            ))}
          </div>

          {/* Pros/Cons */}
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <Label>Pros &amp; Cons</Label>
              <Button
                type="button"
                variant="ghost"
                size="sm"
                onClick={() =>
                  setForm((f) => ({
                    ...f,
                    proscons: [...f.proscons, { text: "", sentiment: "pro" }],
                  }))
                }
                data-ocid="admin.reviews.button"
              >
                <Plus className="w-3.5 h-3.5 mr-1" />
                Add
              </Button>
            </div>

            {form.proscons.map((p, i) => (
              <div
                key={`pc-${p.sentiment}-${p.text.slice(0, 20)}`}
                className="flex items-center gap-2"
                data-ocid={`admin.reviews.item.${i + 1}`}
              >
                <div className="flex gap-2 shrink-0">
                  <label className="flex items-center gap-1 text-xs cursor-pointer">
                    <input
                      type="radio"
                      name={`procon-${i}`}
                      value="pro"
                      checked={p.sentiment === "pro"}
                      onChange={() =>
                        setForm((f) => {
                          const pc = [...f.proscons];
                          pc[i] = { ...pc[i], sentiment: "pro" };
                          return { ...f, proscons: pc };
                        })
                      }
                      data-ocid="admin.reviews.radio"
                      className="accent-primary"
                    />
                    Pro
                  </label>
                  <label className="flex items-center gap-1 text-xs cursor-pointer">
                    <input
                      type="radio"
                      name={`procon-${i}`}
                      value="con"
                      checked={p.sentiment === "con"}
                      onChange={() =>
                        setForm((f) => {
                          const pc = [...f.proscons];
                          pc[i] = { ...pc[i], sentiment: "con" };
                          return { ...f, proscons: pc };
                        })
                      }
                      data-ocid="admin.reviews.radio"
                      className="accent-destructive"
                    />
                    Con
                  </label>
                </div>
                <Input
                  value={p.text}
                  placeholder="Description"
                  className="flex-1"
                  onChange={(e) =>
                    setForm((f) => {
                      const pc = [...f.proscons];
                      pc[i] = { ...pc[i], text: e.target.value };
                      return { ...f, proscons: pc };
                    })
                  }
                />
                <Button
                  type="button"
                  variant="ghost"
                  size="icon"
                  className="text-destructive shrink-0"
                  onClick={() =>
                    setForm((f) => ({
                      ...f,
                      proscons: f.proscons.filter((_, j) => j !== i),
                    }))
                  }
                  data-ocid="admin.reviews.delete_button"
                >
                  <Trash2 className="w-4 h-4" />
                </Button>
              </div>
            ))}
          </div>

          {/* Toggles */}
          <div className="flex items-center gap-6">
            <div className="flex items-center gap-2">
              <Switch
                id="r-published"
                checked={form.isPublished}
                onCheckedChange={(v) =>
                  setForm((f) => ({ ...f, isPublished: v }))
                }
                data-ocid="admin.reviews.switch"
              />
              <Label htmlFor="r-published">Published</Label>
            </div>
            <div className="flex items-center gap-2">
              <Switch
                id="r-featured"
                checked={form.isFeatured}
                onCheckedChange={(v) =>
                  setForm((f) => ({ ...f, isFeatured: v }))
                }
                data-ocid="admin.reviews.switch"
              />
              <Label htmlFor="r-featured">Featured</Label>
            </div>
          </div>

          <div className="flex items-center gap-3 pt-2 border-t border-border">
            <Button
              onClick={handleSubmit}
              disabled={isSaving}
              data-ocid="admin.reviews.submit_button"
            >
              {isSaving ? (
                <Loader2 className="w-4 h-4 animate-spin mr-1.5" />
              ) : null}
              {editId ? "Save Changes" : "Create Review"}
            </Button>
            <Button
              variant="outline"
              onClick={() => {
                setShowForm(false);
                setEditId(null);
                setForm(defaultForm());
              }}
              data-ocid="admin.reviews.cancel_button"
            >
              Cancel
            </Button>
          </div>
        </div>
      )}

      {/* Reviews Table */}
      {isLoading ? (
        <div
          className="flex items-center gap-2 py-10 text-muted-foreground text-sm"
          data-ocid="admin.reviews.loading_state"
        >
          <Loader2 className="w-4 h-4 animate-spin" /> Loading reviews...
        </div>
      ) : reviews.length === 0 ? (
        <div
          className="text-center py-16 text-muted-foreground"
          data-ocid="admin.reviews.empty_state"
        >
          <p className="text-sm">No reviews yet. Add the first one above.</p>
        </div>
      ) : (
        <div className="rounded-xl border border-border overflow-hidden">
          <table className="w-full text-sm">
            <thead>
              <tr className="bg-muted/40 text-left">
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Title
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Category
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground text-right">
                  Rating
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Price Range
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Published
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Featured
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground text-right">
                  Actions
                </th>
              </tr>
            </thead>
            <tbody>
              {reviews.map((r, idx) => (
                <tr
                  key={r.id}
                  className="border-t border-border hover:bg-muted/10 transition-colors"
                  data-ocid={`admin.reviews.row.${idx + 1}`}
                >
                  <td className="px-4 py-3 font-medium text-foreground max-w-[200px] truncate">
                    {r.title}
                  </td>
                  <td className="px-4 py-3">
                    <Badge variant="outline" className="text-xs">
                      {categoryLabel(r.category)}
                    </Badge>
                  </td>
                  <td className="px-4 py-3 text-right font-mono text-primary">
                    {r.rating.toString()}/10
                  </td>
                  <td className="px-4 py-3 text-muted-foreground">
                    {priceRangeLabel(r.priceRange)}
                  </td>
                  <td className="px-4 py-3">
                    <span
                      className={
                        r.isPublished ? "badge-success" : "badge-warning"
                      }
                    >
                      {r.isPublished ? "Live" : "Draft"}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    {r.isFeatured && (
                      <span className="badge-success">★ Featured</span>
                    )}
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center justify-end gap-1">
                      <Button
                        variant="ghost"
                        size="icon"
                        onClick={() => openEdit(r)}
                        data-ocid={`admin.reviews.edit_button.${idx + 1}`}
                      >
                        <Pencil className="w-3.5 h-3.5" />
                      </Button>
                      <Button
                        variant="ghost"
                        size="icon"
                        className="text-destructive"
                        onClick={() => setDeleteId(r.id)}
                        data-ocid={`admin.reviews.delete_button.${idx + 1}`}
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </Button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {/* Delete confirm */}
      <AlertDialog
        open={!!deleteId}
        onOpenChange={(o) => !o && setDeleteId(null)}
      >
        <AlertDialogContent data-ocid="admin.reviews.dialog">
          <AlertDialogHeader>
            <AlertDialogTitle>Delete this review?</AlertDialogTitle>
            <AlertDialogDescription>
              This action cannot be undone.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel data-ocid="admin.reviews.cancel_button">
              Cancel
            </AlertDialogCancel>
            <AlertDialogAction
              className="bg-destructive text-destructive-foreground hover:bg-destructive/90"
              onClick={() => deleteId && deleteMutation.mutate(deleteId)}
              data-ocid="admin.reviews.confirm_button"
            >
              {deleteMutation.isPending ? (
                <Loader2 className="w-4 h-4 animate-spin" />
              ) : (
                "Delete"
              )}
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </div>
  );
}
