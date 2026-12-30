import { expect, test } from "bun:test";
import { TILT_MAX_DEG, tiltFor, tiltLimit, tiltsOn } from "./card-tilt";

test("a small card leans up to 2.4 degrees, a tall price card far less from top to bottom", () => {
  expect(tiltLimit(390)).toBe(TILT_MAX_DEG);
  expect(tiltLimit(2200)).toBeLessThan(0.5);
  for (const s of [200, 400, 900, 2500]) expect((s / 2) * Math.sin((tiltLimit(s) * Math.PI) / 180)).toBeLessThanOrEqual(9.001);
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
