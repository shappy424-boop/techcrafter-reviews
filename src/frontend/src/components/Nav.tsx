import { Link, useLocation } from "@tanstack/react-router";
import {
  BookOpen,
  ChevronDown,
  Cpu,
  Home,
  LayoutGrid,
  LogIn,
  LogOut,
  Menu,
  Scale,
  Shield,
  X,
} from "lucide-react";
import { useState } from "react";
import { useProfileContext } from "../contexts/ProfileContext";
import { useAuth } from "../lib/auth";
import { cn } from "../lib/utils";
import { Button } from "./ui/button";

function CircuitIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 20 20"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      aria-hidden="true"
    >
      <rect
        x="7"
        y="7"
        width="6"
        height="6"
        rx="1"
        stroke="currentColor"
        strokeWidth="1.5"
      />
      <line
        x1="10"
        y1="2"
        x2="10"
        y2="7"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <line
        x1="10"
        y1="13"
        x2="10"
        y2="18"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <line
        x1="2"
        y1="10"
        x2="7"
        y2="10"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <line
        x1="13"
        y1="10"
        x2="18"
        y2="10"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <circle cx="10" cy="2" r="1" fill="currentColor" />
      <circle cx="10" cy="18" r="1" fill="currentColor" />
      <circle cx="2" cy="10" r="1" fill="currentColor" />
      <circle cx="18" cy="10" r="1" fill="currentColor" />
    </svg>
  );
}

