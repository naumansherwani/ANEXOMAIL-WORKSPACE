// ADMIN DESK (RESOLUTION HUB) D5c part 5 DETAILS U9: the case page. Pure rules only; the answer comes from POST /desk/v1/escalations/case (AD70 desk.fadm_escalation_case),
// verified by the kernel (Ed25519 AND ML-DSA-65) before it reaches parseCase. A shape that is not exactly right gives null and the page shows "Data unavailable", never a guess.
import { CASE_MARK, OLD_MARK, PUB_RE } from "./desk_list_pure";

export const KINDS = ["created", "queued", "received", "in_review", "decided", "returned", "closed", "stuck"] as const;
export type Kind = (typeof KINDS)[number];
const KSET = new Set<string>(KINDS);
const PRI = new Set(["urgent", "high", "normal"]);
const iso = (s: unknown): s is string => typeof s === "string" && s.length >= 10 && s.length <= 40 && !Number.isNaN(Date.parse(s));
const str = (s: unknown, max: number): s is string => typeof s === "string" && s.length <= max;
const nat = (n: unknown): n is number => typeof n === "number" && Number.isInteger(n) && n >= 0;
const pubOk = (s: unknown): s is string => typeof s === "string" && PUB_RE.test(s);   // his 8 Dec 03:45 word: ANEXO-M-ESC- and one auto number
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
/** His 9 Dec 2026 order: the stable actor id travels beside every name (by_id, viewer_ids). Absent or null = no id (the old answer, the picture then falls back to the name rule); a value that is not a lower-case uuid = undefined (the caller refuses the whole answer). */
export const idOf = (v: unknown): string | null | undefined => (v === undefined || v === null ? null : typeof v === "string" && UUID_RE.test(v) ? v : undefined);

export type Ev = { kind: Kind; at: string; by: string; byId?: string | null };
export type Rel = { publicNo: string; reason: string; status: Kind };
export type Case = {
  caseNo: string; publicNo: string; company: string; reason: string; priority: "urgent" | "high" | "normal"; status: Kind; createdAt: string; asOf: string; live: boolean;
  targetMin: number; dueAt: string; firstSeenAt: string | null; route: "executive_command" | "staff"; by: string; byId?: string | null; guide: string | null; events: Ev[];
  related: Rel[]; relatedOpen: number; relatedClosed90: number; crossing: { at: string; tries: number } | null; viewers: string[]; viewerIds?: (string | null)[]; prevNo: string | null; nextNo: string | null;
  recordOk: boolean; eventsChecked: number; proofEvents: number; proofDigest: string; firstAnswerMet: boolean | null; pastDue: boolean;
};
export type Answer = { kind: "ok"; c: Case } | { kind: "not_yet"; publicNo: string; createdAt: string } | { kind: "word"; why: "bad_input" | "unknown_case" | "slow_down" };

