import { describe, expect, test } from "bun:test";
import * as P from "./desk_refused_pure";

const NOW = Date.UTC(2026, 11, 8, 12, 0, 0);
const tl = (why: string, outcome: "accepted" | "refused" = "refused", ageMs = 500) => ({ at: NOW - 1000, outcome, why, sent_at: NOW - 1500, age_ms: ageMs });
const prob = (o: Record<string, unknown> = {}) => ({ pk: "REQ-1", request_id: "REQ-1", why: "stale", company: "Acme Ltd", purpose: "escalate", key_id: "k1", n: 3, refused_n: 3, first_at: NOW - 60000, last_at: NOW - 1000, state: "trying", line: 41, seen_at: null, seen_by: null, ed_ok: true, pq_ok: true, case_no: null, test: false, spark: [0, 1, 2, 0, 0, 1, 0, 3], timeline: [tl("stale", "refused", 62000)], ...o });
const arr = (o: Record<string, unknown> = {}) => ({ id: 7, at: NOW - 1000, purpose: "escalate", key_id: "k1", outcome: "refused", why: "stale", request_id: "REQ-1", company: "Acme Ltd", test: false, age_ms: 500, answer_ms: 12, ed_ok: true, pq_ok: null, case_no: null, ...o });
const base = (o: Record<string, unknown> = {}) => ({
  why: "ok", v: 1, now: NOW, as_of: null, range: "24h", test: false, window: { from: NOW - 86400000, to: NOW, bucket_s: 3600 },
  tiles: { arrived: 100, accepted: 90, refused: 10, arrived_prev: 100, rate_pct: 10, limit_pct: 5, waiting: 2, oldest_waiting_s: 600, p50_ms: 120, p95_ms: 300, p99_ms: 800, answers: 90, last_at: NOW - 1000, since_last_s: 1 },
  series: [{ t: NOW / 1000 - 3600, acc: 4, ref: 1 }, { t: NOW / 1000, acc: 0, ref: 0 }],
  alerts: [{ id: "rate", state: "firing", since: NOW - 300000, pct: 10, arrived: 40, refused: 4 }, { id: "wait", state: "fine", oldest_s: 600 }, { id: "silence", state: "fine", last_at: NOW - 1000 }, { id: "key", state: "fine" }],
  problems: [prob()], arrivals: [arr()], arrivals_more: false, ...o,
});

describe("parseRefused", () => {
  test("accepts a closed shape", () => { const v = P.parseRefused(base()); expect(v).not.toBeNull(); expect(v!.problems[0].requestId).toBe("REQ-1"); expect(v!.arrivals[0].pqOk).toBeNull(); });
  test("refuses a wrong why, version, junk and missing parts", () => {
    expect(P.parseRefused(null)).toBeNull(); expect(P.parseRefused(base({ why: "not_staff" }))).toBeNull(); expect(P.parseRefused(base({ v: 2 }))).toBeNull();
    expect(P.parseRefused(base({ alerts: [] }))).toBeNull(); expect(P.parseRefused(base({ range: "9y" }))).toBeNull();
    expect(P.parseRefused(base({ problems: [prob({ state: "weird" })] }))).toBeNull(); expect(P.parseRefused(base({ arrivals: [arr({ outcome: "maybe" })] }))).toBeNull();
  });
});

describe("words and chips", () => {
  test("every reason has a plain word", () => { for (const k of Object.keys(P.REASON_WORDS)) expect(P.reasonWords(k).length).toBeGreaterThan(3); expect(P.reasonWords("zzz")).toBe("Refused"); });
  test("chips: trying, held, through, seen", () => {
    const v = P.parseRefused(base({ problems: [prob(), prob({ state: "held", pk: "b" }), prob({ state: "through", pk: "c" }), prob({ pk: "d", seen_at: NOW, seen_by: "A" })] }))!;
    expect(v.problems.map((p) => P.chipOf(p).label)).toEqual(["Still trying", "Held by sender", "Got through", "Seen by team"]);
  });
  test("NO_SEND_AGAIN is stated and no screen word invites a send", () => {
    expect(P.NO_SEND_AGAIN).toContain("No send-again");
    const all = JSON.stringify([P.REASON_WORDS, P.DETAIL_WORDS, P.ONLY_BOXES, P.EXPORTS, P.HEAD, P.KEYS_LINE.replace(P.NO_SEND_AGAIN, "")]);
    expect(/send again|resend|retry now|founder|owner|administrator/i.test(all)).toBe(false);
  });
});

