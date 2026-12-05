// BL-R3A0-MIGRATE MIG-4d part 3: NEW VAULT ON THE NEW ADDRESS, pure part (no browser APIs, tested with bun). Words, closed shapes, which view, which step. The secret key never passes through this file.
// Rule 52 tenth entry: a renewal that is stored but not sealed is HALF-FINISHED, not failed (view "resume", words "Finish making your vault"); the new vault is VERIFIED after it is stored (word not_verified).

export type RenewState = "no_key" | "no_vault" | "openable" | "needs_keys" | "renew";
export type RenewStatus = { state: RenewState; keysHere: number; wrappedHere: number; vaultVersion: number; needsKeys: number };
export type RenewRow = { at: string; served: string; oldEnd: string; newEnd: string; oldVersion: number; sealed: boolean };
export type RenewHistory = { pending: boolean; rows: RenewRow[] };
export type RenewView = "hidden" | "ready" | "needs_keys" | "renew" | "resume";

const STATES: RenewState[] = ["no_key", "no_vault", "openable", "needs_keys", "renew"];
const n = (x: unknown, min = 0): number => (typeof x === "number" && Number.isInteger(x) && x >= min && x < 1_000_000 ? x : -1);

/** The status door answer, closed shape; anything else = null (the screen then changes nothing). */
export function parseRenewStatus(j: unknown): RenewStatus | null {
  const o = j as Record<string, unknown> | null;
  if (!o || typeof o !== "object" || !STATES.includes(o.state as RenewState)) return null;
  const keysHere = n(o.keys_here), wrappedHere = n(o.wrapped_here), needsKeys = n(o.needs_keys, 1);
  const vaultVersion = o.vault_version === null || o.vault_version === undefined ? 0 : n(o.vault_version, 1);
  if (keysHere < 0 || wrappedHere < 0 || needsKeys < 0 || vaultVersion < 0) return null;
  return { state: o.state as RenewState, keysHere, wrappedHere, vaultVersion, needsKeys };
}

/** The history door answer, closed shape; a row that does not fit is dropped. */
export function parseHistory(j: unknown): RenewHistory | null {
  const o = j as Record<string, unknown> | null;
  if (!o || typeof o !== "object" || !Array.isArray(o.rows)) return null;
  const hex8 = (s: unknown) => typeof s === "string" && /^[0-9a-f]{8}$/.test(s);
  const rows: RenewRow[] = [];
  for (const r of (o.rows as Array<Record<string, unknown>>).slice(0, 20)) {
    if (!r || typeof r.at !== "string" || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$/.test(r.at) || typeof r.served !== "string" || !/^[a-z0-9.-]{1,253}$/.test(r.served) || !hex8(r.old_end) || !hex8(r.new_end) || n(r.old_version, 1) < 0) continue;
    rows.push({ at: r.at, served: r.served, oldEnd: r.old_end as string, newEnd: r.new_end as string, oldVersion: r.old_version as number, sealed: r.sealed === true });
  }
  return { pending: o.pending === true, rows };
}

/** Which card the Vault screen shows. Only "renew" and "needs_keys" take the place of the Open buttons; every other state leaves the existing screen exactly as it is. */
export function renewView(s: RenewStatus | null, h: RenewHistory | null, startedInThisTab: boolean): RenewView {
  if (!s) return "hidden";
  if (s.state === "needs_keys") return "needs_keys";
  if (s.state === "openable") return "ready";           // his word: the card is always seen; today it says the vault works here
  if (s.state !== "renew") return "hidden";
  return startedInThisTab || h?.pending === true ? "resume" : "renew";
}

/** The three steps, in plain words. Step 1 retires the old key, step 2 seals the new vault, step 3 saves it and checks it. */
export const STEPS = [
  "Touch your first key. This replaces the old key.",
  "Touch your second key. This seals the new vault.",
  "Saving the new vault and checking that this address opens it.",
] as const;
export type Progress = { renewed?: boolean; body?: unknown };
export function stepOf(p: Progress): 1 | 2 | 3 { return !p.renewed ? 1 : !p.body ? 2 : 3; }
export function stepText(p: Progress): string { const i = stepOf(p); return `Step ${i} of 3. ${STEPS[i - 1]}`; }

/** One line before the first touch: what changes and what is not carried over. */
export const REVIEW = "What changes: the old key is replaced, the old vault stays as a record and is not carried over, and a new vault is sealed for the 2 keys of this address.";
export const TITLE_NEW = "Make a new vault for this address";
export const TITLE_RESUME = "Finish making your vault";
export const WHY_NEW = "No key of this address can open the sealed vault. Your keys only work at the address where they were added, so a new vault is made here.";
export const WHY_RESUME = "The last change was not finished. A fresh key is made and sealed now. Nothing that works is lost.";
export const WHY_KEYS = "Add a second key at this address first. A new vault always needs 2 keys, so one lost key never locks you out.";
export const DONE_LINE = "Done. The new vault is sealed and checked: the keys of this address open it.";
export const READY_LINE = "The vault works at this address: both keys of this address open it. A new vault is made here only when no key of this address can open it, for example after the move to the new address.";
export const NO_HISTORY = "No vault renewal yet.";
/** Only these views take the place of the Open buttons; "ready" leaves them where they are. */
export function blocksOpen(v: RenewView): boolean { return v === "needs_keys" || v === "renew" || v === "resume"; }
export const ALERT_LINE = "This change is written in the audit ledger and marked high.";

export function buttonLabel(view: RenewView, failed: boolean, p: Progress): string {
  if (failed) return "Try again";
  if (view === "resume" || p.renewed) return TITLE_RESUME;
  return "Make the new vault";
}
export function nextVersion(s: RenewStatus): number { return s.vaultVersion + 1; }

/** Plain words for every closed word the renewal can answer (never the raw word on screen). */
export const RENEW_WORDS: Record<string, string> = {
  vault_openable_here: "A key of this address already opens the vault, so nothing was changed.",
  needs_two_keys: "Add a second key at this address first.",
  no_active_key: "There is no key to replace yet.",
  no_vault: "There is no sealed vault to replace.",
  same_key: "The new key was the same as the old one and was refused. Try again.",
  not_verified: "The new vault was saved, but this address could not open it yet. Try again.",
  cancelled: "The touch was cancelled. Try again.",
  no_fresh_touch: "That touch expired. Try again.",
};

/** One history line: date, the last 8 characters of the old and new key, and whether it was finished. */
export function historyLine(r: RenewRow): string {
  return `${r.at.slice(0, 10)} ${r.at.slice(11, 16)} UTC · key ending ${r.oldEnd} replaced by key ending ${r.newEnd}${r.sealed ? "" : " · not finished"}`;
}
