import { describe, expect, test, beforeEach } from "bun:test";
import { readFileSync } from "node:fs";
import { ApiError } from "./api";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { MAC_DOMAIN, ANSWER_UNVERIFIED_CODE, ANSWER_UNVERIFIED_STATUS, DATA_UNAVAILABLE, VERIFIED_PREFIXES, isVerifiedProcedure, resetAnswerKeys, rpcVerifiedWith, type VerifyDeps } from "./answer-verify";
import { FALLBACKABLE_STATUSES } from "./max-mode";

// The vector is made by the SERVER Rust code (server/rust/ansign_glue.rs test print_vector_for_the_kernel): the browser kernel verifies what the server signed.
const vec = Object.fromEntries(readFileSync("web-wasm/src/answer_vector.txt", "utf8").trim().split("\n").map((l) => [l.slice(7, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
// ORG-S1 review: the same kind of vector for an Org door with capital letters in its name, made by the SERVER code (print_org_vector_for_the_kernel).
const orgVec = Object.fromEntries(readFileSync("web-wasm/src/answer_vector_org.txt", "utf8").trim().split("\n").map((l) => [l.slice(7, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });

function deps(over: Partial<{ body: string; header: string; status: number; keysOk: boolean; now: number; kernelNull: boolean; mac: string | null; sessionKey: string; noSession: boolean; v: Record<string, string> }> = {}): { d: VerifyDeps; calls: string[] } {
  const calls: string[] = [];
  const V = over.v ?? vec;
  const fetchFn = (async (u: string, i?: RequestInit) => {
    calls.push(`${i?.method ?? "GET"} ${u}`);
    if (u.endsWith("/rpc/answer-keys")) {
      if (over.keysOk === false) return new Response("{}", { status: 503 });
      return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid: "x", ed25519: V["ED_PUB"], ml_dsa_65: V["PQ_PUB"] }), { status: 200 });
    }
    const h: Record<string, string> = { "x-ax-sig": over.header ?? V["HEADER"] ?? "" };
    const mac = over.mac === undefined ? V["MAC"] : over.mac;
    if (mac) h["x-ax-mac"] = mac;
    return new Response(over.body ?? V["BODY"], { status: over.status ?? 200, headers: h });
  }) as unknown as typeof fetch;
  return {
    calls,
    d: { fetchFn, kernel: async () => (over.kernelNull ? null : kernel), nonce: () => V["NONCE"] ?? "", nowS: () => over.now ?? 1_700_000_005, base: "", token: () => "tok", session: async () => (over.noSession ? null : { ticket: "v1.t", key: new TextEncoder().encode(over.sessionKey ?? V["SESSION_KEY"] ?? "") }) },
  };
}

beforeEach(() => resetAnswerKeys());

describe("P4 AW-R52-A: the browser checks every answer of a verified door", () => {
  test("a genuine answer (signed by the server code, both signatures) is shown", async () => {
    const { d, calls } = deps();
    const out = await rpcVerifiedWith<{ ok: boolean }>(d, "dashboard.summary");
    expect(out).toEqual({ ok: true }); // both signatures AND the HMAC made by the server code with the session key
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

  test("ORG-S1: the Org doors are verified doors, look-alike names are not", () => {
    expect(VERIFIED_PREFIXES).toContain("org.");
    for (const p of ["org.overview", "org.members.revoke", "org.breakGlass.grant", "/org.audit.verify"]) expect(isVerifiedProcedure(p)).toBe(true);
    for (const p of ["org", "organisation.list", "mail.list", "org.over view", "org." + "a".repeat(200)]) expect(isVerifiedProcedure(p)).toBe(false);
  });

  test("ORG-S1: a dashboard answer cannot be passed off as an Org answer, and a failed Org check never reaches Bun", async () => {
    const { d } = deps();
    const e = (await rpcVerifiedWith(d, "org.overview").catch((x) => x)) as ApiError;
    expect(e).toBeInstanceOf(ApiError);
    expect(e.message).toBe(DATA_UNAVAILABLE);
    expect(e.status).toBe(ANSWER_UNVERIFIED_STATUS);
    expect(FALLBACKABLE_STATUSES).not.toContain(e.status);
  });

  test("ORG-S1 review: an answer the SERVER code signed for a camelCase Org door is accepted (both signatures and the HMAC), nothing else", async () => {
    const door = (orgVec["PATH"] ?? "").replace("/rpc/", "");
    expect(door).toBe("org.members.blastRadius");
    const { d, calls } = deps({ v: orgVec });
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(d, door)).toEqual({ ok: true, org: 1 });
    expect(calls).toContain("POST /rpc/org.members.blastRadius");
    // the same bytes presented for another Org door, for the dashboard, with a changed number or with a wrong HMAC are all refused
    for (const [what, call, over] of [
      ["another Org door", "org.members.revoke", {}],
      ["the dashboard", "dashboard.summary", {}],
      ["a changed number", door, { body: '{"result":{"data":{"ok":true,"org":2}}}' }],
      ["a wrong HMAC", door, { mac: "v1." + "0".repeat(64) }],
    ] as const) {
      resetAnswerKeys();
      const e = (await rpcVerifiedWith(deps({ v: orgVec, ...over }).d, call).catch((x) => x)) as ApiError;
      expect(e.message, what).toBe(DATA_UNAVAILABLE);
      expect(e.status, what).toBe(ANSWER_UNVERIFIED_STATUS);
    }
  });

  test("ORG-S1: rpc.ts sends every verified door, Org included, through the check", () => {
    const src = readFileSync("src/lib/rpc.ts", "utf8");
    expect(src).toContain("if (isVerifiedProcedure(procedure)) return rpcVerified<T>(procedure, input);");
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

describe("P4-4: the HMAC is part of the check", () => {
  const refused = async (o: Parameters<typeof deps>[0]) => {
    resetAnswerKeys();
    const { d, calls } = deps(o);
    const e = (await rpcVerifiedWith(d, "dashboard.summary").catch((x) => x)) as ApiError;
    return { e, calls };
  };

  test("a missing MAC is refused even when both signatures are good", async () => {
    const { e } = await refused({ mac: null });
    expect(e.message).toBe(DATA_UNAVAILABLE);
    expect(e.code).toBe(`${ANSWER_UNVERIFIED_CODE}:mac_missing`);
    expect(e.status).toBe(ANSWER_UNVERIFIED_STATUS);
  });

  test("a wrong MAC, a MAC of another length or case, and a MAC with another version are refused", async () => {
    const good = (vec["MAC"] ?? "").slice(3);
    for (const bad of [`v1.${"0".repeat(64)}`, `v1.${good.slice(0, 63)}`, `v1.${good.toUpperCase()}`, `v2.${good}`, good]) {
      const { e } = await refused({ mac: bad });
      expect(e.message).toBe(DATA_UNAVAILABLE);
    }
    const { e } = await refused({ mac: `v1.${"0".repeat(64)}` });
    expect(e.code).toBe(`${ANSWER_UNVERIFIED_CODE}:mac_bad`);
  });

  test("a MAC made with another session key is refused", async () => {
    const { e } = await refused({ sessionKey: "f".repeat(64) });
    expect(e.code).toBe(`${ANSWER_UNVERIFIED_CODE}:mac_bad`);
  });

  test("no session ticket means the call is not even made, and the refusal can never reach Bun", async () => {
    const { e, calls } = await refused({ noSession: true });
    expect(e.code).toBe(`${ANSWER_UNVERIFIED_CODE}:no_ticket`);
    expect(calls.some((c) => c.startsWith("POST"))).toBe(false);
    expect(FALLBACKABLE_STATUSES.includes(e.status)).toBe(false);
  });

  test("the browser sends its ticket in x-ax-ticket", async () => {
    const seen: string[] = [];
    const { d } = deps();
    const f = d.fetchFn;
    d.fetchFn = (async (u: string, i?: RequestInit) => {
      if (i?.method === "POST") seen.push(new Headers(i.headers).get("x-ax-ticket") ?? "");
      return f(u, i);
    }) as typeof fetch;
    await rpcVerifiedWith(d, "dashboard.summary");
    expect(seen).toEqual(["v1.t"]);
  });

  test("the MAC text and the header names equal the server's (ansign_core.rs)", () => {
    const rust = readFileSync("server/rust/ansign_core.rs", "utf8");
    expect(rust).toContain(`MAC_DOMAIN: &str = "${MAC_DOMAIN}"`);
    expect(rust).toContain('TICKET_HEADER: &str = "x-ax-ticket"');
    expect(rust).toContain('MAC_HEADER: &str = "x-ax-mac"');
  });
});