describe("tiles and alerts", () => {
  const v = P.parseRefused(base())!;
  test("six tiles with real numbers", () => { const t = P.tilesView(v); expect(t.length).toBe(6); expect(t[2].tone).toBe("red"); expect(t[4].value).toBe("120 ms"); expect(t[1].value).toBe("90%"); });
  test("empty data is honest", () => { const e = P.parseRefused(base({ tiles: { ...base().tiles, arrived: 0, accepted: 0, refused: 0, arrived_prev: 0, rate_pct: null, waiting: 0, oldest_waiting_s: null, p50_ms: null, p95_ms: null, p99_ms: null, answers: 0, last_at: null, since_last_s: null } }))!; const t = P.tilesView(e); expect(t[1].value).toBe("—"); expect(t[4].note).toBe("No answer measured yet"); expect(t[5].note).toContain("Nothing"); });
  test("four alerts, firing count", () => { const a = P.alertsView(v, "utc"); expect(a.length).toBe(4); expect(a[0].label).toBe("Firing"); expect(a[0].note).toContain("Active since"); expect(a[0].note.endsWith("Shown in Urgent alerts.")).toBe(true); expect(P.activeAlerts(v)).toBe(1); expect(P.alertsChip(v)).toEqual({ label: "1 active", tone: "red" }); });
  test("V3 words: chart title, legend, search, tab counts, record line", () => {
    expect(P.CHART_TITLE).toBe("Crossings and refusal rate"); expect(P.LEGEND.map((l) => l.label)).toEqual(["Accepted", "Refused", "Refusal rate", "Alert limit 5%"]); expect(P.SEARCH_WORDS).toBe("Find by request number, reason or company");
    expect(P.tabLabel("p", v, 2)).toBe(`Problems ${v.problems.length}`); expect(P.tabLabel("a", v, 2)).toBe(`Every arrival ${v.tiles.arrived}`); expect(P.tabLabel("v", v, 2)).toBe("Saved views 2");
    const p = v.problems[0]; expect(P.recordLine(p)).toBe(`#${p.line}, proven`); expect(P.detailOnly({ ...p, state: "through", firstAt: 0, lastAt: 540000 })).toBe("Got through 9 minutes later");
  });
});

describe("chart", () => {
  test("bars, line, 5% limit line and labels", () => { const v = P.parseRefused(base())!; const c = P.chartModel(v, "utc"); expect(c.bars.length).toBe(2); expect(c.runs.length + c.dots.length).toBeGreaterThan(0); expect(c.axisMax).toBeGreaterThanOrEqual(20); expect(c.limitY).toBeLessThan(92); expect(c.labels[0]).toBe("24 h ago"); });
  test("the chart is drawn only with enough real traffic, else it says so in words", () => { const tiles = (n: number) => ({ ...base().tiles, arrived: n, accepted: 0, refused: n }); const many = P.chartModel(P.parseRefused(base())!, "utc"); expect(many.enough).toBe(true); const few = P.chartModel(P.parseRefused(base({ tiles: tiles(2) }))!, "utc"); expect(few.enough).toBe(false); expect(few.seen).toBe(2); expect(P.chartModel(P.parseRefused(base({ tiles: tiles(19) }))!, "utc").enough).toBe(false); expect(P.chartModel(P.parseRefused(base({ tiles: tiles(20) }))!, "utc").enough).toBe(true); expect(P.chartTooFew(2)).toBe("Too few to draw: 2 arrivals in this time range, the chart needs at least 20. The numbers above are exact counts."); expect(P.chartTooFew(1)).toContain("1 arrival in"); expect(P.CHART_MIN).toBe(20); });
  test("empty series does not crash", () => { const v = P.parseRefused(base({ series: [] }))!; const c = P.chartModel(v, "local"); expect(c.runs).toEqual([]); expect(c.dots).toEqual([]); });
  test("empty hours are never joined: one lone arrival is one dot and no slope", () => { const s = Array.from({ length: 24 }, (_, i) => ({ t: 1000 + i * 3600, acc: 0, ref: i === 12 ? 2 : 0 })); const v = P.parseRefused(base({ series: s }))!; const c = P.chartModel(v, "utc"); expect(c.runs).toEqual([]); expect(c.dots.length).toBe(1); const two = Array.from({ length: 24 }, (_, i) => ({ t: 1000 + i * 3600, acc: i === 5 || i === 6 ? 1 : 0, ref: i === 6 ? 1 : 0 })); const c2 = P.chartModel(P.parseRefused(base({ series: two }))!, "utc"); expect(c2.runs.length).toBe(1); expect(c2.runs[0].split(" ").length).toBe(2); expect(c2.dots.length).toBe(0); });
});

