/**
 * ANEXOMAIL WASM KERNEL — app ka ek hi darwaza (Rule 52). Lazy singleton: wasm fetch -> SHA-256 pin check -> ek WebTransport/QUIC
 * connection (rpc@1) + live@1. Kuch bhi fail ho (WebTransport nahi, wasm hash mismatch, server band) to `null` / 503 — caller ka purana
 * fetch/TS raasta chalta rehta hai; kernel kabhi page ko nahi rokta.
 */
import { sessionToken } from "@/lib/api";
import { wtBaseUrl } from "@/lib/wt-url";

import { Kernel, type WTCtor } from "./kernel";
import { KERNEL_PIN } from "./pin.gen";

let loading: Promise<Kernel | null> | null = null;
let ready: Kernel | null = null;
let pending = true; // kernel load abhi chal raha hai

/** Haqeeqat ki ginti: kitni calls kernel (WebTransport) se gayin, kitni fetch par; kitni tag ke saath. `anexoKernel.stats` se dikhti hai. */
const stats: { kernel: number; fetch: number; tagged: number; untagged: number; ticketOk: number; ticketFail: number; lastFallback: string; signedWt?: number; signedHttp?: number } = { kernel: 0, fetch: 0, tagged: 0, untagged: 0, ticketOk: 0, ticketFail: 0, lastFallback: "", signedWt: 0, signedHttp: 0 };
/** ORG-S3W: a verified call that had to use the signed HTTP/3 road (no WebTransport session yet, or the engine did not sign the frame). */
export function noteSignedHttp(): void {
  stats.signedHttp = (stats.signedHttp ?? 0) + 1;
}
/** Kaun se procs fetch par gaye (Bun fallback / kernel nahi) — migration ka asli bacha hua kaam. Max 400 naam. */
const fallbackProcs: Record<string, string> = {};
export function noteFetch(reason = "fetch", proc = ""): void {
  stats.fetch++;
  stats.lastFallback = reason;
  if (proc && (proc in fallbackProcs || Object.keys(fallbackProcs).length < 400)) fallbackProcs[proc] = reason;
}

/** api.ts har seedha REST call isi hook se batata hai (Rule 52 audit: kernel ke bahar jo bhi jaye woh gina jaye). */
if (typeof window !== "undefined") {
  (globalThis as { __anexoRest?: (p: string, m: string) => void }).__anexoRest = (p, m) => noteFetch("rest", `${m} ${p.split("?")[0]!.replace(/[0-9a-f]{8}-[0-9a-f-]{27,}/g, ":id")}`);
}

/**
 * Kernel ko page ke saath hi jagao (pehli use ka intezar nahi). AppShell mount par idle mein. SSR par kuch nahi.
 */
export function warmKernel(): void {
  if (typeof window === "undefined") return;
  const go = () => void getKernel();
  const ric = (window as unknown as { requestIdleCallback?: (f: () => void, o?: { timeout: number }) => number }).requestIdleCallback;
  if (ric) ric(go, { timeout: 1500 });
  else setTimeout(go, 0);
}

/* ---- E90 request tag: ticket (15 min) + session key. Key sirf memory mein (window par nahi), kernel hmac@1 se har request par tag. ---- */
type Ticket = { ticket: string; key: Uint8Array; expMs: number };
let tk: Ticket | null = null;
let tkLoading: Promise<void> | null = null;

/** The pauses between asking again for a refused ticket, in milliseconds. */
export const TICKET_WAITS: readonly number[] = [700, 2000, 5000];
/** Pure: this answer means "not now", not "no". */
export const ticketBusy = (status: number): boolean => status === 429 || status === 502 || status === 503 || status === 504;

async function ensureTicket(): Promise<void> {
  if (tk && tk.expMs - Date.now() > 60_000) return;
  tkLoading ??= (async () => {
    try {
      const token = sessionToken.get();
      if (!token) return;
      const ask = () =>
        fetch(`${API}/rpc/kernel.ticket`, {
          method: "POST",
          headers: { "content-type": "application/json", authorization: `Bearer ${token}` },
          body: JSON.stringify({ input: { host: window.location.hostname } }),
        });
      let res = await ask();
      // busy for a moment (many tabs at once, or the engine starting again): the page waits a little and asks again, so no screen is lost for one refused ticket
      for (const waitMs of TICKET_WAITS) {
        if (!ticketBusy(res.status)) break;
        await new Promise((r) => setTimeout(r, waitMs));
        res = await ask();
      }
      if (!res.ok) throw new Error(String(res.status));
      const j = (await res.json()) as { result?: { data?: Record<string, unknown> } } & Record<string, unknown>;
      const d = (j.result?.data ?? j) as { ticket?: string; session_key?: string; expires_at?: string };
      if (!d.ticket || !d.session_key) throw new Error("bad_ticket");
      tk = { ticket: d.ticket, key: enc.encode(d.session_key), expMs: d.expires_at ? Date.parse(d.expires_at) : Date.now() + 840_000 };
      stats.ticketOk++;
    } catch {
      stats.ticketFail++;
      tk = null;
    } finally {
      tkLoading = null;
    }
  })();
  await tkLoading;
}

