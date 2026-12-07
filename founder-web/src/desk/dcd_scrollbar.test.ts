import { test, expect } from "bun:test";
import { readFileSync } from "fs";
// The case page is dark and uses the shared Hub scroll bar (no private white or grey bar).
const src = readFileSync(new URL("./DeskCaseDetail.tsx", import.meta.url), "utf8");
test("case page is dark and carries no private scroll bar colour", () => {
  expect(src).toContain("color-scheme:dark");
  expect(src).not.toContain("scrollbar-color");
});
