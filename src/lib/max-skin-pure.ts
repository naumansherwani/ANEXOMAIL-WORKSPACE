/**
 * Business Max look: pure logic (no React, no network, no storage, no import from the Hub).
 *
 * His orders (10 Dec 2026): the packages that exist stay as they are; Max is the same pattern with its OWN
 * colours and icons only (the way Hub and Founder took the awam pattern and changed only colours). The sidebar
 * with the coloured icon tiles is APPROVED (demo files AWAM-MAX-DASHBOARD-*-DEMO-10DEC.html, words kept in
 * docs/claude/AWAM-MAX-SIDEBAR-AND-SKIN-PRESERVE-10DEC.md).
 *
 * What this module is: a COLOUR TOKEN OVERRIDE (custom properties only) scoped to one body attribute that is set
 * only for the business_max plan, plus the colours of the rail icon tiles. No widget file is edited, no word of any
 * screen changes, and NO technology sentence or claim is added anywhere (the footer and the sign-in page are
 * promises; this file makes none).
 */

/** The body attribute that switches the Max look on. Only the business_max plan ever sets it. */
export const MAX_SKIN_ATTR = "data-axplan";
export const MAX_SKIN_VALUE = "business_max";

/** True only for the Max plan id. Anything else (other plans, null, junk) never gets the Max look. */
export function isMaxSkin(plan: unknown): boolean {
  return plan === MAX_SKIN_VALUE;
}

/**
 * The Max colour tokens (his approved demo v2). Custom properties only, so every original widget (which reads
 * var(--card), var(--border) and so on through Tailwind) wears the Max colours without being edited.
 */
export const MAX_SKIN_TOKENS: Readonly<Record<string, string>> = {
  "--background": "#060B19",
  "--foreground": "#E8EEF9",
  "--card": "rgba(10,23,48,.78)",
  "--card-foreground": "#E8EEF9",
  "--popover": "#0A1730",
  "--popover-foreground": "#E8EEF9",
  "--secondary": "#0F2347",
  "--muted": "#0F2347",
  "--accent": "#0F2347",
  "--surface-2": "#0F2347",
  "--border": "rgba(156,203,255,.18)",
  "--input": "rgba(156,203,255,.22)",
  "--primary": "#2F6FD0",
  "--primary-foreground": "#fff",
  "--muted-foreground": "#A9BAD6",
  "--ring": "#5FA8FF",
  "--sidebar": "#070E20",
  "--sidebar-border": "rgba(156,203,255,.16)",
  "--sidebar-accent": "rgba(95,168,255,.16)",
  "--sidebar-accent-foreground": "#fff",
  "--sidebar-foreground": "#E8EEF9",
};

const SCOPE = `body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]`;

/**
 * The whole stylesheet of the Max look. It holds ONLY: the token block under the Max scope, the page ground
 * (the --background token already paints the shell), the thin still light along the top, and the icon tile rule. Nothing else (no widget selector, no content).
 */
export function maxSkinCss(): string {
  const tokens = Object.entries(MAX_SKIN_TOKENS)
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  return [
    `${SCOPE}{${tokens}}`,
    `html:has(${SCOPE}){background:#060B19}`,
    `${SCOPE}::before{content:"";position:fixed;left:0;right:0;top:0;height:2px;z-index:60;pointer-events:none;background:linear-gradient(90deg,transparent,#5FA8FF,#9CCBFF,rgba(255,170,70,.4),transparent)}`,
    `${SCOPE} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}`,
    `${SCOPE} .axmx-tile svg{width:17px;height:17px;stroke-width:1.7}`,
    `${SCOPE} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${SCOPE} .axmx-tile-lg svg{width:20px;height:20px}`,
  ].join("\n");
}

/** [from, to] gradient colours of one rail tile. */
export type TileColors = readonly [string, string];

/**
 * The approved tile colours, keyed by the label the rail shows. Dashboard has its own pair; the others are
 * the very colours of the launcher apps in max-dashboard-pure.ts (a test locks that they stay equal).
 */
export const RAIL_TILE_COLORS: Readonly<Record<string, TileColors>> = {
  Dashboard: ["#6C7BF2", "#4651C4"],
  Mail: ["#F0654D", "#C23B2A"],
  People: ["#27B28A", "#17806B"],
  Calendar: ["#E8A23A", "#BD7A12"],
  Work: ["#6C7BF2", "#4651C4"],
  CRM: ["#B35CE0", "#8036B0"],
  Org: ["#2FA6C9", "#1B7491"],
  Analytics: ["#5BBF5A", "#3B8D3A"],
  Domains: ["#2BB5B0", "#1B827E"],
  Safety: ["#E2557B", "#B02F55"],
  ANEXOChat: ["#7A68F0", "#5143C2"],
};

/** Colours for a rail label, or null when the label has no approved tile (then the plain icon stays). */
export function railTileColors(label: string): TileColors | null {
  return Object.prototype.hasOwnProperty.call(RAIL_TILE_COLORS, label) ? RAIL_TILE_COLORS[label]! : null;
}

/** Inline style that gives a tile its two gradient colours (custom properties, read by .axmx-tile). */
export function tileStyle(label: string): Record<string, string> | null {
  const c = railTileColors(label);
  return c ? { "--c1": c[0], "--c2": c[1] } : null;
}

/**
 * The greeting icon on Max (his 10 Dec 2026 word: a real line icon instead of the emoji). One icon and one colour
 * per part of the day, the same colours as the approved tiles. Other plans keep the original emoji.
 */
export type DayPartKey = "morning" | "afternoon" | "evening" | "night";
export const GREETING_ICONS: Readonly<Record<DayPartKey, { icon: "sunrise" | "sun" | "sunset" | "moon"; color: string }>> = {
  morning: { icon: "sunrise", color: "#E8A23A" },
  afternoon: { icon: "sun", color: "#F0C24D" },
  evening: { icon: "sunset", color: "#F08A3C" },
  night: { icon: "moon", color: "#9CCBFF" },
};
