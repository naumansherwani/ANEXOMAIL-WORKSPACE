import { describe, expect, test, beforeEach } from "bun:test";
import { parseSignedFrame, classifyFrame, PRE_DISPATCH_CODES } from "./kernel/boot";
import { SEAL_DOMAIN, SEAL_HEADER, SEAL_ALG, sealMessage, AREA_B1 } from "./answer-verify";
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

function deps(over: Partial<{ body: string; header: string; status: number; keysOk: boolean; now: number; kernelNull: boolean; mac: string | null; sessionKey: string; noSession: boolean; v: Record<string, string>; keysWt: boolean; keysSeal: boolean; seal: string | null }> = {}): { d: VerifyDeps; calls: string[] } {
  const calls: string[] = [];
  const V = over.v ?? vec;
  const fetchFn = (async (u: string, i?: RequestInit) => {
    calls.push(`${i?.method ?? "GET"} ${u}`);
    if (u.endsWith("/rpc/answer-keys")) {
      if (over.keysOk === false) return new Response("{}", { status: 503 });
      return new Response(JSON.stringify({ alg: "ed25519+ml-dsa-65", kid: "x", ed25519: V["ED_PUB"], ml_dsa_65: V["PQ_PUB"], ...(over.keysWt === false ? {} : { wt: 1 }), ...(over.keysSeal === false ? {} : { seal: "hmac-sha512(sha-256+sha-512)" }) }), { status: 200 });
    }
    const h: Record<string, string> = { "x-ax-sig": over.header ?? V["HEADER"] ?? "" };
    const mac = over.mac === undefined ? V["MAC"] : over.mac;
    if (mac) h["x-ax-mac"] = mac;
    const seal = over.seal === undefined ? V["SEAL"] : over.seal;
    if (seal) h["x-ax-seal"] = seal;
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
    for (const p of ["org", "organisation.list", "mailx.list", "org.over view", "org." + "a".repeat(200)]) expect(isVerifiedProcedure(p)).toBe(false);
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
    expect(src).toContain("if (isVerifiedProcedure(procedure) && sessionToken.get()) return rpcVerified<T>(procedure, input);");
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
    // WT-ALL (13 Dec 2026): the Business areas are verified doors now; public and sign-in doors are not
    for (const p of ["mail.list", "calendar.events", "crm.board", "work.promises", "people.import", "analytics.summary", "team.seats", "security.deviceState", "contacts.list", "workspace.organisations", "storage.state", "companies.get", "search.universal", "file.context"]) expect(isVerifiedProcedure(p), p).toBe(true);
    for (const p of ["auth.session", "kernel.ticket", "locale.bundle", "booking.public.book", "status.public", "chat.unread", "mailx.list", "calendarx.events", "account.signup.state", "billing.state"]) expect(isVerifiedProcedure(p), p).toBe(false);
    expect(isVerifiedProcedure("dashboard.x y")).toBe(false);
    const rust = readFileSync("server/rust/ansign_core.rs", "utf8");
    const listOf = (name: string) => [...(rust.match(new RegExp(name + ": &\\[&str\\] = &\\[([^\\]]*)\\]"))?.[1] ?? "").matchAll(/"\/rpc\/([^"]+)"/g)].map((m) => m[1]);
    const server = [...listOf("SIGNED_PREFIXES"), ...listOf("SIGNED_AREAS")];
    expect(server.length).toBe(18); // S1: session. joined; S2 and S3 (13 Dec 2026): the account doors after sign-in (me.) joined
    // wave B1 (13 Dec 2026): the settings area is its own list on both sides
    const areaB = listOf("SIGNED_AREAS_B");
    expect(areaB).toEqual([...AREA_B1]);
    expect([...server, ...areaB]).toEqual([...VERIFIED_PREFIXES]);
    for (const p of ["settings.list", "settings.drift", "settings.schedule", "settings.blastRadius"]) expect(isVerifiedProcedure(p)).toBe(true);
    for (const p of ["settings", "settingsx.drift", "setting.drift"]) expect(isVerifiedProcedure(p)).toBe(false);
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

describe("ORG-S3W: a verified door travels over WebTransport first, with the same three checks", () => {
  const door = (orgVec["PATH"] ?? "").replace("/rpc/", "");
  const b64url = (s: string) => Buffer.from(s, "utf8").toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  // the frame exactly as server/rust/wtrpc_core.rs signed_frame writes it, around the answer the SERVER code signed (answer_vector_org.txt)
  const frame = (o: Partial<{ body: string; sig: string; mac: string | null; status: number; seal: string | null }> = {}) => {
    const mac = o.mac === undefined ? orgVec["MAC"] : o.mac;
    const seal = o.seal === undefined ? orgVec["SEAL"] : o.seal;
    return `{"status":${o.status ?? 200},"signed":1,"sig":"${o.sig ?? orgVec["HEADER"]}",${mac ? `"mac":"${mac}",` : ""}${seal ? `"seal":"${seal}",` : ""}"raw":"${b64url(o.body ?? orgVec["BODY"] ?? "")}"}`;
  };
  const withWt = (text: string | null, over: Parameters<typeof deps>[0] = {}) => {
    const x = deps({ v: orgVec, ...over });
    const seen: string[] = [];
    let http = 0;
    x.d.wt = async (p, _i, n) => {
      seen.push(`${p} ${n}`);
      if (text === null) return null;
      const c = classifyFrame(text);
      return c.kind === "signed" ? c.reply : c.kind === "unsigned" ? "unsigned" : null;
    };
    x.d.onHttp = () => {
      http++;
    };
    return { ...x, seen, http: () => http };
  };

  test("a genuine signed frame is shown, and no HTTP answer call is made", async () => {
    const { d, calls, seen, http } = withWt(frame());
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(d, door)).toEqual({ ok: true, org: 1 });
    expect(seen).toEqual([`${door} ${orgVec["NONCE"]}`]);
    expect(calls.filter((c) => c.startsWith("POST"))).toEqual([]);
    expect(http()).toBe(0);
  });

  test("a changed number, another door, a wrong or missing HMAC and a stale frame are Data unavailable, and are NOT asked again over HTTP", async () => {
    for (const [what, text, call, over] of [
      ["a changed number", frame({ body: '{"result":{"data":{"ok":true,"org":2}}}' }), door, {}],
      ["another Org door", frame(), "org.members.revoke", {}],
      ["a wrong HMAC", frame({ mac: "v1." + "0".repeat(64) }), door, {}],
      ["a missing HMAC", frame({ mac: null }), door, {}],
      ["a stale frame", frame(), door, { now: 1_700_000_005 + 100_000 }],
      ["another session key", frame(), door, { sessionKey: "f".repeat(64) }],
    ] as const) {
      resetAnswerKeys();
      const { d, calls } = withWt(text, over);
      const e = (await rpcVerifiedWith(d, call).catch((x) => x)) as ApiError;
      expect(e.message, what).toBe(DATA_UNAVAILABLE);
      expect(e.status, what).toBe(ANSWER_UNVERIFIED_STATUS);
      expect(calls.filter((c) => c.startsWith("POST")), what).toEqual([]);
    }
  });

  test("no WebTransport session (null) or a throwing road falls to the signed HTTP/3 call, which is checked the same way", async () => {
    const a = withWt(null);
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(a.d, door)).toEqual({ ok: true, org: 1 });
    expect(a.calls).toContain(`POST /rpc/${door}`);
    expect(a.http()).toBe(1);
    resetAnswerKeys();
    const b = deps({ v: orgVec });
    b.d.wt = async () => {
      throw new Error("quic gone");
    };
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(b.d, door)).toEqual({ ok: true, org: 1 });
  });

  test("a signed error answer keeps its own status and code after the checks (never Bun)", async () => {
    // the vector is a 200 answer; the status travels outside the signed text exactly as on the HTTP road, so a 409 frame with good proofs is a 409
    const { d } = withWt(frame({ status: 409 }));
    const e = (await rpcVerifiedWith(d, door).catch((x) => x)) as ApiError;
    expect(e.status).toBe(409);
  });

  test("the frame reader accepts only the exact shape", () => {
    expect(parseSignedFrame(frame())?.sig).toBe(orgVec["HEADER"]);
    expect(new TextDecoder().decode(parseSignedFrame(frame())!.raw)).toBe(orgVec["BODY"]);
    for (const bad of ['{"status":200,"body":{}}', '{"status":200,"signed":1,"sig":"","raw":"e30"}', '{"status":"200","signed":1,"sig":"v1.a","raw":"e30"}', '{"status":200,"signed":1,"sig":"v1.a","raw":"e+3/"}', '{"status":200,"signed":0,"sig":"v1.a","raw":"e30"}', "not json", "null"]) {
      expect(parseSignedFrame(bad), bad).toBeNull();
    }
    expect(parseSignedFrame('{"status":200,"signed":1,"sig":"v1.a","raw":""}')?.raw.length).toBe(0);
  });

  test("wiring: the real call uses the kernel WebTransport road, the engine signs the frame, and the installer keeps both modules together", () => {
    const av = readFileSync("src/lib/answer-verify.ts", "utf8");
    expect(av).toContain("wt: (p, i, n) => kernelRpcSigned(p, i, n)");
    const boot = readFileSync("src/lib/kernel/boot.ts", "utf8");
    expect(boot).toContain('if (nonce) env["nonce"] = nonce;');
    const glue = readFileSync("server/rust/wtrpc_glue.rs", "utf8");
    expect(glue).toContain("crate::ansign_glue::sign_for_wt(");
    expect(readFileSync("server/rust/wtrpc_core.rs", "utf8")).toContain("pub fn signed_frame(");
    expect(readFileSync("docs/cursor-work/server/rust-engine-install.sh", "utf8")).toContain("module wtrpc needs module ansign");
  });
});

