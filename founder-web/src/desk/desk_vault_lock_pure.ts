// SV-3 Security Vault lock: the pure parts (no kernel, no network), tested in desk_vault_lock_pure.test.ts.
export type LockStatus = { kind: "hidden" } | { kind: "error" } | { kind: "ok"; open: boolean; secondsLeft: number; keys: number; needsKeys: number; pqKey: boolean; dbsc: boolean; dbscRequired: boolean; keepOpen: boolean };
export const LOCK_WORDS: Record<string, string> = {
  not_owner: "This folder is not available.", no_session: "Sign in again.", rate_limited: "Too many tries. Wait ten minutes.", needs_two_keys: "Two passkeys are needed first (add the second one under Security Health).",
  needs_dbsc: "This session is not device-bound (DBSC). Sign in again from this browser, then retry.",
  needs_pq_key: "Set up the post-quantum key first.", bad_pq: "The post-quantum check failed. Touch the same key you used for the set-up.", no_fresh_touch: "The touch expired. Try again.", bad_input: "Refused.", cancelled: "Cancelled.",
  bad_challenge: "The challenge expired. Try again.", no_credential: "That key is not registered.", counter_back: "Refused: this key looks cloned.", prf_missing: "This key cannot do PRF.", refused: "Refused.",
};
export function lockSay(word: string): string { return LOCK_WORDS[word] ?? "Refused."; }
/** The seconds the screen may show: never more than 43200 (12 hours, the keep-open cap; a normal unlock is 300), never negative, whatever the server sent. */
export function clampLeft(n: unknown, max = 300): number { const v = Number(n); return Number.isFinite(v) ? Math.max(0, Math.min(max, Math.floor(v))) : 0; }
export function parseStatus(status: number, j: Record<string, unknown>): LockStatus {
  if (status === 404) return { kind: "hidden" };
  if (status !== 200 || j.owner !== true) return { kind: "error" };
  return { kind: "ok", open: j.open === true, secondsLeft: j.open === true ? clampLeft(j.seconds_left, j.keep_open === true ? 43200 : 300) : 0, keys: Number(j.keys) || 0, needsKeys: Number(j.needs_keys) || 2, pqKey: j.pq_key === true, dbsc: j.dbsc === true, dbscRequired: j.dbsc_required === true, keepOpen: j.keep_open === true };
}
export function mmss(n: number): string { const s = Math.max(0, Math.floor(n)); return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; }
/** Which passkey to touch: the first one that can do PRF (the post-quantum key is derived from it). */
export function pickKey<T extends { prf: boolean }>(keys: T[]): T | null { return keys.find((k) => k.prf) ?? null; }
