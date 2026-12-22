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

/** The user's own switches (Settings > Appearance: graphics off, calm mode, no motion) stop the moving layers, as they do for the ambient edge. */
/** The three Max look switches in Settings > Appearance (device only): one attribute each on <html>, value "off" when switched off. */
export const MAX_LOOK_ATTR = { light: "data-axmx-light", glow: "data-axmx-glow", tiles: "data-axmx-tiles" } as const;

export const MAX_SKIN_OFF_SWITCHES = [`html[data-ax-fx="off"]`, `html[data-ax-calm]`, `html[data-ax-motion="none"]`, `html[data-ax-motion="reduced"]`] as const;

const SCOPE = `body[${MAX_SKIN_ATTR}="${MAX_SKIN_VALUE}"]`;
/** The top bar of the app shell (AppShell marks its header with this attribute). */
export const MAX_TOPLINE_ATTR = "data-ax-topbar";
const TOPLINE = `[${MAX_TOPLINE_ATTR}]`;

/**
 * The whole stylesheet of the Max look. It holds ONLY: the token block under the Max scope, the page ground
 * (the --background token already paints the shell), the running light along the top, the drifting aurora and the amber rim (moving parts stop with the user's own motion switches), and the icon tile rule. Nothing else (no widget selector, no content).
 */
export function maxSkinCss(): string {
  const tokens = Object.entries(MAX_SKIN_TOKENS)
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  return [
    `${SCOPE}{${tokens}}`,
    `html:has(${SCOPE}){background:#060B19}`,
    // The approved cinematic demo (AWAM-MAX-CINEMATIC-DEMO-10DEC): a running light along the top, a slowly drifting sapphire aurora and a thin amber rim at the bottom.
    // CSS only (GPU transform / background-position), pointer-events none, under the content layer of the ambient edge, Max scope only.
    // HIS WORD 10 Dec 20:00: the running light travels ON the line the header already has (the bottom border of the top bar), not along the screen edge.
    `${SCOPE} ${TOPLINE}{position:relative}`,
    `${SCOPE} ${TOPLINE}::after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:2px;z-index:3;pointer-events:none;background:linear-gradient(90deg,transparent,#9CCBFF 50%,transparent) 0 0/36% 100% no-repeat,linear-gradient(90deg,rgba(95,168,255,.38),rgba(255,170,70,.34) 50%,rgba(95,168,255,.38));animation:axmx-run 5s linear infinite}`,
    `${SCOPE}::after{content:"";position:fixed;inset:-30%;z-index:4;pointer-events:none;opacity:1;mix-blend-mode:screen;background:radial-gradient(40% 40% at 20% 25%,rgba(95,168,255,.35),transparent),radial-gradient(35% 35% at 80% 15%,rgba(156,203,255,.22),transparent),radial-gradient(40% 40% at 60% 85%,rgba(74,58,154,.35),transparent),radial-gradient(45% 8% at 50% 82%,rgba(255,170,70,.4),transparent);will-change:transform;animation:axmx-drift 22s ease-in-out infinite alternate}`,
    `@keyframes axmx-run{from{background-position:-56% 0,0 0}to{background-position:156% 0,0 0}}`,
    `@keyframes axmx-drift{from{transform:translate3d(-3%,-2%,0) scale(1)}to{transform:translate3d(3%,2%,0) scale(1.08)}}`,
    `@media (prefers-reduced-motion:reduce){${SCOPE} ${TOPLINE}::after,${SCOPE}::after{animation:none}}`,
    ...MAX_SKIN_OFF_SWITCHES.map((s) => `${s} ${SCOPE}::after{display:none}`),
    ...MAX_SKIN_OFF_SWITCHES.map((s) => `${s} ${SCOPE} ${TOPLINE}::after{animation:none}`),
    // Settings > Appearance > Business Max look: his own switches (device only), one attribute each on <html>.
    `html[${MAX_LOOK_ATTR.light}="off"] ${SCOPE} ${TOPLINE}::after{animation:none;background:linear-gradient(90deg,rgba(95,168,255,.38),rgba(255,170,70,.34) 50%,rgba(95,168,255,.38))}`,
    `html[${MAX_LOOK_ATTR.glow}="off"] ${SCOPE}::after{display:none}`,
    `html[${MAX_LOOK_ATTR.tiles}="off"] ${SCOPE} .axmx-tile{background:none;box-shadow:none;color:inherit}`,
    `${SCOPE} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}`,
    `${SCOPE} .axmx-tile svg{width:17px;height:17px;stroke-width:1.7}`,
    `${SCOPE} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${SCOPE} .axmx-tile-lg svg{width:20px;height:20px}`,
    // HIS WORD 23 Dec 2026 01:46: the Max compose window takes the clean look of the founder compose (pattern only, nothing imported):
    // one solid panel, From/To/Subject as single rows with the label on the left and a borderless field, the message area without a box,
    // a solid footer with the blue Send button. Every compose feature stays exactly as it is; only the look changes.
    ...maxComposeCss(),
  ].join("\n");
}

