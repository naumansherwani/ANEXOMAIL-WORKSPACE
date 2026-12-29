// AW-PACKAGE-TRUTH (SQL E290, his 29 Dec 2026 09:06 and 09:45 words): the package data in the database is the page code, word for word.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { MARK, SRC, seed } from "../../docs/cursor-work/server/package-truth-seed";

describe("package truth", () => {
  test("the seed inside SQL E290 equals the cards, the price table and the demos of today", () => {
    const s = readFileSync(SRC, "utf8");
    const a = s.indexOf(MARK[0]), b = s.indexOf(MARK[1]);
    expect(a).toBeGreaterThan(0);
    expect(s.slice(s.indexOf("\n", a) + 1, b).trim()).toBe(seed().trim());
  });
  test("no card line says locked, and the cards never promise message content to support", () => {
    const s = readFileSync(SRC, "utf8");
    const cards = s.slice(s.indexOf("insert into pkg_seed_card"), s.indexOf("insert into pkg_seed_price"));
    expect(/\blocked\b/i.test(cards)).toBe(false);
    expect(/support[^\n]*message content/i.test(cards)).toBe(false);
  });
  test("support access starts at Business Pro, the content scope is gone from the engine and the screen", () => {
    expect(readFileSync(SRC, "utf8")).toContain("('support.access'");
    expect(readFileSync("server/rust/consentx_core.rs", "utf8")).toContain('pub const SCOPES: &[&str] = &["metadata", "headers"];');
    expect(readFileSync("src/routes/app.consent.tsx", "utf8")).not.toContain('"content"');
  });
});
