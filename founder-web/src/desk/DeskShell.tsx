import { chipText, type StreamState } from "./desk_stream_pure";
import { DeskSpeedNum } from "./DeskSpeed";
import { SPEED_CSS, chipTip, speedView } from "./desk_speed_pure";
import { HAND_CSS } from "./desk_hand_pure";
import { DeskCommandBar } from "./DeskCommandBar";
import { DeskCardGrid, DeskSubPage } from "./DeskCards";
import type { Nav } from "./DeskNav";
import type { Snapshot } from "./desk_stream";
import { canSeeTech, systemsModel } from "./desk_systems_pure";
import { route, cardById } from "./desk_cards";
import type { Bar } from "./desk_bridge_pure";
import { DeskKeys, type KeyItem } from "./DeskKeys";
import { keyLabel } from "./desk_keys";
import { useEffect, useState, type MouseEvent as ReactMouseEvent, type ReactNode, type CSSProperties } from "react";
import { BrandMark } from "../signin/BrandMark";
import { MODULES } from "./modules/registry";
import { DeskTitle, TITLE_CSS } from "./DeskTitle";
import { DeskLevelLine } from "./DeskLevelLine";
import { LEVEL_CSS } from "./desk_level_pure";
import { DeskHeaderTools } from "./DeskHeaderTools";
import { HELP_ROWS, HEADER_CSS, addRecent, crumbs, readRecent, tabTitle, writeRecent } from "./desk_header_pure";

/** Admin Desk shell (R4-1, UI step 1, 22 Nov 2026): cinematic night-office look of the Desk login, calm work screen (ONE hero moment: the greeting).
 *  Pure presentation: every value comes in as a prop from a Desk-signed answer the kernel verified. No founder import, no raw fetch, no mock data.
 *  One build for 390 / 820 / 1200+: a left glass rail from 820 up, a bottom tab bar below it (CSS only, no JS size switch). Honours reduced motion and forced colours. */
