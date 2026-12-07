import { describe, expect, test } from "bun:test";
import { renderToString } from "react-dom/server";
import { DeskSettings } from "./DeskSettings";
describe("hub settings render", () => {
  test("the list shows every page but AI, the open page is Appearance with the old rows and the new ones, no banned word", () => {
    const h = renderToString(<DeskSettings />);
    for (const t of ["Personal", "Workspace", "Appearance", "Notifications", "Privacy", "Time machine", "Drift and schedule", "About"]) expect(h.includes(t)).toBe(true);
    for (const t of ["Account button look", "Show speed number", "Text size", "Density", "Reduce motion", "High-contrast focus ring"]) expect(h.includes(t)).toBe(true);
    expect(h.toLowerCase().includes("ai settings")).toBe(false);
    for (const w of ["founder", "administrator", "admindesk"]) expect(h.toLowerCase().includes(w)).toBe(false);
  });
});

import { test as tgTest, expect as tgExpect } from "bun:test";
import { readFileSync as tgRead } from "node:fs";
tgTest("Hub switch carries the exact colours of the Dual-OS Command Bridge switch", () => {
  const hub = tgRead(new URL("./DeskSettings.tsx", import.meta.url), "utf8");
  const cc = tgRead(new URL("../command_center.css", import.meta.url), "utf8");
  for (const c of ["rgba(110,162,255,.4)", "rgba(143,180,255,.12)", "#8da4cc", "#2c4f93", "#4a76c4", "#eaf2ff"]) { tgExpect(hub).toContain(c); tgExpect(cc).toContain(c); }
});

import { test as tT, expect as eT } from "bun:test";
import { readFileSync } from "node:fs";
tT("Hub switch has the same colours as the Dual-OS switch and the old hover rule cannot paint it", () => {
  const hub = readFileSync(new URL("./DeskSettings.tsx", import.meta.url), "utf8");
  const cc = readFileSync(new URL("../command_center.css", import.meta.url), "utf8");
  for (const c of ["#2c4f93", "#4a76c4", "#eaf2ff", "#8da4cc", "rgba(110,162,255,.4)", "rgba(143,180,255,.12)"]) { eT(hub).toContain(c); eT(cc).toContain(c); }
  eT(hub).toContain(".dst-sw:hover,.dst-sw:focus-visible{background:transparent}");
});

tT("Hub switch has the size of the founder Settings switch (46 x 26, knob 20) with the Dual-OS colours", () => {
  const hub = readFileSync(new URL("./DeskSettings.tsx", import.meta.url), "utf8");
  const st = readFileSync(new URL("../styles.css", import.meta.url), "utf8");
  eT(st).toContain("width:46px;height:26px");
  eT(st).toContain("width:20px;height:20px");
  eT(hub).toContain("width:46px;height:44px");
  eT(hub).toContain("width:46px;height:26px");
  eT(hub).toContain("width:20px;height:20px");
  eT(hub).toContain("translateX(20px)");
  eT(hub).not.toContain("translateX(22px)");
});
