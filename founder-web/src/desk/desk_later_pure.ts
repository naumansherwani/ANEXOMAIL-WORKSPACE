// HUB PART 3e APPLY LATER (SIDE: ADMIN DESK (RESOLUTION HUB), his 8 Dec 2026 word: "Apply later, server record chahiye, SQL AD73 advance codes").
// Pure words, validators and body builders for the five signed doors /desk/v1/settings/{put,pull,schedule,list,act}. No network here: the doors are called from desk_settings_sync.ts and DeskSettings.tsx through deskCall.
// Commit-confirmed behaviour (OpenConfig gNMI commit-confirmed, Cisco/Juniper "commit confirmed"): a change lands at the chosen time; with a safety timer it returns by itself on the SERVER clock unless the person keeps it.
// Idempotency-Key draft (IETF httpapi): one request id per action; the same id with the same payload gives the same result, the same id with another payload is refused (422 in the draft, 409 here from the database).
import { ROWS, clean, readRow, rowOf, valueWord, type Row } from "./desk_settings_pure";

export type LaterState = "scheduled" | "applied" | "extended" | "kept" | "rolled_back" | "cancelled" | "skipped_changed";
export type LaterItem = { id: string; key: string; from: string; to: string; applyAt: number; safetyS: number | null; reason: string; createdAt: number; state: LaterState; dueAt: number | null; at: number };
export type LaterList = { items: LaterItem[]; skew: number };
export type LaterForm = { key: string; to: string; whenMs: number; safetyS: number | null; reason: string };

/** The limits are the SQL limits of AD73 (one minute ahead at least, 90 days at most, reason 8 to 300, safety 5 min / 1 h / 24 h or none). */
export const LATER_MIN_MS = 60_000, LATER_MAX_MS = 90 * 86_400_000, LATER_REASON_MIN = 8, LATER_REASON_MAX = 300, LATER_LIST_MAX = 50, LATER_OPEN_MAX = 20;
export const SAFETY: readonly (readonly [number | null, string])[] = [[300, "Return after 5 minutes"], [3600, "Return after 1 hour"], [86400, "Return after 24 hours"], [null, "Keep it (no return)"]];
export const EXTEND: readonly (readonly [number, string])[] = [[300, "5 minutes"], [3600, "1 hour"], [86400, "24 hours"]];
export const LATER_DEFAULT_SAFETY = 3600;
export const LATER_PRESETS: readonly { id: "m5" | "h1" | "tomorrow"; label: string }[] = [{ id: "m5", label: "In 5 minutes" }, { id: "h1", label: "In 1 hour" }, { id: "tomorrow", label: "Tomorrow 09:00" }];
export const presetAt = (id: (typeof LATER_PRESETS)[number]["id"], now: number): number => {
  if (id === "m5") return now + 5 * 60_000;
  if (id === "h1") return now + 3_600_000;
  const d = new Date(now); d.setDate(d.getDate() + 1); d.setHours(9, 0, 0, 0); return d.getTime();
};
const p2 = (n: number) => String(n).padStart(2, "0");
/** The value of a datetime-local input is the device time without a zone; these two turn it into an exact instant and back. */
export const toLocalInput = (ms: number): string => { const d = new Date(ms); return `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())}T${p2(d.getHours())}:${p2(d.getMinutes())}`; };
export const fromLocalInput = (s: string): number => (/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(s) ? new Date(s).getTime() : NaN);

/** A request id the database accepts (16 to 64 of letters, digits, underscore, dash): 16 random bytes in hex behind one letter. */
export const newRequestId = (bytes?: Uint8Array): string => {
  const b = bytes ?? (() => { const a = new Uint8Array(16); (globalThis.crypto ?? (window as unknown as { crypto: Crypto }).crypto).getRandomValues(a); return a; })();
  return "r" + Array.from(b.slice(0, 16), (x) => x.toString(16).padStart(2, "0")).join("");
};

/** The settings a person may schedule: the Hub rows (the same closed list the database holds). */
export const laterRows = (): readonly Row[] => ROWS;
/** The choices a row offers for its new value: a switch gives On/Off, a choice gives its options, a text row has none (a text box is shown). */
export const valueChoices = (r: Row): readonly (readonly [string, string])[] => r.kind === "toggle" ? [["1", "On"], ["0", "Off"]] : r.kind === "choice" ? (r.options ?? []) : [];
export const firstOther = (r: Row, cur: string): string => valueChoices(r).find((o) => o[0] !== cur)?.[0] ?? "";

