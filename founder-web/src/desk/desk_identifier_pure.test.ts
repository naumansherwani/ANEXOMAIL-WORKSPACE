import { expect, test } from "bun:test";
import { askWords, buildDecideIdent, buildEnd, buildProposeNumber, hashOk, identOutcomeWords, outcomeOfIdent, parsePendingIdent, END_REASONS } from "./desk_identifier_pure";

const T = "123e4567-e89b-12d3-a456-426614174000", P = "223e4567-e89b-12d3-a456-426614174000", H = "0123456789ab";
const item = (o: Record<string, unknown> = {}) => ({ proposal_id: P, kind: "set", tenant_id: T, registry_id: 7, register_name: "Corporate Registry", country_code: "PK", number_norm: "0123456", identifier_id: null, end_why: null, payload_hash: H, proposer_role: "agent", seconds_left: 3600, mine: false, name_state: "ok", tenant_name: "Acme Ltd", ...o });

test("the hash is exactly 12 lowercase hex characters", () => { expect(hashOk(H)).toBe(true); for (const b of ["0123456789AB", "0123456789a", "0123456789abc", "", "0123456789a'"]) expect(hashOk(b)).toBe(false); });
test("buildProposeNumber returns the exact body or null", () => {
  expect(buildProposeNumber(T.toUpperCase(), 7, " 012 3456 ")).toEqual({ tenant_id: T, registry_id: 7, number: "012 3456" });
  expect(buildProposeNumber("x", 7, "1")).toBeNull(); expect(buildProposeNumber("00000000-0000-0000-0000-000000000000", 7, "1")).toBeNull();
  expect(buildProposeNumber(T, null, "1")).toBeNull(); expect(buildProposeNumber(T, 0, "1")).toBeNull(); expect(buildProposeNumber(T, 7, "  ")).toBeNull();
  expect(buildProposeNumber(T, 7, "1\n2")).toBeNull(); expect(buildProposeNumber(T, 7, "x".repeat(81))).toBeNull();
});
test("buildEnd needs a real identifier and one of the two reasons", () => {
  expect(buildEnd(5, "wrong")).toEqual({ identifier_id: 5, why: "wrong" }); expect(buildEnd(5, "withdrawn")).toEqual({ identifier_id: 5, why: "withdrawn" });
  expect(buildEnd(0, "wrong")).toBeNull(); expect(buildEnd(5, "because")).toBeNull(); expect(buildEnd(1.5, "wrong")).toBeNull();
  expect(END_REASONS.map(([k]) => k)).toEqual(["wrong", "withdrawn"]);
});
test("a confirmation must carry the hash the checker saw, a denial carries none", () => {
  expect(buildDecideIdent(P, true, H)).toEqual({ proposal_id: P, confirm: true, seen: H });
  expect(buildDecideIdent(P, true, null)).toBeNull(); expect(buildDecideIdent(P, true, "ZZ")).toBeNull();
  expect(buildDecideIdent(P, false, null)).toEqual({ proposal_id: P, confirm: false }); expect(buildDecideIdent("x", false, null)).toBeNull();
});
test("parsePendingIdent accepts the exact shape and fails closed on anything else", () => {
  expect(parsePendingIdent({ items: [] })).toEqual([]);
  const ok = parsePendingIdent({ items: [item()] })!; expect(ok[0]).toMatchObject({ id: P, kind: "set", number: "0123456", hash: H, tenantName: "Acme Ltd", identifierId: null, endWhy: null, mine: false });
  const end = parsePendingIdent({ items: [item({ kind: "end", identifier_id: 9, end_why: "wrong" })] })!; expect(end[0]).toMatchObject({ kind: "end", identifierId: 9, endWhy: "wrong" });
  for (const bad of [{ kind: "other" }, { payload_hash: "nope" }, { tenant_id: "x" }, { registry_id: 0 }, { number_norm: "" }, { number_norm: "a\nb" }, { seconds_left: -1 }, { mine: "yes" }, { identifier_id: 3 }, { kind: "end", identifier_id: null, end_why: "wrong" }, { kind: "end", identifier_id: 3, end_why: "x" },
    { name_state: "ok", tenant_name: null }, { name_state: "missing", tenant_name: "Acme" }, { name_state: "weird" }, { proposer_role: "x".repeat(21) }]) expect(parsePendingIdent({ items: [item(bad)] })).toBeNull();
  expect(parsePendingIdent(null)).toBeNull(); expect(parsePendingIdent({ items: "x" })).toBeNull(); expect(parsePendingIdent({ items: Array.from({ length: 101 }, () => item()) })).toBeNull();
});
test("the sentence the checker confirms is built from the pending item only and never guesses a name", () => {
  const set = parsePendingIdent({ items: [item()] })![0]; expect(askWords(set)).toBe("Record number 0123456 in Corporate Registry (PK) for Acme Ltd.");
  const gone = parsePendingIdent({ items: [item({ name_state: "missing", tenant_name: null })] })![0]; expect(askWords(gone)).toContain("no longer exists");
  const un = parsePendingIdent({ items: [item({ name_state: "unavailable", tenant_name: null })] })![0]; expect(askWords(un)).toContain("could not be confirmed");
  const end = parsePendingIdent({ items: [item({ kind: "end", identifier_id: 9, end_why: "withdrawn" })] })![0]; expect(askWords(end)).toContain("End number 0123456"); expect(askWords(end)).toContain("gave this number up");
});
test("every closed word of the Rust doors has its own plain sentence and an unknown word is a refusal", () => {
  const known = ["proposed", "confirmed", "denied", "withdrawn", "same_person", "no_right", "not_active_staff", "bad_tenant", "no_tenant", "no_register", "bad_number", "wrong_shape", "already", "taken", "already_open", "too_many_open", "no_identifier", "bad_reason", "expired", "already_decided", "no_proposal", "not_proposer", "payload_changed", "writer_refused"];
  const seen = new Set(known.map((w) => identOutcomeWords(w))); expect(seen.size).toBe(known.length);
  expect(identOutcomeWords("hacked")).toBe(identOutcomeWords(null)); expect(identOutcomeWords(null)).toContain("Nothing was changed");
  expect(outcomeOfIdent({ outcome: "taken" })).toBe("taken"); expect(outcomeOfIdent({ outcome: 5 })).toBeNull(); expect(outcomeOfIdent(null)).toBeNull();
});
