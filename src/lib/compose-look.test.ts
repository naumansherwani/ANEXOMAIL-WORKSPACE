import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { maxComposeCss, maxSkinCss, MAX_COMPOSE } from "./max-skin-pure";

// His 23 Dec 2026 01:46 word: the page behind showed through the compose window (every package), and the
// Business Max compose must look clean like the founder compose. Only the look changes, every feature stays.
describe("compose window look", () => {
  const overlay = readFileSync("src/components/app/ComposeOverlay.tsx", "utf8");
  const studio = readFileSync("src/components/app/compose/ComposeStudio.tsx", "utf8");

  test("every package: the compose window is a solid colour, never see-through glass", () => {
    expect(overlay).toContain('data-ax-compose="overlay"');
    expect(overlay).toContain("fixed z-50 flex flex-col overflow-y-auto border-border bg-popover shadow-2xl");
    expect(overlay).not.toContain(" bg-card ");
    expect(studio).toContain("sticky bottom-0 z-10 -mx-ax-4 border-t border-border bg-popover px-ax-4 py-2.5");
    expect(studio).not.toContain("bg-card/95 px-ax-4 py-2.5 backdrop-blur");
  });

  test("every feature of the compose stays (To, Cc/Bcc, Subject, message, lock, send, schedule)", () => {
    for (const s of ['id="studio-to"', 'id="studio-cc"', 'id="studio-bcc"', 'id="studio-subject"', 'id="studio-body"', "Add Cc / Bcc", "<LockSwitch", "Schedule send", 'type="submit"'])
      expect(studio).toContain(s);
    for (const a of ["data-ax-meta", "data-ax-field", "data-ax-ccbtn", "data-ax-cc", "data-ax-body", "data-ax-hint", "data-ax-sendbar"]) expect(studio).toContain(a);
  });

  test("Business Max: clean rows like the founder compose, Max scope only, solid panel", () => {
    const css = maxComposeCss().join("\n");
    for (const r of maxComposeCss()) expect(r.startsWith(`body[data-axplan="business_max"] ${MAX_COMPOSE}`) || r.startsWith(`@media (min-width:640px){body[data-axplan="business_max"] ${MAX_COMPOSE}`)).toBe(true);
    // his 23 Dec 01:53 word: its own window in the middle like the founder compose, the page behind dimmed, minimised back to the corner
    expect(css).toContain(`[data-ax-compose="overlay"]:not([data-ax-min="1"]){top:0;bottom:0;left:0;right:0;margin:auto;width:min(780px`);
    expect(css).toContain("0 0 0 100vmax rgba(2,6,16,.62)");
    expect(overlay).toContain('data-ax-min={minimised ? "1" : "0"}');
    expect(css).toContain("{background:#0B1630;");
    expect(css).toContain("[data-ax-field]{flex-direction:row;align-items:center");
    expect(css).toContain("[data-ax-field] > label{width:64px");
    expect(css).toContain("[data-ax-body] textarea{min-height:220px;border-color:transparent;background:transparent");
    expect(css).toContain("[data-ax-sendbar]{margin:0;");
    expect(css).not.toContain("backdrop-filter:blur");
    expect(maxSkinCss()).toContain(maxComposeCss()[0]);
  });
});
