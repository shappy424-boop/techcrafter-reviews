/**
 * ProfileContext — single source of truth for the authenticated user's admin status.
 *
 * Architecture:
 * - Fetches admin status once here, at app root.
 * - All consumers call `useProfileContext()` — zero independent fetches.
 */
import { useActor } from "@caffeineai/core-infrastructure";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import {
  type ReactNode,
  createContext,
  useCallback,
  useContext,
  useMemo,
} from "react";
import { useAuth } from "../lib/auth";
import { createActor } from "../lib/backend";

// ── Types ────────────────────────────────────────────────────────────────────

export interface SafeUserProfile {
  principal: string;
  isAdmin: boolean;
}

export interface ProfileContextValue {
  /** The authenticated user's profile, or null if not authenticated or loading. */
  profile: SafeUserProfile | null;
  /** True while the first fetch is in flight. */
  isLoading: boolean;
  /** True while any fetch (initial or re-fetch after invalidation) is in flight. */
  isFetching: boolean;
  /** True once loading is done (regardless of result). */
  isReady: boolean;
  /** True if the last fetch attempt ended in an error. */
  isError: boolean;
  /** The error thrown by the last failed fetch, or null if no error. */
  error: Error | null;
  /** Call this after a role change to re-fetch from the backend. */
  invalidate: () => void;
  /** Awaitable version — resolves once the re-fetch completes. */
  refetch: () => Promise<void>;
  /** Synchronously update profile in the React Query cache. */
  setProfile: (profile: SafeUserProfile | null) => void;
}

// ── Context ──────────────────────────────────────────────────────────────────

const ProfileContext = createContext<ProfileContextValue | null>(null);

// ── Provider ─────────────────────────────────────────────────────────────────

export function ProfileProvider({ children }: { children: ReactNode }) {
  const { actor, isFetching: actorFetching } = useActor(createActor);
  const { isAuthenticated, principal } = useAuth();
  const queryClient = useQueryClient();

  const {
    data,
    isLoading,
    isFetching,
    isError,
    error,
    refetch: rawRefetch,
  } = useQuery<SafeUserProfile | null>({
    queryKey: ["myProfile"],
    queryFn: async () => {
      if (!actor) return null;
      try {
        const adminStatus = await actor.isAdmin();
        return {
          principal: principal?.toText() ?? "",
          isAdmin: adminStatus,
        };
      } catch (err) {
        const ts = new Date().toISOString();
        const msg = err instanceof Error ? err.message : String(err);
        console.error(`[ProfileContext ${ts}] isAdmin failed: ${msg}`, err);
        throw err;
      }
    },
    enabled: !!actor && !actorFetching && isAuthenticated,
    staleTime: 60_000,
    retry: 3,
    retryDelay: (attempt) => Math.min(1000 * 2 ** attempt, 10_000),
  });

  const invalidate = useCallback(() => {
    void queryClient.invalidateQueries({ queryKey: ["myProfile"] });
  }, [queryClient]);

  const refetch = useCallback(async () => {
    await rawRefetch();
  }, [rawRefetch]);

  const setProfile = useCallback(
    (profile: SafeUserProfile | null) => {
      queryClient.setQueryData<SafeUserProfile | null>(["myProfile"], profile);
    },
    [queryClient],
  );

  const value = useMemo<ProfileContextValue>(
    () => ({
      profile: data ?? null,
      isLoading,
      isFetching,
      isReady: !isLoading,
      isError,
      error: error as Error | null,
      invalidate,
      refetch,
      setProfile,
    }),
    [
      data,
      isLoading,
      isFetching,
      isError,
      error,
      invalidate,
      refetch,
      setProfile,
    ],
  );

  return (
    <ProfileContext.Provider value={value}>{children}</ProfileContext.Provider>
  );
}

// ── Hook ─────────────────────────────────────────────────────────────────────

/**
 * Returns the ProfileContext value. Must be called inside <ProfileProvider>.
 */
export function useProfileContext(): ProfileContextValue {
  const ctx = useContext(ProfileContext);
  if (!ctx) {
    throw new Error("useProfileContext must be used inside <ProfileProvider>");
  }
  return ctx;
}
