import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

import {
  MAX_LOOK_FEATURES,
  MAX_LOOK_KEYS,
  clearMaxLook,
  defaultMaxLook,
  paintMaxLook,
  parseMaxLook,
} from "./max-look-prefs";
import { MAX_LOOK_ATTR } from "./max-skin-pure";

function fakeEl() {
  const a = new Map<string, string>();
  return {
    a,
    setAttribute: (k: string, v: string) => void a.set(k, v),
    removeAttribute: (k: string) => void a.delete(k),
  } as unknown as HTMLElement & { a: Map<string, string> };
}

describe("Business Max look switches (Settings > Appearance)", () => {
  test("everything is on by default, and every item has a plain label and a hint", () => {
    expect(defaultMaxLook()).toEqual({ light: true, glow: true, tiles: true, rail: true });
    expect(MAX_LOOK_FEATURES.map((f) => f.key).sort()).toEqual([...MAX_LOOK_KEYS].sort());
    for (const f of MAX_LOOK_FEATURES) {
      expect(f.label.length).toBeGreaterThan(5);
      expect(f.hint.length).toBeGreaterThan(20);
    }
  });

  test("a damaged or foreign stored value falls back to on; clean booleans are kept", () => {
    expect(parseMaxLook(null)).toEqual(defaultMaxLook());
    expect(parseMaxLook("not json")).toEqual(defaultMaxLook());
    expect(parseMaxLook('{"light":"no","glow":1}')).toEqual(defaultMaxLook());
    expect(parseMaxLook('{"light":false,"tiles":false}')).toEqual({ light: false, glow: true, tiles: false, rail: true });
  });

  test("only a switched-off item is painted on <html>, and clearing removes all of them", () => {
    const el = fakeEl();
    paintMaxLook({ light: false, glow: true, tiles: false, rail: true }, el);
    expect(el.a.get(MAX_LOOK_ATTR.light)).toBe("off");
    expect(el.a.has(MAX_LOOK_ATTR.glow)).toBe(false);
    expect(el.a.get(MAX_LOOK_ATTR.tiles)).toBe("off");
    paintMaxLook(defaultMaxLook(), el);
    expect(el.a.size).toBe(0);
    paintMaxLook({ light: false, glow: false, tiles: false, rail: false }, el);
    clearMaxLook(el);
    expect(el.a.size).toBe(0);
  });

  test("wiring: the Appearance page mounts the list, MaxSkin paints it, other plans never see it", () => {
    const page = readFileSync("src/routes/app.settings.appearance.tsx", "utf8");
    expect(page).toContain("<MaxLookSettings />");
    const comp = readFileSync("src/components/app/settings/MaxLookSettings.tsx", "utf8");
    expect(comp).toContain("isMaxSkin(document.body.getAttribute(MAX_SKIN_ATTR))");
    expect(comp).toContain("if (!isMax) return null;");
    const skin = readFileSync("src/components/app/MaxSkin.tsx", "utf8");
    expect(skin).toContain("paintMaxLook(readMaxLook())");
    expect(skin).toContain("clearMaxLook()");
    // no technology sentence or claim in the new words
    const words = MAX_LOOK_FEATURES.map((f) => f.label + " " + f.hint).join(" ") + comp;
    expect(/WebTransport|HTTP\/3|ML-DSA|Ed25519|AES|Rust|post-quantum/i.test(words)).toBe(false);
  });
});
