import { expect, test } from "bun:test";
test("sbedge: default on, off persists and sets the attribute", async () => {
  const store: Record<string, string> = {};
  const attrs: Record<string, string> = {};
  (globalThis as any).window = { localStorage: { getItem: (k: string) => store[k] ?? null, setItem: (k: string, v: string) => { store[k] = v; }, removeItem: (k: string) => { delete store[k]; } }, dispatchEvent: () => true };
  (globalThis as any).Event = class { constructor(public type: string) {} };
  (globalThis as any).document = { documentElement: { setAttribute: (k: string, v: string) => { attrs[k] = v; } } };
  const m = await import("./sbedge_pure");
  expect(m.sbEdgeOff()).toBe(false);
  m.setSbEdgeOff(true); expect(m.sbEdgeOff()).toBe(true); expect(attrs["data-sbedge"]).toBe("off");
  m.setSbEdgeOff(false); expect(m.sbEdgeOff()).toBe(false); expect(attrs["data-sbedge"]).toBe("on");
});
