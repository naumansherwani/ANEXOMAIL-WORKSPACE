// ADMIN DESK desk_identifier_pure.ts (BL-46 B13 step T4I-6, 29 Nov 2026): pure logic of the company REGISTRY NUMBER proposal + confirmation on the "Company confirmation" screen. No network, no browser.
// Rust doors: ident_proposal.rs (/desk/v1/identifier/*); SQL: AD36. The second person confirms in his OWN session and confirms ONLY what his screen showed: the confirmation carries the 12-character payload hash of the pending item.
// Fail closed: an answer that is not exactly the expected shape is "not available"; an unknown outcome word is a plain refusal. The company NAME comes from the Control Plane (name_state ok | missing | unavailable); nothing is guessed.
// RULE 52 COMBO: S = every answer is kernel-verified before it reaches this file; M = N/A; L = this file logs nothing and never puts a number in a URL.
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const CTRL = /[\u0000-\u001f\u007f]/;
const text = (v: unknown, max: number): v is string => typeof v === "string" && [...v].length <= max && !CTRL.test(v);
export const END_REASONS = [["wrong", "The number on record is wrong"], ["withdrawn", "The company gave this number up"]] as const;
export type EndReason = (typeof END_REASONS)[number][0];
export const hashOk = (h: string) => /^[0-9a-f]{12}$/.test(h);
const tenantOk = (t: string) => UUID.test(t.trim()) && !/^[0-]+$/.test(t.trim());

export type ProposeBody = { tenant_id: string; registry_id: number; number: string };
export function buildProposeNumber(tenantId: string, registryId: number | null, number: string): ProposeBody | null {
  const n = number.trim();
  if (!tenantOk(tenantId) || registryId === null || !Number.isInteger(registryId) || registryId < 1 || [...n].length < 1 || [...n].length > 80 || CTRL.test(n)) return null;
  return { tenant_id: tenantId.trim().toLowerCase(), registry_id: registryId, number: n };
}
export function buildEnd(identifierId: number, why: string): { identifier_id: number; why: EndReason } | null {
  return Number.isInteger(identifierId) && identifierId > 0 && END_REASONS.some(([k]) => k === why) ? { identifier_id: identifierId, why: why as EndReason } : null;
}
/** A confirmation carries the hash the checker saw; a denial carries none. */
export function buildDecideIdent(proposalId: string, confirm: boolean, seen: string | null): { proposal_id: string; confirm: boolean; seen?: string } | null {
  if (!UUID.test(proposalId)) return null;
  if (confirm) return seen !== null && hashOk(seen) ? { proposal_id: proposalId, confirm: true, seen } : null;
  return { proposal_id: proposalId, confirm: false };
}

