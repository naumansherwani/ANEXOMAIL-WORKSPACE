import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// AW-WIMSE (22 Dec 2026): the awam engine and the Polar engine carry the SAME wimse_core.rs, byte for byte.
describe("AW-WIMSE", () => {
  test("both engines carry the same wimse_core.rs", () => {
    const a = readFileSync("server/rust/wimse_core.rs", "utf8");
    const b = readFileSync("server/rust/polar-payment/wimse_core.rs", "utf8");
    expect(a.length).toBeGreaterThan(1000);
    expect(b).toBe(a);
  });
});
