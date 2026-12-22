import { createHash, randomBytes } from "node:crypto";
import { readFileSync } from "node:fs";
import { describe, expect, test } from "bun:test";

import { Kernel, KernelError, LIVE_TOPICS, SNIFF, sha256Hex, type WTCtor, type WTSession } from "./kernel";
import { KERNEL_PIN } from "./pin.gen";

const bytes = () => readFileSync(`public${KERNEL_PIN.url}`);
const flush = (ms = 0) => new Promise((r) => setTimeout(r, ms));
const enc = new TextEncoder();
const dec = new TextDecoder();

/** Fake WebTransport: `script(url, session)` har naye session par server ka kirdar nibhata hai. */
type Server = {
  onBidi: (reqBytes: () => Promise<Uint8Array>, write: (b: Uint8Array) => Promise<void>, end: () => Promise<void>, url: string) => Promise<void>;
  refuse?: boolean;
};
function fakeWT(server: Server) {
  const sessions: { url: string; close: () => void; closeFromServer: () => void }[] = [];
  const Ctor = class implements WTSession {
    ready: Promise<void>;
    closed: Promise<unknown>;
    private resolveClosed!: () => void;
    private isClosed = false;
    constructor(public url: string) {
      this.closed = new Promise<void>((r) => (this.resolveClosed = r));
      this.ready = server.refuse ? Promise.reject(new Error("refused")) : Promise.resolve();
      this.ready.catch(() => undefined);
      sessions.push({ url, close: () => this.close(), closeFromServer: () => this.close() });
    }
    close() {
      if (!this.isClosed) {
        this.isClosed = true;
        this.resolveClosed();
      }
    }
    async createBidirectionalStream() {
      if (this.isClosed) throw new Error("closed");
      const toServer = new TransformStream<Uint8Array, Uint8Array>();
      const toClient = new TransformStream<Uint8Array, Uint8Array>();
      const sr = toServer.readable.getReader();
      const sw = toClient.writable.getWriter();
      const readAll = async () => {
        const parts: Uint8Array[] = [];
        for (;;) {
          const { value, done } = await sr.read();
          if (done) break;
          parts.push(value);
        }
        return new Uint8Array(Buffer.concat(parts));
      };
      void server.onBidi(readAll, (b) => sw.write(b), () => sw.close(), this.url).catch(() => undefined); // client ne stream gira diya => server ka write fail hona normal hai
      return { readable: toClient.readable, writable: toServer.writable };
    }
  };
  return { Ctor: Ctor as unknown as WTCtor, sessions };
}

/** Time ko haath mein: setTimeout fake, tick() se aage badhta hai. */
function fakeTimers() {
  let now = 0;
  const q: { at: number; fn: () => void; id: number }[] = [];
  const delays: number[] = [];
  let n = 0;
  return {
    delays,
    timers: {
      setTimeout: (fn: () => void, ms: number) => {
        const id = ++n;
        delays.push(ms);
        q.push({ at: now + ms, fn, id });
        return id;
      },
      clearTimeout: (id: unknown) => {
        const i = q.findIndex((t) => t.id === id);
        if (i >= 0) q.splice(i, 1);
      },
    },
    async advance(ms: number) {
      const end = now + ms;
      for (;;) {
        q.sort((a, b) => a.at - b.at);
        const next = q[0];
        if (!next || next.at > end) break;
        q.shift();
        now = next.at;
        next.fn();
        await flush();
      }
      now = end;
      await flush();
    },
    pending: () => q.map((t) => t.at - now),
  };
}