/** The Business Max compose window, clean rows like the founder compose (pattern only). Attribute selectors only, Max scope only. */
export const MAX_COMPOSE = '[data-ax-compose="overlay"]';
export function maxComposeCss(): string[] {
  const C = `${SCOPE} ${MAX_COMPOSE}`;
  const line = "rgba(143,184,255,.13)";
  return [
    `${C}{background:#0B1630;border-color:rgba(143,184,255,.24);box-shadow:0 30px 90px rgba(0,0,0,.6),0 0 0 3px rgba(95,168,255,.07)}`,
    `${C} > header{position:sticky;top:0;z-index:20;background:#0B1630;padding:12px 14px 12px 18px;border-bottom-color:${line}}`,
    `${C} form{padding:0;gap:0;background:#0B1630}`,
    `${C} form > div{gap:0}`,
    `${C} [data-ax-meta]{padding:10px 18px;border-bottom:1px solid ${line}}`,
    `${C} [data-ax-field]{flex-direction:row;align-items:center;gap:8px;min-height:48px;padding:0 18px;border-bottom:1px solid ${line};transition:background .15s}`,
    `${C} [data-ax-field]:focus-within{background:rgba(95,168,255,.06)}`,
    `${C} [data-ax-field] > label{width:64px;flex:none;margin:0;font-size:13px;font-weight:600;color:#9FB3D6}`,
    `${C} [data-ax-field]:focus-within > label{color:#8FB8FF}`,
    `${C} [data-ax-field] > div{flex:1;min-width:0;align-items:center}`,
    `${C} [data-ax-field] input{flex:1;min-width:0;height:46px;border-color:transparent;background:transparent;box-shadow:none;padding-left:0;font-size:15px;color:#E8EEF9}`,
    `${C} [data-ax-field] input:focus,${C} [data-ax-field] input:focus-visible{outline:none;box-shadow:none;border-color:transparent}`,
    `${C} [data-ax-ccbtn]{align-self:center;margin-left:auto;flex:none;color:#8FB8FF}`,
    `${C} [data-ax-cc]{gap:0;grid-template-columns:1fr}`,
    `${C} form > div > :not([data-ax-field]):not([data-ax-cc]):not([data-ax-meta]):not([data-ax-sendbar]){margin-left:18px;margin-right:18px}`,
    `${C} form > div > :not([data-ax-field]):not([data-ax-cc]):not([data-ax-meta]):not([data-ax-sendbar]):not([data-ax-body]){margin-top:10px}`,
    `${C} [data-ax-body]{margin-top:4px}`,
    `${C} [data-ax-body] textarea{min-height:220px;border-color:transparent;background:transparent;box-shadow:none;font-size:15px;line-height:1.65;resize:vertical}`,
    `${C} [data-ax-body] textarea:focus,${C} [data-ax-body] textarea:focus-visible{outline:none;box-shadow:none;border-color:transparent}`,
    `${C} [data-ax-hint]{margin-top:8px;margin-bottom:8px}`,
    `${C} [data-ax-sendbar]{margin:0;padding:10px 18px calc(12px + env(safe-area-inset-bottom,0px));background:#0B1630;border-top-color:${line};backdrop-filter:none}`,
    // HIS WORD 23 Dec 2026 01:53: on Business Max the compose opens as its own window in the middle of the screen, like the founder compose
    // (tablet and computer; the phone keeps the full screen). The page behind is dimmed, the window has the blue glowing edge.
    // Minimised it goes back to the small bar at the bottom right.
    `@media (min-width:640px){${C}:not([data-ax-min="1"]){top:0;bottom:0;left:0;right:0;margin:auto;width:min(780px,calc(100vw - 48px));height:max-content;max-height:min(88dvh,880px);border:1.5px solid #4D8FE0;border-radius:18px;box-shadow:0 0 0 100vmax rgba(2,6,16,.62),0 0 0 4px rgba(95,168,255,.12),0 0 30px rgba(95,168,255,.28),0 30px 90px rgba(0,0,0,.6)}}`,
    `@media (min-width:640px){${C}[data-ax-min="1"]{border:1.5px solid #4D8FE0;border-radius:14px}}`,
    `${C} [data-ax-sendbar] button[type="submit"]{min-height:44px;padding:0 22px;border-radius:12px;font-weight:600;color:#04101e;background:linear-gradient(180deg,#5FA8FF,#2F6FD0);box-shadow:0 8px 24px rgba(47,111,208,.35)}`,
  ];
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
export const GREETING_ICONS: Readonly<Record<DayPartKey, { art: "sunrise" | "sun" | "cityscape-at-dusk" | "crescent-moon" }>> = {
  morning: { art: "sunrise" },
  afternoon: { art: "sun" },
  evening: { art: "cityscape-at-dusk" },
  night: { art: "crescent-moon" },
};
