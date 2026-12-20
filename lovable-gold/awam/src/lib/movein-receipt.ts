/**
 * Move-In M4 (AWAM only; his blueprint line "Har stage badalne par customer ko Ed25519 aur ML-DSA-65 se sign ki hui raseed"; 21 Dec 2026).
 * Every step change of the customer's own move is one line of the E253 chain. A receipt of a step is checked HERE, on this device, with the Rust WASM kernel:
 *   1. the line's own text, chained to the line before it, hashes to the SHA-256 AND the SHA-512 the database wrote;
 *   2. the RFC 9162 inclusion proof leads from that line to the root of the chain;
 *   3. the head (size, root, last SHA-512) carries BOTH signatures of the engine's published keys (Ed25519 AND ML-DSA-65; kernel answer@1, method STATEMENT),
 *      and its size and root are the ones of the proof.
 * One failed check = no tick at all (his word). Every answer itself also travelled the signed road (both signatures, the HMAC, the SHA-256 + SHA-512 seal).
 * No package limit: every customer of a Move-In, whatever his plan, gets these receipts.
 */
import { useQuery } from "@tanstack/react-query";

import { rpc } from "@/lib/rpc";
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";
import { inclusionOk } from "@/lib/meeting-record";

export const MOVEIN_HEAD_PATH = "/receipt/movein.head";
export const MOVEIN_HEAD_DOMAIN = "anexo-movein-head-v1";
export const STAGE_DOMAIN = "anexo-movein-stage-v1";

export type StageLine = {
  seq: number; kind: "opened" | "changed" | "snapshot"; step: number; title: string | null; from: string | null; to: string; at: string;
  text: string; prev256: string; h256: string; prev512: string; h512: string;
};
export type MoveinHead = { chain: string; tree_size: number; root: string; last512: string; text: string; sig: string | null; nonce?: string; path?: string } | null;
export type StageList = { lines: StageLine[]; gaps: number; head: MoveinHead };
export type StageReceipt = { seq: number; leaf: string; index: number; tree_size: number; root: string; path: string[]; head: MoveinHead };
export type ReceiptCheck = { ok: boolean; reason: string | null };

const enc = new TextEncoder();
const HEX64 = /^[0-9a-f]{64}$/;
const HEX128 = /^[0-9a-f]{128}$/;

type HashKernel = Pick<Kernel, "sha256Bytes"> & Partial<Pick<Kernel, "sha512Bytes">>;
type FullKernel = HashKernel & Pick<Kernel, "answerVerify">;

/** The canonical text of a stage line (equal to SQL movein_stage_text253). */
export function stageText(seq: number, deal: string, kind: string, step: number, from: string | null, to: string, at: string): string {
  return [STAGE_DOMAIN, `seq=${seq}`, `deal=${deal}`, `kind=${kind}`, `step=${step}`, `from=${from ?? "-"}`, `to=${to}`, `at=${at}`].join("\n");
}

/** The head text the engine signs (equal to SQL movein_head_text253 and b5_core movein_head_text). */
export function headText(chain: string, size: number, root: string, last512: string): string {
  return `${MOVEIN_HEAD_DOMAIN}\n${chain}\n${size}\n${root}\n${last512}`;
}

/** Check 1: the line text is rebuilt here from its own fields (it must name this deal and this line), then SHA-256 AND SHA-512 of "previous \n text". */
export function stageLineOk(k: HashKernel, deal: string, l: StageLine): boolean {
  if (!HEX64.test(l.prev256) || !HEX64.test(l.h256) || !HEX128.test(l.prev512) || !HEX128.test(l.h512) || !k.sha512Bytes) return false;
  if (l.text !== stageText(l.seq, deal, l.kind, l.step, l.from, l.to, l.at)) return false;
  return k.sha256Bytes(enc.encode(`${l.prev256}\n${l.text}`)) === l.h256 && k.sha512Bytes(enc.encode(`${l.prev512}\n${l.text}`)) === l.h512;
}

