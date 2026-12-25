/**
 * K11.1 ATTACHMENT ROAD: the verified download, shared (his 25 Dec 2026 05:50 word: "HAAN HAI IS KO BHI CODES MAIN DALO BAAD MAIN ANEXOCHAT MAIN KAAM
 * AYE GA"). Road: WebTransport primary, HTTP/3 fallback; the engine (Rust + Tokio + Axum) only moves bytes. Checklist ATT-12, ATT-13, ATT-15, ATT-35.
 *
 *   1. file.attach.plan {id} (a signed answer the kernel checks) gives the manifest: part SHA-256 list, the RFC 9162 root, and the engine's statement
 *      over "anexo-attach-manifest-v1|org|file sha|size|parts|root", signed Ed25519 AND ML-DSA-65.
 *   2. THIS DEVICE checks the statement with the kernel (both signatures), and that the root is the RFC 9162 root of the part list.
 *   3. Every part comes on its own WebTransport stream (/wt/attachdown, up to 4 at once) or, only when WebTransport does not open or breaks, by
 *      HTTP/3 GET /file/attach/part. Each part is hashed here (SHA-256 AND SHA-512) and must equal the signed list BEFORE it is kept: one changed part
 *      stops the download at once with a plain sentence. Nothing unproven is ever saved.
 *   4. Resume: the verified parts are kept by index (a bitmap); a broken stream asks again only the parts that are missing.
 *   5. file.attach.done tells the engine how this device's check ended (the company record: a ledger line or a count, by package).
 * The pure parts are exported for tests and for ANEXOChat (P11), which calls downloadVerified with its own id.
 */
import { ApiError, sessionToken } from "@/lib/api";
import { rpc } from "@/lib/rpc";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { merkleRoot } from "@/lib/attach-manifest";
import { wtBaseUrl } from "@/lib/wt-url";

const BASE = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";

export const MANIFEST_DOMAIN = "anexo-attach-manifest-v1";
export const MANIFEST_SIG_PATH = "/receipt/attach.manifest";
export const PART_BYTES = 8 * 1024 * 1024;
export const MAX_PARTS = 36;
export const IN_FLIGHT = 4;

export type DownloadPlan = {
  grant: string; id: string; name: string; mime: string; size: number; parts: number; part_bytes: number; file_sha256: string;
  root: string; part_sha256: string[]; sig: string; nonce: string; text: string; sig_path: string; wt: string; fallback: string;
};
export type Road = "webtransport" | "http3";
export type DownloadResult = { blob: Blob; road: Road; parts: number; signed: boolean };

/** Plain words only (ATT-35): no technology word ever reaches a person. */
export const WORDS = {
  changed: "This file could not be checked, so it was not opened. Please try again.",
  gone: "This file is no longer available.",
  busy: "Files could not be reached right now. Please try again.",
  signin: "Please sign in again.",
} as const;

const HEX64 = /^[0-9a-f]{64}$/;
const enc = new TextEncoder();
type HashKernel = Pick<Kernel, "sha256Bytes" | "sha512Bytes">;

export function partCount(size: number): number {
  return size > 0 ? Math.ceil(size / PART_BYTES) : 0;
}

export function partRange(i: number, size: number): [number, number] | null {
  const n = partCount(size);
  if (!Number.isInteger(i) || i < 0 || i >= n) return null;
  return [i * PART_BYTES, Math.min(size, (i + 1) * PART_BYTES)];
}

/** The text the engine signs (attroad_glue manifest_text, SQL attach_manifest_text279), rebuilt here from the fields it names. */
export function manifestText(org: string, sha: string, size: number, parts: number, root: string): string {
  return `${MANIFEST_DOMAIN}|${org}|${sha}|${size}|${parts}|${root}`;
}

/**
 * The plan must hold together before one byte is asked for: shapes, part count from the size, the root recomputed here, and the signed text naming
 * exactly this file, size, part count and root. Answers the reason when it does not.
 */
export function planProblem(k: Pick<Kernel, "sha256Bytes">, p: DownloadPlan): string | null {
  if (!p || !HEX64.test(p.grant ?? "") || !HEX64.test(p.file_sha256 ?? "") || !HEX64.test(p.root ?? "")) return "shape";
  if (!Number.isSafeInteger(p.size) || p.size <= 0 || p.parts !== partCount(p.size) || p.parts > MAX_PARTS || p.part_bytes !== PART_BYTES) return "plan";
  if (!Array.isArray(p.part_sha256) || p.part_sha256.length !== p.parts || p.part_sha256.some((h) => !HEX64.test(h))) return "parts";
  if (merkleRoot(k, p.part_sha256) !== p.root) return "root";
  if (p.nonce !== p.root.slice(0, 32)) return "nonce";
  const f = (p.text ?? "").split("|");
  if (f.length !== 6 || f[0] !== MANIFEST_DOMAIN || f[2] !== p.file_sha256 || f[3] !== String(p.size) || f[4] !== String(p.parts) || f[5] !== p.root) return "text";
  if (manifestText(f[1], p.file_sha256, p.size, p.parts, p.root) !== p.text) return "text";
  return null;
}

