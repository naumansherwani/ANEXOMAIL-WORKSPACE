import { describe, expect, test } from "bun:test";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

import { PLAN_TOP_FEATURES } from "./plan-top-features";

const card = readFileSync(new URL("../components/site/price/PriceCard.tsx", import.meta.url), "utf8");
const css = readFileSync(new URL("../components/site/price/price-cards.css", import.meta.url), "utf8");
const billing = readFileSync(new URL("../routes/app.billing.tsx", import.meta.url), "utf8");
const PLANS = ["basic", "pro", "business", "business_pro", "business_premium", "business_max"];

describe("price card (his 31 Dec 2026 06:29, 06:31, 06:35 and 06:57 words)", () => {
  test("top features are only the moat features of the repo table, at most 22, folded", () => {
    expect(card).toContain("Top features");
    expect(card).toContain("PLAN_TOP_FEATURES");
    expect(card).toContain("limit={0}");
    for (const p of PLANS) {
      const f = PLAN_TOP_FEATURES[p] ?? [];
      expect(f.length).toBeGreaterThan(10);
      expect(f.length).toBeLessThanOrEqual(22);
      expect(f.some((x) => /coming soon|—/i.test(x))).toBe(false);
    }
    // the list is made from the Feature Matrix and must equal it
    execFileSync("bun", ["docs/cursor-work/server/card-top-features.ts"], { cwd: new URL("../../", import.meta.url).pathname });
  });
  test("the card text is his old live text (the tagline of plans.ts)", () => {
    for (const f of ["src/routes/plans.tsx", "src/routes/index.tsx"]) {
      const s = readFileSync(new URL(`../../${f}`, import.meta.url), "utf8");
      expect(s).toContain("tagline={p.tagline}");
    }
    expect(card).toContain("{tagline || PLAN_FOR[plan]}");
  });
  test("the approved demo shape, a little smaller (zoom out by his word)", () => {
    expect(css).toContain("height: 176px;");
    expect(css).toContain("font-size: 42px;");
    expect(css).toContain("padding: 4px 26px 24px;");
    expect(css).toContain(".ax-pcs .ax-pc:not(.mini) { zoom: 0.9; }");
  });
  test("Billing shows the same card, small, with the same colours and moat lines, and keeps its checkout", () => {
    expect(billing).toContain("<PriceCard");
    expect(billing).toContain("mini");
    expect(billing).toContain("CheckoutButton");
    expect(billing).toContain("MaxRhythmCheckout");
    expect(css).toContain(".ax-pc.mini");
  });
});
