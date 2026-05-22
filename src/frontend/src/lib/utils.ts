import type { ClassValue } from "clsx";
import { clsx } from "clsx";
import { twMerge } from "tailwind-merge";
import type { Error_ } from "../backend.d";

export function cn(...inputs: ClassValue[]): string {
  return twMerge(clsx(inputs));
}

/**
 * Convert an Error_ discriminated union to a human-readable string.
 * If the variant is "other", returns its embedded message; otherwise
 * returns the __kind__ string as-is so callers get a predictable value.
 */
export function getErrorMessage(err: Error_): string {
  if (err.__kind__ === "other") return err.other;
  return err.__kind__;
}

/**
 * DECIMAL UNIT CONVENTIONS — read before touching any financial math:
 *
 * ┌─────────────────────────────────────────────────────────────────────────┐
 * │  On-chain ckUSDC  │  Uses 6 decimal places (e6s)                       │
 * │                   │  1 ckUSDC = 1_000_000 e6s                           │
 * │                   │  Ledger fee = 10_000 e6s (0.01 ckUSDC)             │
 * ├─────────────────────────────────────────────────────────────────────────┤
 * │  Internal USD     │  Uses 8 decimal places (e8s) — same as ICP        │
 * │  (backend state)  │  1 USD = 100_000_000 e8s                            │
 * │                   │  Conversion from chain: e6s × 100 = e8s            │
 * ├─────────────────────────────────────────────────────────────────────────┤
 * │  ICP (on-chain)   │  Uses 8 decimal places (e8s)                       │
 * │                   │  1 ICP = 100_000_000 e8s                            │
 * └─────────────────────────────────────────────────────────────────────────┘
 *
 * All values flowing through this frontend use the INTERNAL e8s unit
 * (100_000_000 per USD).  Never pass raw ckUSDC e6s amounts to UI helpers.
 */

/**
 * Internal USD unit: 1 USD = 100_000_000 e8s.
 * The backend stores all USD balances in this unit, regardless of the fact
 * that on-chain ckUSDC uses 6 decimal places (e6s).  On deposit the backend
 * multiplies e6s by 100 to arrive at this 8-decimal representation.
 */
const CKUSDC_DECIMALS = 100_000_000; // 1e8 — internal USD unit

/**
 * ICP on-chain unit: 1 ICP = 100_000_000 e8s (same scale as internal USD).
 * Used only for ICP balance display and withdrawal calculations.
 */
const ICP_DECIMALS = 100_000_000; // 1e8

/**
 * Format an internal e8s amount (1e8 = $1.00) as a USD currency string.
 * Input must be in internal e8s units — NOT raw ckUSDC e6s.
 *
 * @example formatUSD(100_000_000n) → "$1.00"
 * @example formatUSD(50_000_000n)  → "$0.50"
 */
export function formatUSD(e8s: bigint): string {
  const dollars = Number(e8s) / CKUSDC_DECIMALS;
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  }).format(dollars);
}

/**
 * Convert an internal e8s amount (1e8 = $1.00) to a plain JavaScript number.
 * Input must be in internal e8s units — NOT raw ckUSDC e6s.
 *
 * @example e8sToUSD(100_000_000n) → 1.0
 */
export function e8sToUSD(e8s: bigint): number {
  return Number(e8s) / CKUSDC_DECIMALS;
}

/**
 * Format an ICP e8s amount (1e8 = 1 ICP) as a string with an "ICP" suffix.
 * ICP and internal USD happen to share the same 1e8 base unit, but this
 * helper is only for ICP balances — never pass USD e8s here.
 *
 * @example e8sToICP(100_000_000n) → "1.00000000 ICP"
 */
export function e8sToICP(e8s: bigint): string {
  const icp = Number(e8s) / ICP_DECIMALS;
  return `${icp.toFixed(8)} ICP`;
}

/**
 * Convert a USD dollar amount (plain number) to internal e8s units (1e8 per USD).
 * The result is what the backend expects for all USD balance fields.
 *
 * @example usdToE8s(1.00) → 100_000_000n
 * @example usdToE8s(0.50) → 50_000_000n
 */
export function usdToE8s(usd: number): bigint {
  return BigInt(Math.round(usd * CKUSDC_DECIMALS));
}

/** Format view count as compact string */
export function formatViews(n: bigint | number): string {
  const num = typeof n === "bigint" ? Number(n) : n;
  if (num >= 1_000_000) {
    return `${(num / 1_000_000).toFixed(1)}M`;
  }
  if (num >= 1_000) {
    return new Intl.NumberFormat("en-US").format(num);
  }
  return String(num);
}

/** Calculate remaining payable views: floor(escrowE8s * 1000 / cpmE8s) */
export function remainingPayableViews(
  escrowE8s: bigint,
  cpmE8s: bigint,
): bigint {
  if (cpmE8s === 0n) return 0n;
  return (escrowE8s * 1000n) / cpmE8s;
}

export function formatTimestamp(ts: bigint): string {
  const ms = Number(ts / 1_000_000n);
  return new Intl.DateTimeFormat("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
  }).format(new Date(ms));
}

export function truncatePrincipal(p: string): string {
  if (p.length <= 14) return p;
  return `${p.slice(0, 7)}...${p.slice(-4)}`;
}

/**
 * Safely convert any Principal-like object to a plain string.
 * Handles Principal objects ({_arr, _isPrincipal}), plain strings,
 * null, and undefined without throwing.
 */
export function principalToString(p: unknown): string {
  if (!p) return "";
  if (typeof p === "string") return p;
  if (typeof p === "object" && p !== null) {
    if (
      "toText" in p &&
      typeof (p as { toText: unknown }).toText === "function"
    ) {
      return (p as { toText(): string }).toText();
    }
    if (
      "toString" in p &&
      typeof (p as { toString: unknown }).toString === "function"
    ) {
      return (p as { toString(): string }).toString();
    }
  }
  return String(p);
}
