import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import * as plans from "./plans";

// Support access (his 29 Dec 2026 04:17 word): ONLY Business Pro, Business Premium and Business Max, and it must
// be written on those three package cards. The engine refuses every other plan (server/rust/consentx_core.rs).
const all = (plans as unknown as { ALL_PLAN_CARDS: Array<{ id: string; features: string[] }> }).ALL_PLAN_CARDS;
const has = (id: string) => (all.find((c) => c.id === id)?.features ?? []).some((l) => l.includes("Support access only with your approval"));

describe("support access on the package cards", () => {
  test("Business Pro, Business Premium and Business Max carry the line", () => {
    for (const id of ["business_pro", "business_premium", "business_max"]) expect(has(id)).toBe(true);
  });
  test("no other card carries it", () => {
    for (const c of all) if (!["business_pro", "business_premium", "business_max"].includes(c.id)) expect(has(c.id)).toBe(false);
  });
  test("the line promises that mail is never opened on our servers", () => {
    expect(readFileSync("src/lib/plans.ts", "utf8")).toContain("your mail is never opened on our servers");
  });
  test("his 29 Dec 04:49 word: the line is no longer marked Coming soon", () => {
    const src = readFileSync("src/lib/plans.ts", "utf8");
    expect(src).not.toContain('soonLine("Support access');
    for (const id of ["business_pro", "business_premium", "business_max"]) {
      const l = (all.find((c) => c.id === id)?.features ?? []).find((f) => f.includes("Support access only with your approval"));
      expect(l?.startsWith("Support access")).toBe(true);
    }
  });
  test("the engine uses the same three packages", () => {
    const core = readFileSync("server/rust/consentx_core.rs", "utf8");
    expect(core).toContain('pub const SUPPORT_PLANS: [&str; 3] = ["business_pro", "business_premium", "business_max"];');
  });
});
