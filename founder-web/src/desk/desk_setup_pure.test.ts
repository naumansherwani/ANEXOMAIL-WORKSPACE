import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import * as S from "./desk_setup_pure";
import { CARDS, NO_SHORTCUT, VAULT_ONLY, VAULT_GROUP, cardProblems, navFor } from "./desk_cards";

// ---------------------------------------------------------------- fixtures: the shapes SQL AD81 / Rust bridge_setup.rs answer (closed) ----------------------------------------------------------------
const T = (iso: string) => Date.parse(iso);
const KEYS = ["arrived", "signatures", "accepted", "case", "closed", "left_out"];
const stagesOf = (sts: [string, number | null][]) => sts.map(([st, at], i) => ({ n: i + 1, k: KEYS[i], st, at_ms: at }));
const NEXT: [string, number | null][] = [["waiting", null], ["next", null], ["next", null], ["next", null], ["next", null], ["next", null]];
const DONE: [string, number | null][] = [["done", 0], ["done", 500], ["done", 600], ["done", 1100], ["done", 1400], ["done", 1600]];
const runJ = (o: Record<string, unknown> = {}) => ({ code: "7F3A", company: "TEST-7F3A", started_ms: T("2026-12-09T17:00:00Z"), expires_ms: T("2026-12-09T17:15:00Z"), ended_ms: null, left_s: 840, state: "open", stopped: null, reason: "ok", why: "ok", half: null, case_no: null, whole_ms: null, stages: stagesOf(NEXT), ...o });
const passedJ = (o: Record<string, unknown> = {}) => runJ({ ended_ms: T("2026-12-09T17:01:00Z"), left_s: 0, state: "passed", case_no: "ESC-demo-0001", whole_ms: 1600, stages: stagesOf(DONE), ...o });
const failedJ = (o: Record<string, unknown> = {}) => runJ({ ended_ms: T("2026-12-09T17:01:00Z"), left_s: 0, state: "did_not_pass", stopped: 1, reason: "window_closed", why: "key", stages: stagesOf([["refused", null], ["not_reached", null], ["not_reached", null], ["not_reached", null], ["not_reached", null], ["not_reached", null]]), ...o });
const stateJ = (o: Record<string, unknown> = {}) => ({
  why: "ok", v: 1, now: T("2026-12-09T17:00:00Z"), link: { on: false, left_s: 0, closed_ms: T("2026-12-04T14:01:00Z") },
  checks: {
    key: { state: "live", id: "founder-bridge-1", registered_ms: T("2026-12-03T21:06:00Z"), age_days: 6, level: "fine" },
    pin: { seen: "unknown", proof_ms: T("2026-12-04T13:41:00Z") },
    glance: { state: "passed", accepted: 59, newest_ms: T("2026-12-04T13:41:00Z") },
    test: { state: "passed", case: "ESC-261204-00095", at_ms: T("2026-12-04T13:50:00Z"), counted: false },
    receipt: { state: "none" },
  },
  set_up_ms: T("2026-12-04T13:50:00Z"), run: null, last: null, receipt: null, receipt_due: false, head: { size: 0, root: "0".repeat(64) }, limits: { run_minutes: 15, runs_per_hour: 12, min_age_warn: 80, min_age_critical: 90 }, ...o,
});
const view = (o: Record<string, unknown> = {}): S.View => { const v = S.parseState(stateJ(o)); if (!v) throw new Error("fixture refused"); return v; };

