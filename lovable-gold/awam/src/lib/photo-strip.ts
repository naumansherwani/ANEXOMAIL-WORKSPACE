/**
 * O-86 wiring (his 24 Dec 2026 05:30 word: "HAAN HAI MERI"): on Business Max, a photo is cleaned in the browser
 * before it is uploaded, by the two Settings Center switches (Privacy > What you send). Any other file, any other
 * package, or a failure to read the settings: the file goes out exactly as it was chosen (never blocked).
 */
import { rpc } from "@/lib/rpc";
import { MAX_SKIN_ATTR, isMaxSkin } from "@/lib/max-skin-pure";
import { photoKind, stripPhoto, stripWantFrom, type StripWant } from "@/lib/photo-strip-pure";

type CenterRows = { ok?: boolean; rows?: { key: string; value: string | null; default_value: string | null }[] };
let cache: { at: number; want: StripWant } | null = null;

async function wanted(): Promise<StripWant> {
  if (typeof document === "undefined" || !isMaxSkin(document.body.getAttribute(MAX_SKIN_ATTR))) return { location: false, device: false };
  if (cache && Date.now() - cache.at < 60_000) return cache.want;
  const page = await rpc<CenterRows>("settings.center").catch(() => null);
  const want = page?.ok ? stripWantFrom(page.rows) : { location: false, device: false };
  cache = { at: Date.now(), want };
  return want;
}

/** Forget the cached switches (the Settings Center calls this after a save). */
export function forgetPhotoSettings(): void {
  cache = null;
}

export async function cleanPhoto(file: File): Promise<File> {
  try {
    if (file.size > 64 * 1024 * 1024) return file; // a 64 MB photo is not a phone photo; never hold the page on it
    const head = new Uint8Array(await file.slice(0, 64).arrayBuffer());
    if (photoKind(head) === "other") return file;
    const want = await wanted();
    if (!want.location && !want.device) return file;
    const r = stripPhoto(new Uint8Array(await file.arrayBuffer()), want);
    if (!r.changed) return file;
    return new File([r.bytes.slice().buffer as ArrayBuffer], file.name, { type: file.type, lastModified: file.lastModified });
  } catch {
    return file;
  }
}
