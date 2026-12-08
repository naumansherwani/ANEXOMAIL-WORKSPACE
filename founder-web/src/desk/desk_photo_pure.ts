// HUB PART 3f PROFILE PHOTO (SIDE: RESOLUTION HUB), the pure logic: what the person may choose, how the square crop is worked out, what the doors answer. No DOM here, so every rule is tested.
// The browser makes two pictures (512 and 96 px, WebP or JPEG, no EXIF, no location) and sends only those; the original never leaves the browser. The server checks them again (photo.rs + AD74).
export const MAX_UPLOAD = 1024 * 1024 * 1024;   // his 8 Dec 22:05 word: 1 GB. Only the two small copies ever leave the browser, so the big file costs the server nothing.
export const UPLOAD_WORDS = "1 GB";
export const BIG_PX = 512;
export const SMALL_PX = 96;
export const ACCEPT = ["image/jpeg", "image/png", "image/webp"] as const;
export const ZOOM_MAX = 4;
export const ZOOM_MIN = 0.25;   // below 1 the whole picture fits inside the circle with a white margin, so it can be moved left, right, up and down freely
export type PickFile = { type: string; size: number };

/** The plain message for a file that cannot be used, or null when it can. */
export function pickProblem(f: PickFile | null | undefined): string | null {
  if (!f) return "Choose a picture first.";
  if (!(ACCEPT as readonly string[]).includes(f.type)) return "That is not a picture we can use. Choose a JPG, PNG or WebP file.";
  if (f.size <= 0) return "That file is empty. Choose another picture.";
  if (f.size > MAX_UPLOAD) return `That picture is larger than ${UPLOAD_WORDS}. Choose a smaller one.`;
  return null;
}

