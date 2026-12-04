// ADMIN DESK BL-29CC1-D5 (2 Dec 2026): the Bridge screen (Executive Command link) view model. PURE (no browser, no network). Input = the answer of the one read door POST /desk/v1/bridge/screen (SQL AD57),
// already verified by the Desk WASM kernel (Rule 52). Output = exactly what the screen shows. FUTURE-PROOF (his 19:33 order): tabs, filters, KPI cards, lease lengths and every word live in the CONFIG
// tables below, so a new tab, filter, KPI or reason is one new line there, never a rewrite. Unknown fields of the answer are ignored; a missing or badly shaped answer is "Data unavailable", never a guess.
// Names (his word 4 Dec 2026, BL-29CC1-EXECWORD: the word Administrator is deleted from every screen text): the one account holder is the CHAIRMAN, staff are EXECUTIVES, the sending side is EXECUTIVE COMMAND. The word "owner" never appears in a screen text.
export const UNAVAILABLE = "Data unavailable";
export type Priority = "urgent" | "high" | "normal";
export type CaseRow = { caseNo: string; company: string; reason: string; priority: Priority; status: string; arrivedAt: string; dueAt: string; targetMinutes: number };
export type Kpi = { open: number; atRisk: number; breached: number; arrivedToday: number; medianFirstAnswerS: number | null };
export type Crossing = { at: string; purpose: string; outcome: string };
export type Screen = { open: boolean; secondsLeft: number; lastCrossingAt: string | null; kpi: Kpi; cases: CaseRow[]; activity: Crossing[]; refused: Record<string, number> };

// ---------------------------------------------------------------- CONFIG (add a line here to grow the screen) ----------------------------------------------------------------
/** Tabs in display order. `admin` = only the Administrator sees it (the server refuses the doors behind it for anyone else, too). */
export const TABS = [
  { id: "overview", label: "Overview", admin: false }, { id: "escalations", label: "Escalations", admin: false },
  { id: "activity", label: "Activity", admin: false }, { id: "security", label: "Security", admin: true },
] as const;
export type TabId = (typeof TABS)[number]["id"];
/** Case filters; `test` is a pure predicate over one case and the clock. */
export const FILTERS: { id: string; label: string; test: (c: CaseRow, nowMs: number) => boolean }[] = [
  { id: "all", label: "All", test: () => true },
  { id: "urgent", label: "Urgent", test: (c) => c.priority === "urgent" },
  { id: "risk", label: "At risk", test: (c, n) => isOpen(c) && !isBreached(c, n) && minutesLeft(c, n) <= 30 },
  { id: "breached", label: "Breached", test: (c, n) => isOpen(c) && isBreached(c, n) },
];
/** Window lengths the Administrator may choose (minutes). Same four as the Rust door and SQL AD56; 24 hours is the maximum. */
export const LEASE_MINUTES = [15, 60, 480, 1440] as const;
export const LEASE_WORDS: Record<number, string> = { 15: "15 minutes", 60: "1 hour", 480: "8 hours", 1440: "24 hours" };
const CLOSED = ["closed", "decided", "returned"];
const STATUS_WORDS: Record<string, string> = { created: "Received", queued: "Received", received: "Received", in_review: "Being reviewed", decided: "Answered", returned: "Answered", closed: "Closed", stuck: "Stuck, needs attention" };
const PRIORITY_WORDS: Record<Priority, string> = { urgent: "Urgent", high: "High", normal: "Normal" };
/** Plain words for the refusal reasons the Desk records (closed list of the bridge door; an unknown word shows as "Other"). */
const REFUSAL_WORDS: Record<string, string> = { off: "Window was closed", replay: "Repeated request", purpose: "Not an allowed request", stale: "Request too old", rate: "Asked too often", key: "Unknown or retired key", other: "Other" };
const PURPOSE_WORDS: Record<string, string> = { glance: "Counts", escalate: "Escalation" };
export const SECURITY_WORDS: Record<string, string> = { ok: "Your change is saved.", not_owner: "Only the Chairman can do this.", bad_input: "Check the key fingerprint and the length.", no_live_key: "That key is not registered or is retired.", no_fresh_touch: "A fresh passkey touch is needed.", touch_reused: "That touch was already used. Touch again.", use_lease: "Use Open window.", refused: "The Desk did not accept that.", off: "The window is closed.", cancelled: "Cancelled." };

