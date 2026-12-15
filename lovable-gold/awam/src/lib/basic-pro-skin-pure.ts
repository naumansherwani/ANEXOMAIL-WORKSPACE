/**
 * Basic and Pro look: pure logic (no React, no network, no storage, no import from the Hub lane).
 *
 * His word, 16 Dec 2026 03:44 PKT: Basic and Pro are made GREEN first, because their colours are DIFFERENT, and they get
 * the approved demo v2 look (HUB-DOMAIN-SETUP-RENAME-DEMO-APPROVED-PRESERVE-16DEC); after them Business and Business Pro,
 * whose colours are the same line colours (src/lib/business-skin-pure.ts, kept intact).
 *
 * What this module is: the same STRUCTURE as the approved demo v2 and the Business look (static dark ground with a soft
 * corner glow, glass cards, the header's bottom line, the coloured rail icon tiles of the Max look), painted in each
 * package's OWN colours: Basic blue (#3B82F6 / #60A5FA, the colours Basic already wears in src/lib/fx.ts PLAN_ORB) and
 * Pro violet (#8B5CF6 / #A78BFA, likewise). A COLOUR TOKEN OVERRIDE only (custom properties), scoped to one body
 * attribute; no widget file is edited, no word changes, no feature changes, nothing moves, NO technology sentence or claim.
 * The two plans keep their own token block, so one can change later without touching the other.
 */

/** The body attribute (the same one the Max and Business looks use; its value names the plan). */
export const BASIC_PRO_SKIN_ATTR = "data-axplan";

/** The only plans that wear this look. */
export const BASIC_PRO_SKIN_PLANS = ["basic", "pro"] as const;
export type BasicProSkinPlan = (typeof BASIC_PRO_SKIN_PLANS)[number];

/** True only for basic and pro. Business, Business Pro, Premium, Max and junk are untouched. */
export function isBasicProSkin(plan: unknown): plan is BasicProSkinPlan {
  return plan === "basic" || plan === "pro";
}

/**
 * Whether the look is put on: only for a Basic or Pro account that really has its plan. An account that has not chosen a
 * plan yet is billed as basic only for the old feature gates (plan-surface.ts E20) and shows "Choose your plan"; it keeps
 * the plain look, so nobody is shown a package he did not take.
 */
export function wearsBasicProSkin(plan: unknown, copyName: unknown): plan is BasicProSkinPlan {
  return isBasicProSkin(plan) && copyName !== "Choose your plan";
}

/** Each package its own line: core, light, and a pale end (the demo v2 line pattern in the package's own colours). */
export const BASIC_PRO_LINE = {
  basic: { from: "#3B82F6", mid: "#60A5FA", to: "#BFDBFE" },
  pro: { from: "#8B5CF6", mid: "#A78BFA", to: "#DDD6FE" },
} as const;

/** Each package its own static ground (the demo v2 ground shape, tinted to the package). */
export const BASIC_PRO_GROUND = {
  basic: { top: "#050B1C", mid: "#0A1A3E", bottom: "#123A86", glow: "96,165,250" },
  pro: { top: "#0B0619", mid: "#1A0F3A", bottom: "#33207A", glow: "167,139,250" },
} as const;

function tokensFor(plan: BasicProSkinPlan): Readonly<Record<string, string>> {
  const l = BASIC_PRO_LINE[plan];
  const g = BASIC_PRO_GROUND[plan];
  const panel = plan === "basic" ? "#0E2350" : "#21144A";
  const side = plan === "basic" ? "#060D22" : "#0D0820";
  return {
    "--background": g.top,
    "--foreground": "#ECEFFA",
    "--card": plan === "basic" ? "rgba(12,26,58,.62)" : "rgba(28,16,60,.62)",
    "--card-foreground": "#ECEFFA",
    "--popover": g.mid,
    "--popover-foreground": "#ECEFFA",
    "--secondary": panel,
    "--muted": panel,
    "--accent": panel,
    "--surface-2": panel,
    "--border": `rgba(${g.glow},.18)`,
    "--input": `rgba(${g.glow},.24)`,
    "--primary": l.from,
    "--primary-foreground": "#fff",
    "--muted-foreground": plan === "basic" ? "#A9BDE0" : "#BDB2E6",
    "--ring": l.mid,
    "--sidebar": side,
    "--sidebar-border": `rgba(${g.glow},.18)`,
    "--sidebar-accent": `rgba(${g.glow},.16)`,
    "--sidebar-accent-foreground": "#fff",
    "--sidebar-foreground": "#ECEFFA",
  };
}

/** Each package its own block (his word: their colours are different). */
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
