// BASE-15 (his 13 Dec 2026 word): an empty company shows ZERO. No stub bar, no made-up score.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");

describe("zero means zero (BASE-15)", () => {
  test("CRM overview: a stage with no value draws no bar at all", () => {
    const t = read("src/routes/app.crm.index.tsx");
    expect(t).toContain("{s.value > 0 ? (");
    // the old stub: a padded fill element rendered even at width 0
    expect(t).not.toContain("Math.max(s.value > 0 ? 8 : 0");
  });
  test("CRM reports: no minimum bar for a stage with no value", () => {
    const t = read("src/routes/app.crm.reports.tsx");
    const i = t.indexOf("Math.max(2, (s.value / maxStage) * 100)");
    expect(i).toBeGreaterThan(0);
    expect(t.slice(i - 260, i)).toContain("{s.value > 0 ? (");
  });
  test("Org overview score: nothing measured gives 0, an unmeasured domain earns nothing", () => {
    const t = read("server/rust/orgx_core.rs");
    expect(t).toContain("if passkey_on == 0 && dns_green.is_none() {");
    expect(t).toContain("None => 0.0,");
    expect(t).not.toContain("None => 15.0,");
    expect(t).toContain("assert_eq!(overview_score(1, 0, None, 0), Some(0));");
  });
});
