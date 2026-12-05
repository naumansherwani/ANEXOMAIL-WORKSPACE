import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
// His photo 5 Dec: RESTRICTED VAULT PERIMETER was cut at the rail scroll bar. The group label keeps its
// left margin and gives up only the right margin, so the longest label fits on one line (live measure on his Hub: 189 px did not fit 181 px; at .06em it is 178 px, fits).
test("rail group label has no right margin and stays on one line", () => {
  const s = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(s).toContain(".dsk-grp{display:block;margin:16px 0 4px 10px;font-size:10.5px;letter-spacing:.06em;white-space:nowrap");
});
