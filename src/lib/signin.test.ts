// S1b (13 Dec 2026): the signed sign-in doors. The vector is made by the SERVER Rust code (ansign_glue.rs print_signin_vector_for_the_kernel).
import { beforeEach, describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { PUBLIC_VERIFIED, resetAnswerKeys, rpcPublicVerifiedWith, SignInRoadNotReady, ANSWER_UNVERIFIED_STATUS, type PublicDeps } from "./answer-verify";
import { COMPANY_NAME_NOT_READY, SIGN_IN_NOT_READY, refreshViaRust, signInWith, signOutServer, type SignInRoads } from "./signin";
import { ApiError } from "./api";

const V = Object.fromEntries(readFileSync("web-wasm/src/answer_vector_signin.txt", "utf8").trim().split("\n").map((l) => [l.slice(7, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });

function deps(o: Partial<{ pre: boolean; keysOk: boolean; body: string; header: string | null; status: number; kernelNull: boolean; throwFetch: boolean }> = {}): { d: PublicDeps; calls: string[] } {
  const calls: string[] = [];
  const fetchFn = (async (u: string, i?: RequestInit) => {
    calls.push(`${i?.method ?? "GET"} ${u}`);
    if (u.endsWith("/rpc/answer-keys")) {
      if (o.keysOk === false) return new Response("{}", { status: 503 });
      return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid: "x", ed25519: V["ED_PUB"], ml_dsa_65: V["PQ_PUB"], wt: 1, ...(o.pre === false ? {} : { pre: 1 }) }), { status: 200 });
    }
    if (o.throwFetch) throw new Error("net");
    const h: Record<string, string> = {};
    const sig = o.header === undefined ? V["HEADER"] : o.header;
    if (sig) h["x-ax-sig"] = sig;
    expect((i?.headers as Record<string, string>)["x-ax-nonce"]).toBe(V["NONCE"]);
    expect(String(i?.body)).not.toContain("x-ax-ticket");
    return new Response(o.body ?? V["BODY"], { status: o.status ?? 200, headers: h });
  }) as unknown as typeof fetch;
  return { calls, d: { fetchFn, kernel: async () => (o.kernelNull ? null : kernel), nonce: () => V["NONCE"] ?? "", nowS: () => 1_700_000_005, base: "" } };
}

beforeEach(() => resetAnswerKeys());

