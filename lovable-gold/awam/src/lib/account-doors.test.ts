// S2 and S3 (13 Dec 2026): the account doors go to Rust first; the old road answers ONLY when the Rust road is not there.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { ApiError } from "./api";
import { AFTER_VERIFIED, ANSWER_UNVERIFIED_CODE, ANSWER_UNVERIFIED_STATUS, PUBLIC_VERIFIED, PUBLIC_VERIFIED_S2, PUBLIC_VERIFIED_S4, SignInRoadNotReady, VERIFIED_PREFIXES, isAfterVerified, isVerifiedProcedure, verificationNotTried } from "./answer-verify";
import { meDoorWith, publicDoorWith, type MeRoads, type PublicRoads } from "./account-doors";
import { signedOrEarlierWith } from "./passkey";
import { MAX_NO_FALLBACK_CODE } from "./max-mode";

const root = join(import.meta.dir, "..", "..");
const read = (p: string) => readFileSync(join(root, p), "utf8");
const listOf = (src: string, name: string) => [...src.split("\n").find((l) => l.startsWith(`pub const ${name}`))!.matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1]!);

describe("the door lists of the browser equal the server's", () => {
  const core = read("server/rust/ansign_core.rs");
  test("before sign-in (exact names)", () => {
    expect(listOf(core, "SIGNED_EXACT:")).toEqual([...PUBLIC_VERIFIED]);
    expect(listOf(core, "SIGNED_EXACT_S2")).toEqual([...PUBLIC_VERIFIED_S2]);
    expect(listOf(core, "SIGNED_EXACT_S4")).toEqual([...PUBLIC_VERIFIED_S4]);
    for (const p of ["auth.signup", "auth.signup.appeal", "auth.forgot", "auth.reset", "auth.link.send", "auth.link.verify", "auth.passkey.options", "auth.passkey.verify", "auth.recovery.redeem"]) expect(PUBLIC_VERIFIED_S2).toContain(p);
  });
  test("the passkey doors after sign-in (exact names)", () => {
    expect(listOf(core, "SIGNED_EXACT_AFTER")).toEqual([...AFTER_VERIFIED]);
    expect(isAfterVerified("auth.passkey.status")).toBe(true);
    for (const p of ["auth.session", "auth.passkey.statusx", "auth.passkey", "auth.login"]) expect(isAfterVerified(p)).toBe(false);
  });
  test("me.* is a verified area and every door the engine owns is called by the screens' library", () => {
    expect(VERIFIED_PREFIXES).toContain("me.");
    expect(isVerifiedProcedure("me.password.change")).toBe(true);
    expect(isVerifiedProcedure("mex.password.change")).toBe(false);
    const acct = read("server/rust/acctx_core.rs");
    const lib = read("src/lib/account-doors.ts");
    const doors = [...acct.matchAll(/"((?:auth|me)\.[a-z.]+)"/g)].map((m) => m[1]!).filter((d, i, a) => a.indexOf(d) === i && !["auth.login", "auth.session"].includes(d));
    expect(doors.length).toBeGreaterThanOrEqual(12);
    for (const d of ["auth.signup", "auth.signup.appeal", "auth.forgot", "auth.reset", "auth.link.send", "auth.link.verify", "me.password.change", "me.profile.update", "me.onboarding.complete", "me.recovery.get", "me.recovery.set", "me.address.claim"]) {
      expect(doors).toContain(d);
      expect(lib).toContain(`"${d}"`);
    }
  });
});

