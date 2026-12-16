/**
 * Business and Business Pro look: pure logic (no React, no network, no storage, no import from the Hub lane).
 *
 * His word, 16 Dec 2026 03:02 PKT: the Resolution Hub demo HUB-DOMAIN-SETUP-RENAME-CINEMATIC-DEMO-16DEC is APPROVED; the
 * colours of the line that ran down that page become the colours of Business and Business Pro; each package gets them
 * SEPARATELY; ONLY the UI/UX colours change, everything else stays the same; the light that passed through the
 * background is NOT kept (so nothing here moves).
 *
 * What this module is: a COLOUR TOKEN OVERRIDE (custom properties only) scoped to one body attribute that is set only for
 * the business and business_pro plans (the Business Max pattern of max-skin-pure.ts, copied, not imported). No widget file
 * is edited, no word changes, no feature changes, NO technology sentence or claim is added. The two plans keep their own
 * token block, so one can change later without touching the other. Values copied from the approved demo and written
 * here as awam values (the pattern is taken, no other lane's file is read or imported).
 */

/** The body attribute (the same one the Max look uses; its value names the plan). */
import { isBusinessSkinPlan } from "./plan-surface";

export const BUSINESS_SKIN_ATTR = "data-axplan";

/** The only plans that wear this look. */
export const BUSINESS_SKIN_PLANS = ["business", "business_pro"] as const;
export type BusinessSkinPlan = (typeof BUSINESS_SKIN_PLANS)[number];

/** True only for business and business_pro. Every other plan (Max, Premium, Basic, Pro, junk) is untouched. */
export function isBusinessSkin(plan: unknown): plan is BusinessSkinPlan {
  return isBusinessSkinPlan(plan);
}

/** The saved line colours of the approved demo (his word: these ARE the Business and Business Pro colours). */
export const BUSINESS_LINE = { from: "#4a76c4", mid: "#8FB8FF", to: "#FFAA46" } as const;

/** The page ground of the approved demo (static, never moving). */
export const BUSINESS_GROUND = "linear-gradient(180deg,#060B19 0%,#0A1730 48%,#0F3460 100%)";

const BASE: Readonly<Record<string, string>> = {
  "--background": "#060B19",
  "--foreground": "#E8EEF9",
  "--card": "rgba(12,22,46,.62)",
  "--card-foreground": "#E8EEF9",
  "--popover": "#0A1730",
  "--popover-foreground": "#E8EEF9",
  "--secondary": "#0F2347",
  "--muted": "#0F2347",
  "--accent": "#0F2347",
  "--surface-2": "#0F2347",
  "--border": "rgba(160,200,255,.16)",
  "--input": "rgba(160,200,255,.22)",
  "--primary": "#4a76c4",
  "--primary-foreground": "#fff",
  "--muted-foreground": "#9FB3D6",
  "--ring": "#8FB8FF",
  "--sidebar": "#070E20",
  "--sidebar-border": "rgba(160,200,255,.16)",
  "--sidebar-accent": "rgba(111,166,242,.16)",
  "--sidebar-accent-foreground": "#fff",
  "--sidebar-foreground": "#E8EEF9",
};

/** Each package its own block (his word: separately). Same values today. */
export const BUSINESS_SKIN_TOKENS: Readonly<Record<BusinessSkinPlan, Readonly<Record<string, string>>>> = {
  business: { ...BASE },
  business_pro: { ...BASE },
};

/** The top bar of the app shell (AppShell already marks its header with this attribute). */
const TOPLINE = "[data-ax-topbar]";

function scope(plan: BusinessSkinPlan): string {
  return `body[${BUSINESS_SKIN_ATTR}="${plan}"]`;
}

/**
 * The whole stylesheet for one plan: its token block, the static page ground with the Hub's amber corner and soft
 * bottom glow, and the header's own bottom line painted in the saved line colours. Nothing animates.
 */
export function businessSkinCss(plan: BusinessSkinPlan): string {
  const s = scope(plan);
  const tokens = Object.entries(BUSINESS_SKIN_TOKENS[plan])
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  const line = `linear-gradient(90deg,transparent,${BUSINESS_LINE.from} 20%,${BUSINESS_LINE.mid} 50%,${BUSINESS_LINE.to} 80%,transparent)`;
  return [
    `${s}{${tokens}}`,
    `html:has(${s}){background:#060B19}`,
    `${s}{background:${BUSINESS_GROUND} fixed}`,
    `${s}::before{content:"";position:fixed;inset:0;z-index:0;pointer-events:none;background:radial-gradient(55% 45% at 94% 0%,rgba(255,170,70,.22),transparent 62%),radial-gradient(64% 40% at 90% 100%,rgba(255,170,70,.14),transparent 68%),radial-gradient(78% 36% at 42% 100%,rgba(111,166,242,.16),transparent 72%)}`,
    `${s} ${TOPLINE}{position:relative}`,
    `${s} ${TOPLINE}::after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:2px;z-index:3;pointer-events:none;background:${line}}`,
    // His 16 Dec 2026 03:06 word: widgets and icons get colours like the Max look: the same coloured rail icon tiles (rail colours from
    // max-skin-pure.ts RAIL_TILE_COLORS, the approved Max tiles), drawn by the shared MaxTile component, the tile rule here for this scope.
    `${s} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}`,
    `${s} .axmx-tile svg{width:17px;height:17px;stroke-width:1.7}`,
    `${s} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${s} .axmx-tile-lg svg{width:20px;height:20px}`,
  ].join("\n");
}

/**
 * The ambient edge colours of the two plans (src/lib/fx.ts PLAN_ORB reads these), the saved line colours.
 * The earlier colours are kept here as history: Business gold #D4A017 / #F2C94C / #F2D58A, Business Pro ruby with
 * platinum #9B1B30 / #E11D48 / #E5E4E2 (until 16 Dec 2026).
 */
export const BUSINESS_ORB = {
  business: { core: BUSINESS_LINE.from, glow: BUSINESS_LINE.mid, ring: BUSINESS_LINE.to },
  business_pro: { core: BUSINESS_LINE.from, glow: BUSINESS_LINE.mid, ring: BUSINESS_LINE.to },
} as const;
