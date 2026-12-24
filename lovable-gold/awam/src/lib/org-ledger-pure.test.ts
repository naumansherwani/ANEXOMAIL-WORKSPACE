import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { personLabel, EMPTY_FILTER, exportAvailability, exportFilter, exportWords, filterIsOn, filterLines, kindOf, LEDGER_KINDS, resultOf, scanWords, setByWords } from "./org-ledger-pure";

const lines = [
  { seq: 1, actor: "own@co.test", action: "policy.enable", target: "p1", created_at: "2026-12-10T10:00:00Z" },
  { seq: 2, actor: "own@co.test", action: "refused:member.revoke", target: "revoke_burst", created_at: "2026-12-11T10:00:00Z" },
  { seq: 3, actor: "adm@co.test", action: "session.kill", target: "50%_off", created_at: "2026-12-12T10:00:00Z" },
  { seq: 4, actor: "staff:hub:op-7", action: "staff.access:mail_metadata", target: "grant", created_at: "2026-12-12T11:00:00Z" },
];

describe("ORG-S3 ledger rules (parity with SQL E231)", () => {
  test("the kinds are the same closed list as org_export_kind231 and org_export_filter231", () => {
    expect(kindOf("member.revoke")).toBe("member_revokes");
    expect(kindOf("refused:member.revoke")).toBe("member_revokes");
    expect(kindOf("policy.disable")).toBe("policy_changes");
    expect(kindOf("session.kill")).toBe("session_kills");
    expect(kindOf("break_glass.grant")).toBe("break_glass");
    expect(kindOf("mailbox.create")).toBe("mailboxes");
    expect(kindOf("export.make")).toBe("exports");
    expect(kindOf("staff.access:billing")).toBe("staff_access");
    expect(kindOf("risk.scan")).toBe("scans");
    expect(kindOf("anything")).toBe("other");
    expect(kindOf("member.role")).toBe("role_changes");
    expect(kindOf("refused:member.role")).toBe("role_changes");
    expect(LEDGER_KINDS.map((k) => k[0])).toContain("role_changes");
    expect(personLabel("u1", { u1: "ali@company.com" })).toBe("ali@company.com");
    expect(personLabel("u9", { u1: "ali@company.com" })).toBe("u9");
    expect(personLabel(null, {})).toBe("");
    const sql = readFileSync(new URL("../../docs/cursor-work/sql/E278_org_k_series_close.sql", import.meta.url), "utf8");
    for (const [k] of LEDGER_KINDS) expect(sql).toContain(`'${k}'`);
  });
  test("Success or Refused", () => {
    expect(resultOf("refused:member.revoke")).toBe("refused");
    expect(resultOf("member.revoke")).toBe("ok");
  });
  test("filters: kind, result, plain-text search (no pattern), days", () => {
    expect(filterIsOn(EMPTY_FILTER)).toBe(false);
    expect(filterLines(lines, { ...EMPTY_FILTER, result: "refused" }).map((l) => l.seq)).toEqual([2]);
    expect(filterLines(lines, { ...EMPTY_FILTER, kinds: ["session_kills", "policy_changes"] }).map((l) => l.seq)).toEqual([1, 3]);
    expect(filterLines(lines, { ...EMPTY_FILTER, q: "%_" }).map((l) => l.seq)).toEqual([3]);
    expect(filterLines(lines, { ...EMPTY_FILTER, q: "%" }).length).toBe(1);
    expect(filterLines(lines, { ...EMPTY_FILTER, q: "nobody" }).length).toBe(0);
    expect(filterIsOn({ ...EMPTY_FILTER, q: "x" })).toBe(true);
  });
  test("the export filter is what the SQL door accepts", () => {
    const f = exportFilter({ q: " op-7 ", kinds: ["staff_access"], result: "ok", from: "2026-12-12", to: "" });
    expect(f.kinds).toEqual(["staff_access"]);
    expect(f.result).toBe("ok");
    expect(f.q).toBe("op-7");
    expect(typeof f.from).toBe("string");
    expect("to" in f).toBe(false);
    expect((exportFilter({ ...EMPTY_FILTER, q: "a".repeat(300) }).q as string).length).toBe(200);
  });
  test("every door answer has plain words; an unknown answer says the result is unknown", () => {
    for (const c of ["nothing_to_export", "export_burst", "forbidden", "expired", "export_changed", "org_writes_disabled", "too_many_lines"]) expect(exportWords(c)).not.toContain("could not confirm");
    expect(exportWords(undefined)).toContain("It may already be saved");
    expect(exportWords("something_new")).toContain("Press Refresh");
  });
  test("the Run scan answers: nothing found, found, no permission, switched off, unknown", () => {
    expect(scanWords(0, {}).title).toBe("Scan finished. No new alerts.");
    expect(scanWords(0, {}).tone).toBe("good");
    expect(scanWords(1, { admin_no_mfa: 1 }).title).toBe("Scan finished. 1 new alert.");
    expect(scanWords(3, { admin_no_mfa: 2, dormant_admin: 1 }).body).toContain("2 admin no mfa, 1 dormant admin");
    expect(scanWords(-1, {}, 403).title).toBe("No permission");
    expect(scanWords(-1, {}, 423).title).toBe("Scan not run");
    // a failed call never says nothing was found
    expect(scanWords(-1, {}, 500).title).toBe("Result unknown");
    expect(scanWords(-1, {}, 500).tone).toBe("warn");
  });
});

describe("export availability (ORG-154)", () => {
  test("a company with no ledger line cannot export and is told why in plain words", () => {
    const a = exportAvailability(0);
    expect(a.ok).toBe(false);
    expect(a.reason).toBe("Nothing to export yet. The first admin action in your company becomes the first line.");
  });
  test("one line or more offers the export, with no reason", () => {
    expect(exportAvailability(1)).toEqual({ ok: true, reason: "" });
    expect(exportAvailability(200)).toEqual({ ok: true, reason: "" });
  });
  test("while the ledger is still loading nothing is offered and nothing is said", () => {
    expect(exportAvailability(undefined)).toEqual({ ok: false, reason: "" });
  });
});

describe("who set it (E232, ORG-166)", () => {
  test("a real name only when a door made the change, never an invented one", () => {
    expect(setByWords({ set_by: "own@co.test", set_by_known: true, op: "update" })).toBe("Set by own@co.test");
    expect(setByWords({ set_by: null, set_by_known: false, op: "update" })).toBe("Who set this was not recorded");
    expect(setByWords({ set_by: null, set_by_known: false, op: "snapshot" })).toBe("In place when history began");
    expect(setByWords({ set_by: null, set_by_known: true, op: "update" })).toBe("Who set this was not recorded");
  });
  test("an answer from before E232 says nothing", () => {
    expect(setByWords({})).toBe("");
  });
  test("the screen uses the rule and the SQL answers the fields", () => {
    const screen = readFileSync(new URL("../components/app/org/WhoWasWho.tsx", import.meta.url), "utf8");
    expect(screen).toContain("setByWords(m)");
    const sql = readFileSync(new URL("../../docs/cursor-work/sql/E232_org_who_set_the_role.sql", import.meta.url), "utf8");
    expect(sql).toContain("'set_by_known', x.actor is not null");
  });
});
