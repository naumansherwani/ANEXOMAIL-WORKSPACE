// HUB HEADER (D5c part 2, U1-U7; his 7 Dec 2026 word: demo HEADER-DEMO-07DEC.html approved, CODES LIKHO). Pure logic, no network, no browser except the per-device settings.
// Rule 52 TWENTIETH ENTRY: search is the leftmost tool, then help, then notifications, then the account button (Carbon UI shell header);
// SAP command palette: no prefix = search, "/" = screens, ">" = actions, recent first, keyboard hints; WCAG 2.2 3.2.6 Consistent Help: help sits in the same place on every page.
// Own-settings law: theme and language are per device (localStorage) and apart from every other setting. Copy, never import from the founder side.
import type { BadgeView } from "./desk_bridge_screen_pure";

export const PRODUCT = "Anexomail Command Center OS";

/** U6: the browser tab names the screen, then the product. */
export const tabTitle = (label: string): string => (label.trim() ? `${label.trim()} · ${PRODUCT}` : PRODUCT);

/** U5: breadcrumbs. Dashboard is always the first link; the current screen is plain text (aria-current). */
export type Crumb = { label: string; to: string | null };
export function crumbs(label: string): Crumb[] {
  const l = label.trim();
  return l && l.toLowerCase() !== "dashboard" ? [{ label: "Dashboard", to: "/dashboard" }, { label: l, to: null }] : [{ label: "Dashboard", to: null }];
}

/** U2: palette query with SAP prefix modes. */
export type Mode = "all" | "screens" | "actions";
export function parseQuery(q: string): { mode: Mode; text: string } {
  const t = q.replace(/^\s+/, "");
  if (t.startsWith("/")) return { mode: "screens", text: t.slice(1).trim() };
  if (t.startsWith(">")) return { mode: "actions", text: t.slice(1).trim() };
  return { mode: "all", text: t.trim() };
}

export type PItem = { id: string; label: string; keys: string; group: "Recent" | "Screens" | "Actions" };
/** Actions that are safe to run from the palette: they only open a page or a panel, nothing is changed or sent. */
export const ACTIONS: readonly { id: string; label: string; keys: string }[] = [
  { id: "act:settings", label: "Open Settings", keys: "" },
  { id: "act:keys", label: "Show keyboard shortcuts", keys: "Ctrl+/" },
  { id: "act:help", label: "Open Help", keys: "" },
  { id: "act:signout", label: "Sign out", keys: "" },
];
const has = (label: string, t: string) => label.toLowerCase().includes(t.toLowerCase());
/** Names that start with the text first, then names that contain it; empty text keeps the given order. */
const rank = <T extends { label: string }>(xs: T[], t: string): T[] => {
  if (!t) return xs; const l = t.toLowerCase();
  return [...xs.filter((x) => x.label.toLowerCase().startsWith(l)), ...xs.filter((x) => !x.label.toLowerCase().startsWith(l) && has(x.label, t))];
};
export function paletteItems(screens: { id: string; label: string; keys: string }[], recent: string[], q: string): PItem[] {
  const { mode, text } = parseQuery(q), out: PItem[] = [];
  const sc: PItem[] = screens.map((s) => ({ ...s, group: "Screens" as const })), ac: PItem[] = ACTIONS.map((a) => ({ ...a, group: "Actions" as const }));
  if (mode === "all" && !text) {
    const rec = recent.map((id) => sc.find((s) => s.id === id)).filter((x): x is PItem => !!x).map((s) => ({ ...s, group: "Recent" as const }));
    out.push(...rec, ...sc.filter((s) => !recent.includes(s.id)), ...ac);
  } else {
    if (mode !== "actions") out.push(...rank(sc, text));
    if (mode !== "screens") out.push(...rank(ac, text));
  }
  return out;
}
export const MAX_RECENT = 5;
export const addRecent = (list: string[], id: string): string[] => [id, ...list.filter((x) => x !== id)].slice(0, MAX_RECENT);
const RK = "hub.palette.recent";
export const readRecent = (): string[] => { try { const v = JSON.parse(window.localStorage.getItem(RK) || "[]"); return Array.isArray(v) ? v.filter((x) => typeof x === "string").slice(0, MAX_RECENT) : []; } catch { return []; } };
export const writeRecent = (l: string[]): void => { try { window.localStorage.setItem(RK, JSON.stringify(l.slice(0, MAX_RECENT))); } catch { /* per-viewer convenience only */ } };

