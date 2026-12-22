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
 *   6. A NEW DEVICE (or a private window) has no kept head. It starts from the SECOND chain (SQL E259, his word 22 Dec 08:02): the signed seal of a head on the
 *      E225 system ledger. The kernel checks both signatures of the seal, recomputes the ledger line to its SHA-256 AND SHA-512, sees that the line names this
 *      company, this size, this root and this head, and (when the seal is of an older head) checks the RFC 9162 proof up to the head shown. Only then the head is
 *      kept. A failed seal = no tick. NO DOWNGRADE: a new device that is given no seal at all shows no tick either ("being checked, try again"), so a server
 *      can not skip the second chain by simply not answering; the engine seals a head on the spot, so the wait is one more look.
 * One failed check = no tick. The door is engine only (server/rust/dnsauth_glue.rs); the answer itself also travels the signed mail. road.
 */
import { rpc } from "@/lib/rpc";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";
import { statementKeys, type AnswerKeys } from "@/lib/answer-verify";
import { consistencyOk, inclusionOk } from "@/lib/meeting-record";

export const COMPANY_HEAD_PATH = "/company-account-head";
export const COMPANY_SEAL_PATH = "/company-head-seal";
export const COMPANY_SEAL_DOMAIN = "anexo-company-head-seal-v1";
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
export type ReceiptCheck = { ok: boolean; reason: string | null; witness: "first_look" | "sealed" | "same" | "grown" | null };
/** The answer of mail.company.seal (SQL company_seal_bootstrap259). */
export type SealStart = {
  ok: boolean; reason?: string; org_id: string; same: boolean; proof: string[]; head: { tree_size: number; root: string };
  seal: { tree_size: number; root: string; head512: string; org256: string; sig: string; kid: string; nonce: string; path: string; text: string };
  ledger: { seq: number; kind: string; prev_hash: string | null; hash: string; prev_hash512: string | null; hash512: string; text256: string; text512: string };
};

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

/** The seal statement the engine signs (equal to SQL company_seal_text259 and dnsauth_core company_seal_text). */
export function companySealText(org: string, size: number, root: string, head512: string, seq: number, hash: string, hash512: string): string {
  return `${COMPANY_SEAL_DOMAIN}\n${org}\n${size}\n${root}\n${head512}\n${seq}\n${hash}\n${hash512}`;
}

/** Check 6 (a new device): the head shown is tied to a signed seal on the E225 system ledger. Every check, or false. */
export function companySealOk(k: FullKernel, keys: Pick<AnswerKeys, "edPub" | "pqPub" | "kid"> | null, r: CompanyReceipt, s: SealStart | null, nowS: number): boolean {
  if (!keys || !s || s.ok !== true || !k.sha512Bytes || !s.seal || !s.ledger || !s.head) return false;
  const { seal, ledger } = s;
  const h = r.head;
  if (s.org_id !== r.org_id || s.head.tree_size !== h.tree_size || s.head.root !== h.root) return false;
  if (!Number.isInteger(seal.tree_size) || seal.tree_size < 1 || seal.tree_size > h.tree_size || !HEX64.test(seal.root) || !HEX128.test(seal.head512)) return false;
  if (!Number.isInteger(ledger.seq) || ledger.seq < 1 || ledger.kind !== "company.head.seal" || !HEX64.test(ledger.hash) || !HEX128.test(ledger.hash512)) return false;
  // the seal statement: fixed text, path, nonce, BOTH signatures of this server's key, never from the future
  if (seal.path !== COMPANY_SEAL_PATH || seal.nonce !== ledger.hash.slice(0, 32)) return false;
  if (seal.text !== companySealText(r.org_id, seal.tree_size, seal.root, seal.head512, ledger.seq, ledger.hash, ledger.hash512)) return false;
  const parts = (seal.sig ?? "").split(".");
  if (parts.length !== 5 || parts[0] !== "v1" || parts[1] !== keys.kid || parts[1] !== seal.kid || !DEC.test(parts[2] ?? "")) return false;
  const ts = Number(parts[2]);
  if (ts > nowS + FUTURE_SKEW_S) return false;
  if (k.answerVerify({ edPub: keys.edPub, pqPub: keys.pqPub, method: "STATEMENT", path: COMPANY_SEAL_PATH, nonce: seal.nonce, nowS: ts, skewS: 1, body: enc.encode(seal.text), header: seal.sig }) !== 0) return false;
  // the E225 line itself: SHA-256 AND SHA-512 recomputed here, the same line under both, and it names THIS company, size, root and head
  const prev = ledger.prev_hash ?? "";
  if (typeof ledger.text256 !== "string" || !ledger.text256.startsWith(`${prev}|${ledger.seq}|company.head.seal|E259|`)) return false;
  if (ledger.text512 !== `${ledger.prev_hash512 ?? ""}${ledger.text256.slice(prev.length)}`) return false;
  if (k.sha256Bytes(enc.encode(ledger.text256)) !== ledger.hash || k.sha512Bytes(enc.encode(ledger.text512)) !== ledger.hash512) return false;
  const t = ledger.text256;
  if (!t.includes(`"root": "${seal.root}"`) || !t.includes(`"size": ${seal.tree_size},`) || !t.includes(`"head512": "${seal.head512}"`)) return false;
  if (!t.includes(`"org256": "${k.sha256Bytes(enc.encode(r.org_id))}"`)) return false;
  // from the sealed head to the head shown
  if (seal.tree_size === h.tree_size) return seal.root === h.root && seal.head512 === h.head512;
  return consistencyOk(k, seal.tree_size, h.tree_size, seal.root, h.root, s.proof);
}