export function kernelIfReady(): Kernel | null {
  return ready;
}

/** Pehli call load shuru karti hai; baad ki calls wahi promise. Server-side (SSR) par hamesha null. */
export function getKernel(): Promise<Kernel | null> {
  if (typeof window === "undefined") return Promise.resolve(null);
  loading ??= (async () => {
    try {
      const WT = (window as unknown as { WebTransport?: WTCtor }).WebTransport;
      const base = wtBaseUrl();
      const res = await fetch(KERNEL_PIN.url, { credentials: "omit", cache: "force-cache" });
      if (!res.ok) {
        pending = false;
        return null;
      }
      const k = await Kernel.load({ bytes: await res.arrayBuffer(), sha256: KERNEL_PIN.sha256, WT: WT ?? null });
      if (WT && base) k.rpcStart(base);
      ready = k;
      exposeDiagnostics(k);
      void ensureTicket();
      void reportOnce(k, Boolean(WT && base));
      pending = false;
      return k;
    } catch {
      pending = false;
      return null; // hash mismatch / wasm unsupported => purana raasta
    }
  })();
  return loading;
}

const enc = new TextEncoder();
const dec = new TextDecoder();

export type KernelReply = { status: number; body: unknown };

/** Early-boot: page ki pehli calls kernel ke jaagne se pehle chal parti thin (kernel_not_used). Ab thora sa (max EARLY_WAIT_MS) intezar,
 *  sirf jab kernel abhi load/connect ho raha ho. Kernel ban chuka ya mumkin hi nahi (WebTransport nahi / load fail) => foran jawab, koi intezar nahi. */
export const EARLY_WAIT_MS = 1200; // live naap (19:50): wasm ~0 ms, par QUIC handshake 400 ms se upar — 400 kam tha
let settledNoKernel = false;
let gaveUp = false; // ek baar intezar poora hua aur rpc nahi uthi => baaqi calls bina intezar fetch par (page nahi rukta)

export async function waitUntil(cond: () => boolean, maxMs: number, stepMs = 20): Promise<boolean> {
  const t0 = Date.now();
  while (!cond()) {
    if (Date.now() - t0 >= maxMs) return false;
    await new Promise((r) => setTimeout(r, stepMs));
  }
  return true;
}

async function kernelForCall(): Promise<Kernel | null> {
  if (ready && ready.rpcUp) return ready;
  if (settledNoKernel || gaveUp || typeof window === "undefined") return null;
  const hasWT = typeof (window as unknown as { WebTransport?: unknown }).WebTransport === "function";
  if (!hasWT) {
    settledNoKernel = true;
    return null;
  }
  const t0 = Date.now();
  const k = await Promise.race([getKernel(), new Promise<null>((r) => setTimeout(() => r(null), EARLY_WAIT_MS))]);
  if (!k) {
    if (!loadPending()) settledNoKernel = true; // load poora hua aur null nikla => kernel nahi, dobara intezar nahi
    else gaveUp = true; // load abhi bhi chal raha: ek baar hi intezar
    return null;
  }
  if (k.rpcUp) return k;
  const left = EARLY_WAIT_MS - (Date.now() - t0);
  if (left > 0 && (await waitUntil(() => k.rpcUp, left))) return k;
  gaveUp = true; // intezar poora hua: ab sirf rpcUp ban jane par (upar wali pehli line) kernel use hoga
  return null;
}

function loadPending(): boolean {
  return pending;
}


/**
 * P4-4: the E90 session ticket and its session key for the answer check (the key stays in this module's memory and goes only into the kernel hmac@1 call).
 * null = no session or the ticket could not be had: the verified screens then say "Data unavailable".
 */
export async function answerSession(): Promise<{ ticket: string; key: Uint8Array } | null> {
  await ensureTicket();
  return tk && tk.expMs - Date.now() > 5_000 ? { ticket: tk.ticket, key: tk.key } : null;
}

