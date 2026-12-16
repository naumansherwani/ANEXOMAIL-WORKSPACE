/**
 * Business Premium look: pure logic (no React, no network, no storage, no import from the Hub lane).
 *
 * His word, 17 Dec 2026 02:34 PKT, on the colour chooser (demo v3, AWAM-PREMIUM-C4-C5-DEMO-17DEC): "Carbon & Copper ... YEH WALA APPROVED HAAN HAI
 * MERI YEH CODES LIKHO, BAKI KE PACKAGE PLAN KE COLORS KO NO TOUCH KERO". So Carbon and Copper is the Business Premium colour, and Basic, Pro,
 * Business, Business Pro and Business Max keep their own colours untouched (basic-pro-skin-pure.ts, business-skin-pure.ts, max-skin-pure.ts).
 *
 * What this module is: a COLOUR TOKEN OVERRIDE (custom properties only) scoped to one body attribute that is set ONLY for the business_premium
 * plan (the pattern of max-skin-pure.ts and business-skin-pure.ts, copied, not imported). Values copied from the approved demo:
 * carbon ground #0B0C0D / #141618, copper #CF7A45, light copper #F2C2A0, deep copper #7E4022, text #EEEAE6 and #A9A39D.
 * The Premium signature of the demo: its own serif headings (Cormorant Garamond, loaded only for Premium), the carbon weave on the ground, the
 * copper line under the top bar, and the hallmark seal (premium-seal, used by the Premium screens). No widget file is edited, no word changes,
 * NO technology sentence or claim is added. Motion stops with Reduce motion and with his own Settings switches.
 */
import { isPremiumPlan } from "./plan-surface";

/** The body attribute (the same one every package look uses; its value names the plan). */
export const PREMIUM_SKIN_ATTR = "data-axplan";
export const PREMIUM_SKIN_VALUE = "business_premium";

/** True only for business_premium. Every other plan (Max, Business Pro, Business, Pro, Basic, junk) is untouched. */
export function isPremiumSkin(plan: unknown): boolean {
  return typeof plan === "string" && isPremiumPlan(plan) && plan === PREMIUM_SKIN_VALUE;
}

/** The approved Carbon and Copper colours (his 17 Dec 2026 02:34 word). */
export const PREMIUM_COPPER = { deep: "#7E4022", core: "#CF7A45", light: "#F2C2A0" } as const;
export const PREMIUM_CARBON = { ground: "#0B0C0D", raised: "#141618", panel: "#1A1C1F", side: "#08090A" } as const;

export const PREMIUM_SKIN_TOKENS: Readonly<Record<string, string>> = {
  "--background": PREMIUM_CARBON.ground,
  "--foreground": "#EEEAE6",
  "--card": "rgba(19,21,23,.88)",
  "--card-foreground": "#EEEAE6",
  "--popover": PREMIUM_CARBON.raised,
  "--popover-foreground": "#EEEAE6",
  "--secondary": PREMIUM_CARBON.panel,
  "--muted": PREMIUM_CARBON.panel,
  "--accent": PREMIUM_CARBON.panel,
  "--surface-2": PREMIUM_CARBON.panel,
  "--border": "rgba(207,122,69,.2)",
  "--input": "rgba(207,122,69,.26)",
  "--primary": PREMIUM_COPPER.core,
  "--primary-foreground": "#140C08",
  "--muted-foreground": "#A9A39D",
  "--ring": PREMIUM_COPPER.light,
  // PM-LOOK-1 (his 17 Dec 04:28 word: look at every sidebar section like a CEO, fix any loophole): the plan label and the
  // device line wore the cyan accent of the default look; on Premium the accent is the light copper of the clock.
  "--cyan-accent": PREMIUM_COPPER.light,
  "--sidebar": PREMIUM_CARBON.side,
  "--sidebar-border": "rgba(207,122,69,.18)",
  "--sidebar-accent": "rgba(207,122,69,.16)",
  "--sidebar-accent-foreground": "#FFFFFF",
  "--sidebar-foreground": "#EEEAE6",
};

/** The serif of the Premium headings (Google Fonts, the same host the site already uses for Inter; loaded only when the Premium look is on). */
export const PREMIUM_HEADING_FONT_URL = "https://fonts.googleapis.com/css2?family=Cormorant+Garamond:wght@500;600;700&display=swap";
export const PREMIUM_HEADING_FAMILY = '"Cormorant Garamond",Georgia,"Times New Roman",serif';

/** The user's own switches (Settings > Appearance: graphics off, calm, no motion, reduced) stop the copper line, as they do for the Max light. */
export const PREMIUM_OFF_SWITCHES = [`html[data-ax-fx="off"]`, `html[data-ax-calm]`, `html[data-ax-motion="none"]`, `html[data-ax-motion="reduced"]`] as const;

const SCOPE = `body[${PREMIUM_SKIN_ATTR}="${PREMIUM_SKIN_VALUE}"]`;
const TOPLINE = "[data-ax-topbar]";

