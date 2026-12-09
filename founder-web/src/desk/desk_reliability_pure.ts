// ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 6 step 1 U11 (9 Dec 2026): the RELIABILITY tab of the Executive Command link, view model. PURE (no browser, no network, the clock is passed in).
// Input = the answer of POST /desk/v1/bridge/reliability (SQL AD76 fadm_bridge_reliability, Rust bridge_reliability.rs), already verified by the Desk WASM kernel (Rule 52: Ed25519 AND ML-DSA-65). A bad or missing answer is "Data unavailable", never a guess.
// ONE-WAY LAW: this tab only READS. Nothing here calls Executive Command and there is no send-again word.
// STATISTICS LAW (U11-1..U11-27): a number built from too few rows is NOT shown (the Hub says "Too few to show"); zero is data. Percentiles come from the raw rows in the database, they are never averaged here.
// Words follow his law: plain, no invented jargon, no outside product names, the Hub's own ok colour is blue; the sending side is Executive Command; the words founder, owner and administrator never appear on a Hub screen.
import { reasonWords } from "./desk_refused_pure";

export const UNAVAILABLE = "Data unavailable";
export const TOO_FEW = "Too few to show";
export const LIMIT_PCT = 5;
export type WindowId = "24h" | "30d" | "90d";
export type Tone = "red" | "amber" | "violet" | "blue" | "mute";
export type Band = "comfortable" | "tight" | "low" | "over";
export type Verdict = "over" | "under" | "unclear";
export type HybridState = "clean" | "one_half_failing" | "too_few";
export type Pct = { low: number; high: number; level: number };
export type Lat = { n: number; p50: number | null; p95: number | null; p99: number | null };
export type Success = { arrived: number; accepted: number; refused: number; successPct: number | null; refusedPct: number | null; ci: Pct | null; verdict: Verdict | null; limitUsed: number | null; budgetLeftPct: number | null; band: Band | null; requests: number; through: number; neverThrough: number; throughPct: number | null };
export type Hybrid = { alg: string; checked: number; bothOk: number; edOnly: number; pqOnly: number; neither: number; unchecked: number; halfFailureN: number; halfFailurePct: number | null; state: HybridState };
export type Purpose = { arrived: number; accepted: number; refused: number; successPct: number | null; refusedPct: number | null; lagP50: number | null; lagP95: number | null; attemptsAvg: number | null; attemptsMax: number | null };
export type Reason = { why: string; n: number; sharePct: number | null };
export type Point = { t: number; arrived: number; refused: number; ratePct: number | null; p95: number | null; unusualRate: boolean; unusualP95: boolean };
export type Previous = { arrived: number | null; refused: number | null; successPct: number | null; refusedPct: number | null; lagP50: number | null; lagP95: number | null };
export type Frozen = { days: number; firstDay: string | null; lastDay: string | null; head: string; chainOk: boolean; freezingOk: boolean; rule: string };
export type View = {
  now: number; asOf: number | null; test: boolean; window: { name: WindowId; from: number; to: number; bucketS: number; buckets: number };
  success: Success; lag: Lat; answer: Lat; tailRatio: number | null; slowMs: number; slowN: number; slowPct: number | null;
  attempts: { requests: number; avg: number | null; max: number | null; retried: number; retriedPct: number | null }; hybrid: Hybrid;
  quality: { noAnswerTime: number; clockAhead: number; clean: boolean }; perPurpose: Record<"glance" | "escalate", Purpose>; reasons: Reason[];
  waiting: { count: number; oldestS: number | null }; history: Point[]; overLimitBuckets: number; unusualBuckets: number; previous: Previous; minN: { share: number; p50: number; p95: number; p99: number }; frozen: Frozen;
};

