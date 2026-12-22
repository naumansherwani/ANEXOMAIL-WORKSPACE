/**
 * Payment receipts (AWAM, every package; his 21 Dec 2026 words "YEH PURI JITNE PACKAGES UN KI RASEED KE LIYE BANAO POLAR SE CONNECTED DIRECTLY RAKHO";
 * SQL E250 section 7c). Every payment the Polar engine switched on (and every refund) is one line of the E250 chain. A receipt is checked HERE, on this
 * device, with the Rust WASM kernel, before a tick is shown:
 *   1. the line text belongs to this payment and, chained to the line before it, hashes to the SHA-256 AND the SHA-512 the database wrote;
 *   2. the RFC 9162 inclusion proof leads from that line to the root of the SIGNED head;
 *   3. the head (size, root, SHA-512 of the last line) carries BOTH signatures of the Polar engine's own key (Ed25519 AND ML-DSA-65, kernel answer@1,
 *      method STATEMENT, path /polar/billing-head); the key id is recomputed by the kernel from the two public keys.
 * One failed check = no tick (his word). The answer itself also travelled the signed road (awam keys, HMAC, SHA-256 + SHA-512 seal), which vouches for
 * the Polar key it carries. Web search 21 Dec 2026: the IETF open purchase receipts draft (Aug 2026) uses the same hybrid rule, Ed25519 AND ML-DSA-65,
 * both must verify, offline against the issuer's published keys; WebCrypto ML-DSA is in one browser engine only (Chrome guide), so the kernel checks it.
 */
import { useQuery } from "@tanstack/react-query";

import { rpc } from "@/lib/rpc";
import { getKernel } from "@/lib/kernel/boot";
import type { Kernel } from "@/lib/kernel/kernel";
import { inclusionOk } from "@/lib/meeting-record";

export const POLAR_HEAD_PATH = "/polar/billing-head";

export type PaymentRow = {
  intent: string; seq: number; kind: "confirm" | "refund"; purchase: string | null; plan: string | null; band: string | null; billing_cycle: string | null;
  amount: number | string | null; currency: string | null; at: string; refund_kind: string | null; refund_minor: number | null; signed: boolean;
};
export type PaymentReceipt = {
  ok: true; intent: string; seq: number; kind: string; at: string; text: string; prev256: string; h256: string; prev512: string; h512: string; index: number; path: string[];
  head: { tree_size: number; root: string; last512: string; sig: string; at: string; path: string; nonce: string; body: string };
  key: { kid: string; ed25519: string; ml_dsa_65: string; retired: boolean };
};
export type PaymentCheck = { ok: boolean; reason: string | null };

const enc = new TextEncoder();
const HEX64 = /^[0-9a-f]{64}$/;
const HEX128 = /^[0-9a-f]{128}$/;
const KID = /^[0-9a-f]{16}$/;

type FullKernel = Pick<Kernel, "sha256Bytes" | "answerVerify"> & Partial<Pick<Kernel, "sha512Bytes">>;

export function b64urlBytes(s: string): Uint8Array | null {
  if (!/^[A-Za-z0-9_-]*$/.test(s) || s.length % 4 === 1) return null;
  try {
    const pad = "=".repeat((4 - (s.length % 4)) % 4);
    const bin = atob(s.replace(/-/g, "+").replace(/_/g, "/") + pad);
    return Uint8Array.from(bin, (c) => c.charCodeAt(0));
  } catch {
    return null;
  }
}

/** The head body the Polar engine signs (equal to journal.rs sign_db_head, billx_core polar_head_body and E250 billing_paid_receipt_for250). */
export function polarHeadBody(size: number, root: string, last512: string): string {
  return `${size}\n${root}\n${last512}`;
}

/** Check 1: the line names this payment and recomputes to both hashes. */
export function paymentLineOk(k: FullKernel, intent: string, r: PaymentReceipt): boolean {
  if (!HEX64.test(r.prev256) || !HEX64.test(r.h256) || !HEX128.test(r.prev512) || !HEX128.test(r.h512) || !k.sha512Bytes) return false;
  if (!r.text.startsWith(`E250|${r.seq}|${intent}|${r.kind}|`) || r.intent !== intent) return false;
  return k.sha256Bytes(enc.encode(`${r.prev256}\n${r.text}`)) === r.h256 && k.sha512Bytes(enc.encode(`${r.prev512}\n${r.text}`)) === r.h512;
}

