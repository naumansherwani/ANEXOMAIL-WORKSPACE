import { test, expect } from "bun:test";
import { readFileSync } from "fs";
// His 8 Dec word: every Hub scroll bar is visible, soft blue like the sidebar list, NO glow. The founder styles.css hides all bars until hover; the Hub beats it, hovered or not.
const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
test("Hub scroll bars are visible, soft blue, no glow, and beat the hide-until-hover rule", () => {
  expect(src).toContain(".dsk,.dsk *,.dsk *:hover{scrollbar-width:thin;scrollbar-color:rgba(111,166,242,.45) transparent}");
  expect(src).toContain("html:hover::-webkit-scrollbar-thumb");
  expect(src).toContain("box-shadow:none");
  expect(src).not.toContain("scrollbar-color:transparent");
  expect(src).not.toContain("rgba(143,184,255,.7)}");
});
