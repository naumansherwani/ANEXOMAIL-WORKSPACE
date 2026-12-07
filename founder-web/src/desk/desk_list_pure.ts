// ADMIN DESK (RESOLUTION HUB) desk_list_pure.ts (D5c part 4, LISTS U8, 8 Dec 2026): pure logic of the Escalations list. No network, no browser. Fail closed: an answer that is not exactly the expected shape is "unavailable".
// Keyset paging (AD68): first / next / previous / last, the cursor is an opaque number from the server, there is NO jump to a page number. Sorting by a column orders the cases ON THIS PAGE only (told plainly on the screen).
import { PRIORITIES, reasonLabel, statusWords, targetShort, type Priority } from "./desk_case_pure";

export const COLS = [["case", "Case number"], ["reason", "Reason"], ["company", "Company"], ["urgency", "Urgency"], ["due", "Due time"], ["state", "State"]] as const;
export type ColKey = (typeof COLS)[number][0];
export const SIZES = [25, 50, 100] as const;
export type Size = (typeof SIZES)[number];
export type Dir = "first" | "next" | "prev" | "last";
export type PageRow = { caseNo: string; company: string; reason: string; priority: Priority; status: string; createdAt: string; dueAt: string; route: "executive_command" | "staff" };
export type Page = { rows: PageRow[]; hasNext: boolean; hasPrev: boolean; nextCursor: number | null; prevCursor: number | null };
const STATUS = new Set(["created", "queued", "received", "in_review", "decided", "returned", "closed", "stuck"]);
const iso = (s: unknown): s is string => typeof s === "string" && s.length >= 10 && s.length <= 40 && !Number.isNaN(Date.parse(s));
const cur = (v: unknown): number | null | undefined => (v === null ? null : typeof v === "number" && Number.isInteger(v) && v >= 1 ? v : undefined);

/** The answer of POST /desk/v1/escalations/page. Anything that is not exactly this shape is refused. */
export function parsePage(j: unknown): Page | null {
  const x = j as Record<string, unknown> | null;
  if (x === null || typeof x !== "object" || x.why !== "ok" || !Array.isArray(x.rows) || typeof x.has_next !== "boolean" || typeof x.has_prev !== "boolean") return null;
  const nc = cur(x.next_cursor), pc = cur(x.prev_cursor); if (nc === undefined || pc === undefined || x.rows.length > 100) return null;
  const rows: PageRow[] = [];
  for (const r of x.rows as Record<string, unknown>[]) {
    if (r === null || typeof r !== "object" || typeof r.case_no !== "string" || !/^ESC-\d{6}-\d{5,}$/.test(r.case_no) || typeof r.company_ref !== "string" || typeof r.reason !== "string"
      || !PRIORITIES.some((p) => p[0] === r.priority) || !iso(r.created_at) || !iso(r.due_at) || (r.route !== "executive_command" && r.route !== "staff")) return null;
    const st = r.status === null || r.status === undefined ? "created" : r.status; if (typeof st !== "string" || !STATUS.has(st)) return null;
    rows.push({ caseNo: r.case_no, company: r.company_ref, reason: r.reason, priority: r.priority as Priority, status: st, createdAt: r.created_at, dueAt: r.due_at, route: r.route });
  }
  return { rows, hasNext: x.has_next, hasPrev: x.has_prev, nextCursor: nc, prevCursor: pc };
}

export type Query = { company: string; q: string; from: string; to: string; size: Size };
const dayOk = (s: string) => /^\d{4}-\d{2}-\d{2}$/.test(s);
/** The closed request body. A bad search or date is dropped, never sent. */
export function pageBody(qy: Query, dir: Dir, cursor: number | null): Record<string, unknown> {
  const b: Record<string, unknown> = { dir, size: qy.size };
  if (qy.company.trim()) b.company_ref = qy.company.trim();
  const q = stripMark(qy.q); if (q && /^[a-z0-9_.:-]{1,40}$/.test(q)) b.q = q;
  if (dayOk(qy.from)) b.from = qy.from + "T00:00:00Z"; if (dayOk(qy.to)) b.to = qy.to + "T23:59:59Z";
  if ((dir === "next" || dir === "prev") && cursor !== null) b.cursor = cursor;
  return b;
}
export const sizeOk = (n: number): n is Size => (SIZES as readonly number[]).includes(n);

