/**
 * C4 Meeting record and C5 Meeting cost (his 17 Dec 2026 01:33 and 02:34 words). ONLY Business Premium and Business Max (strict tier isolation:
 * every other package never sees them; the server refuses them too: calrec_core.rs plan_allows_record, SQL E249 calendar_record_org_ok249).
 *
 * C4, the four ticks of a Receipt, ALL checked on this device with the Rust WebAssembly kernel:
 *   1. SHA-256 + SHA-512: the line's own text, chained to the line before it, hashes to the SHA-256 AND the SHA-512 the database wrote;
 *   2. the line is inside the company's record: the RFC 9162 inclusion proof leads from the line's hash to the root of the record;
 *   3. Ed25519 and 4. ML-DSA-65: the head of the record (size and root) carries BOTH signatures of the engine's published answer keys (kernel answer@1,
 *      method STATEMENT), and its size and root are the ones of the proof;
 *   "Checked on this device" = all of the above passed here. A single failed check = NO tick at all (his word: check fail ho to koi tick nahi dikhta).
 * Every answer itself also travelled the signed calendar. area (both signatures, the HMAC, the SHA-256 + SHA-512 seal) before this code saw it.
 */
import { rpc } from "@/lib/rpc";
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";

export const HEAD_PATH = "/receipt/calendar.head";
export const HEAD_DOMAIN = "anexo-cal-head-v1";

export type RecordLine = { seq: number; kind: string; fields: string[]; at: string; text: string; prev256: string; h256: string; prev512: string; h512: string };
export type RecordHead = { tree_size: number; root: string; last512: string; text: string; sig: string | null; nonce: string; path: string } | null;
export type RecordList = { event: string; lines: RecordLine[]; gaps: number; head: RecordHead };
export type Receipt = { seq: number; leaf: string; index: number; tree_size: number; root: string; path: string[]; proof_ok?: boolean; head: RecordHead };

export type TickState = { ed25519: boolean; mldsa: boolean; sha: boolean; device: boolean; reason: string | null };
export const NO_TICKS: TickState = { ed25519: false, mldsa: false, sha: false, device: false, reason: null };

const enc = new TextEncoder();
const HEX64 = /^[0-9a-f]{64}$/;
const HEX128 = /^[0-9a-f]{128}$/;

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

type HashKernel = Pick<Kernel, "sha256Bytes"> & Partial<Pick<Kernel, "sha512Bytes">>;
type FullKernel = HashKernel & Pick<Kernel, "answerVerify">;

/** Tick 1: SHA-256 AND SHA-512 of "previous hash \n line text", recomputed here. The text must name this line's own number. */
export function lineHashesOk(k: HashKernel, l: RecordLine): boolean {
  if (!HEX64.test(l.prev256) || !HEX64.test(l.h256) || !HEX128.test(l.prev512) || !HEX128.test(l.h512)) return false;
  if (typeof l.text !== "string" || !l.text.startsWith("anexo-cal-record-v1\n") || !l.text.includes(`\nseq=${l.seq}\n`)) return false;
  if (!k.sha512Bytes) return false;
  return k.sha256Bytes(enc.encode(`${l.prev256}\n${l.text}`)) === l.h256 && k.sha512Bytes(enc.encode(`${l.prev512}\n${l.text}`)) === l.h512;
}

/** RFC 9162 2.1.3.2, step for step (the leaf hash is sha256(0x00 || line hash), a node sha256(0x01 || left || right)). Any malformed input = false. */
export function inclusionOk(k: HashKernel, leaf: string, index: number, size: number, root: string, path: string[]): boolean {
  if (!HEX64.test(leaf) || !HEX64.test(root) || !Number.isInteger(index) || !Number.isInteger(size) || index < 0 || index >= size || !Array.isArray(path)) return false;
  let fn = index;
  let sn = size - 1;
  const leafBytes = hexToBytes(leaf);
  if (!leafBytes) return false;
  let r = hexToBytes(k.sha256Bytes(cat(new Uint8Array([0]), leafBytes)));
  if (!r) return false;
  for (const el of path) {
    if (!HEX64.test(el) || sn === 0) return false;
    const e = hexToBytes(el)!;
    if (fn % 2 === 1 || fn === sn) {
      r = hexToBytes(k.sha256Bytes(cat(new Uint8Array([1]), e, r)))!;
      if (fn % 2 === 0) {
        while (fn % 2 === 0 && fn !== 0) {
          fn = Math.floor(fn / 2);
          sn = Math.floor(sn / 2);
        }
      }
    } else {
      r = hexToBytes(k.sha256Bytes(cat(new Uint8Array([1]), r, e)))!;
    }
    fn = Math.floor(fn / 2);
    sn = Math.floor(sn / 2);
  }
  return sn === 0 && Array.from(r, (x) => x.toString(16).padStart(2, "0")).join("") === root;
}

