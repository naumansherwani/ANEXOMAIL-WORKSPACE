// E230 (12 Dec 2026): the plan card names the account's OWN package. Business Max read "No active plan" live because the public list has no Max row.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { planNameFor } from "./plans";

describe("planNameFor", () => {
  test("a package of the public list keeps its list name", () => {
    expect(planNameFor("basic", "Personal Basic", "Basic")).toBe("Basic");
    expect(planNameFor("business_pro", "Business Pro", "Business Pro")).toBe("Business Pro");
  });
  test("a package outside the list shows the name the server reads from the chart", () => {
    expect(planNameFor("business_max", "Business Max", "No active plan")).toBe("Business Max");
    expect(planNameFor("business_premium", "Business Premium", "Basic")).toBe("Business Premium");
    expect(planNameFor("business_plus", " Business Plus ", "No active plan")).toBe("Business Plus");
  });
  test("no server name falls back to the old text; no plan is the old text", () => {
    expect(planNameFor("business_max", null, "No active plan")).toBe("No active plan");
    expect(planNameFor(null, "Business Max", "No active plan")).toBe("No active plan");
  });
  test("the billing page uses it", () => {
    const src = readFileSync(new URL("../routes/app.billing.tsx", import.meta.url), "utf8");
    expect(src).toContain("planNameFor(s.plan, s.display_name, currentPlanName)");
  });
});