/** The request envelope of one call on the kernel's WebTransport session (token, proc, the E90 request tag, the input text exactly as hashed). */
async function buildEnvelope(k: Kernel, token: string, proc: string, input: unknown, nonce?: string, h9421 = false): Promise<Uint8Array> {
  const inputText = JSON.stringify(input ?? null);
  const env: Record<string, unknown> = { token, proc };
  if (proc !== "kernel.ticket" && proc !== "kernel.report") await ensureTicket();
  if (tk && proc !== "kernel.ticket" && proc !== "kernel.report") {
    const ts = String(Math.floor(Date.now() / 1000));
    const hash = k.sha256Bytes(enc.encode(inputText));
    env["ticket"] = tk.ticket;
    env["ts"] = ts;
    env["tag"] = k.hmacSha256(tk.key, enc.encode(`${proc}.${ts}.${hash}`));
    stats.tagged++;
  } else {
    stats.untagged++;
  }
  if (nonce) env["nonce"] = nonce;
  // AW-HTTPSIG: the Accept-Signature of the WebTransport road (the engine then puts the three RFC 9421 fields into the signed frame)
  if (nonce && h9421) env["h9421"] = "1";
  // input ka text wahi jo hash hua (server input_raw ka hash isi se match karta hai)
  return enc.encode(JSON.stringify(env).slice(0, -1) + `,"input":${inputText}}`);
}

/** Kernel ke WebTransport par ek proc. `null` = kernel tayyar nahi / session nahi => caller fetch par jaye. */
export async function kernelRpc(proc: string, input: unknown): Promise<KernelReply | null> {
  const token = sessionToken.get();
  if (!token) return null; // login ke bagair (public procs) => seedha fetch, wahi jo pehle tha
  const k = await kernelForCall();
  if (!k) return null;
  const r = await k.rpcCall(await buildEnvelope(k, token, proc, input));
  if (r.status !== 200 || r.body.length === 0) return null; // 503/504/413 => fetch
  try {
    const f = JSON.parse(dec.decode(r.body)) as { status?: number; body?: unknown };
    if (f.status === 401) {
      tk = null; // token/ticket purana: dobara lo; is call ka authoritative jawab fetch se
      return null;
    }
    if (typeof f.status !== "number") return null;
    stats.kernel++;
    return { status: f.status, body: f.body };
  } catch {
    return null;
  }
}

/** ORG-S3W: a SIGNED answer that came over WebTransport: the exact answer bytes, the signature text (same as header x-ax-sig) and the mac text (same as x-ax-mac). */
export type SignedWtReply = { status: number; raw: Uint8Array; sig: string; mac: string; /** "v2.<128 hex>" or "" */ seal: string; /** AW-HTTPSIG: Content-Digest, Signature-Input, Signature as the engine wrote them ("" when the frame has none) */ digest: string; sigInput: string; signature: string };

/** Pure: reads the signed frame of server/rust/wtrpc_core.rs signed_frame. Anything that is not exactly that shape gives null (the caller then uses the signed HTTP/3 call). */
export function parseSignedFrame(text: string): SignedWtReply | null {
  let f: { status?: unknown; signed?: unknown; sig?: unknown; mac?: unknown; seal?: unknown; raw?: unknown; cd?: unknown; si?: unknown; sg?: unknown };
  try {
    f = JSON.parse(text) as typeof f;
  } catch {
    return null;
  }
  if (!f || f.signed !== 1 || typeof f.status !== "number" || typeof f.sig !== "string" || typeof f.raw !== "string") return null;
  if (!/^[A-Za-z0-9_-]*$/.test(f.raw) || !/^[A-Za-z0-9_.-]+$/.test(f.sig)) return null;
  const mac = typeof f.mac === "string" && /^[A-Za-z0-9.]+$/.test(f.mac) ? f.mac : "";
  const seal = typeof f.seal === "string" && /^v2\.[0-9a-f]{128}$/.test(f.seal) ? f.seal : "";
  let raw: Uint8Array;
  try {
    const pad = "=".repeat((4 - (f.raw.length % 4)) % 4);
    raw = Uint8Array.from(atob(f.raw.replace(/-/g, "+").replace(/_/g, "/") + pad), (c) => c.charCodeAt(0));
  } catch {
    return null;
  }
  // AW-HTTPSIG: all three fields or none; printable ASCII only (the kernel compares them with the text it rebuilds itself)
  const fld = (v: unknown) => (typeof v === "string" && v.length <= 8192 && /^[\x20-\x7e]+$/.test(v) ? v : "");
  const [digest, sigInput, signature] = [fld(f.cd), fld(f.si), fld(f.sg)];
  const all = digest !== "" && sigInput !== "" && signature !== "";
  return { status: f.status, raw, sig: f.sig, mac, seal, digest: all ? digest : "", sigInput: all ? sigInput : "", signature: all ? signature : "" };
}

