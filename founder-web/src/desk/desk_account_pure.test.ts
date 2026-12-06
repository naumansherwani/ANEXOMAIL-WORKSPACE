import { describe, expect, test } from "bun:test";
import { FACTOR, SPEEDS, breathSeconds, readLight, readLook, readSpeed, setLight, setLook, setSpeed } from "./desk_account_pure";
const mem = new Map<string, string>();
(globalThis as unknown as { window: unknown }).window = { localStorage: { getItem: (k: string) => mem.get(k) ?? null, setItem: (k: string, v: string) => void mem.set(k, v), removeItem: (k: string) => void mem.delete(k) }, dispatchEvent: () => true };
describe("hub account button settings", () => {
  test("same speed factors as the founder side; Slow is 10 s a breath", () => { expect(FACTOR).toEqual({ slow: 2, medium: 1.25, fast: 0.85, max: 0.6 }); expect(breathSeconds("slow")).toBe(10); expect(breathSeconds("max")).toBe(3); expect(SPEEDS.map((s) => s.value)).toEqual(["slow", "medium", "fast", "max"]); });
  test("defaults are Glass crest, light on, Medium", () => { expect(readLook()).toBe("glass"); expect(readLight()).toBe(true); expect(readSpeed()).toBe("medium"); });
  test("each setting is stored on its own and read back", () => { setLook("seal"); setLight(false); setSpeed("fast"); expect([readLook(), readLight(), readSpeed()]).toEqual(["seal", false, "fast"]); setLook("glass"); setLight(true); setSpeed("medium"); expect([readLook(), readLight(), readSpeed()]).toEqual(["glass", true, "medium"]); });
  test("a bad stored value falls back to the default", () => { mem.set("hub.account.light.speed", "warp"); mem.set("hub.account.look", "x"); expect(readSpeed()).toBe("medium"); expect(readLook()).toBe("glass"); });
});
