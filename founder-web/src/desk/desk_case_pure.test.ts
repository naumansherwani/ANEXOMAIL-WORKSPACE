import { describe, expect, test } from "bun:test";
import { ARRIVING_REASONS, MONEY_REASONS, PRIORITIES, REASONS, reasonLabel, reasonsOf, routeOf, sendButtonWords, whereRows, TARGET_MIN, buildBody, companyOk, newRequestId, noteProblem, parseCases, parseCreated, reasonWords, requestIdOk, statusWords, targetWords } from "./desk_case_pure";

const f = (o: Partial<Parameters<typeof buildBody>[0]> = {}) => ({ requestId: "req-aaaaaaaaaaaaaaaa", company: "TESTCO001", reason: "suspended" as const, priority: "high" as const, auditRef: "audit:abc1", note: "asked twice", ...o });
describe("escalate body", () => {
  test("a good form becomes the exact body, with the flag and the runbook that belong to the reason", () => {
    expect(buildBody(f())).toEqual({ request_id: "req-aaaaaaaaaaaaaaaa", company_ref: "TESTCO001", reason: "suspended", priority: "high", flag: "suspended", audit_ref: "audit:abc1", note: "asked twice", runbook_key: "R5" });
    expect(buildBody(f({ reason: "other" }))?.runbook_key).toBeUndefined(); expect(buildBody(f({ reason: "other" }))?.flag).toBe("none");
  });
  test("a bad company, request id, audit reference or note is refused before it leaves the screen", () => {
    for (const o of [{ company: "ab" }, { company: "a b c" }, { requestId: "short" }, { auditRef: "has space" }, { note: "x".repeat(281) }, { note: "line\nbreak" }, { note: "we will refund you" }, { note: "I promise a fix" }, { note: "costs £5" }]) expect(buildBody(f(o))).toBeNull();   // no-money-gate-ok
    expect(noteProblem("")).toBeNull(); expect(noteProblem("customer cannot sign in since morning")).toBeNull();
  });
  test("request id: random, 16..64 plain characters, a new one each time", () => { const a = newRequestId(), b = newRequestId(); expect(requestIdOk(a)).toBe(true); expect(a).not.toBe(b); expect(requestIdOk("req-" + "z".repeat(61))).toBe(false); });
  test("every reason has words and every priority has a target that is never called a promise", () => {
    expect(REASONS.every((r) => reasonWords(r[0]).length > 3)).toBe(true); expect(PRIORITIES.every((p) => TARGET_MIN[p[0]] > 0)).toBe(true);
    expect(targetWords("urgent")).toContain("15 minutes"); expect(targetWords("high")).toContain("1 hour"); expect(targetWords("normal")).toContain("4 hours"); expect(targetWords("normal")).toContain("not a promise"); expect(companyOk(" TESTCO001 ")).toBe(true);
  });
});
describe("answers fail closed", () => {
  test("created", () => {
    expect(parseCreated({ case_no: "ESC-231123-00042", status: "queued", duplicate: false })).toEqual({ caseNo: "ESC-231123-00042", status: "queued", duplicate: false });
    for (const bad of [null, {}, { case_no: "x", status: "queued", duplicate: false }, { case_no: "ESC-231123-00042", status: 1, duplicate: false }, { case_no: "ESC-231123-00042", status: "queued", duplicate: "no" }]) expect(parseCreated(bad)).toBeNull();
  });
  const row = { case_no: "ESC-231123-00042", company_ref: "TESTCO001", reason: "suspended", priority: "high", status: "queued", created_at: "2026-11-23T00:00:00Z", target_minutes: 60, by: "Agent" };
  test("list", () => {
    expect(parseCases([row])?.[0]).toMatchObject({ caseNo: "ESC-231123-00042", targetMin: 60, status: "queued" }); expect(parseCases([])).toEqual([]);
    for (const bad of [null, {}, [null], [{ ...row, status: "weird" }], [{ ...row, priority: "asap" }], [{ ...row, target_minutes: "60" }], [{ ...row, by: 5 }]]) expect(parseCases(bad)).toBeNull();
  });
  test("status words are honest: queued says it waits to be received, nothing promises a time", () => { expect(statusWords("queued")).toContain("waiting to be received"); expect(statusWords("stuck")).toContain("person"); expect(statusWords("nope")).toBe("Unknown"); for (const s of ["created", "received", "decided", "returned", "closed"]) expect(/promise|refund|guarantee/i.test(statusWords(s))).toBe(false); });   // no-money-gate-ok
});

