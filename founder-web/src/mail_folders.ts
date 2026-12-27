// The doors of the clean founder mailbox. Every answer is signed and checked by the browser kernel (api.get / api.post); WebTransport primary, HTTP/3 fallback, like every other mail door.
import { get, post } from "./api";
import { kemOpen } from "./kernel";
import * as old from "./mail_api";
import { loadWrapped, openMaterial, unlockDeviceKey } from "./mail_keys";
import { kemInputs, type SealedMail } from "./mail_pq_pure";
import { words, type FolderKey, type Op, type To } from "./mail_folders_pure";
import type { Counts, Row, Sum } from "./mail_pure";

const q = (o: Record<string, string | number | undefined>) => Object.entries(o).filter(([, v]) => v !== undefined && v !== "").map(([k, v]) => `${k}=${encodeURIComponent(String(v))}`).join("&");
export type Page = { rows: Row[]; more: boolean; next: { ts: string; id: string } | null };
export type Done = { ok: true; n: number; batch?: string; undo?: boolean; moved?: number; kept?: number; applied?: boolean; rule?: string } | { ok: false; error: string };

export async function counts(box: string): Promise<Counts | null> {
  const d = (await get(`/founder/v1/mail/folders?${q({ box })}`)).data; if (d?.connected) return d.folders.counts;
  return old.counts(box);
}
export async function list(box: string, view: FolderKey, after?: { ts: string; id: string }): Promise<Page | null> {
  const d = (await get(`/founder/v1/mail/folder?${q({ box, view, ts: after?.ts, id: after?.id, limit: 50 })}`)).data;
  const p: Page | null = d?.connected ? d.list : await old.list(box, view === "scheduled" ? "outbox" : view === "all" ? "archive" : view, after).catch(() => null);
  return p ? { ...p, rows: await openRows(box, p.rows) } : null;
}
/** The sealed rows, opened by the kernel when the device key is already unlocked. A row that cannot be opened says WHY: its key is elsewhere, or it waits for a touch; only a seal that fails is called broken. */
export async function openRows(box: string, rows: Row[]): Promise<Row[]> {
  const has = new Map<string, boolean>();
  return Promise.all(rows.map(async (r) => {
    const m = r as Row & Partial<SealedMail>;
    if (r.gated || r.sum || r.broken || r.seal_mode !== "recipient_pq" || !m.key_id) return r;
    const mat = openMaterial(box, m.key_id);
    if (!mat) { if (!has.has(m.key_id)) has.set(m.key_id, !!(await loadWrapped(box, m.key_id).catch(() => null))); return { ...r, nokey: !has.get(m.key_id) }; }
    const inp = kemInputs(box, m as SealedMail); if (!inp) return { ...r, broken: true };
    const o = await kemOpen({ ...(inp.meta as any), ...mat }); if (!o) return { ...r, nokey: false };
    if (!o.ok) return { ...r, broken: true };
    try { return { ...r, sum: JSON.parse(new TextDecoder().decode(o.plain)) as Sum }; } catch { return { ...r, broken: true }; }
  }));
}
/** One key touch, then every sealed name of the page is readable on this device. */
export async function unlockNames(box: string, rows: Row[]): Promise<{ ok: true } | { ok: false; error: string }> {
  const r = rows.find((x) => x.nokey === false && !x.sum) as (Row & Partial<SealedMail>) | undefined; if (!r?.key_id) return { ok: true };
  return unlockDeviceKey(box, r.key_id);
}
async function call(path: string, body: Record<string, unknown>): Promise<Done> {
  try { const r = await post(`/founder/v1/mail/${path}`, body); return r.status === 200 && r.body?.ok ? { ok: true, n: 0, ...(r.body.result ?? {}) } : { ok: false, error: words(r.body?.error, r.status) }; }
  catch { return { ok: false, error: "That did not reach the server. Nothing was changed." }; }
}

export const bulk = (box: string, op: Op, what: { ids: string[] } | { view: FolderKey; upto: string }, to?: To) => call("bulk", { box, op, ...what, ...(to ? { to } : {}) });
export const undo = (box: string, batch: string) => call("bulk/undo", { box, batch });
export const setRule = (box: string, id: string, rule: "block" | "reports" | "inbox" | "none") => call("rule", { box, id, rule });
export const sweep = (box: string, apply: boolean) => call("reports/sweep", { box, apply });
export const snooze = (box: string, thread: string, until_ms: number) => call("snooze", { box, thread, until_ms });
export const unsubscribe = (box: string, id: string) => call("unsubscribe", { box, id });
export type Sender = Row & { last_ms: number; total: number; unread: number; one_click: boolean; left_ms: number | null };
export async function newsletters(box: string): Promise<Sender[] | null> {
  const d = (await get(`/founder/v1/mail/newsletters?${q({ box })}`)).data; if (!d?.connected) return null;
  return (await openRows(box, d.senders)) as Sender[];
}