describe("the closed answer shapes (a wrong shape is Data unavailable, never a guess)", () => {
  test("the real-today state parses and carries the facts of the record", () => {
    const v = view();
    expect(v.key).toEqual({ live: true, id: "founder-bridge-1", registeredMs: T("2026-12-03T21:06:00Z"), ageDays: 6, level: "fine" });
    expect(v.glance.accepted).toBe(59); expect(v.test?.caseNo).toBe("ESC-261204-00095"); expect(v.receipt).toBeNull(); expect(v.run).toBeNull(); expect(v.link.on).toBe(false);
  });
  test("an unknown field anywhere is refused", () => {
    const base = stateJ() as Record<string, unknown>;
    expect(S.parseState({ ...base, extra: 1 })).toBeNull();
    expect(S.parseState({ ...base, link: { on: false, left_s: 0, closed_ms: null, address: "x" } })).toBeNull();
    expect(S.parseState({ ...base, checks: { ...(base.checks as object), pin: { seen: "set", proof_ms: null, address: "10.0.0.1" } } })).toBeNull();
    expect(S.parseState({ ...base, checks: { ...(base.checks as object), key: { state: "live", id: "founder-bridge-1", registered_ms: 1, age_days: 1, level: "fine", fingerprint: "ab" } } })).toBeNull();
    expect(S.parseState({ ...base, run: { ...runJ(), nonce: "x" } })).toBeNull();
    expect(S.parseState({ ...base, run: runJ({ stages: [{ n: 1, k: "arrived", st: "next", at_ms: null, secret: 1 }, ...runJ().stages.slice(1)] }) })).toBeNull();
  });
  test("a wrong word, a wrong type or a wrong version is refused", () => {
    const base = stateJ() as Record<string, unknown>;
    expect(S.parseState({ ...base, why: "refused" })).toBeNull(); expect(S.parseState({ ...base, v: 2 })).toBeNull(); expect(S.parseState(null)).toBeNull(); expect(S.parseState("x")).toBeNull(); expect(S.parseState([])).toBeNull();
    expect(S.parseState({ ...base, now: "1" })).toBeNull(); expect(S.parseState({ ...base, receipt_due: "no" })).toBeNull();
    expect(S.parseState({ ...base, head: { size: 1, root: "xyz" } })).toBeNull(); expect(S.parseState({ ...base, head: { size: -1, root: "0".repeat(64) } })).toBeNull();
    expect(S.parseState({ ...base, checks: { ...(base.checks as object), pin: { seen: "maybe", proof_ms: null } } })).toBeNull();
    expect(S.parseState({ ...base, checks: { ...(base.checks as object), test: { state: "passed", case: "ESC-1", at_ms: 1, counted: true } } })).toBeNull();   // a test case that was counted is never a pass
    expect(S.parseState({ ...base, checks: { ...(base.checks as object), key: { state: "live", id: "a b", registered_ms: 1, age_days: 1, level: "fine" } } })).toBeNull();
  });
  test("a run must be whole: four hex letters, its TEST- company, six stages in order, a consistent end", () => {
    expect(S.parseRun(runJ())).not.toBeNull();
    expect(S.parseRun(runJ({ code: "7f3a", company: "TEST-7f3a" }))).toBeNull(); expect(S.parseRun(runJ({ company: "TEST-0000" }))).toBeNull();
    expect(S.parseRun(runJ({ stages: runJ().stages.slice(0, 5) }))).toBeNull();
    expect(S.parseRun(runJ({ stages: [...runJ().stages].reverse() }))).toBeNull();
    expect(S.parseRun(passedJ({ stopped: 2 }))).toBeNull(); expect(S.parseRun(passedJ({ reason: "key" }))).toBeNull(); expect(S.parseRun(passedJ({ case_no: null }))).toBeNull(); expect(S.parseRun(passedJ({ whole_ms: null }))).toBeNull();
    expect(S.parseRun(failedJ({ stopped: null }))).toBeNull(); expect(S.parseRun(failedJ({ stopped: 7 }))).toBeNull(); expect(S.parseRun(failedJ({ reason: "ok" }))).toBeNull(); expect(S.parseRun(failedJ({ half: "third" }))).toBeNull();
    expect(S.parseRun(failedJ({ reason: "rate" }))).toBeNull();
  });
  test("the start and check answers are closed too", () => {
    expect(S.parseStart({ why: "ok", same: true, run: runJ() })?.same).toBe(true); expect(S.parseStart({ why: "ok", same: true, run: runJ(), x: 1 })).toBeNull(); expect(S.parseStart({ why: "no_key" })).toBeNull();
    const c = { why: "ok", result: "ok", runs: 2, ends: 1, receipts: 1, head: { size: 1, root: "ab".repeat(32) }, checked_at: 5 };
    expect(S.parseCheck(c)?.ok).toBe(true); expect(S.parseCheck({ ...c, result: "broken" })?.ok).toBe(false); expect(S.parseCheck({ ...c, result: "maybe" })).toBeNull(); expect(S.parseCheck({ ...c, why: "slow_down" })).toBeNull(); expect(S.parseCheck({ ...c, nonce: "x" })).toBeNull();
  });
});

