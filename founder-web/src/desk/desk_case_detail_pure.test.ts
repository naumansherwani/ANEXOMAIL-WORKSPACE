import { describe, expect, test } from "bun:test";
import { parseCase, pathStep, firstAnswer, toClose, filterEvents, whoOf, nextWords, viewersWords, caseFromSearch, caseLink, asOfIso, crossingWords, proofWords, KIND_WORDS, PATH } from "./desk_case_detail_pure";
import { readFileSync } from "node:fs";

const t0 = "2026-12-08T01:00:00Z";
const good = { why: "ok", case_no: "ESC-261208-00123", public_no: "ANEXO-M-ESC-000123", company_ref: "co-42", reason: "other", priority: "high", status: "in_review",
  created_at: t0, as_of: "2026-12-08T02:00:00Z", live: true, target_minutes: 60, due_at: "2026-12-08T02:00:00Z", first_seen_at: "2026-12-08T01:12:00Z", route: "executive_command",
  by: "Agent One", guide: "R5", events: [{ kind: "created", at: t0, by: "Agent One" }, { kind: "queued", at: t0, by: "System" }, { kind: "received", at: "2026-12-08T01:12:00Z", by: "Bilal" }, { kind: "in_review", at: "2026-12-08T01:20:00Z", by: "Bilal" }],
  related: [{ public_no: "ANEXO-M-ESC-000119", reason: "suspended", status: "closed" }], related_open: 0, related_closed_90: 1, crossing: { at: t0, tries: 1 }, viewers: ["Bilal R."],
  prev_no: "ANEXO-M-ESC-000119", next_no: null, record_ok: true, events_checked: 4, proof_events: 4, proof_digest: "0123456789abcdef", first_answer_met: true, past_due: false };

