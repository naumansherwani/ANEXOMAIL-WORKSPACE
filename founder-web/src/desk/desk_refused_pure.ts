// ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 5 U10 (8 Dec 2026): the REFUSED CROSSINGS screen, view model. PURE (no browser, no network, storage and clock are passed in).
// Input = the answer of POST /desk/v1/bridge/refused (SQL AD71, Rust bridge_refused.rs), already verified by the Desk WASM kernel (Rule 52: Ed25519 AND ML-DSA-65). A bad or missing answer is "Data unavailable", never a guess.
// Design = demo V3 (demo/HUB-U10-REFUSED-CROSSINGS-DEMO-V3-08DEC.html), every line of it. ONE-WAY LAW: the Hub answers, it never calls Executive Command, so there is NO send-again word here and no guessed next-try time (NO_SEND_AGAIN).
// Words follow his law: plain, no invented jargon, no outside product names; the sending side is Executive Command; the words founder, owner and administrator never appear on a Hub screen.
export const UNAVAILABLE = "Data unavailable";
export const NO_SEND_AGAIN = "No send-again button by design: the Hub answers, it never calls.";
export const LIMIT_PCT = 5;
export type Tz = "local" | "utc" | "rel";
export type Range = "1h" | "24h" | "7d" | "30d" | "custom";
export type State = "trying" | "held" | "through";
export type Tone = "red" | "amber" | "violet" | "blue" | "mute";
export type Tiles = { arrived: number; accepted: number; refused: number; arrivedPrev: number; ratePct: number | null; waiting: number; oldestWaitingS: number | null; p50: number | null; p95: number | null; p99: number | null; answers: number; lastAt: number | null; sinceLastS: number | null };
export type Bucket = { t: number; acc: number; ref: number };
export type AlertId = "rate" | "wait" | "silence" | "key";
export type Alert = { id: AlertId; state: "firing" | "fine" | "seen"; since: number | null; pct: number | null; arrived: number; refused: number; oldestS: number | null; waiting: number; lastAt: number | null };
export type TimelineItem = { at: number; outcome: "accepted" | "refused"; why: string; sentAt: number; ageMs: number };
export type Problem = { pk: string; requestId: string | null; why: string; company: string | null; purpose: string; keyId: string; n: number; refusedN: number; firstAt: number; lastAt: number; state: State; line: number; seenAt: number | null; seenBy: string | null; edOk: boolean | null; pqOk: boolean | null; caseNo: string | null; test: boolean; spark: number[]; timeline: TimelineItem[] };
export type Arrival = { id: number; at: number; purpose: string; keyId: string; outcome: "accepted" | "refused"; why: string; requestId: string | null; company: string | null; test: boolean; ageMs: number; answerMs: number | null; edOk: boolean | null; pqOk: boolean | null; caseNo: string | null };
export type View = { now: number; asOf: number | null; range: Range; test: boolean; from: number; to: number; bucketS: number; tiles: Tiles; series: Bucket[]; alerts: Alert[]; problems: Problem[]; arrivals: Arrival[]; arrivalsMore: boolean };