import { readFileSync as rf59 } from "node:fs";
test("FD5-13 the Desk word lists equal the AD59 registry; the three arriving words have plain labels and are not in the staff form", () => {
  const sql = rf59(new URL("../../../docs/claude/anexomail-command-center/admin-desk/sql/AD59.sql", import.meta.url), "utf8");
  const rows = [...sql.matchAll(/^  \('([a-z_]+)',\s+'([^']+)',\s+(true|false),\s+'(AD10|AD59)', '\\x00'\)/gm)].map((m) => [m[1], m[2], m[4]]);
  expect(rows.length).toBe(13);
  expect(rows.filter((r) => r[2] === "AD10").map((r) => [r[0], r[1]])).toEqual(REASONS.map((r) => [r[0], r[1]]));
  expect(rows.filter((r) => r[2] === "AD59").map((r) => [r[0], r[1]])).toEqual(ARRIVING_REASONS.map((r) => [r[0], r[1]]));
  expect(reasonWords("payment_dispute")).toBe("Payment dispute"); expect(reasonWords("billing_error")).toBe("Billing error"); expect(reasonWords("suspected_payment_fraud")).toBe("Suspected payment fraud");
  expect(REASONS.some((r) => (ARRIVING_REASONS.map((a) => a[0]) as string[]).includes(r[0]))).toBe(false);
  expect(rows.some((r) => /refund|credit|compensat|discount/i.test(r[0] + r[1]))).toBe(false);   // no-money-gate-ok
});

test("FO6-16..22 the route follows the reason alone and equals the AD59 money flag; the words are plain", () => {
  const sql = rf59(new URL("../../../docs/claude/anexomail-command-center/admin-desk/sql/AD59.sql", import.meta.url), "utf8");
  const rows = [...sql.matchAll(/^  \('([a-z_]+)',\s+'([^']+)',\s+(true|false),\s+'AD10'/gm)].map((m) => [m[1], m[3] === "true"] as const);
  expect(rows.length).toBe(10);
  expect(rows.filter((r) => r[1]).map((r) => r[0]).sort()).toEqual([...MONEY_REASONS].sort());
  for (const [w, money] of rows) expect(routeOf(w)).toBe(money ? "executive" : "staff");
  expect(reasonsOf("executive").length + reasonsOf("staff").length).toBe(REASONS.length);
  expect(reasonLabel("other")).toBe("Other money matter"); expect(reasonLabel("cannot_sign_in")).toBe("Cannot sign in"); expect(reasonWords("other")).toBe("Other money matter");
  expect(sendButtonWords("executive")).toBe("Escalate to Executive Command"); expect(sendButtonWords("staff")).toBe("Open this case in my queue");
  const m = whereRows("suspended", "urgent"); expect(m.find((r) => r[0] === "Goes to")?.[1]).toBe("Executive Command"); expect(m.find((r) => r[0] === "Target to answer")?.[1]).toBe("15 minutes");
  const k = whereRows("cannot_sign_in", "urgent"); expect(k.find((r) => r[0] === "Stays with")?.[1]).toBe("You and your team"); expect(k.some((r) => r[0] === "Goes to")).toBe(false);
  expect(JSON.stringify([m, k])).not.toMatch(/owner|founder|Administrator/i);
});