export function parseCase(j: unknown): Answer | null {
  const x = j as Record<string, unknown> | null; if (x === null || typeof x !== "object") return null;
  if (x.why === "bad_input" || x.why === "unknown_case" || x.why === "slow_down") return { kind: "word", why: x.why };
  if (x.why === "not_yet") return pubOk(x.public_no) && iso(x.created_at) ? { kind: "not_yet", publicNo: x.public_no, createdAt: x.created_at } : null;
  if (x.why !== "ok") return null;
  if (!str(x.case_no, 24) || !pubOk(x.public_no) || !str(x.company_ref, 64) || !str(x.reason, 40) || !PRI.has(String(x.priority)) || !KSET.has(String(x.status))) return null;
  if (!iso(x.created_at) || !iso(x.as_of) || typeof x.live !== "boolean" || !nat(x.target_minutes) || !iso(x.due_at) || !(x.first_seen_at === null || iso(x.first_seen_at))) return null;
  if (x.route !== "executive_command" && x.route !== "staff") return null;
  if (!str(x.by, 120) || !(x.guide === null || str(x.guide, 40)) || typeof x.record_ok !== "boolean" || !nat(x.events_checked) || !nat(x.related_open) || !nat(x.related_closed_90)) return null;
  if (!Array.isArray(x.events) || x.events.length > 500 || !Array.isArray(x.related) || x.related.length > 5 || !Array.isArray(x.viewers) || x.viewers.length > 5) return null;
  const events: Ev[] = [];
  for (const e of x.events as Record<string, unknown>[]) { if (e === null || typeof e !== "object" || !KSET.has(String(e.kind)) || !iso(e.at) || !str(e.by, 120)) return null; const bi = idOf(e.by_id); if (bi === undefined) return null; events.push({ kind: e.kind as Kind, at: e.at, by: e.by, byId: bi }); }
  const related: Rel[] = [];
  for (const r of x.related as Record<string, unknown>[]) { if (r === null || typeof r !== "object" || !pubOk(r.public_no) || !str(r.reason, 40) || !KSET.has(String(r.status))) return null; related.push({ publicNo: r.public_no, reason: r.reason, status: r.status as Kind }); }
  const viewers: string[] = []; for (const v of x.viewers) { if (!str(v, 120)) return null; viewers.push(v); }
  const bid = idOf(x.by_id); if (bid === undefined) return null;
  let viewerIds: (string | null)[] = viewers.map(() => null);   // the ids come in their own list, in the same order as the names; a list of another length is refused
  if (x.viewer_ids !== undefined) { if (!Array.isArray(x.viewer_ids) || x.viewer_ids.length !== viewers.length) return null; const vi: (string | null)[] = []; for (const v of x.viewer_ids) { const k = idOf(v); if (k === undefined) return null; vi.push(k); } viewerIds = vi; }
  let crossing: Case["crossing"] = null;
  if (x.crossing !== null) { const k = x.crossing as Record<string, unknown>; if (k === undefined || typeof k !== "object" || !iso(k.at) || !nat(k.tries) || k.tries < 1) return null; crossing = { at: k.at, tries: k.tries }; }
  const nb = (v: unknown): string | null | undefined => (v === null || v === undefined ? null : pubOk(v) ? v : undefined);
  const prevNo = nb(x.prev_no), nextNo = nb(x.next_no); if (prevNo === undefined || nextNo === undefined) return null;
  if (x.events_checked !== events.length) return null;
  if (!nat(x.proof_events) || x.proof_events < events.length || typeof x.proof_digest !== "string" || !/^[0-9a-f]{16}$/.test(x.proof_digest) || !(x.first_answer_met === null || typeof x.first_answer_met === "boolean") || typeof x.past_due !== "boolean") return null;
  return { kind: "ok", c: { caseNo: x.case_no, publicNo: x.public_no, company: x.company_ref, reason: x.reason, priority: x.priority as Case["priority"], status: x.status as Kind,
    createdAt: x.created_at, asOf: x.as_of, live: x.live, targetMin: x.target_minutes, dueAt: x.due_at, firstSeenAt: x.first_seen_at as string | null, route: x.route, by: x.by, byId: bid,
    guide: x.guide as string | null, events, related, relatedOpen: x.related_open, relatedClosed90: x.related_closed_90, crossing, viewers, viewerIds, prevNo, nextNo, recordOk: x.record_ok, eventsChecked: x.events_checked,
    proofEvents: x.proof_events, proofDigest: x.proof_digest, firstAnswerMet: x.first_answer_met as boolean | null, pastDue: x.past_due } };
}

/** The status path of the case page (the demo V3 words). stuck is shown on its own, never hidden. */
export const PATH = ["Received", "Seen by team", "Working", "Answered", "Closed"] as const;
export function pathStep(k: Kind): number {
  switch (k) { case "created": case "queued": return 0; case "received": return 1; case "in_review": return 2; case "decided": case "returned": return 3; case "closed": return 4; default: return -1; }
}
export const KIND_WORDS: Record<Kind, string> = { created: "Case opened", queued: "Waiting to cross to Executive Command", received: "Seen by the team", in_review: "Work started", decided: "Answer given", returned: "Answer sent back", closed: "Case closed", stuck: "Could not cross after 8 tries" };
export type Who = "everything" | "team" | "system" | "executive";
export const WHO_TABS: readonly (readonly [Who, string])[] = [["everything", "Everything"], ["team", "Team"], ["system", "System"], ["executive", "Executive Command"]];
export function whoOf(e: Ev): Exclude<Who, "everything"> { return e.kind === "decided" || e.kind === "returned" ? "executive" : e.by === "System" ? "system" : "team"; }
export const filterEvents = (ev: readonly Ev[], w: Who): Ev[] => (w === "everything" ? [...ev] : ev.filter((e) => whoOf(e) === w));

