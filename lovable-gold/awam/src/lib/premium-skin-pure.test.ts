import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { PREMIUM_COPPER, PREMIUM_CARBON, PREMIUM_SKIN_TOKENS, PREMIUM_ORB, isPremiumSkin, premiumSkinCss } from "./premium-skin-pure";
import { BUSINESS_SKIN_TOKENS } from "./business-skin-pure";
import { MAX_SKIN_TOKENS } from "./max-skin-pure";
import { PLAN_ORB } from "./fx";
import { analyticsTabVisible, surfaceDenial } from "./plan-surface";

describe("Business Premium look: Carbon and Copper (his 17 Dec 2026 02:34 word)", () => {
  test("only business_premium wears it", () => {
    expect(isPremiumSkin("business_premium")).toBe(true);
    for (const p of ["business_max", "business_pro", "business", "pro", "basic", "", null, undefined, 7]) expect(isPremiumSkin(p)).toBe(false);
  });
  test("the approved colours of the chooser", () => {
    expect(PREMIUM_COPPER).toEqual({ deep: "#7E4022", core: "#CF7A45", light: "#F2C2A0" });
    expect(PREMIUM_CARBON.ground).toBe("#0B0C0D");
    expect(PREMIUM_SKIN_TOKENS["--primary"]).toBe("#CF7A45");
    expect(PREMIUM_SKIN_TOKENS["--background"]).toBe("#0B0C0D");
    expect(PLAN_ORB["business_premium"]).toMatchObject({ core: PREMIUM_ORB.core, glow: PREMIUM_ORB.glow, ring: PREMIUM_ORB.ring });
  });
  test("the other packages' colours are untouched (his word: NO TOUCH)", () => {
    expect(BUSINESS_SKIN_TOKENS.business["--primary"]).toBe("#4a76c4");
    expect(MAX_SKIN_TOKENS["--primary"]).toBe("#2F6FD0");
    expect(PLAN_ORB["basic"]).toMatchObject({ core: "#6366F1", glow: "#A5B4FC" });
    expect(PLAN_ORB["pro"]).toMatchObject({ core: "#3E7BFA", glow: "#8FB8FF" });
    expect(PLAN_ORB["business_max"]).toMatchObject({ core: "#2F6FD0", glow: "#5FA8FF", ring: "#FFAA46", layers: 5 });
  });
  test("every rule is scoped to the Premium attribute; motion stops with Reduce motion and his switches; serif headings", () => {
    const css = premiumSkinCss();
    for (const rule of css.split("\n")) {
      if (rule.startsWith("@keyframes")) continue;
      // a CSS @property can not be scoped by nature; only the three Premium sidebar-light colours are declared, nothing is painted by them
      if (rule.startsWith("@property --axpm")) continue;
      expect(rule.includes('body[data-axplan="business_premium"]')).toBe(true);
    }
    expect(css).toContain("prefers-reduced-motion:reduce");
    expect(css).toContain('html[data-ax-motion="none"]');
    expect(css).toContain("Cormorant Garamond");
    // his 03:40 word: ONLY the stripes go; the moving copper line and the shimmer of the demo stay
    expect(css).not.toContain("repeating-linear-gradient");
    expect(css).toContain("@keyframes axpm-edge");
    expect(css).toContain("@keyframes axpm-sheen");
    expect(css).toContain("position:fixed;inset:0;z-index:-1");
  });
  test("the wiring: AppShell mounts it only for Premium, the greeting gets the art", () => {
    const shell = readFileSync("src/components/app/AppShell.tsx", "utf8");
    expect(shell).toContain("{premiumLook ? <PremiumSkin /> : null}");
    expect(shell).toContain("const premiumLook = isPremiumSkin(billed);");
    expect(readFileSync("src/components/app/dashboard/Greeting.tsx", "utf8")).toContain("isPremiumSkin(billed) ? <GreetingIcon");
  });
});

describe("Analytics tabs follow the package (strict tier isolation; Basic saw every tab before 17 Dec 2026)", () => {
  const u = (plan: string) => ({ workspace_plan: plan, account_kind: "business" });
  test("Basic sees only Response debt", () => {
    for (const t of ["/app/analytics/threads", "/app/analytics/deep-work", "/app/analytics/leaks", "/app/analytics/team", "/app/analytics/meeting-cost"]) {
      expect(analyticsTabVisible(t, u("basic"))).toBe(false);
    }
    expect(analyticsTabVisible("/app/analytics", u("basic"))).toBe(true);
  });
  test("Pro adds Thread economics and Deep work; Business adds the company reports; Meeting cost only Premium and Max", () => {
    expect(analyticsTabVisible("/app/analytics/threads", u("pro"))).toBe(true);
    expect(analyticsTabVisible("/app/analytics/team", u("pro"))).toBe(false);
    expect(analyticsTabVisible("/app/analytics/team", u("business"))).toBe(true);
    expect(analyticsTabVisible("/app/analytics/meeting-cost", u("business_pro"))).toBe(false);
    expect(analyticsTabVisible("/app/analytics/meeting-cost", u("business_premium"))).toBe(true);
    expect(analyticsTabVisible("/app/analytics/meeting-cost", u("business_max"))).toBe(true);
  });
  test("a typed Meeting cost address on another package gets the one plain line", () => {
    const opts = { founder: false, founderHost: false, aiHost: false, kind: "business" as const };
    expect(surfaceDenial("/app/analytics/meeting-cost", { ...opts, plan: "business_pro" })?.title).toBe("This page is not part of your plan");
    expect(surfaceDenial("/app/analytics/meeting-cost", { ...opts, plan: "business_premium" })).toBeNull();
  });
});