// ---- sorting on this page: ties are always broken by the case number so the order never shuffles
const key = (r: PageRow, k: ColKey): string | number => k === "case" ? r.caseNo : k === "reason" ? reasonLabel(r.reason) : k === "company" ? r.company : k === "urgency" ? PRIORITIES.findIndex((p) => p[0] === r.priority) : k === "due" ? Date.parse(r.dueAt) : statusWords(r.status);
export function sortRows(rows: readonly PageRow[], k: ColKey, asc: boolean): PageRow[] {
  return rows.slice().sort((a, b) => { const x = key(a, k), y = key(b, k); const c = x < y ? -1 : x > y ? 1 : 0; return (c || (a.caseNo < b.caseNo ? -1 : a.caseNo > b.caseNo ? 1 : 0)) * (asc ? 1 : -1); });
}

// ---- columns and saved views, per device (own-settings law); a view stores the QUESTION, never an answer
export type Vis = Record<ColKey, boolean>;
export const allCols = (): Vis => Object.fromEntries(COLS.map((c) => [c[0], true])) as Vis;
/** At least one column stays on. */
export function setCol(v: Vis, k: ColKey, on: boolean): Vis { const n = { ...v, [k]: on }; return COLS.some((c) => n[c[0]]) ? n : v; }
export const cleanVis = (j: unknown): Vis => { const base = allCols(); if (j === null || typeof j !== "object") return base; const o = j as Record<string, unknown>; const v = { ...base }; for (const c of COLS) if (typeof o[c[0]] === "boolean") v[c[0]] = o[c[0]] as boolean; return COLS.some((c) => v[c[0]]) ? v : base; };
export type View = { name: string; q: string; from: string; to: string; size: Size; sort: ColKey; asc: boolean; vis: Vis };
export const VIEWS_MAX = 20;
export function cleanViews(j: unknown): View[] {
  if (!Array.isArray(j)) return []; const out: View[] = [];
  for (const x of j as Record<string, unknown>[]) {
    if (x === null || typeof x !== "object" || typeof x.name !== "string" || x.name.length < 1 || x.name.length > 40 || typeof x.q !== "string" || x.q.length > 40 || typeof x.from !== "string" || typeof x.to !== "string"
      || typeof x.size !== "number" || !sizeOk(x.size) || !COLS.some((c) => c[0] === x.sort) || typeof x.asc !== "boolean") continue;
    out.push({ name: x.name.replace(/[\u0000-\u001f]/g, ""), q: x.q, from: dayOk(x.from) ? x.from : "", to: dayOk(x.to) ? x.to : "", size: x.size, sort: x.sort as ColKey, asc: x.asc, vis: cleanVis(x.vis) });
    if (out.length >= VIEWS_MAX) break;
  }
  return out;
}
export function addView(vs: readonly View[], v: View): View[] { const n = vs.filter((x) => x.name !== v.name); n.push(v); return n.slice(-VIEWS_MAX); }
export const dropView = (vs: readonly View[], name: string): View[] => vs.filter((x) => x.name !== name);
const KV = "hub.esc.views", KC = "hub.esc.cols", KS = "hub.esc.size";
const get = (k: string): string | null => { try { return localStorage.getItem(k); } catch { return null; } };
const put = (k: string, v: string): void => { try { localStorage.setItem(k, v); } catch { /* the list works without storage */ } };
const parse = (s: string | null): unknown => { try { return s === null ? null : JSON.parse(s); } catch { return null; } };
export const readViews = (): View[] => cleanViews(parse(get(KV)));
export const writeViews = (v: readonly View[]): void => put(KV, JSON.stringify(v));
export const readVis = (): Vis => cleanVis(parse(get(KC)));
export const writeVis = (v: Vis): void => put(KC, JSON.stringify(v));
export const readSize = (): Size => { const n = Number(get(KS)); return sizeOk(n) ? n : 25; };
export const writeSize = (n: Size): void => put(KS, String(n));

