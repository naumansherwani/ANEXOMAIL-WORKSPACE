// F2b (Rule 52): every /founder/v1 answer is verified by the WASM kernel (Rust, Ed25519, pinned key) BEFORE any of it is parsed or shown.
import { PATH_EMIT, pathFail, pathRetry, pathRtt, pathUp } from "./pathhealth";
// Enforce mode: if the kernel cannot start or the check fails, no data reaches the screen.
import workerUrl from "./kernel.worker.ts?worker&url"; // Vite bundles the worker as its own file and gives its URL

export type Verdict = { ok: true; data: string } | { ok: false; code: number; reason: string };

const REASON: Record<number, string> = {
  1: "The answer was malformed.",
  2: "The answer was not signed.",
  3: "The answer was signed with an unknown key.",
  4: "The answer is too old or this device's clock is wrong.",
  5: "The signature does not match: the answer was altered.",
  6: "The answer was ambiguous (duplicate field).",
  7: "The post-quantum key could not be checked.",
  8: "The post-quantum signature does not match: the answer was altered.",
  100: "The security kernel could not start.",
};

let worker: Worker | null = null;
let seq = 0;
const waiting = new Map<number, (m: { code: number; data?: string; error?: string; bytes?: Uint8Array }) => void>();

// The server sends `require-trusted-types-for 'script'`: a Worker URL must be a TrustedScriptURL. One narrow policy: only our own /_cc/assets/ scripts.
const ttPolicy = (window as unknown as { trustedTypes?: { createPolicy(n: string, o: { createScriptURL(u: string): string }): { createScriptURL(u: string): string } } }).trustedTypes?.createPolicy("anexo-kernel-worker", {
  createScriptURL(u: string) { const x = new URL(u, location.href); if (x.origin !== location.origin || !x.pathname.startsWith("/_cc/assets/")) throw new Error("blocked worker url"); return x.href; },
});

function w(): Worker {
  if (!worker) {
    const href = workerUrl, early = (window as unknown as { __kw?: Worker }).__kw; // early.js may already have started it
    worker = early ?? new Worker((ttPolicy ? ttPolicy.createScriptURL(href) : href) as string, { type: "module" });
    worker.onmessage = (ev) => { if (ev.data.flive) { if (ev.data.kind === 4 || ev.data.kind === 5) { rpcEmit(ev.data.kind, ev.data.a, ev.data.b, ev.data.data); return; } if (ev.data.kind === PATH_EMIT.RTT) { pathRtt(ev.data.a); return; } if (ev.data.kind === PATH_EMIT.UP) { pathUp(); return; } if (ev.data.kind === PATH_EMIT.FAIL) { pathFail(ev.data.a); return; } if (ev.data.kind === PATH_EMIT.RETRY) { pathRetry(ev.data.a); return; } liveEmit(ev.data.kind, ev.data.a, ev.data.data); return; } const f = waiting.get(ev.data.id); if (f) { waiting.delete(ev.data.id); f(ev.data); } };
    worker.onerror = () => { for (const [id, f] of waiting) { waiting.delete(id); f({ code: 100 }); } };
  }
  return worker;
}

/** Start the worker and compile the kernel right at page start, in parallel with the first data calls (page refresh no longer waits for it). */
export const warmKernel = () => { try { w().postMessage({ warm: true }); } catch { /* verify will report */ } };

export type TrustState = "starting" | "verified" | "failed";
let state: TrustState = "starting", detail = "";
const subs = new Set<() => void>();
export const trust = { get: () => ({ state, detail }), sub: (f: () => void) => { subs.add(f); return () => { subs.delete(f); }; } };
function set(s: TrustState, d: string) { state = s; detail = d; subs.forEach((f) => f()); }

/** Verify a raw response body. Resolves with the signed `data` text, or a refusal (never both). */
export function verifyBody(body: ArrayBuffer, skewSecs = 120, quiet = false): Promise<Verdict> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code === 0 && m.data !== undefined) { if (!quiet) set("verified", "Signature checked by the WASM kernel"); resolve({ ok: true, data: m.data }); }
      else { const reason = REASON[m.code] ?? "Verification failed."; if (!quiet) set("failed", reason); resolve({ ok: false, code: m.code, reason }); }
    });
    w().postMessage({ id, body, now: Math.floor(Date.now() / 1000), skew: skewSecs }, [body]);
  });
}

