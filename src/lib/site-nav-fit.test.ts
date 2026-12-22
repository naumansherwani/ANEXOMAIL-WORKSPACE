import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// His 22 Dec 2026 06:02 word: no sideways scroll; the top menu never spills.
const nav = readFileSync(new URL("../components/site/SiteNav.tsx", import.meta.url), "utf8");

describe("site top menu fits the screen", () => {
  test("full menu only from 1536 px, in a wider header column", () => {
    expect(nav).toContain("2xl:max-w-[96rem]!");
    expect(nav).toContain('mx-auto hidden items-center gap-4 2xl:flex');
    expect(nav).not.toMatch(/\bxl:flex\b/);
    expect(nav).not.toMatch(/\bxl:hidden\b/);
  });
  test("the Coming soon chips stay on the menu", () => {
    expect(nav.split("{COMING_SOON}</span>").length - 1).toBe(4);
  });
});