// ---------------------------------------------------------------- words (CONFIG: one new line here = one new word) ----------------------------------------------------------------
export const REASON_WORDS: Record<string, string> = {
  ok: "Accepted", off: "Window was closed", key: "Key not accepted", sig: "A signature did not match", stale: "Request too old", replay: "Repeated request", rate: "Asked too often", purpose: "Not an allowed request",
  bad_input: "Request was malformed", digest: "Body did not match its fingerprint", conflict: "Same request number, different content", no_principal: "The Hub could not open a case", no_signer: "The Hub could not sign its answer",
  db_unavailable: "The Hub could not reach its records", audit_unavailable: "The Hub could not write its proof", refused: "Refused",
};
export const DETAIL_WORDS: Record<string, string> = {
  off: "The connection was off when it arrived", key: "The Hub did not accept the key. It answers the same way while the link is closed, so the key may be registered", sig: "At least one of the two signatures did not check out", stale: "Reached the Hub after its 60 second limit", replay: "The same one-time number came twice",
  rate: "More arrivals than the Hub accepts in a minute", purpose: "The request asked for something the link does not allow", bad_input: "The request did not have the shape the Hub accepts", digest: "The body changed on the way", conflict: "The request number was used before with other content",
  no_principal: "The Hub could not open the case for it", no_signer: "The Hub could not sign, so it did not answer", db_unavailable: "The Hub could not reach its records, so it did not answer", audit_unavailable: "The Hub could not write its proof line, so it did not answer", refused: "Refused",
};
const NEXT_WORDS: Record<string, string> = {
  stale: "Nothing to press. Two late arrivals in a row point to a clock difference between the two sides.",
  key: "First look at the link switch at the top of this screen. If the link was closed when this arrived, it is accepted once the Chairman turns the link on and the sender tries again. If the link was on, check in the Security Vault that the current key is registered; Executive Command can then send it again with the same request number, so no second case can open.",
  sig: "Nothing to press. A signature that does not match means the key or the message changed; check the key in the Security Vault.",
  off: "Nothing to press. It is accepted as soon as a window is open and the sender tries again.",
  replay: "Nothing to press. A repeated one-time number is refused on purpose; the sender signs a fresh copy.",
  rate: "Nothing to press. The sender waits and tries again by itself.",
};
const FALLBACK_NEXT = "Nothing to press. The sender tries again by itself; the Hub only answers.";
export const reasonWords = (w: string): string => REASON_WORDS[w] ?? "Refused";
export const STATE_WORDS: Record<State | "seen", { label: string; tone: Tone }> = { trying: { label: "Still trying", tone: "amber" }, held: { label: "Held by sender", tone: "violet" }, through: { label: "Got through", tone: "blue" }, seen: { label: "Seen by team", tone: "blue" } };
export const HELD_AFTER = 8;
/** A refused problem is only called "still trying" while its newest arrival is younger than this; after that the screen stops promising a retry the data does not show. */
export const QUIET_AFTER_MS = 30 * 60 * 1000;
export const QUIET_CHIP: { label: string; tone: Tone } = { label: "No new try", tone: "mute" };
export const isQuiet = (p: Problem, now: number): boolean => p.state === "trying" && now - p.lastAt > QUIET_AFTER_MS;
export const RANGES: { id: Range; label: string }[] = [{ id: "1h", label: "1 h" }, { id: "24h", label: "24 h" }, { id: "7d", label: "7 days" }, { id: "30d", label: "30 days" }, { id: "custom", label: "Pick dates" }];
export const TIME_MODES: { id: Tz; label: string }[] = [{ id: "local", label: "Local" }, { id: "utc", label: "UTC" }, { id: "rel", label: "Relative" }];
export const TABS = [{ id: "p", label: "Problems" }, { id: "a", label: "Every arrival" }, { id: "v", label: "Saved views" }] as const;
export type TabId = (typeof TABS)[number]["id"];
export const FILTERS = [{ id: "all", label: "All" }, { id: "open", label: "Open" }, { id: "ack", label: "Seen by team" }, { id: "done", label: "Closed by itself" }] as const;
export type FilterId = (typeof FILTERS)[number]["id"];
export const EXPORTS = [{ id: "csv", label: "List as CSV" }, { id: "json", label: "List as JSON" }, { id: "proof", label: "Proof pack (signed record lines)" }, { id: "trace", label: "Trace picture of the open row" }] as const;
export type ExportId = (typeof EXPORTS)[number]["id"];
export const ONLY_BOXES = [
  { title: "Both signatures on every line", text: "Classic and quantum-safe, checked again in your browser before a row is drawn." },
  { title: "Proof, not a log", text: "Each arrival is a line in the signed record. Check record proves it was never changed. Kept for good." },
  { title: "The story closes itself", text: "When a refused message gets through, the problem closes and links to the case it opened." },
  { title: "See any past moment", text: "Open this screen as it stood at an earlier time, from the same signed history." },
] as const;
export const KEYS_LINE = "Keys: J and K move, Enter opens, A marks seen, C copies the request number, P pauses live. One layout for phone, tablet and laptop. " + NO_SEND_AGAIN;
export const HEAD = { title: "Refused Crossings", line: "Every message from Executive Command that did not get through: grouped by cause, traced end to end, and proven line by line. Nothing here sends anything back. The sender tries again by itself, up to eight times, unless the Hub refused the message for good." };

// ---------------------------------------------------------------- parsing (strict, closed shape) ----------------------------------------------------------------
const num = (v: unknown): number | null => (typeof v === "number" && Number.isFinite(v) ? v : null);
const txt = (v: unknown, max = 200): string | null => (typeof v === "string" && v.length > 0 && v.length <= max ? v : null);
const bool = (v: unknown): boolean | null => (typeof v === "boolean" ? v : null);
const REASONS = Object.keys(REASON_WORDS);
export function parseRefused(j: unknown): View | null {
  if (!j || typeof j !== "object") return null; const o = j as Record<string, unknown>;
  if (o.why !== "ok" || o.v !== 1) return null;
  const range = o.range as Range, w = o.window as Record<string, unknown> | undefined, t = o.tiles as Record<string, unknown> | undefined;
  if (!["1h", "24h", "7d", "30d", "custom"].includes(range) || !w || !t || typeof o.test !== "boolean") return null;
  const now = num(o.now), from = num(w.from), to = num(w.to), bucketS = num(w.bucket_s);
  if (now === null || from === null || to === null || bucketS === null) return null;
  const n = (k: string): number | null => num(t[k]);
  const arrived = n("arrived"), accepted = n("accepted"), refused = n("refused"), prev = n("arrived_prev"), waiting = n("waiting"), answers = n("answers");
  if (arrived === null || accepted === null || refused === null || prev === null || waiting === null || answers === null) return null;
  const tiles: Tiles = { arrived, accepted, refused, arrivedPrev: prev, ratePct: n("rate_pct"), waiting, oldestWaitingS: n("oldest_waiting_s"), p50: n("p50_ms"), p95: n("p95_ms"), p99: n("p99_ms"), answers, lastAt: n("last_at"), sinceLastS: n("since_last_s") };
  if (!Array.isArray(o.series) || !Array.isArray(o.alerts) || !Array.isArray(o.problems) || !Array.isArray(o.arrivals)) return null;
  const series: Bucket[] = [];
  for (const x of o.series) { const b = x as Record<string, unknown> | null; const bt = b ? num(b.t) : null, a = b ? num(b.acc) : null, r = b ? num(b.ref) : null; if (bt === null || a === null || r === null) return null; series.push({ t: bt, acc: a, ref: r }); }
  const alerts: Alert[] = [];
  for (const x of o.alerts) {
    const a = x as Record<string, unknown> | null; if (!a || !["rate", "wait", "silence", "key"].includes(a.id as string) || !["firing", "fine", "seen"].includes(a.state as string)) return null;
    alerts.push({ id: a.id as AlertId, state: a.state as Alert["state"], since: num(a.since), pct: num(a.pct), arrived: num(a.arrived) ?? 0, refused: num(a.refused) ?? 0, oldestS: num(a.oldest_s), waiting: num(a.waiting) ?? 0, lastAt: num(a.last_at) });
  }
  if (alerts.length !== 4) return null;
  const problems: Problem[] = [];
  for (const x of o.problems) {
    const p = x as Record<string, unknown> | null; if (!p) return null;
    const pk = txt(p.pk, 80), why = txt(p.why, 40), purpose = txt(p.purpose, 12), keyId = txt(p.key_id, 64), st = p.state as State;
    const n2 = num(p.n), rn = num(p.refused_n), fa = num(p.first_at), la = num(p.last_at), line = num(p.line);
    if (!pk || !why || !purpose || !keyId || !["trying", "held", "through"].includes(st) || n2 === null || rn === null || fa === null || la === null || line === null || !Array.isArray(p.spark) || !Array.isArray(p.timeline)) return null;
    const timeline: TimelineItem[] = [];
    for (const y of p.timeline) { const e = y as Record<string, unknown> | null; const at = e ? num(e.at) : null, sa = e ? num(e.sent_at) : null, ag = e ? num(e.age_ms) : null, wy = e ? txt(e.why, 40) : null; if (!e || at === null || sa === null || ag === null || !wy || (e.outcome !== "accepted" && e.outcome !== "refused")) return null; timeline.push({ at, outcome: e.outcome, why: wy, sentAt: sa, ageMs: ag }); }
    problems.push({ pk, requestId: txt(p.request_id, 64), why, company: txt(p.company, 64), purpose, keyId, n: n2, refusedN: rn, firstAt: fa, lastAt: la, state: st, line, seenAt: num(p.seen_at), seenBy: txt(p.seen_by, 400), edOk: bool(p.ed_ok), pqOk: bool(p.pq_ok), caseNo: txt(p.case_no, 40), test: p.test === true, spark: p.spark.map((v) => num(v) ?? 0), timeline });
  }
  const arrivals: Arrival[] = [];
  for (const x of o.arrivals) {
    const a = x as Record<string, unknown> | null; if (!a) return null;
    const id = num(a.id), at = num(a.at), pu = txt(a.purpose, 12), ki = txt(a.key_id, 64), wy = txt(a.why, 40), ag = num(a.age_ms);
    if (id === null || at === null || !pu || !ki || !wy || ag === null || (a.outcome !== "accepted" && a.outcome !== "refused")) return null;
    arrivals.push({ id, at, purpose: pu, keyId: ki, outcome: a.outcome, why: wy, requestId: txt(a.request_id, 64), company: txt(a.company, 64), test: a.test === true, ageMs: ag, answerMs: num(a.answer_ms), edOk: bool(a.ed_ok), pqOk: bool(a.pq_ok), caseNo: txt(a.case_no, 40) });
  }
  return { now, asOf: num(o.as_of), range, test: o.test, from, to, bucketS, tiles, series, alerts, problems, arrivals, arrivalsMore: o.arrivals_more === true };
}