/** Check 3: BOTH signatures of the head with the Polar engine's key (the time inside the signature itself; a receipt is checked later too). */
export function polarHeadSignedOk(k: Pick<Kernel, "answerVerify">, r: PaymentReceipt): boolean {
  const h = r.head;
  if (!h || !HEX64.test(h.root) || !HEX128.test(h.last512) || h.path !== POLAR_HEAD_PATH || h.nonce !== h.root.slice(0, 32)) return false;
  if (h.body !== polarHeadBody(h.tree_size, h.root, h.last512)) return false;
  const parts = (h.sig ?? "").split(".");
  if (parts.length !== 5 || parts[0] !== "v1" || !KID.test(r.key?.kid ?? "") || parts[1] !== r.key.kid) return false;
  const ts = Number(parts[2]);
  const edPub = b64urlBytes(r.key.ed25519);
  const pqPub = b64urlBytes(r.key.ml_dsa_65);
  if (!Number.isFinite(ts) || !edPub || edPub.length !== 32 || !pqPub || pqPub.length !== 1952) return false;
  return k.answerVerify({ edPub, pqPub, method: "STATEMENT", path: POLAR_HEAD_PATH, nonce: h.nonce, nowS: ts, skewS: 1, body: enc.encode(h.body), header: h.sig }) === 0;
}

/** Every check, or none. */
export function paymentReceiptCheck(k: FullKernel, intent: string, seq: number, r: PaymentReceipt): PaymentCheck {
  const fail = (reason: string): PaymentCheck => ({ ok: false, reason });
  if (!r || r.ok !== true || r.seq !== seq || r.index !== seq - 1) return fail("line");
  if (!paymentLineOk(k, intent, r)) return fail("hash");
  if (!r.head || r.head.tree_size < seq) return fail("head");
  if (!inclusionOk(k, r.h256, r.index, r.head.tree_size, r.head.root, r.path)) return fail("proof");
  if (!polarHeadSignedOk(k, r)) return fail("signature");
  return { ok: true, reason: null };
}

export function paymentCheckWords(c: PaymentCheck | null): string {
  if (!c) return "Checking...";
  if (c.ok) return "Signed receipt checked on this device";
  if (c.reason === "not_signed_yet") return "This receipt is being signed. Please try again in a moment.";
  return "This receipt could not be checked. No tick is shown.";
}

/** Plain words for one payment line (no technology word). */
export function paymentRowWords(r: PaymentRow): string {
  const what = r.plan ? r.plan.replace(/_/g, " ").replace(/\b\w/g, (c) => c.toUpperCase()) : r.purchase === "movein" ? "Managed Migration to Anexomail" : "Payment";
  if (r.kind === "refund") return `${r.refund_kind === "chargeback" ? "Chargeback" : "Refund"} recorded: ${what}`;
  return `Payment received: ${what}`;
}

export function paymentRowsUsable(v: unknown): v is { receipts: PaymentRow[] } {
  if (!v || typeof v !== "object") return false;
  const x = v as { receipts?: unknown };
  return Array.isArray(x.receipts) && x.receipts.every((r) => !!r && typeof (r as PaymentRow).intent === "string" && Number.isInteger((r as PaymentRow).seq));
}

// ------------------------------------------------------------------------------------------------------------------------------------------------
// the doors (engine only, on the signed road; never another road)
// ------------------------------------------------------------------------------------------------------------------------------------------------
export function usePaymentReceipts() {
  return useQuery({ queryKey: ["billing", "receipts"], queryFn: () => rpc<{ receipts: PaymentRow[] }>("billing.receipts", {}), staleTime: 30_000 });
}

export function fetchPaymentReceipt(intent: string, seq: number): Promise<PaymentReceipt> {
  return rpc<PaymentReceipt>("billing.receipt", { intent, seq });
}

export async function checkPayment(row: PaymentRow): Promise<{ check: PaymentCheck; receipt: PaymentReceipt | null }> {
  try {
    const [k, r] = await Promise.all([getKernel(), fetchPaymentReceipt(row.intent, row.seq)]);
    if (!k) return { check: { ok: false, reason: "kernel" }, receipt: null };
    return { check: paymentReceiptCheck(k, row.intent, row.seq, r), receipt: r };
  } catch (e) {
    const code = (e as { code?: string })?.code;
    return { check: { ok: false, reason: code === "not_signed_yet" ? "not_signed_yet" : "unreachable" }, receipt: null };
  }
}

/** The receipt as a file the customer keeps (JSON); anyone with the published key in it can check it again later. */
export function paymentReceiptFile(r: PaymentReceipt): string {
  return JSON.stringify({ kind: "anexomail-payment-receipt", version: 1, receipt: r }, null, 2);
}
