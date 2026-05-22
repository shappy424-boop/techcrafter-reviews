import { useInternetIdentity } from "@caffeineai/core-infrastructure";
import type { Principal } from "@icp-sdk/core/principal";

export interface AuthState {
  identity: ReturnType<typeof useInternetIdentity>["identity"];
  isAuthenticated: boolean;
  isInitializing: boolean;
  login: () => void;
  logout: () => void;
  principal: Principal | undefined;
}

export function useAuth(): AuthState {
  const { identity, isAuthenticated, isInitializing, login, clear } =
    useInternetIdentity();

  const principal = identity?.getPrincipal();

  return {
    identity,
    isAuthenticated,
    isInitializing,
    login,
    logout: clear,
    principal,
  };
}
