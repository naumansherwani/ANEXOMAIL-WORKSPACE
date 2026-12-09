/**
 * Business Max: NO Bun fallback (his order, 10 Dec 2026 01:15).
 *
 * rpcOrRest() falls back to the old REST (Bun) on 404, 501, 502, 503 and 0. For a Business Max company that
 * fallback is switched off: an endpoint without a Rust answer says plainly "not available yet" instead of
 * quietly running on Bun. Other plans keep the old behaviour untouched.
 *
 * Pure module: no imports, no network, no storage. AppShell sets the flag from the billed plan.
 */

let maxMode = false;

export const MAX_NO_FALLBACK_CODE = "max_no_fallback";

export function setMaxMode(on: boolean): void {
  maxMode = on === true;
}

export function isMaxMode(): boolean {
  return maxMode;
}

/** The statuses the old code treats as "Rust has no answer, use Bun". */
export const FALLBACKABLE_STATUSES: readonly number[] = [404, 501, 502, 503, 0];

/** True when an error of this status may fall back to REST (Bun). Always false in Max mode. */
export function mayFallBack(status: number): boolean {
  if (maxMode) return false;
  return FALLBACKABLE_STATUSES.includes(status);
}

/** Plain words for the screen when Max has no Rust answer yet. */
export const MAX_NOT_AVAILABLE_YET = "Not available yet on Business Max. It will appear here once its Rust service answers.";