describe("time", () => {
  test("relative, utc, local with fixed offset", () => {
    expect(P.relWords(NOW - 2000, NOW)).toBe("just now"); expect(P.relWords(NOW - 30000, NOW)).toBe("30 s ago"); expect(P.relWords(NOW - 600000, NOW)).toBe("10 min ago"); expect(P.relWords(NOW - 7200000, NOW)).toBe("2 h ago");
    expect(P.fmtTime(NOW, "utc", NOW)).toBe("8 Dec 12:00 UTC"); expect(P.fmtTime(NOW - 3600000, "local", NOW, 0)).toBe("Today 11:00"); expect(P.fmtTime(NOW - 86400000, "local", NOW, 0)).toBe("Yesterday 12:00");
    expect(P.secWords(45)).toBe("45 s"); expect(P.secWords(600)).toBe("10 min"); expect(P.lagWords(500)).toBe("0.5 s");
  });
});

describe("problems list", () => {
  const v = P.parseRefused(base({ problems: [prob(), prob({ pk: "B", request_id: "B", state: "through", why: "key", case_no: "C-9" }), prob({ pk: "D", request_id: "D", seen_at: NOW, seen_by: "Aysha" })] }))!;
  test("filters and counts", () => { expect(P.filterProblems(v.problems, "open", "").length).toBe(1); expect(P.filterProblems(v.problems, "done", "").length).toBe(1); expect(P.filterProblems(v.problems, "ack", "").length).toBe(1); expect(P.filterCounts(v.problems).all).toBe(3); });
  test("search by request number, reason, company, case", () => { expect(P.filterProblems(v.problems, "all", "c-9").length).toBe(1); expect(P.filterProblems(v.problems, "all", "acme").length).toBe(3); expect(P.filterProblems(v.problems, "all", "key not accepted").length).toBe(1); expect(P.filterProblems(v.problems, "all", "zzz").length).toBe(0); });
  test("journey has four stops and next words never invite a send", () => { const j = P.journey(v.problems[0], "utc", NOW); expect(j.map((s) => s.title)).toEqual(["Executive Command", "On the way", "Hub", "Case"]); expect(j[1].dot).toBe("red"); expect(j[3].text).toBe("Not opened"); for (const p of v.problems) expect(P.nextWords(p)).not.toMatch(/send again|resend/i); });
  test("timeline closes itself on success and mentions held", () => { const t = P.timelineWords(P.parseRefused(base({ problems: [prob({ state: "held", n: 12 })] }))!.problems[0], "utc", NOW); expect(t.some((x) => x.text.endsWith("arrival refused. The sender now holds it"))).toBe(true); expect(t[0].text).toContain("11 earlier"); });
  test("sig chips: unchecked is not a pass", () => { const c = P.sigChips(P.parseRefused(base({ arrivals: [arr()] }))!.arrivals[0]); expect(c[0].ok).toBe(true); expect(c[1].ok).toBeNull(); expect(c[1].text).toContain("not checked"); });
  test("where to go next", () => { expect(P.goOf(v.problems[1]).path).toBe("/dashboard/escalations"); expect(P.goOf(prob({ why: "key" }) as never)).toBeDefined(); });
  test("mark rules", () => { expect(P.canMark(v.problems[0])).toBe(true); expect(P.canMark(v.problems[1])).toBe(false); expect(P.canMark(v.problems[2])).toBe(false); });
  test("spark heights", () => { expect(P.sparkHeights([0, 1, 4])).toEqual([8, 30, 100]); });
});

describe("keys", () => {
  test("J K Enter A C P, never while typing or with modifiers", () => { expect(P.keyCommand("j", false)).toBe("next"); expect(P.keyCommand("K", false)).toBe("prev"); expect(P.keyCommand("Enter", false)).toBe("open"); expect(P.keyCommand("a", false)).toBe("ack"); expect(P.keyCommand("c", false)).toBe("copy"); expect(P.keyCommand("p", false)).toBe("pause"); expect(P.keyCommand("j", true)).toBeNull(); expect(P.keyCommand("c", false, true)).toBeNull(); expect(P.keyCommand("x", false)).toBeNull(); });
  test("moveIndex stays inside", () => { expect(P.moveIndex(-1, 3, "next")).toBe(0); expect(P.moveIndex(2, 3, "next")).toBe(2); expect(P.moveIndex(0, 3, "prev")).toBe(0); expect(P.moveIndex(0, 0, "next")).toBe(-1); });
});

