// His 23 Dec 2026 06:05 word: the folder list scrolls on its own; the page scroll bar is for the inbox side.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

describe("Max mailbox: the folder list has its own scroll bar", () => {
  const css = readFileSync("src/components/app/mail/max/max-mailbox-css.ts", "utf8");
  it("the rail sticks at one screen height and scrolls inside itself on tablet and computer", () => {
    expect(css).toContain(".mxv3 .mxv3-rail{position:sticky;top:12px;align-self:start;max-height:calc(100dvh - 100px);overflow-y:auto");
  });
  it("the mailbox clips without becoming a scroll box, so the page keeps its own scroll bar", () => {
    expect(css).toContain(".mxv3{overflow:clip}");
    expect(css).toContain("@media (min-width:761px){.mxv3{min-height:920px}}");
  });
});
