/**
 * Basic and Pro look: pure logic (no React, no network, no storage, no import from the Hub lane).
 *
 * His word, 16 Dec 2026 03:44 PKT: Basic and Pro are made GREEN first, because their colours are DIFFERENT, and they get
 * the approved demo v2 look (HUB-DOMAIN-SETUP-RENAME-DEMO-APPROVED-PRESERVE-16DEC); after them Business and Business Pro,
 * whose colours are the same line colours (src/lib/business-skin-pure.ts, kept intact).
 *
 * What this module is: the same STRUCTURE as the approved demo v2 and the Business look (static ground with a soft
 * corner glow, glass cards, the header's bottom line, the coloured rail icon tiles of the Max look), painted in each
 * package's OWN LOCKED colours. A COLOUR TOKEN OVERRIDE only (custom properties), scoped to one body attribute; no widget
 * file is edited, no word changes, no feature changes, nothing moves, NO technology sentence or claim.
 *
 * LOCKED COLOURS, his word 16 Dec 2026 04:16 PKT, picked from the colour demo
 * (docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-COLOURS-DEMO-APPROVED-PRESERVE-16DEC.html):
 *   Pro   = option B, Hub navy with a clean blue line (ground #060B19 / #0A1730 / #0F3460, line #3E7BFA / #8FB8FF / #E6EEFF)
 *   Basic = option C, graphite and indigo           (ground #0E1014 / #14171D / #1C2130, line #6366F1 / #A5B4FC / #E0E7FF)
 * The first draft of the same morning (Basic blue #3B82F6 / #60A5FA / #BFDBFE on #050B1C, Pro violet #8B5CF6 / #A78BFA /
 * #DDD6FE on #0B0619) was rejected by his word at 04:00 and is kept here only as history.
 */

/** The body attribute (the same one the Max and Business looks use; its value names the plan). */
import { isBasicProSkinPlan } from "./plan-surface";

export const BASIC_PRO_SKIN_ATTR = "data-axplan";

/** The only plans that wear this look. */
export const BASIC_PRO_SKIN_PLANS = ["basic", "pro"] as const;
export type BasicProSkinPlan = (typeof BASIC_PRO_SKIN_PLANS)[number];

/** True only for basic and pro. Business, Business Pro, Premium, Max and junk are untouched. */
export function isBasicProSkin(plan: unknown): plan is BasicProSkinPlan {
  return isBasicProSkinPlan(plan);
}

/**
 * Whether the look is put on: only for a Basic or Pro account that really has its plan. An account that has not chosen a
 * plan yet is billed as basic only for the old feature gates (plan-surface.ts E20) and shows "Choose your plan"; it keeps
 * the plain look, so nobody is shown a package he did not take.
 */
export function wearsBasicProSkin(plan: unknown, copyName: unknown): plan is BasicProSkinPlan {
  return isBasicProSkin(plan) && copyName !== "Choose your plan";
}

/** Each package its own line: core, light, and a pale end (the demo v2 line pattern). LOCKED by his word 16 Dec 2026 04:16. */
export const BASIC_PRO_LINE = {
  basic: { from: "#6366F1", mid: "#A5B4FC", to: "#E0E7FF" },
  pro: { from: "#3E7BFA", mid: "#8FB8FF", to: "#E6EEFF" },
} as const;

/** Each package its own static ground (the demo v2 ground shape). LOCKED by his word 16 Dec 2026 04:16. */
export const BASIC_PRO_GROUND = {
  basic: { top: "#0E1014", mid: "#14171D", bottom: "#1C2130", glow: "129,140,248" },
  pro: { top: "#060B19", mid: "#0A1730", bottom: "#0F3460", glow: "120,170,255" },
} as const;

/** The rest of each palette, exactly the values of the chosen demo option (B for Pro, C for Basic). */
export const BASIC_PRO_SURFACE = {
  basic: { card: "rgba(24,27,36,.7)", border: "rgba(200,205,230,.12)", input: "rgba(200,205,230,.18)", panel: "#1A1E29", side: "#0C0E12", ink: "#ECEEF3", mute: "#A3A9B8" },
  pro: { card: "rgba(12,22,46,.62)", border: "rgba(160,200,255,.16)", input: "rgba(160,200,255,.22)", panel: "#0F2347", side: "#070E20", ink: "#E8EEF9", mute: "#9FB3D6" },
} as const;