describe("saved views", () => {
  const mem = () => { const m = new Map<string, string>(); return { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, v: string) => void m.set(k, v) }; };
  test("save, name uniquely, reload, drop", () => { const s = mem(); let list = P.loadViews(s); expect(list).toEqual([]); list = P.saveView(s, { tab: "p", filter: "open", q: "", range: "24h", test: false }, list); list = P.saveView(s, { tab: "p", filter: "open", q: "", range: "24h", test: false }, list); expect(list.map((x) => x.name)).toEqual(["Open, 24 h", "Open, 24 h (2)"]); expect(P.loadViews(s).length).toBe(2); expect(P.dropView(s, "Open, 24 h", list).length).toBe(1); });
  test("bad storage never throws", () => { expect(P.loadViews({ getItem: () => "{not json", setItem: () => {} })).toEqual([]); expect(P.loadViews(null)).toEqual([]); expect(() => P.saveView({ getItem: () => null, setItem: () => { throw new Error("blocked"); } }, { tab: "p", filter: "all", q: "", range: "1h", test: false }, [])).not.toThrow(); });
  test("deep link", () => { expect(P.linkFor("https://h", "A B")).toBe("https://h/dashboard/bridge?refused=A%20B"); expect(P.pkFromSearch("?refused=REQ-1")).toBe("REQ-1"); expect(P.pkFromSearch("?refused=<x>")).toBeNull(); expect(P.pkFromSearch("")).toBeNull(); });
});

describe("exports", () => {
  const v = P.parseRefused(base({ problems: [prob({ company: "=HYPERLINK(\"x\")" })] }))!;
  test("CSV guards formula injection and quotes", () => { expect(P.csvCell("=1+1")).toBe("\"'=1+1\""); expect(P.csvCell("a\"b")).toBe("\"a\"\"b\""); expect(P.csvCell(null)).toBe("\"\""); expect(P.problemsCsv(v.problems)).toContain("\"'=HYPERLINK"); expect(P.problemsCsv(v.problems).split("\r\n").length).toBe(3); });
  test("arrivals csv and list json carry the same facts", () => { expect(P.arrivalsCsv(v.arrivals)).toContain("not checked"); const j = JSON.parse(P.listJson(v)); expect(j.problems[0].request_number).toBe("REQ-1"); expect(j.arrivals[0].quantum_safe_signature).toBeNull(); });
  test("proof pack parse is strict", () => { const ok = { why: "ok", v: 1, lines: [{ a: 1 }], count: 1, more: false, rows_total: 5, head: "abcd", rule: "Hash each line", exported_at: NOW }; expect(P.parseProof(ok)).not.toBeNull(); expect(P.parseProof({ ...ok, count: 2 })).toBeNull(); expect(P.parseProof({ ...ok, why: "no" })).toBeNull(); expect(JSON.parse(P.proofJson(P.parseProof(ok)!)).chain_head).toBe("abcd"); });
  test("trace picture escapes text", () => { const p = P.parseRefused(base({ problems: [prob({ request_id: "<script>" , pk: "x1" })] }))!.problems[0]; const s = P.traceSvg(p, "utc", NOW); expect(s.startsWith("<svg")).toBe(true); expect(s).not.toContain("<script>"); expect(s).toContain("&lt;script&gt;"); });
  test("file stamp", () => { expect(P.fileStamp(NOW)).toBe("2026-12-08T12-00-00"); });
});

