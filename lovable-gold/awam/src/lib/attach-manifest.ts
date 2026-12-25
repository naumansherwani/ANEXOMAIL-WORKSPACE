/**
 * E265 (his 23 Dec 2026 03:09 word: SHA 256 + 512, dual signatures, WASM kernel). After a large file is sent in parts (Business, Business Pro,
 * Business Premium, Business Max), the answer carries the manifest the database kept. THIS DEVICE checks it with the Rust WebAssembly kernel:
 *   1. the part SHA-256 list of the server is exactly the list this browser worked out from its own bytes (same order, same count);
 *   2. the RFC 9162 Merkle root of that list, recomputed here, is the root the server wrote on the company chain;
 *   3. the signed head of the company chain carries BOTH signatures of the engine's published keys (Ed25519 AND ML-DSA-65, kernel answer@1).
 * A failed check 1 or 2 stops the upload with a plain message (the file the server holds is not the file that was sent). A missing head
 * (the signing keys are not reachable for a moment) is reported as "not signed yet", never as a pass.
 */
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";

export const ATTACH_HEAD_PATH = "/receipt/attach.head";
export const ATTACH_HEAD_DOMAIN = "anexo-attach-head-v1";

export type AttachHead = { tree_size: number; root: string; last512: string; text: string; sig: string | null; nonce?: string; path?: string } | null;
export type AttachManifest = { upload: string; root: string; parts: string[]; file_sha256: string; file_sha512: string; agree?: boolean; head: AttachHead };
export type ManifestCheck = { ok: boolean; signed: boolean; reason: string | null };

const HEX64 = /^[0-9a-f]{64}$/;
const HEX128 = /^[0-9a-f]{128}$/;
const enc = new TextEncoder();
type HashKernel = Pick<Kernel, "sha256Bytes">;

function hexToBytes(h: string): Uint8Array | null {
  if (!/^[0-9a-f]*$/.test(h) || h.length % 2) return null;
  const out = new Uint8Array(h.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(h.slice(i * 2, i * 2 + 2), 16);
  return out;
}

function cat(...parts: Uint8Array[]): Uint8Array {
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.length;
  }
  return out;
}

/** RFC 9162 MTH over hex leaves (leaf = sha256(0x00 || h), node = sha256(0x01 || left || right)); null on a malformed leaf. */
export function merkleRoot(k: HashKernel, leaves: string[]): string | null {
  const raw: Uint8Array[] = [];
  for (const l of leaves) {
    if (!HEX64.test(l)) return null;
    raw.push(hexToBytes(l)!);
  }
  const node = (xs: Uint8Array[]): Uint8Array => {
    if (xs.length === 0) return hexToBytes(k.sha256Bytes(new Uint8Array(0)))!;
    if (xs.length === 1) return hexToBytes(k.sha256Bytes(cat(new Uint8Array([0]), xs[0])))!;
    let s = 1;
    while (s * 2 < xs.length) s *= 2;
    return hexToBytes(k.sha256Bytes(cat(new Uint8Array([1]), node(xs.slice(0, s)), node(xs.slice(s)))))!;
  };
  let out = "";
  for (const b of node(raw)) out += b.toString(16).padStart(2, "0");
  return out;
}

/** The head text the engine signs (attachup_core head_text, SQL attach_head_text265). */
export function attachHeadText(org: string, size: number, root: string, last512: string): string {
  return `${ATTACH_HEAD_DOMAIN}|${org}|${size}|${root}|${last512}`;
}

/** BOTH signatures of the company head (kernel answer@1, method STATEMENT, time taken from the signature itself). */
export function attachHeadSignedOk(k: Pick<Kernel, "answerVerify">, keys: Pick<AnswerKeys, "edPub" | "pqPub">, head: NonNullable<AttachHead>): boolean {
  if (!head.sig || !HEX64.test(head.root) || !HEX128.test(head.last512) || head.nonce !== head.root.slice(0, 32)) return false;
  const f = head.text.split("|");
  if (f.length !== 5 || f[0] !== ATTACH_HEAD_DOMAIN || f[2] !== String(head.tree_size) || f[3] !== head.root || f[4] !== head.last512) return false;
  const parts = head.sig.split(".");
  if (parts.length !== 5) return false;
  const ts = Number(parts[2]);
  if (!Number.isFinite(ts)) return false;
  return k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: ATTACH_HEAD_PATH, nonce: head.nonce, nowS: ts, skewS: 1, body: enc.encode(head.text), header: head.sig }) === 0;
}

/** The three checks, pure (kernel and keys given). */
export function checkManifest(k: HashKernel & Pick<Kernel, "answerVerify">, keys: Pick<AnswerKeys, "edPub" | "pqPub"> | null, own: string[], m: AttachManifest): ManifestCheck {
  if (!m || !Array.isArray(m.parts) || m.parts.length !== own.length || m.parts.some((p, i) => p !== own[i])) return { ok: false, signed: false, reason: "parts" };
  if (!HEX64.test(m.file_sha256 ?? "") || !HEX128.test(m.file_sha512 ?? "")) return { ok: false, signed: false, reason: "file_hash" };
  if (merkleRoot(k, own) !== m.root) return { ok: false, signed: false, reason: "root" };
  if (!m.head || !m.head.sig || !keys) return { ok: true, signed: false, reason: "not_signed_yet" };
  return attachHeadSignedOk(k, keys, m.head) ? { ok: true, signed: true, reason: null } : { ok: true, signed: false, reason: "signature" };
}

/** With the live kernel and keys. A kernel that does not load = not checked here (the server answer still stands, never a fake tick). */
/** K11.1 ATT-10: the same check for EVERY package now (Basic and Pro included, one-part files included): this device recomputes the RFC 9162
 *  root from its own part hashes and checks both head signatures (Ed25519 AND ML-DSA-65); a mismatch stops the upload in chunked-upload.ts. */
export async function verifyManifest(own: string[], m: AttachManifest | undefined): Promise<ManifestCheck | null> {
  if (!m) return null;
  const [k, keys] = await Promise.all([getKernel().catch(() => null), statementKeys().catch(() => null)]);
  if (!k) return null;
  return checkManifest(k, keys, own, m);
}
