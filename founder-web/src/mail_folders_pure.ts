// The clean founder mailbox (his 27 Dec 2026 word: "DEMO V1 IS APPROVED CODES LIKHO"), the pure part: folder order, choosing many mails, the words. No fetch, no DOM. Tested in mail_folders_pure.test.ts.
import type { Row } from "./mail_pure";

export type FolderKey = "inbox" | "starred" | "snoozed" | "sent" | "drafts" | "important" | "scheduled" | "all" | "spam" | "trash" | "reports" | "quarantine" | "vault";
export type Folder = { key: FolderKey; label: string; tint: string; gated?: boolean };
/** His order: Inbox to Trash, Reports last. Quarantine and Vault stand apart under Protected. The tints are the founder's own colours from the approved page. */
export const MAIN: Folder[] = [
  { key: "inbox", label: "Inbox", tint: "#5aa9f0" }, { key: "starred", label: "Starred", tint: "#e9b44c" }, { key: "snoozed", label: "Snoozed", tint: "#b08cf0" },
  { key: "sent", label: "Sent", tint: "#4fc3d9" }, { key: "drafts", label: "Drafts", tint: "#8fa3c7" }, { key: "important", label: "Important", tint: "#f0a35a" },
  { key: "scheduled", label: "Scheduled", tint: "#7c9cf5" }, { key: "all", label: "All Mail", tint: "#6fb6e8" }, { key: "spam", label: "Spam", tint: "#ef6a58" },
  { key: "trash", label: "Trash", tint: "#98a1b1" }, { key: "reports", label: "Reports", tint: "#6d5bd0" },
];
export const PROTECTED: Folder[] = [{ key: "quarantine", label: "Quarantine", tint: "#3ccf91", gated: true }, { key: "vault", label: "Vault", tint: "#c2a46b", gated: true }];
export const ALL_FOLDERS: Folder[] = [...MAIN, ...PROTECTED];
/** Any name a link, a shortcut or the bridge may still use, as a folder of today. Unknown = Inbox. */
export function folderOf(k: string | null | undefined): FolderKey {
  if (k === "outbox") return "scheduled"; if (k === "archive") return "all";
  return ALL_FOLDERS.find((f) => f.key === k)?.key ?? "inbox";
}
export const nameOf = (k: string) => ALL_FOLDERS.find((f) => f.key === folderOf(k))!.label;
export const isProtected = (k: string) => PROTECTED.some((f) => f.key === k);
export function emptyWords(k: FolderKey): string { return k === "inbox" ? "Your Inbox is clear." : `${nameOf(k)} is empty.`; }
/** One quiet line under the header, only where it helps. It says only what really happens. */
export function folderNote(k: FolderKey): string {
  return k === "reports" ? "Automatic reports arrive here, not in your Inbox." : k === "trash" ? "Mail stays in Trash until you delete it forever." : "";
}

export type Kind = "all" | "none" | "read" | "unread" | "starred" | "unstarred";
export const KINDS: { key: Kind; label: string }[] = [{ key: "all", label: "All" }, { key: "none", label: "None" }, { key: "read", label: "Read" }, { key: "unread", label: "Unread" }, { key: "starred", label: "Starred" }, { key: "unstarred", label: "Unstarred" }];
/** The Select menu: exactly the mails of that kind on the page, nothing kept from before. */
export function selectKind(rows: Row[], kind: Kind): Set<string> {
  const keep = (r: Row) => kind === "all" || (kind === "read" && r.read) || (kind === "unread" && !r.read) || (kind === "starred" && r.starred) || (kind === "unstarred" && !r.starred);
  return new Set(kind === "none" ? [] : rows.filter(keep).map((r) => r.id));
}
/** The box in the header: empty, filled, or half (some). */
export function boxState(rows: Row[], sel: Set<string>): "false" | "true" | "mixed" { const n = rows.filter((r) => sel.has(r.id)).length; return n === 0 ? "false" : n === rows.length ? "true" : "mixed"; }
/** One click toggles one mail; Shift+click takes the whole range from the last clicked one. */
export function toggle(rows: Row[], sel: Set<string>, id: string, anchor: string | null, shift: boolean): Set<string> {
  const next = new Set(sel), a = rows.findIndex((r) => r.id === anchor), b = rows.findIndex((r) => r.id === id);
  if (b < 0) return next;
  if (shift && a >= 0) { const on = !sel.has(id); for (let i = Math.min(a, b); i <= Math.max(a, b); i++) if (on) next.add(rows[i].id); else next.delete(rows[i].id); return next; }
  if (next.has(id)) next.delete(id); else next.add(id);
  return next;
}
/** After a refresh only mails that are still on the page stay chosen. */
export const stillThere = (rows: Row[], sel: Set<string>): Set<string> => { const have = new Set(rows.map((r) => r.id)); const n = [...sel].filter((x) => have.has(x)); return n.length === sel.size ? sel : new Set(n); };

