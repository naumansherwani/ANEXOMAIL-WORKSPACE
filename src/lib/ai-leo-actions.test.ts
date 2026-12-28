// K11.3.D (his 25 Dec 2026 05:26 word "AI KO SAB SE PEHLE ALAG KER DO"): src/lib/ai-leo-actions.ts and src/lib/ai-compose.ts hold the only Leo calls,
// each behind the AI host check, and no human file carries a Leo address any more.
import { expect, test } from "bun:test";
import { readFileSync, readdirSync, statSync } from "node:fs";

const files = JSON.parse(readFileSync("docs/claude/AI-PRODUCT-FILES.json", "utf8")).files as string[];
const walk = (d: string): string[] => readdirSync(d).flatMap((f) => (statSync(`${d}/${f}`).isDirectory() ? walk(`${d}/${f}`) : [`${d}/${f}`]));

test("ai-leo-actions.ts and ai-compose.ts are AI product files and every call is guarded by the AI host", () => {
  for (const f of ["src/lib/ai-leo-actions.ts", "src/lib/ai-compose.ts"]) {
    expect(files).toContain(f);
    const s = readFileSync(f, "utf8");
    const calls = s.match(/\b(?:api|rpc|rpcOrRest)(?:<[^(]*>)?\(\s*"/g) ?? [];
    const guards = s.match(/isAiHost\(\)\s*\?/g) ?? [];
    expect(calls.length).toBeGreaterThan(0);
    expect(guards.length).toBe(calls.length);
  }
});

test("no human file carries a Leo address", () => {
  const bad = walk("src").filter((f) => /\.tsx?$/.test(f) && !f.includes(".test.") && !files.includes(f)).filter((f) => /["'`]\/api\/(leo|integrations\/leo)/.test(readFileSync(f, "utf8")));
  expect(bad).toEqual([]);
});