export type ShellMe = { id?: string; email: string; name: string | null; role: string; expires_at: string };
type NavItem = { key: string; label: string; glyph: ReactNode; live: boolean; group: string };
const ico = (d: string) => <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d={d} /></svg>;
/** Groups follow his word (22 Nov 02:43): company mailboxes sit under ANEXOMAIL WORKSPACE, and the folder ADMIN DESK holds everything about the users' problems. */
const GLYPH: Record<string, string> = {
  inboxes: "M3 13l3-8h12l3 8v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1zM3 13h5l1 3h6l1-3h5", cases: "M4 5h16v11H8l-4 4zM8 9h8M8 12h5", movein: "M3 12h13M12 6l6 6-6 6M20 4v16",
  team: "M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM3 20a6 6 0 0 1 12 0M17 11a2.5 2.5 0 1 0 0-5M16 14.5A5 5 0 0 1 21 20", audit: "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6zM9 12l2 2 4-4",
  people: "M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0", analytics: "M4 20V10M10 20V4M16 20v-7M22 20H2", bridge: "M2 17h20M7 17V6M17 17V6M2 13c3 0 4-3 5-7M22 13c-3 0-4-3-5-7M7 6c2.5 6 7.5 6 10 0M12 12.2V17", alerts: "M12 4a6 6 0 0 0-6 6v4l-2 3h16l-2-3v-4a6 6 0 0 0-6-6zM10 20a2 2 0 0 0 4 0",
  policy: "M5 4h14v16H5zM9 9h6M9 13h6", settings: "M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM19 12a7 7 0 0 0-.1-1.2l2-1.5-2-3.4-2.3.9a7 7 0 0 0-2-1.2L14.3 3h-4l-.4 2.6a7 7 0 0 0-2 1.2l-2.3-.9-2 3.4 2 1.5A7 7 0 0 0 5 12c0 .4 0 .8.1 1.2l-2 1.5 2 3.4 2.3-.9a7 7 0 0 0 2 1.2l.4 2.6h4l.4-2.6a7 7 0 0 0 2-1.2l2.3.9 2-3.4-2-1.5c.1-.4.1-.8.1-1.2z", shifts: "M12 7v5l3 2M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z", sla: "M12 7v5l3 2M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z",
};
import { navFor, VAULT_GROUP, VAULT_KEY } from "./desk_cards";
import { VERSION_LINE, groupWord, zoneWord } from "./desk_plain_pure";
import { deskCall } from "./desk_kernel";
import { startSettingsSync } from "./desk_settings_sync";
import "./desk_account_pure";
import { SETTINGS_CSS } from "./desk_settings_pure";
import { SIDEBAR_CSS } from "./desk_sidebar_pure";
import { hubTileStyle } from "./desk_tile_colors";
import { badgeText, parseBadge, type BadgeView } from "./desk_bridge_screen_pure";
import { DeskAvatar, PHOTO_AV_CSS } from "./DeskAvatar";
import { DeskPhotoDialog, openPhotoDialog } from "./DeskPhoto";
import { forgetPhotos, refreshPhotos } from "./desk_photo_store";
const DEFAULT_GLYPH = "M12 8v8M8 12h8M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z";
/** The rail is built from the module registry (modules/registry.ts): one list, never a second copy here. Groups follow his word (22 Nov 02:49): cases sit under ANEXOMAIL WORKSPACE, user problems and Managed Move-In under ADMIN DESK. */
const NAV: NavItem[] = [
  { key: "dashboard", group: "", label: "Dashboard", glyph: ico("M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"), live: true },
  // his 7 Dec 2026 word: Settings is NOT a sidebar item; it lives only in the account menu (the page itself stays, route settings).
  ...MODULES.filter((m) => m.key !== "settings").map((m): NavItem => ({ key: m.key, group: m.group, label: m.label, glyph: ico(GLYPH[m.key] ?? DEFAULT_GLYPH), live: m.status === "live" })),
  // his 1 Dec 2026 14:43 word: the Security health (all of it, as built) MOVES into ONE folder at the END of the rail named SECURITY VAULT. Nothing is rebuilt: the same page, the same /dashboard/security route, the same code.
  // (the lock, so that only he opens it, is the NEXT step he gives; this step is the move only)
  { key: VAULT_KEY, group: VAULT_GROUP, label: "Security Vault", glyph: ico("M21 2l-2 2m-7.61 7.61a5.5 5.5 0 11-7.778 7.778 5.5 5.5 0 017.777-7.777zm0 0L15.5 7.5m0 0l3 3L22 7l-3-3m-3.5 3.5L19 4"), live: true },
  // his 9 Dec 2026 22:03 and 22:08 words: the Bridge Setup Wizard (U12) sits beside the Security Vault in Restricted Vault Perimeter, for the Chairman alone (navFor hides it from staff), behind the same passkey lock.
  { key: "setup", group: VAULT_GROUP, label: "Bridge Setup Wizard", glyph: ico("M9 11l3 3L22 4M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"), live: true },
];
const PIN_KEY = "anexo.desk.pins";
const readPins = (): string[] => { try { const v = JSON.parse(window.localStorage.getItem(PIN_KEY) || "[]"); return Array.isArray(v) ? v.filter((x) => typeof x === "string") : []; } catch { return []; } };
const writePins = (p: string[]) => { try { window.localStorage.setItem(PIN_KEY, JSON.stringify(p)); } catch { /* per-viewer convenience only */ } };
/** Pinned items float to a "Pinned" group at the top; unpinning puts them back in their own group. */
export function orderNav(items: NavItem[], pins: string[]): { label: string; items: NavItem[] }[] {
  const pinned = items.filter((n) => pins.includes(n.key) && n.key !== "dashboard"), rest = items.filter((n) => !pinned.includes(n));
  const out: { label: string; items: NavItem[] }[] = [];
  for (const n of rest) { const g = out.find((x) => x.label === n.group); if (g) g.items.push(n); else out.push({ label: n.group, items: [n] }); }
  if (pinned.length) out.splice(out.length && out[0].label === "" ? 1 : 0, 0, { label: "Pinned", items: pinned });   // Dashboard stays on top, Pinned right under it
  return out;
}