export type Op = "delete" | "read" | "unread" | "star" | "unstar" | "important" | "unimportant" | "move" | "spam";
export type To = "inbox" | "archive" | "reports" | "vault";
/** Star and Important are switches: when every chosen mail already has the mark, the button takes it away. */
export function flip(op: "star" | "important", rows: Row[], sel: Set<string>): Op {
  const mine = rows.filter((r) => sel.has(r.id)), has = (r: Row) => (op === "star" ? r.starred : !!r.important);
  return mine.length > 0 && mine.every(has) ? (op === "star" ? "unstar" : "unimportant") : op;
}
export function moveTargets(view: FolderKey): { to: To; label: string }[] {
  const all: { to: To; label: string; here: FolderKey }[] = [{ to: "inbox", label: "Inbox", here: "inbox" }, { to: "archive", label: "All Mail", here: "all" }, { to: "reports", label: "Reports", here: "reports" }, { to: "vault", label: "Vault", here: "vault" }];
  return all.filter((x) => x.here !== view).map(({ to, label }) => ({ to, label }));
}
/** What the bar may offer: a protected mail opens one at a time with the key, so in a crowd it can only be read, starred or deleted; Trash has its own Delete forever. */
export function allowed(view: FolderKey): { delete: boolean; move: boolean; spam: boolean } {
  return { delete: view !== "trash", move: !isProtected(view) && !["sent", "drafts", "scheduled"].includes(view), spam: !isProtected(view) && !["sent", "drafts", "scheduled", "spam"].includes(view) };
}
const s = (n: number) => `${n.toLocaleString("en-GB")} mail${n === 1 ? "" : "s"}`;
export function doneWords(op: Op, n: number, to?: To): string {
  const w = { delete: "moved to Trash", read: "marked as read", unread: "marked as unread", star: "starred", unstar: "no longer starred", important: "marked important", unimportant: "no longer important", spam: "moved to Spam",
    move: `moved to ${to === "inbox" ? "Inbox" : to === "reports" ? "Reports" : to === "vault" ? "Vault" : "All Mail"}` }[op];
  return `${s(n)} ${w}.`;
}
export const backWords = (n: number, kept: number): string => (kept > 0 ? `${s(n)} put back. ${s(kept)} stayed where you left ${kept === 1 ? "it" : "them"}.` : `${s(n)} put back.`);
/** The line that offers the whole folder, once every mail of the page is chosen and the folder holds more. */
export function wholeFolder(view: FolderKey, pageAll: boolean, page: number, total: number, whole: boolean): { text: string; button: string } | null {
  if (whole) return { text: `All ${s(total)} in ${nameOf(view)} are selected.`, button: "Clear selection" };
  return pageAll && total > page ? { text: `All ${s(page)} on this page are selected.`, button: `Select all ${s(total)} in ${nameOf(view)}` } : null;
}
/** An unsent mail cannot be brought back once it is discarded, so only those are asked about. */
export const unsent = (rows: Row[], sel: Set<string>): number => rows.filter((r) => sel.has(r.id) && r.direction === "out" && (r.folder === "outbox" || r.folder === "drafts")).length;
/** The instant "select all" reaches to: the newest mail he is looking at. A mail that lands a second later is never swept along. */
export const uptoOf = (rows: Row[]): string | null => (rows.length ? new Date(Math.max(...rows.map((r) => r.received_ms)) + 1).toISOString() : null);

/** Snooze choices in his own clock: later today, tomorrow morning, Monday morning. A choice that is already past is not offered. */
export function snoozeChoices(now = new Date()): { label: string; at: number }[] {
  const at = (add: number, h: number) => new Date(now.getFullYear(), now.getMonth(), now.getDate() + add, h, 0, 0, 0).getTime();
  const out: { label: string; at: number }[] = [];
  if (now.getHours() < 18) out.push({ label: "This evening, 8 PM", at: at(0, 20) });
  out.push({ label: "Tomorrow, 8 AM", at: at(1, 8) });
  const toMon = (8 - now.getDay()) % 7 || 7;
  if (toMon > 1) out.push({ label: "Monday, 8 AM", at: at(toMon, 8) });
  return out;
}
/** The buttons under a mail about its sender. */
export function senderChoices(r: Row): { rule: "block" | "reports" | "none"; label: string }[] {
  if (r.direction !== "in" || r.gated) return [];
  if (r.rule === "block") return [{ rule: "none", label: "Unblock sender" }];
  const out: { rule: "block" | "reports" | "none"; label: string }[] = [];
  if (r.rule === "reports") out.push({ rule: "none", label: "Stop sending to Reports" }); else if (r.folder === "inbox") out.push({ rule: "reports", label: "Always send to Reports" });
  out.push({ rule: "block", label: "Block sender" });
  return out;
}
export function ruleWords(rule: string, who: string, moved: number): string {
  const m = moved > 0 ? ` ${s(moved)} moved.` : "";
  return rule === "block" ? `${who} is blocked. Their mail will not reach your Inbox.${m}` : rule === "reports" ? `Mail from ${who} now goes to Reports.${m}` : `The rule for ${who} is removed.`;
}
/** The server's own plain sentence, with a capital letter and a full stop. */
export function words(e: unknown, status: number): string { const t = typeof e === "string" && e.trim() ? e.trim() : `That did not work (${status}).`; const u = t[0].toUpperCase() + t.slice(1); return /[.!?)]$/.test(u) ? u : `${u}.`; }