describe("S1b signed sign-in doors", () => {
  test("the browser list equals the server's exact list", () => {
    const src = readFileSync("server/rust/ansign_core.rs", "utf8");
    const line = src.split("\n").find((l) => l.startsWith("pub const SIGNED_EXACT"))!;
    const server = [...line.matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1]);
    expect(server).toEqual([...PUBLIC_VERIFIED]);
  });

  test("a genuine signed answer from the server is accepted (two signatures, no ticket)", async () => {
    const { d, calls } = deps();
    const a = await rpcPublicVerifiedWith<{ token: string; refresh_token: string }>(d, "auth.login", { email: "a", password: "b" });
    expect(a.token).toBe("h.e30.sig");
    expect(calls).toEqual(["GET /rpc/answer-keys", "POST /rpc/auth.login"]);
  });

  test("a changed answer, a missing signature or another door's signature is refused and NEVER handed to the old road", async () => {
    for (const o of [{ body: V["BODY"]!.replace("r1", "r2") }, { header: null, status: 200 }, { header: V["HEADER"]!.replace(/\.[^.]+$/, ".AAAA") }]) {
      resetAnswerKeys();
      const e = await rpcPublicVerifiedWith(deps(o).d, "auth.login", {}).catch((x) => x);
      expect(e).toBeInstanceOf(ApiError);
      expect(e).not.toBeInstanceOf(SignInRoadNotReady);
      expect((e as ApiError).status).toBe(ANSWER_UNVERIFIED_STATUS);
    }
    resetAnswerKeys();
    const other = await rpcPublicVerifiedWith(deps().d, "auth.refresh", {}).catch((x) => x);
    expect((other as ApiError).status).toBe(ANSWER_UNVERIFIED_STATUS);
  });

  test("the old road answers only when the Rust road is not ready", async () => {
    for (const o of [{ pre: false }, { keysOk: false }, { kernelNull: true }, { throwFetch: true }, { header: null, status: 502 }, { header: null, status: 503 }, { header: null, status: 404 }]) {
      resetAnswerKeys();
      const e = await rpcPublicVerifiedWith(deps(o).d, "auth.login", {}).catch((x) => x);
      expect(e).toBeInstanceOf(SignInRoadNotReady);
    }
    expect(await rpcPublicVerifiedWith(deps().d, "auth.session", {}).catch((x) => x)).toBeInstanceOf(SignInRoadNotReady);
  });

  test("24 Dec 2026: the awam site never asks the old Bun roads (sign-out, refresh, AI escalate)", async () => {
    let calls = 0;
    const store = new Map<string, string>();
    const g = globalThis as unknown as { window?: unknown };
    const hadWindow = "window" in g;
    if (!hadWindow) g.window = { localStorage: { getItem: (k: string) => store.get(k) ?? null, setItem: (k: string, v: string) => void store.set(k, v), removeItem: (k: string) => void store.delete(k) } };
    const { sessionToken } = await import("./api");
    sessionToken.set("tok");
    await signOutServer(async () => { calls += 1; if (calls === 1) throw new Error("busy"); return { ok: true }; }, async () => {});
    expect(calls).toBe(2);
    const sig = readFileSync("src/lib/signin.ts", "utf8");
    expect(sig).not.toContain('api("/api/auth/logout"');
    expect(sig).toContain("throw new Error(SIGN_IN_NOT_READY);");
    const apiSrc = readFileSync("src/lib/api.ts", "utf8");
    expect(apiSrc).toContain("if (OLD_REFRESH_RETIRED) return false;");
    const comp = readFileSync("src/lib/compose.ts", "utf8");
    expect(comp).not.toContain("/api/leo"); // K11.3.D: the Leo calls live only in the AI product file, and only on the AI host
    expect(readFileSync("src/lib/ai-compose.ts", "utf8")).toContain('? api("/api/leo/escalate"');
    expect(readFileSync("src/lib/ai-compose.ts", "utf8")).toContain("isAiHost()");
    if (!hadWindow) delete g.window;
  });

  test("signInWith: Rust answer kept; not-ready never goes to the old road for awam; a refusal is shown; the founder page never opens the old road either", async () => {
    const seen: string[] = [];
    const mk = (rust: SignInRoads["rust"]): SignInRoads => ({ rust: async (p, i) => (seen.push(`rust ${p}`), rust(p, i)), keep: (r) => seen.push(`keep ${String(r)}`) });
    expect(await signInWith<{ token: string }>(mk(async () => ({ token: "rust-tok", refresh_token: "r9", expires_at: 1 })), "a", "b", false)).toEqual({ token: "rust-tok", refresh_token: "r9", expires_at: 1 });
    expect(seen).toEqual(["rust auth.login", "keep r9"]);
    seen.length = 0;
    await expect(signInWith<{ token: string }>(mk(async () => { throw new SignInRoadNotReady("x"); }), "a", "b", false)).rejects.toThrow(SIGN_IN_NOT_READY);
    expect(seen).toEqual(["rust auth.login"]);
    seen.length = 0;
    const refused = await signInWith(mk(async () => { throw new ApiError("That email and password did not match.", 401, "invalid_credentials"); }), "a", "b", false).catch((x) => x);
    expect((refused as ApiError).status).toBe(401);
    expect(seen).toEqual(["rust auth.login"]);
    seen.length = 0;
    await expect(signInWith<{ token: string }>(mk(async () => { throw new ApiError("Founder signs in on the founder workspace.", 403, "founder_portal_only"); }), "a", "b", true)).rejects.toMatchObject({ code: "founder_portal_only" });
    expect(seen).toEqual(["rust auth.login"]);
    expect(readFileSync("src/lib/signin.ts", "utf8")).not.toContain("/api/auth/login");
  });

  test("refreshViaRust maps the answers", async () => {
    expect(await refreshViaRust("r", { rust: async () => ({ token: "t2", refresh_token: "r2" }) })).toEqual({ token: "t2", refresh_token: "r2" });
    expect(await refreshViaRust("r", { rust: async () => { throw new SignInRoadNotReady("x"); } })).toBe("not_ready");
    expect(await refreshViaRust("r", { rust: async () => { throw new ApiError("refresh_invalid", 401, "refresh_invalid"); } })).toBe("invalid");
    expect(await refreshViaRust("r", { rust: async () => { throw new ApiError("busy", 503, "x"); } })).toBe("later");
    expect(await refreshViaRust("r", { rust: async () => { throw new ApiError("x", ANSWER_UNVERIFIED_STATUS, "answer_unverified"); } })).toBe("later");
  });

  test("the wiring: login page, refresh and sign out use the new road", () => {
    expect(readFileSync("src/routes/auth.tsx", "utf8")).toContain("await signIn<LoginResult>(mailbox, password, founderLogin)");
    expect(readFileSync("src/lib/api.ts", "utf8")).toContain("m.refreshViaRust(rt)");
    expect(readFileSync("src/lib/auth.tsx", "utf8")).toContain("await signOutServer((proc) => rpc(proc))");
  });
});

// S5 TWO-ID (15 Dec 2026): a company address is NEVER handed to the old road (it knows only name@anexomail.com and would read it as another account's name).
describe("S5 TWO-ID: a company address and the old road", () => {
  test("the signed door answers for a company address", async () => {
    const asked: string[] = [];
    const r: SignInRoads = {
      rust: async (_p, input) => { asked.push((input as { email: string }).email); return { token: "t.t.t" }; },
      old: async () => { throw new Error("the old road must not be asked"); },
      keep: () => {},
    };
    const a = await signInWith<{ token: string }>(r, "ali@example.com", "pw", false);
    expect(a.token).toBe("t.t.t");
    expect(asked).toEqual(["ali@example.com"]);
  });
  test("when the signed road is not ready, a company address gets a plain message and the old road is not asked", async () => {
    let old = 0;
    const r: SignInRoads = {
      rust: async () => { throw new SignInRoadNotReady("engine_old"); },
      old: async () => { old += 1; return { token: "x" }; },
      keep: () => {},
    };
    await expect(signInWith(r, "ali@example.com", "pw", false)).rejects.toThrow(COMPANY_NAME_NOT_READY);
    expect(old).toBe(0);
    // 24 Dec 2026: name@anexomail.com no longer falls to the old road either (E269 passkey-only, DBSC and trusted devices live only on the Rust road)
    await expect(signInWith(r, "ali@anexomail.com", "pw", false)).rejects.toThrow(SIGN_IN_NOT_READY);
    expect(old).toBe(0);
  });
});
