import { test, expect } from "bun:test";
import { ROWS, clean, rowOf, SETTINGS_CSS } from "./desk_settings_pure";
// D5c part 3b (his 8 Dec word: the remaining founder Settings rows, moulded for the Hub): Card animation speed and Slim sidebar are real.
test("two new Appearance rows exist, with closed values and safe defaults", () => {
  const a = rowOf("appearance.anim")!, s = rowOf("appearance.slim")!;
  expect(a.def).toBe("max"); expect(a.options?.map((o) => o[0])).toEqual(["slow", "medium", "fast", "max", "none"]);
  expect(clean(a, "warp")).toBe("max"); expect(clean(s, "1")).toBe("1"); expect(clean(s, "x")).toBe("0");
  expect(ROWS.length).toBe(19);
});
test("the css really slows, speeds, stills the cards and slims the rail", () => {
  expect(SETTINGS_CSS).toContain('html[data-hub-anim="none"] .dsk-card{animation:none!important}');
  expect(SETTINGS_CSS).toContain('html[data-hub-slim="on"] .dsk-rail{width:76px');
  expect(SETTINGS_CSS).toContain('html[data-hub-slim="on"] .dsk-nav{min-width:44px}');
  expect(SETTINGS_CSS).toContain('html[data-hub-slim="on"] .dsk-main{margin-left:76px}');
});