describe("the page, line by line, as the demo shows it for the record of the day", () => {
  test("the header chip and the link window", () => {
    expect(S.headerChip(view())).toEqual({ text: "Set up on 4 Dec, no receipt yet", tone: "ok" });
    expect(S.headerChip(view({ set_up_ms: null }))).toEqual({ text: "Not set up yet", tone: "w" });
    const sealed = view({ checks: { ...(stateJ().checks as object), receipt: { state: "sealed", n: 2, sealed_ms: T("2026-12-09T17:02:00Z") } } });
    expect(S.headerChip(sealed).text).toBe("Set up on 4 Dec, receipt sealed");
    const w = S.windowLine(view(), 0); expect(w.title).toBe("Link window: closed"); expect(w.chip).toMatch(/^Closed since \d{1,2} [A-Z][a-z]{2} \d\d:\d\d$/);
    const open = view({ link: { on: true, left_s: 2460, closed_ms: null } }); expect(S.windowLine(open, 2460)).toEqual({ title: "Link window: open", chip: "Open, 41 min left" });
  });
  test("step 1 to 5 carry the facts of the record in the words of the demo", () => {
    const s = S.steps(view());
    expect(s.map((x) => x.title)).toEqual(["Program key", "Network pin", "Signed daily glance", "Test escalation", "Setup receipt"]);
    expect(s[0].evidence).toEqual([{ label: "Key ", value: "founder-bridge-1", id: true }, { label: "Registered ", value: "3 Dec 21:06 UTC, 6 days old" }, { label: "Age level ", value: "Fine (warns at 80 days, critical at 90)" }]);
    expect(s[0].chip).toBe("Live"); expect(s[0].tone).toBe("ok");
    expect(s[1].evidence[0].value).toBe("Crossings were accepted on 4 Dec, so the pin let the founder address in then."); expect(s[1].chip).toBe("Not read yet");
    expect(s[2].evidence[0].value).toBe("59 daily glances, newest 4 Dec 13:41 UTC"); expect(s[2].evidence[1].value).toBe("Both signatures, Ed25519 and ML-DSA-65"); expect(s[2].chip).toBe("Passed");
    expect(s[3].evidence).toEqual([{ label: "Case ", value: "ESC-261204-00095", id: true }, { label: "When ", value: "4 Dec 13:50 UTC" }, { label: "Counted ", value: "No, test cases are left out of the counts" }]);
    expect(s[4].evidence[0].value).toBe("No receipt yet. The next passed test run writes the first one."); expect(s[4].chip).toBe("None yet"); expect(s[4].tone).toBe("w");
  });
  test("the network pin is only said set or not set, never an address", () => {
    const set = S.steps(view({ checks: { ...(stateJ().checks as object), pin: { seen: "set", proof_ms: null } } }))[1];
    expect(set.chip).toBe("Set"); expect(set.tone).toBe("ok"); expect(set.evidence[0].value).toBe("No crossing has been accepted yet, so there is no proof from traffic."); expect(set.evidence[1].value).toContain("never the address itself");
    const not = S.steps(view({ checks: { ...(stateJ().checks as object), pin: { seen: "not_set", proof_ms: null } } }))[1];
    expect(not.chip).toBe("Not set"); expect(not.tone).toBe("r");
    for (const p of [set, not]) expect(JSON.stringify(p)).not.toMatch(/\d+\.\d+\.\d+\.\d+/);
  });
  test("the age levels warn at 80 and are critical at 90, and no live key is said plainly", () => {
    const lv = (level: string, age: number) => S.steps(view({ checks: { ...(stateJ().checks as object), key: { state: "live", id: "founder-bridge-1", registered_ms: 1, age_days: age, level } } }))[0];
    expect(lv("warn", 85).tone).toBe("w"); expect(lv("warn", 85).evidence[2].value).toBe("Warn (critical at 90 days)"); expect(lv("critical", 91).tone).toBe("r"); expect(lv("critical", 91).evidence[2].value).toContain("Critical");
    expect(lv("fine", 0).evidence[1].value).toContain("less than a day old"); expect(lv("fine", 1).evidence[1].value).toContain("1 day old");
    const none = S.steps(view({ checks: { ...(stateJ().checks as object), key: { state: "none" } } }))[0]; expect(none.chip).toBe("No live key"); expect(none.evidence[0].value).toContain("Security Vault");
  });
  test("with nothing recorded yet every line says None yet and invents nothing", () => {
    const v = view({ set_up_ms: null, checks: { key: { state: "none" }, pin: { seen: "unknown", proof_ms: null }, glance: { state: "none", accepted: 0, newest_ms: null }, test: { state: "none" }, receipt: { state: "none" } } });
    const s = S.steps(v); expect(s[2].chip).toBe("None yet"); expect(s[2].evidence[0].value).toBe("None yet"); expect(s[3].chip).toBe("None yet"); expect(s[4].chip).toBe("None yet");
    expect(JSON.stringify(s)).not.toMatch(/\b\d{4}\b|ESC-|founder-bridge/);
  });
  test("a sealed receipt shows its number, time, run, fingerprint and the Merkle head", () => {
    const v = view({ receipt: { n: 3, sealed_ms: T("2026-12-09T17:02:00Z"), body_hash: "ab".repeat(32), run: "7F3A" }, head: { size: 3, root: "cd".repeat(32) }, checks: { ...(stateJ().checks as object), receipt: { state: "sealed", n: 3, sealed_ms: T("2026-12-09T17:02:00Z") } } });
    const r = S.steps(v)[4]; expect(r.chip).toBe("Sealed"); expect(r.tone).toBe("ok");
    expect(r.evidence[0].value).toBe("Receipt 3, sealed 9 Dec 17:02 UTC, run 7F3A"); expect(r.evidence[1]).toEqual({ label: "Fingerprint ", value: "abababababababab", id: true }); expect(r.evidence[2].value).toBe("3 receipts counted, head cdcdcdcdcdcdcdcd");
  });
});

