// B12 SEALED VAULT, pure part (no browser APIs here, tested with bun): words, salts, base64url, step list. The secret key never passes through this file.
export const LOCAL = "security";
export const USER_ID = "security <security@anexomail.com>";
export { HUB_HOST as RP_ID } from "./desk_host_pure";   // MIG-1: passkey RP ID = the Hub host of this page
/** The PRF input of one passkey: SHA-256("anexo-vault-prf-v1|" + credential id hex). Not secret; known BEFORE the touch, so one tap gives both the touch and the PRF output. */
export const SALT_LABEL = "anexo-vault-prf-v1|";
export const AUTO_LOCK_MS = 5 * 60 * 1000;

export function toHex(b: Uint8Array): string { return Array.from(b, (x) => x.toString(16).padStart(2, "0")).join(""); }
export function fromHex(s: string): Uint8Array<ArrayBuffer> { if (!/^([0-9a-f]{2})*$/.test(s)) throw new Error("bad_hex"); const o = new Uint8Array(new ArrayBuffer(s.length / 2)); for (let i = 0; i < o.length; i++) o[i] = parseInt(s.slice(i * 2, i * 2 + 2), 16); return o; }
export function b64u(b: ArrayBuffer | Uint8Array): string { const u = b instanceof Uint8Array ? b : new Uint8Array(b); let s = ""; for (const x of u) s += String.fromCharCode(x); return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""); }
export function unb64u(s: string): Uint8Array { const t = s.replace(/-/g, "+").replace(/_/g, "/"); const p = atob(t + "=".repeat((4 - (t.length % 4)) % 4)); return Uint8Array.from(p, (c) => c.charCodeAt(0)); }
export async function saltFor(credHex: string): Promise<string> { return toHex(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(SALT_LABEL + credHex)))); }

export type Pk = { cred: string; prf: boolean; label: string };
export type VaultState = { state: "none" | "active"; version?: number; passkeys?: number };
export type Step = "passkeys" | "make" | "seal" | "done";
/** What the screen must do next, from the server state alone. */
export function nextStep(passkeys: Pk[], vault: VaultState): Step {
  if (vault.state === "active") return "done";
  return passkeys.filter((p) => p.prf).length < 2 ? "passkeys" : "make";
}
export function parseState(text: unknown): { passkeys: Pk[]; vault: VaultState } | null {
  const o = text as { vault?: VaultState; passkeys?: unknown };
  if (!o || typeof o !== "object" || !o.vault || !Array.isArray(o.passkeys)) return null;
  const pk = (o.passkeys as Array<Record<string, unknown>>).filter((p) => typeof p.cred === "string" && /^[0-9a-f]+$/.test(p.cred as string)).map((p) => ({ cred: p.cred as string, prf: p.prf === true, label: String(p.label ?? "").slice(0, 60) }));
  return { passkeys: pk, vault: o.vault };
}
/** Plain words for every closed answer word of the doors (never the raw word on screen). */
export const WORDS: Record<string, string> = {
  ok: "Done.", bad_challenge: "That touch expired. Try again.", no_fresh_touch: "That touch expired. Touch the key again.", counter_back: "This key looks cloned and was refused.", no_credential: "This key is not registered.",
  duplicate: "This key is already registered.", too_many: "Too many keys are registered.", not_owner: "Only the Chairman can do this.", rate_limited: "Too many tries. Wait ten minutes.",
  needs_two_credentials: "Two keys with PRF are needed.", no_matching_key: "The public key is not in the key log yet.", already_published: "A key for this address is already published.",
  secret_key: "A secret key was refused by the key log. Nothing was stored.", armored: "The certificate had the wrong format and was refused.", not_restricted: "This address does not use the vault.",
  sig_required: "The request signature was missing.", refused: "Refused.", data_unavailable: "Data unavailable.",
  pk_bad_key: "This key could not be read.", prf_missing: "This key does not support the secret feature (PRF). Use your phone passkey (QR) or a hardware key such as a YubiKey; older Windows Hello cannot.",
  nokey: "Make the key first.", cancelled: "Cancelled on the key.",
};
export function say(word: string): string { return WORDS[word] ?? "Refused."; }
export function stepList(passkeys: Pk[], vault: VaultState): { id: string; text: string; done: boolean }[] {
  const n = passkeys.filter((p) => p.prf).length;
  return [
    { id: "pk1", text: "Register the first key (phone, computer or hardware key)", done: n >= 1 },
    { id: "pk2", text: "Register the second key (a different one)", done: n >= 2 },
    { id: "make", text: "Make the security key in this browser, seal it with both keys", done: vault.state === "active" },
  ];
}