describe("kernel wasm — load, pin, version", () => {
  test("the shipped wasm matches its pin and reports the Cargo version + modules", async () => {
    expect(await sha256Hex(bytes())).toBe(KERNEL_PIN.sha256);
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    expect(k.info.version).toBe(KERNEL_PIN.version);
    expect(k.info.abi).toBe(1);
    expect(k.info.modules).toEqual(["sha256@1", "hmac@1", "sha512@1", "sniff@1", "rank@1", "live@1", "rpc@1", "intent@1", "filectx@1", "ed25519@1", "answer@1", "answer9421@1", "envelope@1", "envelope@2", "mldsa@1", "mailkey@1", "flive@1"]);
    const cargo = readFileSync("web-wasm/Cargo.toml", "utf8").match(/^version\s*=\s*"([^"]+)"/m)?.[1];
    expect(cargo).toBe(KERNEL_PIN.version);
  });
  test("a tampered or wrong-pin wasm is refused", async () => {
    const bad = new Uint8Array(bytes());
    bad[bad.length - 1] ^= 1;
    await expect(Kernel.load({ bytes: bad, sha256: KERNEL_PIN.sha256 })).rejects.toThrow(KernelError);
    await expect(Kernel.load({ bytes: bytes(), sha256: "0".repeat(64) })).rejects.toThrow(/mismatch/);
  });
});

describe("kernel — sha256 / sniff / rank (real wasm)", () => {
  test("sha256 equals node's for many sizes and chunkings", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    for (const size of [0, 1, 55, 56, 63, 64, 65, 1000, (1 << 20) - 1, 1 << 20, (1 << 20) + 1, 3_333_333]) {
      const data = randomBytes(size);
      const want = createHash("sha256").update(data).digest("hex");
      expect(await k.sha256Blob(new Blob([data]))).toBe(want);
      expect(await k.sha256Blob(new Blob([data]), 4099)).toBe(want);
    }
    expect(k.sha256Bytes(enc.encode("abc"))).toBe("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
  });
  test("a 40 MB file streams through without growing memory beyond a few MB", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    const big = new Uint8Array(40 << 20).map((_, i) => (i * 7) & 255);
    const want = createHash("sha256").update(big).digest("hex");
    let last = 0;
    expect(await k.sha256Blob(new Blob([big]), 1 << 20, (d) => (last = d))).toBe(want);
    expect(last).toBe(big.length);
    // @ts-expect-error — test: wasm memory ka size dekhna
    expect(k.x.memory.buffer.byteLength).toBeLessThan(16 << 20);
  });
  test("sniff catches disguised executables and mismatches", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    expect(k.sniff("a.png", new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))).toBe(SNIFF.OK);
    expect(k.sniff("holiday.png", enc.encode("MZ\x90\x00"))).toBe(SNIFF.EXECUTABLE);
    expect(k.sniff("x.pdf", enc.encode("GIF89a"))).toBe(SNIFF.MISMATCH);
    expect(k.sniff("a.7z", enc.encode("7z"))).toBe(SNIFF.UNKNOWN);
    expect(k.sniff("نام.txt", enc.encode("ٹھیک ہے"))).toBe(SNIFF.OK);
  });
  test("rank returns best-first indices, handles unicode and 100k items", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    expect(k.rank("foo", ["xxfooxx", "foo bar", "bar foo", "foo", "f-o-o"])).toEqual([3, 1, 2, 0, 4]);
    expect(k.rank("اردو", ["hello", "اردو زبان"])).toEqual([1]);
    const big = Array.from({ length: 100_000 }, (_, i) => `thread ${i} subject`);
    const t = performance.now();
    expect(k.rank("thread 99999", big, 3)[0]).toBe(99_999);
    expect(performance.now() - t).toBeLessThan(500);
  });
});

