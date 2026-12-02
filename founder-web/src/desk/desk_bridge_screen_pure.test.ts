import { describe, expect, test } from "bun:test";
import { FILTERS, LEASE_MINUTES, TABS, agoWords, attention, closeBody, dueWords, filterCases, filterCounts, fingerprintOk, isAdministrator, kpiCards, openBody, parseLease, parseScreen, refusalGroups, roleLabel, statusWords, tabsFor } from "./desk_bridge_screen_pure";

const NOW = Date.parse("2026-12-02T15:00:00Z");
const iso = (m: number) => new Date(NOW + m * 60000).toISOString();
const mk = (o: Record<string, unknown> = {}) => ({ why: "ok", v: 1, window: { open: true, seconds_left: 3100 }, last_crossing_at: iso(-1),
  kpi: { open: 3, at_risk: 1, breached: 1, arrived_today: 2, median_first_answer_s: 102 },
  cases: [
    { case_no: "DSK-1", company_ref: "co-a", reason: "other", priority: "urgent", status: "queued", arrived_at: iso(-4), due_at: iso(11), target_minutes: 15 },
    { case_no: "DSK-2", company_ref: "co-b", reason: "billing", priority: "high", status: "in_review", arrived_at: iso(-90), due_at: iso(-14), target_minutes: 60 },
    { case_no: "DSK-3", company_ref: "co-c", reason: "other", priority: "normal", status: "closed", arrived_at: iso(-500), due_at: iso(-300), target_minutes: 240 }],
  activity: [{ at: iso(-1), purpose: "glance", outcome: "accepted" }], refused_24h: { off: 2, weird: 1 }, ...o });

describe("parseScreen", () => {
  test("accepts the versioned shape and ignores unknown extra fields", () => { const s = parseScreen({ ...mk(), future_field: 1 }); expect(s?.cases.length).toBe(3); expect(s?.open).toBe(true); });
  test("refuses a wrong version, a bad case and a missing window (Data unavailable, never a guess)", () => {
    expect(parseScreen(mk({ v: 2 }))).toBeNull(); expect(parseScreen(mk({ window: null }))).toBeNull();
    expect(parseScreen(mk({ cases: [{ case_no: "x" }] }))).toBeNull(); expect(parseScreen(null)).toBeNull(); expect(parseScreen({ why: "not_staff" })).toBeNull();
  });
});
describe("clocks and words", () => {
  const s = parseScreen(mk())!;
  test("due words never promise and name overdue time", () => {
    expect(dueWords(s.cases[0], NOW)).toEqual({ text: "Answer due in 11 min", tone: "warn" });
    expect(dueWords(s.cases[1], NOW).text).toBe("Answer overdue by 14 min"); expect(dueWords(s.cases[2], NOW).tone).toBe("done");
  });
  test("filters and counts agree", () => {
    expect(filterCases(s.cases, "urgent", "", NOW).map((c) => c.caseNo)).toEqual(["DSK-1"]);
    expect(filterCases(s.cases, "breached", "", NOW).map((c) => c.caseNo)).toEqual(["DSK-2"]);
    expect(filterCases(s.cases, "risk", "", NOW).map((c) => c.caseNo)).toEqual(["DSK-1"]);
    expect(filterCases(s.cases, "all", "co-b", NOW).length).toBe(1);
    expect(filterCounts(s.cases, NOW).map((x) => x.n)).toEqual([3, 1, 1, 1]); expect(FILTERS.length).toBe(4);
  });
  test("zero is data, the median says so only when nothing was answered", () => {
    expect(kpiCards({ open: 0, atRisk: 0, breached: 0, arrivedToday: 0, medianFirstAnswerS: null }).map((k) => k.value)).toEqual(["No answers yet", "0", "0", "0"]);
    expect(kpiCards(s.kpi)[0].value).toBe("1 m 42 s"); expect(kpiCards(s.kpi)[3].tone).toBe("bad");
  });
  test("attention lists breached first and speaks to each role", () => {
    const a = attention(s, NOW, true); expect(a[0].tone).toBe("bad"); expect(a.at(-1)?.text).toContain("Open a new window"); expect(attention(s, NOW, false).at(-1)?.text).not.toContain("Open a new window");
    expect(attention({ ...s, open: false }, NOW, false).at(-1)?.text).toContain("Administrator");
  });
  test("status, ago and refusal words", () => {
    expect(statusWords("in_review")).toBe("Being reviewed"); expect(statusWords("nonsense")).toBe("Received"); expect(agoWords(iso(-1), NOW)).toBe("60 s ago"); expect(agoWords(null, NOW)).toBe("No crossing yet");
    expect(refusalGroups({ off: 2, weird: 1, rate: 0 })).toEqual([{ key: "off", label: "Window was closed", n: 2 }, { key: "weird", label: "Other", n: 1 }]);
  });
});
describe("roles, tabs and the word owner", () => {
  test("the Security tab belongs to the Administrator only", () => { expect(tabsFor(false).map((t) => t.id)).toEqual(["overview", "escalations", "activity"]); expect(tabsFor(true).map((t) => t.id)).toContain("security"); expect(TABS.length).toBe(4); });
  test("role labels never show the internal word", () => { expect(isAdministrator("owner")).toBe(true); expect(isAdministrator("agent")).toBe(false); expect(roleLabel("owner")).toBe("Administrator"); expect(roleLabel("agent")).toBe("Agent"); });
  test("no screen text in the pure module says owner", () => {
    const words = JSON.stringify([kpiCards({ open: 1, atRisk: 0, breached: 0, arrivedToday: 0, medianFirstAnswerS: 5 }), refusalGroups({ off: 1 }), roleLabel("owner"), attention(parseScreen(mk())!, NOW, true), attention(parseScreen(mk({ window: { open: false, seconds_left: 0 } }))!, NOW, false)]);
    expect(/owner/i.test(words)).toBe(false);
  });
});
describe("Administrator controls", () => {
  const fp = "a".repeat(64);
  test("bodies follow the Rust door exactly (touch, minutes, key_fp) and the four lengths", () => {
    expect(openBody(5, 60, fp)).toEqual({ touch: 5, minutes: 60, key_fp: fp }); expect(openBody(5, 7, fp)).toBeNull(); expect(openBody(0, 60, fp)).toBeNull(); expect(openBody(5, 60, "abc")).toBeNull();
    expect(openBody(5, 15, fp.toUpperCase().replace(/(.{2})/g, "$1:").slice(0, -1))).toEqual({ touch: 5, minutes: 15, key_fp: fp });
    expect([...LEASE_MINUTES]).toEqual([15, 60, 480, 1440]); expect(closeBody(3)).toEqual({ touch: 3 }); expect(closeBody(-1)).toBeNull(); expect(fingerprintOk(fp)).toBe(true);
  });
  test("parses the lease status and the key age levels", () => {
    const v = parseLease({ lease: { why: "ok", open: true, seconds_left: 3000, test_cases: 1 }, keys: { why: "ok", keys: [{ key_id: "k1", age_days: 31, level: "ok" }, { key_id: "k2", age_days: 91, level: "critical" }] } });
    expect(v?.keys.length).toBe(2); expect(v?.open).toBe(true); expect(parseLease({ lease: {} })).toBeNull(); expect(parseLease(null)).toBeNull();
  });
});