/** The first plain-word problem with the form, or null when the door can be asked. The database checks the same things again; this only saves a round trip. */
export function laterProblem(f: LaterForm, now: number): string | null {
  const r = rowOf(f.key);
  if (!r) return "Choose a setting.";
  if (r.kind !== "text" && clean(r, f.to) !== f.to) return "That value is not one this setting accepts.";
  if (r.kind === "text" && (f.to.length > (r.max ?? 60) || /[\u0000-\u001f]/.test(f.to))) return "That text is too long or has a character that is not allowed.";
  if (f.to === readRow(f.key)) return "This setting already has that value.";
  if (!Number.isFinite(f.whenMs)) return "Choose the time to apply it.";
  if (f.whenMs < now + LATER_MIN_MS) return "Choose a time at least 1 minute from now.";
  if (f.whenMs > now + LATER_MAX_MS) return "Choose a time within the next 90 days.";
  if (f.safetyS !== null && !SAFETY.some((s) => s[0] === f.safetyS)) return "Choose how long the safety timer runs.";
  const n = f.reason.trim().length;
  if (n < LATER_REASON_MIN) return `Write a reason of at least ${LATER_REASON_MIN} characters (it is kept in the record).`;
  if (n > LATER_REASON_MAX) return `Keep the reason within ${LATER_REASON_MAX} characters.`;
  return null;
}
/** The body of POST /desk/v1/settings/schedule: closed keys, the instant as UTC, the safety timer left out when there is none. */
export const scheduleBody = (f: LaterForm, requestId: string): Record<string, unknown> => ({ request_id: requestId, key: f.key, to: f.to, apply_at: new Date(f.whenMs).toISOString(), ...(f.safetyS === null ? {} : { safety_s: f.safetyS }), reason: f.reason.trim() });
export type LaterAction = "keep" | "cancel" | "extend";
export const actBody = (id: string, action: LaterAction, extendS?: number): Record<string, unknown> => ({ id, action, ...(action === "extend" ? { extend_s: extendS ?? 3600 } : {}) });

/** What the database said "no" with, in plain words (never a code on the screen). */
export const WHY_WORDS: Readonly<Record<string, string>> = {
  bad_input: "Something in the form is not allowed. Check the setting, the value, the time and the reason.",
  slow_down: "Too many changes in the last minute. Wait a moment and try again.",
  idempotency_conflict: "This request was already sent with different details. Start a new one.",
  one_safety_window: "You already have a change with a running safety timer. Keep it or cancel it first, then schedule the next.",
  bad_time: "Choose a time between 1 minute and 90 days from now.",
  same_value: "This setting already has that value.",
  too_many: "You have 20 changes waiting. Cancel one or wait for one to land.",
  unknown_change: "That change is not on your list any more.",
  not_pending: "That change no longer has a safety timer running.",
};
export const whyWords = (status: number, json: unknown): string => {
  if (status === 503) return "Data unavailable. Nothing was changed.";
  if (status === 403) return "This account may not change Hub settings.";
  const w = json && typeof json === "object" ? (json as { why?: unknown }).why : undefined;
  return typeof w === "string" && WHY_WORDS[w] ? WHY_WORDS[w] : "Not done. Nothing was changed.";
};

