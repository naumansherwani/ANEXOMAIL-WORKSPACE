// BL-29CC1-F4 (SIDE: FOUNDER): the words and rules of the "Command Center" page (Anexomail Command Center OS). Pure: no DOM, no fetch.
// Everything the page needs to decide lives here so it can be tested and so a new reason, priority or word is added by CONFIG, not by rewriting the screen.
// The rules MIRROR the closed rules of the escalation outbox on the server (E212 fbridge_esc_queue); the server stays the judge, this only tells the founder before sending.
export type Reason = { word: string; label: string; money: boolean };
/** Every reason word the server knows (E212 + E217 registry public.fbridge_esc_reason; a bun test keeps this list equal to the SQL). `money` = offered in the send form (his word: only money matters reach the founder; no refund is offered by the company). */
export const REASONS: readonly Reason[] = [
  { word: "payment_not_active", label: "Payment not active", money: true },
  { word: "grace_period", label: "Customer is in the payment grace period", money: true },
  { word: "suspended", label: "Account suspended", money: true },
  { word: "limit_reached", label: "Plan limit reached", money: true },
  { word: "payment_dispute", label: "Payment dispute", money: true },
  { word: "billing_error", label: "Billing error", money: true },
  { word: "suspected_payment_fraud", label: "Suspected payment fraud", money: true },
  { word: "other", label: "Other money matter", money: true },
  { word: "features_missing", label: "Plan features missing", money: false },
  { word: "cannot_sign_in", label: "Customer cannot sign in", money: false },
  { word: "mail_not_delivered", label: "Mail not delivered", money: false },
  { word: "attachment_blocked", label: "Attachment blocked", money: false },
  { word: "many_customers", label: "Many customers affected", money: false },
];
export const FORM_REASONS = REASONS.filter((r) => r.money);
export const PRIORITIES: readonly { word: string; label: string }[] = [{ word: "urgent", label: "Urgent" }, { word: "high", label: "High" }, { word: "normal", label: "Normal" }];
export const NOTE_MAX = 280;
/** How long after the last typed letter the light of the note box starts again. */
export const NOTE_LIGHT_REST_MS = 1200;

export const reasonLabel = (w: string) => REASONS.find((r) => r.word === w)?.label ?? "Other";
export const priorityLabel = (w: string) => PRIORITIES.find((p) => p.word === w)?.label ?? "Normal";

/** A fresh retry-safe request id (the server accepts 16 to 64 of A-Z a-z 0-9 _ -). Made once per form, reused if the same form is sent again. */
export function newRequestId(rand: (n: number) => Uint8Array = (n) => crypto.getRandomValues(new Uint8Array(n))): string {
  return Array.from(rand(16), (b) => b.toString(16).padStart(2, "0")).join("");
}
export const REQUEST_ID_OK = /^[A-Za-z0-9_-]{16,64}$/;
/** The server refuses a note that holds a promise or a money word: the details belong in the case, not in the note. Same list as the server. */
const NOTE_BAD = /(promise|guarantee|definitely|refund|credit|compensat|discount|invoice|price|amount|iban|card number|[$£€])/i;
const COMPANY_OK = /^[A-Za-z0-9_.:-]{3,64}$/;

export type Form = { requestId: string; company: string; reason: string; priority: string; note: string };
export type Problem = { field: "company" | "reason" | "priority" | "note"; text: string };
/** Plain words for the first problem before anything is sent. Empty list = the form can go. */
export function problems(f: Form): Problem[] {
  const p: Problem[] = [];
  if (!COMPANY_OK.test(f.company.trim())) p.push({ field: "company", text: "Write the company ID: 3 to 64 letters, numbers, dots, dashes or colons, no spaces." });
  if (!FORM_REASONS.some((r) => r.word === f.reason)) p.push({ field: "reason", text: "Choose a reason." });
  if (!PRIORITIES.some((x) => x.word === f.priority)) p.push({ field: "priority", text: "Choose a priority." });
  if (f.note.length > NOTE_MAX) p.push({ field: "note", text: `The note is longer than ${NOTE_MAX} characters.` });
  else if (NOTE_BAD.test(f.note)) p.push({ field: "note", text: "A note cannot hold a promise, a price or a money word. Put those details in the case instead." });
  return p;
}
export const canSend = (f: Form) => problems(f).length === 0 && REQUEST_ID_OK.test(f.requestId);
/** The body the server wants: exactly these five text keys. */
export const sendBody = (f: Form) => ({ request_id: f.requestId, company: f.company.trim(), reason: f.reason, priority: f.priority, note: f.note });