/** Step 5K: does this audit row hash lead to this root through this path (`L:<hex>,R:<hex>`)? The kernel (merkle@1) decides; any failure = false. */
export function merkleVerify(row: string, path: string, root: string): Promise<boolean> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => resolve(m.code === 0 && m.data === "1"));
    w().postMessage({ id, merkle: { row, path, root } });
  });
}

/** G5a: is the ledger of `second` entries (root `sr`) an extension of the ledger of `first` entries (root `fr`)? RFC 9162 proof, checked by the kernel (merkle@2). Any failure = false. */
export function consistencyVerify(first: number, second: number, fr: string, sr: string, proof: string[]): Promise<boolean | null> {
  return new Promise((resolve) => {
    if (!Number.isSafeInteger(first) || !Number.isSafeInteger(second) || first < 1 || second < first || second > 0xffffffff) { resolve(false); return; }
    const id = ++seq;
    // true = the kernel accepted; false = the kernel REFUSED the proof; null = the kernel could not run at all (never reported as a refusal)
    waiting.set(id, (m) => resolve(m.code === 100 ? null : m.code === 0 && m.data === "1"));
    w().postMessage({ id, consistency: { first, second, fr, sr, proof: proof.join(",") } });
  });
}

/** G5b: is `note` the C2SP signed checkpoint of (size, root) under the audit-log key `pub` (64 hex) named `name`? The kernel (checkpoint@1) decides. true = valid; false = the kernel REFUSED it; null = the kernel could not run (never reported as a refusal). */
export function checkpointVerify(note: string, name: string, pub: string, size: string, root: string): Promise<boolean | null> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => resolve(m.code === 100 ? null : m.code === 0 && m.data === "1"));
    w().postMessage({ id, checkpoint: { note, name, pub, size, root } });
  });
}

/** G5c: what does this evidence (hex) claim about `digest` (sha256 of the signed note)? kind 1 = RFC 3161 token, 2 = OpenTimestamps file. The kernel (anchor@1) re-derives it.
 *  string = the claim; null = the kernel REFUSED the evidence; undefined = the kernel could not run (never reported as a refusal). */
export function anchorInspect(kind: 1 | 2, ev: string, digest: string): Promise<string | null | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => resolve(m.code === 100 ? undefined : m.code === 0 ? String(m.data ?? "") : null));
    w().postMessage({ id, anchor: { kind, ev, digest } });
  });
}

export type PortableReport = { ok: boolean; passed?: string[]; failed_step?: string; problem?: string; facts?: { horizon_cp: number; head_cp: number; horizon_size: number; head_size: number; origin: string; tsa: number; bitcoin: boolean; anchored_ms: number; proof_hashes: number; not_covered_rows: number } };

/** G5d part 3: judge the whole portable bundle (text exactly as sent + its sha256) with the kernel (portable@1). Resolves with the report (ok or the first failed step); undefined = the kernel could not run or answered nonsense (never reported as a refusal). */
export function portableVerify(text: string, sha: string): Promise<PortableReport | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { const r = JSON.parse(m.data.slice(1)) as PortableReport; resolve(typeof r?.ok === "boolean" && r.ok === (m.data[0] === "1") ? r : undefined); } catch { resolve(undefined); }
    });
    w().postMessage({ id, portable: { text, sha } });
  });
}

export type ActionReport = { ok: boolean; hash?: string; challenge?: string; canonical?: string; problem?: string };
/** J3: re-derive the digest + WebAuthn challenge of a protected action in the kernel (action@1, same rules as the SQL). Resolves with the report; undefined = the kernel could not run (never shown as a refusal). */
export function actionCheck(input: { action: string; target: string; params: Record<string, string>; nonce: string; hash?: string; challenge?: string }): Promise<ActionReport | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { const r = JSON.parse(m.data.slice(1)) as ActionReport; resolve(typeof r?.ok === "boolean" && r.ok === (m.data[0] === "1") ? r : undefined); } catch { resolve(undefined); }
    });
    w().postMessage({ id, action: { input: JSON.stringify(input) } });
  });
}

export type MailLedgerReport = { ok: boolean; checked?: number; first_seq?: number | null; last_seq?: number; head_hash?: string; more?: boolean; problem?: string; bad_seq?: number };
/** QUI-H3: re-hash one page of the founder mail ledger in the kernel (mailledger@1, the SQL formula in Rust). Resolves with the report; undefined = the kernel could not run (never shown as a failed chain). */
export function mailLedgerCheck(input: unknown): Promise<MailLedgerReport | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { const r = JSON.parse(m.data.slice(1)) as MailLedgerReport; resolve(typeof r?.ok === "boolean" && r.ok === (m.data[0] === "1") ? r : undefined); } catch { resolve(undefined); }
    });
    w().postMessage({ id, mailledger: { input: JSON.stringify(input) } });
  });
}

