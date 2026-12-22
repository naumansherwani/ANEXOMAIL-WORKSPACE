import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { ALL_PLAN_CARDS } from "./plans";

// His 22 Dec 2026 05:50 word: every package card says how many users are allowed.
const WANT: Record<string, string> = {
  basic: "Up to 5 people",
  pro: "Up to 20 people",
  business: "Up to 60 people",
  business_pro: "Up to 570 people",
  business_premium: "Up to 7,000 people",
  business_max: "Unlimited users",
};

describe("user badge on every package card", () => {
  test("all six cards carry their own user count", () => {
    expect(ALL_PLAN_CARDS.map((p) => p.id).sort()).toEqual(Object.keys(WANT).sort());
    for (const p of ALL_PLAN_CARDS) expect(p.badge).toBe(WANT[p.id]);
  });
  test("the badge number is the number the card line says", () => {
    for (const p of ALL_PLAN_CARDS) {
      const n = p.badge === "Unlimited users" ? "Unlimited users" : p.badge!.replace(" people", " users");
      expect(p.userCap?.startsWith(n)).toBe(true);
    }
  });
  test("the locked-feature panel says the same counts", () => {
    const gate = readFileSync(new URL("../components/app/FeatureGate.tsx", import.meta.url), "utf8");
    for (const [id, badge] of Object.entries(WANT)) {
      if (id !== "basic") expect(gate).toContain(`badge: "${badge}",`);
    }
  });
});