/** The ambient edge colours of the two plans (src/lib/fx.ts PLAN_ORB reads these): the locked line colours. */
export const BASIC_PRO_ORB = {
  basic: { core: BASIC_PRO_LINE.basic.from, glow: BASIC_PRO_LINE.basic.mid },
  pro: { core: BASIC_PRO_LINE.pro.from, glow: BASIC_PRO_LINE.pro.mid },
} as const;

function tokensFor(plan: BasicProSkinPlan): Readonly<Record<string, string>> {
  const l = BASIC_PRO_LINE[plan];
  const g = BASIC_PRO_GROUND[plan];
  const v = BASIC_PRO_SURFACE[plan];
  return {
    "--background": g.top,
    "--foreground": v.ink,
    "--card": v.card,
    "--card-foreground": v.ink,
    "--popover": g.mid,
    "--popover-foreground": v.ink,
    "--secondary": v.panel,
    "--muted": v.panel,
    "--accent": v.panel,
    "--surface-2": v.panel,
    "--border": v.border,
    "--input": v.input,
    "--primary": l.from,
    "--primary-foreground": "#fff",
    "--muted-foreground": v.mute,
    "--ring": l.mid,
    "--sidebar": v.side,
    "--sidebar-border": v.border,
    "--sidebar-accent": `rgba(${g.glow},.16)`,
    "--sidebar-accent-foreground": "#fff",
    "--sidebar-foreground": v.ink,
  };
}

/** Each package its own block (his word: their colours are different; locked 16 Dec 2026 04:16). */
export const BASIC_PRO_SKIN_TOKENS: Readonly<Record<BasicProSkinPlan, Readonly<Record<string, string>>>> = {
  basic: tokensFor("basic"),
  pro: tokensFor("pro"),
};

/** The top bar of the app shell (AppShell already marks its header with this attribute). */
const TOPLINE = "[data-ax-topbar]";

function scope(plan: BasicProSkinPlan): string {
  return `body[${BASIC_PRO_SKIN_ATTR}="${plan}"]`;
}

/**
 * The whole stylesheet for one plan: its token block, the static ground with a soft corner glow and bottom glow in the
 * package's colour, the header's bottom line in the package's line colours, and the coloured rail icon tile rule
 * (the approved Max tiles, drawn by the shared MaxTile component). Nothing animates.
 */
export function basicProSkinCss(plan: BasicProSkinPlan): string {
  const s = scope(plan);
  const l = BASIC_PRO_LINE[plan];
  const g = BASIC_PRO_GROUND[plan];
  const tokens = Object.entries(BASIC_PRO_SKIN_TOKENS[plan])
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  const ground = `linear-gradient(180deg,${g.top} 0%,${g.mid} 48%,${g.bottom} 100%)`;
  const line = `linear-gradient(90deg,transparent,${l.from} 20%,${l.mid} 50%,${l.to} 80%,transparent)`;
  return [
    `${s}{${tokens}}`,
    `html:has(${s}){background:${g.top}}`,
    `${s}{background:${ground} fixed}`,
    `${s}::before{content:"";position:fixed;inset:0;z-index:0;pointer-events:none;background:radial-gradient(55% 45% at 94% 0%,rgba(${g.glow},.22),transparent 62%),radial-gradient(64% 40% at 90% 100%,rgba(${g.glow},.12),transparent 68%),radial-gradient(78% 36% at 42% 100%,rgba(${g.glow},.14),transparent 72%)}`,
    `${s} ${TOPLINE}{position:relative}`,
    `${s} ${TOPLINE}::after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:2px;z-index:3;pointer-events:none;background:${line}}`,
    `${s} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}`,
    `${s} .axmx-tile svg{width:17px;height:17px;stroke-width:1.7}`,
    `${s} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${s} .axmx-tile-lg svg{width:20px;height:20px}`,
  ].join("\n");
}