/** Q-contacts-kernel: the address-book filter + frecency rank run IN the kernel (contacts@1). Resolves with the parsed answer; undefined = the kernel could not run (the caller then uses its TypeScript twin, book.ts `suggest`). */
export function contactsSuggest(input: unknown): Promise<unknown | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { resolve(JSON.parse(m.data)); } catch { resolve(undefined); }
    });
    w().postMessage({ id, contacts: { input: JSON.stringify(input) } });
  });
}

/** DK-a: open a post-quantum sealed mail in the kernel (kemopen@1). Input = hex strings (dk, x, pub, key_id, wrap, nonce, aad[], sealed). { ok: true, plain } or { ok: false, reason } ; undefined = the kernel could not run. */
export function kemOpen(input: { dk: string; x: string; pub: string; key_id: string; wrap: string; nonce: string; aad: string[]; sealed: string }): Promise<{ ok: true; plain: Uint8Array } | { ok: false; reason: string } | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code === 0 && m.bytes instanceof Uint8Array) resolve({ ok: true, plain: m.bytes });
      else if (m.code === 1 && typeof m.error === "string") resolve({ ok: false, reason: m.error });
      else resolve(undefined);
    });
    w().postMessage({ id, kemopen: { input: JSON.stringify(input) } });
  });
}

/** DK3: make a device key pair in the kernel from browser seeds (32 random bytes each: d, z, x, from crypto.getRandomValues). Out = { dk 2400 B, x 32 B, pub 1216 B } as bytes. The caller wraps dk + x at once and wipes them. */
export function kemKeygen(seeds: { d: Uint8Array; z: Uint8Array; x: Uint8Array }): Promise<{ ok: true; dk: Uint8Array; x: Uint8Array; pub: Uint8Array } | { ok: false; reason: string } | undefined> {
  const hx = (b: Uint8Array) => [...b].map((v) => v.toString(16).padStart(2, "0")).join("");
  const un = (h: string) => Uint8Array.from(h.match(/../g) ?? [], (v) => parseInt(v, 16));
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code === 0 && m.bytes instanceof Uint8Array) {
        try { const o = JSON.parse(new TextDecoder().decode(m.bytes)); resolve({ ok: true, dk: un(o.dk), x: un(o.x), pub: un(o.pub) }); } catch { resolve(undefined); }
      } else if (m.code === 1 && typeof m.error === "string") resolve({ ok: false, reason: m.error });
      else resolve(undefined);
    });
    w().postMessage({ id, kemkeygen: { input: JSON.stringify({ d: hx(seeds.d), z: hx(seeds.z), x: hx(seeds.x) }) } });
  });
}

/** QC7b: seal bytes to the device PUBLIC key in the kernel (kemopen@1 seal). The browser draws every random value (the kernel has no rng). No private key and no touch needed. Out = wrap (1181 B), nonce, sealed as hex, openable with kemOpen. */
export function kemSeal(input: { pub: string; key_id: string; aad: string[]; plain: Uint8Array }): Promise<{ ok: true; wrap: string; nonce: string; sealed: string } | { ok: false; reason: string } | undefined> {
  const hx = (b: Uint8Array) => [...b].map((v) => v.toString(16).padStart(2, "0")).join("");
  const r = (n: number) => crypto.getRandomValues(new Uint8Array(n));
  const body = JSON.stringify({ pub: input.pub, key_id: input.key_id, aad: input.aad, plain: hx(input.plain), m: hx(r(32)), e: hx(r(32)), k: hx(r(32)), n1: hx(r(12)), n2: hx(r(12)) });
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code === 0 && m.bytes instanceof Uint8Array) { try { const o = JSON.parse(new TextDecoder().decode(m.bytes)); resolve({ ok: true, wrap: o.wrap, nonce: o.nonce, sealed: o.sealed }); } catch { resolve(undefined); } }
      else if (m.code === 1 && typeof m.error === "string") resolve({ ok: false, reason: m.error });
      else resolve(undefined);
    });
    w().postMessage({ id, kemseal: { input: body } });
  });
}

