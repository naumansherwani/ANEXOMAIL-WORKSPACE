import { expect, test } from "bun:test";

import { feels, isStale, measure, middle, needle, partsOf, plainMs, powerOf, proofOf, roadName, serverTime, sharesOf } from "./live-speed";

const body = JSON.stringify({ result: { data: { components: [{ name: "Storage", state: "operational", ms: 4 }, { name: "Mail delivery", state: "down", ms: null }, { no: 1 }] } } });

test("the numbers come from the signed answer and from the visitor's own clock, a part without a time has none", async () => {
  expect(partsOf(body)).toEqual([{ name: "Storage", state: "operational", ms: 4 }, { name: "Mail delivery", state: "down", ms: null }]);
  for (const b of ["", "x", "[]", "{}"]) expect(partsOf(b)).toEqual([]);
  let t = 0;
  const m = await measure("", async () => ((t += 80), { text: "a", body, check: () => ((t += 2), true) }), () => t);
  expect([m.roadMs, m.checkMs, m.checksPerSecond]).toEqual([80, 2, 500]);
  expect([middle([9, 1, 2]), plainMs(0.05), plainMs(4.26), plainMs(83.4), plainMs(1530)]).toEqual([2, "under 0.1 ms", "4.3 ms", "83 ms", "1.5 s"]);
});

test("the needle: slow on the left, fast on the right, never outside the dial; the reserve of the server only when it said so", () => {
  expect([needle(2000, 2000, 10), needle(9000, 2000, 10), needle(10, 2000, 10), needle(1, 2000, 10), needle(0, 2000, 10)]).toEqual([0, 0, 1, 1, 1]);
  expect(needle(100, 2000, 10)).toBeGreaterThan(needle(200, 2000, 10));
  expect([feels(100), feels(101), feels(1000), feels(1001)]).toEqual(["At once", "Steady flow", "Steady flow", "Slow"]);
  expect(powerOf(JSON.stringify({ result: { data: { power: { processor_free: 85, memory_free: null } } } }))).toEqual({ processor: 85, memory: null });
  for (const b of ["", "null", "{}", '{"power":{"processor_free":900}}']) expect(powerOf(b)).toEqual({ processor: null, memory: null });
});

test("the fingerprints: both hashes, joined to the answer before, and one changed letter gives another one", async () => {
  const a = await proofOf("x", ""), b = await proofOf("x", a.sha256), c = await proofOf("y", a.sha256);
  expect([a.sha256.length, a.sha512.length]).toEqual([64, 128]);
  expect(a.sha256).toBe(new Bun.CryptoHasher("sha256").update("\nx").digest("hex"));
  expect(new Set([a.sha256, b.sha256, c.sha256]).size).toBe(3);
  expect([roadName("h3"), roadName("http/1.1"), roadName(""), roadName(undefined)]).toEqual(["HTTP/3 over QUIC", null, null, null]);
});

test("the shares of the last hour, the time of the server, and an old reading is called old", () => {
  const b = JSON.stringify({ result: { data: { updated_at: "2026-12-31T17:30:00Z", database: { p50_ms: 180, p95_ms: null } } } });
  expect([sharesOf(b), serverTime(b)]).toEqual([{ p50: 180, p95: null }, "2026-12-31T17:30:00Z"] as never);
  expect([serverTime('{"updated_at":"soon"}'), serverTime("")]).toEqual([null, null]);
  expect([isStale("2026-12-31T17:30:00Z", 44_000), isStale("2026-12-31T17:30:00Z", 46_000), isStale(null, 0)]).toEqual([false, true, true]);
});

test("no answer or a false answer gives no number at all", async () => {
  await expect(measure("", async () => { throw new Error("away"); })).rejects.toThrow("away");
  await expect(measure("", async () => ({ text: "a", body, check: () => false }))).rejects.toThrow("answer_not_genuine");
});
