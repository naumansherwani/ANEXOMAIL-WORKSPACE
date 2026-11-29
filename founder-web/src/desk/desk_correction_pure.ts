// ADMIN DESK desk_correction_pure.ts (BL-46 B13 step T5, 29 Nov 2026): pure logic of the CORRECTION of a wrong case-to-company binding. No network, no browser.
// Rust doors: case_correction.rs (/desk/v1/case/correction/*); SQL: AD37. The second person confirms in his OWN session and confirms ONLY what his screen showed: the confirmation carries the 12-character payload hash of the pending item.
// Fail closed: an answer that is not exactly the expected shape is "not available"; an unknown outcome word is a plain refusal. Company NAMES come from the Control Plane (state ok | missing | unavailable); nothing is guessed.
// RULE 52 COMBO: S = every answer is kernel-verified before it reaches this file; M = N/A; L = this file logs nothing and never puts the reason text in a URL.
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const CTRL = /[\u0000-\u001f\u007f]/;
const text = (v: unknown, max: number): v is string => typeof v === "string" && [...v].length <= max && !CTRL.test(v);
export const REASON_MIN = 20, REASON_MAX = 300;
export const hashOk = (h: string) => /^[0-9a-f]{12}$/.test(h);
const tenantOk = (t: string) => UUID.test(t.trim()) && !/^[0-]+$/.test(t.trim());
const caseOk = (c: string) => /^[A-Za-z0-9_.:-]{3,64}$/.test(c.trim());

/** Same limits as the SQL door: 20..300 characters after trimming, no control characters. Returns a plain-words problem or null. */
export function reasonProblem(r: string): string | null {
  const t = r.trim(), n = [...t].length;
  if (CTRL.test(t)) return "The reason must be one line of plain text.";
  if (n < REASON_MIN) return `Write at least ${REASON_MIN} characters: say how you know the case belongs to the other company.`;
  if (n > REASON_MAX) return `At most ${REASON_MAX} characters.`;
  return null;
}
export type ProposeCorrection = { case_ref: string; to_tenant: string; reason: string };
export function buildCorrection(caseRef: string, toTenant: string, reason: string): ProposeCorrection | null {
  if (!caseOk(caseRef) || !tenantOk(toTenant) || reasonProblem(reason) !== null) return null;
  return { case_ref: caseRef.trim(), to_tenant: toTenant.trim().toLowerCase(), reason: reason.trim() };
}
/** A confirmation carries the hash the checker saw; a denial carries none. */
export function buildDecideCorrection(proposalId: string, confirm: boolean, seen: string | null): { proposal_id: string; confirm: boolean; seen?: string } | null {
  if (!UUID.test(proposalId)) return null;
  if (confirm) return seen !== null && hashOk(seen) ? { proposal_id: proposalId, confirm: true, seen } : null;
  return { proposal_id: proposalId, confirm: false };
}
export const buildHistoryOf = (caseRef: string): { case_ref: string } | null => caseOk(caseRef) ? { case_ref: caseRef.trim() } : null;

export type NameState = "ok" | "missing" | "unavailable";
export type PendingCorrection = { id: string; caseRef: string; fromTenant: string; fromName: string | null; fromState: NameState; toTenant: string; toName: string | null; toState: NameState; reason: string; hash: string; proposerRole: string; secondsLeft: number; mine: boolean };
function nameOf(o: Record<string, unknown>, f: string): { name: string | null; state: NameState } | null {
  const s = o[`${f}_state`], n = o[`${f}_name`];
  if (s !== "ok" && s !== "missing" && s !== "unavailable") return null;
  if (s === "ok" ? !text(n, 120) : n !== null) return null;
  return { name: s === "ok" ? (n as string) : null, state: s };
}
export function parsePendingCorrection(j: unknown): PendingCorrection[] | null {
  const x = j as Record<string, unknown> | null;
  if (x === null || typeof x !== "object" || !Array.isArray(x.items) || x.items.length > 100) return null;
  const out: PendingCorrection[] = [];
  for (const r of x.items as unknown[]) {
    const o = r as Record<string, unknown> | null;
    if (o === null || typeof o !== "object" || typeof o.proposal_id !== "string" || !UUID.test(o.proposal_id) || typeof o.case_ref !== "string" || !caseOk(o.case_ref)
      || typeof o.from_tenant !== "string" || !tenantOk(o.from_tenant) || typeof o.to_tenant !== "string" || !tenantOk(o.to_tenant) || o.from_tenant === o.to_tenant
      || typeof o.reason !== "string" || reasonProblem(o.reason) !== null || typeof o.payload_hash !== "string" || !hashOk(o.payload_hash)
      || typeof o.proposer_role !== "string" || o.proposer_role.length > 20 || !Number.isInteger(o.seconds_left) || (o.seconds_left as number) < 0 || typeof o.mine !== "boolean") return null;
    const f = nameOf(o, "from_tenant"), t = nameOf(o, "to_tenant"); if (!f || !t) return null;
    out.push({ id: o.proposal_id, caseRef: o.case_ref, fromTenant: o.from_tenant.toLowerCase(), fromName: f.name, fromState: f.state, toTenant: o.to_tenant.toLowerCase(), toName: t.name, toState: t.state,
      reason: o.reason, hash: o.payload_hash, proposerRole: o.proposer_role, secondsLeft: o.seconds_left as number, mine: o.mine });
  }
  return out;
}
const who = (name: string | null, state: NameState) => state === "ok" && name !== null ? (name === "" ? "a company with no name on record" : name) : state === "missing" ? "a company that no longer exists" : "a company whose name could not be confirmed";
/** What the checker is asked to confirm, in one plain sentence built from the pending item only. */
export function askCorrectionWords(m: PendingCorrection): string { return `Move case ${m.caseRef} from ${who(m.fromName, m.fromState)} to ${who(m.toName, m.toState)}. Every open consent request and live access window of this case is closed.`; }