// ---------------------------------------------------------------- parsing (strict, closed shape) ----------------------------------------------------------------
const num = (v: unknown): number | null => (typeof v === "number" && Number.isFinite(v) ? v : null);
const str = (v: unknown): string | null => (typeof v === "string" && v.length > 0 && v.length <= 200 ? v : null);
const PRI = (v: unknown): Priority | null => (v === "urgent" || v === "high" || v === "normal" ? v : null);
export function parseScreen(j: unknown): Screen | null {
  if (!j || typeof j !== "object") return null; const o = j as Record<string, unknown>;
  if (o.why !== "ok" || o.v !== 1) return null;
  const w = o.window as Record<string, unknown> | undefined, k = o.kpi as Record<string, unknown> | undefined;
  if (!w || typeof w.open !== "boolean" || num(w.seconds_left) === null || !k) return null;
  const open = num(k.open), atRisk = num(k.at_risk), breached = num(k.breached), today = num(k.arrived_today);
  if (open === null || atRisk === null || breached === null || today === null || !Array.isArray(o.cases) || !Array.isArray(o.activity)) return null;
  const cases: CaseRow[] = [];
  for (const x of o.cases) {
    const c = x as Record<string, unknown> | null; if (!c) return null;
    const caseNo = str(c.case_no), company = str(c.company_ref), reason = str(c.reason), pr = PRI(c.priority), status = str(c.status), arr = str(c.arrived_at), due = str(c.due_at), tm = num(c.target_minutes);
    if (!caseNo || !company || !reason || !pr || !status || !arr || !due || tm === null) return null;
    cases.push({ caseNo, company, reason, priority: pr, status, arrivedAt: arr, dueAt: due, targetMinutes: tm });
  }
  const activity: Crossing[] = [];
  for (const x of o.activity) { const c = x as Record<string, unknown> | null; const at = c ? str(c.at) : null, p = c ? str(c.purpose) : null; if (!c || !at || !p) return null; activity.push({ at, purpose: p, outcome: str(c.outcome) ?? "accepted" }); }
  const refused: Record<string, number> = {};
  if (o.refused_24h && typeof o.refused_24h === "object") for (const [key, n] of Object.entries(o.refused_24h as Record<string, unknown>)) { const v = num(n); if (v !== null && v >= 0) refused[key] = v; }
  return { open: w.open, secondsLeft: Math.max(0, num(w.seconds_left) ?? 0), lastCrossingAt: str(o.last_crossing_at),
    kpi: { open, atRisk, breached, arrivedToday: today, medianFirstAnswerS: num(k.median_first_answer_s) }, cases, activity, refused };
}

// ---------------------------------------------------------------- words and clocks ----------------------------------------------------------------
export const isOpen = (c: CaseRow): boolean => !CLOSED.includes(c.status);
export const minutesLeft = (c: CaseRow, nowMs: number): number => Math.floor((Date.parse(c.dueAt) - nowMs) / 60000);
export const isBreached = (c: CaseRow, nowMs: number): boolean => Date.parse(c.dueAt) < nowMs;
export const statusWords = (s: string): string => STATUS_WORDS[s] ?? "Received";
export const priorityWords = (p: Priority): string => PRIORITY_WORDS[p];
export const purposeWords = (p: string): string => PURPOSE_WORDS[p] ?? "Request";
export const reasonWords = (r: string): string => r.replace(/_/g, " ").replace(/^./, (m) => m.toUpperCase());
export function spanWords(minutes: number): string { const m = Math.abs(Math.round(minutes)); return m < 60 ? `${m} min` : m < 1440 ? `${Math.floor(m / 60)} h ${m % 60} min` : `${Math.round(m / 1440)} day${Math.round(m / 1440) === 1 ? "" : "s"}`; }
/** "Answer due in 6 min" / "Answer overdue by 14 min" / "Answered" / "Closed". Never promises: the target is the Desk's own target. */
export function dueWords(c: CaseRow, nowMs: number): { text: string; tone: "ok" | "warn" | "bad" | "done" } {
  if (!isOpen(c)) return { text: c.status === "closed" ? "Closed" : "Answered", tone: "done" };
  const m = minutesLeft(c, nowMs);
  return m < 0 ? { text: `Answer overdue by ${spanWords(-m)}`, tone: "bad" } : { text: `Answer due in ${spanWords(m)}`, tone: m <= 30 ? "warn" : "ok" };
}
export function agoWords(iso: string | null, nowMs: number): string { if (!iso) return "No crossing yet"; const s = Math.max(0, Math.round((nowMs - Date.parse(iso)) / 1000)); return s < 90 ? `${s} s ago` : s < 5400 ? `${Math.round(s / 60)} min ago` : s < 129600 ? `${Math.round(s / 3600)} h ago` : `${Math.round(s / 86400)} days ago`; }
export function remainingWords(secondsLeft: number): string { return secondsLeft <= 0 ? "closed" : secondsLeft < 90 ? `${secondsLeft} s` : secondsLeft < 5400 ? `${Math.ceil(secondsLeft / 60)} min` : `${Math.floor(secondsLeft / 3600)} h ${Math.round((secondsLeft % 3600) / 60)} min`; }

