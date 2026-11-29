import { expect, test } from "bun:test";
import { askCorrectionWords, buildCorrection, buildDecideCorrection, buildHistoryOf, confirmedWords, correctionOutcomeWords, hashOk, historyWords, outcomeOfCorrection, parseCaseHistory, parseConfirmed, parsePendingCorrection, reasonProblem } from "./desk_correction_pure";

const A = "123e4567-e89b-12d3-a456-426614174000", B = "223e4567-e89b-12d3-a456-426614174000", P = "323e4567-e89b-12d3-a456-426614174000", H = "0123456789ab";
const R = "The sender domain belongs to another company.";
const item = (o: Record<string, unknown> = {}) => ({ proposal_id: P, case_ref: "C-000123", from_tenant: A, to_tenant: B, reason: R, payload_hash: H, proposer_role: "agent", seconds_left: 3600, mine: false,
  from_tenant_state: "ok", from_tenant_name: "Acme Ltd", to_tenant_state: "ok", to_tenant_name: "Beta GmbH", ...o });

test("the hash is exactly 12 lowercase hex characters", () => { expect(hashOk(H)).toBe(true); for (const b of ["0123456789AB", "0123456789a", "0123456789abc", "", "0123456789a'"]) expect(hashOk(b)).toBe(false); });
test("the reason has the SQL limits, counted after trimming", () => {
  expect(reasonProblem(R)).toBeNull(); expect(reasonProblem("a".repeat(19))).not.toBeNull(); expect(reasonProblem("a".repeat(20))).toBeNull(); expect(reasonProblem("a".repeat(300))).toBeNull(); expect(reasonProblem("a".repeat(301))).not.toBeNull();
  expect(reasonProblem(`   ${"a".repeat(10)}   `)).not.toBeNull(); expect(reasonProblem(`${R}\nsecond line`)).not.toBeNull(); expect(reasonProblem(`${R}\u0000`)).not.toBeNull();
});
test("buildCorrection returns the exact body or null", () => {
  expect(buildCorrection(" C-000123 ", B.toUpperCase(), `  ${R}  `)).toEqual({ case_ref: "C-000123", to_tenant: B, reason: R });
  expect(buildCorrection("ab", B, R)).toBeNull(); expect(buildCorrection("C-1'; drop", B, R)).toBeNull(); expect(buildCorrection("C-000123", "x", R)).toBeNull();
  expect(buildCorrection("C-000123", "00000000-0000-0000-0000-000000000000", R)).toBeNull(); expect(buildCorrection("C-000123", B, "short")).toBeNull();
});
test("a confirmation carries the hash he saw, a denial none", () => {
  expect(buildDecideCorrection(P, true, H)).toEqual({ proposal_id: P, confirm: true, seen: H }); expect(buildDecideCorrection(P, true, null)).toBeNull(); expect(buildDecideCorrection(P, true, "ZZ")).toBeNull();
  expect(buildDecideCorrection(P, false, null)).toEqual({ proposal_id: P, confirm: false }); expect(buildDecideCorrection("x", false, null)).toBeNull();
  expect(buildHistoryOf(" C-000123 ")).toEqual({ case_ref: "C-000123" }); expect(buildHistoryOf("a b")).toBeNull();
});
test("the pending list is parsed exactly or not at all", () => {
  const ok = parsePendingCorrection({ items: [item()] }); expect(ok).not.toBeNull(); expect(ok![0].fromName).toBe("Acme Ltd"); expect(ok![0].toName).toBe("Beta GmbH");
  for (const bad of [{ from_tenant: B }, { reason: "short" }, { payload_hash: "nope" }, { case_ref: "x" }, { seconds_left: -1 }, { mine: "no" }, { from_tenant_state: "weird" }, { to_tenant_state: "ok", to_tenant_name: null }, { from_tenant_state: "missing", from_tenant_name: "Acme" }]) expect(parsePendingCorrection({ items: [item(bad)] })).toBeNull();
  expect(parsePendingCorrection(null)).toBeNull(); expect(parsePendingCorrection({ items: "x" })).toBeNull(); expect(parsePendingCorrection({ items: Array(101).fill(item()) })).toBeNull();
  expect(parsePendingCorrection({ items: [] })).toEqual([]);
});
test("the sentence is built from the item only and says both companies", () => {
  const m = parsePendingCorrection({ items: [item()] })![0]; const s = askCorrectionWords(m);
  expect(s).toContain("C-000123"); expect(s).toContain("Acme Ltd"); expect(s).toContain("Beta GmbH"); expect(s).toContain("closed");
  const u = parsePendingCorrection({ items: [item({ from_tenant_state: "unavailable", from_tenant_name: null, to_tenant_state: "missing", to_tenant_name: null })] })![0];
  expect(askCorrectionWords(u)).toContain("could not be confirmed"); expect(askCorrectionWords(u)).toContain("no longer exists");
});
test("the history is parsed exactly and read in order", () => {
  const h = parseCaseHistory({ items: [{ step: 0, what: "bound", tenant_id: A, at: "2026-11-29T10:00:00+00", source: "verified_domain", tenant_id_state: "ok", tenant_id_name: "Acme Ltd" }, { step: 1, what: "corrected", tenant_id: B, at: "2026-11-29T12:00:00+00", source: "correction", tenant_id_state: "ok", tenant_id_name: "Beta GmbH" }] });
  expect(h).not.toBeNull(); expect(historyWords(h![0])).toBe("First bound to Acme Ltd on 2026-11-29"); expect(historyWords(h![1])).toContain("Corrected to Beta GmbH");
  expect(parseCaseHistory({ items: [] })).toBeNull(); expect(parseCaseHistory({ items: [{ step: 0, what: "other", tenant_id: A, at: "x", source: "s", tenant_id_state: "ok", tenant_id_name: "N" }] })).toBeNull();
});
test("the confirmation answer carries the old company and the counts, or it is not shown", () => {
  const c = parseConfirmed({ outcome: "confirmed", from_tenant: A, from_name: "Acme Ltd", consents_cancelled: 1, consents_revoked: 2 }); expect(c).not.toBeNull();
  expect(confirmedWords(c!)).toContain("1 open consent request"); expect(confirmedWords(c!)).toContain("2 live access window"); expect(confirmedWords(c!)).toContain("Acme Ltd");
  expect(confirmedWords({ fromName: null, cancelled: 0, revoked: 0 })).toContain("the company it was wrongly bound to");
  for (const bad of [{ outcome: "denied" }, { from_tenant: "x" }, { consents_cancelled: -1 }, { consents_revoked: 1.5 }, { from_name: 5 }]) expect(parseConfirmed({ outcome: "confirmed", from_tenant: A, from_name: null, consents_cancelled: 0, consents_revoked: 0, ...bad })).toBeNull();
});
test("every Rust word is plain and an unknown word is a refusal", () => {
  for (const w of ["proposed", "denied", "withdrawn", "same_person", "no_right", "not_active_staff", "bad_tenant", "no_tenant", "bad_reason", "no_case", "not_bound", "same_tenant", "already_open", "too_many_open", "expired", "already_decided", "no_proposal", "not_proposer", "payload_changed", "moved"]) expect(correctionOutcomeWords(w)).not.toContain("did not accept");
  expect(correctionOutcomeWords("hacked")).toContain("did not accept"); expect(correctionOutcomeWords(null)).toContain("did not accept"); expect(outcomeOfCorrection({ outcome: "moved" })).toBe("moved"); expect(outcomeOfCorrection(7)).toBeNull();
});
