// ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 6 step 1 U11 (9 Dec 2026): the PEER screen (which program sent each line), view model. PURE (no browser, no network, the clock is passed in).
// Input = the answer of POST /desk/v1/bridge/peers (SQL AD80 fadm_bridge_peers, Rust bridge_peers.rs), already verified by the Desk WASM kernel (Rule 52: Ed25519 AND ML-DSA-65). A bad or missing answer is "Data unavailable", never a guess.
// ONE-WAY LAW: this screen only READS. Nothing here calls Executive Command and there is no send-again word.
// HONEST LAW (his fake-graph rule, checklist U11-51..62): NO chart anywhere on this screen. A number built from fewer than 3 lines is "Too few to show", zero is data. Lines written before the labels began (9 Dec 14:01 UTC) say "Not recorded" for ever, the Hub never fills the past with a guess.
// The program is the LABEL the sender put on its own request (RFC 9421 tag); the two signatures (Classic Ed25519 AND Quantum-safe ML-DSA-65) are the proof, and the screen says so in words.
import { PURPOSE_WORDS, TOO_FEW, UNAVAILABLE, fmtCount, fmtMoment, fmtMs, type WindowId } from "./desk_reliability_pure";

export type Peer = "founder-bridge" | "unrecorded";
export type Key = "live" | "retired" | "unlisted";
export type Filter = "all" | Peer;
export type Kind = { kind: string; small: boolean; arrived: number | null; accepted: number | null; refused: number | null; typicalMs: number | null };
export type Program = { peer: Peer; small: boolean; arrived: number | null; accepted: number | null; refused: number | null; typicalMs: number | null; firstAt: number | null; lastAt: number | null; kinds: Kind[] };
export type ProblemPeer = { peer: Peer; lines: number; recorded: number; firstAt: number | null; lastAt: number | null; key: Key; keyAt: number | null };
export type View = { now: number; test: boolean; window: { name: WindowId; from: number; to: number }; minN: number; programs: Program[]; problems: Record<string, ProblemPeer>; labels: { begin: number | null; lines: number } };
export type Check = { result: "ok" | "broken"; rows: number; checkedAt: number };

// ---------------------------------------------------------------- words (CONFIG: one new line here = one new word) ----------------------------------------------------------------
export const PEERS: Record<Peer, { label: string; id: string }> = {
  "founder-bridge": { label: "Founder Program", id: "founder-bridge" },
  unrecorded: { label: "Not recorded", id: "Not recorded" },
};
export const MAP_TITLE = "By sending program and kind of request";
export const MAP_NOTE = "Counts and times only, never message text. Under 3 lines a cell says Too few to show, never a guess. Lines that were retired are left out. A program row opens into its kinds of request, as in the upstream view of large monitoring suites. Typical delay is the middle value of the real rows, never an average.";
export const LABEL_NOTE = "The program is the label the sender put on its own request. The two signatures, Classic and Quantum-safe, are the proof, not the label. A request whose label is not on the Hub's closed list is shown as Not recorded, never guessed.";
export const MAP_EMPTY = "Nothing arrived in this time range, so there is no program to show yet. The first program appears when its first line arrives.";
export const FILTER_EMPTY = "No refused crossing in this time range. The program filter appears with the first line.";
/** The screen already says "No refused crossing in this time range." itself; this is the part that is new, so the same sentence is never written twice. */
export const FILTER_EMPTY_TAIL = "The program filter appears with the first line.";
export const RULER_NOTE = "Before the blue part, lines say Not recorded and stay that way for ever. The Hub never fills the past with a guess.";
export const RULER_DAYS = 30;
export const FILTERS: { id: Filter; label: string }[] = [{ id: "all", label: "All programs" }, { id: "founder-bridge", label: PEERS["founder-bridge"].label }, { id: "unrecorded", label: PEERS.unrecorded.label }];
export const KEY_WORDS: Record<Key, string> = { live: "live", retired: "retired", unlisted: "not on the Hub's list" };
export const peerLabel = (p: Peer): string => PEERS[p].label;
/** The line under the program name in the map node: the capital letters are his word (Program, Bridge); the real id the Hub stores stays in small letters in the card, an id is case sensitive. */
export const nodeIdLine = (id: string): string => "Program id " + id.replace(/-([a-z])/g, (_m, c: string) => "-" + c.toUpperCase());
export const kindLabel = (k: string): string => PURPOSE_WORDS[k] ?? k;
export const errorWords = (status: number): string =>
  status === 403 ? "You do not have access to this page." : status === 429 ? "Too many requests. Wait a moment and open this page again." : UNAVAILABLE + ". The Hub could not give a verified answer, so nothing is shown.";