/** Refusals the engine sends BEFORE it runs a door (server/rust/wtrpc_glue.rs status_of and the request tag check): nothing was executed, so asking again over HTTP/3 is safe. */
export const PRE_DISPATCH_CODES: readonly string[] = ["bad_request_tag", "token_required", "request_too_large", "request_timeout", "empty_request", "bad_request", "bad_proc", "read_failed"];

/** Pure: what a WebTransport frame of a verified call means. "signed" = check it; "retry" = the door did not run, use the signed HTTP/3 call;
 *  "unsigned" = the door RAN but the answer carries no proof: it is refused and NOT asked again (a write must never run twice). */
export function classifyFrame(text: string): { kind: "signed"; reply: SignedWtReply } | { kind: "retry"; status: number } | { kind: "unsigned" } | { kind: "none" } {
  const s = parseSignedFrame(text);
  if (s) return { kind: "signed", reply: s };
  let f: { status?: unknown; body?: { error?: { code?: unknown } | string } | null };
  try {
    f = JSON.parse(text) as typeof f;
  } catch {
    return { kind: "none" };
  }
  if (!f || typeof f.status !== "number") return { kind: "none" };
  const err = f.body && typeof f.body === "object" ? f.body.error : undefined;
  const code = typeof err === "string" ? err : err && typeof err === "object" && typeof err.code === "string" ? err.code : "";
  if (PRE_DISPATCH_CODES.includes(code)) return { kind: "retry", status: f.status };
  return { kind: "unsigned" };
}

/** ORG-S3W + WT-ALL (his words 13 Dec 2026: the footer promise is WebTransport, joined with HTTP/3, for the whole Business website): one verified call over the kernel's
 *  WebTransport/QUIC session. `null` = no session, no WebTransport, or the engine refused before running the door: the caller makes the signed HTTP/3 call.
 *  "unsigned" = the door ran and the answer has no proof: refused, never repeated. The answer is NOT trusted here: answer-verify.ts runs the three kernel checks. */
export async function kernelRpcSigned(proc: string, input: unknown, nonce: string, h9421 = false): Promise<SignedWtReply | "unsigned" | null> {
  const token = sessionToken.get();
  if (!token) return null;
  const k = await kernelForCall();
  if (!k) return null;
  let r: { status: number; body: Uint8Array };
  try {
    r = await k.rpcCall(await buildEnvelope(k, token, proc, input, nonce, h9421));
  } catch {
    return null;
  }
  if (r.status !== 200 || r.body.length === 0) return null;
  const c = classifyFrame(dec.decode(r.body));
  if (c.kind === "signed") {
    stats.kernel++;
    stats.signedWt = (stats.signedWt ?? 0) + 1;
    return c.reply;
  }
  if (c.kind === "retry") {
    if (c.status === 401) tk = null;
    return null;
  }
  if (c.kind === "unsigned") return "unsigned";
  return null;
}

const API = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";
let reported = false;

/** Dastoor (E90 Article 9): sirf host, version, wasm hash, transport. Token/email/content kabhi nahi. Fail => chup, page par koi asar nahi. */
async function reportOnce(k: Kernel, wantWt: boolean): Promise<void> {
  if (reported) return;
  reported = true;
  try {
    await new Promise((r) => setTimeout(r, 2500)); // rpc session ko judne ka moqa
    const token = sessionToken.get();
    if (!token) return;
    const transport = wantWt && k.rpcUp ? "webtransport" : "fetch";
    await fetch(`${API}/rpc/kernel.report`, {
      method: "POST",
      headers: { "content-type": "application/json", authorization: `Bearer ${token}` },
      body: JSON.stringify({ input: { host: window.location.hostname, version: k.info.version, sha256: KERNEL_PIN.sha256, transport } }),
    });
  } catch {
    /* telemetry kabhi kaam nahi rokti */
  }
}

/** Browser console / support ke liye: `anexoKernel.rpcUp`, `.info`, `.version`. Sirf padhne wale getters; koi secret nahi. */
function exposeDiagnostics(k: Kernel): void {
  try {
    Object.defineProperty(window, "anexoKernel", {
      configurable: true,
      value: Object.freeze({
        get rpcUp() {
          return k.rpcUp;
        },
        get info() {
          return k.info;
        },
        get stats() {
          return { ...stats, tagReady: tk !== null };
        },
        get fallbackProcs() {
          return { ...fallbackProcs };
        },
        version: KERNEL_PIN.version,
        sha256: KERNEL_PIN.sha256,
      }),
    });
  } catch {
    /* diagnostics optional */
  }
}