export type ParsedMail = { summary: { subject: string; from: string; from_name: string; to: string[]; cc: string[]; date: string; message_id: string; references: string[]; reply_to: string[]; snippet: string; attach: number }; view: { text: string; had_html: boolean; remote_content_blocked?: boolean; attachments: { name: string; type: string; size: number }[] } };
/** DK-a: read one raw mail in the kernel (mailparse@1). undefined = the kernel could not run. */
export function mailParse(raw: Uint8Array): Promise<ParsedMail | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { resolve(JSON.parse(m.data) as ParsedMail); } catch { resolve(undefined); }
    });
    w().postMessage({ id, mailparse: { raw } });
  });
}

export type AnchorReport = { ok: boolean; mail_seq?: number; checkpoint_seq?: string; audit_seq?: string; ledger_rows?: number; root?: string; upto?: number; hops?: number; root_signed?: boolean; problem?: string };
/** QUI-H4: prove in the kernel (auditproof@1) that ONE mail's ledger row is inside the founder audit Merkle tree. undefined = the kernel could not run (never shown as a failed check). */
export function anchorCheck(input: unknown): Promise<AnchorReport | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { const r = JSON.parse(m.data.slice(1)) as AnchorReport; resolve(typeof r?.ok === "boolean" && r.ok === (m.data[0] === "1") ? r : undefined); } catch { resolve(undefined); }
    });
    w().postMessage({ id, anchorproof: { input: JSON.stringify(input) } });
  });
}

export type LeaseData = { type: "vault-lease@1"; device_id: string; serial: number; issued_ms: number; expires_ms: number; ttl_s: number; nonce: string; key_thumb: string; half: string };
export type LeaseClocks = { received_wall_ms: number; received_mono_ms: number; now_wall_ms: number; now_mono_ms: number };
export type LeaseReport = { ok: boolean; state: "live" | "expired" | "refused"; remaining_ms: number; serial?: number; reason?: string };
/** J8c: is this vault lease good for THIS device right now? The kernel (lease@1) judges shape, serial (no replay of an older lease), clock skew and the time left on the MONOTONIC clock. undefined = the kernel could not run. */
export function leaseCheck(data: LeaseData, deviceId: string, pinnedSerial: number, clocks: LeaseClocks): Promise<LeaseReport | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code !== 0 || typeof m.data !== "string") { resolve(undefined); return; }
      try { const r = JSON.parse(m.data.slice(1)) as LeaseReport; resolve(typeof r?.ok === "boolean" && r.ok === (m.data[0] === "1") ? r : undefined); } catch { resolve(undefined); }
    });
    w().postMessage({ id, lease: { op: "check", input: JSON.stringify({ data, device_id: deviceId, pinned_serial: pinnedSerial, ...clocks }) } });
  });
}
/** J8c: vault key = HKDF-SHA256(local half, server half) computed in the kernel. Resolves with base64url of 32 bytes; undefined = bad input or no kernel. */
export function leaseVaultKey(localHalf: string, serverHalf: string, deviceId: string): Promise<string | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => { resolve(m.code === 0 && typeof m.data === "string" && m.data[0] === "1" ? m.data.slice(1) : undefined); });
    w().postMessage({ id, lease: { op: "key", input: JSON.stringify({ local: localHalf, half: serverHalf, device_id: deviceId }) } });
  });
}

/* ---- FV3: the founder security vault in the kernel (vault@1). The kernel has no randomness and no clock: every call that makes or seals gets a fresh seed + the browser clock first. ---- */
export type VaultAnswer = { ok: true; data: Record<string, unknown> } | { ok: false; word: string };
export function vaultCall(op: Record<string, unknown>): Promise<VaultAnswer> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => {
      if (m.code === 0 && typeof m.data === "string") { try { resolve({ ok: true, data: JSON.parse(m.data) as Record<string, unknown> }); } catch { resolve({ ok: false, word: "vault_bad_answer" }); } }
      else resolve({ ok: false, word: m.code === 1 && typeof m.data === "string" ? m.data : "vault_no_kernel" });
    });
    w().postMessage({ id, vault: { input: JSON.stringify(op) } });
  });
}
/** Fresh browser randomness (64 bytes) + the browser clock, given to the kernel before any make / seal. */
export async function vaultSeed(): Promise<VaultAnswer> { const s = crypto.getRandomValues(new Uint8Array(64)); const r = await vaultCall({ op: "seed", seed: Array.from(s, (b) => b.toString(16).padStart(2, "0")).join(""), now: Math.floor(Date.now() / 1000) }); s.fill(0); return r; }

