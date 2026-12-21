import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import {
  b64urlBytes, paymentCheckWords, paymentLineOk, paymentReceiptCheck, paymentRowWords, polarHeadBody, polarHeadSignedOk, POLAR_HEAD_PATH,
  type PaymentReceipt, type PaymentRow,
} from "./payment-receipt";
import { PRICE_VERIFIED } from "./answer-verify";

// The vector: a REAL confirm line and its REAL customer receipt from SQL E250 billing_paid_receipt_for250 (scratch database, a made-up payment of a
// made-up owner); the head was signed by the POLAR ENGINE's own code (journal.rs keys_from_seeds + sign_db_head, fixed test seeds), its public keys
// registered through billing_paid_key_register250 (the database computed the same key id).
const r = JSON.parse(readFileSync("web-wasm/src/polar_receipt_vector.txt", "utf8")) as PaymentReceipt;
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });
const read = (p: string) => readFileSync(p, "utf8");

describe("payment receipts, checked on this device with the real kernel and the Polar engine's own key", () => {
  test("a genuine payment line, its proof and the engine-signed head pass every check", () => {
    expect(paymentReceiptCheck(kernel, r.intent, r.seq, r)).toEqual({ ok: true, reason: null });
    expect(paymentCheckWords(paymentReceiptCheck(kernel, r.intent, r.seq, r))).toBe("Signed receipt checked on this device");
  });

  test("the head body and path are exactly what the engine signs", () => {
    expect(r.head.path).toBe(POLAR_HEAD_PATH);
    expect(polarHeadBody(r.head.tree_size, r.head.root, r.head.last512)).toBe(r.head.body);
    expect(r.head.nonce).toBe(r.head.root.slice(0, 32));
  });

  test("SHA-256 AND SHA-512 are recomputed; another payment or a changed hash fails", () => {
    expect(paymentLineOk(kernel, r.intent, r)).toBe(true);
    expect(paymentLineOk(kernel, "e2500000-0000-4000-8000-0000000000a2", r)).toBe(false);
    expect(paymentLineOk(kernel, r.intent, { ...r, h512: "0".repeat(128) })).toBe(false);
    expect(paymentLineOk(kernel, r.intent, { ...r, text: r.text.replace("confirm", "refund") })).toBe(false);
    expect(paymentLineOk({ sha256Bytes: (b) => kernel.sha256Bytes(b), answerVerify: kernel.answerVerify.bind(kernel) }, r.intent, r)).toBe(false);
  });

  test("REFUSALS: a changed head, a cut signature, a changed half, another key, a wrong proof: no tick", () => {
    const [v, kid, ts, ed, pq] = r.head.sig.split(".");
    const flip = (s: string) => (s[5] === "A" ? `${s.slice(0, 5)}B${s.slice(6)}` : `${s.slice(0, 5)}A${s.slice(6)}`);
    expect(polarHeadSignedOk(kernel, r)).toBe(true);
    expect(polarHeadSignedOk(kernel, { ...r, head: { ...r.head, sig: `${v}.${kid}.${ts}.${flip(ed!)}.${pq}` } })).toBe(false);
    expect(polarHeadSignedOk(kernel, { ...r, head: { ...r.head, sig: `${v}.${kid}.${ts}.${ed}.${flip(pq!)}` } })).toBe(false);
    expect(polarHeadSignedOk(kernel, { ...r, head: { ...r.head, sig: `${v}.${kid}.${ts}.${ed}` } })).toBe(false);
    expect(polarHeadSignedOk(kernel, { ...r, head: { ...r.head, last512: "0".repeat(128), body: polarHeadBody(r.head.tree_size, r.head.root, "0".repeat(128)) } })).toBe(false);
    expect(polarHeadSignedOk(kernel, { ...r, head: { ...r.head, path: "/receipt/movein.head" } })).toBe(false);
    expect(polarHeadSignedOk(kernel, { ...r, key: { ...r.key, ed25519: r.key.ml_dsa_65.slice(0, 43) } })).toBe(false);
    expect(polarHeadSignedOk(kernel, { ...r, key: { ...r.key, kid: "0000000000000000" } })).toBe(false);
    expect(paymentReceiptCheck(kernel, r.intent, r.seq, { ...r, path: [...r.path].reverse() }).ok).toBe(r.path.length < 2);
    expect(paymentReceiptCheck(kernel, r.intent, r.seq + 1, r)).toEqual({ ok: false, reason: "line" });
  });

  test("the key id is the kernel's own: the key bytes in the receipt give back the key id of the head", () => {
    expect(b64urlBytes(r.key.ed25519)!.length).toBe(32);
    expect(b64urlBytes(r.key.ml_dsa_65)!.length).toBe(1952);
    expect(b64urlBytes("a+b")).toBeNull();
    expect(r.head.sig.split(".")[1]).toBe(r.key.kid);
  });

  test("plain words only (no technology word) and the signed road lists", () => {
    const row = { intent: r.intent, seq: r.seq, kind: "confirm", purchase: "plan", plan: "business_pro", band: null, billing_cycle: null, amount: "360.00", currency: "GBP", at: r.at, refund_kind: null, refund_minor: null, signed: true } as PaymentRow;
    expect(paymentRowWords(row)).toBe("Payment received: Business Pro");
    expect(paymentRowWords({ ...row, kind: "refund", refund_kind: "refund" })).toBe("Refund recorded: Business Pro");
    const ui = read("src/components/app/billing/PaymentReceipts.tsx").replace(/\/\*\*[\s\S]*?\*\//g, "");
    for (const bad of ["SHA", "Ed25519", "ML-DSA", "Merkle", "kernel", "RFC", "Polar", "hash"]) expect(ui.includes(bad)).toBe(false);
    for (const w of [paymentCheckWords(null), paymentCheckWords({ ok: false, reason: "x" }), paymentCheckWords({ ok: false, reason: "not_signed_yet" })])
      for (const bad of ["SHA", "Ed25519", "Merkle", "kernel", "Polar"]) expect(w.includes(bad)).toBe(false);
    expect(PRICE_VERIFIED).toEqual(["billing.subscription", "billing.receipts", "billing.receipt", "billing.settle", "billing.rhythm"]);
    expect(read("src/routes/app.billing.tsx")).toContain("<PaymentReceipts />");
    expect(read("src/components/app/billing/PaymentReceipts.tsx")).toContain("min-h-11");
  });
});
