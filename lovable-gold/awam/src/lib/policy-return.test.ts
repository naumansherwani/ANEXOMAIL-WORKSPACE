import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { returnTarget, safeReturn } from "./policy-return";

const r = (p: string) => readFileSync(join(import.meta.dir, "..", p), "utf8");

describe("policy link and back button (his 14 Dec 02:16 word)", () => {
  test("only an internal path of this site may be the way back", () => {
    expect(safeReturn("/plans")).toBe("/plans");
    expect(safeReturn("/")).toBe("/");
    expect(safeReturn("/app/billing")).toBe("/app/billing");
    for (const bad of ["//evil.com", "https://evil.com", "javascript:alert(1)", "/a/../b", "\\\\x", "", "/billing-policy", "/x?y=1", 5, null]) {
      expect(safeReturn(bad as unknown)).toBeUndefined();
    }
    expect(returnTarget("//evil.com")).toBe("/");
  });
  test("every plan card ends with the guidance line", () => {
    expect(r("routes/index.tsx")).toContain('<PolicyGuidanceLink from="/"');
    expect(r("routes/plans.tsx")).toContain('<PolicyGuidanceLink from="/plans"');
    expect(r("routes/app.billing.tsx")).toContain('<PolicyGuidanceLink from="/app/billing"');
    expect(r("components/site/PolicyGuidanceLink.tsx")).toContain("For further questions, please visit our");
  });
  test("the policy page has the back button that returns to that page", () => {
    const p = r("routes/billing-policy.tsx");
    expect(p).toContain("to={returnTarget(from)}");
    expect(p).toContain("validateSearch");
    expect(p).toContain('id="users-and-seats"');
    expect(p).toContain('id="billing-and-renewal"');
  });
  test("the footer links to the policy page (his order)", () => {
    expect(r("components/site/SiteFooter.tsx")).toContain('to: "/billing-policy"');
  });
});
