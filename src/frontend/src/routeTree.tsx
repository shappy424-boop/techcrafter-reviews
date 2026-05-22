import { Outlet, createRootRoute, createRoute } from "@tanstack/react-router";
import { Suspense, lazy } from "react";
import Layout from "./components/Layout";
import LoadingSpinner from "./components/ui/LoadingSpinner";

// Lazy page imports
const HomePage = lazy(() => import("./pages/HomePage"));
const ProductsPage = lazy(() => import("./pages/ProductsPage"));
const ProductDetailPage = lazy(() => import("./pages/ProductDetailPage"));
const ComparePage = lazy(() => import("./pages/ComparePage"));
const BlogPage = lazy(() => import("./pages/BlogPage"));
const BlogPostPage = lazy(() => import("./pages/BlogPostPage"));
const AdminPage = lazy(() => import("./pages/AdminPage"));
const LoginPage = lazy(() => import("./pages/LoginPage"));

function PageWrapper({ children }: { children: React.ReactNode }) {
  return <Suspense fallback={<LoadingSpinner fullPage />}>{children}</Suspense>;
}

// Root route with Layout
const rootRoute = createRootRoute({
  component: () => (
    <Layout>
      <Outlet />
    </Layout>
  ),
});

const homeRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/",
  component: () => (
    <PageWrapper>
      <HomePage />
    </PageWrapper>
  ),
});

const productsRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/products",
  component: () => (
    <PageWrapper>
      <ProductsPage />
    </PageWrapper>
  ),
});

const productDetailRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/products/$slug",
  component: () => (
    <PageWrapper>
      <ProductDetailPage />
    </PageWrapper>
  ),
});

const compareRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/products/compare",
  component: () => (
    <PageWrapper>
      <ComparePage />
    </PageWrapper>
  ),
});

const blogRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/blog",
  component: () => (
    <PageWrapper>
      <BlogPage />
    </PageWrapper>
  ),
});

const blogPostRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/blog/$slug",
  component: () => (
    <PageWrapper>
      <BlogPostPage />
    </PageWrapper>
  ),
});

const loginRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/login",
  component: () => (
    <PageWrapper>
      <LoginPage />
    </PageWrapper>
  ),
});

const adminRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: "/admin",
  component: () => (
    <PageWrapper>
      <AdminPage />
    </PageWrapper>
  ),
});

export const routeTree = rootRoute.addChildren([
  homeRoute,
  compareRoute,
  productDetailRoute,
  productsRoute,
  blogPostRoute,
  blogRoute,
  loginRoute,
  adminRoute,
]);