describe("kernel — live (Rust async state machine on a fake WebTransport)", () => {
  test("hello, ready, events, reassembled split frame, resync", async () => {
    const hellos: string[] = [];
    const { Ctor, sessions } = fakeWT({
      async onBidi(req, write, _end, url) {
        // live: client hello likhta hai aur stream khula rakhta hai — server pehla chunk padh kar jawab deta hai
        void req(); // hello padhta rahe (real server bhi padhta hai); warna write backpressure mein atak jata
        hellos.push(url);
        await write(enc.encode('{"type":"ready"}\n{"type":"event","topic":"crm"}\n{"type":"event","to'));
        await flush(5);
        await write(enc.encode('pic":"org"}\n'));
      },
    });
    const ft = fakeTimers();
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor, timers: ft.timers });
    const seen: string[] = [];
    const states: [boolean, string][] = [];
    let resyncs = 0;
    const live = k.liveStart("https://x.example/", "tok", {
      onState: (wt, d) => states.push([wt, d]),
      onEvent: (t) => seen.push(t),
      onResync: () => resyncs++,
    });
    await flush(30);
    expect(hellos).toEqual(["https://x.example/wt/events"]);
    expect(seen).toEqual(["crm", "org"]);
    expect(resyncs).toBe(1);
    expect(states[0]).toEqual([true, "Live over WebTransport / QUIC (Rust engine)"]);
    live.stop();
    expect(sessions.length).toBe(1);
  });
  test("a refused connection falls back to 'poll' honestly and backs off 1s, 2s, 4s", async () => {
    const { Ctor, sessions } = fakeWT({ refuse: true, onBidi: async () => undefined });
    const ft = fakeTimers();
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor, timers: ft.timers });
    const states: boolean[] = [];
    const live = k.liveStart("https://x", "t", { onState: (wt) => states.push(wt) });
    await flush(10);
    expect(sessions.length).toBe(1);
    expect(states.every((s) => s === false)).toBe(true);
    await ft.advance(1300);
    expect(sessions.length).toBe(2);
    await ft.advance(2600);
    expect(sessions.length).toBe(3);
    // Rust ne har dafa jo intezar maanga: 1 s, 2 s, 4 s (+ 0..25% jitter)
    const waits = ft.delays.filter((d) => d >= 1000);
    expect(waits.length).toBeGreaterThanOrEqual(3);
    [1000, 2000, 4000].forEach((base, i) => {
      expect(waits[i]!).toBeGreaterThanOrEqual(base);
      expect(waits[i]!).toBeLessThanOrEqual(Math.round(base * 1.25));
    });
    live.stop();
  });
  test("no WebTransport in this browser => poll state, no crash", async () => {
    const ft = fakeTimers();
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: null, timers: ft.timers });
    const states: boolean[] = [];
    const live = k.liveStart("https://x", "t", { onState: (wt) => states.push(wt) });
    await flush(10);
    expect(states.length).toBeGreaterThan(0);
    expect(states.every((s) => !s)).toBe(true);
    live.stop();
  });
  test("topic names line up with live-core.ts", () => {
    expect([...LIVE_TOPICS]).toEqual(["mail", "calendar", "crm", "work", "people", "org"]);
  });
});