// Postgres sends "2026-11-22 13:58:12.54+05" (offset without minutes, long fraction): normalise so every browser parses it.
export function parseWhen(iso: string): Date | null {
  const n = iso.trim().replace(" ", "T").replace(/(\.\d{3})\d*/, "$1").replace(/([+-]\d{2})$/, "$1:00"), d = new Date(n);
  return isNaN(d.getTime()) ? null : d;
}
export function remaining(end: Date | null, now: number): string {
  if (!end) return "";
  const m = Math.floor((end.getTime() - now) / 60000);
  if (m <= 0) return "ended";
  const h = Math.floor(m / 60), r = m % 60;
  return h > 0 ? `${h} h ${r} min` : `${r} min`;
}
export function greeting(h: number): string { return h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening"; }

const CSS = `
.dsk{font-family:Inter,ui-sans-serif,system-ui,-apple-system,'Segoe UI',sans-serif;--ink:#E8EEF9;--mute:#9FB3D6;--glass:rgba(12,22,46,.62);--line:rgba(160,200,255,.16);--amber:255,170,70;position:relative;min-height:100dvh;color:var(--ink);background:linear-gradient(180deg,#060B19 0%,#0A1730 48%,#0F3460 100%);overflow-x:clip}
.dsk::before{content:"";position:fixed;inset:0;pointer-events:none;background:radial-gradient(55% 45% at 94% 0%,rgba(var(--amber),.26),transparent 62%),radial-gradient(60% 55% at 6% 100%,rgba(15,52,96,.85),transparent 70%)}
/* Bottom glow (his 22 Nov 07:56): the colours of the top corner, spread softly to the bottom. ONE rule + ONE element (.dsk-glow); delete both to go back, or restore backups/desk/20261122-0756-47ebf24c-before-bottom-glow */
.dsk-glow{position:fixed;inset:0;z-index:0;pointer-events:none;background:radial-gradient(64% 40% at 90% 100%,rgba(var(--amber),.22),transparent 68%),radial-gradient(78% 36% at 42% 100%,rgba(111,166,242,.20),transparent 72%),radial-gradient(42% 26% at 4% 100%,rgba(var(--amber),.11),transparent 70%)}
.dsk::after{content:"";position:fixed;inset:0;pointer-events:none;background:repeating-linear-gradient(90deg,transparent 0,transparent 14vw,rgba(160,200,255,.05) 14vw,rgba(160,200,255,.05) calc(14vw + 1px));box-shadow:inset 0 0 180px rgba(0,0,0,.55)}
.dsk-rail{overflow-x:auto;scrollbar-width:none;position:fixed;z-index:20;left:0;right:0;bottom:0;display:flex;justify-content:space-around;gap:2px;padding:6px max(8px,env(safe-area-inset-left)) calc(6px + env(safe-area-inset-bottom)) max(8px,env(safe-area-inset-right));background:var(--glass);backdrop-filter:blur(18px) saturate(140%);-webkit-backdrop-filter:blur(18px) saturate(140%);border-top:1px solid var(--line)}
.dsk-brand,.dsk-grp,.dsk-pin{display:none}.dsk-scroll{display:contents}
.dsk-nav{flex:1 0 64px;min-width:0;text-align:center;min-height:48px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;border:0;border-radius:14px;background:transparent;color:var(--mute);font-family:inherit;font-size:11px;font-weight:500;line-height:1.1;cursor:pointer}
.dsk-nav[aria-current=page]{color:#fff;background:rgba(111,166,242,.16)}
.dsk-nav[aria-disabled=true]{opacity:.55;cursor:default}
.dsk-nav{position:relative}.dsk-bdg{position:absolute;top:6px;right:10px;min-width:18px;height:18px;padding:0 5px;border-radius:9px;background:rgba(143,184,255,.9);color:#0b1030;font-size:11px;font-weight:700;line-height:18px;text-align:center}.dsk-bdg[data-t=bad]{background:#ff6b7a}
.dsk-nav:focus-visible,.dsk-out:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px}
.dsk-main{position:relative;z-index:1;margin:0 auto;max-width:68rem;padding:28px max(16px,env(safe-area-inset-left)) calc(96px + env(safe-area-inset-bottom)) max(16px,env(safe-area-inset-right))}
.dsk-top{display:flex;align-items:flex-start;justify-content:space-between;gap:16px}.dsk-clock{flex:none;margin-left:auto}
.dsk-hi{margin:0;color:var(--mute);font-size:14px}
.dsk-h1{margin:4px 0 0;font-size:clamp(30px,5.4vw,52px);line-height:1.05;font-weight:600;letter-spacing:-.03em;text-wrap:balance;background:linear-gradient(180deg,#fff 0%,#BFD6FF 60%,#6FA6F2 100%);-webkit-background-clip:text;background-clip:text;color:transparent}
.dsk-clock{font-variant-numeric:tabular-nums;font-size:clamp(22px,3.4vw,34px);font-weight:300;letter-spacing:.02em;color:#D5E1F7;text-align:right;white-space:nowrap}
.dsk-clock small{display:block;margin-top:2px;font-size:11px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:500}
.dsk-bar{display:flex;align-items:center;justify-content:flex-end;gap:10px;margin:-8px 0 14px;position:relative}
.dsk-chip{display:inline-flex;align-items:center;gap:8px;min-height:36px;padding:0 14px;border:1px solid var(--line);border-radius:999px;background:var(--glass);font-size:13px;font-weight:600;color:var(--ink)}
.dsk-chip i{width:9px;height:9px;border-radius:50%;background:#6FA6F2;box-shadow:0 0 0 3px rgba(111,166,242,.25)}
.dsk-chip[data-live="connecting"] i,.dsk-chip[data-live="stale"] i,.dsk-chip[data-live="offline"] i{background:#8A93A6;box-shadow:0 0 0 3px rgba(138,147,166,.25)}
.dsk-av{position:relative;isolation:isolate;display:inline-flex;align-items:center;gap:10px;min-width:44px;max-width:100%;min-height:50px;padding:0 16px 0 9px;white-space:nowrap;border:0;border-radius:25px;color:#f5f8fb;font:inherit;font-size:12px;font-weight:600;cursor:pointer;background:linear-gradient(180deg,rgba(44,79,147,.55),rgba(11,20,48,.92));box-shadow:0 0 0 1px rgba(195,204,216,.5),0 6px 22px rgba(27,47,102,.6)}
.dsk-av-crest{width:32px;height:32px;border-radius:50%;display:grid;place-items:center;flex:none;background:radial-gradient(circle at 30% 25%,#4a76c4,#1b2f66 70%);box-shadow:inset 0 0 0 1px rgba(245,248,251,.55),0 0 12px rgba(74,118,196,.55)}
.dsk-av-crest svg{width:16px;height:16px;stroke:#f5f8fb;fill:none;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
.dsk-av-tt{display:flex;flex-direction:column;align-items:flex-start;text-align:left;line-height:1.15;min-width:0}
.dsk-av-t{letter-spacing:.16em;text-transform:uppercase;font-size:12px;background:linear-gradient(180deg,#fff,#9db8ea);-webkit-background-clip:text;background-clip:text;color:transparent}
.dsk-av-u{font-weight:500;font-size:12.5px;letter-spacing:.01em;color:#dce6f7;margin-top:2px;max-width:100%;overflow:hidden;text-overflow:ellipsis}
.dsk-av::before{content:"";position:absolute;inset:-6px;border-radius:inherit;z-index:-1;background:radial-gradient(closest-side,rgba(74,118,196,.55),transparent);opacity:0}
html[data-hub-light="on"] .dsk-av::before{animation:dskbreath calc(5s * var(--hubf,1.25)) ease-in-out infinite}
html[data-hub-spd="slow"]{--hubf:2}html[data-hub-spd="medium"]{--hubf:1.25}html[data-hub-spd="fast"]{--hubf:.85}html[data-hub-spd="max"]{--hubf:.6}
@keyframes dskbreath{0%,100%{opacity:.15}50%{opacity:.85}}
@media (prefers-reduced-motion:reduce){html[data-hub-light="on"] .dsk-av::before{animation:none;opacity:.4}}
html[data-hub-look="seal"] .dsk-av{background:rgba(11,20,48,.88);box-shadow:inset 0 0 0 1px var(--line),0 0 26px rgba(74,118,196,.25);padding-right:18px}
html[data-hub-look="seal"] .dsk-av-crest{box-shadow:inset 0 0 0 1px rgba(245,248,251,.55),0 0 0 3px rgba(74,118,196,.25),0 0 14px rgba(74,118,196,.6)}
html[data-hub-look="seal"] .dsk-av-t{letter-spacing:.22em}
.dsk-menu{position:absolute;z-index:30;right:0;top:52px;width:min(300px,calc(100vw - 32px));padding:14px;border:1px solid var(--line);border-radius:18px;background:rgba(10,18,38,.96);backdrop-filter:blur(18px);box-shadow:0 18px 40px rgba(2,8,22,.55)}
.dsk-menu b{display:block;font-size:15px}.dsk-menu small{display:block;margin-top:2px;color:var(--mute);overflow-wrap:anywhere}
.dsk-role{display:inline-block;margin:8px 0 6px;padding:3px 10px;border-radius:999px;background:rgba(111,166,242,.2);font-size:12px;font-weight:600;text-transform:capitalize}
.dsk-menu button{display:block;width:100%;min-height:44px;margin-top:6px;border:0;border-radius:12px;background:transparent;color:var(--ink);font-family:inherit;font-size:14px;text-align:left;padding:0 10px;cursor:pointer}
.dsk-menu button:hover:not(:disabled){background:rgba(255,255,255,.06)}.dsk-menu button:disabled{color:var(--mute);cursor:default}
.dsk-grid{display:grid;gap:14px;margin-top:30px;grid-template-columns:repeat(auto-fit,minmax(min(100%,15rem),1fr))}
.dsk-home{display:block;color:inherit;text-decoration:none;cursor:pointer;border-radius:12px}.dsk-home:focus-visible,.dsk-homem:focus-visible{outline:2px solid #BFD6FF;outline-offset:3px}.dsk-homem{margin-right:auto;display:inline-flex;align-items:center;min-height:44px;color:var(--ink);text-decoration:none;font-size:13px;font-weight:700;letter-spacing:.18em;cursor:pointer}
.dsk-nav,.dsk-pin,.dsk-av,.dsk-menu button:not(:disabled){cursor:pointer}
.dsk-card{min-width:0;padding:18px 20px;border:1px solid var(--line);border-radius:18px;background:var(--glass);backdrop-filter:blur(16px);-webkit-backdrop-filter:blur(16px);box-shadow:0 10px 30px rgba(2,8,22,.35)}
.dsk-k{margin:0;font-size:11px;letter-spacing:.16em;text-transform:uppercase;color:var(--mute)}
.dsk-v{margin:8px 0 0;font-size:17px;font-weight:600;overflow-wrap:anywhere}
.dsk-n{margin:8px 0 0;font-size:13.5px;line-height:1.5;color:var(--mute)}
.dsk-hollow{display:inline-block;width:10px;height:10px;margin-right:8px;border:1.5px solid var(--mute);border-radius:50%;vertical-align:-1px}
.dsk-out{margin-top:26px;min-height:44px;padding:0 22px;border:1px solid var(--line);border-radius:14px;background:rgba(255,255,255,.04);color:var(--ink);font-family:inherit;font-size:14px;font-weight:600;cursor:pointer}
.dsk-err{margin-top:20px;padding:12px 16px;border:1px solid rgba(var(--amber),.5);border-radius:14px;color:#FFD9A8;background:rgba(var(--amber),.08);font-size:14px}
html,html:hover,html *,html *:hover,.dsk,.dsk *,.dsk *:hover{scrollbar-width:thin;scrollbar-color:rgba(111,166,242,.45) transparent}
@supports selector(::-webkit-scrollbar){html,html:hover,html *,html *:hover,.dsk,.dsk *,.dsk *:hover{scrollbar-width:auto;scrollbar-color:auto}
html::-webkit-scrollbar,html:hover::-webkit-scrollbar,html *::-webkit-scrollbar,html *:hover::-webkit-scrollbar,.dsk *::-webkit-scrollbar,.dsk *:hover::-webkit-scrollbar{width:8px;height:8px}
html::-webkit-scrollbar-track,html:hover::-webkit-scrollbar-track,html *::-webkit-scrollbar-track,html *:hover::-webkit-scrollbar-track,.dsk *::-webkit-scrollbar-track,.dsk *:hover::-webkit-scrollbar-track{background:transparent}
html::-webkit-scrollbar-thumb,html:hover::-webkit-scrollbar-thumb,html *::-webkit-scrollbar-thumb,html *:hover::-webkit-scrollbar-thumb,.dsk *::-webkit-scrollbar-thumb,.dsk *:hover::-webkit-scrollbar-thumb{background:rgba(111,166,242,.42);border:2px solid transparent;background-clip:content-box;border-radius:99px;box-shadow:none}
html::-webkit-scrollbar-thumb:hover,html *::-webkit-scrollbar-thumb:hover,.dsk *::-webkit-scrollbar-thumb:hover{background:rgba(111,166,242,.7);background-clip:content-box}}
.dsk-row{display:contents}
@media (min-width:820px){.dsk-homem{display:none}
 .dsk-scroll{display:flex;flex-direction:column;gap:4px;flex:1;min-height:0;overflow-y:auto;overflow-x:hidden;scrollbar-width:thin;scrollbar-color:rgba(111,166,242,.4) transparent;padding-right:2px}
 .dsk-grp{display:block;margin:16px 0 4px 10px;font-size:10.5px;letter-spacing:.06em;white-space:nowrap;text-transform:uppercase;color:var(--mute);opacity:.85}
 .dsk-row{position:relative;display:flex;align-items:center}.dsk-row .dsk-nav{flex:1}
 .dsk-pin{display:grid;place-items:center;position:absolute;right:6px;width:34px;height:34px;border:0;border-radius:10px;background:transparent;color:var(--mute);cursor:pointer;opacity:0}
 .dsk-row:hover .dsk-pin,.dsk-row:focus-within .dsk-pin,.dsk-pin[aria-pressed=true]{opacity:1}.dsk-pin[aria-pressed=true]{color:#BFD6FF}.dsk-pin:focus-visible{outline:2px solid #BFD6FF}
 .dsk-rail{top:0;right:auto;bottom:0;width:264px;flex-direction:column;justify-content:flex-start;gap:6px;padding:22px 14px;border-top:0;border-right:1px solid var(--line)}
 .dsk-brand{display:block;margin:0 6px 10px}
 .dsk-nav{flex:0 0 auto;width:100%;flex-direction:row;justify-content:flex-start;gap:12px;padding:0 14px;font-size:14px;text-align:left}
 .dsk-main{margin-left:264px;max-width:none;padding:40px 40px 48px}
 .dsk-main>*{max-width:62rem}
 .dsk-main>.dsk-bar,.dsk-main>.dsk-top{max-width:none}
 .dsk-main>*:has(.dl),.dsk-main>*:has(.dcd){max-width:none}   /* his 8 Dec photo: the case list and the case page use the whole width; other pages keep the reading line */
}
@media (prefers-reduced-motion:no-preference){.dsk-card{animation:dskIn .5s ease both}.dsk-grid .dsk-card:nth-child(2){animation-delay:.06s}.dsk-grid .dsk-card:nth-child(3){animation-delay:.12s}.dsk-grid .dsk-card:nth-child(4){animation-delay:.18s}}
@keyframes dskIn{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}
@media (forced-colors:active){.dsk-card,.dsk-rail{border:1px solid CanvasText}}
`;

export function DeskShell({ me, err, out, onSignOut, live = "live", bar, snap, sub = "", search = "", hash = "", nav = () => {}, act }: { me: ShellMe | null; err: string; out: boolean; onSignOut: () => void; live?: StreamState; bar?: Bar | null; snap?: Snapshot; sub?: string; search?: string; hash?: string; nav?: Nav; act?: (body: object) => Promise<number> }) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => { const t = window.setInterval(() => setNow(Date.now()), 15000); return () => window.clearInterval(t); }, []);
  const [menu, setMenu] = useState(false), [helpOpen, setHelpOpen] = useState(false), [helpNote, setHelpNote] = useState<"" | "how" | "new">(""), [pins, setPins] = useState<string[]>(readPins), isOwner = me?.role === "owner", navList = navFor(NAV, isOwner ? "owner" : me?.role), groups = orderNav(navList, pins), toggle = (k: string) => setPins((p) => { const n = p.includes(k) ? p.filter((x) => x !== k) : [...p, k]; writePins(n); return n; });
  // his 22 Nov 06:07: the account menu closes when he clicks anywhere else (empty screen, another card) or presses Esc; a click on the avatar or inside the menu is handled by the menu itself.
  useEffect(() => {
    if (!menu) return;
    const away = (e: PointerEvent) => { const t = e.target as Element | null; if (t && (t.closest(".dsk-menu") || t.closest(".dsk-av"))) return; setMenu(false); };
    const esc = (e: KeyboardEvent) => { if (e.key === "Escape") setMenu(false); };
    document.addEventListener("pointerdown", away, true); document.addEventListener("keydown", esc);
    return () => { document.removeEventListener("pointerdown", away, true); document.removeEventListener("keydown", esc); };
  }, [menu]);
  // his 23 Nov 07:12: when the page changes (Ctrl+D, a click, a key) the rail scrolls so the active item is in view; the rail's own scroll bar and look are untouched (block "nearest" moves nothing when the item is already visible).
  useEffect(() => { const el = document.querySelector<HTMLElement>(".dsk-scroll [data-here]"); if (el && typeof el.scrollIntoView === "function") el.scrollIntoView({ block: "nearest", inline: "nearest" }); }, [sub]);
  // his 23 Nov 07:44 haan (1m-keys): Ctrl+K palette / Ctrl+/ Keys sheet. The key handler in DeskPages sends the event; the folder list is the rail itself.
  // BL-29CC1-D5b (his 21:33 order): the Bridge item shows the number of open escalations (red when one is past its answer time). One kernel-verified read every 60 s, only while signed in; a bad answer shows no badge, never a guess.
  const [bb, setBb] = useState<BadgeView | null>(null);
  useEffect(() => { if (!me) return; let on = true; const go = async () => { try { const r = await deskCall("POST", "/desk/v1/bridge/badge", {}); if (on) setBb(r.status === 200 ? parseBadge(r.json) : null); } catch { if (on) setBb(null); } }; void go(); const t = window.setInterval(() => void go(), 60000); return () => { on = false; window.clearInterval(t); }; }, [me]);
  // BL-29CC1-D5C 3e (AL-1): the per-person server copy of the Hub settings; a change that landed or returned on the server clock reaches this browser here, on every page, only while signed in.
  useEffect(() => { if (!me) return; return startSettingsSync(); }, [me]);
  const [kb, setKb] = useState<"" | "palette" | "help">("");
  useEffect(() => { const on = (e: Event) => setKb((e as CustomEvent<"palette" | "help">).detail); window.addEventListener("desk-keys", on); return () => window.removeEventListener("desk-keys", on); }, []);
  const here = navList.find((n) => n.key === (sub || "dashboard")), hereLabel = here ? here.label : sub === "settings" ? "Settings" : "";
  const shownLabel = hereLabel || (cardById(sub)?.label ?? "");   // a page opened from a card (Service health, Reports ...) has no sidebar item: its tab title and breadcrumb take the card name, not the bare product name (his 9 Dec 2026 strict look)
  useEffect(() => { document.title = tabTitle(shownLabel); }, [shownLabel]);
  const kbItems: KeyItem[] = navList.map((n) => ({ id: n.key, label: n.label, keys: keyLabel(n.key) }));
  // his 22 Nov 07:49: the ANEXOMAIL brand is a link. On a sub page it goes back to the dashboard; already on the dashboard it refreshes the page. Modified clicks fall through to the browser.
  const goHome = (e: ReactMouseEvent<HTMLAnchorElement>) => { if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || e.button !== 0) return; e.preventDefault(); if (sub) nav("/dashboard"); else window.location.reload(); };
  const d = new Date(now), first = me?.name?.trim().split(/\s+/)[0] || me?.email.split("@")[0] || "";
  useEffect(() => { if (!me?.id) { forgetPhotos(); return; } void refreshPhotos(); const t = setInterval(() => void refreshPhotos(), 120000); return () => clearInterval(t); }, [me?.id]);
  const end = me ? parseWhen(me.expires_at) : null;
  const clock = d.toLocaleTimeString(undefined, { hour: "2-digit", minute: "2-digit" }), date = d.toLocaleDateString(undefined, { weekday: "long", day: "numeric", month: "long" });
  return (
    <div className="dsk"><style>{CSS + PHOTO_AV_CSS + TITLE_CSS + LEVEL_CSS + SPEED_CSS + HEADER_CSS + HAND_CSS + SETTINGS_CSS + SIDEBAR_CSS}</style><div className="dsk-glow" aria-hidden="true" />{!sub && <div className="dsk-topedge" aria-hidden="true" />}{me && <DeskPhotoDialog me={me} />}{kb && <DeskKeys mode={kb} items={kbItems} onClose={() => setKb("")} onGo={(id) => { setKb(""); if (id.startsWith("act:")) { if (id === "act:settings") nav(route("settings")); else if (id === "act:keys") window.setTimeout(() => window.dispatchEvent(new CustomEvent("desk-keys", { detail: "help" })), 0); else if (id === "act:help") { setMenu(true); setHelpOpen(true); } else if (id === "act:signout" && !out) onSignOut(); return; } writeRecent(addRecent(readRecent(), id)); nav(id === "dashboard" ? "/dashboard" : route(id)); }} />}
      <nav className="dsk-rail" aria-label="Command Center OS">
        <div className="dsk-brand"><a href="/dashboard" className="dsk-home" onClick={goHome} title={sub ? "Back to the dashboard" : "Refresh the dashboard"} aria-label={sub ? "Anexomail Workspace, back to the dashboard" : "Anexomail Workspace, refresh the dashboard"}><BrandMark home={false} /></a></div>
        <div className="dsk-scroll">
          {groups.map((g) => (
            <div key={g.label || "top"} style={{ display: "contents" }}>
              {g.label && <p className="dsk-grp">{groupWord(g.label)}</p>}
              {g.items.map((n) => (
                <div className="dsk-row" key={n.key}>
                  <button type="button" className="dsk-nav" data-tile="" style={hubTileStyle(navList.findIndex((x) => x.key === n.key)) as CSSProperties} data-here={n.key === (sub || "dashboard") ? "1" : undefined} data-key={n.key} aria-keyshortcuts={keyLabel(n.key) ? keyLabel(n.key) : undefined} aria-current={n.live && n.key === (sub || "dashboard") ? "page" : undefined} aria-disabled={n.live ? undefined : true} title={keyLabel(n.key) || undefined} onClick={(e) => { if (!n.live) e.preventDefault(); else if (n.key === "dashboard") nav("/dashboard"); else nav(route(n.key)); }}>{n.glyph}<span>{n.label}</span>{n.key === "bridge" && badgeText(bb) && <b className="dsk-bdg" data-t={badgeText(bb)?.tone} role="status" aria-label={badgeText(bb)?.aria}>{badgeText(bb)?.text}</b>}</button>
                  {n.key !== "dashboard" && <button type="button" className="dsk-pin" aria-pressed={pins.includes(n.key)} aria-label={(pins.includes(n.key) ? "Unpin " : "Pin ") + n.label} onClick={() => toggle(n.key)}>{ico("M9 4h6l-1 6 3 3v2H7v-2l3-3zM12 15v5")}</button>}
                </div>
              ))}
            </div>
          ))}
        </div>
      </nav>
      <main className="dsk-main">
        <div className="dsk-bar">
          <a href="/dashboard" className="dsk-homem" onClick={goHome} title={sub ? "Back to the dashboard" : "Refresh the dashboard"} aria-label={sub ? "Anexomail, back to the dashboard" : "Anexomail, refresh the dashboard"}><BrandMark home={false} /></a>
          {me && <DeskHeaderTools badge={bb} nav={nav} />}
          {me && <span className="dsk-chip" title={chipTip("Every answer on this page was signed by the Command Center OS and verified in your browser.", speedView(live, snap?.rttMs))} data-live={live}><i aria-hidden="true" />{chipText(live)}<DeskSpeedNum state={live} rtt={snap?.rttMs} /></span>}
          {me && <button type="button" className="dsk-av" aria-label="Account menu" aria-expanded={menu} onClick={() => setMenu((v) => !v)}><span className="dsk-av-crest" aria-hidden="true">{me.id ? <DeskAvatar owner={me.id} name={me.name || me.email.split("@")[0]} size="small" px={32} /> : <svg viewBox="0 0 24 24"><path d="M21 2l-2 2m-7.6 7.6a5.5 5.5 0 11-7.8 7.8 5.5 5.5 0 017.8-7.8zm0 0L15.5 7.5m0 0l3 3L22 7l-3-3m-3.5 3.5L19 4" /></svg>}</span><span className="dsk-av-tt"><span className="dsk-av-t">{(me.name || me.email.split("@")[0]).trim() || "?"}</span><span className="dsk-av-u">{me.email}</span></span></button>}
          {me && menu && <div className="dsk-menu" role="menu"><b>{me.name || first}</b><small>{me.email}</small><DeskLevelLine />{end && <small>Session: {remaining(end, now)} left</small>}
            <button type="button" role="menuitem" disabled={!me.id} onClick={() => { setMenu(false); openPhotoDialog(); }}>Profile and photo</button><button type="button" role="menuitem" onClick={() => { setMenu(false); nav(route("settings")); }}>Settings</button><button type="button" role="menuitem" aria-expanded={helpOpen} onClick={() => { setHelpOpen((v) => !v); setHelpNote(""); }}>Help</button>{helpOpen && <div className="dsk-help" role="group" aria-label="Help">{HELP_ROWS.map((r) => <button key={r.id} type="button" role="menuitem" onClick={() => { if (r.id === "keys") { setMenu(false); setHelpOpen(false); window.dispatchEvent(new CustomEvent("desk-keys", { detail: "help" })); } else { const id = r.id as "how" | "new"; setHelpNote((n) => (n === id ? "" : id)); } }}>{r.label}<small>{r.note}</small></button>)}{helpNote === "how" && <p>Every card on the dashboard opens its own screen. Search (Ctrl+K) finds any screen. The Bridge screen shows the connection to Executive Command and what waits for an answer.</p>}{helpNote === "new" && <p>{VERSION_LINE}. New: search and notifications in the header, Help in this menu, a path under the header, and a tab name for every screen.</p>}<p>{VERSION_LINE}</p></div>}<button type="button" role="menuitem" disabled>Devices and sessions</button>
            <button type="button" role="menuitem" disabled={out} onClick={onSignOut}>{out ? "Signing out…" : "Sign out"}</button></div>}
        </div>
        <header className="dsk-top">
          {sub !== "settings" && <div><p className="dsk-hi">{greeting(d.getHours())}{first ? "," : ""}</p><DeskTitle /></div>}
          <div className="dsk-clock" aria-label={`${clock}, ${date}, ${zoneWord(d)}`}>{clock}<small>{date} · {zoneWord(d)}</small></div>
        </header>
        {me && <nav className="dsk-crumbs" aria-label="Where you are"><ol>{crumbs(shownLabel).map((c) => <li key={c.label}>{c.to ? <a href={c.to} onClick={(e) => { if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || e.button !== 0) return; e.preventDefault(); nav(c.to!); }}>{c.label}</a> : <span aria-current="page">{c.label}</span>}</li>)}</ol></nav>}
        {err && <p role="alert" className="dsk-err">{err}</p>}
        {me && bar && !sub && <><DeskCommandBar bar={bar} nav={nav} tech={canSeeTech(me.role)} sys={systemsModel(live, snap?.data ?? {}, me.role)} /><DeskCardGrid nav={nav} /></>}
        {me && sub && snap && <DeskSubPage sub={sub} search={search} hash={hash} snap={snap} nav={nav} role={me.role} act={act} />}
      </main>
    </div>
  );
}