export const asOfNote = "The program map shows now only, so it is hidden while this screen shows a past moment.";

// ---------------------------------------------------------------- parse (closed shape, strict) ----------------------------------------------------------------
const num = (v: unknown): number | null => (typeof v === "number" && Number.isFinite(v) ? v : null);
const int = (v: unknown): number | null => (typeof v === "number" && Number.isInteger(v) && v >= 0 ? v : null);
const rec = (v: unknown): Record<string, unknown> | null => (v && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : null);
const PEER_IDS: string[] = ["founder-bridge", "unrecorded"], KEYS: string[] = ["live", "retired", "unlisted"], WINDOWS_OK: string[] = ["24h", "30d", "90d"];
const optNum = (v: unknown): number | null | undefined => (v === null ? null : num(v) === null ? undefined : num(v));

/** A count is a number when the cell is big enough, null (Too few to show) when it is small: both must agree, so the Hub cannot slip a small number in. */
function cell(o: Record<string, unknown>, k: string, small: boolean): number | null | undefined {
  if (small) return o[k] === null ? null : undefined;
  const n = int(o[k]); return n === null ? undefined : n;
}
function parseKind(v: unknown): Kind | null {
  const o = rec(v); if (!o || typeof o.kind !== "string" || !(o.kind in PURPOSE_WORDS) || typeof o.small !== "boolean") return null;
  const a = cell(o, "arrived", o.small), c = cell(o, "accepted", o.small), r = cell(o, "refused", o.small), t = optNum(o.typical_ms);
  if (a === undefined || c === undefined || r === undefined || t === undefined) return null;
  if (o.small && t !== null) return null;
  return { kind: o.kind, small: o.small, arrived: a, accepted: c, refused: r, typicalMs: t };
}
function parseProgram(v: unknown): Program | null {
  const o = rec(v); if (!o || typeof o.peer !== "string" || !PEER_IDS.includes(o.peer) || typeof o.small !== "boolean" || !Array.isArray(o.kinds)) return null;
  const a = cell(o, "arrived", o.small), c = cell(o, "accepted", o.small), r = cell(o, "refused", o.small), t = optNum(o.typical_ms), f = optNum(o.first_at), l = optNum(o.last_at);
  if (a === undefined || c === undefined || r === undefined || t === undefined || f === undefined || l === undefined) return null;
  if (o.small && t !== null) return null;
  const kinds: Kind[] = []; for (const k of o.kinds) { const p = parseKind(k); if (!p) return null; kinds.push(p); }
  return { peer: o.peer as Peer, small: o.small, arrived: a, accepted: c, refused: r, typicalMs: t, firstAt: f, lastAt: l, kinds };
}
function parseProblem(v: unknown): ProblemPeer | null {
  const o = rec(v); if (!o || typeof o.peer !== "string" || !PEER_IDS.includes(o.peer) || typeof o.key !== "string" || !KEYS.includes(o.key)) return null;
  const lines = int(o.lines), recorded = int(o.recorded), f = optNum(o.first_at), l = optNum(o.last_at), ka = optNum(o.key_at);
  if (lines === null || recorded === null || recorded > lines || f === undefined || l === undefined || ka === undefined) return null;
  return { peer: o.peer as Peer, lines, recorded, firstAt: f, lastAt: l, key: o.key as Key, keyAt: ka };
}
export function parsePeers(j: unknown): View | null {
  const o = rec(j); if (!o || o.why !== "ok" || o.v !== 1 || typeof o.test !== "boolean") return null;
  const now = num(o.now), w = rec(o.window), lab = rec(o.labels), pr = rec(o.problems), minN = int(o.min_n);
  if (now === null || !w || !lab || !pr || minN === null || !Array.isArray(o.programs)) return null;
  const from = num(w.from), to = num(w.to); if (typeof w.name !== "string" || !WINDOWS_OK.includes(w.name) || from === null || to === null) return null;
  const begin = optNum(lab.begin), lines = int(lab.lines); if (begin === undefined || lines === null) return null;
  const programs: Program[] = []; for (const p of o.programs) { const x = parseProgram(p); if (!x) return null; programs.push(x); }
  if (new Set(programs.map((p) => p.peer)).size !== programs.length) return null;     // one row per program
  const problems: Record<string, ProblemPeer> = {};
  for (const [k, p] of Object.entries(pr)) { if (k.length < 3 || k.length > 80) return null; const x = parseProblem(p); if (!x) return null; problems[k] = x; }
  return { now, test: o.test, window: { name: w.name as WindowId, from, to }, minN, programs, problems, labels: { begin, lines } };
}
export function parseCheck(j: unknown): Check | null {
  const o = rec(j); if (!o || o.why !== "ok" || (o.result !== "ok" && o.result !== "broken")) return null;
  const rows = int(o.rows), at = num(o.checked_at); if (rows === null || at === null) return null;
  return { result: o.result, rows, checkedAt: at };
}
/** The closed request: a window word and the test switch, nothing else. */
export function requestBody(window: WindowId, test: boolean): Record<string, unknown> | null { return WINDOWS_OK.includes(window) ? { window, test } : null; }