/** The copper line of the approved demo (deep copper, copper, light copper, copper, deep copper). */
export const PREMIUM_EDGE = `linear-gradient(90deg,transparent,${PREMIUM_COPPER.deep} 12%,${PREMIUM_COPPER.core} 40%,${PREMIUM_COPPER.light} 50%,${PREMIUM_COPPER.core} 60%,${PREMIUM_COPPER.deep} 88%,transparent)`;

/**
 * The carbon weave (the diagonal stripes) is REMOVED by his word, 17 Dec 2026 03:40 PKT: "SIRF DHAARIYAN KO REMOVE KERNE KA BOLA THA".
 * Everything else of the approved Carbon and Copper demo stays: colours, the moving copper line and the shimmer across the top bar.
 * Kept as an empty value so no caller breaks.
 */
export const PREMIUM_WEAVE = "none";

/** The shimmer of the approved demo: one soft copper sheen that sweeps across the top bar (demo .top::before, 11 s). */
export const PREMIUM_SHEEN = "linear-gradient(105deg,transparent 40%,rgba(207,122,69,.07) 50%,transparent 60%)";

/**
 * The whole stylesheet: the token block, the carbon ground with a soft copper corner glow drawn BEHIND the page (no stripes), the copper line under the top bar
 * (it travels slowly, like the demo, and stands still under Reduce motion or his switches), the serif headings, and the rail icon tiles.
 */
export function premiumSkinCss(): string {
  const tokens = Object.entries(PREMIUM_SKIN_TOKENS)
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  return [
    `${SCOPE}{${tokens}}`,
    `html:has(${SCOPE}){background:${PREMIUM_CARBON.ground}}`,
    `html:has(${SCOPE}){background:linear-gradient(180deg,${PREMIUM_CARBON.raised} 0%,${PREMIUM_CARBON.ground} 40%) fixed}`,
    `${SCOPE}{background:transparent}`,
    `${SCOPE}::before{content:"";position:fixed;inset:0;z-index:-1;pointer-events:none;background:radial-gradient(1100px 520px at 85% -12%,rgba(207,122,69,.12),transparent 62%),radial-gradient(800px 460px at -10% 112%,rgba(207,122,69,.07),transparent 60%)}`,
    `${SCOPE} ${TOPLINE}{position:relative;isolation:isolate}`,
    `${SCOPE} ${TOPLINE}::before{content:"";position:absolute;inset:0;z-index:-1;pointer-events:none;background:${PREMIUM_SHEEN};background-size:250% 100%;animation:axpm-sheen 11s ease-in-out infinite}`,
    `@keyframes axpm-sheen{0%,20%{background-position:120% 0}80%,100%{background-position:-120% 0}}`,
    `${SCOPE} ${TOPLINE}::after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:2px;z-index:3;pointer-events:none;background:${PREMIUM_EDGE};background-size:200% 100%;animation:axpm-edge 9s linear infinite}`,
    `@keyframes axpm-edge{from{background-position:0 0}to{background-position:-200% 0}}`,
    `@media (prefers-reduced-motion:reduce){${SCOPE} ${TOPLINE}::after,${SCOPE} ${TOPLINE}::before{animation:none}}`,
    ...PREMIUM_OFF_SWITCHES.map((s) => `${s} ${SCOPE} ${TOPLINE}::after,${s} ${SCOPE} ${TOPLINE}::before{animation:none}`),
    `${SCOPE} h1,${SCOPE} h2,${SCOPE} .ax-display,${SCOPE} .ax-title{font-family:${PREMIUM_HEADING_FAMILY};letter-spacing:-.005em}`,
    `${SCOPE} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(145deg,var(--c1),var(--c2));color:#fff;box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}`,
    `${SCOPE} .axmx-tile svg{width:17px;height:17px;stroke-width:1.7}`,
    `${SCOPE} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${SCOPE} .axmx-tile-lg svg{width:20px;height:20px}`,
    // his 17 Dec 2026 04:10 word: the small warm amber status text on the dark bar (domain and Finish setup) a slightly brighter tint so it reads sharp on every monitor
    `${SCOPE} .ax-status.text-warning{color:${PREMIUM_STATUS_AMBER}}`,
    `${SCOPE} .ax-status .text-primary{color:${PREMIUM_COPPER.light}}`,
    premiumRailCss(),
  ].join("\n");
}

/**
 * SIDEBAR EDGE LIGHT of Business Premium (his 17 Dec 2026 04:07 word: "YEH CODES LIKHO JALDI SE YEH APROVED HAI", demo v5).
 * The founder sidebar pattern (founder-web/src/cinema.css .sb::after, read only, copied as a pattern, never imported): a 2 px line on the
 * sidebar edge with a bright near-white point travelling down and back, its colour changing through the Premium family
 * (champagne, copper, rose gold, bronze), with a soft glow. Its own switch in Settings > Appearance (Sidebar light, default on);
 * his animation switches and the system Reduce motion stop it. The coloured rail icons stay exactly as they are.
 */