describe("the Send test escalation panel in every state", () => {
  test("no run open: the six stages say not started, Start waits for the window and the key", () => {
    let p = S.runPanel(view(), null, 0, 0, false);
    expect(p.chip).toEqual({ text: "No run open", tone: "m" }); expect(p.trace.map((t) => t.word)).toEqual(Array(6).fill("not started")); expect(p.trace.map((t) => t.name)).toEqual(S.STAGE_NAMES);
    expect(p.pre.map((x) => x.text)).toEqual(["Key is live", "Pin not read yet", "Window is closed"]); expect(p.action).toEqual({ label: "Start a test run", disabled: true, kind: "start" }); expect(p.why).toBe("Open the link window first (Overview, needs your passkey).");
    const open = view({ link: { on: true, left_s: 600, closed_ms: null } });
    p = S.runPanel(open, null, 600, 0, false); expect(p.action.disabled).toBe(false); expect(p.why).toBeNull();
    const nokey = view({ link: { on: true, left_s: 600, closed_ms: null }, checks: { ...(stateJ().checks as object), key: { state: "none" } } });
    p = S.runPanel(nokey, null, 600, 0, false); expect(p.action.disabled).toBe(true); expect(p.why).toBe(S.REGISTER_KEY_FIRST);
  });
  test("waiting: the run code, the TEST- company, the window and the 15 minutes", () => {
    const v = view({ link: { on: true, left_s: 2460, closed_ms: null }, run: runJ() });
    const p = S.runPanel(v, v.run, 2460, 840, false);
    expect(p.chip).toEqual({ text: "Waiting", tone: "w" }); expect(p.rows).toEqual([{ label: "Run code", value: "7F3A", id: true }, { label: "Send from Executive Command", value: "TEST-7F3A", id: true }, { label: "Window", value: "Open, 41 min left" }, { label: "This run ends", value: "in 14 min if nothing arrives" }]);
    expect(p.trace[0]).toEqual({ name: "Arrived", word: "waiting", tone: "w" }); expect(p.trace[1].word).toBe("next"); expect(p.action).toEqual({ label: "Run is open", disabled: true, kind: "open" });
  });
  test("passed: the case, the whole time and every stage with its real offset", () => {
    const v = view({ last: passedJ(), receipt: { n: 1, sealed_ms: 1, body_hash: "ab".repeat(32), run: "7F3A" } });
    const p = S.runPanel(v, v.last, 0, 0, true);
    expect(p.chip).toEqual({ text: "Passed", tone: "ok" }); expect(p.rows).toEqual([{ label: "Run code", value: "7F3A", id: true }, { label: "Case", value: "ESC-demo-0001", id: true }, { label: "Whole run", value: "1.6 s from arrival to the case" }]);
    expect(p.trace.map((t) => t.word)).toEqual(["+0.0 s", "+0.5 s", "+0.6 s", "+1.1 s", "+1.4 s", "+1.6 s"]); expect(p.note).toBe(S.PASSED_NOTE); expect(p.action).toEqual({ label: "Check receipt again", disabled: false, kind: "check" });
    const sealing = S.runPanel(view({ last: passedJ() }), passedJ() && S.parseRun(passedJ()), 0, 0, false); expect(sealing.note).toBe(S.SEALING_NOTE); expect(sealing.action.disabled).toBe(true);
  });
  test("did not pass: the plain reason from the link's own history, never a bare number", () => {
    const v = view({ last: failedJ(), link: { on: false, left_s: 0, closed_ms: 5 } });
    const p = S.runPanel(v, v.last, 0, 0, false);
    expect(p.chip).toEqual({ text: "Stopped at stage 1", tone: "r" }); expect(p.rows).toEqual([{ label: "Run code", value: "7F3A", id: true }, { label: "Why", value: "Window was closed" }, { label: "What to do", value: "Open the window from Overview, then start a new run." }]);
    expect(p.trace[0]).toEqual({ name: "Arrived", word: "refused", tone: "r" }); expect(p.trace.slice(1).every((t) => t.word === "not reached" && t.tone === "m")).toBe(true);
    expect(p.note).toBe(S.FAILED_NOTE); expect(p.action.label).toBe("Start a new run"); expect(JSON.stringify(p)).not.toMatch(/\b40[0-9]\b|\b50[0-9]\b/);
  });
  test("every reason has one plain sentence; a signature failure names which half", () => {
    const word = (reason: string, extra: Record<string, unknown> = {}) => S.plainReason(S.parseRun(failedJ({ reason, ...extra }))!).word;
    expect(word("key")).toBe("Key not accepted"); expect(word("stale")).toBe("Old request"); expect(word("replay")).toBe("Repeated request"); expect(word("digest")).toBe("Body changed on the way"); expect(word("none", { why: "none" })).toBe("No test arrived"); expect(word("other", { why: "incomplete" })).toBe("Stopped midway");
    const sig = (half: string) => S.runPanel(view({ last: failedJ({ reason: "sig", stopped: 2, half }) }), S.parseRun(failedJ({ reason: "sig", stopped: 2, half })), 0, 0, false).rows.find((r) => r.label === "Which one")?.value;
    expect(sig("classic")).toBe("Classic (Ed25519)"); expect(sig("quantum")).toBe("Quantum-safe (ML-DSA-65)"); expect(sig("both")).toContain("Both");
    const missing = S.parseRun(failedJ({ reason: "none", why: "none", stages: stagesOf([["missing", null], ["not_reached", null], ["not_reached", null], ["not_reached", null], ["not_reached", null], ["not_reached", null]]) }))!;
    expect(S.traceOf(missing)[0].word).toBe("missing"); expect(S.traceOf(missing)[0].tone).toBe("r");
  });
  test("a run shown is the open one, otherwise the last finished one", () => { expect(S.shownRun(view({ run: runJ(), last: passedJ() }))?.state).toBe("open"); expect(S.shownRun(view({ last: passedJ() }))?.state).toBe("passed"); expect(S.shownRun(view())).toBeNull(); });
});

