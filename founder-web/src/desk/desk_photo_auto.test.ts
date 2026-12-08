import { test, expect } from "bun:test";
import { faceBox, findSubject, fitCrop, type Rgba } from "./desk_photo_auto";
import { ZOOM_MIN } from "./desk_photo_pure";
const mk = (w: number, h: number, bg: [number, number, number], draw: (x: number, y: number) => [number, number, number] | null): Rgba => {
  const d = new Uint8ClampedArray(w * h * 4); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const c = draw(x, y) ?? bg, i = (y * w + x) * 4; d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2]; d[i + 3] = 255; } return { data: d, width: w, height: h };
};
test("AF-1 a logo on a plain background: the subject box is found and fitted whole inside the circle", () => {
  const img = mk(96, 96, [10, 16, 40], (x, y) => (x > 10 && x < 46 && y > 50 && y < 90 ? [200, 220, 255] : null));   // small subject, lower left
  const f = findSubject(img)!; expect(f.plain).toBe(true);
  expect(f.box.x0).toBeGreaterThan(0.05); expect(f.box.x1).toBeLessThan(0.55); expect(f.box.y0).toBeGreaterThan(0.45); expect(f.box.y1).toBeLessThan(0.97);
  const c = fitCrop(2000, 2000, f);
  expect(c.cx).toBeLessThan(0.4); expect(c.cy).toBeGreaterThan(0.6); expect(c.zoom).toBeGreaterThan(1.2);
});
test("AF-2 a subject bigger than the circle zooms OUT (whole picture, white margin); a photo never zooms out", () => {
  const big = mk(96, 96, [255, 255, 255], (x, y) => (x > 6 && x < 90 && y > 6 && y < 90 ? [0, 0, 0] : null));
  const f = findSubject(big)!; const c = fitCrop(1000, 1000, f); expect(c.zoom).toBeLessThan(1); expect(c.zoom).toBeGreaterThanOrEqual(ZOOM_MIN);
  const photo = mk(96, 96, [0, 0, 0], (x, y) => { const v = ((x * 37 + y * 91) % 255); return [v, (v * 3) % 255, (v * 7) % 255]; });
  const p = findSubject(photo); expect(p === null || p.plain === false).toBe(true);
  expect(fitCrop(1000, 1000, { box: { x0: 0, y0: 0, x1: 1, y1: 1 }, plain: false }).zoom).toBe(1);
});
test("AF-3 nothing stands out, broken input, or no size: the safe default, never a throw", () => {
  expect(findSubject(mk(96, 96, [5, 5, 5], () => null))).toBeNull();
  expect(findSubject({ data: new Uint8Array(4), width: 96, height: 96 })).toBeNull();
  expect(fitCrop(0, 0, null)).toEqual({ zoom: 1, cx: 0.5, cy: 0.5 }); expect(fitCrop(100, 100, null, { zoom: 1.4, cx: 0.5, cy: 0.5 }).zoom).toBe(1.4);
});
test("AF-4 faces from the browser: head and shoulders box inside the picture, none = null", () => {
  expect(faceBox([], 1000, 800)).toBeNull(); expect(faceBox([{ x: 0, y: 0, width: 0, height: 5 }], 1000, 800)).toBeNull();
  const f = faceBox([{ x: 400, y: 200, width: 200, height: 240 }], 1000, 800)!; expect(f.box.x0).toBeGreaterThanOrEqual(0); expect(f.box.x1).toBeLessThanOrEqual(1); expect(f.plain).toBe(false);
  const c = fitCrop(1000, 800, f); expect(c.cx).toBeGreaterThan(0.4); expect(c.cx).toBeLessThan(0.6);
});
test("AF-5 source rules: local only, no outside service, no new network call", async () => {
  const src = await Bun.file(new URL("./desk_photo_auto.ts", import.meta.url).pathname).text();
  expect(src).not.toMatch(/\bfetch\(/); expect(src).not.toContain("XMLHttpRequest"); expect(src).not.toMatch(/https?:\/\//);
});
test("AF-6 the margin takes the colour of the picture's own background", async () => {
  const { marginColour } = await import("./desk_photo_pure");
  const img = mk(96, 96, [10, 16, 40], (x, y) => (x > 30 && x < 60 && y > 30 && y < 60 ? [200, 220, 255] : null)); const f = findSubject(img)!;
  expect(f.bg).toBe("#0a1028"); expect(fitCrop(1000, 1000, f).bg).toBe("#0a1028");
  expect(marginColour({ zoom: 1, cx: 0.5, cy: 0.5 })).toBe("#ffffff"); expect(marginColour({ zoom: 1, cx: 0.5, cy: 0.5, bg: "red;x" })).toBe("#ffffff");
});
