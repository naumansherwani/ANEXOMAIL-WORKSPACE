import { test, expect } from "bun:test";
import { readFileSync } from "fs";
import { ROWS, searchRows, rowOf, changedOn, isChanged, SETTINGS_CSS } from "./desk_settings_pure";
import { SETTINGS_LOOK_CSS } from "./desk_settings_look";
// HIS 8 Dec 2026 WORD: Settings demo V3 approved, real code; the toggle stays 46 x 26 as in the Hub.
test("search finds a row by its title or its text and needs two letters", () => {
  expect(searchRows("t").length).toBe(0);
  expect(searchRows("text size").some((r) => r.key === "appearance.text")).toBe(true);
  expect(searchRows("shrinks the sidebar").some((r) => r.key === "appearance.slim")).toBe(true);
  expect(searchRows("zzzzqq").length).toBe(0);
});
test("new rows: Ambient looks (aurora, calm, none) and Settings page light, own switch", () => {
  const a = rowOf("appearance.ambient")!, l = rowOf("appearance.setlight")!;
  expect(a.options?.map((o) => o[0])).toEqual(["aurora", "calm", "none"]); expect(a.def).toBe("aurora"); expect(l.def).toBe("1");
  expect(SETTINGS_CSS).toContain('html[data-hub-ambient="none"] .dsk::before');
  expect(ROWS.every((r) => !isChanged(r) || changedOn(r.page) > 0)).toBe(true);
});
test("the look keeps the toggle size, has an own switch, never green, stops under reduced motion", () => {
  expect(SETTINGS_LOOK_CSS).toContain('html[data-hub-setlight="on"] .dst-box::before');
  expect(SETTINGS_LOOK_CSS).toContain("prefers-reduced-motion");
  expect(SETTINGS_LOOK_CSS).not.toMatch(/\.dst-sw\{[^}]*(width|height):/);
  const comp = readFileSync(new URL("./DeskSettings.tsx", import.meta.url), "utf8");
  expect(comp).toContain("width:46px;height:44px"); expect(comp).toContain("width:46px;height:26px");
  expect(comp).not.toContain("Reset this page"); expect(comp).not.toContain('className="dst-sum"'); expect(comp).not.toContain('className="dst-chip"'); expect(comp).toContain('aria-label="Find a setting"');
});

test("the V3 extras are in the code: drifting lights, colour line under the search, and the dashed Coming boxes", () => {
  const comp = readFileSync(new URL("./DeskSettings.tsx", import.meta.url), "utf8");
  expect(comp).toContain('className="dst-aurw"'); expect(comp).toContain("Profile photo"); expect(comp).toContain("<DeskLater />"); expect(readFileSync(new URL("./DeskLater.tsx", import.meta.url), "utf8")).toContain("Apply later"); expect(comp).toContain('className="dst-soon"');
  expect(SETTINGS_LOOK_CSS).toContain(".dst-top::after");
});