/* ---- FV9: the founder key log checked in the browser by the kernel (keylog@1, a copy of the Desk keylog.rs). Any doubt = the kernel answers a closed state, never a count. ---- */
export function keylogView(a: { pub: string; pq_pub: string; signed: string; inclusions: string; prev: string; cons: string }): Promise<string> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => resolve(m.code === 0 && typeof m.data === "string" ? m.data : '{"state":"unavailable"}'));
    w().postMessage({ id, keylog: { input: JSON.stringify(a) } });
  });
}

/* ---- F4-OPEN-2 follow-up (Rule 52): the browser kernel checks a money-matter receipt itself (receipt@1): Ed25519 AND ML-DSA-65 over the note and the RFC 9162 inclusion path. Not ok = the file is never saved. ---- */
export type ReceiptVerdict = { ok: true; case_no: string; request_id: string; index: number; size: number; root: string; sent_at: number; due_at: number } | { ok: false; why: string };
export function receiptVerify(a: { file: string; ed_pk: string; pq_pk: string }): Promise<ReceiptVerdict> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => { try { const v = JSON.parse(String(m.data)) as ReceiptVerdict; resolve(m.code === 0 && v && v.ok === true ? v : { ok: false, why: v && v.ok === false ? v.why : "unavailable" }); } catch { resolve({ ok: false, why: "unavailable" }); } });
    w().postMessage({ id, receipt: { input: JSON.stringify(a) } });
  });
}

/* ---- FV-15: literal RFC 9421 hmac-sha512 signature headers for the vault doors, made by the kernel (httpsig@1, copy of the Desk signer). null = the kernel refused (closed word) or is not there: the caller must NOT send the request. ---- */
export function httpsigHeaders(a: { token: string; method: string; path: string; ct: string; nonce: string; created: number; body_hex: string }): Promise<Record<string, string> | null> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (m) => { try { resolve(m.code === 0 && typeof m.data === "string" ? (JSON.parse(m.data) as Record<string, string>) : null); } catch { resolve(null); } });
    w().postMessage({ id, httpsig: { input: JSON.stringify(a) } });
  });
}

/* ---- K7 GAP 2 / S3b: ML-DSA-65 in the kernel (mldsa@1) for browsers without WebCrypto ML-DSA. Seed (32 bytes) is the whole private key; undefined = no kernel / refused. ---- */
const unhex = (h: string) => Uint8Array.from(h.match(/../g) ?? [], (x) => parseInt(x, 16));
function mldsaCall(m: { op: "public" | "sign"; seed: Uint8Array; rnd?: Uint8Array; msg?: Uint8Array }): Promise<Uint8Array | undefined> {
  return new Promise((resolve) => {
    const id = ++seq;
    waiting.set(id, (r) => { resolve(r.code === 0 && typeof r.data === "string" && r.data.length > 0 ? unhex(r.data) : undefined); });
    w().postMessage({ id, mldsa: m });
  });
}
export const mldsaPublic = (seed: Uint8Array) => mldsaCall({ op: "public", seed });
/** Fresh 32 random bytes per signature (FIPS 204 hedged signing); the kernel itself has no randomness. */
export const mldsaSign = (seed: Uint8Array, msg: Uint8Array) => mldsaCall({ op: "sign", seed, rnd: crypto.getRandomValues(new Uint8Array(32)), msg });