// ---------------------------------------------------------------- time (Local / UTC / Relative) ----------------------------------------------------------------
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
const p2 = (n: number) => String(n).padStart(2, "0");
export function relWords(ms: number, now: number): string {
  const s = Math.max(0, Math.round((now - ms) / 1000));
  if (s < 5) return "just now"; if (s < 90) return `${s} s ago`; const m = Math.round(s / 60); if (m < 90) return `${m} min ago`; const h = Math.round(m / 60); if (h < 36) return `${h} h ago`; return `${Math.round(h / 24)} days ago`;
}
export function fmtTime(ms: number, tz: Tz, now: number, off = new Date(ms).getTimezoneOffset()): string {
  if (tz === "rel") return relWords(ms, now);
  if (tz === "utc") { const d = new Date(ms); return `${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]} ${p2(d.getUTCHours())}:${p2(d.getUTCMinutes())} UTC`; }
  const d = new Date(ms - off * 60000), n = new Date(now - off * 60000), hm = `${p2(d.getUTCHours())}:${p2(d.getUTCMinutes())}`;
  const day = (x: Date) => Math.floor(x.getTime() / 86400000);
  if (day(d) === day(n)) return `Today ${hm}`; if (day(d) === day(n) - 1) return `Yesterday ${hm}`; return `${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]} ${hm}`;
}
/** V3 shows a time inside a sentence without the word Today ("Active since 06:21"); other days keep their day word. */
export const dayless = (ms: number, tz: Tz, now: number): string => { const t = fmtTime(ms, tz, now); return t.startsWith("Today ") ? t.slice(6) : t; };
export const inSentence = (ms: number, tz: Tz, now: number): string => dayless(ms, tz, now).replace(/^Yesterday /, "yesterday ");
export function longWords(s: number): string { if (s < 90) return `${s} second${s === 1 ? "" : "s"}`; const m = Math.round(s / 60); if (m < 90) return `${m} minute${m === 1 ? "" : "s"}`; const h = Math.round(m / 60); if (h < 48) return `${h} hours`; return `${Math.round(h / 24)} days`; }
export function secWords(s: number): string { if (s < 90) return `${s} s`; const m = Math.round(s / 60); if (m < 90) return `${m} min`; const h = Math.round(m / 60); if (h < 48) return `${h} h`; return `${Math.round(h / 24)} days`; }
export function lagWords(ms: number): string { if (ms < 1000) return `${(ms / 1000).toFixed(1)} s`; return secWords(Math.round(ms / 1000)); }
/** Exact time with seconds, for hover hints: the sender signs at one moment and the Hub sees it later, so both are shown to the second. */
export function exactTime(ms: number, tz: Tz, off = new Date(ms).getTimezoneOffset()): string { const d = new Date(tz === "utc" ? ms : ms - off * 60000); return `${p2(d.getUTCHours())}:${p2(d.getUTCMinutes())}:${p2(d.getUTCSeconds())}${tz === "utc" ? " UTC" : ""}`; }
export const isoUtc = (ms: number): string => new Date(ms).toISOString();

