import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { BAD_MS, SLOW_MS, chipTip, speedLevel, speedView } from "./desk_speed_pure";
describe("T2 round trip number", () => {
  test("levels: ok under 400, slow from 400, bad from 1000", () => { expect(speedLevel(42)).toBe("ok"); expect(speedLevel(SLOW_MS - 1)).toBe("ok"); expect(speedLevel(SLOW_MS)).toBe("slow"); expect(speedLevel(BAD_MS - 1)).toBe("slow"); expect(speedLevel(BAD_MS)).toBe("bad"); });
  test("shown only while live and with a real reading, never a fake 0", () => {
    expect(speedView("live", undefined)).toEqual({ show: false });
    for (const s of ["connecting", "stale", "offline"] as const) expect(speedView(s, 50).show).toBe(false);
    expect(speedView("live", NaN).show).toBe(false); expect(speedView("live", -3).show).toBe(false);
    const v = speedView("live", 41.6); expect(v.show && v.text).toBe("42 ms");
  });
  test("plain words in the tips", () => {
    const a = speedView("live", 42), b = speedView("live", 610), c = speedView("live", 1450);
    expect(a.show && a.tip).toContain("Round trip to the Command Center OS: 42 ms");
    expect(b.show && b.tip).toBe("The connection is slower than usual: 610 ms.");
    expect(c.show && c.tip).toContain("very slow: 1450 ms");
  });
  test("the chip tooltip keeps the number, and the base text when there is no number", () => {
    expect(chipTip("Base.", speedView("live", 42))).toContain("42 ms"); expect(chipTip("Base.", speedView("offline", 42))).toBe("Base.");
  });
  test("mounts: the chip draws the number, Settings has its own switch, no banned word", () => {
    const shell = readFileSync("src/desk/DeskShell.tsx", "utf8"), set = readFileSync("src/desk/DeskSettings.tsx", "utf8"), tsx = readFileSync("src/desk/DeskSpeed.tsx", "utf8"), pure = readFileSync("src/desk/desk_speed_pure.ts", "utf8");
    expect(shell).toContain("<DeskSpeedNum"); expect(shell).toContain("chipTip("); expect(set).toContain("Show speed number"); expect(set).toContain("setShowSpeed");
    expect(tsx).toContain('role="status"'); expect(pure).toContain("hub.speed.number.off");
    for (const t of [tsx, pure]) for (const w of ["owner", "administrator", "founder", "Admin Desk"]) expect(t.toLowerCase().includes(w.toLowerCase())).toBe(false);
  });
});