export type Crop = { zoom: number; cx: number; cy: number; bg?: string };   // zoom 1..ZOOM_MAX, cx and cy = the centre of the square as a share (0..1) of the picture
export const clampZoom = (z: number): number => (Number.isFinite(z) ? Math.min(ZOOM_MAX, Math.max(ZOOM_MIN, z)) : 1);
/** The square of the source picture that the round preview shows: side = the short edge divided by the zoom, the centre kept inside the picture. */
export function cropBox(w: number, h: number, c: Crop): { sx: number; sy: number; side: number } {
  const zoom = clampZoom(c.zoom), side = Math.max(1, Math.floor(Math.min(w, h) / zoom));
  const cx = Math.min(1, Math.max(0, Number.isFinite(c.cx) ? c.cx : 0.5)), cy = Math.min(1, Math.max(0, Number.isFinite(c.cy) ? c.cy : 0.5));
  const lim = (c: number, n: number) => { const lo = Math.min(0, n - side), hi = Math.max(0, n - side); return Math.round(Math.min(hi, Math.max(lo, c * n - side / 2))); };
  const sx = lim(cx, w), sy = lim(cy, h);
  return { sx, sy, side };
}
/** Where the picture lands inside a px x px square: the part of the source that exists, and the matching part of the square (the rest stays white). */
/** The margin colour: only a plain #rrggbb the picture itself gave, else white. */
export const marginColour = (c: Crop): string => (typeof c.bg === "string" && /^#[0-9a-f]{6}$/i.test(c.bg) ? c.bg : "#ffffff");
export function drawRect(w: number, h: number, b: { sx: number; sy: number; side: number }, px: number): { x: number; y: number; sw: number; sh: number; dx: number; dy: number; dw: number; dh: number } {
  const x = Math.max(0, b.sx), y = Math.max(0, b.sy), x2 = Math.min(w, b.sx + b.side), y2 = Math.min(h, b.sy + b.side), k = px / b.side;
  return { x, y, sw: Math.max(0, x2 - x), sh: Math.max(0, y2 - y), dx: (x - b.sx) * k, dy: (y - b.sy) * k, dw: Math.max(0, x2 - x) * k, dh: Math.max(0, y2 - y) * k };
}
/** A drag of dx, dy screen pixels over a preview of `view` pixels moves the centre the other way, in picture shares. */
export function dragCrop(c: Crop, dx: number, dy: number, w: number, h: number, view: number): Crop {
  const { side } = cropBox(w, h, c), k = side / view;   // source pixels per screen pixel
  return { ...c, zoom: clampZoom(c.zoom), cx: Math.min(1, Math.max(0, c.cx - (dx * k) / w)), cy: Math.min(1, Math.max(0, c.cy - (dy * k) / h)) };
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
export type PhotoMeta = { owner: string; version: number; sha256: string; name?: string; unique?: boolean };
/** The answer of /photo/meta, read strictly: any doubt = null (the screen then shows initials, never a guess). */
export function parseMeta(j: unknown): PhotoMeta[] | null {
  if (!isObj(j) || !Array.isArray(j.people) || j.people.length > 5000) return null;
  const out: PhotoMeta[] = [];
  for (const p of j.people) { if (!isObj(p) || typeof p.owner !== "string" || !UUID.test(p.owner) || typeof p.version !== "number" || !Number.isInteger(p.version) || p.version < 1 || typeof p.sha256 !== "string" || !SHA.test(p.sha256)) return null; if (p.name !== undefined && (typeof p.name !== "string" || p.name.length > 80)) return null; if (p.unique !== undefined && typeof p.unique !== "boolean") return null; out.push({ owner: p.owner, version: p.version, sha256: p.sha256, ...(typeof p.name === "string" ? { name: p.name } : {}), ...(typeof p.unique === "boolean" ? { unique: p.unique } : {}) }); }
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

// RULE 52 ADVANCE + SECURITY for the photo screens (his 8 Dec 2026 20:51 order). WEB SEARCH (written here at once, OWASP upload guidance + image-library security notes): (1) never trust the name or the type the browser says, read the first bytes (magic bytes) of the real content, and again before showing a stored picture; (2) a small file can unpack into a huge picture (decompression bomb): refuse by pixel count before drawing; (3) refuse SVG and animated files (script or frames hide inside), accept only JPEG, PNG, WebP; (4) re-encode in the browser so metadata and location are gone; (5) show a picture only from bytes whose SHA-256 equals the signed digest, as a data: address, so the strict page policy (img-src 'self' data:) never has to be loosened for blob:.
export const MAX_PIXELS = 120_000_000;   // 120 megapixels (his 1 GB word), about 400 MB of memory while it is drawn; more is refused before any drawing
/** What the first bytes really say. null = not one of the three kinds we accept (SVG, GIF, HEIC, a renamed document ...). */
export function sniffMime(b: Uint8Array): "image/jpeg" | "image/png" | "image/webp" | null {
  if (b.length >= 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "image/jpeg";
  if (b.length >= 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47 && b[4] === 0x0d && b[5] === 0x0a && b[6] === 0x1a && b[7] === 0x0a) return "image/png";
  if (b.length >= 12 && b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 && b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50) return "image/webp";
  return null;
}
/** Plain message when the picture is too many pixels (or has none), else null. */
export function pixelProblem(w: number, h: number): string | null {
  if (!Number.isFinite(w) || !Number.isFinite(h) || w < 1 || h < 1) return "That picture could not be read. Choose another one.";
  if (w * h > MAX_PIXELS) return "That picture has too many pixels. Choose a smaller one.";
  if (Math.min(w, h) < 64) return "That picture is too small. Choose one at least 64 pixels wide and high.";
  return null;
}
/** The file the person chose really is what it says: its first bytes must match the kind the browser reported. */
export function sniffMatches(claimed: string, head: Uint8Array): boolean { const k = sniffMime(head); return k !== null && k === claimed; }
/** A stored picture may be shown only when its kind (first bytes) is the one the signed answer named (WebP or JPEG). */
export function safeToShow(mime: string, bytes: Uint8Array): boolean { return (mime === "image/webp" || mime === "image/jpeg") && sniffMime(bytes) === mime; }
export const dataUrl = (mime: "image/webp" | "image/jpeg", b64: string): string => `data:${mime};base64,${b64}`;

/** His 8 Dec 22:18 word: the window can be dragged by its title. Keeps the whole window inside the screen (the title always reachable, even for a window taller than the screen). `nat` = the window's place with no move applied. */
export function clampMove(x: number, y: number, nat: { left: number; top: number; right: number; bottom: number }, vw: number, vh: number, m = 8): { x: number; y: number } {
  const lo = (a: number, b: number) => Math.min(a, b);
  const minX = m - nat.left, maxX = lo(vw - m - nat.right, 1e9), minY = m - nat.top, maxY = Math.max(minY, vh - m - nat.bottom);
  const fx = Number.isFinite(x) ? x : 0, fy = Number.isFinite(y) ? y : 0;
  return { x: Math.round(Math.min(Math.max(minX, maxX), Math.max(Math.min(minX, maxX), fx))), y: Math.round(Math.min(maxY, Math.max(minY, fy))) };
}

/** The one person a NAME belongs to, for the two older answers that carry names only: the server says the name is unique among the active staff, and exactly one listed person has it. Any doubt = null (initials). */
export function ownerByName(list: PhotoMeta[], name: string | null | undefined): string | null {
  const k = (name ?? "").trim().toLowerCase(); if (!k) return null;
  const hit = list.filter((m) => typeof m.name === "string" && m.name.trim().toLowerCase() === k);
  return hit.length === 1 && hit[0].unique === true ? hit[0].owner : null;
}
