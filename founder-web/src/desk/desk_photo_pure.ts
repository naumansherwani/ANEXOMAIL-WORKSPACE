// HUB PART 3f PROFILE PHOTO (SIDE: RESOLUTION HUB), the pure logic: what the person may choose, how the square crop is worked out, what the doors answer. No DOM here, so every rule is tested.
// The browser makes two pictures (512 and 96 px, WebP or JPEG, no EXIF, no location) and sends only those; the original never leaves the browser. The server checks them again (photo.rs + AD74).
export const MAX_UPLOAD = 10 * 1024 * 1024;
export const BIG_PX = 512;
export const SMALL_PX = 96;
export const ACCEPT = ["image/jpeg", "image/png", "image/webp"] as const;
export const ZOOM_MAX = 4;
export type PickFile = { type: string; size: number };

/** The plain message for a file that cannot be used, or null when it can. */
export function pickProblem(f: PickFile | null | undefined): string | null {
  if (!f) return "Choose a picture first.";
  if (!(ACCEPT as readonly string[]).includes(f.type)) return "That is not a picture we can use. Choose a JPG, PNG or WebP file.";
  if (f.size <= 0) return "That file is empty. Choose another picture.";
  if (f.size > MAX_UPLOAD) return "That picture is larger than 10 MB. Choose a smaller one.";
  return null;
}

export type Crop = { zoom: number; cx: number; cy: number };   // zoom 1..ZOOM_MAX, cx and cy = the centre of the square as a share (0..1) of the picture
export const clampZoom = (z: number): number => (Number.isFinite(z) ? Math.min(ZOOM_MAX, Math.max(1, z)) : 1);
/** The square of the source picture that the round preview shows: side = the short edge divided by the zoom, the centre kept inside the picture. */
export function cropBox(w: number, h: number, c: Crop): { sx: number; sy: number; side: number } {
  const zoom = clampZoom(c.zoom), side = Math.max(1, Math.floor(Math.min(w, h) / zoom));
  const cx = Math.min(1, Math.max(0, Number.isFinite(c.cx) ? c.cx : 0.5)), cy = Math.min(1, Math.max(0, Number.isFinite(c.cy) ? c.cy : 0.5));
  const sx = Math.round(Math.min(w - side, Math.max(0, cx * w - side / 2))), sy = Math.round(Math.min(h - side, Math.max(0, cy * h - side / 2)));
  return { sx, sy, side };
}
/** A drag of dx, dy screen pixels over a preview of `view` pixels moves the centre the other way, in picture shares. */
export function dragCrop(c: Crop, dx: number, dy: number, w: number, h: number, view: number): Crop {
  const { side } = cropBox(w, h, c), k = side / view;   // source pixels per screen pixel
  return { zoom: clampZoom(c.zoom), cx: Math.min(1, Math.max(0, c.cx - (dx * k) / w)), cy: Math.min(1, Math.max(0, c.cy - (dy * k) / h)) };
}

export const newPhotoRequestId = (): string => { const b = new Uint8Array(16); crypto.getRandomValues(b); return "ph-" + Array.from(b, (x) => x.toString(16).padStart(2, "0")).join(""); };
/** Two letters for a person with no photo. */
export function initials(name: string | null | undefined): string {
  const p = (name ?? "").trim().split(/\s+/).filter(Boolean);
  if (p.length === 0) return "?";
  return ((p[0][0] ?? "") + (p.length > 1 ? p[p.length - 1][0] ?? "" : "")).toUpperCase();
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SHA = /^[0-9a-f]{64}$/;
const isObj = (x: unknown): x is Record<string, unknown> => typeof x === "object" && x !== null && !Array.isArray(x);
export type PhotoMeta = { owner: string; version: number; sha256: string };
/** The answer of /photo/meta, read strictly: any doubt = null (the screen then shows initials, never a guess). */
export function parseMeta(j: unknown): PhotoMeta[] | null {
  if (!isObj(j) || !Array.isArray(j.people) || j.people.length > 5000) return null;
  const out: PhotoMeta[] = [];
  for (const p of j.people) { if (!isObj(p) || typeof p.owner !== "string" || !UUID.test(p.owner) || typeof p.version !== "number" || !Number.isInteger(p.version) || p.version < 1 || typeof p.sha256 !== "string" || !SHA.test(p.sha256)) return null; out.push({ owner: p.owner, version: p.version, sha256: p.sha256 }); }
  return out;
}
export type PhotoGet = { none: true } | { none: false; owner: string; version: number; mime: "image/webp" | "image/jpeg"; size: "small" | "big"; sha256: string; b64: string };
export function parseGet(j: unknown): PhotoGet | null {
  if (!isObj(j)) return null;
  if (j.none === true) return { none: true };
  if (j.ok !== true || typeof j.owner !== "string" || !UUID.test(j.owner) || typeof j.version !== "number" || !Number.isInteger(j.version) || (j.mime !== "image/webp" && j.mime !== "image/jpeg") || (j.size !== "small" && j.size !== "big") || typeof j.sha256 !== "string" || !SHA.test(j.sha256) || typeof j.b64 !== "string" || !/^[A-Za-z0-9+/]+={0,2}$/.test(j.b64) || j.b64.length > 400_000) return null;
  return { none: false, owner: j.owner, version: j.version, mime: j.mime, size: j.size, sha256: j.sha256, b64: j.b64 };
}
export function parsePut(j: unknown): { version: number; duplicate: boolean } | null {
  if (!isObj(j) || j.ok !== true || typeof j.version !== "number" || !Number.isInteger(j.version) || j.version < 1) return null;
  return { version: j.version, duplicate: j.duplicate === true };
}

/** Plain words for a refusal. The keys equal the SQL / Rust words. */
export const WHY_WORDS: Record<string, string> = {
  bad_input: "That picture could not be used. Choose another one.",
  not_a_picture: "That file is not a picture we can use.",
  wrong_size: "The picture was not made at the right size. Try again.",
  too_big: "That picture is too large even after shrinking. Choose another one.",
  digest_mismatch: "The picture changed on its way. Try again.",
  not_scanned: "The picture did not pass the virus check, so it was not saved.",
  idempotency_conflict: "This upload was already used for another picture. Choose the picture again.",
  slow_down: "Too many photo changes in the last hour. Try again later.",
  no_photo: "You have no photo to remove.",
  scanner_unavailable: "The virus check is not available right now, so nothing was saved. Try again in a moment.",
  data_unavailable: "Data unavailable. Nothing was changed.",
};
export function whyWords(status: number, j: unknown): string {
  const k = isObj(j) ? (typeof j.why === "string" ? j.why : typeof j.error === "string" ? j.error : "") : "";
  if (WHY_WORDS[k]) return WHY_WORDS[k];
  if (status === 413) return WHY_WORDS.too_big;
  if (status === 429) return WHY_WORDS.slow_down;
  return WHY_WORDS.data_unavailable;
}