// ---------------------------------------------------------------- the six tiles ----------------------------------------------------------------
export type TileView = { id: string; label: string; value: string; note: string; tone: Tone };
const RANGE_LABEL: Record<Range, string> = { "1h": "1 h", "24h": "24 h", "7d": "7 days", "30d": "30 days", custom: "picked dates" };
export function tilesView(v: View): TileView[] {
  const t = v.tiles, pct = (a: number, b: number) => Math.round((a * 1000) / b) / 10;
  const trend = t.arrivedPrev === 0 && t.arrived === 0 ? "nothing yet" : t.arrivedPrev === 0 ? "new" : Math.abs(t.arrived - t.arrivedPrev) * 10 <= t.arrivedPrev ? "steady" : t.arrived > t.arrivedPrev ? `up ${Math.round(((t.arrived - t.arrivedPrev) * 100) / t.arrivedPrev)}%` : `down ${Math.round(((t.arrivedPrev - t.arrived) * 100) / t.arrivedPrev)}%`;
  const over = t.ratePct !== null && t.ratePct > LIMIT_PCT;
  return [
    { id: "arrived", label: `Arrived, ${RANGE_LABEL[v.range]}`, value: String(t.arrived), note: trend, tone: "blue" },
    { id: "accepted", label: "Accepted", value: t.arrived > 0 ? `${pct(t.accepted, t.arrived)}%` : "—", note: t.arrived > 0 ? `${t.accepted} of ${t.arrived}` : "Nothing arrived yet", tone: "blue" },
    { id: "refused", label: "Refused", value: String(t.refused), note: t.ratePct !== null ? `${t.ratePct}%, limit ${LIMIT_PCT}%` : `limit ${LIMIT_PCT}%`, tone: over ? "red" : "blue" },
    { id: "waiting", label: "Still waiting at sender", value: String(t.waiting), note: t.waiting > 0 && t.oldestWaitingS !== null ? `oldest ${secWords(t.oldestWaitingS)}` : "nothing waits", tone: t.waiting > 0 ? "amber" : "blue" },
    { id: "answer", label: "Answer time, typical", value: t.p50 !== null ? `${t.p50} ms` : "—", note: t.p50 !== null && t.p95 !== null && t.p99 !== null ? `p95 ${t.p95} ms, p99 ${t.p99} ms` : "No answer measured yet", tone: "blue" },
    { id: "since", label: "Since last arrival", value: t.sinceLastS !== null ? secWords(t.sinceLastS) : "—", note: t.sinceLastS !== null ? "quiet alarm at 24 h" : "Nothing has arrived yet", tone: t.sinceLastS !== null && t.sinceLastS > 86400 ? "red" : "blue" },
  ];
}

// ---------------------------------------------------------------- the chart ----------------------------------------------------------------
/** The chart is drawn only when there is enough real traffic to draw (the same small-cell idea as the Reliability tab): below this many arrivals in the chosen time range the screen says so in words and draws nothing (his 9 Dec 2026 word: no fake graph while there are no users). The tiles above stay exact counts. */
export const CHART_MIN = 20;
export const chartTooFew = (n: number): string => `Too few to draw: ${n} ${n === 1 ? "arrival" : "arrivals"} in this time range, the chart needs at least ${CHART_MIN}. The numbers above are exact counts.`;
export type ChartModel = { enough: boolean; seen: number; bars: { acc: number; ref: number; accH: number; refH: number; title: string }[]; runs: string[]; dots: { x: number; y: number }[]; limitY: number; axisMax: number; labels: [string, string, string] };
export function chartModel(v: View, tz: Tz): ChartModel {
  const top = Math.max(1, ...v.series.map((b) => b.acc + b.ref)), rates = v.series.map((b) => (b.acc + b.ref > 0 ? (b.ref * 100) / (b.acc + b.ref) : 0));
  const axisMax = Math.max(20, Math.ceil(Math.max(0, ...rates) / 10) * 10), y = (p: number) => Math.round((92 - (p / axisMax) * 88) * 10) / 10, k = v.series.length || 1;
  const bars = v.series.map((b) => ({ acc: b.acc, ref: b.ref, accH: Math.round((b.acc / top) * 90), refH: Math.round((b.ref / top) * 90), title: `${fmtTime(b.t * 1000, tz === "rel" ? "local" : tz, v.now)}: ${b.acc} accepted${b.ref ? `, ${b.ref} refused` : ""}` }));
  // The refusal rate is drawn only where arrivals really happened: a run of hours that all had arrivals is a line, one lone hour is one dot. Empty hours are never counted as 0 percent and never joined, so one real arrival cannot grow a made-up slope (his 9 Dec 2026 word: no fake graph, only the real one).
  const pts = v.series.map((b, i) => ({ has: b.acc + b.ref > 0, x: Math.round(((i + 0.5) * 240) / k), y: y(rates[i]) })), runs: string[] = [], dots: { x: number; y: number }[] = [];
  for (let i = 0; i < pts.length;) { if (!pts[i].has) { i++; continue; } let j = i; while (j + 1 < pts.length && pts[j + 1].has) j++; if (j > i) runs.push(pts.slice(i, j + 1).map((q) => `${q.x},${q.y}`).join(" ")); else dots.push({ x: pts[i].x, y: pts[i].y }); i = j + 1; }
  const L: Record<Range, [string, string, string]> = { "1h": ["1 h ago", "30 min", "now"], "24h": ["24 h ago", "12 h", "now"], "7d": ["7 days ago", "3 days", "now"], "30d": ["30 days ago", "15 days", "now"], custom: [fmtTime(v.from, "utc", v.now).replace(/ \d\d:\d\d UTC/, ""), "", fmtTime(v.to, "utc", v.now).replace(/ \d\d:\d\d UTC/, "")] };
  const seen = v.tiles.arrived;
  return { enough: seen >= CHART_MIN, seen, bars, runs, dots, limitY: y(LIMIT_PCT), axisMax, labels: L[v.range] };
}

