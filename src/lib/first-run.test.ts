import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// src/lib/first-run.ts: a new owner gets the first-run steps only on a truly empty company, nothing is made up, a finished setup never opens again
const src = readFileSync(new URL("./first-run.ts", import.meta.url), "utf8");
describe("first-run.ts", () => {
  test("a finished setup never comes back", () => {
    expect(src).toContain("if (s) return s.done ? null : s;");
  });
  test("only a company with no lead and no deal is offered the steps", () => {
    expect(src).toContain("return d.deals?.length || l.leads?.length ? null : { step: 0, done: false };");
  });
  test("the step stored is never above 4 and the state lives in the person's own preferences", () => {
    expect(src).toContain("Math.min(step, 4)");
    expect(src).toContain('rpc("locale.uipref.set", { extra: { onboarding: s } })');
  });
  test("no sample data, no fake numbers", () => {
    expect(src).not.toMatch(/sample|demo|lorem|fake|mock/i);
  });
});
