import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { isPlainBrandClick, type BrandClick } from "./brand-refresh-pure";

const plain: BrandClick = { button: 0, metaKey: false, ctrlKey: false, shiftKey: false, altKey: false, defaultPrevented: false };

describe("brand click refresh", () => {
  test("a plain left click refreshes", () => {
    expect(isPlainBrandClick(plain)).toBe(true);
  });
  test("modifier keys, other buttons and handled clicks keep the browser behaviour", () => {
    expect(isPlainBrandClick({ ...plain, metaKey: true })).toBe(false);
    expect(isPlainBrandClick({ ...plain, ctrlKey: true })).toBe(false);
    expect(isPlainBrandClick({ ...plain, shiftKey: true })).toBe(false);
    expect(isPlainBrandClick({ ...plain, altKey: true })).toBe(false);
    expect(isPlainBrandClick({ ...plain, button: 1 })).toBe(false);
    expect(isPlainBrandClick({ ...plain, defaultPrevented: true })).toBe(false);
  });
  test("the shared workspace shell wires it for every package", () => {
    const shell = readFileSync("src/components/app/AppShell.tsx", "utf8");
    expect(shell).toContain("isPlainBrandClick");
    expect(shell).toContain("window.location.assign(brandHome)");
  });
});
