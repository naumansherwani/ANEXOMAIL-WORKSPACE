// F2b: the WASM kernel runs here, off the UI thread (Rule 52: Worker). It only verifies; it never touches the DOM or the network except to fetch its own .wasm. F4-21: the server ML-DSA-65 key is built into the kernel (pinned), nothing is fetched for it.
import { KERNEL } from "./kernel.pin";
import { createHost, type HostExports, type WtCtor } from "./kernel.host";

type Ex = { memory: WebAssembly.Memory; kernel_alloc(n: number): number; kernel_free(p: number, n: number): void; kernel_out_ptr(): number; kernel_out_len(): number; envelope_verify(p: number, l: number, now: number, skew: number): number; merkle_verify(r: number, rl: number, p: number, pl: number, o: number, ol: number): number; kem_open(p: number, l: number): number; kem_keygen(p: number, l: number): number; kem_seal(p: number, l: number): number; mail_parse(p: number, l: number): number; merkle_consistency_verify(a: number, b: number, fr: number, frl: number, sr: number, srl: number, p: number, pl: number): number; anchor_inspect(kind: number, e: number, el: number, d: number, dl: number): number; checkpoint_verify(n: number, nl: number, nm: number, nml: number, pk: number, pkl: number, sz: number, szl: number, rt: number, rtl: number): number; portable_verify(t: number, tl: number, s: number, sl: number): number; lease_check(p: number, l: number): number; lease_vault_key(p: number, l: number): number; action_check(p: number, l: number): number; mail_ledger_check(p: number, l: number): number; audit_anchor_check(p: number, l: number): number; contacts_suggest(p: number, l: number): number; flive_start(u: number, ul: number, t: number, tl: number, seed: number): number; flive_set_token(h: number, t: number, tl: number): void; flive_stop(h: number): void; mldsa65_public(s: number, sl: number): number; mldsa65_sign(s: number, sl: number, r: number, rl: number, m: number, ml: number): number } & HostExports;
const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
let ex: Promise<Ex> | null = null;

function load(): Promise<Ex> {
  ex ??= (async () => {
    let kx: Ex | null = null; // K6.3: the REAL host ABI (WebTransport, timers, clock) for the kernel's async modules (flive@1); verify-only calls never use it
    const host = createHost((self as unknown as { WebTransport?: WtCtor }).WebTransport ?? null, () => kx as Ex, (kind, a, b, data) => (self as unknown as Worker).postMessage({ flive: true, kind, a, b, data }, [data.buffer]));
    try { host.preconnect(`${self.location.origin}/wt/rpc`); } catch { /* no origin: the kernel dials itself */ } // KP3 pre-connect: the QUIC + WebTransport handshake runs WHILE the wasm downloads, hashes and compiles (same URL the kernel dials: base + /wt/rpc)
    const buf = await (await fetch(KERNEL.url, { cache: "force-cache" })).arrayBuffer();
    if (hex(await crypto.subtle.digest("SHA-256", buf)) !== KERNEL.sha256) throw new Error("kernel hash mismatch"); // pinned: wrong bytes never run
    const { instance } = await WebAssembly.instantiate(buf, host as unknown as WebAssembly.Imports);
    kx = instance.exports as unknown as Ex;
    return kx;
  })();
  return ex;
}