// ---------------------------------------------------------------- words (CONFIG: one new line here = one new word) ----------------------------------------------------------------
export const HEAD = { title: "Reliability", line: "How well the link from Executive Command works: how many messages get through, how fast, and how much of the refusal limit is used. Every number is counted from the signed record, nothing here sends anything." };
export const WINDOWS: { id: WindowId; label: string; note: string }[] = [
  { id: "24h", label: "24 hours", note: "One bar per hour" },
  { id: "30d", label: "30 days", note: "One bar per day" },
  { id: "90d", label: "90 days", note: "One bar per day" },
];
export const BAND_WORDS: Record<Band, { label: string; tone: Tone; note: string }> = {
  comfortable: { label: "Comfortable", tone: "blue", note: "More than half of the refusal limit is still free." },
  tight: { label: "Tight", tone: "amber", note: "Between a tenth and a half of the refusal limit is free." },
  low: { label: "Low", tone: "amber", note: "Less than a tenth of the refusal limit is free." },
  over: { label: "Over the limit", tone: "red", note: "More than 5 in 100 arrivals were refused." },
};
export const VERDICT_WORDS: Record<Verdict, { label: string; tone: Tone; note: string }> = {
  over: { label: "Over the limit, even allowing for chance", tone: "red", note: "Even the best case of the 95 in 100 range is above the 5 percent limit." },
  under: { label: "Under the limit, even allowing for chance", tone: "blue", note: "Even the worst case of the 95 in 100 range is below the 5 percent limit." },
  unclear: { label: "Not sure yet", tone: "mute", note: "The 95 in 100 range crosses the limit. More arrivals will settle it." },
};
export const HYBRID_WORDS: Record<HybridState, { label: string; tone: Tone; note: string }> = {
  clean: { label: "Both signatures hold", tone: "blue", note: "Every checked arrival passed the classic signature and the quantum-safe signature." },
  one_half_failing: { label: "One of the two signatures is failing", tone: "red", note: "Some arrivals passed only one of the two signatures. This is the early warning that one half of the pair has a problem." },
  too_few: { label: TOO_FEW, tone: "mute", note: "Not enough checked arrivals in this window to judge." },
};
export const QUALITY_WORDS = {
  clean: "Every counted line has what the numbers need.",
  noAnswer: "accepted arrivals have no recorded answer time, so they are left out of the answer speed",
  ahead: "arrivals say they were sent after they arrived (a clock difference), so they count as zero delay",
};
export const PURPOSE_WORDS: Record<string, string> = { glance: "Daily glance", escalate: "Escalation" };
export const NOTES = [
  "Delay = from the moment Executive Command signed a message to the moment the Hub received it. Answer speed = how long the Hub took to answer.",
  "Percentiles are counted from every single row, never averaged. p95 means: 95 in 100 were this fast or faster.",
  "A number from too few rows is not shown, because one bad arrival would make it jump. Zero is a real number and is shown.",
  "History starts when the link's record began. Days before that show zero, not a gap.",
];
export const FOOT = "One layout for phone, tablet and laptop. The Hub only answers, it never calls Executive Command.";

export const errorWords = (status: number): string =>
  status === 403 ? "You do not have access to this page." : status === 429 ? "Too many requests. Wait a moment and open this page again." : UNAVAILABLE + ". The Hub could not give a verified answer, so nothing is shown.";

// ---------------------------------------------------------------- parse (closed shape, strict) ----------------------------------------------------------------
const num = (v: unknown): number | null => (typeof v === "number" && Number.isFinite(v) ? v : null);
const int = (v: unknown): number | null => (typeof v === "number" && Number.isInteger(v) && v >= 0 ? v : null);
const txt = (v: unknown, max = 200): string | null => (typeof v === "string" && v.length > 0 && v.length <= max ? v : null);
const rec = (v: unknown): Record<string, unknown> | null => (v && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : null);
const BANDS: string[] = ["comfortable", "tight", "low", "over"], VERDICTS: string[] = ["over", "under", "unclear"], HSTATES: string[] = ["clean", "one_half_failing", "too_few"];

