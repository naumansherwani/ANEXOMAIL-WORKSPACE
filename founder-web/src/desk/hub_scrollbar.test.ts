import { test, expect } from "bun:test";
import { readFileSync } from "fs";
// His 8 Dec word: every Hub scroll bar is VISIBLE, in Hub colours, with a light glow. The founder styles.css hides all bars until hover; the Hub beats it, hovered or not.
const src = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
test("Hub scroll bars are visible, glow, and beat the hide-until-hover rule", () => {
  expect(src).toContain(".dsk,.dsk *,.dsk *:hover{scrollbar-width:thin;scrollbar-color:#4a76c4 rgba(10,23,48,.9)}");
  expect(src).toContain("html:hover::-webkit-scrollbar-thumb");
  expect(src).toContain("box-shadow:0 0 8px 1px rgba(143,184,255,.7)");
  expect(src).not.toContain("scrollbar-color:transparent");
});
