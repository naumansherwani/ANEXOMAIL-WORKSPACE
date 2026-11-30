// FV4 FOUNDER SECURITY VAULT, pure part (copied from the Desk B12 vault, founder names; the Desk copy stays and is matched later).  (no browser APIs here, tested with bun): words, salts, base64url, step list. The secret key never passes through this file.
export const LOCAL = "security";
export const USER_ID = "security <security@anexomail.com>";
/** The relying party is the founder host the page is served from (the server checks it against founder_webauthn_policy). */
export const rpId = (): string => (typeof location !== "undefined" && location.hostname ? location.hostname : "founderworkspace.anexomail.com");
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
export type Folder = { gate: "locked" | "no_passkeys" | "open"; passkeys: Pk[]; vault: VaultState; seconds: number };
export type Step = "passkeys" | "make" | "seal" | "done";
/** What the screen must do next, from the server state alone. */
export function nextStep(passkeys: Pk[], vault: VaultState): Step {
  if (vault.state === "active") return "done";
  return passkeys.filter((p) => p.prf).length < 2 ? "passkeys" : "make";
}
export function parseState(text: unknown): Folder | null {
  const o = text as { state?: string; vault?: VaultState; passkeys?: unknown; seconds_left?: number };
  if (!o || typeof o !== "object") return null;
  if (o.state === "locked") return { gate: "locked", passkeys: [], vault: { state: "none" }, seconds: 0 };
  if (o.state === "no_passkeys") return { gate: "no_passkeys", passkeys: [], vault: { state: "none" }, seconds: 0 };
  if (o.state !== "open" || !o.vault || !Array.isArray(o.passkeys)) return null;
  const pk = (o.passkeys as Array<Record<string, unknown>>).filter((p) => typeof p.cred === "string" && /^[0-9a-f]+$/.test(p.cred as string)).map((p) => ({ cred: p.cred as string, prf: p.prf === true, label: String(p.label ?? "").slice(0, 60) }));
  return { gate: "open", passkeys: pk, vault: o.vault, seconds: Number(o.seconds_left) > 0 ? Number(o.seconds_left) : 0 };
}
/** Plain words for every closed answer word of the doors (never the raw word on screen). */
export const WORDS: Record<string, string> = {
  ok: "Done.", bad_challenge: "That touch expired. Try again.", no_fresh_touch: "That touch expired. Touch the key again.", counter_back: "This key looks cloned and was refused.", no_credential: "This key is not registered.",
  duplicate: "This key is already registered.", too_many: "Too many keys are registered.", not_owner: "Only the owner can do this.", rate_limited: "Too many tries. Wait ten minutes.",
  needs_two_credentials: "Two keys with PRF are needed.", no_matching_key: "The public key is not in the key log yet.", already_published: "A key for this address is already published.",
  secret_key: "A secret key was refused by the key log. Nothing was stored.", armored: "The certificate had the wrong format and was refused.", not_restricted: "This address does not use the vault.",
  sig_required: "The request signature was missing.", refused: "Refused.", data_unavailable: "Data unavailable.",
  pk_bad_key: "This key could not be read.", prf_missing: "This key does not support the secret feature (PRF). Use your phone passkey (QR) or a hardware key such as a YubiKey; older Windows Hello cannot.",
  locked: "The Security folder is locked. Touch your key to open it.", not_founder: "Only the founder can do this.", bad_ticket: "That open request expired. Try again.", bad_cert: "The certificate was refused.", duplicate_credential: "This key is already registered.", unknown_credential: "This key is not registered.", no_passkeys: "Register your first key.", bad_input: "Refused.",
  vault_rollback: "An older vault version was served. Refused.", vault_cert_not_pinned: "The certificate is not the one you made. Refused.", vault_bad_aad: "The vault data does not match its record. Refused.", vault_open_failed: "This key could not open the vault.", vault_passkeys_not_distinct: "The two keys must be different keys.", vault_no_random: "The browser gave no randomness. Try again.", vault_no_kernel: "The browser kernel is not ready.", vault_nothing_made: "Make the key first.",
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
