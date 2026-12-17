// O-71 (his 17 Dec 2026 04:57 word: "THEEK HAI HAAN HAI ... ABHI BANE GA"): sign-in is never refused, the limit is on TRUST.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { sessionEndErrorText, trustMark, trustSummary, type DeviceSession } from "./account-sessions-pure";
import { trustedDeviceLine } from "./trusted-devices-pure";
import { trustedDeviceLimit } from "./plan-surface";

const row = (id: string, current: boolean, trusted?: boolean): DeviceSession => ({
  id, device: "Windows", browser: "Chrome", ip: null, location: null, last_seen_at: "2026-12-17T00:00:00Z", current, trusted,
});

describe("O-71 trusted devices", () => {
  test("an untrusted device is marked, a trusted one and an engine that does not say show nothing", () => {
    expect(trustMark(row("a", true, false))).toBe("Not trusted");
    expect(trustMark(row("a", true, true))).toBeNull();
    expect(trustMark(row("a", true))).toBeNull();
  });

  test("the summary counts trusted devices and knows when THIS device is not trusted", () => {
    expect(trustSummary([row("a", false, true), row("b", false, true), row("c", true, false)])).toEqual({ trusted: 2, currentUntrusted: true });
    expect(trustSummary([row("a", true, true)])).toEqual({ trusted: 1, currentUntrusted: false });
    expect(trustSummary([row("a", true)])).toBeNull();
  });

  test("the line says his approved words when this device is not trusted", () => {
    const line = trustedDeviceLine(2, 2, "Basic", true)!;
    expect(line.count).toBe("2 of 2 trusted devices");
    expect(line.note).toContain("Remove one to trust this device.");
    expect(line.note).toContain("12 hours");
    expect(trustedDeviceLine(1, 2, "Basic")!.note).toBe("Your Basic plan keeps up to 2 trusted devices.");
  });

  test("the engine's numbers equal the plan cards (Basic 2, Pro 4, Business 10, Business Pro 50, Premium and Max no limit)", () => {
    const rust = readFileSync("server/rust/sessx_core.rs", "utf8");
    for (const [plan, n] of [["basic", 2], ["pro", 4], ["business", 10], ["business_pro", 50]] as const) {
      expect(trustedDeviceLimit(plan)).toBe(n);
      expect(rust).toContain(`"${plan}" => Some(${n}),`);
    }
    expect(trustedDeviceLimit("business_premium")).toBeNull();
    expect(trustedDeviceLimit("business_max")).toBeNull();
    expect(rust).toContain("pub const UNTRUSTED_SESSION_HOURS: i64 = 12;");
  });

  test("sign-in is never refused for trust: only refresh ends an OLD untrusted session, the vault refuses an untrusted device", () => {
    const login = readFileSync("server/rust/loginx_glue.rs", "utf8");
    const finish = login.slice(login.indexOf("pub(crate) async fn finish"), login.indexOf("async fn refresh"));
    expect(finish).not.toContain("session_trust");
    expect(login).toContain("sc::untrusted_session_over(created, now_ms)");
    expect(readFileSync("server/rust/device_glue.rs", "utf8")).toContain('"error": "device_not_trusted"');
  });

  test("review fix: an untrusted device cannot take over (sign out a trusted device or change the password), forgotten devices hold no place", () => {
    const core = readFileSync("server/rust/sessx_core.rs", "utf8");
    expect(core).toContain("pub fn may_end(caller_trusted: bool, target_trusted: bool, own: bool) -> bool {");
    expect(core).toContain("pub const STALE_DAYS: i64 = 30;");
    expect(readFileSync("server/rust/sessx_glue.rs", "utf8")).toContain("if !sc::may_end(caller, target, false) {");
    expect(readFileSync("server/rust/acctx_glue.rs", "utf8")).toContain("crate::sessx_core::NOT_TRUSTED_PASSWORD_MESSAGE");
    expect(sessionEndErrorText("device_not_trusted")).toContain("Forgot password");
  });
});
