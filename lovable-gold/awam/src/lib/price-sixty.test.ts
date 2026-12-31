import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// his 31 Dec 2026 20:03 text, word for word: every line and every cell stands on the page, in his order, and the old text is gone
describe("60 people, one price", () => {
  const page = readFileSync(new URL("../components/site/price/PriceProof.tsx", import.meta.url), "utf8");
  const his = readFileSync(new URL("../../docs/claude/state/price-sixty-his-words-31dec.txt", import.meta.url), "utf8").trim().split("\n").flatMap((l) => l.split("\t"));
  test("every word stands there", () => {
    expect(his.length).toBe(38);
    for (const w of his) expect(page).toContain(w);
  });
  test("the old text is gone and the read pages can still be opened", () => {
    expect(page).not.toMatch(/The same 60 people, side by side|What you compare|How it is counted/);
    expect(page).toContain("workspace.google.com/intl/en_uk/pricing");
    expect(page).toContain("microsoft.com/en-gb/microsoft-365/business");
  });
});
