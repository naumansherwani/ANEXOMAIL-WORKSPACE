// B3/B4 (20 Dec 2026): the Rust product list (server/rust/billx_core.rs) must equal server/config/billing-products.ts word for word.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";

const root = join(import.meta.dir, "..", "..");
const rs = readFileSync(join(root, "server/rust/billx_core.rs"), "utf8");
const ts = readFileSync(join(root, "server/config/billing-products.ts"), "utf8");

describe("billx product list equals the Bun list", () => {
  const rows = [...rs.matchAll(/p\("(POLAR_PRODUCT_[A-Z0-9_]+)", "([0-9a-f-]{36})", "(plan|movein|support)", .*, (\d+)\),$/gm)];
  test("eighteen products (13 + the five of Business Premium and Business Max, his 22 Dec 2026 ids)", () => {
    expect(rows.length).toBe(18);
    expect((ts.match(/envKey: "POLAR_PRODUCT_/g) || []).length).toBe(rows.length);
  });
  for (const [, key, id, kind, amount] of rows) {
    test(key, () => {
      const at = ts.indexOf(`${key}: {`);
      expect(at).toBeGreaterThan(-1);
      const block = ts.slice(at, at + 400);
      expect(block).toContain(`productId: "${id}"`);
      expect(block).toContain(`kind: "${kind}"`);
      expect(block).toContain(`amountGbp: ${amount},`);
    });
  }
});
