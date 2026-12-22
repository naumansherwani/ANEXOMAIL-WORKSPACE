import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { b64urlBytes } from "./payment-receipt";
import {
  COMPANY_HEAD_PATH, companyHeadOk, companyHeadText, companyLineOk, companyReceiptCheck, companyReceiptFile, companyReceiptWords, readSeen, witnessOk, writeSeen,
  type CompanyReceipt, type WitnessProof,
} from "./company-receipt";

// THE VECTOR IS REAL: the receipt and the witness proof are the answers of SQL E258 (company_account_receipt258, company_head_consistency258) on a scratch
// database for a made-up company; the two heads were signed by the ENGINE'S OWN code (ansign_glue::sign_statement, Ed25519 AND ML-DSA-65) and stored through
// company_head_store258, which recomputed size, root and SHA-512.
const v = JSON.parse(readFileSync("web-wasm/src/company_receipt_vector.txt", "utf8")) as { receipt: CompanyReceipt; witness: WitnessProof; key: { kid: string; ed25519: string; ml_dsa_65: string } };
const r = v.receipt;
const keys = { kid: v.key.kid, edPub: b64urlBytes(v.key.ed25519)!, pqPub: b64urlBytes(v.key.ml_dsa_65)! };
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });
const ts = Number(r.head.sig.split(".")[2]);
const read = (p: string) => readFileSync(p, "utf8");
const flip = (s: string) => (s[5] === "A" ? `${s.slice(0, 5)}B${s.slice(6)}` : `${s.slice(0, 5)}A${s.slice(6)}`);

