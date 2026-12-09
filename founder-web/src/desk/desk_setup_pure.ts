// ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 6 U12 BRIDGE SETUP WIZARD (9 Dec 2026): view model of the Bridge Setup Wizard. PURE (no browser, no network, the clock is passed in).
// Input = the answers of POST /desk/v1/vault/setup/state, /start and /check (SQL AD81, Rust bridge_setup.rs), already verified by the Desk WASM kernel (Rule 52: Ed25519 AND ML-DSA-65). A bad or missing answer is "Data unavailable", never a guess.
// WHO: the Chairman (owner) alone, behind the passkey lock of the Restricted Vault Perimeter; NOT for employees (his 9 Dec 2026 22:03 word asked; answered: owner only). The sidebar item is named Bridge Setup Wizard (his 22:08 word).
// ONE-WAY LAW: this screen only reads and starts one run. Nothing here calls Executive Command, opens the link window or sends a test; the test matter is sent from Executive Command and the Hub only answers.
// HONEST LAW (his fake-graph rule): NO chart, NO invented number. Every fact below is read from a record the Hub keeps; a missing record says None yet, never a made-up value. The six stages of a run are read from the arrival line, the case, its closed event, the TEST- tag and the counting rule.
// The words are the words of the approved demo SETUP-WIZARD-DEMO-09DEC.html; every difference is NAMED in DIFFERENCES below and locked by a test.
import { UNAVAILABLE, fmtCount, fmtMoment } from "./desk_reliability_pure";
import { VAULT_LOCK } from "./desk_plain_pure";

export const TITLE = "Bridge Setup Wizard";
export const CARD_ID = "setup";
export const PATH_STATE = "/desk/v1/vault/setup/state", PATH_START = "/desk/v1/vault/setup/start", PATH_CHECK = "/desk/v1/vault/setup/check";
export const POLL_OPEN_MS = 4000, POLL_IDLE_MS = 20000;
/** The differences from the approved demo, each one named (his rule: match the demo word for word; a difference is written down, never silent). */
export const DIFFERENCES: string[] = [
  "This tab never opens it -> This page never opens it (the wizard is now the sidebar item Bridge Setup Wizard, not a tab of the Bridge screen, his 22:08 word)",
  "The Wrong address row is not on the screen: a request turned away by the network pin is dropped before the Hub writes any line, so no run can ever name it; it reads No test arrived and the sentence says so",
  "The list the door uses is said as list, not table: the Rust door keeps the list in its own code",
  "Words for states the demo did not show are added: Stopped midway, Missing, the Warn and Critical age levels, Set and Not set for the pin, the sealed receipt lines",
  "The 4 Dec only sentences of the demo (the 4 Dec test was before this tab existed) are not on the screen: every fact is read from the record of the day",
  "Demo only parts are never on the screen: the Real today and Other states switch, SAMPLE marks, the dashed marks, the comparison tables and the sources",
];

