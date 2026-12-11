// 12 Dec 2026: the Bun plan resolvers must never read a Business Premium or Business Max account as basic
// (the same fault SQL E227 fixed in public.resolve_plan). Max has no Bun fallback, but direct calls can still reach these.
// The two functions are cut out of their source files and run as they are, so no database package is needed.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

function load(path: string, name: string): (p: unknown) => string {
  const src = readFileSync(new URL(path, import.meta.url), "utf8");
  const i = src.indexOf(`function ${name}(`);
  expect(i).toBeGreaterThan(-1);
  const j = src.indexOf("\n}\n", i);
  const js = new Bun.Transpiler({ loader: "ts" }).transformSync(src.slice(i, j + 3));
  return new Function(`${js}\nreturn ${name};`)() as (p: unknown) => string;
}

describe.each([
  ["lib/plan.ts", "../lib/plan.ts"],
  ["routes/crm.ts", "../routes/crm.ts"],
])("normalizePlan in %s", (_label, path) => {
  const normalizePlan = load(path, "normalizePlan");
  test("business_max and business_premium read as business_pro, never basic", () => {
    for (const n of ["business_max", "Business Max", "business-max", "business_premium", "BUSINESS PREMIUM"]) {
      expect(normalizePlan(n)).toBe("business_pro");
    }
  });
  test("the old plans read exactly as before", () => {
    expect(normalizePlan("basic")).toBe("basic");
    expect(normalizePlan("pro")).toBe("pro");
    expect(normalizePlan("business")).toBe("business");
    expect(normalizePlan("business_pro")).toBe("business_pro");
    expect(normalizePlan("businesspro")).toBe("business_pro");
    expect(normalizePlan(null)).toBe("basic");
    expect(normalizePlan("enterprise")).toBe("basic");
    expect(normalizePlan("nonsense")).toBe("basic");
  });
});
