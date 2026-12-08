// HUB PART 3f AUTO FIT (SIDE: RESOLUTION HUB), his 8 Dec 22:08 word: the round frame adjusts itself to the picture.
// Everything runs in this browser (no outside service, vendor ban): (1) the browser's own FaceDetector when it exists (Chrome keeps it behind a flag, so it is only a bonus),
// (2) otherwise a local subject finder: the colour of the picture's border is the background, a pixel counts when it differs from it or sits on an edge, the trimmed box of those pixels is the subject.
// A logo on a plain background is fitted whole inside the circle (zoom may go below 1, white margin); a full photo is centred on its subject and never zooms out.
import { ZOOM_MIN, clampZoom, type Crop } from "./desk_photo_pure";

export type Rgba = { data: Uint8ClampedArray | Uint8Array; width: number; height: number };
export type Box = { x0: number; y0: number; x1: number; y1: number };   // shares 0..1 of the picture
export type Found = { box: Box; plain: boolean; bg?: string; rad?: number } | null;   // rad = how far the farthest subject pixel is from the box centre, as a share of the long edge   // plain = the border is one colour (logo, drawing), so zooming out to fit is allowed

const med = (a: number[]): number => { const s = [...a].sort((x, y) => x - y); return s[s.length >> 1] ?? 0; };

/** Finds the subject in a small picture (about 96 px on the long edge). Null when nothing stands out. */
export function findSubject(img: Rgba): Found {
  const { data, width: w, height: h } = img;
  if (!(w >= 8 && h >= 8) || data.length < w * h * 4) return null;
  const at = (x: number, y: number) => (y * w + x) * 4;
  const rs: number[] = [], gs: number[] = [], bs: number[] = [];
  const edgePx: number[] = [];
  for (let x = 0; x < w; x++) { edgePx.push(at(x, 0), at(x, h - 1)); }
  for (let y = 1; y < h - 1; y++) { edgePx.push(at(0, y), at(w - 1, y)); }
  for (const i of edgePx) { rs.push(data[i]); gs.push(data[i + 1]); bs.push(data[i + 2]); }
  const br = med(rs), bg = med(gs), bb = med(bs);
  let dev = 0; for (const i of edgePx) dev += Math.abs(data[i] - br) + Math.abs(data[i + 1] - bg) + Math.abs(data[i + 2] - bb);
  const plain = dev / edgePx.length / 3 < 14;   // the border is one colour
  const lum = (i: number) => 0.299 * data[i] + 0.587 * data[i + 1] + 0.114 * data[i + 2];
  const s = new Float32Array(w * h); let sum = 0;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = at(x, y), d = (Math.abs(data[i] - br) + Math.abs(data[i + 1] - bg) + Math.abs(data[i + 2] - bb)) / 3;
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
  return { box: { x0: x0 / w, y0: y0 / h, x1: (x1 + 1) / w, y1: (y1 + 1) / h }, plain, rad, bg: plain ? "#" + [br, bg, bb].map((v) => Math.round(v).toString(16).padStart(2, "0")).join("") : undefined };
}

/** From the subject box to a crop: the whole subject (its diagonal) fits inside the circle with a small margin. A photo never zooms out below 1. */
export function fitCrop(w: number, h: number, f: Found, fallback: Crop = { zoom: 1, cx: 0.5, cy: 0.5 }): Crop {
  if (!f || !(w > 0 && h > 0)) return fallback;
  const bw = (f.box.x1 - f.box.x0) * w, bh = (f.box.y1 - f.box.y0) * h;
  const side = Math.max(1, (f.rad && f.rad > 0 ? 2 * f.rad * Math.max(w, h) : Math.hypot(bw, bh)) * 1.12);   // the farthest subject pixel decides, so the feet of a triangle do not fall outside the circle
  const zoom = clampZoom(Math.max(f.plain ? ZOOM_MIN : 1, Math.min(w, h) / side));
  return { zoom: Math.round(zoom * 100) / 100, cx: Math.min(1, Math.max(0, (f.box.x0 + f.box.x1) / 2)), cy: Math.min(1, Math.max(0, (f.box.y0 + f.box.y1) / 2)), ...(f.bg ? { bg: f.bg } : {}) };
}

/** Faces from the browser itself (a bonus where it exists): the head and shoulders around the faces, as a box of shares. */
export function faceBox(faces: { x: number; y: number; width: number; height: number }[], w: number, h: number): Found {
  const ok = faces.filter((f) => f.width > 0 && f.height > 0); if (!ok.length || !(w > 0 && h > 0)) return null;
  const x0 = Math.min(...ok.map((f) => f.x)), y0 = Math.min(...ok.map((f) => f.y)), x1 = Math.max(...ok.map((f) => f.x + f.width)), y1 = Math.max(...ok.map((f) => f.y + f.height));
  const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2 + (y1 - y0) * 0.15, half = Math.max(x1 - x0, y1 - y0) * 1.1;   // a little lower than the face: forehead to shoulders
  const c = (v: number, n: number) => Math.min(1, Math.max(0, v / n));
  return { box: { x0: c(cx - half, w), y0: c(cy - half, h), x1: c(cx + half, w), y1: c(cy + half, h) }, plain: false };
}

/** The whole job in the browser: faces if the browser can, else the subject finder on a 96 px copy. Never throws, never slow (face step has a 1.5 s limit). */
export async function autoCrop(bmp: ImageBitmap): Promise<Crop> {
  const w = bmp.width, h = bmp.height, def: Crop = { zoom: 1.4, cx: 0.5, cy: 0.5 };
  try {
    const FD = (globalThis as unknown as { FaceDetector?: new (o?: object) => { detect(i: ImageBitmap): Promise<{ boundingBox: { x: number; y: number; width: number; height: number } }[]> } }).FaceDetector;
    if (FD) {
      const faces = await Promise.race([new FD({ fastMode: true, maxDetectedFaces: 5 }).detect(bmp).then((r) => r.map((f) => f.boundingBox)), new Promise<never>((_, no) => setTimeout(() => no(new Error("slow")), 1500))]).catch(() => []);
      const fb = faceBox(faces, w, h); if (fb) return fitCrop(w, h, fb, def);
    }
    const k = 96 / Math.max(w, h), sw = Math.max(8, Math.round(w * k)), sh = Math.max(8, Math.round(h * k));
    const c = document.createElement("canvas"); c.width = sw; c.height = sh; const g = c.getContext("2d", { willReadFrequently: true }); if (!g) return def;
    g.drawImage(bmp, 0, 0, sw, sh);
    return fitCrop(w, h, findSubject(g.getImageData(0, 0, sw, sh)), def);
  } catch { return def; }
}
