// K11.2 (his 26 Dec 2026 words): every awam door that was still unsigned is now checked by the kernel.
// K2-4, K2-6, K2-11: the browser lists equal the engine lists and the door list, and the public road refuses what it must.
import { beforeEach, describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { ANSWER_UNVERIFIED_STATUS, K2P_VERIFIED, K2_VERIFIED, SignInRoadNotReady, isK2PublicVerified, isK2Verified, isVerifiedProcedure, resetAnswerKeys, rpcPublicVerifiedWith, type PublicDeps } from "./answer-verify";
import { ApiError } from "./api";

const rust = readFileSync("server/rust/ansign_core.rs", "utf8");
const listOf = (name: string) => [...(rust.match(new RegExp("pub const " + name + ": &\\[&str\\] = &\\[([^\\]]*)\\]"))?.[1] ?? "").matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1]);
const doors = JSON.parse(readFileSync("docs/claude/state/K11-2-DOORS.json", "utf8")) as { session: string[]; public: string[]; founder_side: Record<string, string>; target_kernel_count: number };

type Opt = Partial<{ k2: boolean; code: number; header: string | null; status: number; body: string; kernelNull: boolean; throwFetch: boolean }>;
function deps(o: Opt = {}): { d: PublicDeps; calls: string[]; sent: RequestInit[] } {
  const calls: string[] = [];
  const sent: RequestInit[] = [];
  const fetchFn = (async (u: string, i?: RequestInit) => {
    calls.push(`${i?.method ?? "GET"} ${u}`);
    if (u.endsWith("/rpc/answer-keys")) {
      // 32 and 1952 bytes of zeros in base64url: the shapes the key page must have (the pin is enforced only in the built site)
      return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid: "x", ed25519: "A".repeat(43), ml_dsa_65: "A".repeat(2603), wt: 1, pre: 1, acct: 1, ...(o.k2 === false ? {} : { k2: 1 }) }), { status: 200 });
    }
    if (o.throwFetch) throw new Error("net");
    sent.push(i ?? {});
    const h: Record<string, string> = {};
    const sig = o.header === undefined ? "v1.sig" : o.header;
    if (sig) h["x-ax-sig"] = sig;
    return new Response(o.body ?? '{"result":{"data":{"ok":true}}}', { status: o.status ?? 200, headers: h });
  }) as unknown as typeof fetch;
  const kernel = { answerVerify: () => o.code ?? 0 };
  return { calls, sent, d: { fetchFn, kernel: async () => (o.kernelNull ? null : (kernel as never)), nonce: () => "00112233445566778899aabbccddeeff", nowS: () => 1_700_000_005, base: "" } };
}

beforeEach(() => resetAnswerKeys());

