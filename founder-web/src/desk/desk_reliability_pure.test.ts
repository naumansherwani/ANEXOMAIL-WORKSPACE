import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import * as P from "./desk_reliability_pure";

const NOW = Date.UTC(2026, 11, 9, 0, 0, 0);
const lat = (o: Record<string, unknown> = {}) => ({ n: 90, p50_ms: 120, p95_ms: 640, p99_ms: 2100, ...o });
const purpose = (o: Record<string, unknown> = {}) => ({ arrived: 60, accepted: 57, refused: 3, success_pct: 95, refused_pct: 5, lag_p50_ms: 110, lag_p95_ms: 600, answers: 57, attempts_avg: null, attempts_max: null, ...o });
const point = (i: number, o: Record<string, unknown> = {}) => ({ t: NOW / 1000 - (24 - i) * 3600, arrived: 10, refused: 0, rate_pct: 0, p95_ms: null, unusual_rate: false, unusual_p95: false, ...o });
const base = (o: Record<string, unknown> = {}) => ({
  why: "ok", v: 1, now: NOW, as_of: null, test: false, window: { name: "24h", from: NOW - 86400000, to: NOW, bucket_s: 3600, buckets: 24 },
  success: { arrived: 100, accepted: 96, refused: 4, success_pct: 96, refused_pct: 4, refused_ci: { low: 1.6, high: 9.8, level: 95 }, limit_verdict: "unclear", limit_pct: 5, limit_used: 0.8, budget_left_pct: 20, band: "tight", requests: { total: 50, through: 48, never_through: 2, through_pct: 96 } },
  latency: { lag: lat(), answer: lat({ p50_ms: 8, p95_ms: 20, p99_ms: 31 }), tail_ratio: 17.5, slow_ms: 5000, slow_n: 2, slow_pct: 2.1 },
  attempts: { requests: 50, avg: 1.2, max: 3, retried: 6, retried_pct: 12 },
  hybrid: { alg: "id-MLDSA65-Ed25519-SHA512", checked: 100, both_ok: 100, ed_only: 0, pq_only: 0, neither: 0, unchecked: 0, half_failure_n: 0, half_failure_pct: 0, state: "clean" },
  quality: { accepted_without_answer_time: 0, clock_ahead: 0, clean: true },
  per_purpose: { glance: purpose(), escalate: purpose({ attempts_avg: 1.2, attempts_max: 3 }) },
  reasons: [{ why: "stale", n: 3, share_pct: 75 }, { why: "key", n: 1, share_pct: 25 }],
  waiting: { count: 0, oldest_s: null },
  history: Array.from({ length: 24 }, (_, i) => point(i)), over_limit_buckets: 0, unusual_buckets: 0,
  previous: { arrived: 90, refused: 3, success_pct: 96.7, refused_pct: 3.3, lag_p50_ms: 100, lag_p95_ms: 700 },
  min_n: { share: 3, p50: 3, p95: 20, p99: 100 },
  frozen: { days: 3, first_day: "2026-12-06", last_day: "2026-12-08", head: "ab".repeat(32), chain_ok: true, freezing_ok: true, rule: "RFC 9162 section 2.1.1 on SHA-256, leaf = row_hash" }, ...o,
});

describe("parseReliability", () => {
  test("accepts a closed shape", () => { const v = P.parseReliability(base()); expect(v).not.toBeNull(); expect(v!.success.accepted).toBe(96); expect(v!.history.length).toBe(24); expect(v!.perPurpose.escalate.attemptsMax).toBe(3); });
  test("refuses a wrong why, version, junk and missing parts", () => {
    expect(P.parseReliability(null)).toBeNull(); expect(P.parseReliability([])).toBeNull(); expect(P.parseReliability(base({ why: "not_staff" }))).toBeNull(); expect(P.parseReliability(base({ v: 2 }))).toBeNull();
    expect(P.parseReliability(base({ history: [] }))).toBeNull(); expect(P.parseReliability(base({ window: { name: "9y", from: 1, to: 2, bucket_s: 3600, buckets: 24 } }))).toBeNull();
    expect(P.parseReliability(base({ per_purpose: { glance: purpose() } }))).toBeNull(); expect(P.parseReliability(base({ frozen: { days: 1 } }))).toBeNull();
  });
  test("refuses numbers that do not add up (a lying answer is not drawn)", () => {
    const s = base().success;
    expect(P.parseReliability(base({ success: { ...s, accepted: 90 } }))).toBeNull();
    expect(P.parseReliability(base({ success: { ...s, requests: { total: 50, through: 40, never_through: 2, through_pct: 80 } } }))).toBeNull();
    expect(P.parseReliability(base({ hybrid: { ...base().hybrid, half_failure_n: 5 } }))).toBeNull();
    expect(P.parseReliability(base({ history: [point(0, { arrived: 3, refused: 9 })].concat(Array.from({ length: 23 }, (_, i) => point(i + 1))) }))).toBeNull();
    expect(P.parseReliability(base({ success: { ...s, band: "great" } }))).toBeNull(); expect(P.parseReliability(base({ success: { ...s, limit_verdict: "fine" } }))).toBeNull();
  });
  test("a null number stays null: too few is not zero", () => {
    const v = P.parseReliability(base({ success: { ...base().success, success_pct: null, refused_pct: null, refused_ci: null, limit_verdict: null, limit_used: null, budget_left_pct: null, band: null }, latency: { ...base().latency, lag: lat({ p50_ms: null, p95_ms: null, p99_ms: null }) } }))!;
    expect(v.success.successPct).toBeNull(); expect(v.success.ci).toBeNull(); expect(v.lag.p50).toBeNull();
  });
});

