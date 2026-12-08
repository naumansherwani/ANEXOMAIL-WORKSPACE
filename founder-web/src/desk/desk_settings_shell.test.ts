import { test, expect } from "bun:test";
import { readFileSync } from "fs";
// A Settings row that changes the whole Hub (text size, density, slim sidebar, card speed) must work on EVERY page, so its CSS is mounted by the shell, not only by the Settings page.
test("the shell mounts the settings CSS for every page", () => {
  const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(src).toContain('import { SETTINGS_CSS } from "./desk_settings_pure"');
  expect(src).toContain("HAND_CSS + SETTINGS_CSS}");
});