// ---------------------------------------------------------------- words (CONFIG: one new line here = one new word) ----------------------------------------------------------------
export const WIN_SMALL = "Opened only by the Administrator with a fresh passkey touch, from Overview. This page never opens it.";
export const STEP_TEXT: Record<number, { title: string; text: string }> = {
  1: { title: "Program key", text: "The key the founder program signs with is registered and live." },
  2: { title: "Network pin", text: "Only the founder server address is let in, before any signature work." },
  3: { title: "Signed daily glance", text: "The founder program asked for the daily counts and the Hub accepted it." },
  4: { title: "Test escalation", text: "A test matter crossed, became a case, closed itself and stayed out of every count." },
  5: { title: "Setup receipt", text: "One sealed line that says all of the above, so it can be shown to anyone later." },
};
/** His 9 Dec 2026 23:07 word: the lock box of THIS page keeps the heading Restricted Vault Perimeter INTACT (his 23:13 word, in anger) and carries these words in place of the Zero-Trust paragraph under it (the Security Vault keeps its own, VAULT_LOCK, untouched). */
export const SETUP_LOCK = { title: VAULT_LOCK.title, body: "Guided cryptographic link setup and end-to-end escalation verification. Executive clearance only; this red zone is strictly sealed against operator access." } as const;
export const RUN_TITLE = "Send test escalation";
export const RUN_NOTE_PRE = "The Hub gives you a run code. In Executive Command you send one matter whose company name is";
export const RUN_NOTE_POST = "followed by that code. The Hub follows it through the six stages below and keeps it out of every count. Pressing Start twice gives the same open run, never a second one.";
export const RUN_FOOT = "A pass means the Hub received, checked and recorded one signed test matter. It does not show what Executive Command displays; that is looked at there.";
export const OPEN_WINDOW_FIRST = "Open the link window first (Overview, needs your passkey).";
export const REGISTER_KEY_FIRST = "Register the program key first (Security Vault).";
export const PASSED_NOTE = "Setup receipt sealed: five checks, their times and the run code, signed with Ed25519 and ML-DSA-65 and chained to the line before it. Checked again in your own browser by the Rust kernel, not taken on the server's word.";
export const SEALING_NOTE = "The receipt is being sealed. Look again in a moment.";
export const FAILED_NOTE = "The other plain reasons are the same words as Refused Crossings: Key not accepted, A signature did not check, Old request, Repeated request. A run that nothing reaches in 15 minutes says No test arrived.";
export const REASONS_TITLE = "If a test does not pass: the plain reason";
export const REASONS_CHIP = "Same words as Refused Crossings";
export const REASONS_NOTE = "One plain sentence per reason, never a bare number such as 403 on its own. The raw status is kept in small type for support.";
export const REASONS: { word: string; fix: string }[] = [
  { word: "Window was closed", fix: "The link switch was off. Open it from Overview and run again." },
  { word: "Key not accepted", fix: "The Hub did not accept the key. Check it in the Security Vault (only if the window was open)." },
  { word: "A signature did not check", fix: "One of the two signatures failed. The screen names which one." },
  { word: "Old request", fix: "The signing time was too old. The sender's clock may be off." },
  { word: "Repeated request", fix: "The one-time number was already used." },
  { word: "Body changed on the way", fix: "The content fingerprint did not match the body." },
  { word: "No test arrived", fix: "Nothing reached the Hub in 15 minutes. A request from an address that is not pinned is dropped before the Hub writes any line, so it reads the same." },
];
export const MIDWAY: { word: string; fix: string } = { word: "Stopped midway", fix: "The matter reached the Hub but the Hub did not finish it. The stage that stopped is marked in the list above." };
export const EXPECT_TITLE = "What the Hub expects from the founder program";
export const EXPECT: [string, string][] = [
  ["Kind of request", "Daily glance or escalation, nothing else"],
  ["Program key", "The registered key id"],
  ["Signing time", "Must be fresh, an old one is refused"],
  ["One-time number", "A repeat is refused"],
  ["Content fingerprint", "Must match the body"],
  ["Two signatures", "Ed25519 and ML-DSA-65, both must check"],
  ["Where from", "Only the pinned founder address"],
];
export const EXPECT_NOTE = "Field names only, never a value or a secret. The list is the one the Hub's door applies to every request. The Hub only answers: it never calls out to any address, so there is no address a test could be pointed at.";
export const STAGE_NAMES = ["Arrived", "Two signatures", "Accepted", "Case made", "Closed itself", "Left out of counts"];
export const STAGE_WORD: Record<string, string> = { refused: "refused", missing: "missing", waiting: "waiting", next: "next", not_reached: "not reached" };
export const errorWords = (status: number): string =>
  status === 403 || status === 404 ? "You do not have access to this page." : status === 423 ? "The Vault is locked. Unlock it to continue." : status === 429 ? "Too many requests. Wait a moment and try again." : UNAVAILABLE + ". The Hub could not give a verified answer, so nothing is shown.";
export const startErrorWords = (status: number, word: string | null): string =>
  status === 409 && word === "window_closed" ? OPEN_WINDOW_FIRST : status === 409 && word === "no_key" ? REGISTER_KEY_FIRST : errorWords(status);

