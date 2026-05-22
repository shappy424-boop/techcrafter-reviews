import { Link } from "@tanstack/react-router";
import type { ReactNode } from "react";
import Nav from "./Nav";

interface LayoutProps {
  children: ReactNode;
}

export default function Layout({ children }: LayoutProps) {
  const year = new Date().getFullYear();
  const hostname =
    typeof window !== "undefined" ? window.location.hostname : "";

  return (
    <div className="min-h-screen bg-background flex flex-col">
      <Nav />
      <main className="flex-1 flex flex-col">{children}</main>
      <footer className="bg-card border-t border-border">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="flex flex-col md:flex-row items-center md:items-start justify-between gap-6">
            {/* Brand */}
            <div className="flex flex-col items-center md:items-start gap-1.5">
              <span className="font-mono text-sm font-bold text-foreground">
                Tech<span className="text-primary">Crafter</span>
              </span>
              <p className="text-muted-foreground text-xs">
                Built for AI content creators
              </p>
            </div>

            {/* Nav links */}
            <nav
              className="flex items-center gap-5"
              aria-label="Footer navigation"
            >
              <Link
                to="/products"
                className="text-muted-foreground text-xs hover:text-foreground transition-colors"
              >
                Products
              </Link>
              <Link
                to="/blog"
                className="text-muted-foreground text-xs hover:text-foreground transition-colors"
              >
                Blog
              </Link>
              <Link
                to="/products/compare"
                className="text-muted-foreground text-xs hover:text-foreground transition-colors"
              >
                Compare
              </Link>
            </nav>
          </div>

          <div className="border-t border-border mt-6 pt-5 flex flex-col sm:flex-row items-center justify-between gap-2">
            <p className="text-muted-foreground text-xs">
              &copy; {year} TechCrafter Reviews. All rights reserved.
            </p>
            <p className="text-muted-foreground text-xs">
              Built with love using{" "}
              <a
                href={`https://caffeine.ai?utm_source=caffeine-footer&utm_medium=referral&utm_content=${encodeURIComponent(hostname)}`}
                target="_blank"
                rel="noopener noreferrer"
                className="text-primary underline underline-offset-2 hover:text-primary/80 transition-colors"
              >
                caffeine.ai
              </a>
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}
