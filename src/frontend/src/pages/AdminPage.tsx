import { Shield } from "lucide-react";
import AdminGuard from "../components/AdminGuard";
import { BlogPostsTab } from "../components/admin/BlogPostsTab";
import { ReviewsTab } from "../components/admin/ReviewsTab";
import {
  Tabs,
  TabsContent,
  TabsList,
  TabsTrigger,
} from "../components/ui/tabs";

function AdminDashboard() {
  return (
    <div
      className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-10"
      data-ocid="admin.page"
    >
      <div className="flex items-center gap-3 mb-8">
        <div className="w-10 h-10 rounded-xl bg-primary/10 border border-primary/20 flex items-center justify-center">
          <Shield className="w-5 h-5 text-primary" />
        </div>
        <div>
          <h1 className="font-display font-bold text-2xl text-foreground">
            Admin Dashboard
          </h1>
          <p className="text-muted-foreground text-sm">
            Manage TechCrafter reviews, blog posts, and site content
          </p>
        </div>
      </div>

      <Tabs defaultValue="reviews" data-ocid="admin.tabs">
        <TabsList className="mb-6">
          <TabsTrigger value="reviews" data-ocid="admin.reviews.tab">
            Product Reviews
          </TabsTrigger>
          <TabsTrigger value="blog" data-ocid="admin.blog.tab">
            Blog Posts
          </TabsTrigger>
        </TabsList>

        <TabsContent value="reviews" data-ocid="admin.reviews.section">
          <ReviewsTab />
        </TabsContent>

        <TabsContent value="blog" data-ocid="admin.blog.section">
          <BlogPostsTab />
        </TabsContent>
      </Tabs>
    </div>
  );
}

export default function AdminPage() {
  return (
    <AdminGuard>
      <AdminDashboard />
    </AdminGuard>
  );
}