describe("too few is words, zero is a number", () => {
  test("null shows the too-few sentence, zero shows 0", () => { expect(P.fmtMs(null)).toBe(P.TOO_FEW); expect(P.fmtPct(null)).toBe(P.TOO_FEW); expect(P.fmtPct(0)).toBe("0%"); expect(P.fmtMs(0)).toBe("0 ms"); });
  test("milliseconds read as people read them", () => { expect(P.fmtMs(640)).toBe("640 ms"); expect(P.fmtMs(2100)).toBe("2.10 s"); expect(P.fmtMs(12500)).toBe("12.5 s"); expect(P.fmtMs(90000)).toBe("1.5 min"); });
  test("tiles with nothing measured say so, never a made-up number", () => {
    const v = P.parseReliability(base({ success: { arrived: 2, accepted: 2, refused: 0, success_pct: null, refused_pct: null, refused_ci: null, limit_verdict: null, limit_pct: 5, limit_used: null, budget_left_pct: null, band: null, requests: { total: 2, through: 2, never_through: 0, through_pct: null } }, latency: { ...base().latency, lag: lat({ n: 2, p50_ms: null, p95_ms: null, p99_ms: null }) } }))!;
    const t = P.tilesView(v); expect(t.find((x) => x.id === "success")!.value).toBe(P.TOO_FEW); expect(t.find((x) => x.id === "budget")!.value).toBe(P.TOO_FEW); expect(t.find((x) => x.id === "p95")!.value).toBe(P.TOO_FEW);
    expect(P.successLines(v).note).toContain("at least 3 arrivals");
  });
});

describe("the budget, the range and the verdict", () => {
  test("the four budget words", () => { expect(Object.keys(P.BAND_WORDS)).toEqual(["comfortable", "tight", "low", "over"]); expect(P.BAND_WORDS.over.tone).toBe("red"); });
  test("tiles carry the comparison with the window before", () => {
    const t = P.tilesView(P.parseReliability(base())!); expect(t.length).toBe(5);
    expect(t.find((x) => x.id === "p50")!.note).toContain("Up 20 ms"); expect(t.find((x) => x.id === "p95")!.note).toContain("Down 60 ms"); expect(t.find((x) => x.id === "success")!.note).toContain("Down 0.7 points");
  });
  test("the range and the verdict are named in words", () => {
    const l = P.successLines(P.parseReliability(base())!); expect(l.range).toBe("95 in 100 range: 1.6% to 9.8%"); expect(l.note).toContain("Not sure yet");
    const over = P.parseReliability(base({ success: { ...base().success, limit_verdict: "over" } }))!; expect(P.successLines(over).tone).toBe("red");
  });
  test("a request refused and then accepted is one request", () => { expect(P.requestLine(P.parseReliability(base())!)).toContain("48 of 50 requests got through"); expect(P.requestLine(P.parseReliability(base())!)).toContain("counts once"); });
});

describe("the hybrid halves", () => {
  test("one failing half is called out by name", () => {
    const h = P.parseReliability(base({ hybrid: { ...base().hybrid, both_ok: 96, ed_only: 4, half_failure_n: 4, half_failure_pct: 4, state: "one_half_failing" } }))!; const w = P.hybridView(h);
    expect(w.label).toBe("One of the two signatures is failing"); expect(w.tone).toBe("red"); expect(w.note).toContain("4 of 100"); expect(w.rows[1].n).toBe(4);
  });
  test("clean and too few", () => { expect(P.hybridView(P.parseReliability(base())!).label).toBe("Both signatures hold"); expect(P.HYBRID_WORDS.too_few.label).toBe(P.TOO_FEW); });
});