// ---------------------------------------------------------------- types ----------------------------------------------------------------
export type Reason = "ok" | "window_closed" | "key" | "sig" | "stale" | "replay" | "digest" | "none" | "other";
export type StageState = "done" | "refused" | "missing" | "waiting" | "next" | "not_reached";
export type Stage = { n: number; k: string; st: StageState; atMs: number | null };
export type Half = "classic" | "quantum" | "both";
export type Run = { code: string; company: string; startedMs: number; expiresMs: number; endedMs: number | null; leftS: number; state: "open" | "passed" | "did_not_pass"; stopped: number | null; reason: Reason; why: string; half: Half | null; caseNo: string | null; wholeMs: number | null; stages: Stage[] };
export type Level = "fine" | "warn" | "critical";
export type View = {
  now: number; link: { on: boolean; leftS: number; closedMs: number | null };
  key: { live: false } | { live: true; id: string; registeredMs: number; ageDays: number; level: Level };
  pin: { seen: "set" | "not_set" | "unknown"; proofMs: number | null };
  glance: { accepted: number; newestMs: number | null };
  test: { caseNo: string; atMs: number } | null;
  receipt: { n: number; sealedMs: number } | null;
  setUpMs: number | null; run: Run | null; last: Run | null;
  latest: { n: number; sealedMs: number; bodyHash: string; run: string } | null;
  receiptDue: boolean; head: { size: number; root: string };
};
export type Check = { ok: boolean; runs: number; ends: number; receipts: number; head: { size: number; root: string }; checkedAt: number };

// ---------------------------------------------------------------- parse (closed shape, strict: an unknown field or a wrong type makes the whole answer Data unavailable) ----------------------------------------------------------------
const num = (v: unknown): number | null => (typeof v === "number" && Number.isFinite(v) ? v : null);
const int = (v: unknown): number | null => (typeof v === "number" && Number.isInteger(v) && v >= 0 ? v : null);
const rec = (v: unknown): Record<string, unknown> | null => (v && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : null);
const only = (o: Record<string, unknown>, keys: string[]): boolean => Object.keys(o).every((k) => keys.includes(k));
const optInt = (v: unknown): number | null | undefined => (v === null ? null : int(v) === null ? undefined : int(v));
const hex = (v: unknown, n: number): string | null => (typeof v === "string" && v.length === n && /^[0-9a-f]+$/.test(v) ? v : null);
const REASON_IDS: string[] = ["ok", "window_closed", "key", "sig", "stale", "replay", "digest", "none", "other"];
const STAGE_IDS: string[] = ["done", "refused", "missing", "waiting", "next", "not_reached"], STAGE_KEYS = ["arrived", "signatures", "accepted", "case", "closed", "left_out"];

function parseStage(v: unknown, i: number): Stage | null {
  const o = rec(v); if (!o || !only(o, ["n", "k", "st", "at_ms"])) return null;
  const at = optInt(o.at_ms);
  if (o.n !== i + 1 || o.k !== STAGE_KEYS[i] || typeof o.st !== "string" || !STAGE_IDS.includes(o.st) || at === undefined) return null;
  return { n: i + 1, k: STAGE_KEYS[i], st: o.st as StageState, atMs: at };
}
export function parseRun(v: unknown): Run | null {
  const o = rec(v); if (!o || !only(o, ["code", "company", "started_ms", "expires_ms", "ended_ms", "left_s", "state", "stopped", "reason", "why", "half", "case_no", "whole_ms", "stages"])) return null;
  const ended = optInt(o.ended_ms), stopped = optInt(o.stopped), whole = optInt(o.whole_ms), started = int(o.started_ms), expires = int(o.expires_ms), left = int(o.left_s);
  if (typeof o.code !== "string" || !/^[0-9A-F]{4}$/.test(o.code) || o.company !== "TEST-" + o.code || started === null || expires === null || left === null || ended === undefined || stopped === undefined || whole === undefined) return null;
  if (o.state !== "open" && o.state !== "passed" && o.state !== "did_not_pass") return null;
  if (typeof o.reason !== "string" || !REASON_IDS.includes(o.reason) || typeof o.why !== "string" || !/^[a-z_]{2,24}$/.test(o.why)) return null;
  if (o.half !== null && o.half !== "classic" && o.half !== "quantum" && o.half !== "both") return null;
  if (o.case_no !== null && (typeof o.case_no !== "string" || o.case_no.length < 3 || o.case_no.length > 40)) return null;
  if (!Array.isArray(o.stages) || o.stages.length !== 6) return null;
  const stages = o.stages.map(parseStage); if (stages.some((s) => s === null)) return null;
  if (o.state === "passed" && (stopped !== null || o.reason !== "ok" || o.case_no === null || whole === null)) return null;   // a pass has no stopped stage, the plain word ok, its case and its whole time
  if (o.state === "did_not_pass" && (stopped === null || stopped < 1 || stopped > 6 || o.reason === "ok")) return null;
  return { code: o.code, company: o.company as string, startedMs: started, expiresMs: expires, endedMs: ended, leftS: left, state: o.state, stopped, reason: o.reason as Reason, why: o.why, half: o.half as Half | null, caseNo: o.case_no as string | null, wholeMs: whole, stages: stages as Stage[] };
}
const parseHead = (v: unknown): { size: number; root: string } | null => { const o = rec(v); if (!o || !only(o, ["size", "root"])) return null; const s = int(o.size), r = hex(o.root, 64); return s === null || r === null ? null : { size: s, root: r }; };

