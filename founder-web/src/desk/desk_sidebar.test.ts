import { test, expect } from "bun:test";
import { readFileSync } from "fs";
import { SIDEBAR_CSS } from "./desk_sidebar_pure";
import { rowOf } from "./desk_settings_pure";
// HIS 8 Dec 2026 WORD: the Hub sidebar carries the founder look and a light that changes colour while it travels (platinum, sky blue, violet, deep blue). Hub palette only, own switch.
test("edge light changes colour along its way and uses no green", () => {
  for (const c of ["#f5f8fb", "#8FB8FF", "#a78bfa", "#4a76c4"]) expect(SIDEBAR_CSS).toContain(c);
  expect(SIDEBAR_CSS).toContain("animation:dskedge 6s ease-in-out infinite alternate");
  expect(SIDEBAR_CSS).toContain("@property --sb1");
  expect(SIDEBAR_CSS.toLowerCase()).not.toMatch(/#(?:2[0-9a-f]c[0-9a-f]{3}|1[0-9a-f]d[0-9a-f]{3})/); // no green hexes
});
test("active row, hover wash and shimmer follow the founder look, and the switch turns the light off", () => {
  expect(SIDEBAR_CSS).toContain("linear-gradient(90deg,#1b3157,#14264a)");
  expect(SIDEBAR_CSS).toContain(":hover::before");
  expect(SIDEBAR_CSS).toContain('html:not([data-hub-sidelight="off"]) .dsk .dsk-rail::after');
  expect(SIDEBAR_CSS).toContain("prefers-reduced-motion");
  expect(rowOf("appearance.sidelight")?.def).toBe("1");
});
test("the shell mounts it for every page", () => {
  const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(src).toContain("SETTINGS_CSS + SIDEBAR_CSS}");
});
// HIS 8 Dec 2026 19:24 + 19:28 WORD: the sidebar edge line continues along the top edge of the HOME PAGE only (never on Settings or any other page), never over the logo.
test("the top edge line is the sidebar line turned sideways: same colours, same timing, same switch", () => {
  expect(SIDEBAR_CSS).toContain("@keyframes dskedgeX");
  expect(SIDEBAR_CSS).toContain("animation:dskedgeX 6s ease-in-out infinite alternate");
  expect(SIDEBAR_CSS).toContain('html:not([data-hub-sidelight="off"]) .dsk .dsk-topedge');
  expect(SIDEBAR_CSS).toContain("@media (min-width:820px){html:not([data-hub-sidelight=\"off\"]) .dsk .dsk-topedge{left:230px}}");
  expect(SIDEBAR_CSS).toContain('html[data-hub-reduce="on"] .dsk .dsk-rail::after,html[data-hub-reduce="on"] .dsk .dsk-topedge{animation:none}');
  expect(SIDEBAR_CSS).toContain("html .dsk .dsk-rail::after,html .dsk .dsk-topedge{animation:none}");
  expect(SIDEBAR_CSS).toContain("pointer-events:none");
});
test("the top edge line is mounted on the home page only", () => {
  const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
  expect(src).toContain('{!sub && <div className="dsk-topedge" aria-hidden="true" />}');
  expect(src.split("dsk-topedge").length - 1).toBe(1);
  const st = readFileSync(new URL("./DeskSettings.tsx", import.meta.url), "utf8");
  expect(st).not.toContain("dsk-topedge");
});
// HIS 8 Dec 2026 20:00-20:03 WORD: the line stays where it is, at the very top, and is brighter (3 px); it is never moved down.
test("the top edge line stays at the very top and is a little stronger", () => {
  expect(SIDEBAR_CSS).toContain("top:0;left:0;right:0;height:4px");
  // his colours stay exactly as they were: same gradient colours and the same glow size (16 px + 4 px) as the sidebar edge line
  expect(SIDEBAR_CSS).toContain("linear-gradient(90deg,transparent,var(--sb1) 35%,var(--sb2) 65%,transparent) 0 0/26% 100% no-repeat,linear-gradient(90deg,#4a76c4 0%,var(--sb2) 45%,#4a76c4 80%,transparent 100%)");
  expect(SIDEBAR_CSS).toContain("filter:drop-shadow(0 0 16px var(--sbg)) drop-shadow(0 0 4px var(--sb2))");
  // his 20:34 word: the Anexomail end is a long needle point
  expect(SIDEBAR_CSS).toContain("clip-path:polygon(0 50%,18% 0,100% 0,100% 100%,18% 100%)");
  expect(SIDEBAR_CSS).toContain('.dsk-topedge::before{animation:none}');
});
