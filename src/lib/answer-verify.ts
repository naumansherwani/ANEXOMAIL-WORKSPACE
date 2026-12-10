/**
 * P4 AW-R52-A (Rule 52): the Rust WASM kernel in the browser checks every answer of a verified door.
 * The server (server/rust/ansign_glue.rs) signs the answer with Ed25519 AND ML-DSA-65; the kernel (answer@1) checks BOTH.
 * A failed check shows "Data unavailable", never a number: the answer is dropped and the error is NOT one that falls back to the old Bun path.
 *
 * Honest limits: only the doors in VERIFIED_PREFIXES are verified (they match ansign_core.rs, a test keeps both lists equal); the keys are fetched from
 * GET /rpc/answer-keys over TLS on first use (no pinned awam key inside the kernel yet); WebTransport answers are not covered (P5), so a verified door
 * always uses the signed HTTP call.
 */
import { ApiError, sessionToken } from "./api";
import { getKernel } from "./kernel/boot";
import type { Kernel } from "./kernel/kernel";

/** Doors whose answers are verified. Equal to SIGNED_PREFIXES in server/rust/ansign_core.rs (without the /rpc/ part). */
export const VERIFIED_PREFIXES: readonly string[] = ["dashboard."];
export const DATA_UNAVAILABLE = "Data unavailable";
export const ANSWER_UNVERIFIED_CODE = "answer_unverified";
/** Not one of the statuses that may fall back to Bun (404, 501, 502, 503, 0): an answer that fails its check never reaches the old path. */
export const ANSWER_UNVERIFIED_STATUS = 598;
export const SKEW_S = 120;

export function isVerifiedProcedure(procedure: string): boolean {
  const p = procedure.replace(/^\//, "");
  return VERIFIED_PREFIXES.some((x) => p.startsWith(x)) && /^[A-Za-z0-9._-]{1,120}$/.test(p);
}

export function newNonce(): string {
  const b = new Uint8Array(16);
  crypto.getRandomValues(b);
  return Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
}

export type AnswerKeys = { kid: string; edPub: Uint8Array; pqPub: Uint8Array };

function b64urlToBytes(s: string): Uint8Array {
  const pad = "=".repeat((4 - (s.length % 4)) % 4);
  const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/") + pad);
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}

export type VerifyDeps = {
  fetchFn: typeof fetch;
  kernel: () => Promise<Pick<Kernel, "answerVerify"> | null>;
  nonce: () => string;
  nowS: () => number;
  base: string;
  token: () => string | null;
};

let keysPromise: Promise<AnswerKeys> | null = null;

async function loadKeys(d: VerifyDeps): Promise<AnswerKeys> {
  const res = await d.fetchFn(`${d.base}/rpc/answer-keys`, { method: "GET", cache: "no-store" });
  if (!res.ok) throw new Error("keys");
  const j = (await res.json()) as { alg?: string; kid?: string; ed25519?: string; ml_dsa_65?: string };
  if (j.alg !== "ed25519+ml-dsa-65" || !j.kid || !j.ed25519 || !j.ml_dsa_65) throw new Error("keys");
  return { kid: j.kid, edPub: b64urlToBytes(j.ed25519), pqPub: b64urlToBytes(j.ml_dsa_65) };
}

export function resetAnswerKeys(): void {
  keysPromise = null;
}

const unavailable = (why: string) => new ApiError(`${DATA_UNAVAILABLE}`, ANSWER_UNVERIFIED_STATUS, `${ANSWER_UNVERIFIED_CODE}:${why}`);

/** One signed call: the answer is returned only when the kernel confirms both signatures. */
export async function rpcVerifiedWith<T>(d: VerifyDeps, procedure: string, input?: unknown): Promise<T> {
  const proc = procedure.replace(/^\//, "");
  const path = `/rpc/${proc}`;
  const nonce = d.nonce();
  const headers = new Headers({ "content-type": "application/json", "x-ax-nonce": nonce });
  const token = d.token();
  if (token) headers.set("authorization", `Bearer ${token}`);

  let res: Response;
  try {
    res = await d.fetchFn(`${d.base}${path}`, { method: "POST", headers, body: JSON.stringify({ input: input ?? null }) });
  } catch {
    throw new ApiError("Rust service reachable nahi hai.", 503, "rust_unreachable");
  }
  const body = new Uint8Array(await res.arrayBuffer());
  const header = res.headers.get("x-ax-sig") ?? "";

  const k = await d.kernel();
  if (!k) throw unavailable("no_kernel");
  if (!keysPromise) keysPromise = loadKeys(d);
  let keys: AnswerKeys;
  try {
    keys = await keysPromise;
  } catch {
    keysPromise = null;
    throw unavailable("no_keys");
  }
  const code = k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "POST", path, nonce, nowS: d.nowS(), skewS: SKEW_S, body, header });
  if (code !== 0) {
    // 3 = the keys changed on the server (new key id): fetch them again on the next call, this answer is still refused.
    if (code === 3) keysPromise = null;
    throw unavailable(`code_${code}`);
  }

  const text = new TextDecoder().decode(body);
  let json: unknown = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = null;
  }
  if (!res.ok) {
    const e = (json as { error?: { code?: string; message?: string } } | null)?.error;
    throw new ApiError(e?.message ?? `RPC ${proc} failed`, res.status, e?.code);
  }
  const shaped = json as { result?: { data?: T } } | null;
  return (shaped?.result?.data ?? (json as T)) as T;
}

const BASE = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";

export function rpcVerified<T>(procedure: string, input?: unknown): Promise<T> {
  return rpcVerifiedWith<T>(
    { fetchFn: (u, i) => fetch(u, i), kernel: () => getKernel(), nonce: newNonce, nowS: () => Math.floor(Date.now() / 1000), base: BASE, token: () => sessionToken.get() },
    procedure,
    input,
  );
}