export function parseState(j: unknown): View | null {
  const o = rec(j); if (!o || !only(o, ["why", "v", "now", "link", "checks", "set_up_ms", "run", "last", "receipt", "receipt_due", "head", "limits"]) || o.why !== "ok" || o.v !== 1) return null;
  const now = int(o.now), lk = rec(o.link), ck = rec(o.checks), setUp = optInt(o.set_up_ms), head = parseHead(o.head);
  if (now === null || !lk || !ck || setUp === undefined || head === null || typeof o.receipt_due !== "boolean" || !rec(o.limits)) return null;
  if (!only(lk, ["on", "left_s", "closed_ms"]) || typeof lk.on !== "boolean" || int(lk.left_s) === null || optInt(lk.closed_ms) === undefined) return null;
  if (!only(ck, ["key", "pin", "glance", "test", "receipt"])) return null;
  const k = rec(ck.key), p = rec(ck.pin), g = rec(ck.glance), t = rec(ck.test), r = rec(ck.receipt);
  if (!k || !p || !g || !t || !r) return null;
  let key: View["key"];
  if (k.state === "none") { if (!only(k, ["state"])) return null; key = { live: false }; }
  else {
    if (k.state !== "live" || !only(k, ["state", "id", "registered_ms", "age_days", "level"]) || typeof k.id !== "string" || !/^[A-Za-z0-9_.:-]{3,64}$/.test(k.id) || int(k.registered_ms) === null || int(k.age_days) === null || (k.level !== "fine" && k.level !== "warn" && k.level !== "critical")) return null;
    key = { live: true, id: k.id, registeredMs: k.registered_ms as number, ageDays: k.age_days as number, level: k.level };
  }
  if (!only(p, ["seen", "proof_ms"]) || (p.seen !== "set" && p.seen !== "not_set" && p.seen !== "unknown") || optInt(p.proof_ms) === undefined) return null;
  if (!only(g, ["state", "accepted", "newest_ms"]) || (g.state !== "passed" && g.state !== "none") || int(g.accepted) === null || optInt(g.newest_ms) === undefined) return null;
  let test: View["test"] = null;
  if (t.state === "passed") { if (!only(t, ["state", "case", "at_ms", "counted"]) || typeof t.case !== "string" || int(t.at_ms) === null || t.counted !== false) return null; test = { caseNo: t.case, atMs: t.at_ms as number }; }
  else if (t.state !== "none" || !only(t, ["state"])) return null;
  let receipt: View["receipt"] = null;
  if (r.state === "sealed") { if (!only(r, ["state", "n", "sealed_ms"]) || int(r.n) === null || int(r.sealed_ms) === null) return null; receipt = { n: r.n as number, sealedMs: r.sealed_ms as number }; }
  else if (r.state !== "none" || !only(r, ["state"])) return null;
  const run = o.run === null ? null : parseRun(o.run), last = o.last === null ? null : parseRun(o.last);
  if ((o.run !== null && run === null) || (o.last !== null && last === null)) return null;
  let latest: View["latest"] = null;
  if (o.receipt !== null) { const q = rec(o.receipt); if (!q || !only(q, ["n", "sealed_ms", "body_hash", "run"]) || int(q.n) === null || int(q.sealed_ms) === null || hex(q.body_hash, 64) === null || typeof q.run !== "string") return null; latest = { n: q.n as number, sealedMs: q.sealed_ms as number, bodyHash: q.body_hash as string, run: q.run }; }
  return { now, link: { on: lk.on, leftS: lk.left_s as number, closedMs: lk.closed_ms as number | null }, key, pin: { seen: p.seen, proofMs: p.proof_ms as number | null }, glance: { accepted: g.accepted as number, newestMs: g.newest_ms as number | null }, test, receipt, setUpMs: setUp, run, last, latest, receiptDue: o.receipt_due, head };
}
export function parseStart(j: unknown): { same: boolean; run: Run } | null {
  const o = rec(j); if (!o || !only(o, ["why", "same", "run"]) || o.why !== "ok" || typeof o.same !== "boolean") return null;
  const run = parseRun(o.run); return run ? { same: o.same, run } : null;
}
export function parseCheck(j: unknown): Check | null {
  const o = rec(j); if (!o || !only(o, ["why", "result", "runs", "ends", "receipts", "head", "checked_at"]) || o.why !== "ok" || (o.result !== "ok" && o.result !== "broken")) return null;
  const head = parseHead(o.head), runs = int(o.runs), ends = int(o.ends), receipts = int(o.receipts), at = int(o.checked_at);
  return head && runs !== null && ends !== null && receipts !== null && at !== null ? { ok: o.result === "ok", runs, ends, receipts, head, checkedAt: at } : null;
}

