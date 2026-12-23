import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";
import { isParked } from "./coming-soon-pure";

describe("mail thread while ANEXOChat is parked", () => {
  it("shows no chat button that leads to a coming-soon page", () => {
    expect(isParked("anexochat")).toBe(true);
    for (const f of ["DiscussInChat", "QuoteInChat"]) {
      const src = readFileSync(new URL(`../components/app/mail/${f}.tsx`, import.meta.url), "utf8");
      expect(src).toContain('if (isParked("anexochat")) return null;');
      expect(src).toContain(`function ${f}Live(`);
    }
  });
});

describe("Max reader header", () => {
  it("gives the subject its own readable line", () => {
    const css = readFileSync(new URL("../components/app/mail/max/max-mailbox-css.ts", import.meta.url), "utf8");
    expect(css).toContain(".mxv3 .mxv3-read .sticky.top-0>.order-last{order:9;flex:1 1 100%");
    expect(css).toContain(">h2{white-space:normal");
  });
});

describe("open reader (Max)", () => {
  it("flat messages and a calm toolbar", () => {
    const css = readFileSync(new URL("../components/app/mail/max/max-mailbox-css.ts", import.meta.url), "utf8");
    expect(css).toContain(".mxv3 .mxv3-read article[data-ax-msg]{background:transparent!important");
    expect(css).toContain(".mxv3 .mxv3-read .sticky.top-0>.order-last button{border-color:transparent!important");
  });
});
