// HUB Settings pages (his 7 Dec 2026 word: every founder Settings page comes to the Hub except AI, moulded to the Hub; copy, never import).
// Rows are stored PER DEVICE (localStorage, like the other Hub switches), apart from Animations and every other motion setting. No SQL, no Rust, no data path: Rule 52 hybrid untouched.
// Every change is written to a small local history (Time machine) with its old value, so one click puts it back. The distance from the safe defaults (Drift) is counted from the same rows.
export type PageId = "personal" | "workspace" | "appearance" | "notifications" | "privacy" | "history" | "drift" | "about";
export type Kind = "text" | "choice" | "toggle";
export type Row = { key: string; page: PageId; kind: Kind; title: string; text: string; def: string; options?: readonly (readonly [string, string])[]; max?: number; later?: string; look?: boolean };
export const PAGES: readonly { id: PageId; title: string; note: string }[] = [
  { id: "personal", title: "Personal", note: "Name, sign-in address and time zone" },
  { id: "workspace", title: "Workspace", note: "Retention and external-recipient rules" },
  { id: "appearance", title: "Appearance", note: "Look, motion, text and density" },
  { id: "notifications", title: "Notifications", note: "Who may interrupt you, and when" },
  { id: "privacy", title: "Privacy", note: "Tracking, receipts, keys and session" },
  { id: "history", title: "Time machine", note: "Every change, one click to undo" },
  { id: "drift", title: "Drift and schedule", note: "How far you are from the safe defaults" },
  { id: "about", title: "About", note: "Version of this software" },
];
const MAIL = "Works when the Mailboxes screens are built.";
const UNDO: readonly (readonly [string, string])[] = [["0", "Off"], ["10", "10 s"], ["30", "30 s"], ["60", "60 s"]];
const KEEP: readonly (readonly [string, string])[] = [["0", "Forever"], ["90", "90 days"], ["365", "1 year"], ["1825", "5 years"]];
const TEXT: readonly (readonly [string, string])[] = [["100", "Default"], ["110", "110%"], ["125", "125%"], ["150", "150%"]];
export const ROWS: readonly Row[] = [
  { key: "personal.display_name", page: "personal", kind: "text", title: "Display name", text: "The name shown on the account button and next to your actions in the record. Empty puts it back to your account name.", def: "", max: 60 },
  { key: "personal.home_city", page: "personal", kind: "text", title: "Home city", text: "The clock, the greeting and every time on the screens follow this city. Empty follows this device.", def: "", max: 60 },
  { key: "personal.undo_send", page: "personal", kind: "choice", title: "Undo send window", text: "How long a sent mail is held before it really leaves.", def: "30", options: UNDO, later: MAIL },
  { key: "personal.send_check", page: "personal", kind: "toggle", title: "Send confidence check", text: "Warn before sending when the tone, recipients or attachments look wrong.", def: "1", later: MAIL },
  { key: "workspace.retention", page: "workspace", kind: "choice", title: "Retention window", text: "How long mail is kept before permanent deletion. Nothing is deleted whatever you pick until Mailboxes exist.", def: "0", options: KEEP, later: MAIL },
  { key: "workspace.flag_external", page: "workspace", kind: "toggle", title: "Flag external recipients", text: "Show a clear warning when a thread leaves the company.", def: "1", later: MAIL },
  { key: "appearance.text", page: "appearance", kind: "choice", title: "Text size", text: "Makes all text bigger or smaller. Applies at once.", def: "100", options: TEXT },
  { key: "appearance.density", page: "appearance", kind: "choice", title: "Density", text: "How tight the lists pack information.", def: "comfortable", options: [["comfortable", "Comfortable"], ["compact", "Compact"]] },
  { key: "appearance.effects", page: "appearance", kind: "toggle", title: "Graphics and visual effects", text: "Glows, aurora and floating cards. Turn off for a flat, fast, battery-friendly look.", def: "1" },
  { key: "appearance.reduce", page: "appearance", kind: "toggle", title: "Reduce motion", text: "Drop every non-essential animation on this device.", def: "0" },
  { key: "appearance.anim", page: "appearance", kind: "choice", title: "Card animation speed", text: "How fast the Dashboard cards slide in: Slow, Medium, Fast, Max or None (still). The account button light, the Escalations list light and the speed number keep their own switches.", def: "max", options: [["slow", "Slow"], ["medium", "Medium"], ["fast", "Fast"], ["max", "Max"], ["none", "None"]] },
  { key: "appearance.sidelight", page: "appearance", kind: "toggle", title: "Sidebar light", text: "The light that travels along the sidebar edge, changing colour as it goes, and the soft shimmer when the pointer is on a row. Off keeps both still. Apart from every other animation setting.", def: "1" },
  { key: "appearance.ambient", page: "appearance", kind: "choice", title: "Ambient looks", text: "How strong the glow behind the Hub is: Aurora (as now), Calm (softer) or None (flat dark). This device only.", def: "aurora", options: [["aurora", "Aurora"], ["calm", "Calm"], ["none", "None"]] },
  { key: "appearance.setlight", page: "appearance", kind: "toggle", title: "Settings page light", text: "The light that runs along the top of each settings box, the colour line under the title and the turning ring. Off keeps them still. Apart from every other animation setting.", def: "1" },
  { key: "appearance.slim", page: "appearance", kind: "toggle", title: "Slim sidebar", text: "Shrinks the sidebar to icons so the pages get more room. Hover or keyboard focus still names every item.", def: "0" },
  { key: "appearance.listlight", page: "appearance", kind: "toggle", title: "Escalations list light", text: "A soft light travels along the top edge of the Escalations list. Off keeps it still. Apart from every other animation setting.", def: "1" },
  { key: "appearance.focus", page: "appearance", kind: "toggle", title: "High-contrast focus ring", text: "Makes the keyboard position unmistakable.", def: "0" },
  { key: "notifications.quiet", page: "notifications", kind: "toggle", title: "Quiet hours", text: "Silence the sound and the pop-ups outside working hours. The bell still counts.", def: "1" },
  { key: "notifications.urgent_only", page: "notifications", kind: "toggle", title: "Only urgent alerts interrupt", text: "Everything else waits on the bell.", def: "0" },
  { key: "notifications.sound", page: "notifications", kind: "toggle", title: "Alert sound", text: "A short tone when an urgent alert arrives.", def: "0" },
  { key: "privacy.trackers", page: "privacy", kind: "toggle", title: "Block tracking pixels", text: "Strip trackers from incoming mail before it renders.", def: "1", later: MAIL },
];
export const rowsOf = (p: PageId): readonly Row[] => ROWS.filter((r) => r.page === p);
const K = (key: string) => "hub.set." + key;
const LOG = "hub.set.log";
const get = (k: string): string | null => { try { return window.localStorage.getItem(k); } catch { return null; } };
const put = (k: string, v: string | null): void => { try { if (v === null) window.localStorage.removeItem(k); else window.localStorage.setItem(k, v); } catch { /* private window: applies now, does not persist */ } };
export const rowOf = (key: string): Row | undefined => ROWS.find((r) => r.key === key);
/** A stored value is trusted only if the row knows it; anything else reads as the default. */
export const clean = (r: Row, v: string | null): string => {
  if (v === null) return r.def;
  if (r.kind === "toggle") return v === "1" || v === "0" ? v : r.def;
  if (r.kind === "choice") return r.options?.some((o) => o[0] === v) ? v : r.def;
  return v.replace(/[\u0000-\u001f]/g, "").slice(0, r.max ?? 60);
};
export const readRow = (key: string): string => { const r = rowOf(key); return r ? clean(r, get(K(key))) : ""; };
export type Change = { key: string; from: string; to: string; at: number };
export const readLog = (): Change[] => { try { const a = JSON.parse(get(LOG) ?? "[]"); return Array.isArray(a) ? a.filter((c) => c && typeof c.key === "string" && rowOf(c.key) && typeof c.at === "number").slice(0, 30).map((c) => ({ key: c.key, from: String(c.from), to: String(c.to), at: c.at })) : []; } catch { return []; } };
const tell = () => { applySettings(); try { window.dispatchEvent(new Event("hub-settings-change")); } catch { /* ignore */ } };
export const setRow = (key: string, value: string, now: number = Date.now(), log = true): void => {
  const r = rowOf(key); if (!r) return;
  const from = readRow(key), to = clean(r, value);
  if (from === to) return;
  put(K(key), to === r.def ? null : to);
  if (log) put(LOG, JSON.stringify([{ key, from, to, at: now }, ...readLog()].slice(0, 30)));
  tell();
};
/** One click puts a change back: it writes the old value and removes that line from the history. */
export const undoChange = (i: number): void => {
  const L = readLog(), c = L[i]; if (!c) return;
  setRow(c.key, c.from, Date.now(), false);
  put(LOG, JSON.stringify(L.filter((_, j) => j !== i)));
  tell();
};
export const changedRows = (): Row[] => ROWS.filter((r) => readRow(r.key) !== r.def);
/** Drift = how many rows differ from the safe default, as a plain word and a share of all rows. */
export const drift = (): { changed: number; total: number; word: "Aligned" | "Looser" | "Risky" } => {
  const c = changedRows(), safe = c.filter((r) => ["notifications.quiet", "workspace.flag_external", "privacy.trackers", "personal.send_check"].includes(r.key)).length;
  return { changed: c.length, total: ROWS.length, word: safe >= 2 ? "Risky" : c.length > 0 ? "Looser" : "Aligned" };
};
/** HIS 8 Dec WORD (Settings design V3): one click puts one row, or every row of a page, back to its safe default; a search finds a row by its title or its text. */
export const isChanged = (r: Row): boolean => readRow(r.key) !== r.def;
export const resetRow = (key: string): void => { const r = rowOf(key); if (r) setRow(key, r.def); };
export const resetPage = (page: PageId): void => { rowsOf(page).forEach((r) => resetRow(r.key)); };
export const changedOn = (page: PageId): number => rowsOf(page).filter(isChanged).length;
export const searchRows = (q: string): Row[] => { const n = q.trim().toLowerCase(); return n.length < 2 ? [] : ROWS.filter((r) => (r.title + " " + r.text).toLowerCase().includes(n)); };
export const resetAll = (): void => { ROWS.forEach((r) => put(K(r.key), null)); put(LOG, null); tell(); };
export const valueWord = (r: Row, v: string): string => r.kind === "toggle" ? (v === "1" ? "On" : "Off") : r.kind === "choice" ? (r.options?.find((o) => o[0] === v)?.[1] ?? v) : (v === "" ? "Not set" : v);
export const applySettings = (): void => { try { const h = document.documentElement; h.setAttribute("data-hub-anim", readRow("appearance.anim")); h.setAttribute("data-hub-ambient", readRow("appearance.ambient")); h.setAttribute("data-hub-setlight", readRow("appearance.setlight") === "1" ? "on" : "off"); h.setAttribute("data-hub-sidelight", readRow("appearance.sidelight") === "1" ? "on" : "off"); h.setAttribute("data-hub-slim", readRow("appearance.slim") === "1" ? "on" : "off"); h.setAttribute("data-hub-text", readRow("appearance.text")); h.setAttribute("data-hub-density", readRow("appearance.density")); h.setAttribute("data-hub-fx", readRow("appearance.effects") === "1" ? "on" : "off"); h.setAttribute("data-hub-reduce", readRow("appearance.reduce") === "1" ? "on" : "off"); h.setAttribute("data-hub-focus", readRow("appearance.focus") === "1" ? "on" : "off"); h.setAttribute("data-hub-listlight", readRow("appearance.listlight") === "1" ? "on" : "off"); } catch { /* no document */ } };
export const SETTINGS_CSS = `
html[data-hub-ambient="calm"] .dsk::before,html[data-hub-ambient="calm"] .dsk-glow{opacity:.45}html[data-hub-ambient="none"] .dsk::before,html[data-hub-ambient="none"] .dsk-glow{display:none}
html[data-hub-anim="slow"] .dsk-card{animation-duration:1.2s!important}html[data-hub-anim="medium"] .dsk-card{animation-duration:.8s!important}html[data-hub-anim="fast"] .dsk-card{animation-duration:.3s!important}html[data-hub-anim="none"] .dsk-card{animation:none!important}
@media (min-width:820px){html[data-hub-slim="on"] .dsk-rail{width:76px;padding:22px 6px}html[data-hub-slim="on"] .dsk-nav{min-width:44px}html[data-hub-slim="on"] .dsk-main{margin-left:76px}html[data-hub-slim="on"] .dsk-brand,html[data-hub-slim="on"] .dsk-grp,html[data-hub-slim="on"] .dsk-pin{display:none}html[data-hub-slim="on"] .dsk-nav{justify-content:center;padding:0;gap:0}html[data-hub-slim="on"] .dsk-nav>span{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap}}
html[data-hub-text="110"] .dsk{zoom:1.1}html[data-hub-text="125"] .dsk{zoom:1.25}html[data-hub-text="150"] .dsk{zoom:1.5}
html[data-hub-density="compact"] .dsk-card{padding:12px 14px}html[data-hub-density="compact"] .dst-row{padding:8px 0}
html[data-hub-fx="off"] .dsk::before,html[data-hub-fx="off"] .dsk::after,html[data-hub-fx="off"] .dsk-glow{display:none}html[data-hub-fx="off"] .dsk-card,html[data-hub-fx="off"] .dsk-rail,html[data-hub-fx="off"] .dsk-menu{backdrop-filter:none;-webkit-backdrop-filter:none}
html[data-hub-reduce="on"] .dsk *{animation:none!important;transition:none!important}
html[data-hub-focus="on"] .dsk :focus-visible{outline:3px solid #fff!important;outline-offset:3px}
`;
applySettings();
