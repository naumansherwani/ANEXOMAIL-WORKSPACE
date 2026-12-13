// The low-data pop-up must never come back on its own (his 13 Dec 2026 order, six months of the same bug).
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { resolveLowData } from "./network";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");

describe("resolveLowData", () => {
  test("pinned low is low, pinned full is never low", () => {
    expect(resolveLowData("low", false)).toBe(true);
    expect(resolveLowData("low", true)).toBe(true);
    expect(resolveLowData("full", false)).toBe(false);
    expect(resolveLowData("full", true)).toBe(false);
  });
  test("auto follows only the browser's own Save-Data setting", () => {
    expect(resolveLowData("auto", true)).toBe(true);
    expect(resolveLowData("auto", false)).toBe(false);
  });
  test("the function has no way to take the radio estimate", () => {
    expect(resolveLowData.length).toBe(2);
  });
});

describe("the source never uses the radio estimate or pops a chip by itself", () => {
  test("network.ts does not decide anything from effectiveType", () => {
    const src = read("src/lib/network.ts");
    expect(src.includes('=== "2g"')).toBe(false);
    expect(src.includes('"slow-2g" ||')).toBe(false);
    expect(src).toContain("const lowData = resolveLowData(state.mode, state.saveData);");
  });
  test("the chip shows only for a pinned low mode", () => {
    const src = read("src/components/app/CrossPlatformBar.tsx");
    expect(src).toContain('if (net.mode === "low" && inApp) {');
    expect(src.includes("if (net.lowData && inApp)")).toBe(false);
  });
});
