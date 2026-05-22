import { useNavigate } from "@tanstack/react-router";
import type { ReactNode } from "react";
import { useEffect } from "react";
import { useProfileContext } from "../contexts/ProfileContext";
import { useAuth } from "../lib/auth";
import LoadingSpinner from "./ui/LoadingSpinner";

interface AdminGuardProps {
  children: ReactNode;
}

export default function AdminGuard({ children }: AdminGuardProps) {
  const { isAuthenticated, isInitializing } = useAuth();
  const { profile, isLoading, isFetching } = useProfileContext();
  const navigate = useNavigate();

  // Redirect to login if not authenticated
  useEffect(() => {
    if (!isInitializing && !isAuthenticated) {
      void navigate({ to: "/login" });
    }
  }, [isInitializing, isAuthenticated, navigate]);

  if (isInitializing || isLoading || (isFetching && !profile)) {
    return <LoadingSpinner fullPage />;
  }

  if (!isAuthenticated) {
    return null; // redirect effect will fire
  }

  if (!profile?.isAdmin) {
    return (
      <div className="flex flex-col items-center justify-center min-h-[60vh] px-6 text-center">
        <div className="w-16 h-16 rounded-2xl bg-destructive/10 border border-destructive/20 flex items-center justify-center mb-4">
          <span className="text-2xl">&#128274;</span>
        </div>
        <h1 className="font-display font-bold text-2xl text-foreground mb-2">
          Access Denied
        </h1>
        <p className="text-muted-foreground text-sm max-w-sm">
          This page is restricted to TechCrafter administrators. If you believe
          this is an error, contact the site owner.
        </p>
      </div>
    );
  }

  return <>{children}</>;
}