// ---------------------------------------------------------------- the screen as words ----------------------------------------------------------------
export type Tone = "ok" | "w" | "r" | "m";
const MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
export const fmtDay = (ms: number): string => { const d = new Date(ms); return `${d.getUTCDate()} ${MON[d.getUTCMonth()]}`; };
export const plural = (n: number, one: string, many: string): string => `${fmtCount(n)} ${n === 1 ? one : many}`;
export function fmtSecs(ms: number): string { return ms < 10000 ? `${(ms / 1000).toFixed(1)} s` : `${Math.round(ms / 1000)} s`; }
export const fmtOffset = (ms: number | null): string => (ms === null ? "done" : `+${(ms / 1000).toFixed(1)} s`);
export const minutes = (leftS: number): string => (leftS < 60 ? "under a minute" : `${Math.ceil(leftS / 60)} min`);
const ageWords = (d: number): string => (d < 1 ? "less than a day old" : `${plural(d, "day", "days")} old`);
export const HALF_WORDS: Record<Half, string> = { classic: "Classic (Ed25519)", quantum: "Quantum-safe (ML-DSA-65)", both: "Both, Classic (Ed25519) and Quantum-safe (ML-DSA-65)" };
export const LEVEL_WORDS: Record<Level, string> = { fine: "Fine (warns at 80 days, critical at 90)", warn: "Warn (critical at 90 days)", critical: "Critical (90 days or older, replace the key)" };

