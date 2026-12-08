// HUB PART 3f PROFILE PHOTO (SIDE: RESOLUTION HUB): the round picture of a person, or the initials when there is none. One component for the account button, the dialog and any list that knows a person's id.
import { useSyncExternalStore } from "react";
import { initials } from "./desk_photo_pure";
import { photoOwnerOfName, photoUrlOf, photosVersion, subscribePhotos } from "./desk_photo_store";

export function DeskAvatar({ owner, actor, name, size = "small", px = 32 }: { owner?: string | null; actor?: string | null; name: string | null | undefined; size?: "small" | "big"; px?: number }) {   // actor = the stable actor id that the Team page and the case page answers carry beside a name (his 9 Dec 2026 order); owner is the same id where a screen already knew it
  useSyncExternalStore(subscribePhotos, photosVersion, photosVersion);
  const src = photoUrlOf(owner ?? actor ?? photoOwnerOfName(name), size);   // a list that knows only a NAME (Team page, case timeline) gets the picture only when the name is unique
  return (
    <span className="dph-av" style={{ width: px, height: px, fontSize: Math.max(10, Math.round(px * 0.36)) }} data-photo={src ? "1" : "0"} aria-hidden="true">
      {src ? <img src={src} alt="" width={px} height={px} draggable={false} referrerPolicy="no-referrer" decoding="async" /> : initials(name)}
    </span>
  );
}
export const PHOTO_AV_CSS = `.dph-av{display:inline-grid;place-items:center;border-radius:50%;overflow:hidden;flex:none;color:#f5f8fb;font-weight:700;letter-spacing:.04em;line-height:1;background:radial-gradient(circle at 30% 25%,#4a76c4,#1b2f66 70%);box-shadow:inset 0 0 0 1px rgba(245,248,251,.55),0 0 12px rgba(74,118,196,.55)}.dph-av img{display:block;width:100%;height:100%;object-fit:cover;user-select:none;-webkit-user-drag:none}`;