function parseLat(v: unknown): Lat | null {
  const o = rec(v); if (!o) return null; const n = int(o.n); if (n === null) return null;
  for (const k of ["p50_ms", "p95_ms", "p99_ms"]) if (o[k] !== null && num(o[k]) === null) return null;
  return { n, p50: num(o.p50_ms), p95: num(o.p95_ms), p99: num(o.p99_ms) };
}
function parsePurpose(v: unknown): Purpose | null {
  const o = rec(v); if (!o) return null; const a = int(o.arrived), c = int(o.accepted), r = int(o.refused); if (a === null || c === null || r === null) return null;
  return { arrived: a, accepted: c, refused: r, successPct: num(o.success_pct), refusedPct: num(o.refused_pct), lagP50: num(o.lag_p50_ms), lagP95: num(o.lag_p95_ms), attemptsAvg: num(o.attempts_avg), attemptsMax: num(o.attempts_max) };
}
export function parseReliability(j: unknown): View | null {
  const o = rec(j); if (!o || o.why !== "ok" || o.v !== 1 || typeof o.test !== "boolean") return null;
  const now = num(o.now), w = rec(o.window), s = rec(o.success), l = rec(o.latency), at = rec(o.attempts), h = rec(o.hybrid), q = rec(o.quality), pp = rec(o.per_purpose), wt = rec(o.waiting), pv = rec(o.previous), mn = rec(o.min_n), fz = rec(o.frozen);
  if (now === null || !w || !s || !l || !at || !h || !q || !pp || !wt || !pv || !mn || !fz || !Array.isArray(o.history) || !Array.isArray(o.reasons)) return null;
  const wname = w.name as WindowId, wf = num(w.from), wto = num(w.to), bs = int(w.bucket_s), nb = int(w.buckets);
  if (!["24h", "30d", "90d"].includes(wname) || wf === null || wto === null || bs === null || nb === null) return null;
  const arrived = int(s.arrived), accepted = int(s.accepted), refused = int(s.refused), rq = rec(s.requests);
  if (arrived === null || accepted === null || refused === null || !rq || accepted + refused !== arrived) return null;
  const rTotal = int(rq.total), rThrough = int(rq.through), rNever = int(rq.never_through);
  if (rTotal === null || rThrough === null || rNever === null || rThrough + rNever !== rTotal) return null;
  const ciO = s.refused_ci === null ? null : rec(s.refused_ci);
  if (s.refused_ci !== null && !ciO) return null;
  const ci: Pct | null = ciO ? { low: num(ciO.low) ?? NaN, high: num(ciO.high) ?? NaN, level: num(ciO.level) ?? NaN } : null; if (ci && (Number.isNaN(ci.low) || Number.isNaN(ci.high) || Number.isNaN(ci.level))) return null;
  if (s.limit_verdict !== null && !VERDICTS.includes(s.limit_verdict as string)) return null; if (s.band !== null && !BANDS.includes(s.band as string)) return null;
  const success: Success = { arrived, accepted, refused, successPct: num(s.success_pct), refusedPct: num(s.refused_pct), ci, verdict: s.limit_verdict as Verdict | null, limitUsed: num(s.limit_used), budgetLeftPct: num(s.budget_left_pct), band: s.band as Band | null, requests: rTotal, through: rThrough, neverThrough: rNever, throughPct: num(rq.through_pct) };
  const lag = parseLat(l.lag), answer = parseLat(l.answer), slowMs = int(l.slow_ms), slowN = int(l.slow_n); if (!lag || !answer || slowMs === null || slowN === null) return null;
  const aRq = int(at.requests), aRetried = int(at.retried); if (aRq === null || aRetried === null) return null;
  const hAlg = txt(h.alg, 60), hChecked = int(h.checked), hBoth = int(h.both_ok), hEd = int(h.ed_only), hPq = int(h.pq_only), hNone = int(h.neither), hUn = int(h.unchecked), hHalf = int(h.half_failure_n);
  if (!hAlg || hChecked === null || hBoth === null || hEd === null || hPq === null || hNone === null || hUn === null || hHalf === null || !HSTATES.includes(h.state as string) || hHalf !== hEd + hPq) return null;
  const nA = int(q.accepted_without_answer_time), cA = int(q.clock_ahead); if (nA === null || cA === null || typeof q.clean !== "boolean") return null;
  const g = parsePurpose(pp.glance), e = parsePurpose(pp.escalate); if (!g || !e) return null;
  const wc = int(wt.count); if (wc === null) return null;
  const reasons: Reason[] = []; for (const x of o.reasons) { const r = rec(x); const why = r ? txt(r.why, 40) : null, n = r ? int(r.n) : null; if (!r || !why || n === null) return null; reasons.push({ why, n, sharePct: num(r.share_pct) }); }
  const history: Point[] = []; for (const x of o.history) { const r = rec(x); const t = r ? num(r.t) : null, a = r ? int(r.arrived) : null, f = r ? int(r.refused) : null; if (!r || t === null || a === null || f === null || f > a || typeof r.unusual_rate !== "boolean" || typeof r.unusual_p95 !== "boolean") return null; history.push({ t, arrived: a, refused: f, ratePct: num(r.rate_pct), p95: num(r.p95_ms), unusualRate: r.unusual_rate, unusualP95: r.unusual_p95 }); }
  if (history.length !== nb) return null;
  const ob = int(o.over_limit_buckets), ub = int(o.unusual_buckets); if (ob === null || ub === null) return null;
  const mShare = int(mn.share), m50 = int(mn.p50), m95 = int(mn.p95), m99 = int(mn.p99); if (mShare === null || m50 === null || m95 === null || m99 === null) return null;
  const fDays = int(fz.days), fHead = txt(fz.head, 64); if (fDays === null || !fHead || typeof fz.chain_ok !== "boolean" || typeof fz.freezing_ok !== "boolean") return null;
  return {
    now, asOf: num(o.as_of), test: o.test, window: { name: wname, from: wf, to: wto, bucketS: bs, buckets: nb }, success, lag, answer, tailRatio: num(l.tail_ratio), slowMs, slowN, slowPct: num(l.slow_pct),
    attempts: { requests: aRq, avg: num(at.avg), max: num(at.max), retried: aRetried, retriedPct: num(at.retried_pct) },
    hybrid: { alg: hAlg, checked: hChecked, bothOk: hBoth, edOnly: hEd, pqOnly: hPq, neither: hNone, unchecked: hUn, halfFailureN: hHalf, halfFailurePct: num(h.half_failure_pct), state: h.state as HybridState },
    quality: { noAnswerTime: nA, clockAhead: cA, clean: q.clean }, perPurpose: { glance: g, escalate: e }, reasons,
    waiting: { count: wc, oldestS: num(wt.oldest_s) }, history, overLimitBuckets: ob, unusualBuckets: ub,
    previous: { arrived: num(pv.arrived), refused: num(pv.refused), successPct: num(pv.success_pct), refusedPct: num(pv.refused_pct), lagP50: num(pv.lag_p50_ms), lagP95: num(pv.lag_p95_ms) },
    minN: { share: mShare, p50: m50, p95: m95, p99: m99 },
    frozen: { days: fDays, firstDay: txt(fz.first_day, 12), lastDay: txt(fz.last_day, 12), head: fHead, chainOk: fz.chain_ok, freezingOk: fz.freezing_ok, rule: txt(fz.rule, 200) ?? "" },
  };
}

