// HUB PART 3f PROFILE PHOTO (SIDE: RESOLUTION HUB), the small shared store the screens read: who has a picture (signed meta answer) and the verified picture address. Only while signed in; any doubt = no picture = initials.
import { loadMeta, loadPhotoUrl } from "./desk_photo";
import { ownerByName, type PhotoMeta } from "./desk_photo_pure";

type Listener = () => void;
const listeners = new Set<Listener>();
let metaList: PhotoMeta[] = [];
let version = 0;
const shown = new Map<string, string>();   // owner:version:size -> verified data address
const asking = new Set<string>();
const bump = () => { version++; listeners.forEach((l) => l()); };

export const subscribePhotos = (l: Listener): (() => void) => { listeners.add(l); return () => { listeners.delete(l); }; };
export const photosVersion = (): number => version;
/** The current version of one person's picture, or 0 when there is none. */
export const photoVersionOf = (owner: string | null | undefined): number => (owner ? metaList.find((m) => m.owner === owner)?.version ?? 0 : 0);
/** The id of the colleague a name belongs to, only when the server says the name is unique (see ownerByName), else null. */
export const photoOwnerOfName = (name: string | null | undefined): string | null => ownerByName(metaList, name);
/** Ask the server who has a picture now (signed and checked answer). A changed picture shows at once because its version changed. */
export async function refreshPhotos(): Promise<void> {
  const m = await loadMeta();
  if (m === null) return;   // doubt = keep what is shown
  metaList = m; bump();
}
/** The verified picture address of one person, or null (initials). Fetches once per version. */
export function photoUrlOf(owner: string | null | undefined, size: "small" | "big"): string | null {
  const v = photoVersionOf(owner); if (!owner || v === 0) return null;
  const key = `${owner}:${v}:${size}`, hit = shown.get(key); if (hit) return hit;
  if (!asking.has(key)) { asking.add(key); void loadPhotoUrl(owner, v, size).then((u) => { asking.delete(key); if (u) { shown.set(key, u); bump(); } }); }
  return null;
}
export const forgetPhotos = (): void => { metaList = []; shown.clear(); asking.clear(); bump(); };
