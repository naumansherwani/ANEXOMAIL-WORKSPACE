// AWAM PROFILE PHOTO, the pure logic (his 24 Dec 2026 06:22 word: "HUB MAIN PHOTO UPLOAD KE KYA CODES HAIN DEKHO COPY KERO AUR AWAM MAIN MOLD KER KE LAGAO").
// A COPY of the Resolution Hub rules (the Hub photo rules and its auto fit), written again for the awam site: nothing is imported from
// the Hub (founder, awam and Hub code never mixed). No DOM here, so every rule is tested.
// The browser makes ONE square picture (512 px, WebP or JPEG; a canvas re-encode carries no EXIF and no location) and only that leaves the browser.
// It is stored through the signed me.profile.update door (Rust acctx), whose own check (avatar_ok) allows at most 180,000 characters.
export const MAX_UPLOAD = 1024 * 1024 * 1024;   // 1 GB, as in the Hub: only the small copy ever leaves the browser
export const UPLOAD_WORDS = "1 GB";
export const PHOTO_PX = 512;
export const PHOTO_PX_FALLBACK = 384;
export const MAX_DATA_URL = 170_000;   // below the server's 180,000 character rule, with room to spare
export const ACCEPT = ["image/jpeg", "image/png", "image/webp"] as const;
export const ZOOM_MAX = 4;
export const ZOOM_MIN = 0.25;
export const MAX_PIXELS = 120_000_000;
export type PickFile = { type: string; size: number };

/** The plain message for a file that cannot be used, or null when it can. */
export function pickProblem(f: PickFile | null | undefined): string | null {
  if (!f) return "Choose a picture first.";
  if (!(ACCEPT as readonly string[]).includes(f.type)) return "That is not a picture we can use. Choose a JPG, PNG or WebP file.";
  if (f.size <= 0) return "That file is empty. Choose another picture.";
  if (f.size > MAX_UPLOAD) return `That picture is larger than ${UPLOAD_WORDS}. Choose a smaller one.`;
  return null;
}