// ---------------------------------------------------------------- numbers as words ----------------------------------------------------------------
export function fmtMs(ms: number | null): string {
  if (ms === null) return TOO_FEW; if (ms < 1000) return `${Math.round(ms)} ms`; if (ms < 60000) return `${(ms / 1000).toFixed(ms < 10000 ? 2 : 1)} s`; return `${(ms / 60000).toFixed(1)} min`;
}
export const fmtPct = (p: number | null): string => (p === null ? TOO_FEW : `${p % 1 === 0 ? p.toFixed(0) : p.toFixed(1)}%`);
export const fmtCount = (n: number): string => n.toLocaleString("en-GB");
export function fmtSeconds(s: number | null): string { if (s === null) return "none"; if (s < 90) return `${s} s`; if (s < 5400) return `${Math.round(s / 60)} min`; if (s < 172800) return `${(s / 3600).toFixed(1)} h`; return `${Math.round(s / 86400)} days`; }
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], p2 = (n: number) => String(n).padStart(2, "0");
export function fmtMoment(ms: number, utc: boolean): string { const d = new Date(ms); return utc ? `${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]} ${p2(d.getUTCHours())}:${p2(d.getUTCMinutes())} UTC` : `${d.getDate()} ${MONTHS[d.getMonth()]} ${p2(d.getHours())}:${p2(d.getMinutes())}`; }
export function fmtBucket(tSec: number, bucketS: number, utc: boolean): string { const d = new Date(tSec * 1000); const day = utc ? `${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]}` : `${d.getDate()} ${MONTHS[d.getMonth()]}`; return bucketS < 86400 ? `${day} ${utc ? p2(d.getUTCHours()) : p2(d.getHours())}:00${utc ? " UTC" : ""}` : day; }

