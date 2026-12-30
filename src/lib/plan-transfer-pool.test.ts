import { describe, expect, test } from "bun:test";
import { soonText } from "./coming-soon-pure";
import { readFileSync } from "node:fs";
import { PLAN_TRANSFER_POOL, transferPoolLine, WORKSPACE_PLANS } from "./plans";

/**
 * His package table (13 Dec 2026) is the source of truth: monthly transfer pool of the whole company.
 * Basic 250 GB, Pro 1 TB, Business 3 TB, Business Pro 28.5 TB. The plan cards (landing page and Billing page)
 * and the current-plan line on the Billing page read ONE map, so they cannot drift apart.
 */
describe("monthly transfer pool equals his table", () => {
  test("the four numbers are exactly his table", () => {
    expect(PLAN_TRANSFER_POOL).toEqual({ basic: "250GB", pro: "1TB", business: "3TB", business_pro: "28.5TB", business_premium: "350TB", business_max: "500TB" });
  });
  test("every plan card carries its own pool line, once", () => {
    for (const id of ["basic", "pro", "business", "business_pro"]) {
      const card = WORKSPACE_PLANS.find((p) => p.id === id);
      expect(card).toBeTruthy();
      const line = transferPoolLine(id);
      expect(line).toBe(`${PLAN_TRANSFER_POOL[id]} monthly transfer for the whole company`);
      expect(card!.features.filter((f) => f === line).length).toBe(1);
    }
  });
  test("Business Premium and Business Max show their pool from his table (his 14 Dec 01:02 word)", () => {
    expect(transferPoolLine("business_premium")).toBe("350TB monthly transfer for the whole company");
    expect(transferPoolLine("business_max")).toBe("500TB monthly transfer for the whole company");
    expect(transferPoolLine(null)).toBeNull();
    expect(transferPoolLine("nothing")).toBeNull();
  });
  test("the Billing page reads the same map for the current-plan line", () => {
    const src = readFileSync("src/routes/app.billing.tsx", "utf8");
    expect(src).toContain("PLAN_TRANSFER_POOL[s.plan]");
    expect(src).toContain('t("monthly transfer")');
  });
  test("the cards show only what his table holds: the company pool, never a per-user transfer meter", () => {
    for (const card of WORKSPACE_PLANS) {
      expect(card.features.join(" ")).not.toMatch(/transfer per user/);
      expect(card.features.join(" ")).not.toContain("150GB");
    }
  });
  test("the ANEXOChat file size on the cards is his table (Business 500MB, Business Pro 1.5GB)", () => {
    const b = WORKSPACE_PLANS.find((p) => p.id === "business")!.features.map(soonText); // Coming soon lines, words unchanged (his 21 Dec 2026 22:42 word)
    const bp = WORKSPACE_PLANS.find((p) => p.id === "business_pro")!.features.map(soonText);
    expect(b).toContain("Send files and videos up to 500MB in chat");
    expect(bp).toContain("Send files and videos up to 1.5GB in chat");
  });
});
