import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { CINEMATIC_CSS, CINEMATIC_PAGES } from "./desk_cinematic_pure";
import { SETTINGS_LOOK_CSS } from "./desk_settings_look";

// His 9 Dec 2026 23:15 word: Bridge Setup Wizard and Security Vault carry the Settings cinematic text colours.
describe("cinematic text colours of Bridge Setup Wizard and Security Vault", () => {
  test("exactly these two pages, scoped by title; no other page is named", () => {
    expect(CINEMATIC_PAGES).toEqual(["Bridge Setup Wizard", "Security Vault"]);
    const names = [...CINEMATIC_CSS.matchAll(/aria-label="([^"]+)"/g)].map((m) => m[1]);
    expect(new Set(names)).toEqual(new Set(CINEMATIC_PAGES));
  });
  test("the title gradient is the Settings one, byte for byte, and the box light is the Settings box light colours", () => {
    const g = "background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent";
    expect(SETTINGS_LOOK_CSS).toContain(g); expect(CINEMATIC_CSS).toContain(g);
    const light = "linear-gradient(90deg,transparent,#2c4f93,#8FB8FF,#eaf2ff,#8FB8FF,#2c4f93,transparent)";
    expect(SETTINGS_LOOK_CSS).toContain(light); expect(CINEMATIC_CSS).toContain(light);
  });
  test("the light follows the Settings page light switch and reduced motion; Hub palette only, no green", () => {
    expect(CINEMATIC_CSS).toContain('html[data-hub-setlight="on"] .dcp[aria-label="Security Vault"] .dkl-box::before');
    expect(CINEMATIC_CSS).toContain("prefers-reduced-motion:reduce"); expect(CINEMATIC_CSS).toContain('data-hub-reduce="on"');
    for (const c of CINEMATIC_CSS.match(/#[0-9a-fA-F]{6}/g) ?? []) { const r = parseInt(c.slice(1, 3), 16), gg = parseInt(c.slice(3, 5), 16), b = parseInt(c.slice(5, 7), 16); expect(gg > r && gg > b && gg - Math.max(r, b) > 40).toBe(false); }
  });
  test("mounted once in the shared page shell; the Security Vault words are untouched", () => {
    const cards = readFileSync(new URL("./DeskCards.tsx", import.meta.url), "utf8");
    expect(cards).toContain("<style>{CSS + CINEMATIC_CSS}</style>");
    expect(cards).toMatch(/card\.id === "security"[^\n]*<DeskLock><DeskSecurity \/>/);
  });
  test("the line under the Bridge Setup Wizard heading is removed (his 23:20 word); the Guided words live only in the lock box", () => {
    const cards = readFileSync(new URL("./DeskCards.tsx", import.meta.url), "utf8");
    const line = cards.split("\n").find((l) => l.includes('card.id === "setup"')) ?? "";
    expect(line).toContain('<Shell title="Bridge Setup Wizard" back nav={nav}><DeskLock words={SETUP_LOCK}>');
    expect(line).not.toContain("card.what");
  });
});
