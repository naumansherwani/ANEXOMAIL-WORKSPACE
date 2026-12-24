// AWAM PROFILE PHOTO, the browser side (his 24 Dec 2026 06:22 word: copy the Hub photo upload and mould it for the awam site).
// The chosen picture is read only here: square crop, ONE 512 px picture (WebP, else JPEG; a canvas re-encode carries no EXIF and no location),
// sent as a data: address through the signed me.profile.update door (Rust acctx, answers checked by the kernel). The original never leaves.
import { updateProfile } from "@/lib/account-doors";
import { PHOTO_PX, PHOTO_PX_FALLBACK, ZOOM_MIN, cropBox, dataUrlOk, drawRect, faceBox, findSubject, fitCrop, marginColour, pickProblem, pixelProblem, sniffMatches, type Crop } from "@/lib/profile-photo-pure";

async function encode(c: HTMLCanvasElement, mime: "image/webp" | "image/jpeg", q: number): Promise<string | null> {
  const blob: Blob | null = await new Promise((r) => c.toBlob(r, mime, q));
  if (!blob || blob.type !== mime) return null;   // a browser that cannot write WebP answers PNG: then JPEG is used
  return await new Promise((r) => { const fr = new FileReader(); fr.onload = () => r(typeof fr.result === "string" ? fr.result : null); fr.onerror = () => r(null); fr.readAsDataURL(blob); });
}
/** Draws the crop of the picture into a px x px canvas. */
export function paint(c: HTMLCanvasElement | null, bmp: ImageBitmap | null, crop: Crop, px: number): void {
  if (!c || !bmp) return; c.width = px; c.height = px; const g = c.getContext("2d"); if (!g) return;
  const b = cropBox(bmp.width, bmp.height, crop); g.fillStyle = marginColour(crop); g.fillRect(0, 0, px, px); g.imageSmoothingQuality = "high";
  const r = drawRect(bmp.width, bmp.height, b, px); if (r.sw > 0 && r.sh > 0) g.drawImage(bmp, r.x, r.y, r.sw, r.sh, r.dx, r.dy, r.dw, r.dh);
}
/** Reads and checks the chosen file (kind by its first bytes, pixel count) and opens it. Throws a plain message. */
export async function openPicture(f: File | null | undefined): Promise<ImageBitmap> {
  const p = pickProblem(f); if (p || !f) throw new Error(p ?? "Choose a picture first.");
  if (!sniffMatches(f.type, new Uint8Array(await f.slice(0, 16).arrayBuffer()))) throw new Error("That file is not the kind of picture its name says. Choose a JPG, PNG or WebP picture.");
  let b: ImageBitmap;
  try { b = await createImageBitmap(f, { imageOrientation: "from-image" }); } catch { throw new Error("That picture could not be read. Choose another one."); }
  const px = pixelProblem(b.width, b.height); if (px) { b.close(); throw new Error(px); }
  return b;
}
/** The crop -> one small picture as a data: address that fits the server rule, trying smaller quality and size until it fits. */
export async function shrinkToDataUrl(bmp: ImageBitmap, crop: Crop): Promise<string> {
  for (const px of [PHOTO_PX, PHOTO_PX_FALLBACK]) {
    const c = document.createElement("canvas"); paint(c, bmp, crop, px);
    for (const mime of ["image/webp", "image/jpeg"] as const) for (const q of [0.86, 0.72, 0.6]) {
      const u = await encode(c, mime, q); if (u && dataUrlOk(u)) return u;
    }
  }
  throw new Error("The picture could not be made small enough on this device. Try another one.");
}
export async function savePhoto(url: string): Promise<void> { if (!dataUrlOk(url)) throw new Error("The picture was not made at the right size. Try again."); await updateProfile({ avatar_url: url }); }
export async function removePhoto(): Promise<void> { await updateProfile({ avatar_url: null }); }
/** The frame fits itself to the picture: the browser's own face finder when it has one, else the local subject finder. Never throws. */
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
export { ZOOM_MIN };
