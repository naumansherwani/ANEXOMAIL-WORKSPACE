import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// His 23 Dec 2026 07:36 words: New email steady, the last folder not cut, no words cut under arrows.
const css = readFileSync("src/components/app/mail/max/max-mailbox-css.ts", "utf8");
const route = readFileSync("src/routes/app.mail.$folder.$threadId.tsx", "utf8");
const actions = readFileSync("src/components/app/mail/ThreadHeaderActions.tsx", "utf8");

describe("rail and action row (his 07:36 words)", () => {
  test("New email stays fixed at the top of the folder list", () => {
    expect(css).toContain(".mxv3 .mxv3-rail>.mxv3-new{position:sticky;top:0");
  });
  test("the last folder has room and a soft fade, not a hard cut", () => {
    expect(css).toContain("padding-bottom:28px");
    expect(css).toContain("mask-image:linear-gradient(to bottom,#000 calc(100% - 26px),transparent)");
  });
  test("thread actions wrap; no sideways strip with arrows over the words", () => {
    expect(route).not.toContain("<HScroll");
    expect(route).toContain('data-ax-actions=""');
    expect(actions).toContain('className="flex flex-wrap items-center gap-1.5"');
  });
});
