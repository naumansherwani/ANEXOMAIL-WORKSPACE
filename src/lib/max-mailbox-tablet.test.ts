import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// P1 390/820 look (24 Dec 2026): on a tablet the mailbox itself is narrow (the app sidebar takes its room), so the rule follows the
// MAILBOX width (container query), never the screen width alone; below 760 px of mailbox the reading pane opens in place of the list.
const css = readFileSync("src/components/app/mail/max/max-mailbox-css.ts", "utf8");

describe("Max mailbox on a tablet: the reading pane is never squeezed to single words", () => {
  test("the parent of the mailbox is a size container and the narrow-mailbox rule is a container query", () => {
    expect(css).toContain(":has(> .mxv3){container-type:inline-size}");
    expect(css).toContain("@container (max-width:760px){");
  });
  test("narrow mailbox: two columns, reader hidden until a message opens, then the list gives way", () => {
    const block = css.slice(css.indexOf("@container (max-width:760px){"));
    expect(block).toContain(".mxv3{grid-template-columns:72px minmax(0,1fr)}");
    expect(block).toContain(".mxv3 .mxv3-read{display:none}");
    expect(block).toContain(".mxv3.mxv3-open .mxv3-list{display:none}");
    expect(block).toContain(".mxv3.mxv3-open .mxv3-read{display:flex}");
  });
  test("the container block sits before the phone block, so the phone rules still win on a phone", () => {
    expect(css.indexOf("@container (max-width:760px){")).toBeLessThan(css.indexOf("@media (max-width:760px){\n  .mxv3{grid-template-columns:minmax(0,1fr)"));
  });
});
