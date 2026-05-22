/**
 * useProfile — backward-compatible shim over ProfileContext.
 *
 * Returns `{ data: SafeUserProfile | null, isLoading: boolean }` from context.
 */
export type { SafeUserProfile } from "../contexts/ProfileContext";

import { useProfileContext } from "../contexts/ProfileContext";
import type { SafeUserProfile } from "../contexts/ProfileContext";

export function useProfile(): {
  data: SafeUserProfile | null;
  isLoading: boolean;
} {
  const { profile, isLoading } = useProfileContext();
  return { data: profile, isLoading };
}