export function headerChip(v: View): { text: string; tone: Tone } {
  if (v.setUpMs === null) return { text: "Not set up yet", tone: "w" };
  return { text: `Set up on ${fmtDay(v.setUpMs)}, ${v.receipt ? "receipt sealed" : "no receipt yet"}`, tone: "ok" };
}
export function windowLine(v: View, leftS: number): { title: string; chip: string } {
  return v.link.on ? { title: "Link window: open", chip: `Open, ${minutes(leftS)} left` } : { title: "Link window: closed", chip: v.link.closedMs === null ? "Closed" : `Closed since ${fmtMoment(v.link.closedMs, false)}` };
}
export type StepView = { n: number; title: string; text: string; tone: Tone; chip: string; evidence: { label: string; value: string; id?: boolean }[] };
export function steps(v: View): StepView[] {
  const S = STEP_TEXT, out: StepView[] = [];
  const k = v.key;
  out.push({ n: 1, title: S[1].title, text: S[1].text, tone: !k.live ? "w" : k.level === "critical" ? "r" : k.level === "warn" ? "w" : "ok", chip: k.live ? "Live" : "No live key",
    evidence: k.live ? [{ label: "Key ", value: k.id, id: true }, { label: "Registered ", value: `${fmtMoment(k.registeredMs, true)}, ${ageWords(k.ageDays)}` }, { label: "Age level ", value: LEVEL_WORDS[k.level] }] : [{ label: "Key ", value: "None registered. Register it in the Security Vault." }] });
  const pn = v.pin;
  out.push({ n: 2, title: S[2].title, text: S[2].text, tone: pn.seen === "set" ? "ok" : pn.seen === "not_set" ? "r" : "w", chip: pn.seen === "set" ? "Set" : pn.seen === "not_set" ? "Not set" : "Not read yet",
    evidence: [{ label: "Proof today ", value: pn.proofMs === null ? "No crossing has been accepted yet, so there is no proof from traffic." : `Crossings were accepted on ${fmtDay(pn.proofMs)}, so the pin let the founder address in then.` },
      { label: "Right now ", value: pn.seen === "set" ? "Set. The Hub shows only that the list is set, never the address itself." : pn.seen === "not_set" ? "Not set. No address is let in until the list is set on the server." : "The Hub cannot tell right now." }] });
  const g = v.glance;
  out.push({ n: 3, title: S[3].title, text: S[3].text, tone: g.accepted > 0 ? "ok" : "w", chip: g.accepted > 0 ? "Passed" : "None yet",
    evidence: g.accepted > 0 ? [{ label: "Accepted ", value: `${plural(g.accepted, "daily glance", "daily glances")}${g.newestMs === null ? "" : `, newest ${fmtMoment(g.newestMs, true)}`}` }, { label: "Checked each time ", value: "Both signatures, Ed25519 and ML-DSA-65" }] : [{ label: "Accepted ", value: "None yet" }] });
  const t = v.test;
  out.push({ n: 4, title: S[4].title, text: S[4].text, tone: t ? "ok" : "w", chip: t ? "Passed" : "None yet",
    evidence: t ? [{ label: "Case ", value: t.caseNo, id: true }, { label: "When ", value: fmtMoment(t.atMs, true) }, { label: "Counted ", value: "No, test cases are left out of the counts" }] : [{ label: "Case ", value: "None yet. Start a test run below." }] });
  const r = v.receipt, l = v.latest;
  out.push({ n: 5, title: S[5].title, text: S[5].text, tone: r ? "ok" : "w", chip: r ? "Sealed" : "None yet",
    evidence: r && l ? [{ label: "Latest ", value: `Receipt ${fmtCount(l.n)}, sealed ${fmtMoment(l.sealedMs, true)}, run ${l.run}` }, { label: "Fingerprint ", value: l.bodyHash.slice(0, 16), id: true }, { label: "All receipts ", value: `${plural(v.head.size, "receipt", "receipts")} counted, head ${v.head.root.slice(0, 16)}` }] : [{ label: "Today ", value: "No receipt yet. The next passed test run writes the first one." }] });
  return out;
}

