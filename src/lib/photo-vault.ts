// AWAM PROFILE PHOTO VAULT, the browser side. Two pictures made on this device from the crop (720 and 192, WebP else JPEG, high quality), sent to the
// signed Rust door me.photo.put (both read again from their bytes and scanned on the server, kept in SQL E272 with SHA-256 AND SHA-512). The big photo comes
// back through me.photo.get and is drawn only after the Rust WASM kernel recomputed both hashes. An engine without the vault: the old road (me.profile.update).
import { rpc } from "@/lib/rpc";
import { getKernel } from "@/lib/kernel/boot";
import { paint } from "@/lib/profile-photo";
import type { Crop } from "@/lib/profile-photo-pure";
import { BIG_MAX, BIG_PX, BIG_QUALITIES, SMALL_MAX, SMALL_PX, SMALL_QUALITIES, newRequestId, toB64, verifyPicture, vaultNotReady, type VaultPicture } from "@/lib/photo-vault-pure";

async function blobOf(c: HTMLCanvasElement, mime: string, q: number): Promise<Blob | null> {
  const b: Blob | null = await new Promise((r) => c.toBlob(r, mime, q));
  return b && b.type === mime ? b : null;
}
async function sized(bmp: ImageBitmap, crop: Crop, px: number, mime: string, qs: readonly number[], max: number): Promise<Uint8Array | null> {
  const c = document.createElement("canvas"); paint(c, bmp, crop, px);
  for (const q of qs) { const b = await blobOf(c, mime, q); if (b && b.size <= max) return new Uint8Array(await b.arrayBuffer()); }
  return null;
}
/** Both sizes in ONE format (the server refuses a mixed pair). WebP first, then JPEG. */
export async function makePair(bmp: ImageBitmap, crop: Crop): Promise<{ mime: string; big: Uint8Array; small: Uint8Array }> {
  for (const mime of ["image/webp", "image/jpeg"]) {
    const big = await sized(bmp, crop, BIG_PX, mime, BIG_QUALITIES, BIG_MAX);
    const small = big && (await sized(bmp, crop, SMALL_PX, mime, SMALL_QUALITIES, SMALL_MAX));
    if (big && small) return { mime, big, small };
  }
  throw new Error("The picture could not be prepared on this device. Try another one.");
}
function codeOf(e: unknown): string { const m = e instanceof Error ? e.message : String(e); const k = /\b([a-z_]{4,40})\b/.exec((e as { code?: string })?.code ?? m); return k ? k[1] : ""; }

/** Saves both sizes. Returns "vault" when the vault took it, "old" when an older engine sent it down the old road (caller then uses savePhoto). */
export async function putPhoto(bmp: ImageBitmap, crop: Crop): Promise<"vault" | "old"> {
  const p = await makePair(bmp, crop);
  try {
    await rpc("me.photo.put", { request_id: newRequestId(), mime: p.mime, big_b64: toB64(p.big), small_b64: toB64(p.small) });
    return "vault";
  } catch (e) { if (vaultNotReady(codeOf(e))) return "old"; throw e; }
}
export async function removeVaultPhoto(): Promise<"vault" | "old"> {
  try { await rpc("me.photo.remove", { request_id: newRequestId() }); return "vault"; } catch (e) { if (vaultNotReady(codeOf(e))) return "old"; throw e; }
}
export async function setDesignation(title: string): Promise<void> { await rpc("me.designation.set", { designation: title, request_id: newRequestId() }); }

/** The big (or small) photo of a person as an object URL, only after the kernel checked both hashes. Null = no photo, or not proven. */
export async function loadPicture(size: "big" | "small" = "big", owner?: string): Promise<{ url: string | null; designation: string | null }> {
  try {
    const a = await rpc<VaultPicture>("me.photo.get", owner ? { size, owner } : { size });
    const k = await getKernel().catch(() => null);
    const ok = verifyPicture(a, k ? { sha256: (b) => k.sha256Bytes(b), sha512: (b) => k.sha512Bytes(b) } : null);
    return { url: ok ? URL.createObjectURL(new Blob([ok.bytes as Uint8Array<ArrayBuffer>], { type: ok.mime })) : null, designation: a?.designation ?? null };
  } catch { return { url: null, designation: null }; }
}
