import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import {
  headText, moveinHeadSignedOk, receiptWords, stageLineOk, stageLineWords, stageListUsable, stageReceiptCheck, stageText,
  type StageLine, type StageReceipt,
} from "./movein-receipt";
import { MOVEIN_VERIFIED } from "./answer-verify";

// The vector: a REAL step line and its REAL receipt of SQL E253 (scratch database, a made-up deal with three steps); the head signed by the SERVER code
// (b5_core movein_head_text + the ansign statement signer) with the fixed test keys whose public halves are in answer_vector.txt.
const kv = (f: string, prefix: string) => Object.fromEntries(readFileSync(f, "utf8").trim().split("\n").map((l) => [l.slice(prefix.length, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const ans = kv("web-wasm/src/answer_vector.txt", "VECTOR_");
const mv = kv("web-wasm/src/movein_vector.txt", "MOVEIN_");
const b64 = (s: string) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/") + "=".repeat((4 - (s.length % 4)) % 4)), (c) => c.charCodeAt(0));
const keys = { edPub: b64(ans["ED_PUB"]!), pqPub: b64(ans["PQ_PUB"]!) };
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });
const deal = mv["DEAL"]!;
const line = JSON.parse(mv["LINE"]!) as StageLine;
const receipt = JSON.parse(mv["RECEIPT"]!) as StageReceipt;

describe("M4 signed receipts of every Move-In step, checked on this device with the real kernel", () => {
  test("a genuine step, its proof and its signed head pass every check", () => {
    expect(stageReceiptCheck(kernel, keys, deal, line, receipt)).toEqual({ ok: true, reason: null });
    expect(receiptWords(stageReceiptCheck(kernel, keys, deal, line, receipt))).toBe("Signed receipt checked on this device");
  });

  test("the line text is rebuilt here exactly as the database writes it", () => {
    expect(stageText(line.seq, deal, line.kind, line.step, line.from, line.to, line.at)).toBe(line.text);
    expect(headText("stage", receipt.head!.tree_size, receipt.head!.root, receipt.head!.last512)).toBe(receipt.head!.text);
  });

  test("SHA-256 AND SHA-512 are recomputed; another deal, another step or one changed hash fails", () => {
    expect(stageLineOk(kernel, deal, line)).toBe(true);
    expect(stageLineOk(kernel, "e2530000-0000-4000-8000-0000000000d2", line)).toBe(false);
    expect(stageLineOk(kernel, deal, { ...line, step: line.step + 1 })).toBe(false);
    expect(stageLineOk(kernel, deal, { ...line, h512: "0".repeat(128) })).toBe(false);
    expect(stageLineOk({ sha256Bytes: (b) => kernel.sha256Bytes(b) }, deal, line)).toBe(false);
  });

  test("BOTH signatures of the head: a changed head, a cut signature, a changed ML-DSA-65 half or another chain fails", () => {
    const head = receipt.head!;
    expect(moveinHeadSignedOk(kernel, keys, "stage", head)).toBe(true);
    expect(moveinHeadSignedOk(kernel, keys, "m3", head)).toBe(false);
    expect(moveinHeadSignedOk(kernel, keys, "stage", { ...head, tree_size: 4, text: headText("stage", 4, head.root, head.last512) })).toBe(false);
    expect(moveinHeadSignedOk(kernel, keys, "stage", { ...head, sig: head.sig!.split(".").slice(0, 4).join(".") })).toBe(false);
    const pq = head.sig!.split(".");
    pq[4] = pq[4]!.slice(0, -4) + (pq[4]!.endsWith("AAAA") ? "BBBB" : "AAAA");
    expect(moveinHeadSignedOk(kernel, keys, "stage", { ...head, sig: pq.join(".") })).toBe(false);
    const ed = head.sig!.split(".");
    ed[3] = ed[3]!.slice(0, -4) + (ed[3]!.endsWith("AAAA") ? "BBBB" : "AAAA");
    expect(moveinHeadSignedOk(kernel, keys, "stage", { ...head, sig: ed.join(".") })).toBe(false);
  });

  test("one failed check = no tick: a moved head, a wrong proof, no keys, no head", () => {
    expect(stageReceiptCheck(kernel, null, deal, line, receipt).ok).toBe(false);
    expect(stageReceiptCheck(kernel, keys, deal, line, { ...receipt, head: null }).reason).toBe("head");
    expect(stageReceiptCheck(kernel, keys, deal, line, { ...receipt, root: "cd".repeat(32) }).ok).toBe(false);
    expect(stageReceiptCheck(kernel, keys, deal, line, { ...receipt, path: ["ab".repeat(32)] }).reason).toBe("proof");
    expect(stageReceiptCheck(kernel, keys, deal, line, { ...receipt, seq: 2 }).reason).toBe("line");
    expect(receiptWords({ ok: false, reason: "signature" })).toBe("This receipt could not be checked. No tick is shown.");
  });

  test("plain words, no technology word on the screen; the list shape is checked", () => {
    expect(stageLineWords({ ...line, kind: "opened", title: "Move-In booked" })).toBe("Move booked: Move-In booked");
    expect(stageListUsable({ lines: [line], gaps: 0, head: null })).toBe(true);
    expect(stageListUsable({ lines: "x" })).toBe(false);
    const panel = readFileSync("src/components/app/movein/MoveInReceipts.tsx", "utf8");
    const shown = panel.split("\n").filter((l) => !l.trim().startsWith("*") && !l.trim().startsWith("//") && !l.trim().startsWith("/**")).join("\n");
    for (const w of ["SHA", "Ed25519", "ML-DSA", "Merkle", "RFC", "kernel", "Rust", "hash"]) expect(shown).not.toContain(w);
  });

  test("the two receipt doors travel the signed road (server list = browser list) and the page mounts the panel", () => {
    expect(MOVEIN_VERIFIED).toContain("movein.receipts");
    expect(MOVEIN_VERIFIED).toContain("movein.receipt");
    const core = readFileSync("server/rust/ansign_core.rs", "utf8");
    expect(core).toContain('"/rpc/movein.receipts", "/rpc/movein.receipt"');
    const glue = readFileSync("server/rust/b5_glue.rs", "utf8");
    expect(glue).toContain('"movein.receipts" => m4_receipts(&id, input).await');
    expect(glue).toContain('"movein.receipt" => m4_receipt(&id, input).await');
    expect(readFileSync("src/routes/app.movein.tsx", "utf8")).toContain("<MoveInReceipts dealId={d.id} />");
  });
});