self.onmessage = async (ev: MessageEvent<{ id: number; receipt?: { input: string }; flive?: { op: "start" | "token" | "stop"; url?: string; token?: string; h?: number }; body: ArrayBuffer; now: number; skew: number; warm?: boolean; merkle?: { row: string; path: string; root: string }; portable?: { text: string; sha: string }; lease?: { op: "check" | "key"; input: string }; vault?: { input: string }; httpsig?: { input: string }; keylog?: { input: string }; mldsa?: { op: "public" | "sign"; seed: Uint8Array; rnd?: Uint8Array; msg?: Uint8Array }; action?: { input: string }; mailledger?: { input: string }; anchorproof?: { input: string }; contacts?: { input: string }; kemopen?: { input: string }; kemkeygen?: { input: string }; kemseal?: { input: string }; mailparse?: { raw: Uint8Array }; consistency?: { first: number; second: number; fr: string; sr: string; proof: string }; checkpoint?: { note: string; name: string; pub: string; size: string; root: string }; anchor?: { kind: number; ev: string; digest: string } }>) => {
  if (ev.data.flive) { // K6.3: live over WebTransport, run by the kernel (flive@1, Rust/Tokio); this only starts/stops it and forwards its emits
    const { id, flive: a } = ev.data;
    try {
      const k = await load(), enc = new TextEncoder(), put = (t: string) => { const b = enc.encode(t), p = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, p, b.length).set(b); return [p, b.length] as const; };
      let h = a.h ?? 0;
      if (a.op === "start") { const [u, t] = [put(a.url ?? ""), put(a.token ?? "")]; h = k.flive_start(u[0], u[1], t[0], t[1], (crypto.getRandomValues(new Uint32Array(1))[0] | 1) >>> 0); for (const x of [u, t]) k.kernel_free(x[0], Math.max(x[1], 1)); }
      else if (a.op === "token") { const t = put(a.token ?? ""); k.flive_set_token(h, t[0], t[1]); k.kernel_free(t[0], Math.max(t[1], 1)); }
      else k.flive_stop(h);
      (self as unknown as Worker).postMessage({ id, code: 0, data: String(h) });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  const rp = (ev.data as unknown as { id: number; rpc?: { op: "start" | "call" | "stop"; base?: string; cid?: number; bytes?: ArrayBuffer } }); // K8d: the founder API over the kernel's WebTransport session (rpc@1, Rust/Tokio)
  if (rp.rpc) {
    const { id, rpc: a } = rp;
    try {
      const k = (await load()) as unknown as { memory: WebAssembly.Memory; kernel_alloc(n: number): number; kernel_free(p: number, n: number): void; rpc_start(p: number, l: number, seed: number): void; rpc_call(cid: number, p: number, l: number): void; rpc_stop(): void };
      const put = (b: Uint8Array) => { const p = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, p, b.length).set(b); return [p, b.length] as const; };
      if (a.op === "start") { const u = put(new TextEncoder().encode(a.base ?? "")); k.rpc_start(u[0], u[1], (crypto.getRandomValues(new Uint32Array(1))[0] | 1) >>> 0); k.kernel_free(u[0], Math.max(u[1], 1)); }
      else if (a.op === "call") { const b = put(new Uint8Array(a.bytes ?? new ArrayBuffer(0))); k.rpc_call(a.cid ?? 0, b[0], b[1]); k.kernel_free(b[0], Math.max(b[1], 1)); }
      else k.rpc_stop();
      (self as unknown as Worker).postMessage({ id, code: 0, data: "ok" });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.merkle) { // step 5K: audit-ledger inclusion proof checked by the kernel (merkle@1) in this browser
    const { id, merkle: m } = ev.data;
    try {
      const k = await load(), enc = new TextEncoder(), put = (t: string) => { const b = enc.encode(t), p = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, p, b.length).set(b); return [p, b.length] as const; };
      const [r, p, o] = [put(m.row), put(m.path), put(m.root)], code = k.merkle_verify(r[0], r[1], p[0], p[1], o[0], o[1]);
      for (const x of [r, p, o]) k.kernel_free(x[0], Math.max(x[1], 1));
      (self as unknown as Worker).postMessage({ id, code: code === 1 ? 0 : 1, data: code === 1 ? "1" : "0" });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.consistency) { // G5a: RFC 9162 consistency proof between two roots, checked by the kernel (merkle@2) in this browser
    const { id, consistency: c } = ev.data;
    try {
      const k = await load(), enc = new TextEncoder(), put = (t: string) => { const b = enc.encode(t), p = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, p, b.length).set(b); return [p, b.length] as const; };
      const [f, s2, p] = [put(c.fr), put(c.sr), put(c.proof)], code = k.merkle_consistency_verify(c.first, c.second, f[0], f[1], s2[0], s2[1], p[0], p[1]);
      for (const x of [f, s2, p]) k.kernel_free(x[0], Math.max(x[1], 1));
      (self as unknown as Worker).postMessage({ id, code: code === 1 ? 0 : 1, data: code === 1 ? "1" : "0" });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.checkpoint) { // G5b: C2SP signed checkpoint (Ed25519 by the audit-log key) checked by the kernel (checkpoint@1) in this browser
    const { id, checkpoint: c } = ev.data;
    try {
      const k = await load(), enc = new TextEncoder(), put = (t: string) => { const b = enc.encode(t), p = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, p, b.length).set(b); return [p, b.length] as const; };
      const a = [put(c.note), put(c.name), put(c.pub), put(c.size), put(c.root)], code = k.checkpoint_verify(a[0][0], a[0][1], a[1][0], a[1][1], a[2][0], a[2][1], a[3][0], a[3][1], a[4][0], a[4][1]);
      for (const x of a) k.kernel_free(x[0], Math.max(x[1], 1));
      (self as unknown as Worker).postMessage({ id, code: code === 1 ? 0 : 1, data: code === 1 ? "1" : "0" });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.vault) { // FV3: the founder security vault (vault@1). ONE door, JSON in / JSON out. The secret key is held in this kernel instance only; the answer never contains it.
    const { id, vault: a } = ev.data;
    try {
      const k = (await load()) as unknown as { memory: WebAssembly.Memory; kernel_alloc(n: number): number; kernel_free(p: number, n: number): void; kernel_out_ptr(): number; kernel_out_len(): number; vault_call(p: number, l: number): number };
      const x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.vault_call(p, x.length);
      new Uint8Array(k.memory.buffer, p, x.length).fill(0); k.kernel_free(p, Math.max(x.length, 1));   // the input (it can hold PRF output) never lingers
      const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      (self as unknown as Worker).postMessage({ id, code: ok === 1 ? 0 : 1, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.receipt) { // F4-OPEN-2 follow-up: a money-matter receipt checked by the kernel (receipt@1). JSON in {file, ed_pk, pq_pk}, JSON verdict out; nothing secret passes here.
    const { id, receipt: a } = ev.data;
    try {
      const k = (await load()) as unknown as { memory: WebAssembly.Memory; kernel_alloc(n: number): number; kernel_free(p: number, n: number): void; kernel_out_ptr(): number; kernel_out_len(): number; receipt_verify(p: number, l: number): number };
      const x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.receipt_verify(p, x.length);
      k.kernel_free(p, Math.max(x.length, 1));
      const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      (self as unknown as Worker).postMessage({ id, code: ok === 1 ? 0 : 1, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.keylog) { // FV9: the founder key log checked by the kernel (keylog@1). JSON in {pub, pq_pub, signed, inclusions, prev, cons}, JSON verdict out; nothing secret passes here.
    const { id, keylog: a } = ev.data;
    try {
      const k = (await load()) as unknown as { memory: WebAssembly.Memory; kernel_alloc(n: number): number; kernel_free(p: number, n: number): void; kernel_out_ptr(): number; kernel_out_len(): number; keylog_view(p: number, l: number): number };
      const x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.keylog_view(p, x.length);
      k.kernel_free(p, Math.max(x.length, 1));
      const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      (self as unknown as Worker).postMessage({ id, code: ok === 1 ? 0 : 1, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.httpsig) { // FV-15: literal RFC 9421 hmac-sha512 headers for the vault doors made by the kernel (httpsig@1). JSON in, JSON out; code 1 = a closed word.
    const { id, httpsig: a } = ev.data;
    try {
      const k = (await load()) as unknown as { memory: WebAssembly.Memory; kernel_alloc(n: number): number; kernel_free(p: number, n: number): void; kernel_out_ptr(): number; kernel_out_len(): number; httpsig_headers(p: number, l: number): number };
      const x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.httpsig_headers(p, x.length);
      k.kernel_free(p, Math.max(x.length, 1));
      const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      (self as unknown as Worker).postMessage({ id, code: ok === 1 ? 0 : 1, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.mldsa) { // K7 GAP 2 / S3b: ML-DSA-65 key + signature made by the kernel (mldsa@1, Rust fips204) for browsers whose WebCrypto has no ML-DSA; answer = hex of the out buffer
    const { id, mldsa: a } = ev.data;
    try {
      const k = await load(), put = (b: Uint8Array) => { const q = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, q, b.length).set(b); return q; };
      const sp = put(a.seed), rp = put(a.rnd ?? new Uint8Array(0)), mp = put(a.msg ?? new Uint8Array(0));
      const n = a.op === "public" ? k.mldsa65_public(sp, a.seed.length) : k.mldsa65_sign(sp, a.seed.length, rp, (a.rnd ?? new Uint8Array(0)).length, mp, (a.msg ?? new Uint8Array(0)).length);
      const out = n === 0 ? "" : hex(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice().buffer);
      new Uint8Array(k.memory.buffer, sp, a.seed.length).fill(0);   // the seed never lingers in kernel memory
      k.kernel_free(sp, Math.max(a.seed.length, 1)); k.kernel_free(rp, Math.max((a.rnd ?? new Uint8Array(0)).length, 1)); k.kernel_free(mp, Math.max((a.msg ?? new Uint8Array(0)).length, 1));
      (self as unknown as Worker).postMessage({ id, code: n === 0 ? 1 : 0, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.lease) { // J8c: the vault lease (shape, serial, clock skew, monotonic time left) judged by the kernel (lease@1); or the vault key = HKDF(local half, server half)
    const { id, lease: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = a.op === "key" ? k.lease_vault_key(p, x.length) : k.lease_check(p, x.length), out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: (ok === 1 ? "1" : "0") + out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.action) { // J3: the protected action's canonical text, digest and WebAuthn challenge re-derived by the kernel (action@1) BEFORE the key is touched
    const { id, action: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.action_check(p, x.length), out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: (ok === 1 ? "1" : "0") + out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.mailledger) { // QUI-H3: one page of the mail ledger re-hashed by the kernel (mailledger@1), so the browser, not the server, proves the chain
    const { id, mailledger: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.mail_ledger_check(p, x.length), out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: (ok === 1 ? "1" : "0") + out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.kemopen) { // DK-a: open a post-quantum sealed mail IN the kernel (kemopen@1): ML-KEM-768 + X25519 + HKDF + AES-256-GCM. code 0 = plain bytes in `bytes`, code 1 = a plain-language reason in `error`.
    const { id, kemopen: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.kem_open(p, x.length), out = new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice();
      x.fill(0); new Uint8Array(k.memory.buffer, p, x.length).fill(0); k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage(ok === 1 ? { id, code: 0, bytes: out } : { id, code: 1, error: new TextDecoder().decode(out) });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.kemkeygen) { // DK3: make a device key pair IN the kernel (kemopen@1 keygen). code 0 = JSON bytes in `bytes`, code 1 = a plain-language reason in `error`.
    const { id, kemkeygen: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.kem_keygen(p, x.length), out = new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice();
      x.fill(0); new Uint8Array(k.memory.buffer, p, x.length).fill(0); k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage(ok === 1 ? { id, code: 0, bytes: out } : { id, code: 1, error: new TextDecoder().decode(out) });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.kemseal) { // QC7b: seal bytes to the device public key IN the kernel (kemopen@1 seal). code 0 = JSON bytes in `bytes`, code 1 = a plain-language reason in `error`.
    const { id, kemseal: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.kem_seal(p, x.length), out = new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice();
      x.fill(0); new Uint8Array(k.memory.buffer, p, x.length).fill(0); k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage(ok === 1 ? { id, code: 0, bytes: out } : { id, code: 1, error: new TextDecoder().decode(out) });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.mailparse) { // DK-a: read one raw mail in the kernel (mailparse@1), same JSON as the server's summarize()+render()
    const { id, mailparse: a } = ev.data;
    try {
      const k = await load(), raw: Uint8Array = a.raw, p = k.kernel_alloc(Math.max(raw.length, 1));
      new Uint8Array(k.memory.buffer, p, raw.length).set(raw);
      k.mail_parse(p, raw.length); const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      new Uint8Array(k.memory.buffer, p, raw.length).fill(0); k.kernel_free(p, Math.max(raw.length, 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.contacts) { // Q-contacts-kernel: the address-book filter + frecency rank (contacts@1), same numbers as book.ts
    const { id, contacts: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      k.contacts_suggest(p, x.length); const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.anchorproof) { // QUI-H4: one mail proven inside the audit Merkle tree by the kernel (auditproof@1)
    const { id, anchorproof: a } = ev.data;
    try {
      const k = await load(), x = new TextEncoder().encode(a.input), p = k.kernel_alloc(Math.max(x.length, 1));
      new Uint8Array(k.memory.buffer, p, x.length).set(x);
      const ok = k.audit_anchor_check(p, x.length), out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice());
      k.kernel_free(p, Math.max(x.length, 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: (ok === 1 ? "1" : "0") + out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.portable) { // G5d part 3: the whole pin-portability bundle (sha, shape, horizon, head, outside time, consistency) judged by the kernel (portable@1) in this browser
    const { id, portable: b } = ev.data;
    try {
      const k = await load(), enc = new TextEncoder(), put = (t: string) => { const x = enc.encode(t), p = k.kernel_alloc(Math.max(x.length, 1)); new Uint8Array(k.memory.buffer, p, x.length).set(x); return [p, x.length]; };
      const [t, h] = [put(b.text), put(b.sha)], ok = k.portable_verify(t[0], t[1], h[0], h[1]);
      const out = new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice()); // the JSON report is there whether ok or not
      for (const x of [t, h]) k.kernel_free(x[0], Math.max(x[1], 1));
      (self as unknown as Worker).postMessage({ id, code: 0, data: (ok === 1 ? "1" : "0") + out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.anchor) { // G5c: what an RFC 3161 token / OpenTimestamps proof claims about the note digest, re-derived by the kernel (anchor@1) in this browser
    const { id, anchor: a } = ev.data;
    try {
      const k = await load(), enc = new TextEncoder(), put = (t: string) => { const b = enc.encode(t), p = k.kernel_alloc(Math.max(b.length, 1)); new Uint8Array(k.memory.buffer, p, b.length).set(b); return [p, b.length] as const; };
      const [e, d] = [put(a.ev), put(a.digest)], code = k.anchor_inspect(a.kind, e[0], e[1], d[0], d[1]);
      const out = code === 1 ? new TextDecoder().decode(new Uint8Array(k.memory.buffer, k.kernel_out_ptr(), k.kernel_out_len()).slice()) : "";
      for (const x of [e, d]) k.kernel_free(x[0], Math.max(x[1], 1));
      (self as unknown as Worker).postMessage({ id, code: code === 1 ? 0 : 1, data: out });
    } catch (e) { (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); }
    return;
  }
  if (ev.data.warm) { try { await load(); } catch { /* the first real verify reports the error */ } return; } // refresh speed: fetch + hash + compile the kernel while the data calls are still in flight
  const { id, body, now, skew } = ev.data;
  try {
    const k = await load();
    const src = new Uint8Array(body), p = k.kernel_alloc(src.length);
    new Uint8Array(k.memory.buffer, p, src.length).set(src);
    const code = k.envelope_verify(p, src.length, now, skew);
    let data: string | undefined;
    if (code === 0) { // verified: only now is the signed `data` slice turned into text (verify first, then parse)
      const o = new DataView(k.memory.buffer, k.kernel_out_ptr(), 8);
      data = new TextDecoder().decode(src.subarray(o.getUint32(0, true), o.getUint32(4, true)));
    }
    k.kernel_free(p, src.length);
    (self as unknown as Worker).postMessage({ id, code, data });
  } catch (e) {
    (self as unknown as Worker).postMessage({ id, code: 100, error: String(e) }); // kernel could not start
  }
};
