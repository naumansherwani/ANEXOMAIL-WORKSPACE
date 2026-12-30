import { expect, test } from "bun:test";
import { TILT_MAX_DEG, tiltFor, tiltLimit, tiltsOn, tiltView } from "./card-tilt";

test("every card leans the same 2.4 degrees, and a tall one never swells at its edge", () => {
  for (const x of [200, 390, 900, 2500]) expect(tiltLimit(x)).toBe(TILT_MAX_DEG);
  expect(tiltLimit(390, 0.5)).toBe(1.2);
  expect(tiltLimit(0)).toBe(0);
  for (const h of [300, 900, 2500]) {
    const forward = (h / 2) * Math.sin((TILT_MAX_DEG * Math.PI) / 180);
    expect(tiltView(390, h) / (tiltView(390, h) - forward)).toBeLessThan(1.02);
  }
});
test("the middle is still, the edges lean opposite ways, nothing passes the limit", () => {
  const m = tiltFor(200, 150, 400, 300);
  expect(Math.abs(m.rx) + Math.abs(m.ry)).toBe(0);
  expect(tiltFor(400, 0, 400, 300)).toEqual({ rx: TILT_MAX_DEG, ry: TILT_MAX_DEG });
  expect(tiltFor(-50, 900, 400, 300)).toEqual({ rx: -TILT_MAX_DEG, ry: -TILT_MAX_DEG });
});
test("public pages move, the workspace and forms pages never", () => {
  for (const p of ["/", "/plans", "/about", "/security/"]) expect(tiltsOn(p)).toBe(true);
  for (const p of ["/app", "/app/crm", "/auth", "/admin/x", "/founder", "/c/abc", "/book/x", "/onboarding"]) expect(tiltsOn(p)).toBe(false);
});
