import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { LEVEL_WORDS, parseLevel } from "./desk_level_pure";

describe("T1 level line", () => {
  test("a known level with why ok is shown with our own words", () => {
    for (const k of ["chairman", "executive_lead", "executive"]) {
      const v = parseLevel({ why: "ok", level: k, label: "anything", rank: 9, rights: [] });
      expect(v?.label).toBe(LEVEL_WORDS[k as keyof typeof LEVEL_WORDS].label);
    }
  });
  test("fails closed on anything else", () => {
    for (const j of [null, undefined, "x", {}, { why: "not_staff" }, { why: "ok" }, { why: "ok", level: "owner" }, { why: "ok", level: "__proto__" }, { why: "ok", level: 3 }]) expect(parseLevel(j)).toBeNull();
  });
  test("no rank number, no banned word in the screen words", () => {
    const t = JSON.stringify(LEVEL_WORDS).toLowerCase();
    for (const w of ["owner", "administrator", "founder", "rank", "level 3"]) expect(t.includes(w)).toBe(false);
  });
  test("the menu draws the level line and no longer the stored role word", () => {
    const s = readFileSync(new URL("./DeskShell.tsx", import.meta.url), "utf8");
    expect(s.includes("<DeskLevelLine />")).toBe(true);
    expect(s.includes('<span className="dsk-role">{me.role}</span>')).toBe(false);
  });
});