/** RFC 9162 2.1.4.2: the tree of `first` lines this device saw is a prefix of the tree of `second` lines (nothing removed or rewritten since). */
export function consistencyOk(k: HashKernel, first: number, second: number, firstRoot: string, secondRoot: string, proof: string[]): boolean {
  if (!Number.isInteger(first) || !Number.isInteger(second) || first <= 0 || first >= second || !HEX64.test(firstRoot) || !HEX64.test(secondRoot)) return false;
  let path = Array.isArray(proof) ? [...proof] : [];
  if (path.length === 0 || path.some((p) => !HEX64.test(p))) return false;
  if ((first & (first - 1)) === 0) path = [firstRoot, ...path];
  let fn = first - 1;
  let sn = second - 1;
  while (fn % 2 === 1) {
    fn = Math.floor(fn / 2);
    sn = Math.floor(sn / 2);
  }
  let fr = hexToBytes(path[0]!)!;
  let sr = hexToBytes(path[0]!)!;
  for (let i = 1; i < path.length; i++) {
    const c = hexToBytes(path[i]!)!;
    if (sn === 0) return false;
    if (fn % 2 === 1 || fn === sn) {
      fr = hexToBytes(k.sha256Bytes(cat(new Uint8Array([1]), c, fr)))!;
      sr = hexToBytes(k.sha256Bytes(cat(new Uint8Array([1]), c, sr)))!;
      if (fn % 2 === 0) {
        while (fn % 2 === 0 && fn !== 0) {
          fn = Math.floor(fn / 2);
          sn = Math.floor(sn / 2);
        }
      }
    } else {
      sr = hexToBytes(k.sha256Bytes(cat(new Uint8Array([1]), sr, c)))!;
    }
    fn = Math.floor(fn / 2);
    sn = Math.floor(sn / 2);
  }
  const hx = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
  return hx(fr) === firstRoot && hx(sr) === secondRoot && sn === 0;
}

/** The head text the engine signs (equal to calrec_core head_text and SQL calendar_record_head_text249). */
export function headText(org: string, size: number, root: string, last512: string): string {
  return `${HEAD_DOMAIN}\n${org}\n${size}\n${root}\n${last512}`;
}

/** Ticks 3 and 4: BOTH signatures of the head (kernel answer@1, method STATEMENT), with the time inside the signature itself (a head is checked later too). */
export function headSignedOk(k: Pick<Kernel, "answerVerify">, keys: Pick<AnswerKeys, "edPub" | "pqPub">, head: NonNullable<RecordHead>): boolean {
  if (!head.sig || !HEX64.test(head.root) || head.nonce !== head.root.slice(0, 32) || head.path !== HEAD_PATH) return false;
  const lines = head.text.split("\n");
  if (lines.length !== 5 || lines[0] !== HEAD_DOMAIN || lines[2] !== String(head.tree_size) || lines[3] !== head.root || lines[4] !== head.last512) return false;
  const parts = head.sig.split(".");
  if (parts.length !== 5) return false;
  const ts = Number(parts[2]);
  if (!Number.isFinite(ts)) return false;
  return k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: HEAD_PATH, nonce: head.nonce, nowS: ts, skewS: 1, body: enc.encode(head.text), header: head.sig }) === 0;
}

/** All four ticks for one line, or none. */
export function receiptTicks(k: FullKernel, keys: Pick<AnswerKeys, "edPub" | "pqPub"> | null, line: RecordLine, receipt: Receipt): TickState {
  const fail = (reason: string): TickState => ({ ...NO_TICKS, reason });
  if (!keys) return fail("keys");
  if (!lineHashesOk(k, line)) return fail("hash");
  const head = receipt.head;
  if (!head) return fail("head");
  if (receipt.seq !== line.seq || receipt.leaf !== line.h256 || receipt.index !== line.seq - 1) return fail("line");
  if (receipt.tree_size !== head.tree_size || receipt.root !== head.root) return fail("head_moved");
  if (!inclusionOk(k, receipt.leaf, receipt.index, receipt.tree_size, receipt.root, receipt.path)) return fail("proof");
  if (!headSignedOk(k, keys, head)) return fail("signature");
  return { ed25519: true, mldsa: true, sha: true, device: true, reason: null };
}

