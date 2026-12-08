// RESOLUTION HUB, D5c PART 3f PP-25 TEAM PAGE (9 Dec 2026, his word: codes likho real). PURE rules of the Team screen: who is shown, in which order, under which filter, with which words. No DOM, no network.
// The people come ONLY from the signed staff board answer (desk_staff_pure.parseBoard): name, role, online, shift, sign-in age, stable id. That answer carries no e-mail, so the screen shows none for a colleague.
import { personWords, signedInWords, type StaffPerson } from "./desk_staff_pure";

export type TeamFilter = "all" | "online" | "shift" | "offline";
export type TeamView = "cards" | "list";
export type Presence = "on" | "gap" | "off";
export const TEAM_FILTERS: { id: TeamFilter; label: string }[] = [{ id: "all", label: "Everyone" }, { id: "online", label: "Online" }, { id: "shift", label: "On shift" }, { id: "offline", label: "Offline" }];
/** His 9 Dec 2026 word: the account of the Hub is shown as Command Head, never by another title. A staff member is an Executive (level law of 4 Dec). */
export const ROLE_WORDS: Record<StaffPerson["role"], string> = { owner: "Command Head", agent: "Executive" };
export const roleWord = (r: StaffPerson["role"]): string => ROLE_WORDS[r];
/** His 9 Dec 2026 04:04 word: when HIS OWN entry shows (the non-login principal that the bridge made in AD55, stored under the name Founder bridge) it ALWAYS reads Founder/Chairman, as name and as role; the Command Head account never reads Chairman. */
export const CHAIR_WORD = "Founder/Chairman";
const CHAIR_ROW = "Founder bridge";
export const isFounder = (p: StaffPerson): boolean => p.role === "agent" && p.name.trim().toLowerCase() === CHAIR_ROW.toLowerCase();
export const nameOf = (p: StaffPerson): string => (isFounder(p) ? CHAIR_WORD : p.name);
export const roleOf = (p: StaffPerson): string => (isFounder(p) ? CHAIR_WORD : roleWord(p.role));
export const presenceOf = (p: StaffPerson): Presence => (p.online ? "on" : p.on_shift ? "gap" : "off");
export const PRESENCE_WORDS: Record<Presence, string> = { on: "Online", gap: "On shift, not online", off: "Offline" };
/** The founder entry never signs in here, so online or offline would say nothing true about him; the word says how he reaches the team. */
export const CHAIR_STATUS = "Works through Executive Command";
export const statusOf = (p: StaffPerson): string => (isFounder(p) ? CHAIR_STATUS : PRESENCE_WORDS[presenceOf(p)]);
/** Presence is told by a shape AND a word, never by colour alone: filled = online, half = on shift but not online, hollow = offline. */
export function matchesFilter(p: StaffPerson, f: TeamFilter): boolean { return f === "all" ? true : f === "online" ? p.online : f === "shift" ? p.on_shift : !p.online; }
/** Search by the start of any word of the name or of the role word; case and extra spaces do not matter. An empty search matches everyone. */
export function matchesSearch(p: StaffPerson, q: string): boolean {
  const s = q.trim().toLowerCase().replace(/\s+/g, " "); if (!s) return true;
  const hay = `${nameOf(p)} ${roleOf(p)}`.toLowerCase();
  return hay.includes(s);
}
/** You first, then online, then on shift, then the rest; names break ties (stable). */
export function teamOrder(ps: StaffPerson[], meId: string | null): StaffPerson[] {
  const rank = (p: StaffPerson) => (meId && p.id === meId ? 0 : p.online ? 1 : p.on_shift ? 2 : 3);
  return ps.map((p, i) => ({ p, i })).sort((a, b) => rank(a.p) - rank(b.p) || nameOf(a.p).localeCompare(nameOf(b.p)) || a.i - b.i).map((x) => x.p);
}
export function teamList(ps: StaffPerson[], f: TeamFilter, q: string, meId: string | null): StaffPerson[] { return teamOrder(ps.filter((p) => matchesFilter(p, f) && matchesSearch(p, q)), meId); }
export function filterCounts(ps: StaffPerson[]): Record<TeamFilter, number> { return { all: ps.length, online: ps.filter((p) => p.online).length, shift: ps.filter((p) => p.on_shift).length, offline: ps.filter((p) => !p.online).length }; }
export function teamHeadline(ps: StaffPerson[]): string { const n = ps.length, on = ps.filter((p) => p.online).length; return n === 0 ? "No active staff account yet" : `${n} ${n === 1 ? "person" : "people"} · ${on} online`; }
export const isMe = (p: StaffPerson, meId: string | null): boolean => !!meId && !!p.id && p.id === meId;
/** The facts of the profile panel, in order; only what the signed answer really carries. The sign-in address is shown ONLY for the person himself (it comes from his own session, not from the list). */
export function profileFacts(p: StaffPerson, me: { id: string | null; email: string | null }): { k: string; v: string }[] {
  const out: { k: string; v: string }[] = [{ k: "Role", v: roleOf(p) }, { k: "Status", v: isFounder(p) ? CHAIR_STATUS : personWords(p) }];
  const s = signedInWords(p.signed_in_minutes); if (s) out.push({ k: "Last sign-in", v: s });
  out.push({ k: "Shift hours", v: p.scheduled ? (p.on_shift ? "On shift now" : "Outside shift hours now") : "No shift hours set" });
  if (isMe(p, me.id) && me.email) out.push({ k: "Email", v: me.email });
  return out;
}
export const TEAM_WORDS = {
  title: "Anexo Team", mine: "Change my photo", search: "Search by name or role", none: "No one matches", noneHelp: "Try another name, or choose Everyone.",
  seal: "Verified.", sealBody: "The name is signed with both keys (Ed25519 and ML-DSA-65) and checked in your browser before it is shown. A picture shows only after its own check; until then the initials show.",
  onlySelf: (name: string) => `You can see this picture, but only ${name} can change it.`, ownPicture: "You change your own picture from your account button, top right. Nobody else can change it.", copyEmail: "Copy email", copied: "Email copied", copyFailed: "Could not copy. Select the address and copy it.", slashHint: "Press / to search", you: "You", close: "Close", open: (name: string) => `Open ${name}`,
  notYours: "This is for people who manage staff.", notYoursBody: "The team list is shown only to people who may list staff.", unavailable: "The list could not be verified, so nobody is shown.",
} as const;
const VIEW_KEY = "hub.team.view";
export function readView(get: (k: string) => string | null): TeamView { try { return get(VIEW_KEY) === "list" ? "list" : "cards"; } catch { return "cards"; } }
export function writeView(set: (k: string, v: string) => void, v: TeamView): void { try { set(VIEW_KEY, v); } catch { /* a private window: the view simply is not remembered */ } }
/** The closed shape of the own-account answer this screen needs (id and address); anything else = unknown, the screen still works without the You mark. */
export function meOf(j: unknown): { id: string | null; email: string | null } {
  const o = j as Record<string, unknown> | null;
  const id = o && typeof o.id === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.test(o.id) ? o.id : null;
  const email = o && typeof o.email === "string" && o.email.length <= 254 && o.email.includes("@") ? o.email : null;
  return { id, email };
}

/** The 24 hour line is drawn only when at least two hours in a row carry a count; otherwise the screen says there is no history yet and draws nothing (no stray dash). */
export function hasHistory(spark: (number | null)[]): boolean { return spark.some((n, i) => n !== null && i > 0 && spark[i - 1] !== null); }
/** The slash key jumps to the search, but never while the person is typing in a field or has a panel open. */
export function slashWantsSearch(key: string, ctrl: boolean, meta: boolean, alt: boolean, tag: string, editable: boolean, panelOpen: boolean): boolean { return key === "/" && !ctrl && !meta && !alt && !editable && !panelOpen && !["INPUT", "TEXTAREA", "SELECT"].includes(tag.toUpperCase()); }