describe("WT-ALL: the whole Business website on WebTransport, signed HTTP/3 as the fallback, a write never runs twice", () => {
  const door = (orgVec["PATH"] ?? "").replace("/rpc/", "");
  const run = (wtAnswer: unknown, over: Parameters<typeof deps>[0] = {}) => {
    const x = deps({ v: orgVec, ...over });
    let asked = 0;
    x.d.wt = async () => {
      asked++;
      return wtAnswer as never;
    };
    return { ...x, asked: () => asked };
  };

  test("an engine that does not say it signs WebTransport frames (no wt flag on the key page) is asked over HTTP/3 only", async () => {
    const { d, calls, asked } = run("unsigned", { keysWt: false });
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(d, door)).toEqual({ ok: true, org: 1 });
    expect(asked()).toBe(0);
    expect(calls).toContain(`POST /rpc/${door}`);
  });

  test("a door that ran but answered without a proof is Data unavailable and is NOT repeated over HTTP", async () => {
    const { d, calls } = run("unsigned");
    const e = (await rpcVerifiedWith(d, door).catch((x) => x)) as ApiError;
    expect(e.message).toBe(DATA_UNAVAILABLE);
    expect(e.status).toBe(ANSWER_UNVERIFIED_STATUS);
    expect(calls.filter((c) => c.startsWith("POST"))).toEqual([]);
  });

  test("frames: a refusal before the door ran may be retried, anything after it may not", () => {
    for (const code of PRE_DISPATCH_CODES) expect(classifyFrame(`{"status":400,"body":{"error":{"code":"${code}"}}}`).kind, code).toBe("retry");
    expect(classifyFrame('{"status":401,"body":{"error":"bad_request_tag"}}').kind).toBe("retry");
    expect(classifyFrame('{"status":200,"body":{"result":{"data":{"ok":true}}}}').kind).toBe("unsigned");
    expect(classifyFrame('{"status":413,"body":{"error":{"code":"response_too_large"}}}').kind).toBe("unsigned");
    expect(classifyFrame('{"status":500,"body":{"error":{"code":"org_failed"}}}').kind).toBe("unsigned");
    expect(classifyFrame('{"status":200,"body":null}').kind).toBe("unsigned");
    expect(classifyFrame("garbage").kind).toBe("none");
  });

  test("the engine's own pre-dispatch codes are the ones the browser knows", () => {
    const glue = readFileSync("server/rust/wtrpc_glue.rs", "utf8");
    const core = readFileSync("server/rust/wtrpc_core.rs", "utf8");
    for (const code of ["request_too_large", "request_timeout", "token_required", "read_failed", "bad_request_tag"]) expect(glue.includes(`"${code}"`), code).toBe(true);
    for (const code of ["empty_request", "bad_request", "bad_proc"]) expect(core.includes(`"${code}"`), code).toBe(true);
    expect(PRE_DISPATCH_CODES).not.toContain("response_too_large");
  });

  test("an engine that is down behind the gateway (502 or 503, no signature) is engine unreachable, never a shown number", async () => {
    for (const st of [502, 503]) {
      resetAnswerKeys();
      const x = deps({ v: orgVec, status: st, header: "", mac: null, body: "<html>bad gateway</html>" });
      const e = (await rpcVerifiedWith(x.d, door).catch((y) => y)) as ApiError;
      expect(e.status, String(st)).toBe(503);
      expect(e.code, String(st)).toBe("rust_unreachable");
    }
    // a 500 or a 200 without a signature is still refused as Data unavailable
    for (const st of [500, 200, 504]) {
      resetAnswerKeys();
      const x = deps({ v: orgVec, status: st, header: "", mac: null });
      const e = (await rpcVerifiedWith(x.d, door).catch((y) => y)) as ApiError;
      expect(e.status, String(st)).toBe(ANSWER_UNVERIFIED_STATUS);
    }
  });

  test("the key page of the engine says wt:1, and a public page without a session is not sent through the check", () => {
    expect(readFileSync("server/rust/ansign_glue.rs", "utf8")).toContain('\\"wt\\":1');
    expect(readFileSync("src/lib/rpc.ts", "utf8")).toContain("isVerifiedProcedure(procedure) && sessionToken.get()");
  });
});

