import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { boundMark, sessionEndErrorText, sessionLooksLikeServer, sessionMeta, sessionTitle, type DeviceSession } from "./account-sessions-pure";
import { isVerifiedProcedure } from "./answer-verify";

const base: DeviceSession = { id: "s", device: null, browser: null, ip: null, location: null, last_seen_at: "2026-12-13T00:00:00Z", current: false };

describe("AW-SIGNIN S1: the signed-in devices list", () => {
  test("a named device keeps its name", () => {
    expect(sessionTitle({ ...base, browser: "Chrome", device: "Windows" })).toBe("Chrome · Windows");
    expect(sessionTitle({ ...base, browser: "Firefox", device: null })).toBe("Firefox");
  });
  test("a device without a name is never called This device unless it is this one", () => {
    expect(sessionTitle({ ...base, known: false })).toBe("Earlier sign-in");
    expect(sessionTitle({ ...base, current: true })).toBe("This device");
  });
  test("the line under the name: place, address, last seen; a local address is not shown", () => {
    const f = () => "T";
    expect(sessionMeta({ ...base, ip: "203.0.113.9" }, f)).toBe("203.0.113.9 · T");
    expect(sessionMeta({ ...base, ip: "127.0.0.1" }, f)).toBe("T");
    expect(sessionMeta({ ...base, ip: "::1", location: "Lahore" }, f)).toBe("Lahore · T");
  });
  test("a program is not a device", () => {
    expect(sessionLooksLikeServer({ ...base, browser: "Bun/1.2", device: "Computer" })).toBe(true);
    expect(sessionLooksLikeServer({ ...base, browser: "Chrome", device: "Windows" })).toBe(false);
  });
  test("T7: a bound session says so in plain words, an unbound one says nothing, and no technology word reaches the page", () => {
    expect(boundMark({ ...base, bound: true })).toBe("Bound to this device");
    expect(boundMark({ ...base, bound: false })).toBeNull();
    expect(boundMark({ ...base })).toBeNull();
    const src = readFileSync(new URL("../routes/app.account.tsx", import.meta.url), "utf8");
    expect(src).toContain("boundMark(s)");
    expect(src).not.toMatch(/DBSC|ES256|device bound session credentials/i);
  });
  test("refusals are said in plain words", () => {
    expect(sessionEndErrorText("session_not_found")).toBe("That device is already signed out.");
    expect(sessionEndErrorText("too_many")).toContain("ten minutes");
    expect(sessionEndErrorText("anything", "X")).toBe("X");
    expect(sessionEndErrorText(undefined)).toBe("Try again in a minute.");
  });
  test("the page asks the Rust doors, never the old Bun path, and the doors are verified doors (four proofs)", () => {
    const src = readFileSync(new URL("../routes/app.account.tsx", import.meta.url), "utf8");
    expect(src).toContain('rpc<DeviceSession[]>("session.list", { ua: browserName() })');
    expect(src).toContain('rpc<{ ok: boolean }>("session.end", { id })');
    expect(src).not.toContain('"/api/auth/sessions"');
    expect(src).not.toContain("/api/auth/sessions/");
    expect(isVerifiedProcedure("session.list")).toBe(true);
    expect(isVerifiedProcedure("session.end")).toBe(true);
    expect(isVerifiedProcedure("sessions.list")).toBe(false);
    expect(isVerifiedProcedure("auth.session")).toBe(false);
  });
});