// ---------------------------------------------------------------- tiles ----------------------------------------------------------------
export type Tile = { id: string; label: string; value: string; note: string; tone: Tone };
export function deltaWords(now: number | null, before: number | null, unit: "pct" | "ms"): string {
  if (now === null || before === null) return "No comparison yet";
  const d = now - before; if (Math.abs(d) < (unit === "pct" ? 0.05 : 1)) return "Same as the window before";
  const w = unit === "pct" ? `${Math.abs(d).toFixed(1)} points` : fmtMs(Math.abs(d)); return `${d > 0 ? "Up" : "Down"} ${w} on the window before`;
}
export function tilesView(v: View): Tile[] {
  const s = v.success, b = s.band ? BAND_WORDS[s.band] : null;
  return [
    { id: "success", label: "Got through", value: fmtPct(s.successPct), note: `${fmtCount(s.accepted)} of ${fmtCount(s.arrived)} arrivals accepted · ${deltaWords(s.successPct, v.previous.successPct, "pct")}`, tone: s.successPct === null ? "mute" : "blue" },
    { id: "budget", label: "Refusal limit left", value: s.budgetLeftPct === null ? TOO_FEW : `${s.budgetLeftPct}%`, note: b ? `${b.label}. ${b.note}` : `Needs at least ${v.minN.share} arrivals`, tone: b ? b.tone : "mute" },
    { id: "p50", label: "Typical delay (p50)", value: fmtMs(v.lag.p50), note: `Half of the messages arrived this fast or faster · ${deltaWords(v.lag.p50, v.previous.lagP50, "ms")}`, tone: v.lag.p50 === null ? "mute" : "blue" },
    { id: "p95", label: "Slow end (p95)", value: fmtMs(v.lag.p95), note: v.lag.p95 === null ? `Needs at least ${v.minN.p95} accepted arrivals` : `95 in 100 arrived this fast or faster · ${deltaWords(v.lag.p95, v.previous.lagP95, "ms")}`, tone: v.lag.p95 === null ? "mute" : "blue" },
    { id: "waiting", label: "Waiting to get through", value: fmtCount(v.waiting.count), note: v.waiting.count === 0 ? "Nothing is waiting" : `Oldest has waited ${fmtSeconds(v.waiting.oldestS)}`, tone: v.waiting.count === 0 ? "blue" : "amber" },
  ];
}
export function successLines(v: View): { head: string; tone: Tone; note: string; range: string } {
  const s = v.success, vd = s.verdict ? VERDICT_WORDS[s.verdict] : null;
  return {
    head: s.refusedPct === null ? `Refusal rate: ${TOO_FEW}` : `Refusal rate: ${fmtPct(s.refusedPct)} of ${fmtCount(s.arrived)} arrivals`, tone: vd ? vd.tone : "mute",
    note: vd ? `${vd.label}. ${vd.note}` : `Needs at least ${v.minN.share} arrivals before a rate is shown.`,
    range: s.ci ? `95 in 100 range: ${s.ci.low}% to ${s.ci.high}%` : "No range shown",
  };
}
export function requestLine(v: View): string {
  const s = v.success; if (s.requests === 0) return "No request numbers in this window.";
  return `${fmtCount(s.through)} of ${fmtCount(s.requests)} requests got through${s.throughPct === null ? "" : ` (${fmtPct(s.throughPct)})`}${s.neverThrough > 0 ? `; ${fmtCount(s.neverThrough)} never did in this window` : ""}. A request refused and later accepted counts once.`;
}
export function attemptsLine(v: View): string {
  const a = v.attempts; if (a.requests === 0) return "No requests yet.";
  return `${fmtCount(a.retried)} of ${fmtCount(a.requests)} requests needed more than one try${a.retriedPct === null ? "" : ` (${fmtPct(a.retriedPct)})`}. Most tries for one request: ${a.max ?? "none"}${a.avg === null ? "" : `; average ${a.avg}`}.`;
}
export type LatRow = { label: string; lag: string; answer: string };
export function latencyRows(v: View): LatRow[] {
  return [{ label: "Typical (p50)", lag: fmtMs(v.lag.p50), answer: fmtMs(v.answer.p50) }, { label: "Slow end (p95)", lag: fmtMs(v.lag.p95), answer: fmtMs(v.answer.p95) }, { label: "Worst 1 in 100 (p99)", lag: fmtMs(v.lag.p99), answer: fmtMs(v.answer.p99) }];
}
export function latencyNotes(v: View): string[] {
  const out: string[] = [];
  if (v.tailRatio !== null) out.push(`The worst 1 in 100 takes ${v.tailRatio} times as long as a typical one.`);
  out.push(v.slowPct === null ? `Slower than ${v.slowMs / 1000} s: ${TOO_FEW}.` : `Slower than ${v.slowMs / 1000} s: ${fmtCount(v.slowN)} (${fmtPct(v.slowPct)}).`);
  if (v.lag.p95 === null && v.lag.n < v.minN.p95) out.push(`The slow end needs at least ${v.minN.p95} accepted arrivals, the worst 1 in 100 needs ${v.minN.p99}.`);
  return out;
}
export function hybridView(v: View): { label: string; tone: Tone; note: string; rows: { label: string; n: number }[] } {
  const h = v.hybrid, w = HYBRID_WORDS[h.state];
  return { label: w.label, tone: w.tone, note: h.state === "one_half_failing" ? `${w.note} ${fmtCount(h.halfFailureN)} of ${fmtCount(h.checked)} checked arrivals (${fmtPct(h.halfFailurePct)}).` : w.note,
    rows: [{ label: "Both signatures passed", n: h.bothOk }, { label: "Only the classic signature passed", n: h.edOnly }, { label: "Only the quantum-safe signature passed", n: h.pqOnly }, { label: "Neither passed", n: h.neither }, { label: "Not checked (refused before the check)", n: h.unchecked }] };
}
export function qualityLines(v: View): string[] {
  const q = v.quality; if (q.clean) return [QUALITY_WORDS.clean];
  const out: string[] = []; if (q.noAnswerTime > 0) out.push(`${fmtCount(q.noAnswerTime)} ${QUALITY_WORDS.noAnswer}.`); if (q.clockAhead > 0) out.push(`${fmtCount(q.clockAhead)} ${QUALITY_WORDS.ahead}.`); return out;
}
export type PurposeRow = { id: string; label: string; arrived: number; success: string; refused: string; p50: string; p95: string; tries: string };
export function purposeRows(v: View): PurposeRow[] {
  return (["glance", "escalate"] as const).map((id) => { const p = v.perPurpose[id]; return { id, label: PURPOSE_WORDS[id], arrived: p.arrived, success: fmtPct(p.successPct), refused: fmtPct(p.refusedPct), p50: fmtMs(p.lagP50), p95: fmtMs(p.lagP95), tries: id === "escalate" ? (p.attemptsMax === null ? "none" : `up to ${p.attemptsMax}${p.attemptsAvg === null ? "" : `, average ${p.attemptsAvg}`}`) : "one each" }; });
}
export function reasonRows(v: View): { why: string; label: string; n: number; share: string }[] { return v.reasons.map((r) => ({ why: r.why, label: reasonWords(r.why), n: r.n, share: fmtPct(r.sharePct) })); }