export default function Nav() {
  const [mobileOpen, setMobileOpen] = useState(false);
  const [productsOpen, setProductsOpen] = useState(false);
  const { isAuthenticated, login, logout, isInitializing } = useAuth();
  const { profile, isFetching: profileFetching } = useProfileContext();
  const location = useLocation();

  const showAdminLink = !profileFetching && profile?.isAdmin === true;

  const isActive = (path: string) =>
    path === "/"
      ? location.pathname === "/"
      : location.pathname.startsWith(path);

  return (
    <header className="bg-card border-b border-border shadow-xs sticky top-0 z-50 backdrop-blur-sm">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16">
          {/* Logo */}
          <Link
            to="/"
            className="flex items-center gap-2 text-foreground hover:text-primary transition-colors duration-200"
            data-ocid="nav.home.link"
          >
            <CircuitIcon className="w-5 h-5 text-primary" />
            <span className="font-mono font-bold text-lg tracking-tight">
              Tech<span className="text-primary">Crafter</span>
            </span>
          </Link>

          {/* Desktop Nav */}
          <nav
            className="hidden md:flex items-center gap-0.5"
            aria-label="Main navigation"
          >
            <Link
              to="/"
              className={cn(
                "flex items-center gap-1.5 px-3 py-2 rounded-md text-sm font-medium transition-colors duration-200",
                isActive("/")
                  ? "bg-primary/10 text-primary"
                  : "text-muted-foreground hover:text-foreground hover:bg-muted",
              )}
              data-ocid="nav.home.desktop.link"
            >
              <Home className="w-4 h-4" />
              Home
            </Link>

            {/* Products dropdown */}
            <div
              className="relative"
              onMouseEnter={() => setProductsOpen(true)}
              onMouseLeave={() => setProductsOpen(false)}
            >
              <Link
                to="/products"
                className={cn(
                  "flex items-center gap-1.5 px-3 py-2 rounded-md text-sm font-medium transition-colors duration-200",
                  isActive("/products")
                    ? "bg-primary/10 text-primary"
                    : "text-muted-foreground hover:text-foreground hover:bg-muted",
                )}
                data-ocid="nav.products.desktop.link"
              >
                <LayoutGrid className="w-4 h-4" />
                Products
                <ChevronDown
                  className={cn(
                    "w-3.5 h-3.5 transition-transform duration-200",
                    productsOpen ? "rotate-180" : "",
                  )}
                />
              </Link>

              {productsOpen && (
                <div
                  className="absolute top-full left-0 mt-1 w-44 bg-card border border-border rounded-lg shadow-lg overflow-hidden"
                  data-ocid="nav.products.dropdown"
                >
                  <Link
                    to="/products"
                    search={{ category: "laptop" }}
                    className="flex items-center gap-2.5 px-4 py-2.5 text-sm text-muted-foreground hover:text-foreground hover:bg-muted transition-colors"
                    data-ocid="nav.products.laptops.link"
                  >
                    <Cpu className="w-4 h-4 text-primary" />
                    Laptops
                  </Link>
                  <Link
                    to="/products"
                    search={{ category: "gpu" }}
                    className="flex items-center gap-2.5 px-4 py-2.5 text-sm text-muted-foreground hover:text-foreground hover:bg-muted transition-colors"
                    data-ocid="nav.products.gpus.link"
                  >
                    <Cpu className="w-4 h-4 text-primary" />
                    GPUs
                  </Link>
                  <div className="border-t border-border" />
                  <Link
                    to="/products/compare"
                    className="flex items-center gap-2.5 px-4 py-2.5 text-sm text-muted-foreground hover:text-foreground hover:bg-muted transition-colors"
                    data-ocid="nav.products.compare.link"
                  >
                    <Scale className="w-4 h-4" />
                    Compare
                  </Link>
                </div>
              )}
            </div>

            <Link
              to="/blog"
              className={cn(
                "flex items-center gap-1.5 px-3 py-2 rounded-md text-sm font-medium transition-colors duration-200",
                isActive("/blog")
                  ? "bg-primary/10 text-primary"
                  : "text-muted-foreground hover:text-foreground hover:bg-muted",
              )}
              data-ocid="nav.blog.desktop.link"
            >
              <BookOpen className="w-4 h-4" />
              Blog
            </Link>

            <Link
              to="/products/compare"
              className={cn(
                "flex items-center gap-1.5 px-3 py-2 rounded-md text-sm font-medium transition-colors duration-200",
                location.pathname === "/products/compare"
                  ? "bg-primary/10 text-primary"
                  : "text-muted-foreground hover:text-foreground hover:bg-muted",
              )}
              data-ocid="nav.compare.desktop.link"
            >
              <Scale className="w-4 h-4" />
              Compare
            </Link>

            {showAdminLink && (
              <Link
                to="/admin"
                className={cn(
                  "flex items-center gap-1.5 px-3 py-2 rounded-md text-sm font-medium transition-colors duration-200",
                  isActive("/admin")
                    ? "bg-primary/10 text-primary"
                    : "text-muted-foreground hover:text-foreground hover:bg-muted",
                )}
                data-ocid="nav.admin.link"
              >
                <Shield className="w-4 h-4" />
                <span className="inline-flex items-center gap-1">
                  Admin
                  <span className="text-[10px] bg-primary/20 text-primary px-1 py-0 rounded font-bold leading-4">
                    A
                  </span>
                </span>
              </Link>
            )}
          </nav>

          {/* Right side */}
          <div className="flex items-center gap-2">
            {isInitializing ? (
              <div className="w-8 h-8 rounded-full bg-muted animate-pulse" />
            ) : isAuthenticated ? (
              <Button
                variant="ghost"
                size="sm"
                onClick={logout}
                className="hidden sm:flex text-muted-foreground hover:text-foreground items-center gap-1.5"
                data-ocid="nav.logout.button"
                aria-label="Sign out"
              >
                <LogOut className="w-4 h-4" />
                Sign Out
              </Button>
            ) : (
              <Button
                size="sm"
                onClick={login}
                className="hidden sm:flex font-semibold items-center gap-1.5"
                data-ocid="nav.login.button"
              >
                <LogIn className="w-4 h-4" />
                Sign In
              </Button>
            )}

            {/* Mobile menu toggle */}
            <button
              type="button"
              className="md:hidden p-2 rounded-md text-muted-foreground hover:text-foreground hover:bg-muted transition-colors"
              onClick={() => setMobileOpen(!mobileOpen)}
              aria-label="Toggle menu"
              data-ocid="nav.mobile_menu.toggle"
            >
              {mobileOpen ? (
                <X className="w-5 h-5" />
              ) : (
                <Menu className="w-5 h-5" />
              )}
            </button>
          </div>
        </div>
      </div>

      {/* Mobile menu */}
      {mobileOpen && (
        <div className="md:hidden border-t border-border bg-card px-4 py-3 space-y-1">
          {[
            { to: "/", label: "Home", icon: Home },
            { to: "/products", label: "Products", icon: LayoutGrid },
            { to: "/blog", label: "Blog", icon: BookOpen },
            { to: "/products/compare", label: "Compare", icon: Scale },
          ].map(({ to, label, icon: Icon }) => (
            <Link
              key={to}
              to={to}
              className={cn(
                "flex items-center gap-2 px-3 py-2.5 rounded-md text-sm font-medium transition-colors",
                isActive(to) && to !== "/" && location.pathname !== "/"
                  ? "bg-primary/10 text-primary"
                  : to === "/" && location.pathname === "/"
                    ? "bg-primary/10 text-primary"
                    : "text-muted-foreground hover:text-foreground hover:bg-muted",
              )}
              onClick={() => setMobileOpen(false)}
              data-ocid={`nav.mobile.${label.toLowerCase()}.link`}
            >
              <Icon className="w-4 h-4" />
              {label}
            </Link>
          ))}

          {/* Mobile sub-links for products */}
          <div className="pl-7 space-y-1">
            <Link
              to="/products"
              search={{ category: "laptop" }}
              className="flex items-center gap-2 px-3 py-2 rounded-md text-xs text-muted-foreground hover:text-foreground hover:bg-muted transition-colors"
              onClick={() => setMobileOpen(false)}
              data-ocid="nav.mobile.laptops.link"
            >
              <Cpu className="w-3.5 h-3.5" /> Laptops
            </Link>
            <Link
              to="/products"
              search={{ category: "gpu" }}
              className="flex items-center gap-2 px-3 py-2 rounded-md text-xs text-muted-foreground hover:text-foreground hover:bg-muted transition-colors"
              onClick={() => setMobileOpen(false)}
              data-ocid="nav.mobile.gpus.link"
            >
              <Cpu className="w-3.5 h-3.5" /> GPUs
            </Link>
          </div>

          {showAdminLink && (
            <Link
              to="/admin"
              className={cn(
                "flex items-center gap-2 px-3 py-2.5 rounded-md text-sm font-medium transition-colors",
                isActive("/admin")
                  ? "bg-primary/10 text-primary"
                  : "text-muted-foreground hover:text-foreground hover:bg-muted",
              )}
              onClick={() => setMobileOpen(false)}
              data-ocid="nav.mobile.admin.link"
            >
              <Shield className="w-4 h-4" />
              Admin
            </Link>
          )}

          {isAuthenticated ? (
            <button
              type="button"
              onClick={() => {
                logout();
                setMobileOpen(false);
              }}
              className="flex items-center gap-2 px-3 py-2.5 rounded-md text-sm font-medium text-muted-foreground hover:text-foreground hover:bg-muted w-full transition-colors"
              data-ocid="nav.mobile.logout.button"
            >
              <LogOut className="w-4 h-4" />
              Sign Out
            </button>
          ) : (
            <button
              type="button"
              onClick={() => {
                login();
                setMobileOpen(false);
              }}
              className="flex items-center gap-2 px-3 py-2.5 rounded-md text-sm font-semibold text-primary hover:bg-primary/10 w-full transition-colors"
              data-ocid="nav.mobile.login.button"
            >
              <LogIn className="w-4 h-4" />
              Sign In with Internet Identity
            </button>
          )}
        </div>
      )}
    </header>
  );
}