/** BOTH signatures of the engine over the manifest text (kernel answer@1, method STATEMENT, the time taken from the signature itself). */
export function manifestSignedOk(k: Pick<Kernel, "answerVerify">, keys: Pick<AnswerKeys, "edPub" | "pqPub">, p: DownloadPlan): boolean {
  if (!p.sig || p.sig_path !== MANIFEST_SIG_PATH) return false;
  const parts = p.sig.split(".");
  if (parts.length !== 5) return false;
  const ts = Number(parts[2]);
  if (!Number.isFinite(ts)) return false;
  return k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: MANIFEST_SIG_PATH, nonce: p.nonce, nowS: ts, skewS: 1, body: enc.encode(p.text), header: p.sig }) === 0;
}

/** One part is kept only when its own SHA-256 is the signed one at its place and its length is the planned length. */
export function partOk(k: HashKernel, p: DownloadPlan, i: number, bytes: Uint8Array): { ok: boolean; sha512: string } {
  const r = partRange(i, p.size);
  if (!r || bytes.length !== r[1] - r[0]) return { ok: false, sha512: "" };
  const ok = k.sha256Bytes(bytes) === p.part_sha256[i];
  return { ok, sha512: ok ? k.sha512Bytes(bytes) : "" };
}

/** The verified parts by index (the resume bitmap). */
export class PartBook {
  readonly have: (Uint8Array | null)[];
  constructor(readonly parts: number) {
    this.have = Array.from({ length: parts }, () => null);
  }
  missing(): number[] {
    const out: number[] = [];
    this.have.forEach((b, i) => {
      if (!b) out.push(i);
    });
    return out;
  }
  keep(i: number, b: Uint8Array): void {
    if (i >= 0 && i < this.parts && !this.have[i]) this.have[i] = b;
  }
  done(): boolean {
    return this.have.every((b) => b !== null);
  }
  blob(type: string): Blob {
    return new Blob(this.have.map((b) => b as BlobPart), { type });
  }
}

class Changed extends Error {}

function u32(n: number): Uint8Array {
  return new Uint8Array([(n >>> 24) & 255, (n >>> 16) & 255, (n >>> 8) & 255, n & 255]);
}

async function readAll(stream: ReadableStream<Uint8Array>, max: number): Promise<Uint8Array> {
  const reader = stream.getReader();
  const chunks: Uint8Array[] = [];
  let n = 0;
  for (;;) {
    const { value, done } = await reader.read();
    if (done) break;
    n += value.length;
    if (n > max) throw new Error("too long");
    chunks.push(value);
  }
  const out = new Uint8Array(n);
  let at = 0;
  for (const c of chunks) {
    out.set(c, at);
    at += c.length;
  }
  return out;
}

/** WebTransport stream answer: [4 length][JSON head][part bytes]. Exported for tests. */
export function splitAnswer(raw: Uint8Array): { head: any; body: Uint8Array } | null {
  if (raw.length < 4) return null;
  const n = ((raw[0] << 24) | (raw[1] << 16) | (raw[2] << 8) | raw[3]) >>> 0;
  if (n === 0 || n > 64 * 1024 || 4 + n > raw.length) return null;
  try {
    return { head: JSON.parse(new TextDecoder().decode(raw.subarray(4, 4 + n))), body: raw.subarray(4 + n) };
  } catch {
    return null;
  }
}

async function openSession(): Promise<any | null> {
  const base = wtBaseUrl();
  const Ctor = (globalThis as any).WebTransport;
  if (!base || !Ctor) return null;
  try {
    const wt = new Ctor(`${base}/wt/attachdown`);
    await Promise.race([wt.ready, new Promise((_, no) => setTimeout(() => no(new Error("wt timeout")), 4000))]);
    return wt;
  } catch {
    return null;
  }
}

