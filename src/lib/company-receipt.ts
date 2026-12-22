/**
 * The signed receipt of a company account (P9 AW-ONB S1, SQL E258, 22 Dec 2026; his words: "CRPTOGRAPHY ... MUST AND MANDATORY").
 * Every company account made through the form is one line of the company's own chain (SQL E257). The receipt is checked HERE, on this device,
 * with the Rust WASM kernel, before a tick is shown:
 *   1. the line names this company account and this address (SHA-256 AND SHA-512 of the address are inside the signed line) and, chained to the
 *      line before it, hashes to the SHA-256 AND the SHA-512 the database wrote;
 *   2. the RFC 9162 inclusion proof leads from that line to the root of the SIGNED head;
 *   3. the head text is exactly the fixed text, and its SHA-512 is the one stored beside it;
 *   4. the head carries BOTH signatures of the engine (Ed25519 AND ML-DSA-65, kernel answer@1, method STATEMENT, path /company-account-head);
 *      one alone is never enough (the rule of RFC 10073 for this pair), and a signature dated in the future is refused (C2SP tlog-cosignature);
 *   5. THIS DEVICE IS A WITNESS: it keeps the newest head it checked; next time it asks the RFC 9162 consistency proof from that head to the
 *      newer one, so it sees for itself that nothing was removed or rewritten in between. A server that shows a SHORTER chain is refused.
 * One failed check = no tick. The door is engine only (server/rust/dnsauth_glue.rs); the answer itself also travels the signed mail. road.
 */
import { rpc } from "@/lib/rpc";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { consistencyOk, inclusionOk } from "@/lib/meeting-record";

export const COMPANY_HEAD_PATH = "/company-account-head";
export const COMPANY_HEAD_DOMAIN = "anexo-company-account-head-v1";
export const COMPANY_LINE_DOMAIN = "anexo-company-account-ledger-v1";
/** A signature may be at most this many seconds ahead of this device's clock. */
export const FUTURE_SKEW_S = 300;

export type CompanyReceipt = {
  ok: boolean; reason?: string; setup_id: string; org_id: string; address: string; seq: number; index: number; alg?: string; rule?: string;
  text: string; prev256: string; h256: string; prev512: string; h512: string; path: string[];
  head: { tree_size: number; root: string; last512: string; sig: string; nonce: string; path: string; text: string; head512: string; kid: string; key_retired?: boolean; checkpoint?: string; at?: string };
};
export type WitnessProof = { ok: boolean; reason?: string; same?: boolean; first: number; second: number; first_root: string; second_root: string; proof: string[] };
export type SeenHead = { size: number; root: string };
export type ReceiptCheck = { ok: boolean; reason: string | null; witness: "first_look" | "same" | "grown" | null };

const enc = new TextEncoder();
const HEX64 = /^[0-9a-f]{64}$/;
const HEX128 = /^[0-9a-f]{128}$/;
const KID = /^[0-9a-f]{16}$/;
const DEC = /^[1-9][0-9]{0,14}$/;

type FullKernel = Pick<Kernel, "sha256Bytes" | "answerVerify"> & Partial<Pick<Kernel, "sha512Bytes">>;

/** The head text the engine signs (equal to SQL company_head_text258 and dnsauth_core company_head_text). */
export function companyHeadText(org: string, size: number, root: string, last512: string): string {
  return `${COMPANY_HEAD_DOMAIN}\n${org}\n${size}\n${root}\n${last512}`;
}