// ---------------------------------------------------------------- history chart ----------------------------------------------------------------
export type Bar = { t: number; arrivedH: number; refusedH: number; over: boolean; unusual: boolean; title: string };
export function chartBars(v: View, utc: boolean): { bars: Bar[]; max: number; limitNote: string } {
  const max = Math.max(1, ...v.history.map((p) => p.arrived));
  const bars = v.history.map((p) => {
    const over = p.ratePct !== null && p.ratePct > LIMIT_PCT, unusual = p.unusualRate || p.unusualP95;
    const parts = [fmtBucket(p.t, v.window.bucketS, utc), `${p.arrived} arrived, ${p.refused} refused`, p.ratePct === null ? `refusal rate: ${TOO_FEW}` : `refusal rate ${fmtPct(p.ratePct)}`, p.p95 === null ? `slow end: ${TOO_FEW}` : `slow end ${fmtMs(p.p95)}`];
    if (p.unusualRate) parts.push("unusual refusal rate for this window"); if (p.unusualP95) parts.push("unusual slow end for this window");
    return { t: p.t, arrivedH: Math.round(((p.arrived - p.refused) / max) * 100), refusedH: Math.round((p.refused / max) * 100), over, unusual, title: parts.join(" · ") };
  });
  const limitNote = v.overLimitBuckets === 0 ? `No ${v.window.bucketS < 86400 ? "hour" : "day"} went over the ${LIMIT_PCT}% limit.` : `${v.overLimitBuckets} ${v.window.bucketS < 86400 ? "hour" : "day"}${v.overLimitBuckets === 1 ? "" : "s"} went over the ${LIMIT_PCT}% limit.`;
  return { bars, max, limitNote };
}
export type P95Bar = { t: number; h: number; has: boolean; unusual: boolean };
/** The slow end (p95) of every bucket as a bar height in percent of the highest one; a bucket without enough accepted arrivals has no bar (has = false), it is not drawn as zero. */
export function p95Bars(v: View): P95Bar[] {
  const m = Math.max(1, ...v.history.map((p) => p.p95 ?? 0));
  return v.history.map((p) => ({ t: p.t, h: p.p95 === null ? 0 : Math.max(2, Math.round((p.p95 / m) * 100)), has: p.p95 !== null, unusual: p.unusualP95 }));
}
export type TableRow = { when: string; arrived: number; refused: number; rate: string; p95: string; mark: string };
export function tableRows(v: View, utc: boolean): TableRow[] {
  return v.history.map((p) => ({ when: fmtBucket(p.t, v.window.bucketS, utc), arrived: p.arrived, refused: p.refused, rate: fmtPct(p.ratePct), p95: fmtMs(p.p95), mark: [p.ratePct !== null && p.ratePct > LIMIT_PCT ? "over the limit" : "", p.unusualRate || p.unusualP95 ? "unusual" : ""].filter(Boolean).join(", ") }));
}
export const chartLabel = (v: View): string => `Bar chart, ${v.history.length} ${v.window.bucketS < 86400 ? "hours" : "days"}. ${chartBars(v, true).limitNote} ${unusualLine(v)}`;
export const unusualLine = (v: View): string =>
  v.history.length < 7 ? "Unusual points need at least 7 buckets to compare." : v.unusualBuckets === 0 ? "No bucket stands out from the rest of this window." : `${v.unusualBuckets} bucket${v.unusualBuckets === 1 ? "" : "s"} stand out from the rest of this window (marked on the chart). Only the upward side counts.`;

