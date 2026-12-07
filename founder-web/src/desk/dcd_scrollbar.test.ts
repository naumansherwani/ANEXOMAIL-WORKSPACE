import { test, expect } from "bun:test";
import { readFileSync } from "fs";
// D5c part 5 (his 8 Dec word): the case path scroll line is never white; Hub navy track, Hub blue thumb.
const src = readFileSync(new URL("./DeskCaseDetail.tsx", import.meta.url), "utf8");
test("case path scroll line uses Hub colours, page is dark", () => {
  expect(src).toContain("scrollbar-color:#4a76c4 rgba(10,23,48,.7)");
  expect(src).toContain(".dcd-path::-webkit-scrollbar-thumb{background:linear-gradient(90deg,#4a76c4,#8FB8FF)");
  expect(src).toContain("color-scheme:dark");
});
