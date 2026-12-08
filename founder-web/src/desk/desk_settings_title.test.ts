import { test, expect } from "bun:test";
import { readFileSync } from "fs";
import { tabTitle } from "./desk_header_pure";
// Settings is not in the sidebar (his 7 Dec word) but its tab and path must still say Settings.
test("the Settings page has its own tab title and path word", () => {
  const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(src).toContain('sub === "settings" ? "Settings" : ""');
  expect(tabTitle("Settings")).toBe("Settings · Anexomail Command Center OS");
});
// His 8 Dec word: the Anexomail hero (greeting + wordmark) is NOT drawn on the Settings page; every other page keeps it.
test("the hero block is hidden on Settings only", () => {
  const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(src).toContain('{sub !== "settings" && <div><p className="dsk-hi">');
  expect(src).toContain(".dsk-clock{flex:none;margin-left:auto}");
});
// His 8 Dec word: only the demo's Settings title text colour, scoped to the Settings page.
test("the Settings title carries the demo text colour, Settings only", () => {
  const src = readFileSync(new URL("./desk_settings_look.ts", import.meta.url), "utf8");
  expect(src).toContain('.dcp[aria-label="Settings"] .dcp-title{background:linear-gradient(90deg,#E8EEF9,#8FB8FF)');
});
