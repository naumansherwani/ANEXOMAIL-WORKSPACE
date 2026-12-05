// BL-R3A0-MIGRATE MIG-4 (SIDE: ADMIN DESK (RESOLUTION HUB)), pure part of the key transfer screen (no browser APIs, tested with bun).
// The Chairman starts the transfer on the address he is signed in at (Security key vault, one fresh touch) and finishes it on the new Hub address.
// The secret of the one-time link lives only in the URL fragment, then in this tab's session store for at most ten minutes; it is never drawn on the screen and never sent anywhere but the enrol door.
import { hubHost, NEW_HOST } from "./desk_host_pure";

export const TRANSFER_MS = 10 * 60 * 1000;          // AD61: a grant lives ten minutes (NIST SP 800-63B-4 4.1.2.2)
export const STASH_KEY = "anexo.desk.keytransfer";  // sessionStorage: this tab only, gone when the tab closes

/** Where a key can move to from this page: the new Hub address, or nothing when the page already is on it. */
export function transferTarget(pageHost?: string | null): string | null { return hubHost(pageHost) === NEW_HOST ? null : NEW_HOST; }
/** True on the address where a transfer is finished. */
export function isFinishHost(pageHost?: string | null): boolean { return hubHost(pageHost) === NEW_HOST; }

/** The secret of a one-time link, from the URL fragment (#transfer=<64 hex>); anything else gives null. */
export function readSecret(hash?: string | null): string | null {
  const m = /^#transfer=([0-9a-f]{64})$/.exec(hash ?? "");
  return m ? m[1] : null;
}
/** The link as it may be drawn on a screen: the address is shown, the secret never. */
export function maskLink(link: string): string { const i = link.indexOf("#transfer="); return i < 0 ? "" : link.slice(0, i) + "#transfer=" + "•".repeat(24); }

type Store = { getItem(k: string): string | null; setItem(k: string, v: string): void; removeItem(k: string): void };
/** Keep the secret for this tab (survives the sign-in page change), with the time it arrived. */
export function stash(store: Store, secret: string, now: number): void { store.setItem(STASH_KEY, JSON.stringify({ s: secret, t: now })); }
/** The kept secret, or null when there is none, it is malformed or older than ten minutes (then it is removed). */
export function unstash(store: Store, now: number): string | null {
  let o: { s?: unknown; t?: unknown } | null = null;
  try { o = JSON.parse(store.getItem(STASH_KEY) ?? "null") as { s?: unknown; t?: unknown } | null; } catch { o = null; }
  const ok = !!o && typeof o.s === "string" && /^[0-9a-f]{64}$/.test(o.s) && typeof o.t === "number" && now - o.t >= 0 && now - o.t < TRANSFER_MS;
  if (!ok) { store.removeItem(STASH_KEY); return null; }
  return o!.s as string;
}
export function clearStash(store: Store): void { store.removeItem(STASH_KEY); }

/** Seconds left until a grant ends (never below zero); a bad date gives zero. */
export function leftSeconds(expiresAt: string | null | undefined, now: number): number { const t = Date.parse(expiresAt ?? ""); return Number.isFinite(t) ? Math.max(0, Math.ceil((t - now) / 1000)) : 0; }
export function mmss(s: number): string { const n = Math.max(0, Math.floor(s)); return Math.floor(n / 60) + ":" + String(n % 60).padStart(2, "0"); }

/** Plain words for every closed answer word of the four transfer doors (never the raw word on a screen). */
export const TRANSFER_WORDS: Record<string, string> = {
  ok: "Your change is saved.", no_change: "Nothing needed to change.", bad_input: "That did not look right. Try again.", not_chairman: "Only the Chairman can do this.",
  vault_closed: "The Security Vault is locked. Unlock it and try again.", no_fresh_touch: "That touch expired. Touch your security key again.", unknown_host: "This address is not a Hub address.",
  same_host: "Your security key already works at this address.", already_open: "A transfer is already started. Cancel it first to start a new one.", rate_limited: "Too many tries. Wait ten minutes.",
  wrong_host: "This link belongs to another address. Nothing was changed.", no_grant: "This link has ended or was already used. Nothing was changed.", expired: "This link has ended or was already used. Nothing was changed.",
  bad_challenge: "That touch expired. Try again.", duplicate: "This security key is already added here.", too_many: "Too many keys are registered.", nothing_open: "No transfer is open.",
  cancelled: "Cancelled on the key.", pk_bad_key: "This key could not be read.", pk_top_origin: "This page was opened inside another page. Open the link directly.", data_unavailable: "Data unavailable.", refused: "Refused.",
};
export function transferSay(word: string): string { return TRANSFER_WORDS[word] ?? "Refused."; }
/** The words that mean the link can never work again: the kept secret is dropped. */
export function linkIsDead(word: string): boolean { return word === "no_grant" || word === "expired" || word === "wrong_host"; }

export type TransferStatus = { served: string; open: boolean; to: string | null; expiresAt: string | null; keysHere: number; keysElsewhere: number };
/** The status door answer in a closed shape; anything else gives null (the row then stays hidden: fail closed). */
export function parseStatus(j: unknown): TransferStatus | null {
  const o = j as Record<string, unknown> | null;
  if (!o || typeof o !== "object" || typeof o.served !== "string" || typeof o.open !== "boolean") return null;
  const n = (v: unknown) => (typeof v === "number" && Number.isInteger(v) && v >= 0 ? v : 0);
  return { served: o.served, open: o.open, to: typeof o.to === "string" ? o.to : null, expiresAt: typeof o.expires_at === "string" ? o.expires_at : null, keysHere: n(o.keys_here), keysElsewhere: n(o.keys_elsewhere) };
}