// ---------------------------------------------------------------- the program map ----------------------------------------------------------------
const count = (n: number | null): string => (n === null ? TOO_FEW : fmtCount(n));
export type MapRow = { id: string; label: string; arrived: string; through: string; refused: string; typical: string; small: boolean };
export type MapGroup = { peer: Peer; head: MapRow; kinds: MapRow[] };
export function mapGroups(v: View): MapGroup[] {
  const order = (p: Program) => (p.peer === "unrecorded" ? 1 : 0);
  return [...v.programs].sort((a, b) => order(a) - order(b)).map((p) => ({
    peer: p.peer,
    head: { id: p.peer, label: peerLabel(p.peer), arrived: count(p.arrived), through: count(p.accepted), refused: count(p.refused), typical: p.small ? TOO_FEW : fmtMs(p.typicalMs), small: p.small },
    kinds: p.kinds.map((k) => ({ id: `${p.peer}:${k.kind}`, label: kindLabel(k.kind), arrived: count(k.arrived), through: count(k.accepted), refused: count(k.refused), typical: k.small ? TOO_FEW : fmtMs(k.typicalMs), small: k.small })),
  }));
}
export const mapIsEmpty = (v: View): boolean => v.programs.length === 0;
/** The Hub window that covers a Refused Crossings time range: the program answer must reach back at least as far as the problem list does. */
export function windowForRange(range: string): WindowId { return range === "1h" || range === "24h" ? "24h" : range === "7d" || range === "30d" ? "30d" : "90d"; }