export type HistoryStep = { step: number; what: "bound" | "corrected"; tenantId: string; name: string | null; state: NameState; at: string; source: string };
export function parseCaseHistory(j: unknown): HistoryStep[] | null {
  const x = j as Record<string, unknown> | null;
  if (x === null || typeof x !== "object" || !Array.isArray(x.items) || x.items.length < 1 || x.items.length > 100) return null;
  const out: HistoryStep[] = [];
  for (const r of x.items as unknown[]) {
    const o = r as Record<string, unknown> | null;
    if (o === null || typeof o !== "object" || !Number.isInteger(o.step) || (o.step as number) < 0 || (o.what !== "bound" && o.what !== "corrected") || typeof o.tenant_id !== "string" || !tenantOk(o.tenant_id)
      || typeof o.at !== "string" || o.at.length > 40 || !text(o.source, 40)) return null;
    const n = nameOf(o, "tenant_id"); if (!n) return null;
    out.push({ step: o.step as number, what: o.what, tenantId: o.tenant_id.toLowerCase(), name: n.name, state: n.state, at: o.at, source: o.source });
  }
  return out;
}
export function historyWords(h: HistoryStep): string { return `${h.what === "bound" ? "First bound to" : "Corrected to"} ${who(h.name, h.state)} on ${h.at.slice(0, 10)}`; }

export function outcomeOfCorrection(j: unknown): string | null { const o = j !== null && typeof j === "object" ? (j as Record<string, unknown>).outcome : null; return typeof o === "string" ? o : null; }
/** The confirmation answer: the old company and the two counts, so the notice step can follow. Null = not the exact shape (fail closed). */
export function parseConfirmed(j: unknown): { fromTenant: string; fromName: string | null; cancelled: number; revoked: number } | null {
  const o = j as Record<string, unknown> | null;
  if (o === null || typeof o !== "object" || o.outcome !== "confirmed" || typeof o.from_tenant !== "string" || !tenantOk(o.from_tenant)
    || !Number.isInteger(o.consents_cancelled) || !Number.isInteger(o.consents_revoked) || (o.consents_cancelled as number) < 0 || (o.consents_revoked as number) < 0) return null;
  if (o.from_name !== null && !text(o.from_name, 120)) return null;
  return { fromTenant: o.from_tenant.toLowerCase(), fromName: (o.from_name as string | null), cancelled: o.consents_cancelled as number, revoked: o.consents_revoked as number };
}
export function confirmedWords(c: { fromName: string | null; cancelled: number; revoked: number }): string {
  return `Confirmed. The case now belongs to the corrected company. ${c.cancelled} open consent request(s) were cancelled and ${c.revoked} live access window(s) were closed. Tell ${c.fromName ?? "the company it was wrongly bound to"} what was exposed.`;
}
/** The closed words of the Rust doors (case_correction.rs), in plain words. A word we do not know is a plain refusal (fail closed). */
export function correctionOutcomeWords(w: string | null): string {
  switch (w) {
    case "proposed": return "Sent. A different person with the right to assign cases has to confirm it. It stays open for 24 hours.";
    case "confirmed": return "Confirmed.";
    case "denied": return "Declined. Nothing was changed.";
    case "withdrawn": return "Taken back.";
    case "same_person": return "You cannot confirm your own proposal. A different person has to do it.";
    case "no_right": return "You do not have the right to assign cases, so you cannot do this.";
    case "not_active_staff": return "Your account is not active.";
    case "bad_tenant": return "That company ID is not valid.";
    case "no_tenant": return "No company has that ID. Check the ID and try again.";
    case "bad_reason": return "The reason is not accepted. Write 20 to 300 characters on one line.";
    case "no_case": return "No case has that reference.";
    case "not_bound": return "This case is not bound to a company yet, so there is nothing to correct. Bind it first.";
    case "same_tenant": return "The case already belongs to that company. Nothing to do.";
    case "already_open": return "There is already an open correction for this case. Wait for it to be decided or to run out.";
    case "too_many_open": return "You already have 3 open corrections. Wait for some to be decided.";
    case "expired": return "This proposal ran out after 24 hours. Nothing was changed. Propose it again if it is still needed.";
    case "already_decided": return "This proposal was already decided.";
    case "no_proposal": return "That proposal no longer exists.";
    case "not_proposer": return "Only the person who proposed it can take it back.";
    case "payload_changed": return "This proposal is not what your screen showed. Nothing was changed. Look at the list again.";
    case "moved": return "The case was moved by another correction in the meantime, so this one no longer applies. Nothing was changed.";
    default: return "The Desk did not accept that. Nothing was changed.";
  }
}
