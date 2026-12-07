import { useEffect, useState } from "react";
import { HELP_ROWS, bellModel } from "./desk_header_pure";
import type { BadgeView } from "./desk_bridge_screen_pure";
import { VERSION_LINE } from "./desk_plain_pure";
import type { Nav } from "./DeskNav";

/** Hub header tools (D5c part 2, U2-U4): Search, Help, Notifications, in the same place on every page (WCAG 3.2.6). Hub colours only, 44 px targets.
 *  Search opens the palette (DeskKeys); Help and Notifications are small panels that close on Esc or a click outside. Nothing here calls the network:
 *  the bell reads the signed bridge badge the shell already holds, so it can only show real numbers. */
const ic = (d: string) => <svg viewBox="0 0 24 24" aria-hidden="true"><path d={d} /></svg>;
const SEARCH = "M11 19a8 8 0 1 0 0-16 8 8 0 0 0 0 16zM21 21l-4.3-4.3", HELP = "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.3-1 .9-1 1.7M12 17h.01", BELL = "M12 4a6 6 0 0 0-6 6v4l-2 3h16l-2-3v-4a6 6 0 0 0-6-6zM10 20a2 2 0 0 0 4 0";
type Open = "" | "help" | "bell";
export function DeskHeaderTools({ badge, nav }: { badge: BadgeView | null; nav: Nav }) {
  const [open, setOpen] = useState<Open>(""), [note, setNote] = useState<"" | "how" | "new">("");
  useEffect(() => {
    if (!open) return;
    const away = (e: PointerEvent) => { const t = e.target as Element | null; if (t && t.closest(".dsk-pop-wrap")) return; setOpen(""); };
    const esc = (e: KeyboardEvent) => { if (e.key === "Escape") setOpen(""); };
    document.addEventListener("pointerdown", away, true); document.addEventListener("keydown", esc);
    return () => { document.removeEventListener("pointerdown", away, true); document.removeEventListener("keydown", esc); };
  }, [open]);
  const bell = bellModel(badge), tog = (o: Open) => { setNote(""); setOpen((v) => (v === o ? "" : o)); };
  return (
    <>
      <button type="button" className="dsk-find" aria-label="Search or jump to a page (Ctrl K)" title="Search · Ctrl+K" onClick={() => window.dispatchEvent(new CustomEvent("desk-keys", { detail: "palette" }))}>{ic(SEARCH)}<span className="ft">Search or jump to a page</span><kbd>Ctrl K</kbd></button>
      <span className="dsk-pop-wrap" style={{ position: "relative", display: "inline-flex" }}>
        <button type="button" className="dsk-tool" aria-label="Help" aria-expanded={open === "help"} aria-haspopup="true" title="Help" onClick={() => tog("help")}>{ic(HELP)}</button>
        {open === "help" && <div className="dsk-pop" role="region" aria-label="Help"><h4>Help</h4>
          {HELP_ROWS.map((r) => <button key={r.id} type="button" onClick={() => { if (r.id === "keys") { setOpen(""); window.dispatchEvent(new CustomEvent("desk-keys", { detail: "help" })); } else { const id = r.id as "how" | "new"; setNote((n) => (n === id ? "" : id)); } }}>{r.label}<small>{r.note}</small></button>)}
          {note === "how" && <p>Every card on the dashboard opens its own screen. Search (Ctrl+K) finds any screen. The Bridge screen shows the connection to Executive Command and what waits for an answer.</p>}
          {note === "new" && <p>{VERSION_LINE}. New: search, help and notifications in the header, a path under it, and a tab name for every screen.</p>}
          <p>{VERSION_LINE}</p></div>}
      </span>
      <span className="dsk-pop-wrap" style={{ position: "relative", display: "inline-flex" }}>
        <button type="button" className="dsk-tool" aria-label={bell.aria} aria-expanded={open === "bell"} aria-haspopup="true" title="Notifications" onClick={() => tog("bell")}>{ic(BELL)}{bell.count > 0 && <b data-t={badge && badge.breached > 0 ? "bad" : "plain"} aria-hidden="true">{bell.count > 99 ? "99+" : bell.count}</b>}</button>
        {open === "bell" && <div className="dsk-pop" role="region" aria-label="Notifications"><h4>Notifications</h4>
          {bell.rows.length === 0 ? <p>All caught up. Nothing needs you right now.</p> : bell.rows.map((r) => <button key={r.text} type="button" onClick={() => { setOpen(""); nav(r.to); }}>{r.text}<small>{r.where}</small></button>)}</div>}
      </span>
    </>
  );
}
