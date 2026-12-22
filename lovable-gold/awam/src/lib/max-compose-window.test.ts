import { describe, expect, test } from "bun:test";
import { initialBox, moveBox, readSize, resizeBox, MIN_H, MIN_W } from "./max-compose-window";

const V = { w: 1536, h: 864 };
describe("Business Max compose window geometry", () => {
  test("opens centred at the founder size", () => {
    const b = initialBox(V);
    expect(b.w).toBe(760);
    expect(b.x).toBe(388);
    expect(b.y).toBeGreaterThanOrEqual(12);
  });
  test("dragging never loses the title bar", () => {
    const b = initialBox(V);
    expect(moveBox(b, 5000, 5000, V).y).toBe(V.h - 56);
    expect(moveBox(b, -5000, -5000, V).y).toBe(12);
    expect(moveBox(b, -5000, 0, V).x).toBe(12 - b.w + 120);
  });
  test("resizing keeps the minimum and the screen", () => {
    const b = initialBox(V);
    const small = resizeBox(b, "se", -5000, -5000, V);
    expect(small.w).toBe(MIN_W);
    expect(small.h).toBe(MIN_H);
    const big = resizeBox(b, "e", 5000, 0, V);
    expect(big.x + big.w).toBe(V.w - 12);
    const left = resizeBox(b, "w", 100, 0, V);
    expect(left.x + left.w).toBe(b.x + b.w);
  });
  test("a saved size is read only when it makes sense", () => {
    expect(readSize('{"w":800,"h":600}')).toEqual({ w: 800, h: 600 });
    for (const bad of [null, "x", '{"w":10,"h":600}', '{"w":"800","h":600}']) expect(readSize(bad)).toBeNull();
  });
});
