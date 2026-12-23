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
    for (const r of maxComposeCss()) expect(r.startsWith(`body[data-axplan="business_max"] ${MAX_COMPOSE}`) || r.startsWith(`@media (min-width:640px){body[data-axplan="business_max"] ${MAX_COMPOSE}`) || r.startsWith(`@media (max-width:639px){body[data-axplan="business_max"] ${MAX_COMPOSE}`) || r.startsWith(`body[data-axplan="business_max"] [data-ax-mcwrap]`) || /^@keyframes axmx-(shine|fly)\{/.test(r) || r.startsWith(`@media (prefers-reduced-motion:reduce){body[data-axplan="business_max"] ${MAX_COMPOSE}`) || r.startsWith(`html[data-ax-motion="none"] body[data-axplan="business_max"] ${MAX_COMPOSE}`)).toBe(true);
    // his 23 Dec 01:53 word: its own window in the middle like the founder compose, the page behind dimmed, minimised back to the corner
    expect(css).toContain(`[data-ax-compose="overlay"]:not([data-ax-min="1"]):not([data-ax-window]){top:0;bottom:0;left:0;right:0;margin:auto;width:min(780px`);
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

describe("Business Max compose window (his 23 Dec 01:55 / 01:57 words)", () => {
  test("only Business Max gets the window; drag, resize, minimise, maximise are in the code", () => {
    const ov = readFileSync("src/components/app/ComposeOverlay.tsx", "utf8");
    expect(ov).toContain("isMaxPlan(surfaceFromSession(session?.user, organisation?.slug).billed)");
    const w = readFileSync("src/components/app/mail/max/MaxComposeWindow.tsx", "utf8");
    for (const k of ["data-ax-titlebar", "data-ax-rz", "Minimise", "Maximise", "SIZE_KEY"]) expect(w).toContain(k);
    const css = maxComposeCss().join("\n");
    expect(css).toContain('[data-ax-rz="se"]');
    // his 23 Dec 05:17 word: the scroll bar is inset from the right and bottom grips (12px margin, grips at most 12px)
    expect(css).toContain("overflow-y:auto;margin:0 12px 12px 0;scrollbar-width:thin");
    expect(css).toContain('[data-ax-rz="e"]{top:12px;bottom:12px;right:0;width:8px');
    expect(css).toContain('[data-ax-rz="se"]{right:0;bottom:0;width:12px;height:12px');
    expect(css).toContain("cursor:move");
  });
});

describe("shimmer send (his 23 Dec 02:06 word)", () => {
  test("light across the card, then fly-out; undo note stays 30 s; still for reduced motion", () => {
    const css = maxComposeCss().join("\n");
    expect(css).toContain("@keyframes axmx-shine");
    expect(css).toContain("@keyframes axmx-fly");
    expect(css).toContain('[data-ax-sent="1"]{animation:axmx-fly');
    expect(css).toContain("@media (prefers-reduced-motion:reduce)");
    const ov = readFileSync("src/components/app/ComposeOverlay.tsx", "utf8");
    expect(ov).toContain("setSent(true)");
    expect(ov).toContain("prefers-reduced-motion: reduce");
    const st = readFileSync("src/components/app/compose/ComposeStudio.tsx", "utf8");
    expect(st).toContain("const UNDO_HOLD_SECONDS = 30;");
  });
});

describe("Max compose formatting buttons switch off again (his 23 Dec 05:18 word: every button works)", () => {
  const src = readFileSync(new URL("../components/app/mail/max/MaxRichBody.tsx", import.meta.url), "utf8");
  test("Code and Quote take their style off on the second press", () => {
    expect(src).toContain('const on = styled("CODE");');
    expect(src).toContain('const on = styled("BLOCKQUOTE");');
  });
  test("Link is asked inside the window, checked, and Enter never sends the mail", () => {
    expect(src).not.toContain("window.prompt");
    expect(src).toContain("const href = safeHref(link.value);");
    expect(src).toContain('if (e.key === "Enter") { e.preventDefault(); e.stopPropagation(); addLink(); }');
  });
});
