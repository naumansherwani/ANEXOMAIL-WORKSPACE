// HUB PART 3f PROFILE PHOTO (SIDE: RESOLUTION HUB), the browser side: shrink the chosen picture (square crop, 512 and 96 px, WebP or JPEG; a canvas re-encode carries no EXIF and no location), send it, remove it, and fetch a colleague's picture.
// Every call goes through deskCall (RFC 9421 signed both ways, Ed25519 AND ML-DSA-65, RFC 9530 Content-Digest, WIMSE nonce echo, kernel checked). A picture is shown only after its SHA-256 equals the digest in the signed answer; any doubt = initials.
import { deskCall } from "./desk_kernel";
import type { Call } from "./desk_settings_sync";
import { photoOverWt } from "./desk_photo_wt";
import { drawRect, marginColour, BIG_PX, SMALL_PX, cropBox, dataUrl, newPhotoRequestId, parseGet, parseMeta, parsePut, pickProblem, pixelProblem, safeToShow, sniffMatches, whyWords, type Crop, type PhotoMeta } from "./desk_photo_pure";

export type Shrunk = { mime: "image/webp" | "image/jpeg"; big: Uint8Array; small: Uint8Array };
const b64 = (u: Uint8Array): string => { let s = ""; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode(...u.subarray(i, i + 0x8000)); return btoa(s); };
const unb64 = (s: string): Uint8Array => { const t = atob(s), u = new Uint8Array(t.length); for (let i = 0; i < t.length; i++) u[i] = t.charCodeAt(i); return u; };
const hex = (b: ArrayBuffer): string => Array.from(new Uint8Array(b), (x) => x.toString(16).padStart(2, "0")).join("");
export const sha256Hex = async (u: Uint8Array): Promise<string> => hex(await crypto.subtle.digest("SHA-256", u as BufferSource));

async function encode(c: HTMLCanvasElement, mime: "image/webp" | "image/jpeg", q: number): Promise<Uint8Array | null> {
  const blob: Blob | null = await new Promise((r) => c.toBlob(r, mime, q));
  if (!blob || blob.type !== mime) return null;   // a browser that cannot write WebP answers PNG: then we use JPEG
  return new Uint8Array(await blob.arrayBuffer());
}
/** The chosen file -> the two pictures. The original is read only here, in this browser, and never sent. */
export async function shrink(file: File, crop: Crop): Promise<Shrunk> {
  const problem = pickProblem(file); if (problem) throw new Error(problem);
  if (!sniffMatches(file.type, new Uint8Array(await file.slice(0, 16).arrayBuffer()))) throw new Error("That file is not the kind of picture its name says. Choose a JPG, PNG or WebP picture.");   // RULE 52 SECURITY: the first bytes decide, never the name
  const bmp = await createImageBitmap(file, { imageOrientation: "from-image" });   // honours the camera rotation, then the metadata is gone for good
  try {
    const px = pixelProblem(bmp.width, bmp.height); if (px) throw new Error(px);   // RULE 52 SECURITY: too many pixels = refused before any drawing
    const { sx, sy, side } = cropBox(bmp.width, bmp.height, crop);
    const make = async (px: number, mime: "image/webp" | "image/jpeg", q: number) => {
      const c = document.createElement("canvas"); c.width = px; c.height = px;
      const g = c.getContext("2d"); if (!g) return null;
      g.fillStyle = marginColour(crop); g.fillRect(0, 0, px, px); g.imageSmoothingQuality = "high"; { const r = drawRect(bmp.width, bmp.height, { sx, sy, side }, px); if (r.sw > 0 && r.sh > 0) g.drawImage(bmp, r.x, r.y, r.sw, r.sh, r.dx, r.dy, r.dw, r.dh); }
      return encode(c, mime, q);
    };
    for (const mime of ["image/webp", "image/jpeg"] as const) {
      const big = await make(BIG_PX, mime, 0.86), small = await make(SMALL_PX, mime, 0.86);
      if (big && small) return { mime, big, small };
    }
    throw new Error("encode");
  } finally { bmp.close(); }
}

export async function uploadPhoto(s: Shrunk, call: Call = deskCall as Call, requestId: string = newPhotoRequestId()): Promise<{ ok: true; version: number } | { ok: false; why: string }> {
  try {
    const r = await call("POST", "/desk/v1/photo/put", { request_id: requestId, mime: s.mime, big_b64: b64(s.big), small_b64: b64(s.small) });
    const p = r.status === 200 ? parsePut(r.json) : null;
    return p ? { ok: true, version: p.version } : { ok: false, why: whyWords(r.status, r.json) };
  } catch { return { ok: false, why: whyWords(0, null) }; }
}
export async function removePhoto(call: Call = deskCall as Call, requestId: string = newPhotoRequestId()): Promise<{ ok: true } | { ok: false; why: string }> {
  try {
    const r = await call("POST", "/desk/v1/photo/remove", { request_id: requestId });
    const j = (r.json ?? {}) as { ok?: boolean };
    return r.status === 200 && j.ok === true ? { ok: true } : { ok: false, why: whyWords(r.status, r.json) };
  } catch { return { ok: false, why: whyWords(0, null) }; }
}
export async function loadMeta(call: Call = deskCall as Call): Promise<PhotoMeta[] | null> {
  try { const r = await call("POST", "/desk/v1/photo/meta", {}); return r.status === 200 ? parseMeta(r.json) : null; } catch { return null; }
}
const urls = new Map<string, string>();   // owner:version:size -> data address (a new version = a new key, so a changed photo shows at once)
/** A colleague's picture as a data: address (the page policy allows only 'self' and data: for pictures, so it is never loosened for blob:), only when its SHA-256 equals the digest in the signed answer AND its first bytes are the kind the answer named; null = show initials. */
export async function loadPhotoUrl(owner: string, version: number, size: "small" | "big", call: Call = deskCall as Call): Promise<string | null> {
  const key = `${owner}:${version}:${size}`; const hit = urls.get(key); if (hit) return hit;
  try {
    // PHOTO OVER WEBTRANSPORT first (the same QUIC connection as the live Bridge, every answer a kernel-verified signed frame); when that path is not there, the signed HTTP/3 door.
    const viaWt = call === (deskCall as Call) ? await photoOverWt(owner, size) : undefined;
    let g = viaWt !== undefined ? parseGet(viaWt) : null;
    if (!g) { const r = await call("POST", "/desk/v1/photo/get", { owner, size }); g = r.status === 200 ? parseGet(r.json) : null; }
    if (!g || g.none || g.owner !== owner || g.size !== size) return null;
    const bytes = unb64(g.b64);
    if ((await sha256Hex(bytes)) !== g.sha256 || !safeToShow(g.mime, bytes)) return null;
    const u = dataUrl(g.mime, g.b64); urls.set(`${owner}:${g.version}:${size}`, u); return u;
  } catch { return null; }
}