// ---------------------------------------------------------------- the program of each problem ----------------------------------------------------------------
/** The program of a problem row. A problem the Hub did not list in THIS answer (a brand new one that arrived after the answer was made, or one beyond the newest 100) is null = not known yet: it is never called "Not recorded", because that word means the Hub looked and the line carries no label. */
export const peerOf = (v: View | null, pk: string): Peer | null => (v && Object.prototype.hasOwnProperty.call(v.problems, pk) ? v.problems[pk].peer : null);
/** The problems of a list that this answer does not know yet; the screen asks the Hub once more for them (never in a loop). */
export const missingPks = (v: View | null, pks: string[]): string[] => (v ? pks.filter((pk) => peerOf(v, pk) === null) : []);
export type Chip = { id: Filter; label: string; n: number };
export function chips(v: View | null, pks: string[]): Chip[] {
  const n = (f: Filter) => (f === "all" ? pks.length : pks.filter((pk) => peerOf(v, pk) === f).length);
  return FILTERS.map((f) => ({ id: f.id, label: f.label, n: n(f.id) }));
}
export function filterByProgram<T extends { pk: string }>(rows: T[], v: View | null, f: Filter): T[] { return f === "all" ? rows : rows.filter((r) => peerOf(v, r.pk) === f); }
export type Card = { sentBy: string; recorded: boolean; programId: string; keyId: string; key: string; seen: string | null; note: string };
/** The program card of an open row, as demo V2 shows it: Sent by, Program id with its key id, Key, First and last seen. The key id comes from the row itself (the Hub's own record of who signed), never from the label. A row the Hub did not list in this answer has NO card. */
export function card(v: View | null, pk: string, utc: boolean, keyId: string): Card | null {
  const p = peerOf(v, pk) === null ? undefined : v?.problems[pk];
  if (!p) return null;
  if (p.peer === "unrecorded") return { sentBy: PEERS.unrecorded.label, recorded: false, programId: PEERS.unrecorded.id, keyId, key: `${keyId} · ${keyLine(p, utc)}`, seen: seenLine(p, utc), note: p.recorded > 0 ? `${fmtCount(p.recorded)} of its ${fmtCount(p.lines)} lines carry a program label.` : "" };
  return { sentBy: peerLabel(p.peer), recorded: true, programId: PEERS[p.peer].id, keyId, key: keyLine(p, utc), seen: seenLine(p, utc), note: p.recorded < p.lines ? `${fmtCount(p.recorded)} of its ${fmtCount(p.lines)} lines carry a program label; the older lines say Not recorded.` : "" };
}
function keyLine(p: ProblemPeer, utc: boolean): string {
  if (p.key === "unlisted") return `Key ${KEY_WORDS.unlisted}`;
  const when = p.keyAt === null ? "" : ` ${fmtMoment(p.keyAt, utc)},`;
  return p.key === "live" ? `Registered${when} live` : `Registered${when} retired`;
}
function seenLine(p: ProblemPeer, utc: boolean): string | null { return p.firstAt === null || p.lastAt === null ? null : `${fmtMoment(p.firstAt, utc)} to ${fmtMoment(p.lastAt, utc)}`; }

// ---------------------------------------------------------------- the ruler and the seal ----------------------------------------------------------------
export type Ruler = { beginPct: number | null; begin: string; lines: string; from: string; to: string };
/** Where the labels begin on a 30 day bar. No program line yet = no blue part at all. */
export function ruler(v: View, utc: boolean): Ruler {
  const span = RULER_DAYS * 86400000, from = v.now - span, b = v.labels.begin;
  const beginPct = b === null ? null : Math.min(100, Math.max(0, Math.round(((b - from) / span) * 1000) / 10));
  return { beginPct, begin: b === null ? "No program label yet" : `Labels begin ${fmtMoment(b, utc)}`, lines: `${fmtCount(v.labels.lines)} lines carry a label`, from: fmtMoment(from, utc).split(" ").slice(0, 2).join(" "), to: "Today" };
}
export function sealLine(c: Check | null, rowsKnown: number): string {
  if (c === null) return rowsKnown === 0 ? "Program record: no lines yet, so there is nothing to check." : "Program record: press Check record to prove nothing changed after it was written.";
  if (c.rows === 0) return "Program record: no lines yet, so there is nothing to check.";
  return c.result === "ok" ? `Program record checks out: ${fmtCount(c.rows)} lines, nothing changed after it was written.` : "Program record does NOT check out. Do not rely on the program labels until this is looked at.";
}