export type KpiCard = { id: string; label: string; value: string; note: string; tone: "ok" | "warn" | "bad" | "plain" };
/** The four KPI cards. Zero is data: 0 is shown as 0. The median says "No answers yet" only while no case was answered. */
export function kpiCards(k: Kpi): KpiCard[] {
  const med = k.medianFirstAnswerS;
  return [
    { id: "median", label: "Median first answer", value: med === null ? "No answers yet" : med < 90 ? `${med} s` : `${Math.floor(med / 60)} m ${med % 60} s`, note: "Last 7 days", tone: "plain" },
    { id: "open", label: "Open escalations", value: String(k.open), note: `${k.arrivedToday} arrived today`, tone: "plain" },
    { id: "risk", label: "At risk", value: String(k.atRisk), note: "Due within 30 minutes", tone: k.atRisk > 0 ? "warn" : "ok" },
    { id: "breached", label: "Breached", value: String(k.breached), note: "Past the answer time", tone: k.breached > 0 ? "bad" : "ok" },
  ];
}
export type Attention = { id: string; tone: "bad" | "warn" | "info"; text: string };
export function attention(s: Screen, nowMs: number, administrator: boolean): Attention[] {
  const out: Attention[] = [];
  for (const c of s.cases) if (isOpen(c) && isBreached(c, nowMs)) out.push({ id: "b-" + c.caseNo, tone: "bad", text: `${c.caseNo} is past its answer time by ${spanWords(-minutesLeft(c, nowMs))}.` });
  for (const c of s.cases) if (isOpen(c) && !isBreached(c, nowMs) && minutesLeft(c, nowMs) <= 30) out.push({ id: "r-" + c.caseNo, tone: "warn", text: `${c.caseNo} is due in ${spanWords(minutesLeft(c, nowMs))}.` });
  out.push(s.open ? { id: "w", tone: "info", text: `The link is open for ${remainingWords(s.secondsLeft)}.${administrator ? " Open a new window if work continues." : ""}` }
    : { id: "w", tone: "info", text: administrator ? "The link is closed. Open a window in Security when you need it." : "The link is closed. Escalations wait until the Chairman opens it." });
  return out.slice(0, 6);
}
export function filterCases(cases: CaseRow[], filter: string, query: string, nowMs: number): CaseRow[] {
  const f = FILTERS.find((x) => x.id === filter) ?? FILTERS[0], q = query.trim().toLowerCase();
  return cases.filter((c) => f.test(c, nowMs) && (!q || `${c.caseNo} ${c.company} ${c.reason}`.toLowerCase().includes(q)));
}
export const filterCounts = (cases: CaseRow[], nowMs: number): { id: string; label: string; n: number }[] => FILTERS.map((f) => ({ id: f.id, label: f.label, n: cases.filter((c) => f.test(c, nowMs)).length }));
export function refusalGroups(refused: Record<string, number>): { key: string; label: string; n: number }[] {
  return Object.entries(refused).filter(([, n]) => n > 0).map(([k, n]) => ({ key: k, label: REFUSAL_WORDS[k] ?? REFUSAL_WORDS.other, n })).sort((a, b) => b.n - a.n);
}
export function tabsFor(administrator: boolean): { id: TabId; label: string }[] { return TABS.filter((t) => administrator || !t.admin).map((t) => ({ id: t.id, label: t.label })); }
/** The role names the Desk session carries are internal words; the screen shows only these. */
export const isAdministrator = (role: string): boolean => role.trim().toLowerCase() === "owner";
export const roleLabel = (role: string): string => (isAdministrator(role) ? "Chairman" : "Executive");

