// K11.3.D (his 28 Dec 2026 10:56 word "3b.3D Missing Rust darwaze"): the last awam doors that left the old Bun server are signed and checked by the kernel.
// The browser lists equal the engine lists, the public road refuses an older engine and a forged answer, and no screen file names an old route any more.
import { beforeEach, describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { K3P_VERIFIED, K3_VERIFIED, K4_LATER, SignInRoadNotReady, isK3PublicVerified, isK3Verified, resetAnswerKeys, rpcPublicVerifiedWith, type PublicDeps } from "./answer-verify";

const rust = readFileSync("server/rust/ansign_core.rs", "utf8");
const listOf = (name: string) => [...(rust.match(new RegExp("pub const " + name + ": &\\[&str\\] = &\\[([^\\]]*)\\]"))?.[1] ?? "").matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1]);

function deps(o: Partial<{ k3: boolean; k4: boolean; code: number; header: string | null; status: number }> = {}): { d: PublicDeps; calls: string[] } {
  const calls: string[] = [];
  const fetchFn = (async (u: string, i?: RequestInit) => {
    calls.push(`${i?.method ?? "GET"} ${u}`);
    if (u.endsWith("/rpc/answer-keys")) {
      return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid: "x", ed25519: "A".repeat(43), ml_dsa_65: "A".repeat(2603), wt: 1, pre: 1, acct: 1, k2: 1, ...(o.k3 === false ? {} : { k3: 1 }), ...(o.k4 === false ? {} : { k4: 1 }) }), { status: 200 });
    }
    const h: Record<string, string> = {};
    const sig = o.header === undefined ? "v1.sig" : o.header;
    if (sig) h["x-ax-sig"] = sig;
    return new Response('{"result":{"data":{"kept":true}}}', { status: o.status ?? 200, headers: h });
  }) as unknown as typeof fetch;
  const kernel = { answerVerify: () => o.code ?? 0 };
  return { calls, d: { fetchFn, kernel: async () => kernel as never, nonce: () => "00112233445566778899aabbccddeeff", nowS: () => 1_700_000_005, base: "" } };
}

beforeEach(() => resetAnswerKeys());

describe("K11.3.D signed doors", () => {
  test("the browser lists equal the engine lists exactly", () => {
    expect(listOf("SIGNED_EXACT_K3")).toEqual([...K3_VERIFIED]);
    expect(listOf("SIGNED_EXACT_K3P")).toEqual([...K3P_VERIFIED]);
    expect([K3_VERIFIED.length, K3P_VERIFIED.length]).toEqual([53, 10]);
    expect(isK3Verified("admin.health") && isK3Verified("/perf.dashboard") && isK3PublicVerified("fault.report") && isK3PublicVerified("billing.checkoutStatus")).toBe(true);
    expect(isK3Verified("admin.healthx") || isK3PublicVerified("fault.reportx") || isK3Verified("perf.runQuery")).toBe(false);
  });

  test("the later doors wait for an engine that signs them (1 Jan 2027: checkout, invoices, integrations)", async () => {
    expect([...K4_LATER].every((d) => K3_VERIFIED.includes(d) || K3P_VERIFIED.includes(d))).toBe(true);
    await expect(rpcPublicVerifiedWith(deps({ k4: false }).d, "billing.guestIntent", {})).rejects.toBeInstanceOf(SignInRoadNotReady);
    resetAnswerKeys();
    expect(await rpcPublicVerifiedWith<{ kept: boolean }>(deps().d, "billing.guestIntent", {})).toEqual({ kept: true });
  });

  test("a public K3 door is checked by the kernel; an older engine and a forged answer are refused", async () => {
    const ok = deps();
    expect(await rpcPublicVerifiedWith<{ kept: boolean }>(ok.d, "fault.report", { kind: "js_error" })).toEqual({ kept: true });
    resetAnswerKeys();
    await expect(rpcPublicVerifiedWith(deps({ k3: false }).d, "fault.report", {})).rejects.toBeInstanceOf(SignInRoadNotReady);
    resetAnswerKeys();
    await expect(rpcPublicVerifiedWith(deps({ code: 2 }).d, "billing.checkoutStatus", { checkout_id: "x" })).rejects.toThrow();
  });

  test("no screen file of the moved pages names an old route any more", () => {
    const files = ["src/lib/admin-center.ts", "src/lib/perf.ts", "src/lib/analytics.ts", "src/lib/team.ts", "src/lib/promise-engine.ts", "src/lib/account-integrity.ts",
      "src/lib/billing-platform.ts", "src/lib/telemetry.ts", "src/routes/app.consent.tsx", "src/components/site/PlanCheckoutButton.tsx", "src/routes/checkout.done.tsx", "src/lib/rpc.ts"];
    for (const f of files) {
      const code = readFileSync(f, "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/^\s*\/\/.*$/gm, "");
      expect(/["'`]\/api\//.test(code), f).toBe(false);
      expect(/\$\{API\}\/api\//.test(code), f).toBe(false);
    }
  });

  test("a page fault never carries the page query, a session or a recording link", () => {
    const t = readFileSync("src/lib/telemetry.ts", "utf8");
    const sent = [...t.matchAll(/rpc\("fault\.(?:report|trigger)",\s*\{([\s\S]*?)\}\)/g)].map((m) => m[1]).join("\n");
    expect(sent.length).toBeGreaterThan(20);
    for (const word of ["location.href", "recording", "session", "user", "email"]) expect(sent.includes(word), word).toBe(false);
    expect(sent).toContain("window.location.pathname");
  });
});
