import { readFileSync } from "node:fs";
import { join } from "node:path";
import { expect, test } from "bun:test";

import { feels, isStale, measure, openLiveLine, middle, needle, partsOf, plainMs, serverTime, sharesOf } from "./live-speed";

const body = JSON.stringify({ result: { data: { components: [{ name: "Workspace", state: "operational", ms: 4 }, { name: "Mail delivery", state: "down", ms: null }, { no: 1 }] } } });

test("the numbers come from the signed answer and from the visitor's own clock, a part without a time has none", async () => {
  expect(partsOf(body)).toEqual([{ name: "Workspace", state: "operational", ms: 4 }, { name: "Mail delivery", state: "down", ms: null }]);
  for (const b of ["", "x", "[]", "{}"]) expect(partsOf(b)).toEqual([]);
  let t = 0;
  const m = await measure(async () => ((t += 80), { text: "a", body, check: () => ((t += 2), true) }), () => t);
  expect([m.roadMs, m.checkMs, m.checksPerSecond]).toEqual([80, 2, 500]);
  expect([middle([9, 1, 2]), plainMs(0.05), plainMs(4.26), plainMs(83.4), plainMs(1530)]).toEqual([2, "under 0.1 ms", "4.3 ms", "83 ms", "1.5 s"]);
});

test("the needle: slow on the left, fast on the right, never outside the dial", () => {
  expect([needle(2000, 2000, 10), needle(9000, 2000, 10), needle(10, 2000, 10), needle(1, 2000, 10), needle(0, 2000, 10)]).toEqual([0, 0, 1, 1, 1]);
  expect(needle(100, 2000, 10)).toBeGreaterThan(needle(200, 2000, 10));
  expect([feels(100), feels(101), feels(1000), feels(1001)]).toEqual(["At once", "Steady flow", "Steady flow", "Slow"]);
});

test("the shares of the last hour, the time of the server, and an old reading is called old", () => {
  const b = JSON.stringify({ result: { data: { updated_at: "2026-12-31T17:30:00Z", speed: { p50_ms: 180, p95_ms: null } } } });
  expect([sharesOf(b), serverTime(b)]).toEqual([{ p50: 180, p95: null }, "2026-12-31T17:30:00Z"] as never);
  expect([serverTime('{"updated_at":"soon"}'), serverTime("")]).toEqual([null, null]);
  expect([isStale("2026-12-31T17:30:00Z", 44_000), isStale("2026-12-31T17:30:00Z", 46_000), isStale(null, 0)]).toEqual([false, true, true]);
});

test("no answer or a false answer gives no number at all", async () => {
  await expect(measure(async () => { throw new Error("away"); })).rejects.toThrow("away");
  await expect(measure(async () => ({ text: "a", body, check: () => false }))).rejects.toThrow("answer_not_genuine");
});

test("his 31 Dec 23:07 to 23:27 words: the list of what works stands on the monitor without any hash or storage, and the status page shows speed and must never name the technology behind it", () => {
  const words = /webassembly|\brust\b|tokio|axum|postgres|database|sha-?\d|ed25519|ml-dsa|http\/|\bquic\b|webtransport|processor|memory|storage|fingerprint|signature|kernel|engine/i;
  for (const f of ["components/site/LiveSpeed.tsx", "routes/status.tsx"]) {
    const shown = readFileSync(join(import.meta.dir, "..", f), "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/^\s*\/\/.*$/gm, "").replace(/^import .*$/gm, "");
    const no = f.includes("LiveSpeed") ? /sha-?\d|digest|hash|fingerprint|processor|memory|storage/i : words;
    expect(shown.match(no)?.[0] ?? null).toBeNull();
  }
  // his 23:40 word: the two signature names and the line under Database left the list, everything else stays
  const list = readFileSync(join(import.meta.dir, "..", "components/site/LiveSpeed.tsx"), "utf8");
  expect(list).not.toMatch(/ed25519|ml-dsa|postgres|asked by the engine/i);
  expect(list).toContain('["Database", "", ');
  const engine = readFileSync(join(import.meta.dir, "../../server/rust/b5_glue.rs"), "utf8");
  const door = engine.slice(engine.indexOf("async fn status_public"), engine.indexOf("login procs"));
  for (const w of ['"Storage"', "loadavg", "meminfo", '"power"', '"database"']) expect(door).not.toContain(w);
});

test("the live connection is really opened, timed and closed; without it there is no number", async () => {
  let t = 0, closed = 0;
  const road = (ok: boolean) => class { ready = ok ? ((t += 40), Promise.resolve()) : Promise.reject(new Error("shut")); closed = Promise.resolve(); close() { closed++; } } as never;
  expect(await openLiveLine("https://x:1", road(true), () => t)).toBe(40);
  expect(await openLiveLine("https://x:1", road(false), () => t)).toBeNull();
  expect(await openLiveLine("", road(true), () => t)).toBeNull();
  expect(await openLiveLine("https://x:1", undefined, () => t)).toBeNull();
  const never = class { ready = new Promise(() => {}); closed = Promise.resolve(); close() { closed++; } } as never;
  expect(await openLiveLine("https://x:1", never, () => t, 5)).toBeNull();
  expect(closed).toBe(3);
});
