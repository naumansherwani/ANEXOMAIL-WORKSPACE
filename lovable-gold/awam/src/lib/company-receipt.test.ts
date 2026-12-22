import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import { b64urlBytes } from "./payment-receipt";
import {
  COMPANY_HEAD_PATH, companyHeadOk, companyHeadText, companyLineOk, companyReceiptCheck, companyReceiptFile, companyReceiptWords, readSeen, witnessOk, writeSeen,
  type CompanyReceipt, type WitnessProof,
} from "./company-receipt";
import { COMPANY_SEAL_PATH, companySealOk, companySealText, requireSeal, type SealStart } from "./company-receipt";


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

// ---- SQL E259 (his word 22 Dec 2026 08:02): THE CLEAN START OF A NEW DEVICE from the signed seal on the E225 system ledger. THE VECTOR IS REAL: the answers of
// company_seal_bootstrap259 on a scratch database; heads AND seals were signed by the engine's own code (ansign_glue::sign_statement) with Ed25519 AND ML-DSA-65.
const sv = JSON.parse(readFileSync("web-wasm/src/company_seal_vector.txt", "utf8")) as { receipt: CompanyReceipt; seal_grown: SealStart; seal_same: SealStart; key: { kid: string; ed25519: string; ml_dsa_65: string } };
const sr = sv.receipt;
const skeys = { kid: sv.key.kid, edPub: b64urlBytes(sv.key.ed25519)!, pqPub: b64urlBytes(sv.key.ml_dsa_65)! };
const sts = Number(sv.seal_grown.seal.sig.split(".")[2]);

describe("a new device starts from the signed seal on the system ledger (E259)", () => {
  test("a genuine seal of an OLDER head plus the RFC 9162 proof: the receipt is checked against the system ledger", () => {
    expect(sv.seal_grown.same).toBe(false);
    expect(sv.seal_grown.seal.tree_size).toBeLessThan(sr.head.tree_size);
    expect(companySealOk(kernel, skeys, sr, sv.seal_grown, sts)).toBe(true);
    const c = companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, null, null, sv.seal_grown);
    expect(c).toEqual({ ok: true, reason: null, witness: "sealed" });
    expect(companyReceiptWords(c)).toBe("Signed receipt checked on this device and against the system ledger");
  });

  test("the seal text and path are exactly what the engine signs", () => {
    const { seal, ledger } = sv.seal_grown;
    expect(seal.path).toBe(COMPANY_SEAL_PATH);
    expect(companySealText(sr.org_id, seal.tree_size, seal.root, seal.head512, ledger.seq, ledger.hash, ledger.hash512)).toBe(seal.text);
    expect(seal.nonce).toBe(ledger.hash.slice(0, 32));
  });

  test("a seal shown for a head of ANOTHER size or root is refused (the same-size answer belongs to the first head only)", () => {
    expect(companySealOk(kernel, skeys, sr, sv.seal_same, sts)).toBe(false);
  });

  test("REFUSALS: one signature, a changed half, another key, a future date, a changed ledger line, a missing proof, another company: no tick", () => {
    const g = sv.seal_grown;
    const [a, kid, t, ed, pq] = g.seal.sig.split(".");
    const withSeal = (x: Partial<SealStart["seal"]>): SealStart => ({ ...g, seal: { ...g.seal, ...x } });
    const withLedger = (x: Partial<SealStart["ledger"]>): SealStart => ({ ...g, ledger: { ...g.ledger, ...x } });
    expect(companySealOk(kernel, skeys, sr, withSeal({ sig: `${a}.${kid}.${t}.${ed}` }), sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, withSeal({ sig: `${a}.${kid}.${t}.${flip(ed!)}.${pq}` }), sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, withSeal({ sig: `${a}.${kid}.${t}.${ed}.${flip(pq!)}` }), sts)).toBe(false);
    expect(companySealOk(kernel, { ...skeys, kid: "0".repeat(16) }, sr, g, sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, g, sts - 301)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, withSeal({ root: "0".repeat(64) }), sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, withLedger({ text256: g.ledger.text256.replace("E259", "E258") }), sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, withLedger({ hash512: "0".repeat(128) }), sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, withLedger({ text512: `${g.ledger.text512} ` }), sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, { ...g, proof: [] }, sts)).toBe(false);
    expect(companySealOk(kernel, skeys, sr, { ...g, proof: [...g.proof].map(() => "1".repeat(64)) }, sts)).toBe(false);
    expect(companySealOk(kernel, skeys, { ...sr, org_id: "00000000-0000-4000-8000-000000000000" }, { ...g, org_id: "00000000-0000-4000-8000-000000000000" }, sts)).toBe(false);
    expect(companySealOk(kernel, skeys, { ...sr, head: { ...sr.head, root: "2".repeat(64) } }, g, sts)).toBe(false);
    expect(companySealOk(kernel, null, sr, g, sts)).toBe(false);
    // a seal that is shown and fails = no tick (never a silent first look)
    expect(companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, null, null, withSeal({ root: "0".repeat(64) }))).toEqual({ ok: false, reason: "seal", witness: null });
  });

  test("no seal yet (a server before E259) is an honest first look, never a block; a device with a kept head keeps the witness road", () => {
    expect(companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, null, null, null).witness).toBe("first_look");
    expect(companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, null, null, { ...sv.seal_grown, ok: false, reason: "not_sealed_yet" }).witness).toBe("first_look");
    expect(companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, { size: sr.head.tree_size, root: sr.head.root }, null, null).witness).toBe("same");
  });

  test("NO DOWNGRADE: a new device that gets no seal shows no tick; a sealed start and a device with a kept head pass", () => {
    const first = companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, null, null, null);
    expect(requireSeal(first, null)).toEqual({ ok: false, reason: "unsealed", witness: null });
    expect(companyReceiptWords(requireSeal(first, null))).toBe("The receipt is being checked against the system ledger. Please try again in a moment.");
    const sealed = companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, null, null, sv.seal_grown);
    expect(requireSeal(sealed, null).witness).toBe("sealed");
    const seen = { size: sr.head.tree_size, root: sr.head.root };
    expect(requireSeal(companyReceiptCheck(kernel, skeys, sr.setup_id, sr, sts, seen, null, null), seen).witness).toBe("same");
    expect(read("src/lib/company-receipt.ts")).toContain("requireSeal(companyReceiptCheck(");
  });
});
