// The folder list of the founder mailbox: Inbox to Trash, Reports last, then Protected. The same list feeds the side rail and the phone strip, so no size ever misses a folder.
import type { ReactNode, Ref } from "react";
import { FolderSign } from "./mail_folder_signs";
import { MAIN, PROTECTED, type Folder, type FolderKey } from "./mail_folders_pure";
import { compact, type Counts } from "./mail_pure";
import { Ic } from "./mailbox_icons";

export function MailFolders({ view, counts, go, num, sentRef }: { view: FolderKey; counts: Counts | null; go: (k: FolderKey) => void; num: (n: number) => ReactNode; sentRef?: Ref<HTMLButtonElement> }) {
  const item = (f: Folder) => { const c = counts?.[f.key], on = view === f.key; return (
    <button key={f.key} ref={f.key === "sent" ? sentRef : undefined} type="button" className={`mbx-f ${on ? "on" : ""}`} onClick={() => go(f.key)} aria-current={on ? "page" : undefined} aria-label={c?.unread ? `${f.label}, ${c.unread} unread` : f.label} title={f.label}>
      <span className="mbx-ft" style={{ color: f.tint }}><FolderSign k={f.key} /></span><span className="mbx-fl">{f.label}</span>{f.gated && <span className="mbx-lock" title="Opens with your key"><Ic k="lock" s={13} /></span>}
      <span className={`mbx-fc ${c?.unread ? "u" : ""}`}>{c ? (c.unread || c.total ? num(c.unread || c.total) : "") : "-"}</span>
    </button>); };
  return <>{MAIN.map(item)}<p className="mbx-cap">Protected</p>{PROTECTED.map(item)}</>;
}
export function MailFolderStrip({ view, counts, go }: { view: FolderKey; counts: Counts | null; go: (k: FolderKey) => void }) {
  return (
    <nav className="mbx-fchips" aria-label="Mail folders (phone)">{[...MAIN, ...PROTECTED].map((f) => { const n = counts?.[f.key]?.unread, on = view === f.key; return (
      <button key={f.key} type="button" className={on ? "on" : ""} aria-current={on ? "page" : undefined} onClick={() => go(f.key)}><span className="mbx-ft" style={{ color: f.tint }}><FolderSign k={f.key} s={16} /></span><span>{f.label}</span>{n ? <em>{compact(n)}</em> : null}</button>); })}
    </nav>
  );
}
