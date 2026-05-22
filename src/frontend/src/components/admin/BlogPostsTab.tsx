import { useActor } from "@caffeineai/core-infrastructure";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Loader2, Pencil, Plus, Trash2, X } from "lucide-react";
import { useState } from "react";
import { toast } from "sonner";
import { createActor } from "../../backend";
import type { BlogCategory, BlogListItem, BlogPostPublic } from "../../backend";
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

const BLOG_CATEGORY_OPTIONS: { value: BlogCategory; label: string }[] = [
  { value: "aiWorkflows" as BlogCategory, label: "AI Workflows" },
  { value: "hardwareTrends" as BlogCategory, label: "Hardware Trends" },
  { value: "benchmarks" as BlogCategory, label: "Benchmarks" },
  { value: "creatorGuides" as BlogCategory, label: "Creator Guides" },
  { value: "news" as BlogCategory, label: "News" },
];

interface PostFormState {
  title: string;
  slug: string;
  excerpt: string;
  content: string;
  category: BlogCategory;
  authorName: string;
  imageUrl: string;
  tags: string;
  readTimeMinutes: string;
  isPublished: boolean;
  isFeatured: boolean;
}

function slugify(title: string) {
  return title
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/(^-|-$)/g, "");
}

function categoryLabel(c: BlogCategory): string {
  return BLOG_CATEGORY_OPTIONS.find((o) => o.value === c)?.label ?? c;
}

const defaultForm = (): PostFormState => ({
  title: "",
  slug: "",
  excerpt: "",
  content: "",
  category: "aiWorkflows" as BlogCategory,
  authorName: "TechCrafter Editorial",
  imageUrl: "",
  tags: "",
  readTimeMinutes: "5",
  isPublished: false,
  isFeatured: false,
});

