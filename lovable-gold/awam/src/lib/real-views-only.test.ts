import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

/**
 * P3 AW-WALL-SCREENS (his 10 Dec 2026 order): every money census of the awam server reads the real view
 * (SQL E222), never the raw revenue_accounts table, so a test, family or founder address is never counted.
 */
const rust = readFileSync("server/rust/b5_glue.rs", "utf8");
const revenue = readFileSync("server/routes/revenue.ts", "utf8");
const release = readFileSync("server/routes/release.ts", "utf8");

describe("money census reads only the real view", () => {
  test("the Rust pipeline reads real_revenue_accounts with the real column status", () => {
    expect(rust.match(/real_revenue_accounts\?select=plan,seats,mrr_gbp,sla_addon,status/g)?.length).toBe(2);
    expect(rust).not.toMatch(/rows\("revenue_accounts\?select/);
    expect(rust).toContain('jstr(a, "status") == "active"');
  });
  test("the revenue overview and the release pipeline read the real view", () => {
    expect(revenue).toContain('from("real_revenue_accounts")');
    expect(revenue).not.toContain('from("revenue_accounts").select');
    expect(release).toContain('from("real_revenue_accounts")');
    expect(release).not.toContain('from("revenue_accounts").select');
    expect(release).toContain('a.status === "active"');
  });
  test("no reader asks the table for a column it does not have", () => {
    expect(rust).not.toMatch(/real_revenue_accounts\?select=[^"]*state/);
    expect(release).not.toMatch(/real_revenue_accounts"\)\.select\("[^"]*state/);
  });
});