describe("V3 sentences (demo V3 word for word)", () => {
  const T0 = Date.UTC(2026, 11, 8, 6, 30), U = (dd: number, h: number, m: number, sec = 0) => Date.UTC(2026, 11, 8 + dd, h, m, sec);
  const ent = (at: number, why: string, outcome = "refused", age = 200) => ({ at, outcome, why, sent_at: at - age, age_ms: age });
  const mk = (o: Record<string, unknown>) => ({ pk: "ANEXO-M-REQ-9B5X02", request_id: "ANEXO-M-REQ-9B5X02", why: "key", company: "Northwind Ltd", purpose: "escalate", key_id: "k", n: 8, refused_n: 8, first_at: U(-1, 22, 31), last_at: U(-1, 22, 40), state: "held", line: 4107, spark: [1, 1, 1, 1, 1, 1, 1, 1], seen_at: U(-1, 22, 52), seen_by: "Command Head", ed_ok: null, pq_ok: null, case_no: null, test: false, ...o });
  const view = (probs: unknown[], alerts?: unknown[]) => P.parseRefused({ ...base(), now: T0, problems: probs, alerts: alerts ?? [{ id: "rate", state: "firing", since: U(0, 6, 21), pct: 7.3, arrived: 41, refused: 3 }, { id: "wait", state: "fine", oldest_s: 840 }, { id: "silence", state: "fine", last_at: T0 - 540000 }, { id: "key", state: "seen", last_at: U(-1, 22, 40) }] })!;
  test("alert words", () => { const a = P.alertsView(view([]), "utc"); expect(a[0].title).toBe("Refusal rate above 5% for 10 minutes"); expect(a[0].note).toBe("Active since 8 Dec 06:21 UTC. Shown in Urgent alerts."); expect(a[1].note).toBe("Oldest now 14 min"); expect(a[2].note).toBe("Last arrival 9 min ago"); });
  test("held problem reads like V3", () => {
    const tl = [[22, 31, 0], [22, 31, 20], [22, 32, 0], [22, 34, 0], [22, 36, 0], [22, 37, 0], [22, 39, 0], [22, 40, 0]].map(([h, m, s]) => ent(U(-1, h, m, s), "key"));
    const p = view([mk({ timeline: tl })]).problems[0]; const t = P.timelineWords(p, "utc", T0);
    expect(t.map((x) => x.text)).toEqual(["First arrival, key not accepted, refused", "Arrivals 2 to 7, same answer", "Eighth arrival refused. The sender now holds it", "Marked seen by Command Head"]);
    expect(t.map((x) => x.when)).toEqual(["22:31 UTC", "22:31 UTC to 22:39 UTC", "22:40 UTC", "22:52 UTC"]);
    expect(P.journey(p, "utc", T0).map((x) => x.text)).toEqual(["Signed 22:30 UTC", "0.2 s", "Refused, key not accepted", "Not opened"]);
  });
  test("stale and window-closed problems read like V3", () => {
    const st = view([mk({ pk: "R1", request_id: "R1", why: "stale", state: "trying", n: 2, seen_at: null, seen_by: null, ed_ok: true, pq_ok: true, last_at: U(0, 6, 9), timeline: [ent(U(0, 6, 8, 11), "stale", "refused", 71000), ent(U(0, 6, 9, 4), "stale", "refused", 64000)] })]).problems[0];
    expect(P.timelineWords(st, "utc", T0).map((x) => x.text)).toEqual(["Arrived 71 s after signing, refused", "Arrived 64 s after signing, refused", "The sender signs a fresh copy and tries again by itself"]);
    expect(P.journey(st, "utc", T0)[1].text).toBe("71 s, too slow"); expect(P.journey(st, "utc", T0)[2].text).toBe("Refused, too old");
    const off = view([mk({ pk: "R3", request_id: "R3", why: "off", state: "through", n: 3, seen_at: null, seen_by: null, ed_ok: true, pq_ok: true, case_no: "ANEXO-M-ESC-000041", first_at: U(0, 5, 43), last_at: U(0, 5, 52), timeline: [ent(U(0, 5, 43, 30), "off"), ent(U(0, 5, 47, 30), "off"), ent(U(0, 5, 52, 30), "ok", "accepted")] })]).problems[0];
    expect(P.timelineWords(off, "utc", T0).map((x) => x.text)).toEqual(["Arrived while the connection was off, refused", "Arrived again, still off, refused", "Connection on. Accepted, case opened. Problem closed by itself"]);
    expect(P.problemDetail(off)).toContain("Got through 9 minutes later");
  });
});