describe("case page (U9)", () => {
  test("a good answer parses into the case", () => { const a = parseCase(good); expect(a?.kind).toBe("ok"); if (a?.kind === "ok") { expect(a.c.publicNo).toBe("ANEXO-M-ESC-000123"); expect(a.c.events[1].by).toBe("System"); expect(a.c.crossing?.tries).toBe(1); } });
  test("a wrong shape is refused, never guessed", () => {
    for (const bad of [{ ...good, public_no: "ANEXOM-ESC-261208-00123" }, { ...good, public_no: "ANEXO-M-ESC-261208-00123" }, { ...good, public_no: "ANEXO-M-ESC-12" }, { ...good, priority: "asap" }, { ...good, events_checked: 3 }, { ...good, status: "hacked" },
      { ...good, events: [{ kind: "created", at: t0 }] }, { ...good, viewers: [1] }, { ...good, next_no: "x" }, { ...good, crossing: { at: t0, tries: 0 } }, { ...good, route: "nowhere" }, { ...good, proof_digest: "zz" }, { ...good, past_due: "no" }, { ...good, proof_events: 2 }, null, "x"]) expect(parseCase(bad)).toBeNull();
  });
  test("closed words pass through", () => { expect(parseCase({ why: "slow_down" })).toEqual({ kind: "word", why: "slow_down" }); expect(parseCase({ why: "not_yet", public_no: good.public_no, created_at: t0 })?.kind).toBe("not_yet"); expect(parseCase({ why: "evil" })).toBeNull(); });
  test("the path follows the events", () => { expect([pathStep("queued"), pathStep("received"), pathStep("in_review"), pathStep("returned"), pathStep("closed"), pathStep("stuck")]).toEqual([0, 1, 2, 3, 4, -1]); expect(PATH.length).toBe(5); });
  test("the clocks use the real target and turn amber at 50 and red at 90 percent", () => {
    const c = (parseCase(good) as { kind: "ok"; c: never }).c as Parameters<typeof firstAnswer>[0];
    expect(firstAnswer(c, Date.parse("2026-12-08T01:30:00Z")).words).toBe("12 min (target 1 h) · met");
    expect(toClose(c, Date.parse("2026-12-08T01:20:00Z")).tone).toBe("ok"); expect(toClose(c, Date.parse("2026-12-08T01:35:00Z")).tone).toBe("warn"); expect(toClose(c, Date.parse("2026-12-08T01:56:00Z")).tone).toBe("late");
    expect({ ...c, pastDue: true } && toClose({ ...c, pastDue: true }, Date.parse("2026-12-08T02:10:00Z")).words).toBe("10 min past the due time"); expect(firstAnswer({ ...c, firstAnswerMet: false }, 0).words).toContain("missed");
  });
  test("activity filters by who did it", () => { const a = parseCase(good); if (a?.kind !== "ok") throw 0; expect(filterEvents(a.c.events, "system").length).toBe(1); expect(filterEvents(a.c.events, "team").length).toBe(3); expect(whoOf({ kind: "decided", at: t0, by: "x" })).toBe("executive"); });
  test("plain words", () => { const a = parseCase(good); if (a?.kind !== "ok") throw 0; expect(viewersWords(["Bilal R."])).toBe("Bilal R. is also viewing"); expect(viewersWords([])).toBeNull(); expect(crossingWords(a.c)).toContain("first try"); expect(proofWords(a.c)).toContain("4 events checked · mark 0123456789abcdef"); expect(nextWords(a.c)).toContain("Executive Command"); });
  test("the link opens by the new and the old mark and refuses junk", () => { expect(caseFromSearch("?case=anexom-esc-261208-00123")).toBe("ANEXO-M-ESC-261208-00123"); expect(caseFromSearch(caseLink("ANEXO-M-ESC-261208-00123").split("?")[1])).toBe("ANEXO-M-ESC-261208-00123"); expect(caseFromSearch("?case=anexo-m-esc-000037")).toBe("ANEXO-M-ESC-000037"); expect(caseFromSearch("?case=ANEXO-M-ESC-37")).toBeNull(); expect(caseFromSearch("?case=x'drop")).toBeNull(); expect(caseFromSearch("")).toBeNull(); });
  test("a time in the future means now", () => { expect(asOfIso(Date.parse(t0), Date.parse("2026-12-09T00:00:00Z"))).toBe("2026-12-08T01:00:00.000Z"); expect(asOfIso(Date.now() + 9e6, Date.now())).toBeNull(); });
  test("no banned word on the page", () => { const words = Object.values(KIND_WORDS).join(" ") + readFileSync(new URL("./DeskCaseDetail.tsx", import.meta.url), "utf8"); for (const w of [/\bowner\b/i, /founder/i, /Administrator/, /Admin Desk/, /admindesk/, /#[0-9a-f]{0,2}(7fd6a4|22c55e)/i]) expect(w.test(words)).toBe(false); });
});

describe("case page actor ids (his 9 Dec 2026 order: no name join)", () => {
  const A = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa", B = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb";
  const withIds = () => ({ ...good, by_id: A, events: good.events.map((e, i) => ({ ...e, by_id: i === 1 ? null : i === 0 ? A : B })), viewer_ids: [B] });
  test("the old answer parses and every id is null", () => { const r = parseCase(good)!; expect(r.kind).toBe("ok"); if (r.kind === "ok") { expect(r.c.byId).toBeNull(); expect(r.c.events.every((e) => e.byId === null)).toBe(true); expect(r.c.viewerIds).toEqual([null]); } });
  test("the new answer gives the maker, every step and every viewer his id", () => { const r = parseCase(withIds())!; if (r.kind !== "ok") throw new Error("not ok"); expect(r.c.byId).toBe(A); expect(r.c.events.map((e) => e.byId)).toEqual([A, null, B, B]); expect(r.c.viewerIds).toEqual([B]); });
  test("an id that is not a lower-case uuid refuses the whole answer", () => { for (const bad of ["x", A.toUpperCase(), 5, A + "0"]) { expect(parseCase({ ...withIds(), by_id: bad })).toBeNull(); expect(parseCase({ ...withIds(), viewer_ids: [bad] })).toBeNull(); expect(parseCase({ ...withIds(), events: good.events.map((e) => ({ ...e, by_id: bad })) })).toBeNull(); } });
  test("viewer_ids of another length than the names are refused", () => { expect(parseCase({ ...withIds(), viewer_ids: [] })).toBeNull(); expect(parseCase({ ...withIds(), viewer_ids: [A, B] })).toBeNull(); expect(parseCase({ ...withIds(), viewer_ids: "x" })).toBeNull(); });
  test("the page hands the ids to the avatar and never joins by name when it has one", () => { const t = readFileSync(new URL("./DeskCaseDetail.tsx", import.meta.url), "utf8"); expect(t.includes("actor={cs.byId}") && t.includes("actor={e.byId}")).toBe(true); const u = readFileSync(new URL("./DeskStaff.tsx", import.meta.url), "utf8"); expect(u.includes("actor={p.id}") && u.includes("actor={e.whoId}")).toBe(true); });
});

