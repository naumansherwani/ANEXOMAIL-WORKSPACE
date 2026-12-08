import { test, expect } from "bun:test";
import { readFileSync } from "fs";
import { tabTitle } from "./desk_header_pure";
// Settings is not in the sidebar (his 7 Dec word) but its tab and path must still say Settings.
test("the Settings page has its own tab title and path word", () => {
  const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(src).toContain('sub === "settings" ? "Settings" : ""');
  expect(tabTitle("Settings")).toBe("Settings · Anexomail Command Center OS");
});