/** U3: the bell shows only what the Hub really knows (open and late escalations from the signed badge answer). Nothing is invented. */
/** Each row carries its own screen (to) and says in plain words where a click lands (where): the click opens that exact place, never a general page. */
export type BellRow = { text: string; to: string; where: string; tone: "bad" | "plain" };
export function bellModel(b: BadgeView | null): { count: number; rows: BellRow[]; aria: string } {
  const rows: BellRow[] = [];
  if (b && b.breached > 0) rows.push({ text: `${b.breached} escalation${b.breached === 1 ? " is" : "s are"} past the answer time`, to: "/dashboard/bridge", where: "Opens Bridge, the escalations past their answer time", tone: "bad" });
  if (b && b.open > b.breached) rows.push({ text: `${b.open - b.breached} open escalation${b.open - b.breached === 1 ? "" : "s"} waiting`, to: "/dashboard/bridge", where: "Opens Bridge, the open escalations", tone: "plain" });
  const count = b ? b.open : 0;
  return { count, rows, aria: count ? `Notifications, ${count} need attention` : "Notifications, none" };
}

/** U4: Help panel. Same place on every page (WCAG 3.2.6). */
export const HELP_ROWS: readonly { id: "how" | "new" | "keys"; label: string; note: string }[] = [
  { id: "how", label: "How this works", note: "What each screen is for, in plain words." },
  { id: "new", label: "What is new", note: "Release 1.0 · the header with search, help and notifications." },
  { id: "keys", label: "Keyboard shortcuts", note: "Every key on one sheet." },
];

/** U7: theme and language, per device. Dark is the cinematic default. Urdu sets the right-to-left layout; screen words stay English until they are translated. */
export type Theme = "dark" | "light";
export type Lang = "en" | "ur";
export const THEMES: readonly { value: Theme; label: string }[] = [{ value: "dark", label: "Dark" }, { value: "light", label: "Light" }];
export const LANGS: readonly { value: Lang; label: string }[] = [{ value: "en", label: "English" }, { value: "ur", label: "Urdu" }];
const TK = "hub.theme", LK = "hub.lang";
const get = (k: string): string | null => { try { return window.localStorage.getItem(k); } catch { return null; } };
const put = (k: string, v: string | null): void => { try { if (v === null) window.localStorage.removeItem(k); else window.localStorage.setItem(k, v); } catch { /* private window: applies now, does not persist */ } };
export const readTheme = (): Theme => (get(TK) === "light" ? "light" : "dark");
export const readLang = (): Lang => (get(LK) === "ur" ? "ur" : "en");
export const dirOf = (l: Lang): "ltr" | "rtl" => (l === "ur" ? "rtl" : "ltr");
export const applyHeader = (): void => { try { const h = document.documentElement; h.setAttribute("data-hub-theme", readTheme()); h.setAttribute("lang", readLang()); h.setAttribute("dir", dirOf(readLang())); } catch { /* no document */ } };
const tell = () => { applyHeader(); try { window.dispatchEvent(new Event("hub-account-change")); } catch { /* ignore */ } };
export const setTheme = (v: Theme): void => { put(TK, v === "light" ? "light" : null); tell(); };
export const setLang = (v: Lang): void => { put(LK, v === "ur" ? "ur" : null); tell(); };
applyHeader();