/** What the first bytes really say. null = not one of the three kinds we accept (SVG, GIF, HEIC, a renamed document ...). */
export function sniffMime(b: Uint8Array): "image/jpeg" | "image/png" | "image/webp" | null {
  if (b.length >= 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "image/jpeg";
  if (b.length >= 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47 && b[4] === 0x0d && b[5] === 0x0a && b[6] === 0x1a && b[7] === 0x0a) return "image/png";
  if (b.length >= 12 && b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 && b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50) return "image/webp";
  return null;
}
/** The chosen file really is what it says: its first bytes must match the kind the browser reported. */
export const sniffMatches = (claimed: string, head: Uint8Array): boolean => { const k = sniffMime(head); return k !== null && k === claimed; };
/** Plain message when the picture has too many pixels (a decompression bomb) or too few, else null. */
export function pixelProblem(w: number, h: number): string | null {
  if (!Number.isFinite(w) || !Number.isFinite(h) || w < 1 || h < 1) return "That picture could not be read. Choose another one.";
  if (w * h > MAX_PIXELS) return "That picture has too many pixels. Choose a smaller one.";
  if (Math.min(w, h) < 64) return "That picture is too small. Choose one at least 64 pixels wide and high.";
  return null;
}

export type Crop = { zoom: number; cx: number; cy: number; bg?: string };
export const clampZoom = (z: number): number => (Number.isFinite(z) ? Math.min(ZOOM_MAX, Math.max(ZOOM_MIN, z)) : 1);
/** The square of the source picture the round preview shows: side = short edge / zoom, the centre kept inside the picture. */
export function cropBox(w: number, h: number, c: Crop): { sx: number; sy: number; side: number } {
  const zoom = clampZoom(c.zoom), side = Math.max(1, Math.floor(Math.min(w, h) / zoom));
  const cx = Math.min(1, Math.max(0, Number.isFinite(c.cx) ? c.cx : 0.5)), cy = Math.min(1, Math.max(0, Number.isFinite(c.cy) ? c.cy : 0.5));
  const lim = (v: number, n: number) => { const lo = Math.min(0, n - side), hi = Math.max(0, n - side); return Math.round(Math.min(hi, Math.max(lo, v * n - side / 2))); };
  return { sx: lim(cx, w), sy: lim(cy, h), side };
}
/** The margin colour: only a plain #rrggbb the picture itself gave, else white. */
export const marginColour = (c: Crop): string => (typeof c.bg === "string" && /^#[0-9a-f]{6}$/i.test(c.bg) ? c.bg : "#ffffff");
/** Where the picture lands inside a px x px square (the rest stays the margin colour). */
export function drawRect(w: number, h: number, b: { sx: number; sy: number; side: number }, px: number) {
  const x = Math.max(0, b.sx), y = Math.max(0, b.sy), x2 = Math.min(w, b.sx + b.side), y2 = Math.min(h, b.sy + b.side), k = px / b.side;
  return { x, y, sw: Math.max(0, x2 - x), sh: Math.max(0, y2 - y), dx: (x - b.sx) * k, dy: (y - b.sy) * k, dw: Math.max(0, x2 - x) * k, dh: Math.max(0, y2 - y) * k };
}
/** A drag of dx, dy screen pixels over a preview of `view` pixels moves the centre the other way. */
export function dragCrop(c: Crop, dx: number, dy: number, w: number, h: number, view: number): Crop {
  const { side } = cropBox(w, h, c), k = side / view;
  return { ...c, zoom: clampZoom(c.zoom), cx: Math.min(1, Math.max(0, c.cx - (dx * k) / w)), cy: Math.min(1, Math.max(0, c.cy - (dy * k) / h)) };
}
/** Two letters for a person with no photo. */
export function initials(name: string | null | undefined): string {
  const p = (name ?? "").trim().split(/\s+/).filter(Boolean);
  if (p.length === 0) return "?";
  return ((p[0][0] ?? "") + (p.length > 1 ? (p[p.length - 1][0] ?? "") : "")).toUpperCase();
}
/** The picture that is sent must fit the server's rule: a data: address of WebP or JPEG, base64, at most MAX_DATA_URL characters. */
export function dataUrlOk(u: string): boolean {
  return u.length <= MAX_DATA_URL && /^data:image\/(webp|jpeg);base64,[A-Za-z0-9+/]+={0,2}$/.test(u);
}

// AUTO FIT (copy of the Hub's local subject finder; no outside service).
export type Rgba = { data: Uint8ClampedArray | Uint8Array; width: number; height: number };
export type Box = { x0: number; y0: number; x1: number; y1: number };
export type Found = { box: Box; plain: boolean; bg?: string; rad?: number } | null;
const med = (a: number[]): number => { const s = [...a].sort((x, y) => x - y); return s[s.length >> 1] ?? 0; };
/** Finds the subject in a small picture (about 96 px on the long edge). Null when nothing stands out. */
export function findSubject(img: Rgba): Found {
  const { data, width: w, height: h } = img;
  if (!(w >= 8 && h >= 8) || data.length < w * h * 4) return null;
  const at = (x: number, y: number) => (y * w + x) * 4;
  const rs: number[] = [], gs: number[] = [], bs: number[] = [], edge: number[] = [];
  for (let x = 0; x < w; x++) edge.push(at(x, 0), at(x, h - 1));
  for (let y = 1; y < h - 1; y++) edge.push(at(0, y), at(w - 1, y));
  for (const i of edge) { rs.push(data[i]); gs.push(data[i + 1]); bs.push(data[i + 2]); }
  const br = med(rs), bgc = med(gs), bb = med(bs);
  let dev = 0; for (const i of edge) dev += Math.abs(data[i] - br) + Math.abs(data[i + 1] - bgc) + Math.abs(data[i + 2] - bb);
  const plain = dev / edge.length / 3 < 14;
  const lum = (i: number) => 0.299 * data[i] + 0.587 * data[i + 1] + 0.114 * data[i + 2];
  const s = new Float32Array(w * h); let sum = 0;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = at(x, y), d = (Math.abs(data[i] - br) + Math.abs(data[i + 1] - bgc) + Math.abs(data[i + 2] - bb)) / 3;
    const e = Math.abs(lum(i) - lum(at(Math.min(w - 1, x + 1), y))) + Math.abs(lum(i) - lum(at(x, Math.min(h - 1, y + 1))));
    const v = (plain ? d : d * 0.5) + e; s[y * w + x] = v; sum += v;
  }
  const mean = sum / (w * h); let vr = 0; for (let k = 0; k < s.length; k++) vr += (s[k] - mean) ** 2;
  const thr = mean + 0.5 * Math.sqrt(vr / s.length);
  const col = new Float64Array(w), row = new Float64Array(h); let tot = 0;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (s[y * w + x] > thr) { col[x]++; row[y]++; tot++; }
  if (tot < w * h * 0.005) return null;
  const trim = (a: Float64Array): [number, number] => {
    let c = 0, lo = 0, hi = a.length - 1; for (let k = 0; k < a.length; k++) { c += a[k]; if (c >= tot * 0.005) { lo = k; break; } }
    c = 0; for (let k = a.length - 1; k >= 0; k--) { c += a[k]; if (c >= tot * 0.005) { hi = k; break; } }
    return [lo, hi];
  };
  const [x0, x1] = trim(col), [y0, y1] = trim(row);
  const mx = (x0 + x1 + 1) / 2, my = (y0 + y1 + 1) / 2, ds: number[] = [];
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (s[y * w + x] > thr) ds.push(Math.hypot(x + 0.5 - mx, y + 0.5 - my));
  ds.sort((a, b) => a - b); const rad = (ds[Math.min(ds.length - 1, Math.floor(ds.length * 0.995))] ?? 0) / Math.max(w, h);
  return { box: { x0: x0 / w, y0: y0 / h, x1: (x1 + 1) / w, y1: (y1 + 1) / h }, plain, rad, bg: plain ? "#" + [br, bgc, bb].map((v) => Math.round(v).toString(16).padStart(2, "0")).join("") : undefined };
}
/** From the subject box to a crop: the whole subject fits inside the circle with a small margin. A photo never zooms out below 1. */
export function fitCrop(w: number, h: number, f: Found, fallback: Crop = { zoom: 1, cx: 0.5, cy: 0.5 }): Crop {
  if (!f || !(w > 0 && h > 0)) return fallback;
  const bw = (f.box.x1 - f.box.x0) * w, bh = (f.box.y1 - f.box.y0) * h;
  const side = Math.max(1, (f.rad && f.rad > 0 ? 2 * f.rad * Math.max(w, h) : Math.hypot(bw, bh)) * 1.12);
  const zoom = clampZoom(Math.max(f.plain ? ZOOM_MIN : 1, Math.min(w, h) / side));
  return { zoom: Math.round(zoom * 100) / 100, cx: Math.min(1, Math.max(0, (f.box.x0 + f.box.x1) / 2)), cy: Math.min(1, Math.max(0, (f.box.y0 + f.box.y1) / 2)), ...(f.bg ? { bg: f.bg } : {}) };
}
/** Faces from the browser itself (a bonus where it exists): head and shoulders around the faces. */
export function faceBox(faces: { x: number; y: number; width: number; height: number }[], w: number, h: number): Found {
  const ok = faces.filter((f) => f.width > 0 && f.height > 0); if (!ok.length || !(w > 0 && h > 0)) return null;
  const x0 = Math.min(...ok.map((f) => f.x)), y0 = Math.min(...ok.map((f) => f.y)), x1 = Math.max(...ok.map((f) => f.x + f.width)), y1 = Math.max(...ok.map((f) => f.y + f.height));
  const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2 + (y1 - y0) * 0.15, half = Math.max(x1 - x0, y1 - y0) * 1.1;
  const c = (v: number, n: number) => Math.min(1, Math.max(0, v / n));
  return { box: { x0: c(cx - half, w), y0: c(cy - half, h), x1: c(cx + half, w), y1: c(cy + half, h) }, plain: false };
}
