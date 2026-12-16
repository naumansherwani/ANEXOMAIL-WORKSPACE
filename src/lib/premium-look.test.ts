import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import { defaultPremiumLook, parsePremiumLook, PREMIUM_LOOK_FEATURES } from "./premium-look-prefs";
import { premiumRailCss, premiumSkinCss, PREMIUM_RAIL_LIGHT_ATTR, PREMIUM_SKIN_TOKENS } from "./premium-skin-pure";
import { showDashClock, showPremiumDashClock } from "./plan-surface";

describe("Business Premium: clock, sidebar light, sidebar scroll bar (his 17 Dec 2026 04:07 word, demo v5)", () => {
  test("the Premium clock is only for Business Premium; the Basic clock rule is untouched", () => {
    expect(showPremiumDashClock("business_premium")).toBe(true);
    for (const p of ["basic", "pro", "business", "business_pro", "business_max", null]) expect(showPremiumDashClock(p)).toBe(false);
    expect(showDashClock("basic")).toBe(true);
    expect(showDashClock("business_premium")).toBe(false);
  });
  test("the sidebar light: founder pattern, Premium colours, its own switch, stops with motion settings", () => {
    const css = premiumRailCss();
    expect(css).toContain("@keyframes axpm-rail");
    expect(css).toContain("#FFF6EC 30%");
    // dark-room comfort: soft line and glow
    expect(css).toContain("opacity:.62");
    // PM-LOOK-1: the cyan accent of the default look is copper on Premium
    expect(PREMIUM_SKIN_TOKENS["--cyan-accent"]).toBe("#F2C2A0");
    expect(css).toContain("box-shadow:0 0 8px var(--axpmg)");
    expect(css).not.toContain("0 0 14px var(--axpmg)");
    expect(css).toContain("animation:axpm-rail 4s ease-in-out infinite alternate");
    for (const c of ["#F2C2A0", "#CF7A45", "#D9A08B", "#B4733F"]) expect(css).toContain(c);
    expect(css).toContain(`html:not([${PREMIUM_RAIL_LIGHT_ATTR}="off"])`);
    expect(css).toContain("prefers-reduced-motion:reduce");
    expect(css).toContain('html[data-ax-motion="none"]');
    expect(css).toContain('html[data-ax-motion="reduced"]');
    expect(premiumSkinCss()).toContain("@keyframes axpm-rail");
  });
  test("the golden sand scroll bar is on the sidebar only, never on the whole page", () => {
    const css = premiumRailCss();
    expect(css).toContain("[data-ax-rail-scroll]{scrollbar-width:thin;scrollbar-color:#CDB48A #0B0C0D}");
    expect(css).not.toMatch(/(^|\n)html\{scrollbar/);
    expect(css).not.toMatch(/(^|\n)::-webkit-scrollbar/);
  });
  test("the small amber status text is a brighter tint, only in the Premium look (his 04:10 word)", () => {
    const css = premiumSkinCss();
    expect(css).toContain('body[data-axplan="business_premium"] .ax-status.text-warning{color:#F7C98A}');
    expect(css).toContain('body[data-axplan="business_premium"] .ax-status .text-primary{color:#F2C2A0}');
  });
  test("the switch defaults on and a damaged value stays on", () => {
    expect(defaultPremiumLook().railLight).toBe(true);
    expect(parsePremiumLook("{bad").railLight).toBe(true);
    expect(parsePremiumLook('{"railLight":false}').railLight).toBe(false);
    expect(PREMIUM_LOOK_FEATURES[0]!.label).toBe("Sidebar light");
  });
  test("wiring: rail marked, clock mounted for Premium, settings mounted, coloured tiles kept", () => {
    const shell = readFileSync("src/components/app/AppShell.tsx", "utf8");
    expect(shell).toContain('data-ax-rail=""');
    expect(shell).toContain('data-ax-rail-scroll=""');
    expect(shell).toContain("const railTiled = planTiled || premiumLook;");
    const g = readFileSync("src/components/app/dashboard/Greeting.tsx", "utf8");
    expect(g).toContain("isPremiumSkin(billed) && showPremiumDashClock(billed) ?");
    expect(readFileSync("src/routes/app.settings.appearance.tsx", "utf8")).toContain("<PremiumLookSettings />");
    expect(readFileSync("src/components/app/PremiumSkin.tsx", "utf8")).toContain("paintPremiumLook(readPremiumLook());");
  });
});
