import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { PLAN_TRANSFER_POOL, transferPoolLine, WORKSPACE_PLANS } from "./plans";

/**
 * His package table (13 Dec 2026) is the source of truth: monthly transfer pool of the whole company.
 * Basic 250 GB, Pro 1 TB, Business 3 TB, Business Pro 28.5 TB. The plan cards (landing page and Billing page)
 * and the current-plan line on the Billing page read ONE map, so they cannot drift apart.
 */
describe("monthly transfer pool equals his table", () => {
  test("the four numbers are exactly his table", () => {
    expect(PLAN_TRANSFER_POOL).toEqual({ basic: "250GB", pro: "1TB", business: "3TB", business_pro: "28.5TB" });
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
  test("Business Premium and Business Max have no public pool number yet (starred, Hetzner not confirmed)", () => {
    expect(transferPoolLine("business_premium")).toBeNull();
    expect(transferPoolLine("business_max")).toBeNull();
    expect(transferPoolLine(null)).toBeNull();
    expect(transferPoolLine("nothing")).toBeNull();
  });
  test("the Billing page reads the same map for the current-plan line", () => {
    const src = readFileSync("src/routes/app.billing.tsx", "utf8");
    expect(src).toContain("PLAN_TRANSFER_POOL[s.plan]");
    expect(src).toContain('t("monthly transfer")');
  });
  test("per-user transfer on a card times its seats equals his pool (50 GB for every seat), never 150", () => {
    const seats: Record<string, number> = { business: 60, business_pro: 570 };
    const poolGb: Record<string, number> = { business: 3000, business_pro: 28500 };
    for (const id of ["business", "business_pro"]) {
      const card = WORKSPACE_PLANS.find((p) => p.id === id)!;
      const line = card.features.find((f) => /transfer per user \/ month/.test(f));
      expect(line).toBeTruthy();
      const gb = Number((line as string).match(/(\d+)GB transfer per user/)![1]);
      expect(gb * seats[id]).toBe(poolGb[id]);
      expect(card.features.join(" ")).not.toContain("150GB");
    }
  });
});
