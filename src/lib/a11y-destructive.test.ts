import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";

// A11Y-1 (his 17 Dec 2026 04:38 word): the solid red button and badge carry white text at 4.5:1 or more (WCAG 2.2 AA).
const css = readFileSync(new URL("../styles.css", import.meta.url), "utf8");
const oklch = (name: string): [number, number, number] => {
  const m = css.match(new RegExp(`--${name}:\\s*oklch\\(([\\d.]+) ([\\d.]+) ([\\d.]+)\\)`));
  if (!m) throw new Error(`no ${name}`);
  return [Number(m[1]), Number(m[2]), Number(m[3])];
};
const lum = ([L, C, h]: [number, number, number]) => {
  const a = C * Math.cos((h * Math.PI) / 180);
  const b = C * Math.sin((h * Math.PI) / 180);
  const l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3;
  const m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3;
  const s = (L - 0.0894841775 * a - 1.291485548 * b) ** 3;
  const rgb = [
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
  ].map((x) => Math.max(0, Math.min(1, x)));
  return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2];
};

describe("A11Y-1 solid red with white text", () => {
  test("the fill red reaches 4.5:1 with the white text", () => {
    const fg = lum(oklch("destructive-foreground"));
    const bg = lum(oklch("destructive-fill"));
    expect((fg + 0.05) / (bg + 0.05)).toBeGreaterThanOrEqual(4.5);
  });
  test("the button and the badge use the fill red", () => {
    expect(readFileSync(new URL("../components/ui/button.tsx", import.meta.url), "utf8")).toContain("bg-destructive-fill text-destructive-foreground");
    expect(readFileSync(new URL("../components/ui/badge.tsx", import.meta.url), "utf8")).toContain("bg-destructive-fill text-destructive-foreground");
    expect(css).toContain("--color-destructive-fill: var(--destructive-fill);");
  });
});
