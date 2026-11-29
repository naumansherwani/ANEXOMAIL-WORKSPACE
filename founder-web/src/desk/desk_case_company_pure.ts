// ADMIN DESK desk_case_company_pure.ts (BL-46 B13 step T3d, 29 Nov 2026): pure logic of the CASE CARD company state: "Company: confirmed / waiting for confirmation / not confirmed", with the reason in plain words. No network, no browser.
// Rust door: case_company.rs (/desk/v1/case/company); SQL: AD38 (read-only). The card is READ-ONLY. Fail closed: an answer that is not exactly the expected shape is "not available"; a company is shown only when the state is confirmed; an unknown word is never guessed.
// An unconfirmed company is a plain warning with a reason and what unlocks it (never a guess). The company NAME comes from the Control Plane (name_state ok | missing | unavailable | none).
// RULE 52 COMBO: S = every answer is kernel-verified before it reaches this file; M = N/A; L = this file logs nothing.
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const CTRL = /[\u0000-\u001f\u007f]/;
const text = (v: unknown, max: number): v is string => typeof v === "string" && [...v].length <= max && !CTRL.test(v);
const caseOk = (c: string) => /^[A-Za-z0-9_.:-]{3,64}$/.test(c.trim());
export const MAX_REFS = 50;
export const HOWS = ["verified_domain", "verified_member", "manual_exception", "corrected"] as const;
export const WHYS = ["not_asked", "shared", "unknown", "ambiguous", "multi_member", "unaligned", "unavailable"] as const;
export type How = (typeof HOWS)[number];
export type Why = (typeof WHYS)[number];
export type NameState = "ok" | "missing" | "unavailable" | "none";
export type CaseCompany =
  | { caseRef: string; state: "confirmed"; how: How; tenantId: string; name: string | null; nameState: NameState; correctionWaiting: boolean }
  | { caseRef: string; state: "waiting"; secondsLeft: number }
  | { caseRef: string; state: "not_confirmed"; why: Why };

export function buildCaseCompany(refs: string[]): { case_refs: string[] } | null {
  const r = [...new Set(refs.map((x) => x.trim()))];
  return r.length >= 1 && r.length <= MAX_REFS && r.every(caseOk) ? { case_refs: r } : null;
}
export function parseCaseCompany(j: unknown): CaseCompany[] | null {
  const x = j as Record<string, unknown> | null;
  if (x === null || typeof x !== "object" || !Array.isArray(x.items) || x.items.length < 1 || x.items.length > MAX_REFS) return null;
  const out: CaseCompany[] = [];
  for (const r of x.items as unknown[]) {
    const o = r as Record<string, unknown> | null;
    if (o === null || typeof o !== "object" || typeof o.case_ref !== "string" || !caseOk(o.case_ref) || typeof o.correction_waiting !== "boolean") return null;
    if (o.state === "confirmed") {
      if (!HOWS.includes(o.how as How) || typeof o.tenant_id !== "string" || !UUID.test(o.tenant_id) || o.waiting_kind !== null || o.why !== null || o.seconds_left !== null) return null;
      const ns = o.name_state; if (ns !== "ok" && ns !== "missing" && ns !== "unavailable") return null;
      if (ns === "ok" ? !text(o.tenant_name, 120) : o.tenant_name !== null) return null;
      out.push({ caseRef: o.case_ref, state: "confirmed", how: o.how as How, tenantId: o.tenant_id.toLowerCase(), name: ns === "ok" ? (o.tenant_name as string) : null, nameState: ns, correctionWaiting: o.correction_waiting });
    } else if (o.state === "waiting") {
      if (o.how !== null || o.waiting_kind !== "binding" || o.why !== null || o.tenant_id !== null || !Number.isInteger(o.seconds_left) || (o.seconds_left as number) < 0 || (o.seconds_left as number) > 86400 || o.correction_waiting !== false) return null;
      out.push({ caseRef: o.case_ref, state: "waiting", secondsLeft: o.seconds_left as number });
    } else if (o.state === "not_confirmed") {
      if (o.how !== null || o.waiting_kind !== null || !WHYS.includes(o.why as Why) || o.tenant_id !== null || o.seconds_left !== null || o.correction_waiting !== false) return null;
      out.push({ caseRef: o.case_ref, state: "not_confirmed", why: o.why as Why });
    } else return null;
  }
  return out;
}
const HOW_WORDS: Record<How, string> = {
  verified_domain: "the sender's domain is verified for this company",
  verified_member: "the sender is a verified member of this company",
  manual_exception: "two staff people confirmed it by hand",
  corrected: "it was corrected by two staff people",
};
const WHY_WORDS: Record<Why, string> = {
  not_asked: "The Desk has not checked who sent it yet.",
  shared: "It came from a shared mail provider, which does not show a company.",
  unknown: "The sender is not a known company domain or member.",
  ambiguous: "The sender matches more than one company.",
  multi_member: "The sender belongs to more than one company.",
  unaligned: "The sender's mail could not be verified as coming from that domain.",
  unavailable: "The company check could not be completed. Try again later.",
};
export const companyWords = (c: { name: string | null; nameState: NameState }) => c.nameState === "ok" && c.name !== null ? (c.name === "" ? "a company with no name on record" : c.name) : c.nameState === "missing" ? "a company that no longer exists" : "a company whose name could not be confirmed";
/** Headline + detail of the card, built from the item only. `tone` drives the mark (ok / wait / warn), never colour alone. */
export function cardWords(c: CaseCompany): { tone: "ok" | "wait" | "warn"; head: string; detail: string } {
  if (c.state === "confirmed") return { tone: "ok", head: `Company confirmed: ${companyWords(c)}`, detail: `Because ${HOW_WORDS[c.how]}.${c.correctionWaiting ? " A correction of this company is waiting for a second person." : ""}` };
  if (c.state === "waiting") return { tone: "wait", head: "Company waiting for confirmation", detail: "One staff person proposed a company; a different person has to confirm it. Until then the customer's data stays closed." };
  return { tone: "warn", head: "Company not confirmed", detail: `${WHY_WORDS[c.why]} Until a company is confirmed, the customer's data stays closed. A verified domain, or two staff people confirming by hand, unlocks it.` };
}
