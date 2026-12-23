import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { navTileStyle } from "./nav_tiles";

test("founder sidebar coloured icon tiles (his 23 Dec 23:36 word), founder code only", () => {
  expect(navTileStyle("mail")).toEqual({ "--c1": "#F0654D", "--c2": "#C23B2A" });
  expect(navTileStyle("collapse")).toEqual({});
  expect(readFileSync("src/App.tsx", "utf8")).toContain("navTileStyle(k)");
  expect(readFileSync("src/cinema.css", "utf8")).toContain(".sb .nv[data-tile] > svg:first-child{");
  expect(readFileSync("src/nav_tiles.ts", "utf8")).not.toMatch(/from "@\/|from "\.\.\/|desk/);
});