// ---------------------------------------------------------------- Administrator controls (bodies for the D4 lease doors) ----------------------------------------------------------------
export const fingerprintOk = (s: string): boolean => /^[0-9a-f]{64}$/.test(s.trim().toLowerCase());
export const normalizeFingerprint = (s: string): string => s.replace(/[\s:]/g, "").toLowerCase();
export function openBody(touch: number, minutes: number, fingerprint: string): { touch: number; minutes: number; key_fp: string } | null {
  const fp = normalizeFingerprint(fingerprint);
  return Number.isInteger(touch) && touch >= 1 && (LEASE_MINUTES as readonly number[]).includes(minutes) && fingerprintOk(fp) ? { touch, minutes, key_fp: fp } : null;
}
export const closeBody = (touch: number): { touch: number } | null => (Number.isInteger(touch) && touch >= 1 ? { touch } : null);
/** The screen never shows the stored key name (a technical word of the server side): it shows a plain label. One key = "Executive Command key"; several = numbered. */
export function keyLabel(index: number, total: number): string { return total > 1 ? `Executive Command key ${index + 1}` : "Executive Command key"; }
export type KeyAge = { keyId: string; ageDays: number; level: "ok" | "warn" | "critical" };
export type LeaseView = { open: boolean; secondsLeft: number; testCases: number; keys: KeyAge[] };
export function parseLease(j: unknown): LeaseView | null {
  if (!j || typeof j !== "object") return null; const o = j as { lease?: Record<string, unknown>; keys?: { keys?: unknown } };
  if (!o.lease || typeof o.lease.open !== "boolean") return null;
  const keys: KeyAge[] = []; if (Array.isArray(o.keys?.keys)) for (const x of o.keys.keys as Record<string, unknown>[]) { const id = str(x.key_id), d = num(x.age_days), l = x.level; if (id && d !== null && (l === "ok" || l === "warn" || l === "critical")) keys.push({ keyId: id, ageDays: d, level: l }); }
  return { open: o.lease.open, secondsLeft: Math.max(0, num(o.lease.seconds_left) ?? 0), testCases: num(o.lease.test_cases) ?? 0, keys };
}
export const keyAgeWords = (k: KeyAge): string => `${k.ageDays} day${k.ageDays === 1 ? "" : "s"} old. ${k.level === "ok" ? "Warning at 80 days, critical at 90." : k.level === "warn" ? "Rotate soon: past 80 days." : "Rotate now: past 90 days."}`;