export type TraceItem = { name: string; word: string; tone: Tone };
const traceTone = (s: StageState): Tone => (s === "done" ? "ok" : s === "waiting" ? "w" : s === "refused" || s === "missing" ? "r" : "m");
export const idleTrace = (): TraceItem[] => STAGE_NAMES.map((name) => ({ name, word: "not started", tone: "m" as Tone }));
export const traceOf = (run: Run): TraceItem[] => run.stages.map((s, i) => ({ name: STAGE_NAMES[i], word: s.st === "done" ? fmtOffset(s.atMs) : STAGE_WORD[s.st], tone: traceTone(s.st) }));
export function plainReason(run: Run): { word: string; fix: string } {
  const m: Partial<Record<Reason, number>> = { window_closed: 0, key: 1, sig: 2, stale: 3, replay: 4, digest: 5, none: 6 };
  const i = m[run.reason]; return i === undefined ? MIDWAY : REASONS[i];
}
export type RunPanel = {
  chip: { text: string; tone: Tone }; pre: { text: string; tone: Tone }[]; rows: { label: string; value: string; id?: boolean }[]; trace: TraceItem[];
  note: string | null; showNote: boolean; action: { label: string; disabled: boolean; kind: "start" | "open" | "check" | "again" }; why: string | null; check: boolean; lead: boolean;
};
export function runPanel(v: View, run: Run | null, leftS: number, runLeftS: number, sealedForRun: boolean): RunPanel {
  const keyOk = v.key.live;
  const pre: RunPanel["pre"] = [{ text: keyOk ? "Key is live" : "No live key", tone: keyOk ? "ok" : "r" }, { text: v.pin.seen === "set" ? "Pin set" : v.pin.seen === "not_set" ? "Pin not set" : "Pin not read yet", tone: v.pin.seen === "set" ? "ok" : v.pin.seen === "not_set" ? "r" : "m" }, { text: v.link.on ? "Window is open" : "Window is closed", tone: v.link.on ? "ok" : "r" }];
  if (!run) {
    const can = keyOk && v.link.on;
    return { chip: { text: "No run open", tone: "m" }, pre, rows: [], trace: idleTrace(), note: null, showNote: false, action: { label: "Start a test run", disabled: !can, kind: "start" }, why: can ? null : !v.link.on ? OPEN_WINDOW_FIRST : REGISTER_KEY_FIRST, check: false, lead: true };
  }
  if (run.state === "open") {
    return { chip: { text: "Waiting", tone: "w" }, pre: [], rows: [{ label: "Run code", value: run.code, id: true }, { label: "Send from Executive Command", value: run.company, id: true }, { label: "Window", value: v.link.on ? `Open, ${minutes(leftS)} left` : "Closed" }, { label: "This run ends", value: `in ${minutes(runLeftS)} if nothing arrives` }], trace: traceOf(run), note: null, showNote: false, action: { label: "Run is open", disabled: true, kind: "open" }, why: null, check: false, lead: false };
  }
  if (run.state === "passed") {
    return { chip: { text: "Passed", tone: "ok" }, pre: [], rows: [{ label: "Run code", value: run.code, id: true }, { label: "Case", value: run.caseNo ?? "", id: true }, { label: "Whole run", value: `${fmtSecs(run.wholeMs ?? 0)} from arrival to the case` }], trace: traceOf(run), note: sealedForRun ? PASSED_NOTE : SEALING_NOTE, showNote: true, action: { label: "Check receipt again", disabled: !sealedForRun, kind: "check" }, why: null, check: true, lead: false };
  }
  const why = plainReason(run), todo = run.reason === "window_closed" ? "Open the window from Overview, then start a new run." : `${why.fix} Then start a new run.`;
  const rows: RunPanel["rows"] = [{ label: "Run code", value: run.code, id: true }, { label: "Why", value: why.word }];
  if (run.reason === "sig" && run.half) rows.push({ label: "Which one", value: HALF_WORDS[run.half] });
  rows.push({ label: "What to do", value: todo });
  const can = keyOk && v.link.on;
  return { chip: { text: `Stopped at stage ${run.stopped ?? 1}`, tone: "r" }, pre: [], rows, trace: traceOf(run), note: FAILED_NOTE, showNote: true, action: { label: "Start a new run", disabled: !can, kind: "again" }, why: can ? null : !v.link.on ? OPEN_WINDOW_FIRST : REGISTER_KEY_FIRST, check: false, lead: false };
}
/** The run to show: the open one, otherwise the last finished one. */
export const shownRun = (v: View): Run | null => v.run ?? v.last;
/** Seconds left now: the Hub says the seconds at the moment it answered; the screen counts down from there with its own clock (never below zero). */
export const countdown = (leftS: number, askedAt: number, nowMs: number): number => Math.max(0, Math.floor(leftS - (nowMs - askedAt) / 1000));
export const checkWords = (c: Check | null, bad: boolean): { text: string; tone: Tone } | null =>
  bad ? { text: UNAVAILABLE, tone: "r" } : c === null ? null : c.ok ? { text: `Receipt record checks out (${plural(c.receipts, "receipt", "receipts")}, head ${c.head.root.slice(0, 16)})`, tone: "ok" } : { text: "The setup record does not check out. Tell the Hub's builder before you trust any receipt.", tone: "r" };
