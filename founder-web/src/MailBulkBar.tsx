// Choosing many mails: the box with its menu (All, None, Read, Unread, Starred, Unstarred), the actions for the chosen ones, the offer of the whole folder, and the line at the bottom with Undo.
import * as Popover from "@radix-ui/react-popover";
import { useEffect, useState } from "react";
import { FolderSign } from "./mail_folder_signs";
import { KINDS, allowed, moveTargets, wholeFolder, type FolderKey, type Kind, type To } from "./mail_folders_pure";
import { Ic } from "./mailbox_icons";

export function CheckMark({ on }: { on: "true" | "false" | "mixed" }) {
  return <span className={`mbx-cb ${on === "true" ? "on" : on === "mixed" ? "mix" : ""}`} aria-hidden="true">{on !== "false" && <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round"><path d={on === "true" ? "M5 12.5l4.2 4.2L19 7" : "M6 12h12"} /></svg>}</span>;
}
export function MailSelect({ state, pick, disabled }: { state: "true" | "false" | "mixed"; pick: (k: Kind) => void; disabled?: boolean }) {
  const [open, setOpen] = useState(false);
  return (
    <div className="mbx-selb">
      <button type="button" role="checkbox" aria-checked={state} aria-label="Select all on this page" className="mbx-cbb" disabled={disabled} onClick={() => pick(state === "false" ? "all" : "none")}><CheckMark on={state} /></button>
      <Popover.Root open={open} onOpenChange={setOpen}>
        <Popover.Trigger asChild><button type="button" className="mbx-cbd" aria-label="Choose what to select" disabled={disabled}><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M7 10l5 5 5-5" /></svg></button></Popover.Trigger>
        <Popover.Portal><Popover.Content className="mbx-menu" side="bottom" align="start" sideOffset={6} collisionPadding={12}>{KINDS.map((k) => <button key={k.key} type="button" onClick={() => { setOpen(false); pick(k.key); }}>{k.label}</button>)}</Popover.Content></Popover.Portal>
      </Popover.Root>
    </div>
  );
}
export function MailBulkBar({ view, n, busy, act }: { view: FolderKey; n: number; busy: boolean; act: (a: "delete" | "read" | "unread" | "star" | "important" | "spam" | "move", to?: To) => void }) {
  const can = allowed(view), [open, setOpen] = useState(false);
  const b = (a: "delete" | "read" | "unread" | "star" | "important" | "spam", label: string, sign: React.ReactNode) => <button type="button" className="mbx-ib" disabled={busy} onClick={() => act(a)} title={label} aria-label={label}>{sign}</button>;
  return (
    <div className="mbx-bulk" role="toolbar" aria-label="Actions for the selected mail">
      <span className="mbx-n" role="status">{n.toLocaleString("en-GB")} selected</span>
      {can.delete && b("delete", "Delete", <FolderSign k="trash" />)}
      {b("read", "Mark as read", <Ic k="read" />)}{b("unread", "Mark as unread", <Ic k="unread" />)}{b("star", "Star", <FolderSign k="starred" />)}{b("important", "Important", <FolderSign k="important" />)}
      {can.move && <Popover.Root open={open} onOpenChange={setOpen}>
        <Popover.Trigger asChild><button type="button" className="mbx-ib" disabled={busy} title="Move to" aria-label="Move to"><Ic k="move" /></button></Popover.Trigger>
        <Popover.Portal><Popover.Content className="mbx-menu" side="bottom" align="end" sideOffset={6} collisionPadding={12}>{moveTargets(view).map((m) => <button key={m.to} type="button" onClick={() => { setOpen(false); act("move", m.to); }}>{m.label}</button>)}</Popover.Content></Popover.Portal>
      </Popover.Root>}
      {can.spam && b("spam", "Move to Spam", <FolderSign k="spam" />)}
    </div>
  );
}
export function WholeFolder({ view, pageAll, page, total, whole, set }: { view: FolderKey; pageAll: boolean; page: number; total: number; whole: boolean; set: (whole: boolean) => void }) {
  const w = wholeFolder(view, pageAll, page, total, whole); if (!w) return null;
  return <p className="mbx-ban">{w.text} <button type="button" onClick={() => set(!whole)}>{w.button}</button></p>;
}
export type Toast = { k: number; text: string; batch?: string };
export function MailToast({ t, undo, gone }: { t: Toast; undo: (batch: string) => void; gone: () => void }) {
  useEffect(() => { const x = window.setTimeout(gone, t.batch ? 9000 : 5000); return () => window.clearTimeout(x); }, [t, gone]);
  return <div className="mbx-toast" role="status"><span>{t.text}</span>{t.batch && <button type="button" onClick={() => undo(t.batch!)}>Undo</button>}</div>;
}