const STATES: readonly string[] = ["scheduled", "applied", "extended", "kept", "rolled_back", "cancelled", "skipped_changed"];
const num = (v: unknown): number | null => { if (typeof v !== "string") return null; const t = Date.parse(v); return Number.isFinite(t) ? t : null; };
/** The list answer, read strictly: any item that does not have every field in the right shape drops the whole list (no half-trusted rows). */
export function parseList(j: unknown, deviceNow: number): LaterList | null {
  if (!j || typeof j !== "object") return null;
  const o = j as { now?: unknown; items?: unknown }, now = num(o.now);
  if (now === null || !Array.isArray(o.items) || o.items.length > LATER_LIST_MAX) return null;
  const items: LaterItem[] = [];
  for (const x of o.items) {
    if (!x || typeof x !== "object") return null;
    const r = x as Record<string, unknown>, ap = num(r.apply_at), cr = num(r.created_at), at = num(r.at);
    if (typeof r.id !== "string" || typeof r.key !== "string" || typeof r.from !== "string" || typeof r.to !== "string" || typeof r.reason !== "string" || ap === null || cr === null || at === null || typeof r.state !== "string" || !STATES.includes(r.state)) return null;
    if (r.safety_s !== null && typeof r.safety_s !== "number") return null;
    if (r.rollback_due !== null && r.rollback_due !== undefined && num(r.rollback_due) === null) return null;
    items.push({ id: r.id, key: r.key, from: r.from, to: r.to, applyAt: ap, safetyS: r.safety_s as number | null, reason: r.reason, createdAt: cr, state: r.state as LaterState, dueAt: r.rollback_due ? num(r.rollback_due) : null, at });
  }
  return { items, skew: now - deviceNow };
}
/** Open = still waiting or still inside its safety timer. */
export const isOpen = (it: LaterItem): boolean => it.state === "scheduled" || ((it.state === "applied" || it.state === "extended") && it.dueAt !== null);
export const canKeep = (it: LaterItem): boolean => (it.state === "applied" || it.state === "extended") && it.dueAt !== null;
export const canExtend = canKeep;
export const canCancel = isOpen;
export const cancelWord = (it: LaterItem): string => it.state === "scheduled" ? "Cancel" : "Put it back now";
export const openCount = (l: LaterList): number => l.items.filter(isOpen).length;
export const STATE_WORD: Readonly<Record<LaterState, string>> = { scheduled: "Waiting", applied: "Applied", extended: "Applied, timer extended", kept: "Kept", rolled_back: "Returned", cancelled: "Cancelled", skipped_changed: "Skipped, the setting changed meanwhile" };
export const stateWord = (it: LaterItem): string => (it.state === "applied" || it.state === "extended") && it.dueAt === null ? "Applied" : STATE_WORD[it.state];
export type Tone = "wait" | "live" | "done" | "stop";
export const toneOf = (it: LaterItem): Tone => it.state === "scheduled" ? "wait" : isOpen(it) ? "live" : it.state === "kept" || it.state === "applied" || it.state === "extended" ? "done" : "stop";
/** The countdown to a server instant, read on the SERVER clock (the skew the list answer measured), never on the device clock alone. */
export function leftWords(targetMs: number, deviceNow: number, skew: number): string {
  const s = Math.floor((targetMs - (deviceNow + skew)) / 1000);
  if (s <= 0) return "due now";
  if (s < 60) return `${s} s`;
  if (s < 3600) return `${Math.floor(s / 60)} min ${s % 60} s`;
  if (s < 86400) return `${Math.floor(s / 3600)} h ${Math.floor((s % 3600) / 60)} min`;
  return `${Math.floor(s / 86400)} d ${Math.floor((s % 86400) / 3600)} h`;
}
/** One line for the list: what changes, from what to what. */
export const changeLine = (it: LaterItem): string => { const r = rowOf(it.key); return r ? `${r.title}: ${valueWord(r, it.from)} to ${valueWord(r, it.to)}` : it.key; };
export const safetyWord = (s: number | null): string => SAFETY.find((x) => x[0] === s)?.[1] ?? "Keep it (no return)";
export const countWord = (l: LaterList): string => { const w = l.items.filter((i) => i.state === "scheduled").length, t = l.items.filter(canKeep).length; if (w + t === 0) return "No change is waiting"; return [w > 0 ? `${w} waiting for its time` : "", t > 0 ? `${t} on a safety timer` : ""].filter(Boolean).join(" · "); };
/** The time line of one item, on the server clock: waiting = when and in how long; on a timer = when it landed and when it returns; finished = how it ended. */
export function whenLine(it: LaterItem, deviceNow: number, skew: number, at: (ms: number) => string = (ms) => new Date(ms).toLocaleString()): string {
  if (it.state === "scheduled") return `Changes at ${at(it.applyAt)} · in ${leftWords(it.applyAt, deviceNow, skew)}`;
  if (canKeep(it) && it.dueAt !== null) return `Applied at ${at(it.at)} · returns in ${leftWords(it.dueAt, deviceNow, skew)} unless you keep it`;
  return `${stateWord(it)} at ${at(it.at)} · planned for ${at(it.applyAt)}`;
}

/** ---- the server copy (AL-1): which rows the browser writes, and what a pulled event does -------------------------------------------------------------------------------------------------------------- */
export const snapshotRows = (): Record<string, string> => { const o: Record<string, string> = {}; for (const r of ROWS) o[r.key] = readRow(r.key); return o; };
/** The rows whose value is different now from the last snapshot: only these are written to the server copy. */
export const diffRows = (prev: Record<string, string>, next: Record<string, string>): [string, string][] => Object.keys(next).filter((k) => prev[k] !== next[k]).map((k) => [k, next[k]] as [string, string]);
export type PullEvent = { id: number; key: string; event: "applied" | "rolled_back"; value: string };
export type Pulled = { events: PullEvent[]; lastId: number };
/** The pull answer read strictly; only applied and rolled_back events with a value this browser knows are kept. */
export function parsePull(j: unknown): Pulled | null {
  if (!j || typeof j !== "object") return null;
  const o = j as { events?: unknown; last_id?: unknown };
  if (!Array.isArray(o.events) || o.events.length > 100 || typeof o.last_id !== "number" || !Number.isInteger(o.last_id) || o.last_id < 0) return null;
  const events: PullEvent[] = [];
  for (const e of o.events) {
    if (!e || typeof e !== "object") return null;
    const x = e as Record<string, unknown>, r = typeof x.key === "string" ? rowOf(x.key) : undefined;
    if (typeof x.id !== "number" || !r || (x.event !== "applied" && x.event !== "rolled_back") || typeof x.value !== "string") return null;
    if (clean(r, x.value) !== x.value) continue;
    events.push({ id: x.id, key: x.key as string, event: x.event, value: x.value });
  }
  return { events, lastId: o.last_id };
}
