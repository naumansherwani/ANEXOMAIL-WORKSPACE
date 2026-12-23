import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
// his 23 Dec 2026 22:13 word: two scroll bars and congested text on every package
describe("one scroll bar, open text (every package)", () => {
  test("the app scroller is the positioning box, so a hidden label can never grow the page", () => {
    expect(readFileSync("src/components/app/AppShell.tsx", "utf8")).toContain('className="relative flex min-h-0 min-w-0 flex-1 flex-col overflow-y-auto overflow-x-hidden md:flex-row"');
  });
  test("base headings are not squeezed", () => {
    const s = readFileSync("src/styles.css", "utf8");
    expect(s).not.toMatch(/h1 \{\s*font-weight: 800;\s*letter-spacing: -0\.042em;\s*line-height: 1\.0;/);
    expect(s).toMatch(/h2 \{\s*font-weight: 650;\s*letter-spacing: -0\.012em;\s*line-height: 1\.3;/);
  });
  test("Mail security has a side gap", () => {
    expect(readFileSync("src/routes/app.settings.mailkey.tsx", "utf8")).toContain("mx-auto grid w-full max-w-5xl gap-6 px-6 py-8 md:px-10");
  });
});