/** Check 1: the line is the "account.created" line of THIS company account, carries the hashes of THIS address, and recomputes to both hashes. */
export function companyLineOk(k: FullKernel, setupId: string, r: CompanyReceipt): boolean {
  if (!HEX64.test(r.prev256) || !HEX64.test(r.h256) || !HEX128.test(r.prev512) || !HEX128.test(r.h512) || !k.sha512Bytes) return false;
  if (r.setup_id !== setupId || !Number.isInteger(r.seq) || r.seq < 1 || r.index !== r.seq - 1) return false;
  if (typeof r.text !== "string" || !r.text.startsWith(`${COMPANY_LINE_DOMAIN}\n${r.org_id}\n${r.seq}\naccount.created\n${setupId}\n`)) return false;
  if (typeof r.address !== "string" || !r.address.includes("@")) return false;
  const a = enc.encode(r.address);
  if (!r.text.includes(`"addr256": "${k.sha256Bytes(a)}"`) || !r.text.includes(`"addr512": "${k.sha512Bytes(a)}"`)) return false;
  return k.sha256Bytes(enc.encode(`${r.prev256}\n${r.text}`)) === r.h256 && k.sha512Bytes(enc.encode(`${r.prev512}\n${r.text}`)) === r.h512;
}

/** Checks 3 and 4: the fixed head text, its SHA-512, and BOTH signatures; never a signature from the future. */
export function companyHeadOk(k: FullKernel, keys: Pick<AnswerKeys, "edPub" | "pqPub" | "kid"> | null, r: CompanyReceipt, nowS: number): boolean {
  const h = r.head;
  if (!keys || !h || !k.sha512Bytes || !HEX64.test(h.root) || !HEX128.test(h.last512) || h.path !== COMPANY_HEAD_PATH || h.nonce !== h.root.slice(0, 32)) return false;
  if (!Number.isInteger(h.tree_size) || h.tree_size < r.seq) return false;
  if (h.text !== companyHeadText(r.org_id, h.tree_size, h.root, h.last512)) return false;
  if (k.sha512Bytes(enc.encode(h.text)) !== h.head512) return false;
  const parts = (h.sig ?? "").split(".");
  if (parts.length !== 5 || parts[0] !== "v1" || !KID.test(parts[1] ?? "") || parts[1] !== h.kid || parts[1] !== keys.kid || !DEC.test(parts[2] ?? "")) return false;
  const ts = Number(parts[2]);
  if (ts > nowS + FUTURE_SKEW_S) return false;
  return k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: COMPANY_HEAD_PATH, nonce: h.nonce, nowS: ts, skewS: 1, body: enc.encode(h.text), header: h.sig }) === 0;
}

/** Check 5: the head this device saw before is a prefix of the head it sees now. */
export function witnessOk(k: FullKernel, seen: SeenHead, r: CompanyReceipt, w: WitnessProof | null): "same" | "grown" | null {
  const h = r.head;
  if (seen.size === h.tree_size) return seen.root === h.root ? "same" : null;
  if (seen.size > h.tree_size || !w || w.ok !== true || w.first !== seen.size || w.second !== h.tree_size || w.first_root !== seen.root || w.second_root !== h.root) return null;
  return consistencyOk(k, w.first, w.second, w.first_root, w.second_root, w.proof) ? "grown" : null;
}

/** Every check, or none. `seen` = the head this device kept from last time (null on the first look). */
export function companyReceiptCheck(k: FullKernel, keys: Pick<AnswerKeys, "edPub" | "pqPub" | "kid"> | null, setupId: string, r: CompanyReceipt, nowS: number, seen: SeenHead | null, w: WitnessProof | null): ReceiptCheck {
  const fail = (reason: string): ReceiptCheck => ({ ok: false, reason, witness: null });
  if (!r || r.ok !== true) return fail(r?.reason === "not_signed_yet" ? "not_signed_yet" : "line");
  if (!keys) return fail("keys");
  if (!companyLineOk(k, setupId, r)) return fail("hash");
  if (!inclusionOk(k, r.h256, r.index, r.head?.tree_size, r.head?.root, r.path)) return fail("proof");
  if (!companyHeadOk(k, keys, r, nowS)) return fail("signature");
  if (!seen) return { ok: true, reason: null, witness: "first_look" };
  const wit = witnessOk(k, seen, r, w);
  if (!wit) return fail("history");
  return { ok: true, reason: null, witness: wit };
}

