import { expect, test } from "bun:test";
import { HOWS, WHYS, buildCaseCompany, cardWords, companyWords, parseCaseCompany } from "./desk_case_company_pure";

const T = "123e4567-e89b-12d3-a456-426614174000";
const conf = (o: Record<string, unknown> = {}) => ({ case_ref: "C-000123", state: "confirmed", how: "verified_domain", waiting_kind: null, why: null, tenant_id: T, seconds_left: null, correction_waiting: false, name_state: "ok", tenant_name: "Acme Ltd", ...o });
const wait = (o: Record<string, unknown> = {}) => ({ case_ref: "C-000124", state: "waiting", how: null, waiting_kind: "binding", why: null, tenant_id: null, seconds_left: 3600, correction_waiting: false, name_state: "none", tenant_name: null, ...o });
const notc = (o: Record<string, unknown> = {}) => ({ case_ref: "C-000125", state: "not_confirmed", how: null, waiting_kind: null, why: "shared", tenant_id: null, seconds_left: null, correction_waiting: false, name_state: "none", tenant_name: null, ...o });

test("the request is bounded, unique and strict", () => {
  expect(buildCaseCompany([" C-000123 ", "C-000123"])).toEqual({ case_refs: ["C-000123"] }); expect(buildCaseCompany([])).toBeNull(); expect(buildCaseCompany(["ab"])).toBeNull(); expect(buildCaseCompany(["a b"])).toBeNull();
  expect(buildCaseCompany(Array.from({ length: 50 }, (_, i) => `C-${String(i).padStart(6, "0")}`))).not.toBeNull(); expect(buildCaseCompany(Array.from({ length: 51 }, (_, i) => `C-${String(i).padStart(6, "0")}`))).toBeNull();
});
test("every state parses exactly", () => {
  const a = parseCaseCompany({ items: [conf(), wait(), notc()] }); expect(a).not.toBeNull(); expect(a!.map((x) => x.state)).toEqual(["confirmed", "waiting", "not_confirmed"]);
  for (const h of HOWS) expect(parseCaseCompany({ items: [conf({ how: h })] })).not.toBeNull();
  for (const w of WHYS) expect(parseCaseCompany({ items: [notc({ why: w })] })).not.toBeNull();
});
test("anything odd is refused, a company is never shown unless confirmed", () => {
  for (const bad of [conf({ how: "guess" }), conf({ how: null }), conf({ tenant_id: null }), conf({ tenant_id: "x" }), conf({ why: "shared" }), conf({ name_state: "weird" }), conf({ name_state: "ok", tenant_name: null }), conf({ name_state: "missing", tenant_name: "Acme" }), conf({ correction_waiting: "no" }),
    wait({ tenant_id: T }), wait({ seconds_left: -1 }), wait({ seconds_left: 86401 }), wait({ waiting_kind: "other" }), wait({ correction_waiting: true }), notc({ tenant_id: T }), notc({ why: "resolved" }), notc({ why: null }), notc({ seconds_left: 5 }), { ...conf(), state: "maybe" }, conf({ case_ref: "x" })])
    expect(parseCaseCompany({ items: [bad] })).toBeNull();
  expect(parseCaseCompany(null)).toBeNull(); expect(parseCaseCompany({ items: [] })).toBeNull(); expect(parseCaseCompany({ items: "x" })).toBeNull(); expect(parseCaseCompany({ items: Array(51).fill(conf()) })).toBeNull();
});
test("the card words are built from the item only", () => {
  const [c, w, n] = parseCaseCompany({ items: [conf({ correction_waiting: true, how: "corrected" }), wait(), notc({ why: "unaligned" })] })!;
  const a = cardWords(c); expect(a.tone).toBe("ok"); expect(a.head).toBe("Company confirmed: Acme Ltd"); expect(a.detail).toContain("corrected by two staff"); expect(a.detail).toContain("correction of this company is waiting");
  expect(cardWords(w).tone).toBe("wait"); expect(cardWords(w).detail).toContain("stays closed");
  const b = cardWords(n); expect(b.tone).toBe("warn"); expect(b.head).toBe("Company not confirmed"); expect(b.detail).toContain("could not be verified"); expect(b.detail).toContain("unlocks it");
  expect(companyWords({ name: null, nameState: "unavailable" })).toContain("could not be confirmed"); expect(companyWords({ name: null, nameState: "missing" })).toContain("no longer exists"); expect(companyWords({ name: "", nameState: "ok" })).toContain("no name on record");
});