/** Check 3: BOTH signatures of the head (kernel answer@1, method STATEMENT), with the time inside the signature itself (a receipt is checked later too). */
export function moveinHeadSignedOk(k: Pick<Kernel, "answerVerify">, keys: Pick<AnswerKeys, "edPub" | "pqPub">, chain: string, head: NonNullable<MoveinHead>): boolean {
  if (!head.sig || !HEX64.test(head.root) || !HEX128.test(head.last512) || head.chain !== chain) return false;
  if (head.text !== headText(chain, head.tree_size, head.root, head.last512)) return false;
  const parts = head.sig.split(".");
  if (parts.length !== 5) return false;
  const ts = Number(parts[2]);
  if (!Number.isFinite(ts)) return false;
  return k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: MOVEIN_HEAD_PATH, nonce: head.root.slice(0, 32), nowS: ts, skewS: 1, body: enc.encode(head.text), header: head.sig }) === 0;
}

/** All checks of one step, or none. */
export function stageReceiptCheck(k: FullKernel, keys: Pick<AnswerKeys, "edPub" | "pqPub"> | null, deal: string, line: StageLine, r: StageReceipt): ReceiptCheck {
  const fail = (reason: string): ReceiptCheck => ({ ok: false, reason });
  if (!keys) return fail("keys");
  if (!stageLineOk(k, deal, line)) return fail("hash");
  const head = r.head;
  if (!head) return fail("head");
  if (r.seq !== line.seq || r.leaf !== line.h256 || r.index !== line.seq - 1) return fail("line");
  if (r.tree_size !== head.tree_size || r.root !== head.root || r.tree_size < line.seq) return fail("head_moved");
  if (!inclusionOk(k, r.leaf, r.index, r.tree_size, r.root, r.path)) return fail("proof");
  if (!moveinHeadSignedOk(k, keys, "stage", head)) return fail("signature");
  return { ok: true, reason: null };
}

export function receiptWords(c: ReceiptCheck | null): string {
  if (!c) return "Checking...";
  if (c.ok) return "Signed receipt checked on this device";
  if (c.reason === "not_signed_yet") return "This receipt is being signed. Please try again in a moment.";
  return "This receipt could not be checked. No tick is shown.";
}

/** The plain words of one line (no technology word). */
export function stageLineWords(l: StageLine): string {
  const title = l.title ?? l.to;
  if (l.kind === "opened") return `Move booked: ${title}`;
  if (l.kind === "snapshot") return `Step recorded: ${title}`;
  return title;
}

export function stageListUsable(v: unknown): v is StageList {
  if (!v || typeof v !== "object") return false;
  const x = v as StageList;
  return Array.isArray(x.lines) && x.lines.every((l) => l && Number.isInteger(l.seq) && typeof l.to === "string" && typeof l.text === "string");
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// the doors (engine only, on the signed road; never another road)
// ------------------------------------------------------------------------------------------------------------------------------------------------
export function useMoveInReceipts(dealId: string | undefined) {
  return useQuery({
    queryKey: ["movein", "receipts", dealId],
    enabled: !!dealId,
    queryFn: () => rpc<StageList>("movein.receipts", { id: dealId }),
    staleTime: 30_000,
  });
}

export function fetchStageReceipt(dealId: string, seq: number): Promise<StageReceipt> {
  return rpc<StageReceipt>("movein.receipt", { id: dealId, chain: "stage", seq });
}

/** Check one step on this device: fetch its receipt, then every check with the kernel. Any failure on the way = no tick. */
export async function checkStage(dealId: string, line: StageLine): Promise<ReceiptCheck> {
  try {
    const [k, keys, r] = await Promise.all([getKernel(), statementKeys(), fetchStageReceipt(dealId, line.seq)]);
    if (!k) return { ok: false, reason: "kernel" };
    return stageReceiptCheck(k, keys, dealId, line, r);
  } catch (e) {
    const code = (e as { code?: string })?.code;
    return { ok: false, reason: code === "not_signed_yet" ? "not_signed_yet" : "unreachable" };
  }
}

/** The receipt as a file the customer keeps (JSON): the line, its proof and the signed head; anyone with the published keys can check it again later. */
export function stageReceiptFile(dealId: string, line: StageLine, r: StageReceipt): string {
  return JSON.stringify({ kind: "anexomail-move-in-receipt", version: 1, deal: dealId, line,
    proof: { seq: r.seq, leaf: r.leaf, index: r.index, tree_size: r.tree_size, root: r.root, path: r.path }, head: r.head }, null, 2);
}