describe("K11.2 signed doors", () => {
  test("the browser lists equal the engine lists and the door list, and no door is left unsigned", () => {
    expect(listOf("SIGNED_EXACT_K2")).toEqual([...K2_VERIFIED]);
    expect(listOf("SIGNED_EXACT_K2P")).toEqual([...K2P_VERIFIED]);
    expect([...K2_VERIFIED]).toEqual(doors.session);
    expect([...K2P_VERIFIED]).toEqual(doors.public);
    expect(K2_VERIFIED.length).toBe(59);
    expect(K2P_VERIFIED.length).toBe(13);
    expect(doors.target_kernel_count).toBe(0);
    expect(new Set([...K2_VERIFIED, ...K2P_VERIFIED]).size).toBe(72);
    // exact names only: a door of a signed area never sits in these lists too
    for (const p of [...K2_VERIFIED, ...K2P_VERIFIED]) expect(isVerifiedProcedure(p), p).toBe(false);
  });

  test("his decisions: the session read and the billing answers are signed, the founder door never is", () => {
    for (const p of ["auth.session", "billing.saveTax", "billing.changePlan", "billing.portal", "billing.previewChange", "perf.runQuery", "/account.delete.state"]) expect(isK2Verified(p), p).toBe(true);
    for (const p of ["booking.public.book", "status.public", "locale.bundle", "/movein.request", "signx.check"]) expect(isK2PublicVerified(p), p).toBe(true);
    for (const p of Object.keys(doors.founder_side)) {
      expect(isK2Verified(p) || isK2PublicVerified(p), p).toBe(false);
      expect([...listOf("SIGNED_EXACT_K2"), ...listOf("SIGNED_EXACT_K2P")].includes(p), p).toBe(false);
    }
    for (const p of ["auth.sessionx", "booking.public", "kernel.ticket", "billing.checkout"]) expect(isK2Verified(p) || isK2PublicVerified(p), p).toBe(false);
  });

  test("a public K2 door: a checked answer is shown, sent with the nonce, with no cookie and no token", async () => {
    const { d, calls, sent } = deps();
    expect(await rpcPublicVerifiedWith<{ ok: boolean }>(d, "status.public", {})).toEqual({ ok: true });
    expect(calls).toEqual(["GET /rpc/answer-keys", "POST /rpc/status.public"]);
    const h = sent[0]?.headers as Record<string, string>;
    expect(h["x-ax-nonce"]).toBe("00112233445566778899aabbccddeeff");
    expect(h["authorization"]).toBeUndefined();
    expect(sent[0]?.credentials).toBe("omit");
  });

  test("a changed body, a wrong nonce or a missing signature is Data unavailable, never the old road", async () => {
    for (const o of [{ code: 1 }, { code: 2 }, { code: 4 }, { header: null }, { header: null, status: 500 }] as Opt[]) {
      resetAnswerKeys();
      const e = await rpcPublicVerifiedWith(deps({ code: 1, ...o }).d, "booking.public.page", {}).catch((x) => x);
      expect(e instanceof ApiError && e.status === ANSWER_UNVERIFIED_STATUS, JSON.stringify(o)).toBe(true);
      expect(e).not.toBeInstanceOf(SignInRoadNotReady);
    }
  });

  test("only when the check can not be tried does the plain road answer: older engine, no kernel, unreachable, engine restarting", async () => {
    for (const o of [{ k2: false }, { kernelNull: true }, { throwFetch: true }, { header: null, status: 503 }, { header: null, status: 502 }, { header: null, status: 404 }] as Opt[]) {
      resetAnswerKeys();
      const e = await rpcPublicVerifiedWith(deps(o).d, "locale.bundle", {}).catch((x) => x);
      expect(e, JSON.stringify(o)).toBeInstanceOf(SignInRoadNotReady);
    }
    // a session-list door asked before any session takes the same road and the same rule
    resetAnswerKeys();
    expect(await rpcPublicVerifiedWith(deps({ k2: false }).d, "account.signup.state", {}).catch((x) => x)).toBeInstanceOf(SignInRoadNotReady);
    resetAnswerKeys();
    expect(await rpcPublicVerifiedWith<{ ok: boolean }>(deps().d, "account.signup.state", {})).toEqual({ ok: true });
  });

  test("a signed refusal keeps its own status and plain words (a write is not repeated)", async () => {
    const e = await rpcPublicVerifiedWith(deps({ status: 409, body: '{"error":{"code":"slot_taken","message":"That time was just taken."}}' }).d, "booking.public.book", {}).catch((x) => x);
    expect(e instanceof ApiError && e.status === 409).toBe(true);
  });

  test("rpc() sends both kinds through the kernel check before any other road", () => {
    const src = readFileSync("src/lib/rpc.ts", "utf8");
    const k2 = src.indexOf("isK2Verified(procedure) && sessionToken.get() && (await engineSignsK2())");
    const pub = src.indexOf("(isK2PublicVerified(procedure) || isK2Verified(procedure)) && (await engineSignsK2())");
    const plain = src.indexOf("const viaKernel =");
    expect(k2).toBeGreaterThan(0);
    expect(pub).toBeGreaterThan(k2);
    expect(plain).toBeGreaterThan(pub);
    expect(src.slice(k2, plain)).toContain("if (!verificationNotTried(e)) throw e;");
    expect(src.slice(k2, plain)).toContain("if (!(e instanceof SignInRoadNotReady)) throw e;");
  });
});
