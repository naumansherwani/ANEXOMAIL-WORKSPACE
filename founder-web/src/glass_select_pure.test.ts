import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { findByText, listRoom, nextIndex, shownLabel } from "./glass_select_pure";
const O = [{ word: "a", label: "Payment dispute" }, { word: "b", label: "Billing error" }, { word: "c", label: "Plan limit reached" }];
describe("Drop-down Logo A + sidebar light (his pick 4 Dec 2026)", () => {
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
    const css = readFileSync(new URL("./glass_select.css", import.meta.url), "utf8"); expect(css).toContain("oklch(0.50 0.098 258)"); expect(css).toContain("inset 0 0 0 1px var(--ge2)"); expect(css).toContain("min-height:44px"); expect(css).not.toContain("backdrop-filter"); expect(css).toContain(".dx-card:has(.gsel.open){z-index:41}"); expect(css).toContain("overflow-y:auto"); expect(css).toContain("scrollbar-color"); expect(css).toContain(".gsel.up .gsel-pop"); expect(css).not.toMatch(/#fff\b|:\s*white\b/);
    const cmp = readFileSync(new URL("./GlassSelect.tsx", import.meta.url), "utf8"); for (const w of ['role="listbox"', 'role="option"', "aria-selected", "aria-expanded", "Escape"]) expect(cmp).toContain(w);
  });
  test("the list ends above the Send button: its height follows the gap, never under three rows, never over 280 px", () => {
    expect(listRoom(170)).toBe(154); expect(listRoom(20)).toBe(132); expect(listRoom(900)).toBe(280);
    const page = readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8"); expect(page).toContain('className="cc-go sa-hover" data-gsel-stop=""');
    expect(readFileSync(new URL("./GlassSelect.tsx", import.meta.url), "utf8")).toContain("[data-gsel-stop]");
  });
  test("priority rows carry their own colour and the word; the edge light moves by transform only; typing rests the moving background", () => {
    const css = readFileSync(new URL("./glass_select.css", import.meta.url), "utf8");
    for (const w of ['[data-w="urgent"]{--tone:#ff6b6b', '[data-w="high"]{--tone:#ffb547', '[data-w="normal"]{--tone:#5aa2ff', "@keyframes gseltravel{from{transform:translateY(0)}", 'html[data-motion="none"] .gsel-rail::after{animation:none}']) expect(css).toContain(w);
    expect(readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8")).toContain('describedBy="cc-l-priority" tones />');
    expect(readFileSync(new URL("./cinema.css", import.meta.url), "utf8")).toContain("html:has(input:focus,textarea:focus,[contenteditable=\"true\"]:focus) .aurora i");
  });
  test("mouse colours (his word 4 Dec 2026): the closed box and the Send button do not change under the mouse; the rows are as installed", () => {
    const css = readFileSync(new URL("./glass_select.css", import.meta.url), "utf8"), cc = readFileSync(new URL("./command_center.css", import.meta.url), "utf8");
    expect(css).toContain(".gsel-btn:hover{background:rgba(0,0,0,.28)}");
    expect(css).toContain(".gsel-opt.at{background:rgba(157,184,234,.14)}"); expect(css).toContain(".gsel.tones .gsel-opt.at{background:var(--tone-bg)}");   // the rows are as installed: his word, only the box and the Send button were wanted
    expect(cc).toContain(".cc-go:hover{background:linear-gradient(135deg,oklch(0.50 0.098 258),oklch(0.295 0.066 258))}");
    expect(cc).not.toMatch(/\.cc-go:hover[^{]*\{[^}]*(filter|border-color|box-shadow)/);   // the Send button does not change under the mouse
  });
  test("Company ID is written with ID in capitals, and the Company ID box does not change under the mouse", () => {
    const page = readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8"); expect(page).toContain('<label className="cc-f">Company ID'); expect(page).not.toContain("Company id");
    const cc = readFileSync(new URL("./command_center.css", import.meta.url), "utf8"), gs = readFileSync(new URL("./glass_select.css", import.meta.url), "utf8");
    expect(cc).toContain(".cc-f input:hover,.cc-f textarea:hover{background:rgba(0,0,0,.28)}");
    // Company ID, Reason and the note carry the same edge as the Normal priority box; the Priority box rule itself is untouched
    expect(cc).toContain(".cc-f .gsel:not(.tones) .gsel-btn,.cc-f .gsel:not(.tones).open .gsel-btn{border-color:color-mix(in oklab,#5aa2ff 55%,transparent)}");
    expect(gs).toContain('.gsel.tones [data-w="normal"]{--tone:#5aa2ff'); expect(gs).toContain(".gsel.tones .gsel-btn:not([data-empty]){border-color:color-mix(in oklab,var(--tone) 55%,transparent)}");
  });
  test("the note box light goes round the whole box and stops while he types", () => {
    const cc = readFileSync(new URL("./command_center.css", import.meta.url), "utf8"), page = readFileSync(new URL("./CommandCenter.tsx", import.meta.url), "utf8");
    for (const w of ["@keyframes ccnotespin{to{transform:rotate(360deg)}}", "animation:ccnotespin 5s linear infinite paused", ".cc-note:hover .cc-note-ring,.cc-note:focus-within .cc-note-ring{opacity:.75}", ".cc-note.typing .cc-note-ring{opacity:0}.cc-note.typing .cc-note-ring>i{animation-play-state:paused}", 'html[data-notelight="off"] .cc-note-ring{opacity:0!important}']) expect(cc).toContain(w);
    expect(cc).not.toContain("--ccang");   // smooth: the light only turns (transform), it is never redrawn frame by frame
    expect(page).toContain('<i className="cc-note-ring" aria-hidden="true"><i /></i></span>');
    expect(page).toContain('className={"cc-note" + (typing ? " typing" : "")}'); expect(page).toContain("noteTyped();"); expect(page).toContain("P.NOTE_LIGHT_REST_MS");
  });
});