export type NameState = "ok" | "missing" | "unavailable";
export type PendingIdent = { id: string; kind: "set" | "end"; tenantId: string; tenantName: string | null; nameState: NameState; registryId: number; register: string; country: string; number: string; identifierId: number | null; endWhy: EndReason | null; hash: string; proposerRole: string; secondsLeft: number; mine: boolean };
export function parsePendingIdent(j: unknown): PendingIdent[] | null {
  const x = j as Record<string, unknown> | null;
  if (x === null || typeof x !== "object" || !Array.isArray(x.items) || x.items.length > 100) return null;
  const out: PendingIdent[] = [];
  for (const r of x.items as unknown[]) {
    const o = r as Record<string, unknown> | null;
    if (o === null || typeof o !== "object" || typeof o.proposal_id !== "string" || !UUID.test(o.proposal_id) || (o.kind !== "set" && o.kind !== "end")
      || typeof o.tenant_id !== "string" || !tenantOk(o.tenant_id) || !Number.isInteger(o.registry_id) || (o.registry_id as number) < 1
      || !text(o.register_name, 300) || !text(o.country_code, 2) || !text(o.number_norm, 64) || o.number_norm === ""
      || (o.kind === "set" ? o.identifier_id !== null || o.end_why !== null : !Number.isInteger(o.identifier_id) || (o.identifier_id as number) < 1 || !END_REASONS.some(([k]) => k === o.end_why))
      || typeof o.payload_hash !== "string" || !hashOk(o.payload_hash) || typeof o.proposer_role !== "string" || o.proposer_role.length > 20 || !Number.isInteger(o.seconds_left) || (o.seconds_left as number) < 0 || typeof o.mine !== "boolean"
      || (o.name_state !== "ok" && o.name_state !== "missing" && o.name_state !== "unavailable") || (o.name_state === "ok" ? !text(o.tenant_name, 120) : o.tenant_name !== null)) return null;
    out.push({ id: o.proposal_id, kind: o.kind, tenantId: o.tenant_id.toLowerCase(), tenantName: o.name_state === "ok" ? (o.tenant_name as string) : null, nameState: o.name_state as NameState, registryId: o.registry_id as number,
      register: o.register_name as string, country: o.country_code as string, number: o.number_norm as string, identifierId: o.kind === "end" ? (o.identifier_id as number) : null, endWhy: o.kind === "end" ? (o.end_why as EndReason) : null,
      hash: o.payload_hash, proposerRole: o.proposer_role, secondsLeft: o.seconds_left as number, mine: o.mine });
  }
  return out;
}
/** What the checker is asked to confirm, in one plain sentence built from the pending item only. */
export function askWords(m: PendingIdent): string {
  const who = m.nameState === "ok" && m.tenantName !== null ? (m.tenantName === "" ? "a company with no name on record" : m.tenantName) : m.nameState === "missing" ? "a company that no longer exists" : "a company whose name could not be confirmed";
  return m.kind === "set" ? `Record number ${m.number} in ${m.register || "this register"} (${m.country}) for ${who}.` : `End number ${m.number} in ${m.register || "this register"} (${m.country}) held by ${who}: ${END_REASONS.find(([k]) => k === m.endWhy)?.[1] ?? "unknown reason"}.`;
}
export function outcomeOfIdent(j: unknown): string | null { const o = j !== null && typeof j === "object" ? (j as Record<string, unknown>).outcome : null; return typeof o === "string" ? o : null; }
/** The closed words of the Rust doors (ident_proposal.rs), in plain words. A word we do not know is a plain refusal (fail closed). */
export function identOutcomeWords(w: string | null): string {
  switch (w) {
    case "proposed": return "Sent. A different person with the right to assign cases has to confirm it. It stays open for 24 hours.";
    case "confirmed": return "Confirmed. The number is now on record.";
    case "denied": return "Declined. Nothing was changed.";
    case "withdrawn": return "Taken back.";
    case "same_person": return "You cannot confirm your own proposal. A different person has to do it.";
    case "no_right": return "You do not have the right to assign cases, so you cannot do this.";
    case "not_active_staff": return "Your account is not active.";
    case "bad_tenant": return "That company ID is not valid.";
    case "no_tenant": return "No company has that ID. Check the ID and try again.";
    case "no_register": return "That register is not in the list.";
    case "bad_number": return "That is not a usable number.";
    case "wrong_shape": return "The number does not have the shape this register uses. Check it against the register.";
    case "already": return "This is already on record. Nothing to do.";
    case "taken": return "Another company already holds this number in this register. Nothing was changed.";
    case "already_open": return "There is already an open proposal for this company, number or register entry. Wait for it to be decided or to run out.";
    case "too_many_open": return "You already have 5 open proposals. Wait for some to be decided.";
    case "no_identifier": return "That number is not on record.";
    case "bad_reason": return "The reason is not accepted.";
    case "expired": return "This proposal ran out after 24 hours. Nothing was changed. Propose it again if it is still needed.";
    case "already_decided": return "This proposal was already decided.";
    case "no_proposal": return "That proposal no longer exists.";
    case "not_proposer": return "Only the person who proposed it can take it back.";
    case "payload_changed": return "This proposal is not what your screen showed. Nothing was changed. Look at the list again.";
    case "writer_refused": return "The Desk could not record it (for example the situation changed in the meantime). Nothing was changed.";
    default: return "The Desk did not accept that. Nothing was changed.";
  }
}