describe("the signed receipt of a company account, checked with the real kernel and the engine's own signatures", () => {
  test("a genuine receipt passes every check on a first look", () => {
    expect(companyReceiptCheck(kernel, keys, r.setup_id, r, ts, null, null)).toEqual({ ok: true, reason: null, witness: "first_look" });
    expect(companyReceiptWords({ ok: true, reason: null, witness: "first_look" })).toBe("Signed receipt checked on this device");
  });

  test("the head text, path and nonce are exactly what the engine signs", () => {
    expect(r.head.path).toBe(COMPANY_HEAD_PATH);
    expect(companyHeadText(r.org_id, r.head.tree_size, r.head.root, r.head.last512)).toBe(r.head.text);
    expect(r.head.nonce).toBe(r.head.root.slice(0, 32));
    expect(r.rule).toBe("both_must_verify");
  });

  test("the line is bound to THIS account and THIS address; SHA-256 AND SHA-512 are recomputed", () => {
    expect(companyLineOk(kernel, r.setup_id, r)).toBe(true);
    expect(companyLineOk(kernel, "00000000-0000-4000-8000-000000000000", r)).toBe(false);
    expect(companyLineOk(kernel, r.setup_id, { ...r, address: "other@example.com" })).toBe(false);
    expect(companyLineOk(kernel, r.setup_id, { ...r, h512: "0".repeat(128) })).toBe(false);
    expect(companyLineOk(kernel, r.setup_id, { ...r, text: r.text.replace("account.created", "welcome.sent") })).toBe(false);
    expect(companyLineOk({ sha256Bytes: (b) => kernel.sha256Bytes(b), answerVerify: kernel.answerVerify.bind(kernel) }, r.setup_id, r)).toBe(false);
  });

  test("REFUSALS: one signature alone, a changed half, another key, a changed head, a future date, a wrong proof: no tick", () => {
    const [a, kid, t, ed, pq] = r.head.sig.split(".");
    const withSig = (sig: string): CompanyReceipt => ({ ...r, head: { ...r.head, sig } });
    expect(companyHeadOk(kernel, keys, r, ts)).toBe(true);
    expect(companyHeadOk(kernel, keys, withSig(`${a}.${kid}.${t}.${ed}`), ts)).toBe(false);
    expect(companyHeadOk(kernel, keys, withSig(`${a}.${kid}.${t}.${flip(ed!)}.${pq}`), ts)).toBe(false);
    expect(companyHeadOk(kernel, keys, withSig(`${a}.${kid}.${t}.${ed}.${flip(pq!)}`), ts)).toBe(false);
    expect(companyHeadOk(kernel, keys, withSig(`${a}.${kid}.0${t}.${ed}.${pq}`), ts)).toBe(false);
    expect(companyHeadOk(kernel, { ...keys, kid: "0".repeat(16) }, r, ts)).toBe(false);
    expect(companyHeadOk(kernel, null, r, ts)).toBe(false);
    expect(companyHeadOk(kernel, keys, { ...r, head: { ...r.head, head512: "0".repeat(128) } }, ts)).toBe(false);
    expect(companyHeadOk(kernel, keys, { ...r, head: { ...r.head, tree_size: r.head.tree_size + 1 } }, ts)).toBe(false);
    expect(companyHeadOk(kernel, keys, r, ts - 301)).toBe(false);
    expect(companyReceiptCheck(kernel, keys, r.setup_id, { ...r, path: [...r.path].reverse() }, ts, null, null).reason).toBe(r.path.length > 1 ? "proof" : null);
    expect(companyReceiptCheck(kernel, keys, r.setup_id, { ...r, path: [] }, ts, null, null).reason).toBe("proof");
    expect(companyReceiptCheck(kernel, keys, r.setup_id, { ...r, ok: false, reason: "not_signed_yet" }, ts, null, null).reason).toBe("not_signed_yet");
  });

  test("THE WITNESS: the head seen before is a prefix of the newer one; a rewritten or shorter history is refused", () => {
    const w = v.witness;
    const seen = { size: w.first, root: w.first_root };
    expect(w.second).toBe(r.head.tree_size);
    expect(witnessOk(kernel, seen, r, w)).toBe("grown");
    expect(companyReceiptCheck(kernel, keys, r.setup_id, r, ts, seen, w)).toEqual({ ok: true, reason: null, witness: "grown" });
    expect(witnessOk(kernel, { size: r.head.tree_size, root: r.head.root }, r, null)).toBe("same");
    expect(witnessOk(kernel, { size: r.head.tree_size, root: "0".repeat(64) }, r, null)).toBe(null);
    expect(witnessOk(kernel, { size: w.first, root: "1".repeat(64) }, r, w)).toBe(null);
    expect(witnessOk(kernel, { size: r.head.tree_size + 5, root: r.head.root }, r, w)).toBe(null);
    expect(witnessOk(kernel, seen, r, null)).toBe(null);
    expect(witnessOk(kernel, seen, r, { ...w, proof: w.proof.map(flipHex) })).toBe(null);
    expect(companyReceiptCheck(kernel, keys, r.setup_id, r, ts, { size: w.first, root: "1".repeat(64) }, w).reason).toBe("history");
    expect(companyReceiptWords({ ok: false, reason: "history", witness: null })).toContain("resolved@anexomail.com");
  });

  test("what this device saw is kept and read back; a broken store is a first look, never an error", () => {
    const m = new Map<string, string>();
    const store = { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, x: string) => void m.set(k, x) };
    expect(readSeen("o", store)).toBe(null);
    writeSeen("o", { size: 3, root: "a".repeat(64) }, store);
    expect(readSeen("o", store)).toEqual({ size: 3, root: "a".repeat(64) });
    m.set("ax.company.head.o", "{bad");
    expect(readSeen("o", store)).toBe(null);
    m.set("ax.company.head.o", JSON.stringify({ size: 0, root: "x" }));
    expect(readSeen("o", store)).toBe(null);
    expect(readSeen("o", { getItem: () => { throw new Error("blocked"); } })).toBe(null);
  });

  test("the receipt file carries the line, the proof and the signed head; the same texts stand in SQL and Rust", () => {
    const f = JSON.parse(companyReceiptFile(r));
    expect(f.kind).toBe("anexomail-company-account-receipt");
    expect(f.head.sig).toBe(r.head.sig);
    expect(f.rule).toBe("both_must_verify");
    expect(read("docs/cursor-work/sql/E258_company_account_signed_receipt.sql")).toContain("'anexo-company-account-head-v1'");
    expect(read("server/rust/dnsauth_core.rs")).toContain('"anexo-company-account-head-v1\\n{org}\\n{size}\\n{root}\\n{last512}"');
    expect(read("server/rust/dnsauth_glue.rs")).toContain('sign_statement("/company-account-head"');
  });
});

function flipHex(h: string): string {
  return (h[0] === "0" ? "1" : "0") + h.slice(1);
}