// ---------------------------------------------------------------- BL-29CC1-D5b (2 Dec 2026): window bar, Check records, sidebar badge ----------------------------------------------------------------
// Input = the answers of POST /desk/v1/bridge/avail | check | badge (SQL AD58), already kernel-verified. A missing or badly shaped answer is null = "Data unavailable", never a guess.
export type AvailHour = { startMs: number; openS: number; spanS: number };
export type Avail = { hours: AvailHour[]; openS: number; spanS: number; windows: number };
/** The bar always has 24 hourly buckets (config: change the number here and in SQL AD58 together). */
export const AVAIL_HOURS = 24;
export function parseAvail(j: unknown): Avail | null {
  const o = j as { why?: unknown; hours?: unknown; open_s?: unknown; span_s?: unknown; windows?: unknown } | null;
  if (!o || o.why !== "ok" || !Array.isArray(o.hours) || o.hours.length !== AVAIL_HOURS) return null;
  const hours: AvailHour[] = [];
  for (const h of o.hours as { h?: unknown; open_s?: unknown; span_s?: unknown }[]) {
    const s = num(h?.h), a = num(h?.open_s), b = num(h?.span_s);
    if (s === null || a === null || b === null || a < 0 || b < 0 || a > b || b > 3600) return null;
    hours.push({ startMs: s * 1000, openS: a, spanS: b });
  }
  const openS = num(o.open_s), spanS = num(o.span_s), windows = num(o.windows);
  if (openS === null || spanS === null || windows === null) return null;
  return { hours, openS, spanS, windows };
}
export type BarCell = { startMs: number; tone: "open" | "part" | "closed" | "future"; pct: number; label: string };
const clock2 = (ms: number): string => { const d = new Date(ms); return `${String(d.getHours()).padStart(2, "0")}:00`; };
export function barCells(a: Avail): BarCell[] {
  return a.hours.map((h) => {
    const pct = h.spanS === 0 ? 0 : Math.round((h.openS / h.spanS) * 100);
    const tone: BarCell["tone"] = h.spanS === 0 ? "future" : h.openS === 0 ? "closed" : h.openS >= h.spanS ? "open" : "part";
    const label = h.spanS === 0 ? `${clock2(h.startMs)}: not started yet` : h.openS === 0 ? `${clock2(h.startMs)}: window closed all hour` : `${clock2(h.startMs)}: window open ${Math.round(h.openS / 60)} of ${Math.max(1, Math.round(h.spanS / 60))} minutes`;
    return { startMs: h.startMs, tone, pct, label };
  });
}
export function availWords(a: Avail): string {
  if (a.openS === 0) return "The window was not opened in the last 24 hours.";
  const m = Math.round(a.openS / 60), t = m < 60 ? `${m} minute${m === 1 ? "" : "s"}` : `${(m / 60).toFixed(1).replace(/\.0$/, "")} hours`;
  return `Open for ${t} in the last 24 hours, in ${a.windows} window${a.windows === 1 ? "" : "s"}.`;
}
export type CheckPart = { id: string; label: string; ok: boolean; rows: number | null };
export type CheckView = { result: "ok" | "broken"; checkedAtMs: number; parts: CheckPart[] };
/** The four records Check records recomputes (config: a new chain is one line here and one in SQL AD58). */
export const CHECK_PARTS: { id: "crossings" | "replies" | "intake" | "ledger"; label: string }[] = [
  { id: "crossings", label: "Requests that crossed" }, { id: "replies", label: "Answers sent back" }, { id: "intake", label: "Escalation intake" }, { id: "ledger", label: "Desk audit trail" },
];
export function parseCheck(j: unknown): CheckView | null {
  const o = j as Record<string, unknown> | null;
  if (!o || o.why !== "ok" || (o.result !== "ok" && o.result !== "broken")) return null;
  const at = num(o.checked_at); if (at === null || at <= 0) return null;
  const parts: CheckPart[] = [];
  for (const p of CHECK_PARTS) { const x = o[p.id] as { ok?: unknown; rows?: unknown } | undefined; if (!x || typeof x.ok !== "boolean") return null; parts.push({ id: p.id, label: p.label, ok: x.ok, rows: num(x.rows) }); }
  return { result: o.result, checkedAtMs: at * 1000, parts };
}
export const checkWords = (c: CheckView): string => (c.result === "ok" ? "All records recompute. Nothing was changed after it was written." : "A record does not recompute. Tell the Chairman now; do not trust the numbers on this screen.");
export type BadgeView = { open: number; breached: number; windowOpen: boolean };
export function parseBadge(j: unknown): BadgeView | null {
  const o = j as { why?: unknown; open?: unknown; breached?: unknown; window_open?: unknown } | null;
  if (!o || o.why !== "ok") return null;
  const a = num(o.open), b = num(o.breached);
  if (a === null || b === null || a < 0 || b < 0 || typeof o.window_open !== "boolean") return null;
  return { open: a, breached: b, windowOpen: o.window_open };
}
/** The sidebar badge: nothing when there is nothing open; the open number otherwise, with the tone and the spoken words (screen readers). */
export function badgeText(b: BadgeView | null): { text: string; tone: "bad" | "plain"; aria: string } | null {
  if (!b || b.open === 0) return null;
  const text = b.open > 99 ? "99+" : String(b.open);
  return { text, tone: b.breached > 0 ? "bad" : "plain", aria: `${b.open} open escalation${b.open === 1 ? "" : "s"}${b.breached > 0 ? `, ${b.breached} past the answer time` : ""}` };
}
