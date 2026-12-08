// HUB PART 3e AL-1 (SIDE: ADMIN DESK (RESOLUTION HUB)): the per-person SERVER COPY of the Hub settings. The browser keeps its local cache (desk_settings_pure.ts, unchanged); this module
//  1) writes every row the person changed to the server copy (POST /desk/v1/settings/put), so a scheduled change compares against the real current value,
//  2) pulls what the SERVER did since the last event this browser saw (POST /desk/v1/settings/pull: a change that landed, or one whose safety timer returned it) and applies it to the local cache through setRow,
//  3) never echoes a pulled value back to the server (the snapshot is moved first), and never trusts an answer it cannot read strictly (parsePull).
// Every call goes through deskCall (RFC 9421 signed both ways, Ed25519 AND ML-DSA-65, WIMSE nonce echo, kernel checked); any doubt = nothing applied, the next tick asks again.
import { deskCall } from "./desk_kernel";
import { ROWS, readRow, setRow } from "./desk_settings_pure";
import { diffRows, parsePull, snapshotRows } from "./desk_later_pure";

export type Call = (method: "GET" | "POST", path: string, body?: unknown) => Promise<{ status: number; json: unknown }>;
export const CURSOR_KEY = "hub.set.cursor";
export const SYNC_MS = 20_000;
const get = (k: string): string | null => { try { return window.localStorage.getItem(k); } catch { return null; } };
const put = (k: string, v: string): void => { try { window.localStorage.setItem(k, v); } catch { /* private window: the cursor starts again next time */ } };
export const readCursor = (): number | null => { const v = get(CURSOR_KEY); if (v === null || !/^\d{1,15}$/.test(v)) return null; return Number(v); };
const tell = (): void => { try { window.dispatchEvent(new Event("hub-later-change")); } catch { /* no window */ } };

/** One sync round: the first round on this browser writes every row and takes the server's position without applying old events; later rounds apply what is new. Returns how many rows the server changed here. */
export async function syncOnce(call: Call, snap: { v: Record<string, string> }): Promise<number> {
  let cur = readCursor(), applied = 0;
  if (cur === null) {
    const r = await call("POST", "/desk/v1/settings/pull", { after: 0 });
    const p = r.status === 200 ? parsePull(r.json) : null;
    if (!p) return 0;
    for (const row of ROWS) { const w = await call("POST", "/desk/v1/settings/put", { key: row.key, value: readRow(row.key) }); if (w.status !== 200) return 0; }
    put(CURSOR_KEY, String(p.lastId)); snap.v = snapshotRows(); tell(); return 0;
  }
  for (let round = 0; round < 5; round++) {
    const r = await call("POST", "/desk/v1/settings/pull", { after: cur });
    const p = r.status === 200 ? parsePull(r.json) : null;
    if (!p) return applied;
    for (const e of p.events) { snap.v[e.key] = e.value; setRow(e.key, e.value); applied++; }
    cur = p.lastId; put(CURSOR_KEY, String(cur));
    if (p.events.length < 100) break;
  }
  if (applied > 0) tell();
  return applied;
}
/** Write the rows that changed on this device since the last snapshot. A row that cannot be written stays out of the snapshot, so the next round writes it again. */
export async function pushChanged(call: Call, snap: { v: Record<string, string> }): Promise<number> {
  const now = snapshotRows(), diff = diffRows(snap.v, now); let sent = 0;
  for (const [key, value] of diff) { try { const w = await call("POST", "/desk/v1/settings/put", { key, value }); if (w.status === 200) { snap.v[key] = value; sent++; } } catch { /* signed door unavailable: retried next round */ } }
  return sent;
}

let running = false;
/** Start the sync for this signed-in tab: a round now, every 20 s, when the tab comes back, and 400 ms after any local change. Returns the stop function. */
export function startSettingsSync(call: Call = deskCall as Call): () => void {
  if (running) return () => undefined;
  running = true;
  const snap = { v: snapshotRows() }; let busy = false, again = false, timer: number | undefined;
  const round = async () => {
    if (busy) { again = true; return; }
    busy = true;
    try { await syncOnce(call, snap); await pushChanged(call, snap); } catch { /* Data unavailable: nothing is applied, the next round asks again */ }
    busy = false; if (again) { again = false; void round(); }
  };
  const soon = () => { window.clearTimeout(timer); timer = window.setTimeout(() => void round(), 400); };
  const vis = () => { if (document.visibilityState === "visible") void round(); };
  window.addEventListener("hub-settings-change", soon); window.addEventListener("hub-later-poke", soon); document.addEventListener("visibilitychange", vis);
  const iv = window.setInterval(() => void round(), SYNC_MS); void round();
  return () => { running = false; window.clearInterval(iv); window.clearTimeout(timer); window.removeEventListener("hub-settings-change", soon); window.removeEventListener("hub-later-poke", soon); document.removeEventListener("visibilitychange", vis); };
}