/** Check 5: the head this device saw before is a prefix of the head it sees now. */
export function witnessOk(k: FullKernel, seen: SeenHead, r: CompanyReceipt, w: WitnessProof | null): "same" | "grown" | null {
  const h = r.head;
  if (seen.size === h.tree_size) return seen.root === h.root ? "same" : null;
  if (seen.size > h.tree_size || !w || w.ok !== true || w.first !== seen.size || w.second !== h.tree_size || w.first_root !== seen.root || w.second_root !== h.root) return null;
  return consistencyOk(k, w.first, w.second, w.first_root, w.second_root, w.proof) ? "grown" : null;
}

/** Every check, or none. `seen` = the head this device kept from last time (null on the first look). */
export function companyReceiptCheck(
  k: FullKernel, keys: Pick<AnswerKeys, "edPub" | "pqPub" | "kid"> | null, setupId: string, r: CompanyReceipt, nowS: number, seen: SeenHead | null, w: WitnessProof | null, seal: SealStart | null = null,
): ReceiptCheck {
  const fail = (reason: string): ReceiptCheck => ({ ok: false, reason, witness: null });
  if (!r || r.ok !== true) return fail(r?.reason === "not_signed_yet" ? "not_signed_yet" : "line");
  if (!keys) return fail("keys");
  if (!companyLineOk(k, setupId, r)) return fail("hash");
  if (!inclusionOk(k, r.h256, r.index, r.head?.tree_size, r.head?.root, r.path)) return fail("proof");
  if (!companyHeadOk(k, keys, r, nowS)) return fail("signature");
  if (!seen) {
    // a new device: a seal that is shown must hold; only a server that has no seal yet (before E259) leaves an honest first look
    if (seal && seal.ok === true) return companySealOk(k, keys, r, seal, nowS) ? { ok: true, reason: null, witness: "sealed" } : fail("seal");
    return { ok: true, reason: null, witness: "first_look" };
  }
  const wit = witnessOk(k, seen, r, w);
  if (!wit) return fail("history");
  return { ok: true, reason: null, witness: wit };
}

/** NO DOWNGRADE (his word 22 Dec 08:14: every loophole fixed): on a device without a kept head, a receipt counts only when the seal on the system ledger held. */
export function requireSeal(c: ReceiptCheck, seen: SeenHead | null): ReceiptCheck {
  return c.ok && !seen && c.witness !== "sealed" ? { ok: false, reason: "unsealed", witness: null } : c;
}

export function companyReceiptWords(c: ReceiptCheck | null): string {
  if (!c) return "Checking the signed receipt...";
  if (c.ok && c.witness === "sealed") return "Signed receipt checked on this device and against the system ledger";
  if (c.ok) return c.witness === "grown" || c.witness === "same" ? "Signed receipt checked on this device. Nothing was changed since your last visit." : "Signed receipt checked on this device";
  if (c.reason === "unsealed") return "The receipt is being checked against the system ledger. Please try again in a moment.";
  if (c.reason === "seal") return "The receipt does not match the system ledger. No tick is shown. Write to resolved@anexomail.com";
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
export function fetchSealStart(size: number): Promise<SealStart> {
  return rpc<SealStart>("mail.company.seal", { size: String(size) });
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
    // a new device starts from the seal on the system ledger; no seal = no tick (requireSeal), never a silent first look
    const seal = seen ? null : await fetchSealStart(receipt.head.tree_size).catch(() => null);
    const check = requireSeal(companyReceiptCheck(k, keys, setupId, receipt, Math.floor(Date.now() / 1000), seen, w, seal), seen);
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