describe("advanced: past moment, test switch, exact times", () => {
  const NOWX = Date.UTC(2026, 11, 8, 12, 0, 0);
  test("past presets and bounds", () => {
    expect(P.pastAt(NOWX, "15m")).toBe(NOWX - 900000); expect(P.pastAt(NOWX, "1h")).toBe(NOWX - 3600000); expect(P.pastAt(NOWX, "1d")).toBe(NOWX - 86400000);
    expect(P.pastValid(NOWX - 3600000, NOWX)).toBe(true); expect(P.pastValid(NOWX + 1000, NOWX)).toBe(false); expect(P.pastValid(NOWX - 91 * 86400000, NOWX)).toBe(false); expect(P.pastValid(NaN, NOWX)).toBe(false);
    expect(P.pastWords(null, "utc", NOWX)).toContain("90 days"); expect(P.pastWords(NOWX - 3600000, "utc", NOWX)).toContain("11:00 UTC");
    expect(P.TEST_SWITCH.label).toBe("Include test traffic");
  });
  test("exact time to the second, local and UTC", () => { expect(P.exactTime(Date.UTC(2026, 11, 8, 6, 7, 9), "utc")).toBe("06:07:09 UTC"); expect(P.exactTime(Date.UTC(2026, 11, 8, 6, 7, 9), "local", 0)).toBe("06:07:09"); });
  test("timeline lines and journey boxes carry exact signed and arrived times as hints", () => {
    const e = { at: Date.UTC(2026, 11, 8, 6, 8, 11), outcome: "refused", why: "stale", sent_at: Date.UTC(2026, 11, 8, 6, 7, 0), age_ms: 71000 };
    const p = P.parseRefused({ ...base(), now: NOWX, problems: [{ pk: "R1", request_id: "R1", why: "stale", company: null, purpose: "escalate", key_id: "k", n: 1, refused_n: 1, first_at: e.at, last_at: e.at, state: "trying", line: 1, spark: [1], seen_at: null, seen_by: null, ed_ok: true, pq_ok: true, case_no: null, test: false, timeline: [e] }] })!.problems[0];
    expect(P.timelineWords(p, "utc", NOWX)[0].hint).toBe("Signed 06:07:00 UTC, arrived 06:08:11 UTC, 71 s later");
    const j = P.journey(p, "utc", NOWX); expect(j[0].hint).toBe("Signed at 06:07:00 UTC"); expect(j[1].hint).toBe("Signed 06:07:00 UTC, arrived 06:08:11 UTC");
  });
});

describe("honest words (his 9 Dec word: first the true cause of a key refusal, then no promise the data does not show)", () => {
  const first = P.parseRefused(base())!.problems[0];
  test("a key refusal never claims the key is unknown: it is also what the door says while the link is closed", () => {
    expect(P.reasonWords("key")).toBe("Key not accepted");
    expect(P.DETAIL_WORDS.key).toContain("link is closed");
    expect(P.nextWords({ ...first, why: "key" })).toContain("link switch");
    for (const w of [P.reasonWords("key"), P.DETAIL_WORDS.key, P.nextWords({ ...first, why: "key" })]) { expect(w.toLowerCase()).not.toContain("unknown or retired"); expect(w).not.toContain("not on the Hub's list"); }
    expect(P.sigChips({ ...first, edOk: null, pqOk: null }).map((c) => c.text).join(" ")).not.toContain("key unknown");
  });
  test("Still trying only while the newest arrival is young; after 30 minutes it says No new try and promises nothing", () => {
    const p = { ...first, state: "trying" as const, seenAt: null, lastAt: 1_000_000 };
    expect(P.isQuiet(p, p.lastAt + P.QUIET_AFTER_MS)).toBe(false); expect(P.chipOf(p, p.lastAt + P.QUIET_AFTER_MS).label).toBe("Still trying");
    expect(P.isQuiet(p, p.lastAt + P.QUIET_AFTER_MS + 1)).toBe(true); expect(P.chipOf(p, p.lastAt + P.QUIET_AFTER_MS + 1).label).toBe("No new try");
    const late = p.lastAt + 22 * 3_600_000, tl = P.timelineWords(p, "utc", late);
    expect(tl[tl.length - 1]).toMatchObject({ when: "Now", dot: "mute" }); expect(tl.map((x) => x.text).join(" ")).not.toContain("tries again by itself");
    expect(P.nextWords(p, late)).toContain("No new arrival has come since this one");
    expect(P.chipOf(p).label).toBe("Still trying");
  });
  test("held, through and seen problems are never turned into No new try", () => {
    const late = 9_000_000_000;
    expect(P.chipOf({ ...first, state: "held", lastAt: 1 }, late).label).toBe("Held by sender"); expect(P.chipOf({ ...first, state: "through", lastAt: 1 }, late).label).toBe("Got through");
    expect(P.chipOf({ ...first, state: "trying", seenAt: 5, lastAt: 1 }, late).label).toBe("Seen by team");
  });
  test("the screen never promises more than the sender does: eight tries at most, none after a refusal for good", () => {
    expect(P.HEAD.line).toContain("up to eight times"); expect(P.HEAD.line).toContain("unless the Hub refused the message for good"); expect(P.HEAD.line).not.toContain("retries by itself");
  });
});
