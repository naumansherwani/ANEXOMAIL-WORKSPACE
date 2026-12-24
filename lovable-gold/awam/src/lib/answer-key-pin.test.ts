import { describe, expect, test, beforeEach } from "bun:test";
import { readFileSync } from "node:fs";
import { PINNED_ANSWER_KEYS, PINNED_ANSWER_KEYS_SHA512, answerKeyFingerprint, answerKeyFingerprint512, answerKeysPinned } from "./answer-key-pin";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { DATA_UNAVAILABLE, resetAnswerKeys, rpcVerifiedWith, type VerifyDeps } from "./answer-verify";

// The repo's test vector (made by the SERVER code): its seeds are in the repo, so it must NEVER be a pin.
const vec = Object.fromEntries(readFileSync("web-wasm/src/answer_vector.txt", "utf8").trim().split("\n").map((l) => [l.slice(7, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const b = (s: string) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/") + "=".repeat((4 - (s.length % 4)) % 4)), (c) => c.charCodeAt(0));
const ed = b(vec["ED_PUB"]);
const pq = b(vec["PQ_PUB"]);
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });

beforeEach(() => resetAnswerKeys());

function deps(pins: readonly string[], kid: string): VerifyDeps {
  const fetchFn = (async (u: string) => {
    if (u.endsWith("/rpc/answer-keys")) return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid, ed25519: vec["ED_PUB"], ml_dsa_65: vec["PQ_PUB"], wt: 1, seal: "hmac-sha512(sha-256+sha-512)" }));
    const h: Record<string, string> = { "x-ax-sig": vec["HEADER"], "x-ax-mac": vec["MAC"], "x-ax-seal": vec["SEAL"] };
    return new Response(vec["BODY"], { status: 200, headers: h });
  }) as unknown as typeof fetch;
  return { fetchFn, kernel: async () => kernel, nonce: () => vec["NONCE"], nowS: () => 1_700_000_005, base: "", token: () => "tok", session: async () => ({ ticket: "v1.t", key: new TextEncoder().encode(vec["SESSION_KEY"]) }), pins };
}

describe("P4-6: the awam answer keys are pinned in the page code", () => {
  test("the live pin is his server's key (key id 2fea2f25ccc4c27c = its first 8 bytes), 64 hex, and the only pin", () => {
    expect(PINNED_ANSWER_KEYS.length).toBe(1);
    expect(PINNED_ANSWER_KEYS[0]).toMatch(/^[0-9a-f]{64}$/);
    expect(PINNED_ANSWER_KEYS[0].slice(0, 16)).toBe("2fea2f25ccc4c27c");
  });

  test("the repo's test keys are NEVER pinned (their seeds are public)", async () => {
    const fp = await answerKeyFingerprint(ed, pq);
    expect(PINNED_ANSWER_KEYS).not.toContain(fp);
    expect(await answerKeysPinned(fp.slice(0, 16), ed, pq)).toBe(false);
  });

  test("keys whose fingerprint is pinned and whose key id matches are accepted; a wrong key id, a wrong size or a foreign pin are refused", async () => {
    const fp = await answerKeyFingerprint(ed, pq);
    expect(await answerKeysPinned(fp.slice(0, 16), ed, pq, [fp])).toBe(true);
    expect(await answerKeysPinned("0000000000000000", ed, pq, [fp])).toBe(false);
    expect(await answerKeysPinned(fp.slice(0, 16), ed.slice(1), pq, [fp])).toBe(false);
    expect(await answerKeysPinned(fp.slice(0, 16), ed, pq.slice(0, 100), [fp])).toBe(false);
    expect(await answerKeysPinned(fp.slice(0, 16), ed, pq, ["a".repeat(64)])).toBe(false);
    expect(await answerKeysPinned("x", ed, pq, [fp])).toBe(false);
  });

  test("ETSI TS 119 312: the built site demands the SHA-512 fingerprint too, and the live SHA-512 pin is 128 hex", async () => {
    expect(PINNED_ANSWER_KEYS_SHA512.length).toBeGreaterThan(0);
    for (const p of PINNED_ANSWER_KEYS_SHA512) expect(p).toMatch(/^[0-9a-f]{128}$/);
    expect(Object.isFrozen(PINNED_ANSWER_KEYS_SHA512)).toBe(true);
    const ed = new Uint8Array(32).fill(7), pq = new Uint8Array(1952).fill(9);
    const fp = await answerKeyFingerprint(ed, pq), fp5 = await answerKeyFingerprint512(ed, pq);
    expect(fp5).toMatch(/^[0-9a-f]{128}$/);
    expect(await answerKeysPinned(fp.slice(0, 16), ed, pq, [fp], [fp5])).toBe(true);
    expect(await answerKeysPinned(fp.slice(0, 16), ed, pq, [fp], ["c".repeat(128)])).toBe(false);
    const src = readFileSync("src/lib/answer-verify.ts", "utf8");
    expect(src).toContain("PIN_ENFORCED ? PINNED_ANSWER_KEYS_SHA512");
    expect(src).toContain("answer keys refused: key id");
  });

  test("review fixes: the pin list cannot be changed at run time, and the switch is the plain import.meta.env.PROD Vite replaces", () => {
    expect(Object.isFrozen(PINNED_ANSWER_KEYS)).toBe(true);
    expect(() => (PINNED_ANSWER_KEYS as string[]).push("b".repeat(64))).toThrow();
    const src = readFileSync("src/lib/answer-key-pin.ts", "utf8");
    expect(src).toContain("export const PIN_ENFORCED: boolean = import.meta.env.PROD === true;");
  });

  test("end to end: a pinned key page lets the genuine answer through; a swapped key page is Data unavailable", async () => {
    const fp = await answerKeyFingerprint(ed, pq);
    expect(await rpcVerifiedWith<{ ok: boolean }>(deps([fp], fp.slice(0, 16)), "dashboard.summary")).toEqual({ ok: true });
    resetAnswerKeys();
    let msg = "";
    try { await rpcVerifiedWith(deps(PINNED_ANSWER_KEYS, fp.slice(0, 16)), "dashboard.summary"); } catch (e) { msg = (e as Error).message; }
    expect(msg).toContain(DATA_UNAVAILABLE);
  });

  test("the pin sits on the one door every verified call uses (loadKeys), so statements, sign-in and price answers are covered too", () => {
    const src = readFileSync("src/lib/answer-verify.ts", "utf8");
    expect(src).toContain("if (pins && !(await answerKeysPinned(j.kid, edPub, pqPub, pins, pins512))) {");
    expect(src).toContain('throw new Error("keys_not_pinned");');
    expect((src.match(/\/rpc\/answer-keys`/g) ?? []).length).toBe(1);
  });
});