async function partByWt(wt: any, grant: string, i: number, token: string): Promise<Uint8Array> {
  const s = await wt.createBidirectionalStream();
  const w = s.writable.getWriter();
  const ask = enc.encode(JSON.stringify({ authorization: `Bearer ${token}`, grant, part: String(i) }));
  await w.write(new Uint8Array([...u32(ask.length), ...ask]));
  await w.close();
  const got = splitAnswer(await readAll(s.readable, PART_BYTES + 64 * 1024));
  if (!got) throw new Error("stream");
  if (got.head?.status === 200) return got.body;
  if (got.head?.code === "part_changed" || got.head?.code === "file_changed") throw new Changed();
  if (got.head?.status === 401) throw new ApiError(WORDS.signin, 401, "unauthorized");
  if (got.head?.status === 404 || got.head?.status === 410) throw new ApiError(WORDS.gone, got.head.status, got.head.code);
  throw new Error("stream");
}

async function partByHttp(grant: string, i: number, token: string, signal?: AbortSignal): Promise<Uint8Array> {
  const res = await fetch(`${BASE}/file/attach/part?part=${i}`, { headers: { authorization: `Bearer ${token}`, "x-attach-grant": grant }, signal });
  if (res.status === 401) throw new ApiError(WORDS.signin, 401, "unauthorized");
  if (res.status === 404 || res.status === 410) throw new ApiError(WORDS.gone, res.status, "not_found");
  if (!res.ok) {
    let code = "";
    try {
      code = (await res.json())?.error?.code ?? "";
    } catch {
      /* ignore */
    }
    if (code === "part_changed" || code === "file_changed") throw new Changed();
    throw new ApiError(WORDS.busy, res.status, code || "busy");
  }
  return new Uint8Array(await res.arrayBuffer());
}

/**
 * The whole verified download. WebTransport first; the HTTP/3 road takes over the missing parts only when the session does not open or breaks.
 * A part that fails its check is asked ONCE more (a broken stream can damage it); a second failure stops everything with WORDS.changed.
 */
export async function downloadVerified(id: string, opts: { signal?: AbortSignal; onProgress?: (done: number, total: number) => void } = {}): Promise<DownloadResult> {
  const token = sessionToken.get();
  if (!token) throw new ApiError(WORDS.signin, 401, "unauthorized");
  const plan = await rpc<DownloadPlan>("file.attach.plan", { id });
  const [k, keys] = await Promise.all([getKernel().catch(() => null), statementKeys().catch(() => null)]);
  if (!k) throw new ApiError(WORDS.busy, 0, "kernel");
  if (planProblem(k, plan)) throw new ApiError(WORDS.changed, 0, "plan");
  const signed = !!keys && manifestSignedOk(k, keys, plan);
  if (!signed) throw new ApiError(WORDS.changed, 0, "signature");
  const book = new PartBook(plan.parts);
  const tries = new Map<number, number>();
  let road: Road = "webtransport";
  let wt: any | null = await openSession();
  if (!wt) road = "http3";
  const report = (ok: boolean) => rpc("file.attach.done", { grant: plan.grant, ok, road }).catch(() => undefined);
  try {
    while (!book.done()) {
      if (opts.signal?.aborted) throw new ApiError("Download stopped.", 0, "aborted");
      const want = book.missing();
      let next = 0;
      const worker = async () => {
        while (next < want.length) {
          const i = want[next++];
          let bytes: Uint8Array;
          try {
            bytes = wt ? await partByWt(wt, plan.grant, i, token) : await partByHttp(plan.grant, i, token, opts.signal);
          } catch (e) {
            if (e instanceof Changed || e instanceof ApiError) throw e;
            if (wt) {
              try {
                wt.close();
              } catch {
                /* closed already */
              }
              wt = null;
              road = "http3";
              continue;
            }
            throw new ApiError(WORDS.busy, 0, "network");
          }
          const chk = partOk(k, plan, i, bytes);
          if (!chk.ok) {
            const t = (tries.get(i) ?? 0) + 1;
            tries.set(i, t);
            if (t >= 2) throw new Changed();
            continue;
          }
          book.keep(i, bytes);
          opts.onProgress?.(plan.parts - book.missing().length, plan.parts);
        }
      };
      await Promise.all(Array.from({ length: Math.min(IN_FLIGHT, want.length) }, worker));
    }
  } catch (e) {
    if (e instanceof Changed) {
      await report(false);
      throw new ApiError(WORDS.changed, 0, "part_changed");
    }
    throw e;
  } finally {
    try {
      wt?.close();
    } catch {
      /* closed already */
    }
  }
  const blob = book.blob(plan.mime || "application/octet-stream");
  // the whole file once more: the parts are proven one by one, and the joined file must be the registered file
  const whole = new Uint8Array(await blob.arrayBuffer());
  if (k.sha256Bytes(whole) !== plan.file_sha256) {
    await report(false);
    throw new ApiError(WORDS.changed, 0, "file_changed");
  }
  await report(true);
  return { blob, road, parts: plan.parts, signed };
}
