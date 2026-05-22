import { Navigate } from "@tanstack/react-router";
import type { ReactNode } from "react";
import { useAuth } from "../lib/auth";
import LoadingSpinner from "./ui/LoadingSpinner";

interface OnboardingGuardProps {
  children: ReactNode;
  feature?: string;
}

/**
 * Simple auth guard. Redirects unauthenticated users to /login.
 * Kept as OnboardingGuard for API compatibility.
 */
export default function OnboardingGuard({ children }: OnboardingGuardProps) {
  const { isAuthenticated, isInitializing } = useAuth();

  if (isInitializing) {
    return <LoadingSpinner fullPage />;
  }

  if (!isAuthenticated) {
    return <Navigate to="/login" />;
  }

  return <>{children}</>;
}