/* ---- K6.3: live over WebTransport, run INSIDE the kernel (flive@1: Rust/Tokio async; hello, framing and Ed25519 verification all happen there). This is only the handle. ---- */
export type KernelLive = { state(webtransport: boolean, detail: string): void; frame(event: "snapshot" | "tick" | "events", data: string): void; drop(code: number): void };
let liveCb: KernelLive | null = null;
const EV = ["", "snapshot", "tick", "events"] as const;
function liveEmit(kind: number, a: number, data: Uint8Array) {
  const cb = liveCb; if (!cb) return;
  if (kind === 6) cb.state(a === 1, new TextDecoder().decode(data));
  else if (kind === 7 && EV[a]) cb.frame(EV[a] as "snapshot" | "tick" | "events", new TextDecoder().decode(data)); // already verified by the kernel: this is the exact signed data slice
  else if (kind === 8) cb.drop(a);
}
export const wtSupported = () => typeof (globalThis as { WebTransport?: unknown }).WebTransport === "function";
const call = (flive: { op: "start" | "token" | "stop"; url?: string; token?: string; h?: number }) => new Promise<{ code: number; data?: string }>((res) => { const id = ++seq; waiting.set(id, res); w().postMessage({ id, flive }); });
/** Start the kernel's WebTransport live session. Resolves with a handle, or null if the kernel could not start (the caller then uses SSE). One live session at a time. */
export async function kernelLiveStart(url: string, token: string, cb: KernelLive): Promise<{ stop(): void; setToken(t: string): void } | null> {
  liveCb = cb; const r = await call({ op: "start", url, token });
  if (r.code !== 0 || !r.data) { liveCb = null; return null; }
  const h = Number(r.data);
  return { stop() { if (liveCb === cb) liveCb = null; void call({ op: "stop", h }); }, setToken(t: string) { void call({ op: "token", token: t, h }); } };
}

/* ---- K8d (Rule 52): the founder API over the kernel's WebTransport session (rpc@1). The kernel opens ONE QUIC session to /wt/rpc and sends every call as its own stream;
 *      the answer comes back as `S <status> <content-type>\n<body>`. fetch stays the FALLBACK. A WRITE is never repeated by itself: if the kernel session breaks mid-call the caller is told. ---- */
// KP3 step 2 (14 Nov 2026): the kernel RPC session goes to the SAME ORIGIN (UDP 443, the HTTP/3 endpoint), so the page CSP connect-src 'self' covers it; no separate port, no fallback protocol
let rpcUp = false, rpcStarted = false, rpcCid = 0;
const rpcWait = new Map<number, (r: { status: number; data: Uint8Array }) => void>();
function rpcEmit(kind: number, a: number, b: number, data: Uint8Array) {
  if (kind === 4) { rpcUp = a === 1; return; }
  const f = rpcWait.get(a); if (f) { rpcWait.delete(a); f({ status: b, data }); }
}
const rpcCall = (rpc: { op: "start" | "call" | "stop"; base?: string; cid?: number; bytes?: ArrayBuffer }) => new Promise<{ code: number }>((res) => { const id = ++seq; waiting.set(id, res); const t = rpc.bytes ? [rpc.bytes] : []; w().postMessage({ id, rpc }, t); });
export const rpcAvailable = () => wtSupported() && rpcUp;
/** Start the kernel's API session once (idempotent). Resolves true when the QUIC session is up within `waitMs`; false = use fetch. */
export async function kernelRpcStart(waitMs = 1500): Promise<boolean> {
  if (!wtSupported()) return false;
  if (!rpcStarted) { rpcStarted = true; const r = await rpcCall({ op: "start", base: `https://${location.host}` }); if (r.code !== 0) { rpcStarted = false; return false; } }
  const t0 = Date.now(); while (!rpcUp && Date.now() - t0 < waitMs) await new Promise((ok) => setTimeout(ok, 50));
  return rpcUp;
}
export type RpcReply = { status: number; contentType: string; body: Uint8Array };
/** One API call over the kernel. null = the kernel could not carry it (session not up, or it broke): the caller decides between fetch (reads) and an honest error (writes). */
export function kernelRpc(method: "GET" | "POST" | "PUT", path: string, headers: Record<string, string>, body: Uint8Array | null, timeoutMs = 20000): Promise<RpcReply | null> {
  return new Promise((resolve) => {
    if (!rpcUp) { resolve(null); return; }
    const head = new TextEncoder().encode(JSON.stringify({ m: method, p: path, h: headers }) + "\n"), req = new Uint8Array(head.length + (body?.length ?? 0));
    req.set(head, 0); if (body) req.set(body, head.length);
    const cid = ++rpcCid;
    const timer = setTimeout(() => { if (rpcWait.delete(cid)) resolve(null); }, timeoutMs);
    rpcWait.set(cid, (r) => {
      clearTimeout(timer);
      if (r.status !== 200) { resolve(null); return; }
      const nl = r.data.indexOf(10); if (nl < 3) { resolve(null); return; }
      const m = /^S (\d{3}) (.*)$/.exec(new TextDecoder().decode(r.data.subarray(0, nl)));
      resolve(m ? { status: Number(m[1]), contentType: m[2], body: r.data.slice(nl + 1) } : null);
    });
    void rpcCall({ op: "call", cid, bytes: req.buffer as ArrayBuffer });
  });
}