// ---------------------------------------------------------------- alerts ----------------------------------------------------------------
export type AlertView = { id: AlertId; title: string; note: string; label: string; tone: Tone };
export function alertsView(v: View, tz: Tz): AlertView[] {
  const by = Object.fromEntries(v.alerts.map((a) => [a.id, a])) as Record<AlertId, Alert>, at = (ms: number | null) => (ms === null ? "" : inSentence(ms, tz, v.now));
  const r = by.rate, w = by.wait, s = by.silence, k = by.key, ago = (ms: number | null) => (ms === null ? "" : relWords(ms, v.now));
  return [
    { id: "rate", title: `Refusal rate above ${LIMIT_PCT}% for 10 minutes`, note: r.state === "firing" ? `Active since ${at(r.since)}. Shown in Urgent alerts.` : r.arrived > 0 ? `Now ${r.pct ?? 0}% of ${r.arrived} arrivals in the last 10 minutes` : "No arrival in the last 10 minutes", label: r.state === "firing" ? "Firing" : "Fine", tone: r.state === "firing" ? "red" : "blue" },
    { id: "wait", title: "A message waits at the sender over 30 minutes", note: w.oldestS !== null ? `Oldest now ${secWords(w.oldestS)}` : "Nothing waits", label: w.state === "firing" ? "Firing" : "Fine", tone: w.state === "firing" ? "red" : "blue" },
    { id: "silence", title: "Nothing arrives for 24 hours", note: s.lastAt !== null ? `Last arrival ${ago(s.lastAt)}` : "No arrival yet", label: s.state === "firing" ? "Firing" : "Fine", tone: s.state === "firing" ? "red" : "blue" },
    { id: "key", title: "A key is refused even once", note: k.state === "seen" ? `Last seen ${at(k.lastAt)}` : "Not seen in the last 7 days", label: k.state === "seen" ? "Seen" : "Fine", tone: k.state === "seen" ? "amber" : "blue" },
  ];
}
export const activeAlerts = (v: View): number => v.alerts.filter((a) => a.state === "firing").length;