// ---------------------------------------------------------------- the frozen days and their proof ----------------------------------------------------------------
export function frozenView(v: View): { state: string; tone: Tone; lines: string[]; head: string } {
  const f = v.frozen;
  if (!f.chainOk) return { state: "The saved days do not check out", tone: "red", lines: ["The chain of saved days failed its own check. Tell the team that keeps the records before anyone relies on these numbers."], head: f.head };
  return {
    state: f.days === 0 ? "No day saved yet" : "Saved days check out", tone: f.days === 0 ? "mute" : "blue",
    lines: [f.days === 0 ? "A day is saved once it is over. The first one appears after midnight UTC." : `${fmtCount(f.days)} finished day${f.days === 1 ? "" : "s"} saved, ${f.firstDay} to ${f.lastDay}. Each saved day is chained to the one before it and can never be changed.`, f.freezingOk ? "Saving finished days is working." : "Saving finished days did not complete just now. It tries again on the next open."],
    head: f.head,
  };
}
export const shortHead = (h: string): string => (h.length <= 24 ? h : `${h.slice(0, 12)}…${h.slice(-8)}`);

// ---------------------------------------------------------------- request body ----------------------------------------------------------------
export const AS_OF_MAX_DAYS = 90;
export function requestBody(window: WindowId, test: boolean, asOf: number | null, now: number): Record<string, unknown> | null {
  if (!["24h", "30d", "90d"].includes(window)) return null;
  const b: Record<string, unknown> = { window, test };
  if (asOf !== null) { if (!Number.isFinite(asOf) || asOf > now || asOf < now - AS_OF_MAX_DAYS * 86400000) return null; b.as_of = Math.floor(asOf); }
  return b;
}