describe("history chart", () => {
  test("one bar per bucket, unusual marked, limit line in words", () => {
    const hist = Array.from({ length: 24 }, (_, i) => point(i, i === 9 ? { arrived: 20, refused: 8, rate_pct: 40, unusual_rate: true } : {}));
    const v = P.parseReliability(base({ history: hist, over_limit_buckets: 1, unusual_buckets: 1 }))!; const c = P.chartBars(v, true);
    expect(c.bars.length).toBe(24); expect(c.bars[9].over).toBe(true); expect(c.bars[9].unusual).toBe(true); expect(c.bars[0].over).toBe(false); expect(c.max).toBe(20);
    expect(c.bars[9].title).toContain("unusual refusal rate"); expect(c.limitNote).toBe("1 hour went over the 5% limit."); expect(P.unusualLine(v)).toContain("1 bucket stand");
  });
  test("an empty bucket is a bar of zero, not a hole", () => { const v = P.parseReliability(base({ history: Array.from({ length: 24 }, (_, i) => point(i, { arrived: 0, rate_pct: null })) }))!; const c = P.chartBars(v, false); expect(c.bars.every((b) => b.arrivedH === 0 && b.refusedH === 0)).toBe(true); expect(c.limitNote).toContain("No hour"); });
});

describe("saved days and their proof", () => {
  test("a good chain and a broken chain", () => {
    expect(P.frozenView(P.parseReliability(base())!).state).toBe("Saved days check out");
    const bad = P.parseReliability(base({ frozen: { ...base().frozen, chain_ok: false } }))!; expect(P.frozenView(bad).tone).toBe("red");
    const none = P.parseReliability(base({ frozen: { ...base().frozen, days: 0, first_day: null, last_day: null } }))!; expect(P.frozenView(none).state).toBe("No day saved yet");
  });
  test("the long head is shortened for the screen only", () => { expect(P.shortHead("ab".repeat(32))).toBe("abababababab…abababab"); expect(P.shortHead("abc")).toBe("abc"); });
});

describe("request body and the words of a bad answer", () => {
  test("a closed body, as_of inside 90 days and never in the future", () => {
    expect(P.requestBody("24h", false, null, NOW)).toEqual({ window: "24h", test: false });
    expect(P.requestBody("30d", true, NOW - 3600000, NOW)).toEqual({ window: "30d", test: true, as_of: NOW - 3600000 });
    expect(P.requestBody("90d", false, NOW + 1, NOW)).toBeNull(); expect(P.requestBody("90d", false, NOW - 91 * 86400000, NOW)).toBeNull(); expect(P.requestBody("7d" as never, false, null, NOW)).toBeNull();
  });
  test("403, 429 and the rest have plain words", () => { expect(P.errorWords(403)).toContain("access"); expect(P.errorWords(429)).toContain("Wait a moment"); expect(P.errorWords(503)).toContain(P.UNAVAILABLE); });
});

describe("law: words and colours", () => {
  const src = readFileSync(new URL("./desk_reliability_pure.ts", import.meta.url), "utf8"), ui = readFileSync(new URL("./DeskBridgeReliability.tsx", import.meta.url), "utf8");
  const words = JSON.stringify([P.HEAD, P.BAND_WORDS, P.VERDICT_WORDS, P.HYBRID_WORDS, P.NOTES, P.FOOT, P.WINDOWS]).toLowerCase();
  test("no banned word on a Hub screen", () => { for (const w of ["administrator", "founder", "owner", "chairman", "send again", "resend"]) expect(words.includes(w)).toBe(false); });
  test("no green anywhere in the screen files", () => { for (const s of [src, ui]) expect(/#0f0\b|#00ff00|\bgreen\b|rgb\(0,\s*255/i.test(s)).toBe(false); });
  test("only the signed door is called, only to read", () => { expect(ui.includes("/desk/v1/bridge/reliability")).toBe(true); expect(ui.includes("deskCall(\"POST\"")).toBe(true); expect(/fetch\(|WebSocket|XMLHttpRequest/.test(ui + src)).toBe(false); });
  test("the screen never shows a number the Hub left out (no zero filling of null)", () => { expect(/\?\?\s*0\b/.test(src.split("\n").filter((l) => l.includes("success_pct") || l.includes("p50_ms")).join("\n"))).toBe(false); });
});