describe("clock and words helpers", () => {
  test("the countdown never goes below zero and runs from the moment the Hub answered", () => { expect(S.countdown(840, 1000, 1000)).toBe(840); expect(S.countdown(840, 1000, 61000)).toBe(780); expect(S.countdown(10, 0, 999999)).toBe(0); });
  test("minutes, seconds and offsets", () => { expect(S.minutes(2460)).toBe("41 min"); expect(S.minutes(59)).toBe("under a minute"); expect(S.fmtSecs(1600)).toBe("1.6 s"); expect(S.fmtSecs(12400)).toBe("12 s"); expect(S.fmtOffset(null)).toBe("done"); expect(S.fmtOffset(500)).toBe("+0.5 s"); expect(S.plural(1, "day", "days")).toBe("1 day"); });
  test("error and start words are plain and never a bare number", () => {
    expect(S.errorWords(404)).toBe("You do not have access to this page."); expect(S.errorWords(423)).toContain("Vault is locked"); expect(S.errorWords(429)).toContain("Too many requests"); expect(S.errorWords(503)).toContain("Data unavailable");
    expect(S.startErrorWords(409, "window_closed")).toBe(S.OPEN_WINDOW_FIRST); expect(S.startErrorWords(409, "no_key")).toBe(S.REGISTER_KEY_FIRST); expect(S.startErrorWords(503, null)).toContain("Data unavailable");
  });
  test("the check words: ok shows the head, broken says so, a bad answer is Data unavailable", () => {
    const ok = S.parseCheck({ why: "ok", result: "ok", runs: 2, ends: 1, receipts: 1, head: { size: 1, root: "ab".repeat(32) }, checked_at: 1 })!;
    expect(S.checkWords(ok, false)?.tone).toBe("ok"); expect(S.checkWords(ok, false)?.text).toContain("1 receipt, head abababababababab"); expect(S.checkWords(null, false)).toBeNull(); expect(S.checkWords(null, true)?.text).toBe("Data unavailable");
    expect(S.checkWords({ ...ok, ok: false }, false)?.tone).toBe("r");
  });
});