// ---------------------------------------------------------------- problems: state chip, filters, search, journey, timeline, next step ----------------------------------------------------------------
export function chipOf(p: Problem, now?: number): { label: string; tone: Tone } { if (p.state === "trying" && p.seenAt !== null) return STATE_WORDS.seen; if (now !== undefined && isQuiet(p, now)) return QUIET_CHIP; return STATE_WORDS[p.state]; }
export function filterProblems(ps: Problem[], f: FilterId, q: string): Problem[] {
  const n = q.trim().toLowerCase();
  return ps.filter((p) => (f === "all" || (f === "open" && p.state !== "through" && p.seenAt === null) || (f === "ack" && p.seenAt !== null) || (f === "done" && p.state === "through"))
    && (n === "" || `${p.requestId ?? ""} ${p.pk} ${reasonWords(p.why)} ${p.company ?? ""} ${p.keyId} ${p.caseNo ?? ""}`.toLowerCase().includes(n)));
}
export const filterCounts = (ps: Problem[]): Record<FilterId, number> => ({ all: ps.length, open: filterProblems(ps, "open", "").length, ack: filterProblems(ps, "ack", "").length, done: filterProblems(ps, "done", "").length });
export function filterArrivals(as: Arrival[], q: string): Arrival[] { const n = q.trim().toLowerCase(); return n === "" ? as : as.filter((a) => `${a.requestId ?? ""} ${reasonWords(a.why)} ${a.company ?? ""} ${a.keyId} ${a.caseNo ?? ""}`.toLowerCase().includes(n)); }
export const problemTitle = (p: Problem): string => reasonWords(p.why);
export const detailOnly = (p: Problem): string => (p.state === "through" ? `Got through ${longWords(Math.max(0, Math.round((p.lastAt - p.firstAt) / 1000)))} later` : DETAIL_WORDS[p.why] ?? DETAIL_WORDS.refused);
export const problemDetail = (p: Problem): string => `${detailOnly(p)}${p.company ? ` · ${p.company}` : p.requestId ? "" : ` · key ${p.keyId}`}`;
export const sparkHeights = (sp: number[]): number[] => { const m = Math.max(1, ...sp); return sp.map((c) => (c > 0 ? Math.max(30, Math.round((c / m) * 100)) : 8)); };
export type Dot = "blue" | "red" | "violet" | "mute";
export const DOT_COLOR: Record<Dot, string> = { blue: "#6FA6F2", red: "#ff9aa6", violet: "#a78bfa", mute: "#8A93A6" };
/** Inside one problem a time is shown without its day when it falls on the same day as the problem's last arrival (V3 shows 22:31, not Yesterday 22:31). */
export function whenOf(p: Problem, tz: Tz, now: number): (ms: number) => string {
  const day = (ms: number) => fmtTime(ms, tz, now).replace(/\d\d:\d\d.*$/, "");
  return (ms) => (tz !== "rel" && day(ms) === day(p.lastAt) ? fmtTime(ms, tz, now).replace(/^.*?(\d\d:\d\d)/, "$1") : dayless(ms, tz, now));
}
const SHORT_WHY: Record<string, string> = { stale: "too old", key: "key not accepted" };
export function journey(p: Problem, tz: Tz, now: number): { title: string; text: string; dot: Dot; hint?: string }[] {
  const last = p.timeline[p.timeline.length - 1], firstRef = p.timeline.find((x) => x.outcome === "refused") ?? last, way = p.state === "through" ? last : firstRef, at = whenOf(p, tz, now);
  const lag = way ? lagWords(way.ageMs) : "";
  return [
    { title: "Executive Command", text: firstRef ? `Signed ${at(firstRef.sentAt)}` : "Signed", dot: "blue", hint: firstRef ? `Signed at ${exactTime(firstRef.sentAt, tz)}` : undefined },
    { title: "On the way", hint: way ? `Signed ${exactTime(way.sentAt, tz)}, arrived ${exactTime(way.at, tz)}` : undefined, text: way ? (way.why === "stale" ? `${lag}, too slow` : lag) : "—", dot: way && way.why === "stale" ? "red" : "blue" },
    { title: "Hub", text: p.state === "through" ? `Accepted ${at(p.lastAt)}` : `Refused, ${SHORT_WHY[p.why] ?? reasonWords(p.why).toLowerCase()}`, dot: p.state === "through" ? "blue" : p.state === "held" ? "violet" : "red" },
    { title: "Case", text: p.caseNo ?? "Not opened", dot: p.caseNo ? "blue" : "mute" },
  ];
}
const ORD = ["", "First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth", "Tenth", "Eleventh", "Twelfth"];
const FIRST_WORDS: Record<string, string> = { off: "Arrived while the connection was off, refused", key: "First arrival, key not accepted, refused", sig: "First arrival, a signature did not match, refused" };
export function timelineWords(p: Problem, tz: Tz, now: number): { text: string; when: string; dot: Dot; hint?: string }[] {
  const out: { text: string; when: string; dot: Dot; hint?: string }[] = [], T = p.timeline, base = Math.max(0, p.n - T.length), held = p.state === "held", at = whenOf(p, tz, now);
  if (base > 0) out.push({ text: `${base} earlier arrival${base === 1 ? "" : "s"} are in the record, not drawn here`, when: "", dot: "mute" });
  let i = 0;
  while (i < T.length) {
    const e = T[i], num = base + i + 1, last = i === T.length - 1, why = reasonWords(e.why).toLowerCase();
    if (e.outcome === "accepted") { out.push({ text: `${p.why === "off" ? "Connection on. " : ""}Accepted, case opened. Problem closed by itself`, when: at(e.at), dot: "blue" }); i++; continue; }
    if (last && held) { out.push({ text: `${ORD[num] ?? `${num}th`} arrival refused. The sender now holds it`, when: at(e.at), dot: "violet" }); i++; continue; }
    if (e.why === "stale") { out.push({ text: `Arrived ${lagWords(e.ageMs)} after signing, refused`, when: at(e.at), dot: "red" }); i++; continue; }
    if (e.why === "off") { out.push({ text: num === 1 ? FIRST_WORDS.off : "Arrived again, still off, refused", when: at(e.at), dot: "red" }); i++; continue; }
    let j = i; const lim = held ? T.length - 1 : T.length;
    while (j + 1 < lim && T[j + 1].outcome === "refused" && T[j + 1].why === e.why && e.why !== "stale" && e.why !== "off") j++;
    out.push({ text: num === 1 ? FIRST_WORDS[e.why] ?? `First arrival, ${why}, refused` : `Arrival ${num}, ${why}, refused`, when: at(e.at), dot: "red" });
    if (j > i) { const run = j - i; out.push(run === 1 ? { text: `Arrival ${num + 1}, same answer`, when: at(T[j].at), dot: "red" } : { text: `Arrivals ${num + 1} to ${num + run}, same answer`, when: `${at(T[i + 1].at)} to ${at(T[j].at)}`, dot: "red" }); }
    i = j + 1;
  }
  if (isQuiet(p, now)) out.push({ text: "No new try since the last arrival. The Hub only answers; it cannot ask the sender", when: "Now", dot: "mute" });
  else if (p.state === "trying") out.push({ text: "The sender signs a fresh copy and tries again by itself", when: "Next", dot: "amber" as never });
  if (p.seenAt !== null) out.push({ text: `Marked seen by ${p.seenBy ?? "the team"}`, when: at(p.seenAt), dot: "blue" });
  for (const o of out) { const e = T.find((x) => at(x.at) === o.when.split(" to ")[0]); if (e && o.dot !== "mute" && o.when !== "Next") o.hint = `Signed ${exactTime(e.sentAt, tz)}, arrived ${exactTime(e.at, tz)}, ${lagWords(e.ageMs)} later`; }
  return out;
}
export const nextWords = (p: Problem, now?: number): string => (p.state === "through" ? "Done. The case is in Escalations with its answer time running." : `${now !== undefined && isQuiet(p, now) ? "No new arrival has come since this one. " : ""}${NEXT_WORDS[p.why] ?? FALLBACK_NEXT}`);
export type Go = { label: string; path: string };
export function goOf(p: Problem): Go { if (p.state === "through" && p.caseNo) return { label: `Open case ${p.caseNo}`, path: "/dashboard/escalations" }; if (["key", "sig", "off"].includes(p.why)) return { label: "Open Security Vault", path: "/dashboard/security" }; if (p.why === "stale") return { label: "Open Systems, Clock", path: "/dashboard/services" }; return { label: "Open Bridge activity", path: "/dashboard/bridge" }; }
export type SigChip = { label: string; ok: boolean | null; text: string };
export function sigChips(p: Problem | Arrival): SigChip[] {
  const w = (name: string, v: boolean | null) => ({ label: name, ok: v, text: v === true ? `${name} signature right` : v === false ? `${name} signature did not match` : `${name} signature not checked: refused before the check` });
  return [w("Classic", p.edOk), w("Quantum-safe", p.pqOk)];
}
export const canMark = (p: Problem): boolean => p.seenAt === null && p.state !== "through";
export const alertStaysLine = "Marked seen. The alert stays until it is fixed.";
export const recordLine = (p: Problem): string => `#${p.line}, proven`;
export const CHART_TITLE = "Crossings and refusal rate";
export const LEGEND = [{ id: "acc", label: "Accepted", color: "rgba(111,166,242,.5)" }, { id: "ref", label: "Refused", color: "#ff9aa6" }, { id: "rate", label: "Refusal rate", color: "#a78bfa" }, { id: "limit", label: `Alert limit ${LIMIT_PCT}%`, color: "#e6c36a" }] as const;
export const SEARCH_WORDS = "Find by request number, reason or company";
export const alertsChip = (v: View): { label: string; tone: Tone } => { const n = activeAlerts(v); return { label: `${n} active`, tone: n > 0 ? "red" : "blue" }; };
export const tabLabel = (id: "p" | "a" | "v", v: View, views: number): string => `${TABS.find((t) => t.id === id)?.label ?? ""} ${id === "p" ? v.problems.length : id === "a" ? v.tiles.arrived : views}`;