/** The two clocks. First answer: met or missed against the target. Time to close: used share of the target, amber at 50 percent, red at 90 percent; a closed case stops its clock. */
export type Clock = { words: string; tone: "ok" | "warn" | "late" | "off"; used: number };
const mins = (ms: number): string => { const m = Math.max(0, Math.round(ms / 60000)); return m < 60 ? `${m} min` : m % 60 === 0 ? `${m / 60} h` : `${Math.floor(m / 60)} h ${m % 60} min`; };
export function firstAnswer(c: Case, now: number): Clock {
  const t0 = Date.parse(c.createdAt), lim = c.targetMin * 60000;
  if (c.firstSeenAt) { const took = Date.parse(c.firstSeenAt) - t0, met = c.firstAnswerMet === true; return { words: `${mins(took)} (target ${mins(lim)}) · ${met ? "met" : "missed"}`, tone: met ? "ok" : "late", used: Math.min(1, took / lim) }; }   // met or missed = the server's word
  const gone = now - t0; return { words: gone > lim ? `Not seen yet · ${mins(gone - lim)} late` : `Not seen yet · ${mins(lim - gone)} left`, tone: gone > lim ? "late" : gone > lim / 2 ? "warn" : "off", used: Math.min(1, gone / lim) };
}
export function toClose(c: Case, now: number): Clock {
  const t0 = Date.parse(c.createdAt), lim = Date.parse(c.dueAt) - t0;
  if (c.status === "closed") { const at = Date.parse(c.events[c.events.length - 1]?.at ?? c.asOf) - t0; return { words: `Closed after ${mins(at)}${c.pastDue ? " · past the due time" : ""}`, tone: c.pastDue ? "late" : "ok", used: Math.min(1, at / lim) }; }
  const used = (now - t0) / lim, left = Date.parse(c.dueAt) - now;
  return { words: left >= 0 && !c.pastDue ? `${mins(left)} left of ${mins(lim)}` : `${mins(Math.max(0, -left))} past the due time`, tone: c.pastDue || used >= 0.9 ? "late" : used >= 0.5 ? "warn" : "ok", used: Math.max(0, Math.min(1, used)) };
}
export const nextWords = (c: Case): string =>
  c.status === "closed" ? "Nothing. This case is closed; it stays here as a record." :
  c.status === "stuck" ? "The sender tries again by itself. Nothing to press here; if it stays stuck, tell the Chairman." :
  c.route === "executive_command" ? (pathStep(c.status) < 3 ? "Executive Command answers this money matter. You will see the answer here as soon as it arrives." : "Close the case once the customer has the answer.") :
  pathStep(c.status) < 2 ? "Your team starts work on it. Open it in your queue." : "Answer the customer, then close the case.";
export const viewersWords = (v: readonly string[]): string | null => (v.length === 0 ? null : v.length === 1 ? `${v[0]} is also viewing` : `${v.slice(0, -1).join(", ")} and ${v[v.length - 1]} are also viewing`);
export const crossingWords = (c: Case): string => (c.crossing ? `Arrived over the signed connection, ${c.crossing.tries === 1 ? "first try" : `${c.crossing.tries} tries`}` : "Opened here by the team, no crossing");
export const proofWords = (c: Case): string => (c.recordOk ? `Matches the signed record · ${c.proofEvents} event${c.proofEvents === 1 ? "" : "s"} checked · mark ${c.proofDigest}` : "The record does not recompute. Tell the Chairman now.");
export const WORDS = { bad_input: "That number or time is not right. Check it and try again.", unknown_case: "No case with this number, or it is not yours to see.", slow_down: "You are reading very fast. Wait a moment, then try again." } as const;

/** The case page lives at /dashboard/escalations?case=ANEXO-M-ESC-000037 (every older number opens it too). */
export function caseFromSearch(search: string): string | null {
  let v: string | null = null; try { v = new URLSearchParams(search).get("case"); } catch { return null; }
  if (!v) return null; const u = v.trim().toUpperCase();
  const t = u.startsWith(CASE_MARK) ? u.slice(CASE_MARK.length) : u.startsWith(OLD_MARK) ? u.slice(OLD_MARK.length) : u;
  if (PUB_RE.test(u)) return u;                                      // the number of today
  return /^ESC-[0-9]{6}-[0-9]{5,12}$/.test(t) ? CASE_MARK + t : null;   // an older number somebody copied: the server reads it through its one place
}
export const caseLink = (publicNo: string): string => `/dashboard/escalations?case=${encodeURIComponent(publicNo)}`;
/** A typed or slider time becomes a UTC ISO string the door accepts; a time in the future means "now". */
export function asOfIso(ms: number, now: number): string | null { return Number.isFinite(ms) && ms < now - 1000 ? new Date(ms).toISOString() : null; }

/** HIS LAW (8 Dec 2026, STANDING): the coloured dots of the case timeline STAY, always. Blue = the team or Executive Command moved the case, grey = the system, amber = something waits or came back. Hub colours only (no green). The dot never depends on the Animations setting. */
export type Dot = "ok" | "sys" | "warn";
export const DOT_COLOURS: Record<Dot, string> = { ok: "#6FA6F2", sys: "#8A93A6", warn: "#e6c36a" };
export const DOT_WORDS: Record<Dot, string> = { ok: "Moved by a person", sys: "Done by the system", warn: "Waiting or sent back" };
export function dotOf(e: Ev): Dot { return e.kind === "queued" || e.kind === "returned" ? "warn" : e.by === "System" ? "sys" : "ok"; }