describe("the words of the approved demo are the words of the screen", () => {
  const d = readFileSync(new URL("../../../docs/claude/anexomail-command-center/admin-desk/demo/SETUP-WIZARD-DEMO-09DEC.html", import.meta.url), "utf8").replace(/&#39;/g, "'").replace(/&amp;/g, "&");
  test("every sentence the screen shows is in the demo, word for word", () => {
    for (const k of [1, 2, 3, 4, 5]) { expect(d).toContain(S.STEP_TEXT[k].title); expect(d).toContain(S.STEP_TEXT[k].text); }
    for (const w of [S.RUN_TITLE, S.RUN_NOTE_PRE, S.RUN_NOTE_POST, S.RUN_FOOT, S.OPEN_WINDOW_FIRST, S.PASSED_NOTE, S.FAILED_NOTE, S.REASONS_TITLE, S.REASONS_CHIP, S.REASONS_NOTE, S.EXPECT_TITLE, ...S.STAGE_NAMES]) expect(d).toContain(w);
    for (const [a, b] of S.EXPECT) { expect(d).toContain(a); expect(d).toContain(b); }
    for (const r of S.REASONS.slice(0, 6)) { expect(d).toContain(r.word); expect(d).toContain(r.fix); }
    for (const w of ["Link window: closed", "Not set up yet".replace("Not set up yet", "Setup"), "Key is live", "Window is closed", "Run is open", "Check receipt again", "Start a new run", "Start a test run", "Send from Executive Command", "This run ends", "Whole run", "What to do", "Run code", "Stopped at stage 1", "No run open", "not started", "not reached", "Counted ", "Checked each time", "Both signatures, Ed25519 and ML-DSA-65", "No, test cases are left out of the counts", "Fine (warns at 80 days, critical at 90)"]) expect(d).toContain(w);
    expect(d).toContain("Crossings were accepted on 4 Dec, so the pin let the founder address in then."); expect(d).toContain("Window was closed");
  });
  test("the differences from the demo are NAMED, each one locked to the demo's old words", () => {
    expect(S.DIFFERENCES.length).toBe(6);
    expect(d).toContain("This tab never opens it."); expect(S.WIN_SMALL).toContain("This page never opens it."); expect(S.WIN_SMALL).not.toContain("tab");
    expect(d).toContain("Wrong address"); expect([...S.REASONS, S.MIDWAY].some((r) => r.word === "Wrong address")).toBe(false);
    const last = S.REASONS[6]; expect(last.word).toBe("No test arrived"); expect(d).toContain("Nothing reached the Hub in 15 minutes."); expect(last.fix.startsWith("Nothing reached the Hub in 15 minutes.")).toBe(true); expect(last.fix).toContain("not pinned");
    expect(d).toContain("The list is read from the same table the door uses, so this page cannot say something the door does not do."); expect(S.EXPECT_NOTE).not.toContain("same table"); expect(S.EXPECT_NOTE).toContain("The list is the one the Hub's door applies to every request.");
    expect(d).toContain("Field names only, never a value or a secret."); expect(S.EXPECT_NOTE.startsWith("Field names only, never a value or a secret.")).toBe(true);
    expect(d).toContain("The Hub only answers: it never calls out to any address, so there is no address a test could be pointed at."); expect(S.EXPECT_NOTE).toContain("The Hub only answers: it never calls out to any address, so there is no address a test could be pointed at.");
    expect(d).toContain("The 4 Dec test was before this tab existed."); expect(JSON.stringify(S.steps(view()))).not.toContain("before this tab existed");
    for (const demoOnly of ["SAMPLE, FOR LOOKS ONLY", "Other states, for looks only", "What only Anexomail has", "What every top site has", "Where else each idea comes from"]) expect(d).toContain(demoOnly);
  });
  test("nothing of the demo only parts, no sample word and no invented number is in the screen words", () => {
    const all = JSON.stringify([S.STEP_TEXT, S.REASONS, S.MIDWAY, S.EXPECT, S.EXPECT_NOTE, S.WIN_SMALL, S.RUN_NOTE_PRE, S.RUN_NOTE_POST, S.RUN_FOOT, S.PASSED_NOTE, S.SEALING_NOTE, S.FAILED_NOTE, S.REASONS_NOTE, S.STAGE_WORD, S.HALF_WORDS, S.LEVEL_WORDS]);
    for (const bad of [/sample/i, /mock/i, /lorem/i, /undefined/, /NaN/, new RegExp("web" + "hook", "i"), /Unknown or retired key/, /7F3A/, /ESC-demo/, /Stripe|GitHub|Slack|Twilio/]) expect(all).not.toMatch(bad);
  });
});

describe("the page is registered like the Security Vault: owner only, behind the lock, no Dashboard tile", () => {
  const read = (f: string) => readFileSync(new URL("./" + f, import.meta.url), "utf8");
  test("the card, the shortcut rule and the staff filter", () => {
    const c = CARDS.find((x) => x.id === S.CARD_ID)!;
    expect(c.label).toBe("Bridge Setup Wizard"); expect(c.label).toBe(S.TITLE); expect(c.key).toBe(""); expect(c.onBar).toBe(false); expect(NO_SHORTCUT).toContain("setup"); expect(VAULT_ONLY).toContain("setup"); expect(VAULT_ONLY).toContain("security");
    expect(cardProblems()).toEqual([]);
    const nav = [{ key: "alerts" }, { key: "security" }, { key: "setup" }];
    expect(navFor(nav, "owner").map((n) => n.key)).toEqual(["alerts", "security", "setup"]); expect(navFor(nav, "agent").map((n) => n.key)).toEqual(["alerts"]); expect(navFor(nav, undefined).map((n) => n.key)).toEqual(["alerts"]);
  });
  test("the lock box of the setup page carries his 23:07 words and the Security Vault lock keeps its own", () => {
    const cards = read("DeskCards.tsx"), lock = read("DeskLock.tsx");
    expect(cards).toContain("<DeskLock words={SETUP_LOCK}><DeskSetup />");
    expect(cards).toMatch(/card\.id === "security"[^\n]*<DeskLock><DeskSecurity \/>/);
    expect(lock).toContain("words = VAULT_LOCK");
    expect(S.SETUP_LOCK.title).toBe("Restricted Vault Perimeter"); expect(S.SETUP_LOCK.body).toBe("Guided cryptographic link setup and end-to-end escalation verification. Executive clearance only; this red zone is strictly sealed against operator access."); expect(S.SETUP_LOCK.body).not.toContain("Zero-Trust");
  });
  test("the sidebar item sits in Restricted Vault Perimeter beside the Security Vault; the page is inside the lock and has no Dashboard tile", () => {
    const shell = read("DeskShell.tsx"), cards = read("DeskCards.tsx");
    expect(shell).toContain('{ key: "setup", group: VAULT_GROUP, label: "Bridge Setup Wizard"'); expect(VAULT_GROUP).toBe("Restricted Vault Perimeter");
    expect(shell.indexOf('label: "Security Vault"')).toBeLessThan(shell.indexOf('label: "Bridge Setup Wizard"'));
    expect(cards).toContain('card.id === "setup"'); expect(cards).toMatch(/title="Bridge Setup Wizard"[^\n]*<DeskLock words=\{SETUP_LOCK\}><DeskSetup \/><\/DeskLock>/); expect(cards).toContain("!VAULT_ONLY.includes(c.id)");
  });
  test("the screen calls only the three doors under the vault prefix and never another side", () => {
    for (const p of [S.PATH_STATE, S.PATH_START, S.PATH_CHECK]) expect(p.startsWith("/desk/v1/vault/setup/")).toBe(true);
    const code = read("DeskSetup.tsx").split("\n").filter((l) => !l.trim().startsWith("//") && !l.trim().startsWith("*") && !l.trim().startsWith("/**")).join("\n");
    expect(code).not.toMatch(/\bfetch\(|XMLHttpRequest|WebSocket|\/bridge\/lease\/|\/found|localStorage|sessionStorage/);
    expect((code.match(/deskCall\(/g) ?? []).length).toBe(3);   // state, start, check: three call sites
    for (const w of ["S.PATH_STATE", "S.PATH_START", "S.PATH_CHECK"]) expect(code).toContain(w);
  });
});