describe("a door before sign-in", () => {
  const roads = (rust: PublicRoads["rust"]) => {
    const calls: string[] = [];
    const r: PublicRoads = { rust: async (p, i) => { calls.push(`rust:${p}`); return rust(p, i); }, old: async (c) => { calls.push(`old:${c.path}`); return { via: "old" }; } };
    return { r, calls };
  };
  test("the signed Rust answer is used and the old road is never asked", async () => {
    const { r, calls } = roads(async () => ({ ok: true }));
    expect(await publicDoorWith(r, "auth.forgot", { email: "x" }, { path: "/api/auth/forgot-password", body: {} })).toEqual({ ok: true });
    expect(calls).toEqual(["rust:auth.forgot"]);
  });
  test("ONLY 'the Rust road is not ready' hands over to the old road", async () => {
    const { r, calls } = roads(async () => { throw new SignInRoadNotReady("engine_without_account_doors"); });
    expect(await publicDoorWith(r, "auth.signup", {}, { path: "/api/auth/signup", body: {} })).toEqual({ via: "old" });
    expect(calls).toEqual(["rust:auth.signup", "old:/api/auth/signup"]);
  });
  test("a refusal, a forged answer or a busy engine is final: never the old road", async () => {
    for (const e of [new ApiError("taken", 409, "address_taken"), new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:code_5`), new ApiError("busy", 503, "auth_temporarily_unavailable"), new ApiError("no", 404, "x")]) {
      const { r, calls } = roads(async () => { throw e; });
      await expect(publicDoorWith(r, "auth.signup", {}, { path: "/api/auth/signup" })).rejects.toBe(e);
      expect(calls).toEqual(["rust:auth.signup"]);
    }
  });
  test("the passkey sign-in follows the same rule", async () => {
    let earlier = 0;
    expect(await signedOrEarlierWith(async () => ({ token: "t" }), "auth.passkey.verify", {}, async () => { earlier++; return { token: "old" }; })).toEqual({ token: "t" });
    expect(earlier).toBe(0);
    expect(await signedOrEarlierWith(async () => { throw new SignInRoadNotReady("no_kernel"); }, "auth.passkey.verify", {}, async () => { earlier++; return { token: "old" }; })).toEqual({ token: "old" });
    const bad = new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:code_8`);
    await expect(signedOrEarlierWith(async () => { throw bad; }, "auth.passkey.verify", {}, async () => { earlier++; return { token: "old" }; })).rejects.toBe(bad);
    expect(earlier).toBe(1);
  });
});

describe("an account door after sign-in (me.*)", () => {
  const roads = (o: { has: boolean; max?: boolean; rust?: () => Promise<unknown> }) => {
    const calls: string[] = [];
    const r: MeRoads = { has: async () => o.has, max: () => o.max === true, rust: async (p) => { calls.push(`rust:${p}`); return o.rust ? o.rust() : { ok: true }; }, old: async (c) => { calls.push(`old:${c.method ?? "POST"} ${c.path}`); return { via: "old" }; } };
    return { r, calls };
  };
  const old = { path: "/api/auth/profile", method: "PATCH", body: {} };
  test("an engine with the doors answers; the old road is not asked", async () => {
    const { r, calls } = roads({ has: true });
    expect(await meDoorWith(r, "me.profile.update", {}, old)).toEqual({ ok: true });
    expect(calls).toEqual(["rust:me.profile.update"]);
  });
  test("an engine without the doors is not even asked: the old road answers", async () => {
    const { r, calls } = roads({ has: false });
    expect(await meDoorWith(r, "me.profile.update", {}, old)).toEqual({ via: "old" });
    expect(calls).toEqual(["old:PATCH /api/auth/profile"]);
  });
  test("a refusal or a failed check is final", async () => {
    for (const e of [new ApiError("Current password is incorrect.", 401, "current_password_wrong"), new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:seal_bad`), new ApiError("x", 429, "too_many_attempts")]) {
      const { r, calls } = roads({ has: true, rust: async () => { throw e; } });
      await expect(meDoorWith(r, "me.password.change", {}, old)).rejects.toBe(e);
      expect(calls).toEqual(["rust:me.password.change"]);
    }
  });
  test("an engine that went away mid-call uses the old road, except on Business Max", async () => {
    const gone = new ApiError("unreachable", 503, "rust_unreachable");
    const a = roads({ has: true, rust: async () => { throw gone; } });
    expect(await meDoorWith(a.r, "me.recovery.get", {}, { path: "/api/auth/recovery", method: "GET" })).toEqual({ via: "old" });
    const b = roads({ has: true, max: true, rust: async () => { throw gone; } });
    await expect(meDoorWith(b.r, "me.recovery.get", {}, old)).rejects.toMatchObject({ code: MAX_NO_FALLBACK_CODE });
    const c = roads({ has: false, max: true });
    await expect(meDoorWith(c.r, "me.recovery.get", {}, old)).rejects.toMatchObject({ code: MAX_NO_FALLBACK_CODE });
    expect(c.calls).toEqual([]);
  });
});

describe("the exact doors after sign-in: only a check that could not be TRIED may use the plain road", () => {
  test("not tried", () => {
    for (const w of ["no_kernel", "no_ticket", "no_keys"]) expect(verificationNotTried(new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:${w}`))).toBe(true);
  });
  test("tried and failed is final", () => {
    for (const w of ["code_5", "code_8", "mac_bad", "seal_bad", "wt_unsigned", "no_seal"]) expect(verificationNotTried(new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:${w}`))).toBe(false);
    expect(verificationNotTried(new ApiError("x", 401, "unauthorized"))).toBe(false);
    expect(verificationNotTried(null)).toBe(false);
  });
});

describe("the screens use the doors (no direct call to the old account paths is left)", () => {
  test("wiring", () => {
    const gone: [string, string[]][] = [
      ["src/routes/app.account.tsx", ["/api/auth/change-password", "/api/auth/profile", "/api/auth/recovery"]],
      ["src/routes/auth.tsx", ["/api/auth/signup", "/api/auth/forgot-password", "/api/auth/reset-password", "/api/auth/magic-link"]],
      ["src/routes/auth_.callback.tsx", ["/api/auth/magic-link/verify"]],
      ["src/components/auth/SignupReview.tsx", ["/api/auth/signup-appeal"]],
      ["src/routes/onboarding.tsx", ["/api/auth/onboarding/complete"]],
      ["src/components/site/ConvertToBusiness.tsx", ["/api/auth/onboarding/complete"]],
      ["src/routes/claim.tsx", ["/api/auth/identity/claim"]],
    ];
    for (const [file, paths] of gone) {
      const src = read(file);
      for (const p of paths) expect(src.includes(`"${p}"`)).toBe(false);
      expect(src).toContain("@/lib/account-doors");
    }
  });
});
