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
 *
 * REFINED BY HIS WORD, 17 Dec 2026 03:21 PKT (his live photo): "THE COLORS ARE SHIT PREMIUM KE YEH AJEEB SI LINES AUR TEXT ATA HAI ... YEH
 * SASTA FEEL DAITA HAIN ... LIVE CHORME MAIN DEKHO KHUDI FAISLA KERO". Seen in my own live Chrome tab: the carbon weave was drawn OVER the
 * page (fixed layer), so diagonal lines ran through the greeting, the buttons and every card; the moving orange line crossed the whole top
 * bar; the copper was a loud saturated orange; the rail tiles were rainbow; the plan label stayed cyan. My decision (quiet luxury, the
 * family stays Carbon and Copper): NO weave, NO moving line (one still hairline), a muted copper used only as a fine accent, neutral hairline
 * borders, one-colour rail tiles (graphite with a copper icon), the plan label and the edge glow in copper. History kept: the first values
 * were copper #CF7A45 / #F2C2A0 / #7E4022 on carbon #0B0C0D.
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
export const PREMIUM_COPPER = { deep: "#5E3A22", core: "#B98157", light: "#E2C4A2" } as const;
export const PREMIUM_CARBON = { ground: "#0A0A0B", raised: "#111113", panel: "#17171A", side: "#08080A" } as const;

export const PREMIUM_SKIN_TOKENS: Readonly<Record<string, string>> = {
  "--background": PREMIUM_CARBON.ground,
  "--foreground": "#ECE7E1",
  "--card": "rgba(20,20,22,.92)",
  "--card-foreground": "#ECE7E1",
  "--popover": PREMIUM_CARBON.raised,
  "--popover-foreground": "#ECE7E1",
  "--secondary": PREMIUM_CARBON.panel,
  "--muted": PREMIUM_CARBON.panel,
  "--accent": PREMIUM_CARBON.panel,
  "--surface-2": PREMIUM_CARBON.panel,
  "--border": "rgba(255,255,255,.07)",
  "--input": "rgba(255,255,255,.1)",
  "--primary": PREMIUM_COPPER.core,
  "--primary-foreground": "#120B06",
  "--muted-foreground": "#9C968F",
  "--cyan-accent": PREMIUM_COPPER.light,
  "--ring": PREMIUM_COPPER.light,
  "--sidebar": PREMIUM_CARBON.side,
  "--sidebar-border": "rgba(255,255,255,.06)",
  "--sidebar-accent": "rgba(185,129,87,.12)",
  "--sidebar-accent-foreground": "#F3EEE8",
  "--sidebar-foreground": "#D9D3CC",
};

/** The serif of the Premium headings (Google Fonts, the same host the site already uses for Inter; loaded only when the Premium look is on). */
export const PREMIUM_HEADING_FONT_URL = "https://fonts.googleapis.com/css2?family=Cormorant+Garamond:wght@500;600;700&display=swap";
export const PREMIUM_HEADING_FAMILY = '"Cormorant Garamond",Georgia,"Times New Roman",serif';

/** The user's own switches (Settings > Appearance: graphics off, calm, no motion, reduced) stop the copper line, as they do for the Max light. */
export const PREMIUM_OFF_SWITCHES = [`html[data-ax-fx="off"]`, `html[data-ax-calm]`, `html[data-ax-motion="none"]`, `html[data-ax-motion="reduced"]`] as const;

const SCOPE = `body[${PREMIUM_SKIN_ATTR}="${PREMIUM_SKIN_VALUE}"]`;
const TOPLINE = "[data-ax-topbar]";

/** One still copper hairline under the top bar (no motion: the moving line felt cheap, his 03:21 word). */
export const PREMIUM_EDGE = `linear-gradient(90deg,transparent,${PREMIUM_COPPER.deep} 18%,${PREMIUM_COPPER.core} 50%,${PREMIUM_COPPER.deep} 82%,transparent)`;

/** The weave is RETIRED (it was drawn over the text). Kept as an empty value so no caller breaks. */
export const PREMIUM_WEAVE = "none";

/**
 * The whole stylesheet: the token block, a plain carbon ground with one faint warm light in the top corner (drawn BEHIND the page, z-index -1,
 * so nothing ever crosses text), a still copper hairline under the top bar, serif display headings in solid ivory, one-colour rail tiles.
 */
export function premiumSkinCss(): string {
  const tokens = Object.entries(PREMIUM_SKIN_TOKENS)
    .map(([k, v]) => `${k}:${v}`)
    .join(";");
  return [
    `${SCOPE}{${tokens}}`,
    `html:has(${SCOPE}){background:${PREMIUM_CARBON.ground}}`,
    `${SCOPE}{background:transparent}`,
    `${SCOPE}::before{content:"";position:fixed;inset:0;z-index:-1;pointer-events:none;background:radial-gradient(900px 420px at 88% -14%,rgba(185,129,87,.07),transparent 64%)}`,
    `${SCOPE} ${TOPLINE}{position:relative}`,
    `${SCOPE} ${TOPLINE}::after{content:"";position:absolute;left:0;right:0;bottom:-1px;height:1px;z-index:3;pointer-events:none;background:${PREMIUM_EDGE};opacity:.7}`,
    `@media (prefers-reduced-motion:reduce){${SCOPE} ${TOPLINE}::after{animation:none}}`,
    ...PREMIUM_OFF_SWITCHES.map((s) => `${s} ${SCOPE} ${TOPLINE}::after{animation:none}`),
    `${SCOPE} .ax-display{font-family:${PREMIUM_HEADING_FAMILY};font-weight:600;letter-spacing:-.01em;color:#F3EEE8}`,
    `${SCOPE} h2:not(.ax-display),${SCOPE} .ax-title{font-family:${PREMIUM_HEADING_FAMILY};font-weight:600;letter-spacing:0}`,
    `${SCOPE} .axmx-tile{width:24px;height:24px;border-radius:7px;display:inline-grid;place-items:center;flex:none;background:linear-gradient(160deg,#1E1E21,#141416);color:${PREMIUM_COPPER.light};border:1px solid rgba(226,196,162,.14);box-shadow:none}`,
    `${SCOPE} .axmx-tile svg{width:16px;height:16px;stroke-width:1.6}`,
    `${SCOPE} .axmx-tile-lg{width:32px;height:32px;border-radius:9px}`,
    `${SCOPE} .axmx-tile-lg svg{width:19px;height:19px}`,
  ].join("\n");
}

/** The ambient edge colours of Business Premium (src/lib/fx.ts PLAN_ORB reads these). */
export const PREMIUM_ORB = { core: PREMIUM_COPPER.core, glow: PREMIUM_COPPER.light, ring: PREMIUM_COPPER.deep } as const;
