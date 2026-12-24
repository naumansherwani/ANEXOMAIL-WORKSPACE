// AWAM PROFILE PHOTO VAULT, pure rules of the browser side (his 24 Dec 2026 07:00 word: "FACBOOK JITNI BADI PROMINENT LAGY PHOTO. IS MAIN DESIGNATION ADD KERO").
// Equal to server/rust/photox_core.rs and SQL E272: two sizes (720 for the big photo, 192 for the account button), byte bounds, the designation rule.
// A picture from the server is drawn ONLY when its own SHA-256 AND SHA-512 (recomputed on this device by the Rust WASM kernel) equal what the vault answered.
export const BIG_PX = 720;
export const SMALL_PX = 192;
export const BIG_MAX = 491_520;
export const SMALL_MAX = 49_152;
export const DESIGNATION_MAX = 60;
/** Big first: high quality, then less, never below 0.7 (the old single picture went to 0.6 and broke up when shown large). */
export const BIG_QUALITIES = [0.92, 0.88, 0.82, 0.76, 0.7] as const;
export const SMALL_QUALITIES = [0.9, 0.84, 0.78, 0.7] as const;
/** The size the account page shows the big photo at (CSS px), Facebook's desktop profile size; 720 px stays sharp at three pixels per point. */
export const PROFILE_SHOW_PX = 176;

/** A request id made once per save, so a retry never saves twice: 32 lowercase hex characters. */
export function newRequestId(rand: (n: number) => Uint8Array = (n) => crypto.getRandomValues(new Uint8Array(n))): string {
  return [...rand(16)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** The designation, folded like the server: "" removes it, null = refused. */
export function designationClean(s: string): string | null {
  if (/[\u0000-\u001f\u007f<>{}`\\]/.test(s)) return null;
  const t = s.trim().split(/\s+/).filter(Boolean).join(" ");
  return [...t].length > DESIGNATION_MAX ? null : t;
}

/** Bytes to standard base64 without spreading a big array into one call. */
export function toB64(b: Uint8Array): string {
  let s = "";
  for (let i = 0; i < b.length; i += 0x8000) s += String.fromCharCode(...b.subarray(i, i + 0x8000));
  return btoa(s);
}
export function fromB64(s: string): Uint8Array | null {
  if (!/^[A-Za-z0-9+/]*={0,2}$/.test(s) || s.length % 4 !== 0 || s.length === 0) return null;
  try { const r = atob(s); const o = new Uint8Array(r.length); for (let i = 0; i < r.length; i++) o[i] = r.charCodeAt(i); return o; } catch { return null; }
}

export type VaultPicture = { photo: true; mime: string; b64: string; sha256: string; sha512: string; px: number; designation?: string | null } | { photo: false; designation?: string | null };
export type Hasher = { sha256(b: Uint8Array): string; sha512(b: Uint8Array): string };

/** Checks one answer of me.photo.get on this device: the bytes must hash to both stated hashes and be the stated kind. Null = nothing is drawn. */
export function verifyPicture(a: VaultPicture, h: Hasher | null): { mime: string; bytes: Uint8Array } | null {
  if (!a || a.photo !== true || !h) return null;
  if (a.mime !== "image/webp" && a.mime !== "image/jpeg") return null;
  const bytes = fromB64(a.b64);
  if (!bytes) return null;
  if (h.sha256(bytes) !== a.sha256 || h.sha512(bytes) !== a.sha512) return null;
  return { mime: a.mime, bytes };
}

/** Plain words for an answer code of the photo doors (the server already sends plain words; this is the device's own fallback). */
export function vaultWords(code: string): string {
  switch (code) {
    case "scanner_unavailable": case "not_scanned": return "Photos cannot be checked for safety right now, so nothing was saved. Please try again in a few minutes.";
    case "infected": return "This photo was refused because the safety check found something harmful in it.";
    case "slow_down": return "You have changed your photo many times this hour. Please wait a little and try again.";
    case "too_big": return "That photo is too large after cropping. Please zoom in a little and save again.";
    case "bad_designation": return "Use up to 60 letters for the designation, without < > { } or `.";
    default: return "The photo could not be saved. Please try again.";
  }
}
/** The engine does not have the vault yet (older engine): the old single-picture road answers instead. */
export const VAULT_NOT_READY = ["unknown_proc", "procedure_not_in_rust", "photo_not_ready"] as const;
export const vaultNotReady = (code: string): boolean => (VAULT_NOT_READY as readonly string[]).includes(code);
