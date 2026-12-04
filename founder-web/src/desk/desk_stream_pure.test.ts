import { expect, test } from "bun:test";
import { backoffMs, chipText, fatal, overall, splitLines, STALE_MS } from "./desk_stream_pure";
test("lines split on LF, the unfinished rest waits, an endless line is refused", () => {
  expect(splitLines("a\nb\nc")).toEqual({ lines: ["a", "b"], rest: "c" });
  expect(splitLines("a\n\nb\n")).toEqual({ lines: ["a", "b"], rest: "" });
  expect(splitLines("x".repeat(300_000))).toBeNull();
});
test("backoff doubles, caps at 30 s, jitter adds at most 20 %", () => {
  expect(backoffMs(0, 0)).toBe(1000); expect(backoffMs(1, 0)).toBe(2000); expect(backoffMs(3, 0)).toBe(8000); expect(backoffMs(9, 0)).toBe(30000); expect(backoffMs(99, 0)).toBe(30000);
  expect(backoffMs(0, 0.999)).toBeLessThanOrEqual(1200); expect(backoffMs(0, -5)).toBe(1000);
});
test("the page says Live only when all four tracks have a fresh verified frame", () => {
  const now = 100_000, fresh = { summary: now - 1000, services: now - 2000, alerts: now - 500, plans: now - 700 };
  expect(overall(true, true, fresh, now)).toBe("live");
  expect(overall(true, true, { ...fresh, alerts: now - STALE_MS - 1 }, now)).toBe("stale");
  expect(overall(true, true, { summary: now }, now)).toBe("connecting");
  expect(overall(false, false, {}, now)).toBe("connecting"); expect(overall(false, true, fresh, now)).toBe("offline");
});
test("plain words, no technology on the chip; sign-out is not retried", () => {
  expect(chipText("live")).toBe("Live · verified"); expect(chipText("offline")).toContain("Offline");
  expect(fatal("ERR 401")).toBe(true); expect(fatal("ERR 401 bad_mac")).toBe(true); expect(fatal("ERR 503")).toBe(false);
});

// ---- BL-R3A0-DGRAM: the pulse over QUIC DATAGRAM ----
import { parsePong, parsePulse, pingBytes, PulseBook, PULSE_LEN, PULSE_WAIT_MS } from "./desk_stream_pure";
const mk = (track: number, seq: number, fill: number) => { const d = new Uint8Array(PULSE_LEN); d.set([0x41, 0x58, 0x50, 0x31, track]); new DataView(d.buffer).setBigUint64(5, BigInt(seq)); d.fill(fill, 13); return d; };
test("a pulse is exactly 29 bytes of the fixed shape; every other shape is refused", () => {
  expect(parsePulse(mk(2, 7, 0xab))).toEqual({ track: "alerts", seq: 7, digest: "ab".repeat(16) });
  expect(parsePulse(mk(9, 7, 1))).toBeNull(); expect(parsePulse(mk(0, 0, 1))).toBeNull();
  expect(parsePulse(new Uint8Array(28))).toBeNull(); const bad = mk(0, 1, 1); bad[0] = 0x42; expect(parsePulse(bad)).toBeNull();
});
test("ping and pong shapes", () => {
  const p = pingBytes(Uint8Array.from([1, 2, 3, 4, 5, 6, 7, 8])); expect(p.length).toBe(12); expect(Array.from(p.subarray(0, 4))).toEqual([0x41, 0x58, 0x51, 0x31]);
  const g = new Uint8Array(20); g.set([0x41, 0x58, 0x52, 0x31, 1, 2, 3, 4, 5, 6, 7, 8]); expect(parsePong(g)).toBe("0102030405060708");
  expect(parsePong(new Uint8Array(19))).toBeNull(); expect(parsePong(p)).toBeNull();
});
test("the book: same digest on both paths is fine, another digest is refused, either order", () => {
  const a = new PulseBook(); expect(a.pulse({ track: "summary", seq: 1, digest: "aa" }, 0)).toBe("wait"); expect(a.frame("summary", 1, "aa")).toBe("ok");
  const b = new PulseBook(); expect(b.frame("summary", 1, "aa")).toBe("ok"); expect(b.pulse({ track: "summary", seq: 1, digest: "aa" }, 0)).toBe("ok");
  const c = new PulseBook(); c.pulse({ track: "alerts", seq: 3, digest: "aa" }, 0); expect(c.frame("alerts", 3, "bb")).toBe("mismatch");
  const d = new PulseBook(); d.frame("alerts", 3, "bb"); expect(d.pulse({ track: "alerts", seq: 3, digest: "aa" }, 0)).toBe("mismatch");
});
test("a pulse whose signed frame never arrives makes the link overdue; a lost pulse changes nothing", () => {
  const a = new PulseBook(); a.pulse({ track: "plans", seq: 1, digest: "aa" }, 1000);
  expect(a.overdue(1000 + PULSE_WAIT_MS)).toBe(false); expect(a.overdue(1000 + PULSE_WAIT_MS + 1)).toBe(true);
  const b = new PulseBook(); expect(b.frame("plans", 1, "aa")).toBe("ok"); expect(b.overdue(1e9)).toBe(false);
});