/** Brighter warm amber for the small status text on the dark bar (his 04:10 word); about 11:1 contrast on carbon. */
export const PREMIUM_STATUS_AMBER = "#F7C98A";
export const PREMIUM_RAIL = "[data-ax-rail]";
export const PREMIUM_RAIL_SCROLL = "[data-ax-rail-scroll]";
export const PREMIUM_RAIL_LIGHT_ATTR = "data-axpm-rail";
export const PREMIUM_RAIL_COLOURS = ["#F7E3CF", "#F2C2A0", "#CF7A45", "#F0C7B8", "#D9A08B", "#E2A877", "#B4733F"] as const;
/** Scroll bar of the sidebar only (his 04:07 word: the scroll bar only on the sidebar side): carbon black track, light golden sand thumb. */
export const PREMIUM_RAIL_SCROLLBAR = { track: "#0B0C0D", thumb: "#CDB48A", from: "#E3CDA4", to: "#B99A6B", hover: "#E8D5B0" } as const;

// Dark-room comfort (his 17 Dec 04:19 word): the edge light and the dot stay, only softer:
// line opacity .62 (was .95), glow 8px at about a third strength (was 14px at two thirds),
// the dot ring smaller and fainter. Colours, speed, path and switches are unchanged.
export function premiumRailCss(): string {
  const R = `html:not([${PREMIUM_RAIL_LIGHT_ATTR}="off"]) ${SCOPE} ${PREMIUM_RAIL}`;
  const S = `${SCOPE} ${PREMIUM_RAIL_SCROLL}`;
  const sb = PREMIUM_RAIL_SCROLLBAR;
  return [
    `@property --axpm1{syntax:'<color>';inherits:true;initial-value:#F7E3CF}`,
    `@property --axpm2{syntax:'<color>';inherits:true;initial-value:#F2C2A0}`,
    `@property --axpmg{syntax:'<color>';inherits:true;initial-value:rgba(242,194,160,.32)}`,
    `@keyframes axpm-rail{0%{background-position:0 0,0 0;--axpm1:#F7E3CF;--axpm2:#F2C2A0;--axpmg:rgba(242,194,160,.32)}30%{--axpm1:#F2C2A0;--axpm2:#CF7A45;--axpmg:rgba(207,122,69,.34)}55%{--axpm1:#F0C7B8;--axpm2:#D9A08B;--axpmg:rgba(217,160,139,.34)}100%{background-position:0 100%,0 0;--axpm1:#E2A877;--axpm2:#B4733F;--axpmg:rgba(180,115,63,.34)}}`,
    `${SCOPE} ${PREMIUM_RAIL}{position:relative;isolation:isolate}`,
    `${R}::after{content:"";position:absolute;right:0;top:0;bottom:0;width:2px;z-index:2;pointer-events:none;opacity:.62;background:linear-gradient(180deg,transparent,#FFF6EC 30%,var(--axpm1) 45%,var(--axpm2) 70%,transparent) 0 0/100% 26% no-repeat,linear-gradient(180deg,transparent 0%,#7E4022 18%,var(--axpm2) 50%,#7E4022 82%,transparent 100%);box-shadow:0 0 8px var(--axpmg),0 0 2px var(--axpm2);animation:axpm-rail 4s ease-in-out infinite alternate}`,
    `@media (prefers-reduced-motion:reduce){${SCOPE} ${PREMIUM_RAIL}::after{animation:none}}`,
    ...PREMIUM_OFF_SWITCHES.map((x) => `${x} ${SCOPE} ${PREMIUM_RAIL}::after{animation:none}`),
    `${SCOPE} .axpm-dot{animation:axpm-pulse 2s ease-out infinite}`,
    `@keyframes axpm-pulse{0%{box-shadow:0 0 0 0 rgba(207,122,69,.32)}70%{box-shadow:0 0 0 5px rgba(207,122,69,0)}100%{box-shadow:0 0 0 0 rgba(207,122,69,0)}}`,
    `@media (prefers-reduced-motion:reduce){${SCOPE} .axpm-dot{animation:none}}`,
    ...PREMIUM_OFF_SWITCHES.map((x) => `${x} ${SCOPE} .axpm-dot{animation:none}`),
    `${S}{scrollbar-width:thin;scrollbar-color:${sb.thumb} ${sb.track}}`,
    `${S}::-webkit-scrollbar{width:8px}`,
    `${S}::-webkit-scrollbar-track{background:${sb.track}}`,
    `${S}::-webkit-scrollbar-thumb{background:linear-gradient(180deg,${sb.from},${sb.to});border-radius:8px;border:2px solid ${sb.track}}`,
    `${S}::-webkit-scrollbar-thumb:hover{background:${sb.hover}}`,
  ].join("\n");
}

/** The ambient edge colours of Business Premium (src/lib/fx.ts PLAN_ORB reads these). */
export const PREMIUM_ORB = { core: PREMIUM_COPPER.core, glow: PREMIUM_COPPER.light, ring: PREMIUM_COPPER.deep } as const;
