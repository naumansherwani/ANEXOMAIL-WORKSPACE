import { expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { AURORA_COLOURS, AURORA_EDGE, AURORA_SIGMA, AURORA_STOPS, AURORA_VMAX, auroraGradient, auroraMargin, auroraSide, blurredAlpha, rawAlpha } from "./aurora_still_pure";
const R = (f: string) => readFileSync(new URL(f, import.meta.url), "utf8");
test("SMOOTH-1 the worked-out picture is the blur of the same light: same total light, soft, round, fading to nothing", () => {
  const S = 952, sg = AURORA_SIGMA, Rm = S / 2 + auroraMargin();
  expect(rawAlpha(0, S)).toBe(1); expect(rawAlpha(AURORA_EDGE * S * Math.SQRT1_2, S)).toBe(0);
  let prev = 2, raw = 0, blur = 0; const dr = 2;
  for (let r = 0; r <= Rm + 200; r += dr) { const b = blurredAlpha(r, S, sg); if (r <= Rm) { expect(b).toBeLessThanOrEqual(prev + 1e-9); prev = b; } raw += rawAlpha(r, S) * r * dr; blur += b * r * dr; }
  expect(Math.abs(blur - raw) / raw).toBeLessThan(0.01);                 // a blur moves light, it never adds or removes any
  expect(blurredAlpha(0, S, sg)).toBeLessThan(1); expect(blurredAlpha(0, S, sg)).toBeGreaterThan(0.7);
  expect(blurredAlpha(Rm, S, sg)).toBeLessThan(0.004);                    // nothing left at the edge of the picture
  expect(blurredAlpha(300, S, 0.0001)).toBeCloseTo(rawAlpha(300, S), 3);  // no blur = the light itself
});
test("SMOOTH-2 the picture is handed over as one plain gradient with the colours of the light", () => {
  const g = auroraGradient(AURORA_COLOURS[0], 952);
  expect(g.startsWith("radial-gradient(circle 746.0px at 50% 50%,rgba(44,79,147,")).toBe(true);
  expect(g.split("rgba(").length - 1).toBe(AURORA_STOPS + 1); expect(g.endsWith("rgba(44,79,147,0.0000) 100.00%)")).toBe(true);
  expect(auroraGradient(AURORA_COLOURS[1], 523)).toContain("rgba(74,58,154,");
  expect(auroraSide(1536, 730)).toBeCloseTo(952.32, 2); expect(auroraSide(390, 844)).toBeCloseTo(523.28, 2);
});
test("SMOOTH-3 the numbers are the numbers of the existing lights, and the existing rules are still there untouched", () => {
  const c = R("./cinema.css");
  expect(c).toContain(`.aurora i{position:absolute;width:${AURORA_VMAX}vmax;height:${AURORA_VMAX}vmax;border-radius:50%;filter:blur(${AURORA_SIGMA}px);opacity:.34;will-change:transform}`);
  expect(c).toContain(`background:radial-gradient(circle,${AURORA_COLOURS[0]} 0%,transparent ${AURORA_EDGE * 100}%);animation:drift1 38s ease-in-out infinite alternate`);
  expect(c).toContain(`background:radial-gradient(circle,${AURORA_COLOURS[1]} 0%,transparent ${AURORA_EDGE * 100}%);opacity:.22;animation:drift2 46s ease-in-out infinite alternate`);
});
test("SMOOTH-4 with the picture ready the live blur is off and the picture sits on the same light; without it nothing changes", () => {
  const c = R("./cinema.css");
  expect(c).toContain('html[data-aurora="still"] .aurora i{filter:none;background:none}');
  expect(c).toContain('html[data-aurora="still"] .aurora i::before{content:"";position:absolute;inset:calc(-1 * var(--au-m));background:var(--au-g1)}');
  expect(c).toContain('html[data-aurora="still"] .aurora i:nth-child(2)::before{background:var(--au-g2)}');
  expect(R("./App.tsx")).toContain('<div className="aurora" aria-hidden="true" ref={bindAurora}><i /><i /></div>');
  const m = R("./aurora_still_pure.ts"); expect(m).toContain('r.setAttribute("data-aurora", "still")'); expect(m).toContain("new ResizeObserver("); expect(m).not.toContain("innerWidth");
});
