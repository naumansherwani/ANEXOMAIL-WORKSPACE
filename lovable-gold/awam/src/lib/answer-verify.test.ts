import { describe, expect, test, beforeEach } from "bun:test";
import { readFileSync } from "node:fs";
import { ApiError } from "./api";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { ANSWER_UNVERIFIED_CODE, ANSWER_UNVERIFIED_STATUS, DATA_UNAVAILABLE, VERIFIED_PREFIXES, isVerifiedProcedure, resetAnswerKeys, rpcVerifiedWith, type VerifyDeps } from "./answer-verify";
import { FALLBACKABLE_STATUSES } from "./max-mode";

// The vector is made by the SERVER Rust code (server/rust/ansign_glue.rs test print_vector_for_the_kernel): the browser kernel verifies what the server signed.
const vec = Object.fromEntries(readFileSync("web-wasm/src/answer_vector.txt", "utf8").trim().split("\n").map((l) => [l.slice(7, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });

function deps(over: Partial<{ body: string; header: string; status: number; keysOk: boolean; now: number; kernelNull: boolean }> = {}): { d: VerifyDeps; calls: string[] } {
  const calls: string[] = [];
  const fetchFn = (async (u: string, i?: RequestInit) => {
    calls.push(`${i?.method ?? "GET"} ${u}`);
    if (u.endsWith("/rpc/answer-keys")) {
      if (over.keysOk === false) return new Response("{}", { status: 503 });
      return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid: "x", ed25519: vec["ED_PUB"], ml_dsa_65: vec["PQ_PUB"] }), { status: 200 });
    }
    return new Response(over.body ?? vec["BODY"], { status: over.status ?? 200, headers: { "x-ax-sig": over.header ?? vec["HEADER"] ?? "" } });
  }) as unknown as typeof fetch;
  return {
    calls,
    d: { fetchFn, kernel: async () => (over.kernelNull ? null : kernel), nonce: () => vec["NONCE"] ?? "", nowS: () => over.now ?? 1_700_000_005, base: "", token: () => "tok" },
  };
}

beforeEach(() => resetAnswerKeys());

describe("P4 AW-R52-A: the browser checks every answer of a verified door", () => {
  test("a genuine answer (signed by the server code, both signatures) is shown", async () => {
    const { d, calls } = deps();
    const out = await rpcVerifiedWith<{ ok: boolean }>(d, "dashboard.summary");
    expect(out).toEqual({ ok: true });
    expect(calls).toContain("GET /rpc/answer-keys");
    expect(calls).toContain("POST /rpc/dashboard.summary");
  });

  test("a changed number is refused as Data unavailable, never shown", async () => {
    const { d } = deps({ body: '{"result":{"data":{"ok":false}}}' });
    const e = (await rpcVerifiedWith(d, "dashboard.summary").catch((x) => x)) as ApiError;
    expect(e).toBeInstanceOf(ApiError);
    expect(e.message).toBe(DATA_UNAVAILABLE);
    expect(e.code?.startsWith(ANSWER_UNVERIFIED_CODE)).toBe(true);
  });

  test("a missing header, a missing key page, no kernel and a stale answer are all refused", async () => {
    for (const o of [{ header: "" }, { keysOk: false }, { kernelNull: true }, { now: 1_700_000_000 + 500 }] as const) {
      resetAnswerKeys();
      const { d } = deps(o);
      const e = (await rpcVerifiedWith(d, "dashboard.summary").catch((x) => x)) as ApiError;
      expect(e.message).toBe(DATA_UNAVAILABLE);
    }
  });

  test("an answer for another door is refused", async () => {
    const { d } = deps();
    const e = (await rpcVerifiedWith(d, "dashboard.activity").catch((x) => x)) as ApiError;
    expect(e.message).toBe(DATA_UNAVAILABLE);
  });

  test("the refusal can never fall back to the old Bun path", () => {
    expect(FALLBACKABLE_STATUSES.includes(ANSWER_UNVERIFIED_STATUS)).toBe(false);
  });

  test("only the dashboard doors are verified today, and the list equals the server list", () => {
    expect(isVerifiedProcedure("dashboard.summary")).toBe(true);
    expect(isVerifiedProcedure("/dashboard.ai-usage")).toBe(true);
    expect(isVerifiedProcedure("mail.list")).toBe(false);
    expect(isVerifiedProcedure("dashboard.x y")).toBe(false);
    const rust = readFileSync("server/rust/ansign_core.rs", "utf8");
    const server = [...(rust.match(/SIGNED_PREFIXES: &\[&str\] = &\[([^\]]*)\]/)?.[1] ?? "").matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1]);
    expect(server).toEqual([...VERIFIED_PREFIXES]);
  });
});