// ---- the case number as people see it (his 8 Dec word: ANEXOM-ESC-261201-00768). The stored number stays ESC-..., because the signed link and the records carry it; the screen adds the company mark in front.
export const CASE_MARK = "ANEXO-M-";   // his 8 Dec word: ANEXO-M-ESC-...; AD70 stores it, the older mark ANEXOM- still opens a case
export const OLD_MARK = "ANEXOM-";
/** His 8 Dec 03:45 word: the number people see is ANEXO-M-ESC- and one auto number (AD70 stores it; no date in it). */
export const PUB_RE = /^ANEXO-M-ESC-\d{6,19}$/;
export const showCase = (no: string): string => CASE_MARK + no;
/** A search typed with the mark finds the same case. */
export const stripMark = (q: string): string => { const t = q.trim().toLowerCase(); if (/^anexo-m-esc-\d+$/.test(t)) return t; for (const m of [CASE_MARK, OLD_MARK]) if (t.startsWith(m.toLowerCase())) return t.slice(m.length); return t; };
/** The difference between this screen and the Bridge, in plain words (his 8 Dec word: the software must say it). */
export const WHERE_NOTE: readonly (readonly [string, string])[] = [
  ["Escalations (this screen)", "Every customer case your team opens. Most stay with your team and are solved here."],
  ["Bridge", "Only money matters travel from here to Executive Command, over the signed connection. The Bridge screen shows that connection, not the cases."],
];
// ---- plain words
const fmt = (s: string) => new Date(s).toLocaleString("en-GB", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" });
export const timeWords = fmt;
/** The due time in plain words, from the server's due time and the clock of this page. A closed case is never "overdue". */
export function dueWords(r: PageRow, now: number): string {
  if (r.status === "closed" || r.status === "returned" || r.status === "decided") return fmt(r.dueAt);
  const d = Date.parse(r.dueAt) - now, m = Math.round(Math.abs(d) / 60000), w = m < 60 ? `${m} min` : m < 1440 ? `${Math.round(m / 60)} h` : `${Math.round(m / 1440)} d`;
  return d >= 0 ? `${fmt(r.dueAt)} (in ${w})` : `${fmt(r.dueAt)} (${w} late)`;
}
export const routeWords = (r: PageRow): string => (r.route === "executive_command" ? "Goes to Executive Command" : "Stays with your team");
export const answerTarget = (r: PageRow): string => targetShort(r.priority);
export const infoWords = (n: number, p: { hasNext: boolean; hasPrev: boolean }): string => (n === 0 ? "No cases match. Clear the search or the dates." : `${n} case${n === 1 ? "" : "s"} on this page${p.hasNext ? ", more after" : ""}${p.hasPrev ? ", more before" : ""}`);
export const PAGING_NOTE = "You can go first, previous, next or last. You cannot jump to page 37: the list is read in order from where you are, which keeps it fast when there are millions of cases. Sorting by a column orders the cases on this page.";

// ---- D5c part 4, second door (AD69, his 8 Dec word): sort across the WHOLE history on the server, all companies for the Chairman, counts, one case with its timeline.
export const SORT_OF: Record<ColKey, string> = { case: "created", reason: "reason", company: "company", urgency: "urgency", due: "due", state: "state" };
export type Row2 = PageRow & { publicNo: string };
export type Page2 = { rows: Row2[]; hasNext: boolean; hasPrev: boolean; nextCursor: string | null; prevCursor: string | null; slow: boolean };
const cur2 = (v: unknown): string | null | undefined => (v === null || v === undefined ? null : typeof v === "string" && /^[A-Za-z0-9_.:-]{1,64}\|[0-9]{1,18}$/.test(v) ? v : undefined);
/** The answer of POST /desk/v1/escalations/page2. slow_down is a real answer (too many reads a minute); any other shape is refused. */
export function parsePage2(j: unknown): Page2 | null {
  const x = j as Record<string, unknown> | null; if (x === null || typeof x !== "object") return null;
  if (x.why === "slow_down") return { rows: [], hasNext: false, hasPrev: false, nextCursor: null, prevCursor: null, slow: true };
  if (x.why !== "ok" || !Array.isArray(x.rows) || typeof x.has_next !== "boolean" || typeof x.has_prev !== "boolean" || x.rows.length > 100) return null;
  const nc = cur2(x.next_cursor), pc = cur2(x.prev_cursor); if (nc === undefined || pc === undefined) return null;
  const base = parsePage({ why: "ok", rows: x.rows, has_next: x.has_next, has_prev: x.has_prev, next_cursor: null, prev_cursor: null }); if (!base) return null;
  const rows: Row2[] = [];
  for (let i = 0; i < base.rows.length; i++) { const pn = (x.rows[i] as Record<string, unknown>).public_no; if (typeof pn !== "string" || !PUB_RE.test(pn)) return null; rows.push({ ...base.rows[i], publicNo: pn }); }
  return { rows, hasNext: x.has_next, hasPrev: x.has_prev, nextCursor: nc, prevCursor: pc, slow: false };
}
export type Query2 = Query & { all: boolean; sort: ColKey; asc: boolean };
/** The closed body of page2. all and a company never travel together. */
export function page2Body(qy: Query2, dir: Dir, cursor: string | null): Record<string, unknown> {
  const b = pageBody(qy, dir, null); delete b.cursor; b.sort = SORT_OF[qy.sort]; b.asc = qy.asc;
  if (qy.all && !qy.company.trim()) b.all = true;
  if ((dir === "next" || dir === "prev") && cursor !== null) b.cursor = cursor;
  return b;
}
export function facetsBody(qy: Query2): Record<string, unknown> { const b = page2Body(qy, "first", null); delete b.dir; delete b.size; delete b.sort; delete b.asc; return b; }
export type Facets = { total: number; capped: boolean; late: number; urgent: number; high: number; normal: number; executive: number; staff: number };
const nat = (v: unknown): number | null => (typeof v === "number" && Number.isInteger(v) && v >= 0 ? v : v === undefined ? 0 : null);
export function parseFacets(j: unknown): Facets | null {
  const x = j as Record<string, unknown> | null; if (x === null || typeof x !== "object" || x.why !== "ok" || typeof x.capped !== "boolean") return null;
  const u = (x.by_urgency ?? {}) as Record<string, unknown>, r = (x.by_route ?? {}) as Record<string, unknown>;
  const v = [nat(x.total), nat(x.late), nat(u.urgent), nat(u.high), nat(u.normal), nat(r.executive_command), nat(r.staff)]; if (v.some((n) => n === null)) return null;
  return { total: v[0]!, capped: x.capped, late: v[1]!, urgent: v[2]!, high: v[3]!, normal: v[4]!, executive: v[5]!, staff: v[6]! };
}
export const facetWords = (f: Facets): string[] => [`${f.capped ? "10,000+" : f.total} case${f.total === 1 ? "" : "s"}`, `${f.late} late`, `${f.urgent} urgent`, `${f.high} high`, `${f.normal} normal`, `${f.executive} to Executive Command`, `${f.staff} with your team`];
export type Detail = Row2 & { by: string; events: { kind: string; at: string }[] };
export function parseDetail(j: unknown): Detail | null {
  const x = j as Record<string, unknown> | null; if (x === null || typeof x !== "object" || x.why !== "ok" || !Array.isArray(x.events) || x.events.length > 200 || typeof x.by !== "string") return null;
  const p = parsePage2({ why: "ok", rows: [x], has_next: false, has_prev: false }); if (!p || p.rows.length !== 1) return null;
  const ev: { kind: string; at: string }[] = [];
  for (const e of x.events as Record<string, unknown>[]) { if (e === null || typeof e !== "object" || typeof e.kind !== "string" || !STATUS.has(e.kind) || !iso(e.at)) return null; ev.push({ kind: e.kind, at: e.at }); }
  return { ...p.rows[0], by: x.by, events: ev };
}
export const ALL_NOTE = "All companies";
export const SLOW_NOTE = "You are reading very fast. Wait a moment, then press Reload.";
export const SORT_NOTE = "You can go first, previous, next or last. You cannot jump to page 37: the list is read in order from where you are, which keeps it fast when there are millions of cases. A click on a column head sorts the whole history, not only this page.";
