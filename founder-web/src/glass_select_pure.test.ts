import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { findByText, nextIndex, shownLabel } from "./glass_select_pure";
const O = [{ word: "a", label: "Payment dispute" }, { word: "b", label: "Billing error" }, { word: "c", label: "Plan limit reached" }];
describe("LOOK A glass drop-down (locked by his word 4 Dec 2026)", () => {
  test("arrows wrap, Home and End jump, an empty list stays empty", () => {
    expect(nextIndex("ArrowDown", -1, 3)).toBe(0); expect(nextIndex("ArrowDown", 2, 3)).toBe(0); expect(nextIndex("ArrowUp", 0, 3)).toBe(2); expect(nextIndex("ArrowUp", -1, 3)).toBe(2);
    expect(nextIndex("Home", 2, 3)).toBe(0); expect(nextIndex("End", 0, 3)).toBe(2); expect(nextIndex("x", 1, 3)).toBe(1); expect(nextIndex("ArrowDown", 0, 0)).toBe(-1);
  });
  test("typing a letter finds the next row that starts with it", () => {
    expect(findByText(O, "b", -1)).toBe(1); expect(findByText(O, "p", -1)).toBe(0); expect(findByText(O, "p", 0)).toBe(2); expect(findByText(O, "pl", -1)).toBe(2); expect(findByText(O, "z", 1)).toBe(1); expect(findByText(O, " ", 1)).toBe(1);
  });
  test("the closed box shows the chosen label or the placeholder", () => { expect(shownLabel(O, "b", "Choose a reason")).toBe("Billing error"); expect(shownLabel(O, "", "Choose a reason")).toBe("Choose a reason"); });
  test("the form uses the glass list, not the browser's own white list, and the look is navy and platinum", () => {
    const page = readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8"); expect(page).not.toContain("<select"); expect(page.match(/<GlassSelect /g)?.length).toBe(2);
    const css = readFileSync(new URL("./glass_select.css", import.meta.url), "utf8"); expect(css).toContain("inset 3px 0 0 #eef3fb"); expect(css).toContain("min-height:44px"); expect(css).toContain("backdrop-filter:blur(14px)"); expect(css).toContain(".dx-card:has(.gsel.open){z-index:41}"); expect(css).toContain("overflow-y:auto"); expect(css).toContain("scrollbar-color"); expect(css).toContain(".gsel.up .gsel-list"); expect(css).not.toMatch(/#fff\b|:\s*white\b/);
    const cmp = readFileSync(new URL("./GlassSelect.tsx", import.meta.url), "utf8"); for (const w of ['role="listbox"', 'role="option"', "aria-selected", "aria-expanded", "Escape"]) expect(cmp).toContain(w);
  });
});