describe("kernel — rpc over ONE session (fake server echoes proc/input)", () => {
  const echo: Server = {
    async onBidi(req, write, end, url) {
      if (!url.endsWith("/wt/rpc")) return;
      const r = JSON.parse(dec.decode(await req())) as { proc: string; input: unknown; token: string };
      await write(enc.encode(JSON.stringify({ status: r.token === "good" ? 200 : 401, body: { proc: r.proc, input: r.input } })));
      await end();
    },
  };
  const call = (k: Kernel, proc: string, input: unknown, token = "good") =>
    k.rpcCall(enc.encode(JSON.stringify({ token, proc, input }))).then((r) => ({ status: r.status, json: r.body.length ? JSON.parse(dec.decode(r.body)) : null }));

  test("50 parallel calls share one session and each gets its own answer", async () => {
    const { Ctor, sessions } = fakeWT(echo);
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor });
    const ups: boolean[] = [];
    k.onRpcState((u) => ups.push(u));
    k.rpcStart("https://x.example");
    await flush(10);
    expect(k.rpcUp).toBe(true);
    const results = await Promise.all(Array.from({ length: 50 }, (_, i) => call(k, "mail.threads", { n: i })));
    results.forEach((r, i) => {
      expect(r.status).toBe(200);
      expect(r.json).toEqual({ status: 200, body: { proc: "mail.threads", input: { n: i } } });
    });
    expect(sessions.filter((s) => s.url.endsWith("/wt/rpc")).length).toBe(1);
    expect(ups).toEqual([true]);
    k.rpcStop();
  });
  test("before the session is up, a call answers 503 at once (caller uses fetch) — never hangs", async () => {
    const { Ctor } = fakeWT({ refuse: true, onBidi: async () => undefined });
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor });
    const r = await call(k, "x", {});
    expect(r.status).toBe(503);
    expect(k.rpcUp).toBe(false);
  });
  test("when the server drops the session, state goes down and the supervisor reconnects", async () => {
    const { Ctor, sessions } = fakeWT(echo);
    const ft = fakeTimers();
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor, timers: ft.timers });
    const ups: boolean[] = [];
    k.onRpcState((u) => ups.push(u));
    k.rpcStart("https://x");
    await flush(10);
    expect(k.rpcUp).toBe(true);
    sessions[0]!.closeFromServer();
    await flush(10);
    expect(k.rpcUp).toBe(false);
    expect(ups).toEqual([true, false]);
    expect((await call(k, "p", {})).status).toBe(503);
    await ft.advance(1300);
    await flush(10);
    expect(k.rpcUp).toBe(true);
    expect((await call(k, "p", { again: 1 })).json.body.input).toEqual({ again: 1 });
    k.rpcStop();
  });
  test("oversize request (>1 MiB) is refused locally with 413; big responses stream through", async () => {
    const big = new Uint8Array(3 << 20).fill(97);
    const { Ctor } = fakeWT({
      async onBidi(req, write, end) {
        await req();
        for (let i = 0; i < big.length; i += 65536) await write(big.subarray(i, i + 65536));
        await end();
      },
    });
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor });
    k.rpcStart("https://x");
    await flush(10);
    expect((await k.rpcCall(new Uint8Array((1 << 20) + 1))).status).toBe(413);
    const r = await k.rpcCall(enc.encode("{}"));
    expect(r.status).toBe(200);
    expect(r.body.length).toBe(big.length);
    k.rpcStop();
  });
  test("a response over 8 MiB is cut with 413, not buffered forever", async () => {
    const chunk = new Uint8Array(1 << 20).fill(1);
    const { Ctor } = fakeWT({
      async onBidi(req, write, end) {
        await req();
        for (let i = 0; i < 10; i++) await write(chunk);
        await end();
      },
    });
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256, WT: Ctor });
    k.rpcStart("https://x");
    await flush(10);
    expect((await k.rpcCall(enc.encode("{}"))).status).toBe(413);
    k.rpcStop();
  });
});

describe("hmac@1", () => {
  test("RFC 4231 + node parity + verify", async () => {
    const k = await Kernel.load({ bytes: await Bun.file("public/kernel/anexo-kernel-" + KERNEL_PIN.version + ".wasm").arrayBuffer(), sha256: KERNEL_PIN.sha256 });
    const te = new TextEncoder();
    expect(k.hmacSha256(te.encode("Jefe"), te.encode("what do ya want for nothing?"))).toBe("5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843");
    const { createHmac, randomBytes } = await import("node:crypto");
    for (const n of [0, 1, 63, 64, 65, 1000, 70000]) {
      const key = randomBytes(n % 150), msg = randomBytes(n);
      expect(k.hmacSha256(key, msg)).toBe(createHmac("sha256", key).update(msg).digest("hex"));
    }
    const tag = createHmac("sha256", "k").update("m").digest();
    expect(k.hmacVerify(te.encode("k"), te.encode("m"), tag)).toBe(true);
    expect(k.hmacVerify(te.encode("k"), te.encode("x"), tag)).toBe(false);
  });
});

describe("early-boot wait (Rule 52)", () => {
  test("waitUntil: condition pehle se true => foran true", async () => {
    const { waitUntil } = await import("./boot");
    expect(await waitUntil(() => true, 400)).toBe(true);
  });
  test("waitUntil: condition baad mein true => intezar ke baad true", async () => {
    const { waitUntil } = await import("./boot");
    const t0 = Date.now();
    expect(await waitUntil(() => Date.now() - t0 > 60, 400, 10)).toBe(true);
  });
  test("waitUntil: kabhi true nahi => max ke baad false (page ko nahi rokta)", async () => {
    const { waitUntil } = await import("./boot");
    const t0 = Date.now();
    expect(await waitUntil(() => false, 120, 10)).toBe(false);
    expect(Date.now() - t0).toBeLessThan(400);
  });
  test("kernelRpc: bina session token => null, koi intezar nahi", async () => {
    const { kernelRpc } = await import("./boot");
    const t0 = Date.now();
    expect(await kernelRpc("crm.board", {})).toBeNull();
    expect(Date.now() - t0).toBeLessThan(100);
  });
});