describe("THE SEAL: SHA-256 AND SHA-512 of the answer under HMAC-SHA512, beside both signatures and the HMAC-SHA256", () => {
  const door = (orgVec["PATH"] ?? "").replace("/rpc/", "");
  const b64url = (s: string) => Buffer.from(s, "utf8").toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  const refusedWith = async (over: Parameters<typeof deps>[0], why: string) => {
    resetAnswerKeys();
    const e = (await rpcVerifiedWith(deps({ v: orgVec, ...over }).d, door).catch((x) => x)) as ApiError;
    expect(e.message, why).toBe(DATA_UNAVAILABLE);
    expect(e.status, why).toBe(ANSWER_UNVERIFIED_STATUS);
    return e.code ?? "";
  };

  test("the seal the SERVER code made is accepted on the HTTP/3 road (the kernel hashes the bytes with SHA-256 and SHA-512 itself)", async () => {
    expect(orgVec["SEAL"]).toMatch(/^v2\.[0-9a-f]{128}$/);
    expect(vec["SEAL"]).toMatch(/^v2\.[0-9a-f]{128}$/);
    const { d } = deps({ v: orgVec });
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(d, door)).toEqual({ ok: true, org: 1 });
    resetAnswerKeys();
    expect(await rpcVerifiedWith<{ ok: boolean }>(deps().d, "dashboard.summary")).toEqual({ ok: true });
  });

  test("a missing seal, a seal of another answer, a changed bit, a SHA-256 sized tag and the mac text in its place are all refused", async () => {
    expect(await refusedWith({ seal: null }, "missing")).toContain("seal_missing");
    expect(await refusedWith({ seal: vec["SEAL"] ?? "" }, "the seal of another answer")).toContain("seal_bad");
    const s = orgVec["SEAL"] ?? "";
    const flipped = s.slice(0, -1) + (s.endsWith("0") ? "1" : "0");
    expect(await refusedWith({ seal: flipped }, "one changed character")).toContain("seal_bad");
    expect(await refusedWith({ seal: "v2." + "0".repeat(64) }, "a SHA-256 sized tag")).toContain("seal_missing");
    expect(await refusedWith({ seal: orgVec["MAC"] ?? "" }, "the mac text")).toContain("seal_missing");
    expect(await refusedWith({ seal: s, sessionKey: "f".repeat(64) }, "another session key")).toContain("mac_bad");
  });

  test("the seal is required on the WebTransport road too, and a frame without it is refused with no HTTP retry", async () => {
    const mk = (seal: string | null) => `{"status":200,"signed":1,"sig":"${orgVec["HEADER"]}","mac":"${orgVec["MAC"]}",${seal ? `"seal":"${seal}",` : ""}"raw":"${b64url(orgVec["BODY"] ?? "")}"}`;
    const run = async (text: string) => {
      resetAnswerKeys();
      const x = deps({ v: orgVec });
      x.d.wt = async () => {
        const c = classifyFrame(text);
        return c.kind === "signed" ? c.reply : null;
      };
      const out = await rpcVerifiedWith<{ ok: boolean; org: number }>(x.d, door).catch((e) => e as ApiError);
      return { out, posts: x.calls.filter((c) => c.startsWith("POST")).length };
    };
    const good = await run(mk(orgVec["SEAL"] ?? ""));
    expect(good.out).toEqual({ ok: true, org: 1 });
    expect(good.posts).toBe(0);
    const none = await run(mk(null));
    expect((none.out as ApiError).code).toContain("seal_missing");
    expect(none.posts).toBe(0);
    expect(parseSignedFrame(mk("v2.zz"))?.seal).toBe("");
    expect(parseSignedFrame(mk(orgVec["SEAL"] ?? ""))?.seal).toBe(orgVec["SEAL"]);
  });

  test("an engine that does not yet say it seals (older engine during an install) is checked with the three older proofs only", async () => {
    resetAnswerKeys();
    const { d } = deps({ v: orgVec, keysSeal: false, seal: null });
    expect(await rpcVerifiedWith<{ ok: boolean; org: number }>(d, door)).toEqual({ ok: true, org: 1 });
  });

  test("a kernel without sha512 can not pass a sealed answer", async () => {
    resetAnswerKeys();
    const x = deps({ v: orgVec });
    const real = await x.d.kernel();
    x.d.kernel = async () => ({ answerVerify: real!.answerVerify.bind(real), sha256Bytes: real!.sha256Bytes.bind(real), hmacVerify: real!.hmacVerify.bind(real) });
    const e = (await rpcVerifiedWith(x.d, door).catch((y) => y)) as ApiError;
    expect(e.code).toContain("seal_kernel");
  });

  test("the seal texts equal the server's, and both roads carry it", () => {
    const core = readFileSync("server/rust/ansign_core.rs", "utf8");
    expect(core).toContain(`pub const SEAL_DOMAIN: &str = "${SEAL_DOMAIN}";`);
    expect(core).toContain(`pub const SEAL_HEADER: &str = "${SEAL_HEADER}";`);
    expect(core).toContain(`pub const SEAL_ALG: &str = "${SEAL_ALG}";`);
    expect(sealMessage("/rpc/org.overview", "n", 5, "aa", "bb", "sig", "mac")).toBe(`${SEAL_DOMAIN}\nPOST\n/rpc/org.overview\nn\n5\naa\nbb\nsig\nmac`);
    const glue = readFileSync("server/rust/ansign_glue.rs", "utf8");
    expect(glue).toContain("parts.headers.insert(c::SEAL_HEADER, v);");
    expect(glue).toContain("Hmac<Sha512>");
    expect(readFileSync("server/rust/wtrpc_glue.rs", "utf8")).toContain("c::signed_frame_sealed(");
    expect(readFileSync("web-wasm/src/hash.rs", "utf8")).toContain("pub fn hmac512_verify(");
  });
});