/** Header CSS. Hub colours only; the light theme changes the shell tokens (ink, mute, glass, line, ground). */
export const HEADER_CSS = `
.dsk-bar{gap:8px}
.dsk-find{flex:1 1 360px;min-width:min(420px,38vw);max-width:460px;margin-left:auto;margin-right:auto;display:flex;align-items:center;gap:10px;min-height:44px;padding:0 8px 0 12px;background:var(--glass);border:1px solid var(--line);color:var(--mute);border-radius:10px;font:400 13px Inter,system-ui,sans-serif;text-align:left;cursor:pointer}
.dsk-find:hover{background:rgba(255,255,255,.07);border-color:rgba(160,200,255,.35)}.dsk-find:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px}
.dsk-find svg{width:16px;height:16px;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;flex:none}
.dsk-find .ft{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.dsk-find kbd{margin-left:auto;flex:none;font:600 10px Inter,system-ui,sans-serif;border:1px solid var(--line);border-radius:6px;padding:2px 6px;color:var(--mute);background:rgba(255,255,255,.08)}
@media (pointer:coarse){.dsk-find kbd{display:none}}
@media (max-width:640px){.dsk-find{min-width:0;flex:0 0 44px;width:44px;padding:0;justify-content:center;border-radius:50%;margin-right:0}.dsk-find .ft,.dsk-find kbd{display:none}}
.dsk-tool{position:relative;display:inline-grid;place-items:center;width:44px;height:44px;border:1px solid var(--line);border-radius:50%;background:var(--glass);color:var(--ink);cursor:pointer;font:inherit}
.dsk-tool:hover{border-color:rgba(160,200,255,.4)}.dsk-tool:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px}
.dsk-tool svg{width:20px;height:20px;fill:none;stroke:currentColor;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round}
.dsk-tool b{position:absolute;top:-3px;right:-3px;min-width:18px;height:18px;padding:0 5px;border-radius:9px;background:rgba(143,184,255,.95);color:#0b1030;font-size:11px;line-height:18px;text-align:center}
.dsk-tool b[data-t=bad]{background:#ffb27a}
.dsk-pop{position:absolute;z-index:30;top:52px;right:0;width:min(320px,calc(100vw - 32px));padding:12px;border:1px solid var(--line);border-radius:18px;background:rgba(10,18,38,.96);backdrop-filter:blur(18px);box-shadow:0 18px 40px rgba(2,8,22,.55)}
.dsk-pop h4{margin:2px 4px 8px;font-size:11px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dsk-pop button,.dsk-pop a{display:flex;flex-direction:column;align-items:flex-start;justify-content:center;width:100%;min-height:44px;padding:6px 10px;border:0;border-radius:12px;background:transparent;color:var(--ink);font:inherit;font-size:14px;text-align:start;text-decoration:none;cursor:pointer}
.dsk-pop button:hover,.dsk-pop a:hover{background:rgba(255,255,255,.06)}.dsk-pop small{color:var(--mute);font-size:12px}
.dsk-pop p{margin:6px 10px;color:var(--mute);font-size:13px}
.dsk-help{margin:2px 0 4px 10px;padding-left:8px;border-left:1px solid var(--line)}.dsk-help p{margin:6px 8px;color:var(--mute);font-size:13px}.dsk-menu .dsk-help button{display:flex;flex-direction:column;align-items:flex-start;justify-content:center;padding:6px 10px}
.dsk-crumbs{margin:10px 0 10px;font-size:13px;color:var(--mute)}
.dsk-crumbs ol{display:flex;flex-wrap:wrap;gap:6px;list-style:none;margin:0;padding:0}.dsk-crumbs li+li::before{content:"›";margin-inline-end:6px;opacity:.7}
.dsk-crumbs a{display:inline-flex;align-items:center;min-height:24px;color:var(--mute);text-decoration:none}.dsk-crumbs a:hover{color:var(--ink);text-decoration:underline}
@media (pointer:coarse),(max-width:820px){.dsk-crumbs a{min-height:44px}}
.dsk-crumbs [aria-current=page]{color:var(--ink);font-weight:600}
.dsk-menu .dsk-mrow{display:flex;align-items:center;justify-content:space-between;gap:10px}.dsk-menu .dsk-mrow span{color:var(--mute);font-size:13px}
.dkb-g{list-style:none;margin:6px 12px 2px;font-size:11px;letter-spacing:.14em;text-transform:uppercase;color:#8FB8FF}
@media (max-width:640px){.dsk-bar{flex-wrap:wrap}.dsk-top{flex-wrap:wrap;gap:10px}.dsk-clock{white-space:normal;text-align:left;flex:1 1 100%}.dsk-clock small{letter-spacing:.1em}}
html[data-hub-theme="light"] .dsk{--ink:#10213f;--mute:#4a5f86;--glass:rgba(255,255,255,.78);--line:rgba(30,53,87,.2);background:linear-gradient(180deg,#eef3fb,#dfe8f6);color:var(--ink)}
html[data-hub-theme="light"] .dsk::before,html[data-hub-theme="light"] .dsk::after,html[data-hub-theme="light"] .dsk-glow{display:none}
html[data-hub-theme="light"] .dsk-rail{background:rgba(255,255,255,.86)}
html[data-hub-theme="light"] .dsk-pop,html[data-hub-theme="light"] .dsk-menu{background:rgba(255,255,255,.97);box-shadow:0 18px 40px rgba(30,53,87,.25)}
html[data-hub-theme="light"] .dsk-nav[aria-current=page]{color:#10213f;background:rgba(44,76,121,.14)}
html[data-hub-theme="light"] .dsk-clock{color:#10213f}
html[dir=rtl] .dsk-menu button,html[dir=rtl] .dsk-pop button{text-align:right}
`;