describe("kernel — intent@1: promise scan + attention cost (real wasm)", () => {
  // 2026-10-27 (Tuesday) 12:00 UTC, Karachi (+300)
  const NOW = 1_793_102_400;
  test("finds an English promise with its deadline, Roman Urdu too, ignores questions", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    const r = k.intentScan("Hi,\nI will send you the revised contract by Friday.\nCan you send me the file by Monday?\nMain Monday tak details bhej doon ga", NOW, 300);
    expect(r.promises.length).toBe(2);
    expect(r.promises[0].due_date).toBe("2026-10-30");
    expect(r.promises[0].action).toBe("Send you the revised contract");
    expect(r.promises[1].lang).toBe("ur");
    expect(r.promises[1].due_date).toBe("2026-11-02");
    expect(k.intentScan("see you soon", NOW, 300).promises).toEqual([]);
    // deterministic
    expect(JSON.stringify(k.intentScan("I'll deliver it tomorrow", NOW, 300))).toBe(JSON.stringify(k.intentScan("I'll deliver it tomorrow", NOW, 300)));
  });
  test("cost integers match the SQL attention_cost() numbers and only suggest a call when it is really cheaper", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    const a = k.intentCost(400, 10, 10_000);
    expect([a.seconds_each, a.seconds_total, a.cost_minor, a.suggest_call]).toEqual([118, 1180, 3278, false]);
    const b = k.intentCost(1500, 10, 10_000, 220);
    expect([b.cost_minor, b.suggest_call, b.saving_minor]).toEqual([11611, true, 7944]);
  });
});

describe("kernel — filectx@1: file mentions (real wasm)", () => {
  test("finds a named latest file and an explicit filename, stays quiet on generic nouns", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    const r = k.fileScan("Please open the latest CRM sheet and Q3_budget.xlsx.\nI will review the report tomorrow.");
    expect(r.mentions.map((m) => m.query)).toEqual(["q3 budget", "crm sheet"].sort((a, b) => r.mentions.findIndex((m) => m.query === a) - r.mentions.findIndex((m) => m.query === b)));
    expect(r.mentions.find((m) => m.query === "crm sheet")?.latest).toBe(true);
    expect(r.mentions.find((m) => m.query === "q3 budget")?.explicit).toBe(true);
    expect(k.fileScan("see you soon").mentions).toEqual([]);
  });
});

describe("sha512@1 (the answer seal: SHA-256 AND SHA-512)", () => {
  const enc = new TextEncoder();
  const unhex = (h: string) => Uint8Array.from(h.match(/../g) ?? [], (x) => parseInt(x, 16));
  test("SHA-512 known vectors", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    expect(k.sha512Bytes(new Uint8Array())).toBe("cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e");
    expect(k.sha512Bytes(enc.encode("abc"))).toBe("ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f");
  });
  test("HMAC-SHA512 check: RFC 4231 vector passes, a changed bit, key, message or a short tag do not", async () => {
    const k = await Kernel.load({ bytes: bytes(), sha256: KERNEL_PIN.sha256 });
    const key = enc.encode("Jefe");
    const msg = enc.encode("what do ya want for nothing?");
    const tag = unhex("164b7a7bfcf819e2e395fbe73b56e0a387bd64222e831fd610270cd7ea2505549758bf75c05a994a6d034f65f8f0e6fdcaeab1a34d4a6b4b636e070a38bce737");
    expect(k.hmac512Verify(key, msg, tag)).toBe(true);
    const bad = tag.slice();
    bad[0] = (bad[0] ?? 0) ^ 1;
    expect(k.hmac512Verify(key, msg, bad)).toBe(false);
    expect(k.hmac512Verify(enc.encode("Jeff"), msg, tag)).toBe(false);
    expect(k.hmac512Verify(key, enc.encode("what do ya want for nothing!"), tag)).toBe(false);
    expect(k.hmac512Verify(key, msg, tag.slice(0, 32))).toBe(false);
  });
});