/** Pick the plain words for a tick state. */
export function tickWords(t: TickState): string {
  if (t.device) return "Checked on this device";
  return "This record could not be checked. No tick is shown.";
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// the doors (Rust only; never a Bun fallback: the server refuses every other package)
// ------------------------------------------------------------------------------------------------------------------------------------------------
export function fetchRecord(eventId: string): Promise<RecordList> {
  return rpc<RecordList>("calendar.record.list", { event_id: eventId });
}
export function fetchReceipt(seq: number): Promise<Receipt> {
  return rpc<Receipt>("calendar.record.receipt", { seq });
}

/** Check one line on this device: fetch its receipt, then the four ticks with the kernel. Any failure on the way = no tick. */
export async function checkLine(line: RecordLine): Promise<TickState> {
  try {
    const [k, keys, receipt] = await Promise.all([getKernel(), statementKeys(), fetchReceipt(line.seq)]);
    if (!k) return { ...NO_TICKS, reason: "kernel" };
    return receiptTicks(k, keys, line, receipt);
  } catch {
    return { ...NO_TICKS, reason: "unreachable" };
  }
}

/** The receipt as a file the person keeps (JSON): the line, its proof and the signed head; anyone with the published keys can check it again later. */
export function receiptFile(org: string | null, line: RecordLine, receipt: Receipt): string {
  return JSON.stringify({ kind: "anexomail-meeting-receipt", version: 1, org, line, proof: { seq: receipt.seq, leaf: receipt.leaf, index: receipt.index, tree_size: receipt.tree_size, root: receipt.root, path: receipt.path }, head: receipt.head }, null, 2);
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// C5
// ------------------------------------------------------------------------------------------------------------------------------------------------
export type CostDept = { name: string; hours: number; cost: number; unpriced_hours: number };
export type CostReport = {
  from: string; to: string; currency: string;
  meetings: number; hours: number; cost: number; unpriced_hours: number;
  recurring_series: number; recurring_meetings: number; recurring_hours: number; recurring_cost: number;
  departments: CostDept[]; truncated: boolean;
};

export function fetchCostReport(from: Date, to: Date): Promise<CostReport> {
  return rpc<CostReport>("calendar.cost.report", { from: from.toISOString(), to: to.toISOString() });
}

/** The two ranges of the screen: this month, and the last three months (whole months, local time). */
export function costRange(which: "month" | "quarter", now: Date = new Date()): { from: Date; to: Date } {
  const to = new Date(now.getFullYear(), now.getMonth() + 1, 1);
  const from = which === "month" ? new Date(now.getFullYear(), now.getMonth(), 1) : new Date(now.getFullYear(), now.getMonth() - 2, 1);
  return { from, to };
}

/** One CSV cell: quoted, inner quotes doubled, and a cell that starts like a formula (= + - @, tab, carriage return) is made plain text (OWASP CSV injection). */
export function csvCell(v: string | number): string {
  let s = String(v);
  if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`;
  return `"${s.replace(/"/g, '""')}"`;
}

/** The CSV of the report: one row per department and a total row. Numbers as plain numbers, the currency named in the header. */
export function costCsv(r: CostReport): string {
  const head = ["Department", "Hours", `Cost (${r.currency})`, "Hours without a rate"].map(csvCell).join(",");
  const rows = r.departments.map((d) => [d.name, d.hours.toFixed(2), d.cost.toFixed(2), d.unpriced_hours.toFixed(2)].map(csvCell).join(","));
  const total = ["Whole company", r.hours.toFixed(2), r.cost.toFixed(2), r.unpriced_hours.toFixed(2)].map(csvCell).join(",");
  return [head, ...rows, total].join("\r\n") + "\r\n";
}

export function money(v: number, currency: string): string {
  try {
    return new Intl.NumberFormat("en-GB", { style: "currency", currency, maximumFractionDigits: 0 }).format(v);
  } catch {
    return `${currency} ${Math.round(v)}`;
  }
}