// ---------------------------------------------------------------- keys ----------------------------------------------------------------
export type Cmd = "next" | "prev" | "open" | "ack" | "copy" | "pause";
export function keyCommand(key: string, typing: boolean, mods = false): Cmd | null {
  if (typing || mods) return null;
  switch (key) { case "j": case "J": return "next"; case "k": case "K": return "prev"; case "Enter": return "open"; case "a": case "A": return "ack"; case "c": case "C": return "copy"; case "p": case "P": return "pause"; default: return null; }
}
export const moveIndex = (cur: number, len: number, cmd: "next" | "prev"): number => (len === 0 ? -1 : cmd === "next" ? Math.min(len - 1, cur + 1) : Math.max(0, cur < 0 ? 0 : cur - 1));

// ---------------------------------------------------------------- saved views (this device) and deep link ----------------------------------------------------------------
export const VIEWS_KEY = "anexo.hub.refused.views";
export type SavedView = { name: string; tab: TabId; filter: FilterId; q: string; range: Range; test: boolean };
export type Store = { getItem(k: string): string | null; setItem(k: string, v: string): void };
export function loadViews(s: Store | null): SavedView[] {
  try { const a = JSON.parse(s?.getItem(VIEWS_KEY) ?? "[]"); if (!Array.isArray(a)) return [];
    return a.filter((x): x is SavedView => !!x && typeof x.name === "string" && ["p", "a", "v"].includes(x.tab) && ["all", "open", "ack", "done"].includes(x.filter) && typeof x.q === "string" && ["1h", "24h", "7d", "30d", "custom"].includes(x.range) && typeof x.test === "boolean").slice(0, 12);
  } catch { return []; }
}
export function nameView(v: Omit<SavedView, "name">, existing: SavedView[]): string {
  const base = [v.filter === "all" ? "All problems" : FILTERS.find((f) => f.id === v.filter)?.label ?? "", v.q ? `"${v.q.slice(0, 20)}"` : "", RANGES.find((r) => r.id === v.range)?.label ?? ""].filter(Boolean).join(", ");
  let name = base, i = 2; while (existing.some((e) => e.name === name)) name = `${base} (${i++})`; return name;
}
export function saveView(s: Store | null, v: Omit<SavedView, "name">, existing: SavedView[]): SavedView[] {
  const next = [...existing, { ...v, name: nameView(v, existing) }].slice(-12);
  try { s?.setItem(VIEWS_KEY, JSON.stringify(next)); } catch { /* storage may be blocked: the screen still works without it */ }
  return next;
}
export function dropView(s: Store | null, name: string, existing: SavedView[]): SavedView[] { const next = existing.filter((e) => e.name !== name); try { s?.setItem(VIEWS_KEY, JSON.stringify(next)); } catch { /* same */ } return next; }
export const linkFor = (origin: string, pk: string): string => `${origin}/dashboard/bridge?refused=${encodeURIComponent(pk)}`;
export function pkFromSearch(search: string): string | null { const v = new URLSearchParams(search).get("refused"); return v && /^[A-Za-z0-9_.:-]{3,80}$/.test(v) ? v : null; }

