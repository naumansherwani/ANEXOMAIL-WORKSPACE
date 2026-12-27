// Newsletters in one place, inside All Mail: one line per sender, unsubscribe on his click only (the sender's own one-click address), or block the sender.
import { useCallback, useEffect, useState } from "react";
import * as f from "./mail_folders";
import { hue, initials, when } from "./mail_pure";

export function MailNewsletters({ box, say, changed }: { box: string; say: (text: string, batch?: string) => void; changed: () => void }) {
  const [rows, setRows] = useState<f.Sender[] | null>(null), [err, setErr] = useState(""), [busy, setBusy] = useState("");
  const load = useCallback(async () => { try { const r = await f.newsletters(box); setRows(r ?? []); setErr(r ? "" : "Newsletters did not load. Try again."); } catch (e) { setErr((e as Error).message); setRows([]); } }, [box]);
  useEffect(() => { void load(); }, [load]);
  const name = (r: f.Sender) => r.sum?.from_name || r.sum?.from || r.domain || "This sender";
  const leave = async (r: f.Sender) => { setBusy(r.id); const d = await f.unsubscribe(box, r.id); setBusy(""); say(d.ok ? `${name(r)} was asked to stop writing to you.` : d.error); void load(); };
  const block = async (r: f.Sender) => { setBusy(r.id); const d = await f.setRule(box, r.id, "block"); setBusy(""); say(d.ok ? `${name(r)} is blocked. Their mail will not reach your Inbox.` : d.error, d.ok ? d.batch : undefined); changed(); void load(); };
  if (!rows) return <p className="mx-empty" role="status">Loading…</p>;
  if (err) return <p className="mx-empty" role="alert">{err}</p>;
  if (!rows.length) return <p className="mx-empty">No newsletters yet. They gather here as they arrive.</p>;
  return (
    <ul className="mbx-news" aria-label="Newsletters">{rows.map((r) => (
      <li key={r.id}>
        <span className="mbx-av" style={{ ["--h" as string]: hue(r.sum?.from ?? r.domain ?? "") }} aria-hidden="true">{initials(r.sum?.from_name, r.sum?.from ?? r.domain ?? "")}</span>
        <div><b>{name(r)}</b><small>{r.total} mail{r.total === 1 ? "" : "s"}{r.unread ? `, ${r.unread} unread` : ""} · last {when(r.last_ms)}</small></div>
        <span className="mbx-newsa">
          {r.left_ms ? <small>Unsubscribed</small> : r.one_click && <button type="button" className="mbx-txt" disabled={busy === r.id} onClick={() => void leave(r)}>Unsubscribe</button>}
          {r.rule === "block" ? <small>Blocked</small> : <button type="button" className="mbx-txt" disabled={busy === r.id} onClick={() => void block(r)}>Block</button>}
        </span>
      </li>))}
    </ul>
  );
}