// ---- the answer of the "escalate" door ---------------------------------------------------------------------------------------------------------------------
export function sendResult(status: number, body: any): { ok: boolean; text: string } {
  if (status === 200 && body?.queued === true) return { ok: true, text: body.duplicate ? "This was already sent. Nothing was sent twice." : "Queued. It will go to the Command Center in a moment." };
  if (status === 400 || body?.why === "bad_input") return { ok: false, text: "The form was not accepted. Check the company ID and the note." };
  if (status === 401 || status === 403) return { ok: false, text: "Please sign in again." };
  return { ok: false, text: "Could not queue it right now. Nothing was sent. Try again in a moment." };
}

// ---- one outbox row (door /escalations) -------------------------------------------------------------------------------------------------------------------
export type Item = { id: number; request_id: string; company: string; reason: string; priority: string; state: string; word: string | null; attempts: number; case_no: string | number | null; duplicate: boolean | null; target_minutes: number | null; due_at: number | null; at: number };
export type Tone = "ok" | "warn" | "bad" | "wait";
/** One status in plain words. `state` = last event kind, `word` = closed word that came with it. */
export function statusOf(it: Pick<Item, "state" | "word" | "attempts">): { text: string; tone: Tone } {
  switch (it.state) {
    case "sent": return { text: "Delivered, a case is open", tone: "ok" };
    case "queued": return { text: "Waiting to be sent", tone: "wait" };
    case "attempt": return { text: it.attempts > 1 ? `Sending, try ${it.attempts} of 8` : "Sending now", tone: "wait" };
    case "failed": return { text: it.attempts > 0 ? `Will try again, tried ${it.attempts} of 8` : "Will try again", tone: "warn" };
    case "waiting": return { text: wordText(it.word), tone: "warn" };
    case "refused": return { text: `Refused: ${wordText(it.word)}`, tone: "bad" };
    case "quarantined": return { text: "Stopped after 8 tries. It needs your attention.", tone: "bad" };
    default: return { text: "Waiting", tone: "wait" };
  }
}
const WORDS: Record<string, string> = {
  off: "The connection is off", key: "The security key is not ready", ceremony: "Waiting for the key check",
  timeout: "The Command Center did not answer in time", unreachable: "The Command Center could not be reached", tls: "A secure connection could not be made",
  failed: "The send failed", sig: "An answer could not be proven genuine", echo: "An answer did not match the request", shape: "An answer had an unexpected shape",
  rate: "Too many at once, will slow down", stale: "The clocks did not agree", replay: "Already received", purpose: "Not allowed", paused: "Sending is paused",
  duplicate: "Already sent", db: "A database error", bad_answer: "An unreadable answer", digest: "An answer did not match its fingerprint", too_big: "An answer was too large", stale_answer: "An answer was too old",
};
export const wordText = (w: string | null | undefined) => (w && WORDS[w]) || (w ? "The Command Center said no" : "Waiting");

/** "Due in 38 min" / "Due in 3 h" / "Overdue 20 min". due_at = unix seconds. null = no answer time yet. */
export function dueText(dueAt: number | null | undefined, nowS: number): string {
  if (dueAt == null) return "No answer time yet";
  const d = dueAt - nowS, a = Math.abs(d), m = Math.round(a / 60);
  const span = a < 90 ? "under 2 min" : m < 90 ? `${m} min` : a < 129600 ? `${Math.round(a / 3600)} h` : `${Math.round(a / 86400)} d`;
  return d >= 0 ? `Due in ${span}` : `Overdue ${span}`;
}
export const caseText = (c: string | number | null | undefined) => (c == null || c === "" ? "No case yet" : `Case ${c}`);

// ---- activity in plain words (built from the same rows, no extra door) ----------------------------------------------------------------------------------------
export function activity(items: readonly Item[]): { key: number; text: string; sub: string; tone: Tone }[] {
  return items.slice(0, 12).map((it) => {
    const s = statusOf(it);
    const text = it.state === "sent" ? `${reasonLabel(it.reason)}: reached the Command Center` : it.state === "quarantined" ? `${reasonLabel(it.reason)}: stopped after 8 tries` : `${reasonLabel(it.reason)}: ${s.text.toLowerCase()}`;
    return { key: it.id, text, sub: `${it.company} · ${priorityLabel(it.priority)}${it.case_no != null ? " · " + caseText(it.case_no) : ""}`, tone: s.tone };
  });
}

