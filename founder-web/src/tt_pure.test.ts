import { expect, test } from "bun:test";
import { readFileSync, readdirSync } from "node:fs";
import { TT_POLICIES, ttSelfCheck, ttState, watchViolations } from "./tt_pure";

test("F4-66 every createPolicy name in the source equals the CSP allow-list and the pure list", () => {
  const names = new Set<string>();
  for (const f of readdirSync(".").length ? readdirSync("src") : []) {
    if (!/\.(ts|tsx)$/.test(f) || /\.test\.|tt_pure/.test(f)) continue;
    const t = readFileSync(`src/${f}`, "utf8");
    for (const m of t.matchAll(/createPolicy\(\s*"([a-z0-9-]+)"/g)) names.add(m[1]);
  }
  expect([...names].sort()).toEqual([...TT_POLICIES].sort());
  const rs = readFileSync("../server/founder/src/main.rs", "utf8");
  const m = rs.match(/trusted-types ([a-z0-9 -]+)"/);
  expect(m).not.toBeNull();
  expect((m as RegExpMatchArray)[1].split(" ").sort()).toEqual([...TT_POLICIES].sort());
  const line = rs.split("\n").find((l) => l.includes("require-trusted-types-for")) ?? "";
  expect(line).not.toContain("allow-duplicates");
});

test("F4-67 the self check says enforced only when an unlisted policy is refused", () => {
  const refuse = { createPolicy: (n: string) => { if (!TT_POLICIES.includes(n as never)) throw new TypeError("refused"); return {}; } };
  expect(ttSelfCheck({ trustedTypes: refuse })).toBe(true);
  expect(ttState().enforced).toBe(true);
  expect(ttSelfCheck({ trustedTypes: { createPolicy: () => ({}) } })).toBe(false);
  expect(ttSelfCheck({})).toBe(false);
});

test("F4-68 violations are counted, the own probe is not", () => {
  let h: (e: unknown) => void = () => {};
  watchViolations({ addEventListener: (_t, f) => { h = f; } });
  const before = ttState().violations;
  h({ violatedDirective: "trusted-types", sample: "anexo-rogue-probe" });
  h({ violatedDirective: "script-src", sample: "x" });
  expect(ttState().violations).toBe(before);
  const w = console.warn; console.warn = () => {};
  h({ violatedDirective: "require-trusted-types-for", sample: "x" });
  console.warn = w;
  expect(ttState().violations).toBe(before + 1);
});