export function BlogPostsTab() {
  const { actor } = useActor(createActor);
  const qc = useQueryClient();

  const { data: posts = [], isLoading } = useQuery<BlogListItem[]>({
    queryKey: ["admin", "posts"],
    queryFn: async () => {
      if (!actor) return [];
      return actor.listPosts({});
    },
    enabled: !!actor,
  });

  const [showForm, setShowForm] = useState(false);
  const [editId, setEditId] = useState<string | null>(null);
  const [form, setForm] = useState<PostFormState>(defaultForm());
  const [deleteId, setDeleteId] = useState<string | null>(null);

  function parseTags(raw: string): string[] {
    return raw
      .split(",")
      .map((t) => t.trim())
      .filter(Boolean);
  }

  const createMutation = useMutation({
    mutationFn: async (f: PostFormState) => {
      if (!actor) throw new Error("Not connected");
      const result = await actor.createPost(
        f.title,
        f.slug,
        f.excerpt,
        f.content,
        f.category,
        f.authorName,
        f.imageUrl.trim() || null,
        parseTags(f.tags),
        BigInt(f.readTimeMinutes || "5"),
      );
      if (result.__kind__ === "err") throw new Error(result.err.__kind__);
      return result;
    },
    onSuccess: () => {
      toast.success("Post created");
      qc.invalidateQueries({ queryKey: ["admin", "posts"] });
      qc.invalidateQueries({ queryKey: ["posts"] });
      setShowForm(false);
      setForm(defaultForm());
    },
    onError: (e: Error) => toast.error(`Failed to create: ${e.message}`),
  });

  const updateMutation = useMutation({
    mutationFn: async ({ id, f }: { id: string; f: PostFormState }) => {
      if (!actor) throw new Error("Not connected");
      const result = await actor.updatePost(
        id,
        f.title,
        f.slug,
        f.excerpt,
        f.content,
        f.category,
        f.authorName,
        f.imageUrl.trim() || null,
        parseTags(f.tags),
        BigInt(f.readTimeMinutes || "5"),
        f.isPublished,
        f.isFeatured,
      );
      if (result.__kind__ === "err") throw new Error(result.err.__kind__);
      return result;
    },
    onSuccess: () => {
      toast.success("Post updated");
      qc.invalidateQueries({ queryKey: ["admin", "posts"] });
      qc.invalidateQueries({ queryKey: ["posts"] });
      setShowForm(false);
      setEditId(null);
      setForm(defaultForm());
    },
    onError: (e: Error) => toast.error(`Failed to update: ${e.message}`),
  });

  const deleteMutation = useMutation({
    mutationFn: async (id: string) => {
      if (!actor) throw new Error("Not connected");
      const result = await actor.deletePost(id);
      if (result.__kind__ === "err") throw new Error(result.err.__kind__);
    },
    onSuccess: () => {
      toast.success("Post deleted");
      qc.invalidateQueries({ queryKey: ["admin", "posts"] });
      qc.invalidateQueries({ queryKey: ["posts"] });
      setDeleteId(null);
    },
    onError: (e: Error) => toast.error(`Failed to delete: ${e.message}`),
  });

  async function openEdit(item: BlogListItem) {
    if (!actor) return;
    const full = await actor.getPost(item.id);
    if (!full) return;
    setEditId(full.id);
    setForm({
      title: full.title,
      slug: full.slug,
      excerpt: full.excerpt,
      content: full.content,
      category: full.category,
      authorName: full.authorName,
      imageUrl: full.imageUrl ?? "",
      tags: full.tags.join(", "),
      readTimeMinutes: full.readTimeMinutes.toString(),
      isPublished: full.isPublished,
      isFeatured: full.isFeatured,
    });
    setShowForm(true);
  }

  function openAdd() {
    setEditId(null);
    setForm(defaultForm());
    setShowForm(true);
  }

  function handleTitleChange(title: string) {
    setForm((f) => ({ ...f, title, slug: editId ? f.slug : slugify(title) }));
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
    <div data-ocid="admin.blog.panel">
      <div className="flex items-center justify-between mb-4">
        <p className="text-sm text-muted-foreground">
          {posts.length} post{posts.length !== 1 ? "s" : ""} total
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
          data-ocid="admin.blog.open_modal_button"
        >
          {showForm ? (
            <>
              <X className="w-4 h-4 mr-1" />
              Cancel
            </>
          ) : (
            <>
              <Plus className="w-4 h-4 mr-1" />
              Add New Post
            </>
          )}
        </Button>
      </div>

      {showForm && (
        <div
          className="bg-card border border-border rounded-xl p-6 mb-6 space-y-5"
          data-ocid="admin.blog.dialog"
        >
          <h2 className="font-display font-semibold text-lg text-foreground">
            {editId ? "Edit Blog Post" : "New Blog Post"}
          </h2>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div className="space-y-1.5">
              <Label htmlFor="p-title">Title</Label>
              <Input
                id="p-title"
                value={form.title}
                onChange={(e) => handleTitleChange(e.target.value)}
                placeholder="The Best GPUs for AI Training in 2026"
                data-ocid="admin.blog.input"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="p-slug">Slug</Label>
              <Input
                id="p-slug"
                value={form.slug}
                onChange={(e) =>
                  setForm((f) => ({ ...f, slug: e.target.value }))
                }
                placeholder="best-gpus-ai-training-2026"
                data-ocid="admin.blog.input"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div className="space-y-1.5">
              <Label htmlFor="p-category">Category</Label>
              <select
                id="p-category"
                value={form.category}
                onChange={(e) =>
                  setForm((f) => ({
                    ...f,
                    category: e.target.value as BlogCategory,
                  }))
                }
                className="w-full h-9 rounded-md border border-input bg-background px-3 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
                data-ocid="admin.blog.select"
              >
                {BLOG_CATEGORY_OPTIONS.map((o) => (
                  <option key={o.value} value={o.value}>
                    {o.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="p-author">Author Name</Label>
              <Input
                id="p-author"
                value={form.authorName}
                onChange={(e) =>
                  setForm((f) => ({ ...f, authorName: e.target.value }))
                }
                data-ocid="admin.blog.input"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="p-readtime">Read Time (minutes)</Label>
              <Input
                id="p-readtime"
                type="number"
                min={1}
                value={form.readTimeMinutes}
                onChange={(e) =>
                  setForm((f) => ({ ...f, readTimeMinutes: e.target.value }))
                }
                data-ocid="admin.blog.input"
              />
            </div>
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="p-imageurl">Image URL (optional)</Label>
            <Input
              id="p-imageurl"
              value={form.imageUrl}
              onChange={(e) =>
                setForm((f) => ({ ...f, imageUrl: e.target.value }))
              }
              placeholder="https://..."
              data-ocid="admin.blog.input"
            />
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="p-tags">Tags (comma-separated)</Label>
            <Input
              id="p-tags"
              value={form.tags}
              onChange={(e) => setForm((f) => ({ ...f, tags: e.target.value }))}
              placeholder="GPU, NVIDIA, AI Training"
              data-ocid="admin.blog.input"
            />
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="p-excerpt">Excerpt</Label>
            <Textarea
              id="p-excerpt"
              rows={2}
              value={form.excerpt}
              onChange={(e) =>
                setForm((f) => ({ ...f, excerpt: e.target.value }))
              }
              placeholder="A brief summary shown in listing pages..."
              data-ocid="admin.blog.textarea"
            />
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="p-content">Content</Label>
            <Textarea
              id="p-content"
              rows={12}
              value={form.content}
              onChange={(e) =>
                setForm((f) => ({ ...f, content: e.target.value }))
              }
              placeholder="Full article content in Markdown or plain text..."
              className="font-mono text-xs resize-y"
              data-ocid="admin.blog.editor"
            />
          </div>

          <div className="flex items-center gap-6">
            <div className="flex items-center gap-2">
              <Switch
                id="p-published"
                checked={form.isPublished}
                onCheckedChange={(v) =>
                  setForm((f) => ({ ...f, isPublished: v }))
                }
                data-ocid="admin.blog.switch"
              />
              <Label htmlFor="p-published">Published</Label>
            </div>
            <div className="flex items-center gap-2">
              <Switch
                id="p-featured"
                checked={form.isFeatured}
                onCheckedChange={(v) =>
                  setForm((f) => ({ ...f, isFeatured: v }))
                }
                data-ocid="admin.blog.switch"
              />
              <Label htmlFor="p-featured">Featured</Label>
            </div>
          </div>

          <div className="flex items-center gap-3 pt-2 border-t border-border">
            <Button
              onClick={handleSubmit}
              disabled={isSaving}
              data-ocid="admin.blog.submit_button"
            >
              {isSaving ? (
                <Loader2 className="w-4 h-4 animate-spin mr-1.5" />
              ) : null}
              {editId ? "Save Changes" : "Publish Post"}
            </Button>
            <Button
              variant="outline"
              onClick={() => {
                setShowForm(false);
                setEditId(null);
                setForm(defaultForm());
              }}
              data-ocid="admin.blog.cancel_button"
            >
              Cancel
            </Button>
          </div>
        </div>
      )}

      {/* Posts Table */}
      {isLoading ? (
        <div
          className="flex items-center gap-2 py-10 text-muted-foreground text-sm"
          data-ocid="admin.blog.loading_state"
        >
          <Loader2 className="w-4 h-4 animate-spin" /> Loading posts...
        </div>
      ) : posts.length === 0 ? (
        <div
          className="text-center py-16 text-muted-foreground"
          data-ocid="admin.blog.empty_state"
        >
          <p className="text-sm">No blog posts yet. Add the first one above.</p>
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
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Published
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground">
                  Featured
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground text-right">
                  Read Time
                </th>
                <th className="px-4 py-3 font-semibold text-muted-foreground text-right">
                  Actions
                </th>
              </tr>
            </thead>
            <tbody>
              {posts.map((p, idx) => (
                <tr
                  key={p.id}
                  className="border-t border-border hover:bg-muted/10 transition-colors"
                  data-ocid={`admin.blog.row.${idx + 1}`}
                >
                  <td className="px-4 py-3 font-medium text-foreground max-w-[220px] truncate">
                    {p.title}
                  </td>
                  <td className="px-4 py-3">
                    <Badge variant="outline" className="text-xs">
                      {categoryLabel(p.category)}
                    </Badge>
                  </td>
                  <td className="px-4 py-3">
                    <span
                      className={
                        p.isPublished ? "badge-success" : "badge-warning"
                      }
                    >
                      {p.isPublished ? "Live" : "Draft"}
                    </span>
                  </td>
                  <td className="px-4 py-3">
                    {p.isFeatured && (
                      <span className="badge-success">★ Featured</span>
                    )}
                  </td>
                  <td className="px-4 py-3 text-right font-mono text-muted-foreground">
                    {p.readTimeMinutes.toString()} min
                  </td>
                  <td className="px-4 py-3">
                    <div className="flex items-center justify-end gap-1">
                      <Button
                        variant="ghost"
                        size="icon"
                        onClick={() => openEdit(p)}
                        data-ocid={`admin.blog.edit_button.${idx + 1}`}
                      >
                        <Pencil className="w-3.5 h-3.5" />
                      </Button>
                      <Button
                        variant="ghost"
                        size="icon"
                        className="text-destructive"
                        onClick={() => setDeleteId(p.id)}
                        data-ocid={`admin.blog.delete_button.${idx + 1}`}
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
        <AlertDialogContent data-ocid="admin.blog.dialog">
          <AlertDialogHeader>
            <AlertDialogTitle>Delete this post?</AlertDialogTitle>
            <AlertDialogDescription>
              This action cannot be undone.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel data-ocid="admin.blog.cancel_button">
              Cancel
            </AlertDialogCancel>
            <AlertDialogAction
              className="bg-destructive text-destructive-foreground hover:bg-destructive/90"
              onClick={() => deleteId && deleteMutation.mutate(deleteId)}
              data-ocid="admin.blog.confirm_button"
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