// ---- the connection (doors /glance and /wire) -------------------------------------------------------------------------------------------------------------------
export type Places = { why?: string; of?: number; latest_kept?: number; heads?: number; in_two_places?: number; in_one_place?: number; waiting_for_witness?: number; oldest_waiting_s?: number } | null | undefined;
export type Wire = { places?: Places; why?: string; key_registered?: boolean; ceremony_done?: boolean; paused?: boolean; key_level?: string | null; escalations_waiting?: number } | null | undefined;
export type Glance = { why?: string; counts?: Record<string, unknown>; cached?: boolean } | null | undefined;
export type Conn = { text: string; sub: string; tone: Tone };
/** One honest line for the ring. Off, not set up, paused and broken are told apart; "Connected" only when the Command Center really answered. */
export function connection(w: Wire, g: Glance): Conn {
  if (w?.paused) return { text: "Paused", sub: "Sending is paused. Nothing leaves until you resume.", tone: "warn" };
  if (w && w.why === "ok" && !w.key_registered) return { text: "Not set up", sub: "The security key is not registered yet.", tone: "wait" };
  if (w && w.why === "ok" && w.key_registered && !w.ceremony_done) return { text: "Waiting for the key check", sub: "Compare the two fingerprints once, then it can start.", tone: "wait" };
  if (g?.why === "ok") return { text: "Connected", sub: "The Command Center answered and both signatures matched.", tone: "ok" };
  if (g?.why === "off") return { text: "Off", sub: "Your matters are held securely and will be delivered as soon as the connection is opened.", tone: "wait" };
  if (g?.why) return { text: "Not answering", sub: wordText(g.why) + ".", tone: "warn" };
  return { text: "Checking", sub: "Asking the Command Center.", tone: "wait" };
}
export const keyNote = (lvl: string | null | undefined) => (lvl === "red" ? "The security key is too old. Change it now." : lvl === "amber" ? "The security key is getting old. Plan a change." : null);

export type Tile = { label: string; value: string; sub: string; tone: Tone };
const sumOf = (c: Record<string, unknown>, prefix: string): string | null => {
  const ks = Object.keys(c).filter((k) => k === prefix || k.startsWith(prefix + "_"));
  if (!ks.length) return null;
  let n = 0, hid = false;
  for (const k of ks) { const v = c[k]; if (typeof v === "number") n += v; else if (typeof v === "string") hid = true; }   // a hidden small number arrives as text: shown as "a few", never guessed
  return hid ? (n > 0 ? `${n}+` : "A few") : String(n);
};
/** The Command Center counts as tiles. No answer = a single honest tile; never a zero that was not measured. Counts only: no name, no mail, no id. */
export function tiles(g: Glance): Tile[] {
  if (!g || g.why !== "ok" || !g.counts || typeof g.counts !== "object") return [];
  const c = g.counts as Record<string, unknown>;
  const out: Tile[] = [];
  const a = sumOf(c, "alerts_open"), k = sumOf(c, "cases_open"), e = sumOf(c, "escalations_24h");
  if (a != null) out.push({ label: "Alerts", value: a, sub: "Open alerts", tone: a === "0" ? "ok" : "warn" });
  if (k != null) out.push({ label: "Waiting cases", value: k, sub: "Open cases in all queues", tone: "wait" });
  if (e != null) out.push({ label: "Escalations", value: e, sub: "In the last 24 hours", tone: "wait" });
  return out;
}
// ---- the receipt (F4-OPEN-2: E215 + the founder door /receipt). The page asks, shows plain words and saves the file; the proof is checked on the server and offline by the Rust verifier.
export const receiptBody = (requestId: string): { request_id: string } => ({ request_id: requestId });
export const receiptAvailable = (it: Pick<Item, "state" | "request_id">): boolean => it.state === "sent" && /^[A-Za-z0-9_-]{16,64}$/.test(it.request_id);
export type ReceiptOut = { ok: true; text: string; fileName: string; json: string; keys: { ed_pk: string; pq_pk: string } | null; caseNo: string } | { ok: false; text: string };
const SAFE_FILE = /^receipt-[A-Za-z0-9_-]{3,40}\.json$/;
export function receiptResult(status: number, body: any): ReceiptOut {
  const r = body?.receipt;
  if (status === 200 && body?.why === "ok" && r && typeof r === "object" && r.v === 1 && typeof r.note === "string" && typeof r.ed === "string" && typeof r.pq === "string" && Array.isArray(r.proof) && typeof body.file_name === "string" && SAFE_FILE.test(body.file_name)) {
    const k = body.keys, keys = k && typeof k.ed_pk === "string" && typeof k.pq_pk === "string" && k.ed_pk.length < 100 && k.pq_pk.length < 4000 ? { ed_pk: k.ed_pk, pq_pk: k.pq_pk } : null;
    return { ok: true, text: `Receipt ready for case ${String(body.case_no)}. It is saved to your device.`, fileName: body.file_name, json: JSON.stringify(r), keys, caseNo: String(body.case_no) };
  }
  if (body?.why === "not_delivered") return { ok: false, text: "No receipt yet. The Command Center has not confirmed this matter." };
  if (body?.why === "off") return { ok: false, text: "Receipt not available. The connection is switched off." };
  if (status === 401 || status === 403) return { ok: false, text: "Please sign in again." };
  return { ok: false, text: "Receipt not available right now. Nothing was made up." };
}
/** F4-45: the receipt is saved ONLY when the browser kernel (receipt@1) has checked both signatures and the inclusion path itself and the case number it proved is the one the server named. */
export function receiptKernelGate(out: Extract<ReceiptOut, { ok: true }>, v: { ok: boolean; case_no?: string } | null): { save: boolean; text: string } {
  if (out.keys && v && v.ok === true && v.case_no === out.caseNo) return { save: true, text: `Receipt ready for case ${out.caseNo}. Your browser checked it. It is saved to your device.` };
  return { save: false, text: "Receipt not saved. Your browser could not prove it is genuine." };
}
export const unavailableText = "Data unavailable. We could not prove this answer is genuine, so nothing is shown instead of a wrong number.";

