// His 30 Dec 2026 12:20 word: the setup card that opened by itself over every package was wrong; each step stands where it belongs.
import { expect, test } from "bun:test";
import { existsSync, readFileSync } from "node:fs";

const read = (f: string) => readFileSync(new URL(`../${f}`, import.meta.url), "utf8");
test("no setup card opens by itself in the workspace", () => {
  expect(existsSync(new URL("../components/app/FirstRun.tsx", import.meta.url))).toBe(false);
  expect(read("routes/app.tsx")).not.toMatch(/FirstRun|<Dialog open/);
});
test("the empty CRM page lists the steps and each one opens its own page", () => {
  const s = read("routes/app.crm.index.tsx");
  for (const to of ["/app/crm/leads", "/app/crm/pipeline", "/app/crm/tool/$tool", "/app/admin/members"]) expect(s).toContain(`to: "${to}"`);
  expect(s).not.toMatch(/Dialog/);
});