export function companyReceiptWords(c: ReceiptCheck | null): string {
  if (!c) return "Checking the signed receipt...";
  if (c.ok) return c.witness === "grown" || c.witness === "same" ? "Signed receipt checked on this device. Nothing was changed since your last visit." : "Signed receipt checked on this device";
  if (c.reason === "not_signed_yet") return "The receipt is being signed. Please try again in a moment.";
  if (c.reason === "history") return "The record on the server does not continue the one this device saw before. No tick is shown. Write to resolved@anexomail.com";
  return "This receipt could not be checked. No tick is shown.";
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// what this device saw (a per-browser convenience; without it every look is a first look, never an error)
// ------------------------------------------------------------------------------------------------------------------------------------------------
const seenKey = (org: string) => `ax.company.head.${org}`;
export function readSeen(org: string, store: Pick<Storage, "getItem"> | null = safeStore()): SeenHead | null {
  try {
    const v = JSON.parse(store?.getItem(seenKey(org)) ?? "null") as SeenHead | null;
    return v && Number.isInteger(v.size) && v.size >= 1 && HEX64.test(v.root) ? v : null;
  } catch {
    return null;
  }
}
export function writeSeen(org: string, head: SeenHead, store: Pick<Storage, "setItem"> | null = safeStore()): void {
  try {
    store?.setItem(seenKey(org), JSON.stringify({ size: head.size, root: head.root }));
  } catch {
    /* a browser without storage simply starts fresh next time */
  }
}
function safeStore(): Storage | null {
  try {
    return typeof localStorage === "undefined" ? null : localStorage;
  } catch {
    return null;
  }
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// the doors (engine only, on the signed road; never another road)
// ------------------------------------------------------------------------------------------------------------------------------------------------
export function fetchCompanyReceipt(setup_id: string): Promise<CompanyReceipt> {
  return rpc<CompanyReceipt>("mail.company.receipt", { setup_id });
}
export function fetchWitness(seen_size: number): Promise<WitnessProof> {
  return rpc<WitnessProof>("mail.company.witness", { seen_size: String(seen_size) });
}

/** Fetch and check one receipt; a passed check moves this device's kept head forward. Any failure on the way = no tick. */
export async function checkCompanyReceipt(setupId: string): Promise<{ check: ReceiptCheck; receipt: CompanyReceipt | null }> {
  try {
    const [k, keys, receipt] = await Promise.all([getKernel(), statementKeys(), fetchCompanyReceipt(setupId)]);
    if (!k) return { check: { ok: false, reason: "kernel", witness: null }, receipt: null };
    if (receipt?.ok !== true) return { check: { ok: false, reason: receipt?.reason === "not_signed_yet" ? "not_signed_yet" : "line", witness: null }, receipt: null };
    const seen = readSeen(receipt.org_id);
    let w: WitnessProof | null = null;
    if (seen && seen.size < receipt.head.tree_size) w = await fetchWitness(seen.size);
    const check = companyReceiptCheck(k, keys, setupId, receipt, Math.floor(Date.now() / 1000), seen, w);
    if (check.ok) writeSeen(receipt.org_id, { size: receipt.head.tree_size, root: receipt.head.root });
    return { check, receipt };
  } catch {
    return { check: { ok: false, reason: "unreachable", witness: null }, receipt: null };
  }
}

/** The receipt as text the person can keep (JSON): the line, its proof, the signed head and the public checkpoint; checkable later with the published keys. */
export function companyReceiptFile(r: CompanyReceipt): string {
  return JSON.stringify({ kind: "anexomail-company-account-receipt", version: 1, alg: "ed25519+ml-dsa-65", rule: "both_must_verify", org: r.org_id, setup: r.setup_id, address: r.address,
    line: { seq: r.seq, text: r.text, prev256: r.prev256, h256: r.h256, prev512: r.prev512, h512: r.h512 }, proof: { index: r.index, tree_size: r.head.tree_size, root: r.head.root, path: r.path }, head: r.head }, null, 2);
}