// ---- words that must never be on this screen (his laws) ---------------------------------------------------------------------------------------------------------
export const BANNED_ON_SCREEN: readonly string[] = ["websocket", "owner", "admin desk"];


// ---- BL-29CC1-F4 F4-OPEN-3 (S3, F4-59): "Saved in 2 of 2 places". The head of every signed record is kept in place 1 (the copy file) and place 2 (the witness file); the numbers come from the kernel-verified answer.
export type PlacesLine = { chip: string; sub: string; tone: "ok" | "warn" | "none" };
export function placesLine(p: Places): PlacesLine | null {
  if (!p || p.why !== "ok") return p && p.why === "unavailable" ? { chip: "Saved places: data unavailable", sub: "The server could not count the saved places. Nothing was made up.", tone: "warn" } : null;
  const heads = Math.max(0, Math.floor(p.heads ?? 0)), two = Math.max(0, Math.floor(p.in_two_places ?? 0)), kept = Math.min(2, Math.max(0, Math.floor(p.latest_kept ?? 0))), wait = Math.max(0, Math.floor(p.waiting_for_witness ?? 0));
  if (heads === 0) return { chip: "Saved in 0 of 2 places", sub: "Nothing to save yet. The first record is saved in both places as soon as it exists.", tone: "none" };
  const sub = `${two} of ${heads} records are in both places` + (wait > 0 ? `, ${wait} waiting for the second place.` : ".");
  return { chip: `Saved in ${kept} of 2 places`, sub, tone: kept === 2 ? "ok" : "warn" };
}

/** Headline of the connection panel (professional words). Only a real answer is called active. */
export function connHeadline(c: Conn): string {
  if (c.tone === "ok") return "Connection active";
  if (c.text === "Off") return "Connection closed";
  return c.text;
}

/** Pop-up when the connection really changes (never on the first answer, never while loading). */
export const TOAST_MS = 5000;
export function connToast(prevOn: boolean | null, c: Conn): { on: boolean | null; text: string | null } {
  const on = c.tone === "ok" ? true : c.text === "Off" ? false : null;
  if (on === null) return { on: prevOn, text: null };
  if (prevOn === null || prevOn === on) return { on, text: null };
  return { on, text: on ? "Command Center connection is on" : "Command Center connection is now off" };
}
