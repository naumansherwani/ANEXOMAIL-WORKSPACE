import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { HUB_TILE_PAIRS, hubTileStyle } from "./desk_tile_colors";

describe("Hub sidebar coloured icon tiles (his 23 Dec 23:36 word)", () => {
  test("every place gets a pair, the list wraps", () => {
    expect(hubTileStyle(0)).toEqual({ "--c1": "#6C7BF2", "--c2": "#4651C4" });
    expect(hubTileStyle(HUB_TILE_PAIRS.length)).toEqual(hubTileStyle(0));
    expect(hubTileStyle(-1)).toEqual(hubTileStyle(HUB_TILE_PAIRS.length - 1));
  });
  test("wired in the shell and the sidebar CSS, never imported from awam or founder code", () => {
    const shell = readFileSync("src/desk/DeskShell.tsx", "utf8");
    expect(shell).toContain("hubTileStyle(");
    expect(readFileSync("src/desk/desk_sidebar_pure.ts", "utf8")).toContain(".dsk .dsk-nav[data-tile] > svg:first-child{");
    expect(readFileSync("src/desk/desk_tile_colors.ts", "utf8")).not.toMatch(/from "@\/|from "\.\.\//);
  });
});
