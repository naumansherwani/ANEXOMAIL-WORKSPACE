// S2 and S3 (13 Dec 2026): the account doors go to Rust first; the old road answers ONLY when the Rust road is not there.
import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { ApiError } from "./api";
import { AFTER_VERIFIED, ANSWER_UNVERIFIED_CODE, ANSWER_UNVERIFIED_STATUS, PUBLIC_VERIFIED, PUBLIC_VERIFIED_S2, PUBLIC_VERIFIED_S4, SignInRoadNotReady, VERIFIED_PREFIXES, isAfterVerified, isVerifiedProcedure, verificationNotTried } from "./answer-verify";
import { meDoorWith, publicDoorWith, type MeRoads, type PublicRoads } from "./account-doors";
import { signedOrEarlierWith } from "./passkey";
import { MAX_NO_FALLBACK_CODE } from "./max-mode";
import { SIGN_IN_NOT_READY } from "./signin";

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

// K11.3.C (28 Dec 2026): every Lovable account feature is kept; the old Bun way back is gone.
describe("a door before sign-in", () => {
  const roads = (rust: PublicRoads["rust"]) => {
    const calls: string[] = [];
    const r: PublicRoads = { rust: async (p, i) => { calls.push(`rust:${p}`); return rust(p, i); } };
    return { r, calls };
  };
  test("the signed Rust answer is used", async () => {
    const { r, calls } = roads(async () => ({ ok: true }));
    expect(await publicDoorWith(r, "auth.forgot", { email: "x" })).toEqual({ ok: true });
    expect(calls).toEqual(["rust:auth.forgot"]);
  });
  test("a Rust road that is not ready is said plainly, never run on Bun", async () => {
    const { r, calls } = roads(async () => { throw new SignInRoadNotReady("engine_without_account_doors"); });
    await expect(publicDoorWith(r, "auth.signup", {})).rejects.toThrow(SIGN_IN_NOT_READY);
    expect(calls).toEqual(["rust:auth.signup"]);
  });
  test("a refusal, a forged answer or a busy engine is final", async () => {
    for (const e of [new ApiError("taken", 409, "address_taken"), new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:code_5`), new ApiError("busy", 503, "auth_temporarily_unavailable")]) {
      const { r, calls } = roads(async () => { throw e; });
      await expect(publicDoorWith(r, "auth.signup", {})).rejects.toBe(e);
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
  const roads = (o: { has: boolean; rust?: () => Promise<unknown> }) => {
    const calls: string[] = [];
    const r: MeRoads = { has: async () => o.has, rust: async (p) => { calls.push(`rust:${p}`); return o.rust ? o.rust() : { ok: true }; } };
    return { r, calls };
  };
  test("an engine with the doors answers", async () => {
    const { r, calls } = roads({ has: true });
    expect(await meDoorWith(r, "me.profile.update", {})).toEqual({ ok: true });
    expect(calls).toEqual(["rust:me.profile.update"]);
  });
  test("an engine without the doors says so plainly, nothing runs on Bun", async () => {
    const { r, calls } = roads({ has: false });
    await expect(meDoorWith(r, "me.profile.update", {})).rejects.toMatchObject({ code: MAX_NO_FALLBACK_CODE });
    expect(calls).toEqual([]);
  });
  test("a refusal, a failed check or an engine that went away is final", async () => {
    for (const e of [new ApiError("Current password is incorrect.", 401, "current_password_wrong"), new ApiError("Data unavailable", ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:seal_bad`), new ApiError("unreachable", 503, "rust_unreachable")]) {
      const { r, calls } = roads({ has: true, rust: async () => { throw e; } });
      await expect(meDoorWith(r, "me.password.change", {})).rejects.toBe(e);
      expect(calls).toEqual(["rust:me.password.change"]);
    }
  });
  test("no old path is written in the account doors any more", () => {
    expect(read("src/lib/account-doors.ts")).not.toMatch(/["'`]\/api\//);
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