// ---------------------------------------------------------------- exports ----------------------------------------------------------------
/** OWASP CSV injection: a cell that starts with = + - @ tab or CR is prefixed with an apostrophe; every cell is quoted. */
export const csvCell = (v: unknown): string => { let s = v === null || v === undefined ? "" : String(v); if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`; return `"${s.replace(/"/g, '""')}"`; };
const csvRow = (cells: unknown[]): string => cells.map(csvCell).join(",");
export function problemsCsv(ps: Problem[]): string {
  return [csvRow(["Request number", "Company", "Reason", "State", "Times seen", "Refused arrivals", "First seen (UTC)", "Last seen (UTC)", "Seen by", "Case number", "Record line"]),
    ...ps.map((p) => csvRow([p.requestId ?? `key ${p.keyId}`, p.company, reasonWords(p.why), chipOf(p).label, p.n, p.refusedN, isoUtc(p.firstAt), isoUtc(p.lastAt), p.seenBy, p.caseNo, p.line]))].join("\r\n") + "\r\n";
}
export function arrivalsCsv(as: Arrival[]): string {
  return [csvRow(["Record line", "Time (UTC)", "Purpose", "Outcome", "Reason", "Request number", "Company", "Key", "Arrival lag (ms)", "Answer time (ms)", "Classic signature", "Quantum-safe signature", "Case number"]),
    ...as.map((a) => csvRow([a.id, isoUtc(a.at), a.purpose, a.outcome, reasonWords(a.why), a.requestId, a.company, a.keyId, a.ageMs, a.answerMs, a.edOk === null ? "not checked" : a.edOk ? "right" : "no match", a.pqOk === null ? "not checked" : a.pqOk ? "right" : "no match", a.caseNo]))].join("\r\n") + "\r\n";
}
export function listJson(v: View): string {
  return JSON.stringify({ exported_at: isoUtc(v.now), as_of: v.asOf === null ? null : isoUtc(v.asOf), range: v.range, tiles: v.tiles, problems: v.problems.map((p) => ({ request_number: p.requestId, key: p.keyId, company: p.company, reason: p.why, state: chipOf(p).label, times_seen: p.n, refused_arrivals: p.refusedN, first_seen: isoUtc(p.firstAt), last_seen: isoUtc(p.lastAt), seen_by: p.seenBy, case_number: p.caseNo, record_line: p.line })),
    arrivals: v.arrivals.map((a) => ({ record_line: a.id, time: isoUtc(a.at), purpose: a.purpose, outcome: a.outcome, reason: a.why, request_number: a.requestId, company: a.company, key: a.keyId, arrival_lag_ms: a.ageMs, answer_ms: a.answerMs, classic_signature: a.edOk, quantum_safe_signature: a.pqOk, case_number: a.caseNo })) }, null, 2);
}
export type Proof = { lines: unknown[]; count: number; more: boolean; rowsTotal: number; head: string; rule: string; exportedAt: number };
export function parseProof(j: unknown): Proof | null {
  if (!j || typeof j !== "object") return null; const o = j as Record<string, unknown>;
  if (o.why !== "ok" || o.v !== 1 || !Array.isArray(o.lines)) return null;
  const count = num(o.count), total = num(o.rows_total), at = num(o.exported_at), head = txt(o.head, 64) ?? (o.head === "" ? "" : null), rule = txt(o.rule, 1000);
  if (count === null || total === null || at === null || head === null || !rule || o.lines.length !== count) return null;
  return { lines: o.lines, count, more: o.more === true, rowsTotal: total, head, rule, exportedAt: at };
}
export const proofJson = (p: Proof): string => JSON.stringify({ title: "Anexomail Resolution Hub: arrival record proof pack", exported_at: isoUtc(p.exportedAt), lines: p.count, more_lines_exist: p.more, record_lines_total: p.rowsTotal, chain_head: p.head, how_to_check: p.rule, record: p.lines }, null, 2);
export const fileStamp = (ms: number): string => isoUtc(ms).replace(/[:.]/g, "-").slice(0, 19);
const esc = (s: string): string => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
/** The trace picture of one problem as a small SVG (four stops with their words). Text is escaped; colours are the Hub colours. */
export function traceSvg(p: Problem, tz: Tz, now: number): string {
  const j = journey(p, tz, now), W = 760, H = 150, step = W / 4;
  const stops = j.map((s, i) => `<g><circle cx="${i * step + step / 2}" cy="52" r="8" fill="${DOT_COLOR[s.dot]}"/><text x="${i * step + step / 2}" y="86" text-anchor="middle" fill="#E8EEF9" font-size="14" font-family="Inter,Arial,sans-serif" font-weight="600">${esc(s.title)}</text><text x="${i * step + step / 2}" y="108" text-anchor="middle" fill="#9FB3D6" font-size="12" font-family="Inter,Arial,sans-serif">${esc(s.text)}</text></g>`).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="${W}" height="${H}" rx="14" fill="#0A1730"/><line x1="${step / 2}" y1="52" x2="${W - step / 2}" y2="52" stroke="#2c4f93" stroke-width="2"/>${stops}<text x="16" y="136" fill="#9FB3D6" font-size="11" font-family="Inter,Arial,sans-serif">${esc(p.requestId ?? `key ${p.keyId}`)} · ${esc(reasonWords(p.why))} · record line #${p.line}</text></svg>`;
}

// ---------------------------------------------------------------- the past-moment control and the test-traffic switch ----------------------------------------------------------------
export const PAST_PRESETS = [{ id: "15m", label: "15 minutes ago", ms: 15 * 60000 }, { id: "1h", label: "1 hour ago", ms: 3600000 }, { id: "1d", label: "Same time yesterday", ms: 86400000 }] as const;
export const PAST_LIMIT_DAYS = 90;
export const TEST_SWITCH = { label: "Include test traffic", note: "TEST- companies, left out unless this is on" };
export const pastAt = (now: number, id: (typeof PAST_PRESETS)[number]["id"]): number => now - (PAST_PRESETS.find((x) => x.id === id)?.ms ?? 0);
export const pastBounds = (now: number): { min: number; max: number } => ({ min: now - PAST_LIMIT_DAYS * 86400000 + 60000, max: now });
export const pastValid = (ms: number, now: number): boolean => Number.isFinite(ms) && ms >= pastBounds(now).min && ms <= pastBounds(now).max;
export const pastWords = (asOf: number | null, tz: Tz, now: number): string => (asOf === null ? "Showing now. Pick a past moment to see the screen as it stood then (up to 90 days back)." : `Showing the screen as it stood at ${fmtTime(asOf, tz === "rel" ? "local" : tz, now)}. Nothing here changes the record.`);
