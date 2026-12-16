import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { Kernel } from "./kernel/kernel";
import { KERNEL_PIN } from "./kernel/pin.gen";
import {
  HEAD_PATH, NO_TICKS, consistencyOk, costCsv, costRange, csvCell, headSignedOk, headText, inclusionOk, lineHashesOk, receiptTicks, tickWords,
  type CostReport, type Receipt, type RecordLine,
} from "./meeting-record";
import { showMeetingRecord, normalizeWorkspacePlan, packageCopyName, surfaceFromSession, isTopPlan, hasBusinessPlan } from "./plan-surface";

// The vector: a REAL line, its REAL inclusion proof and the REAL head of SQL E249 (scratch database), the head signed by the SERVER Rust code
// (calrec_glue.rs print_head_vector_for_the_kernel) with the fixed test keys whose public halves are in answer_vector.txt.
const kv = (f: string, prefix: string) => Object.fromEntries(readFileSync(f, "utf8").trim().split("\n").map((l) => [l.slice(prefix.length, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]));
const ans = kv("web-wasm/src/answer_vector.txt", "VECTOR_");
const cal = kv("web-wasm/src/calrec_vector.txt", "CAL_");
const b64 = (s: string) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/") + "=".repeat((4 - (s.length % 4)) % 4)), (c) => c.charCodeAt(0));
const keys = { edPub: b64(ans["ED_PUB"]!), pqPub: b64(ans["PQ_PUB"]!) };
const kernel = await Kernel.load({ bytes: new Uint8Array(readFileSync(`public/kernel/anexo-kernel-${KERNEL_PIN.version}.wasm`)), sha256: KERNEL_PIN.sha256 });
const line = JSON.parse(cal["LINE"]!) as RecordLine;
const proof = JSON.parse(cal["PROOF"]!) as Omit<Receipt, "head">;
const headTextStr = new TextDecoder().decode(b64(cal["HEAD_TEXT_B64"]!));
const head = { tree_size: Number(cal["HEAD_TREE_SIZE"]), root: cal["HEAD_ROOT"]!, last512: cal["HEAD_LAST512"]!, text: headTextStr, sig: cal["HEAD_SIG"]!, nonce: cal["HEAD_NONCE"]!, path: HEAD_PATH };
const receipt: Receipt = { ...proof, head };

describe("C4 meeting record: the four ticks are checked on this device with the real kernel", () => {
  test("a genuine line, proof and signed head give all four ticks", () => {
    expect(receiptTicks(kernel, keys, line, receipt)).toEqual({ ed25519: true, mldsa: true, sha: true, device: true, reason: null });
    expect(tickWords(receiptTicks(kernel, keys, line, receipt))).toBe("Checked on this device");
  });

  test("the head text is the one the engine and the database make", () => {
    expect(headText(cal["ORG"]!, head.tree_size, head.root, head.last512)).toBe(headTextStr);
  });

  test("tick 1: SHA-256 and SHA-512 are recomputed; one changed character fails", () => {
    expect(lineHashesOk(kernel, line)).toBe(true);
    expect(lineHashesOk(kernel, { ...line, text: line.text.replace("kind=guests", "kind=changed") })).toBe(false);
    expect(lineHashesOk(kernel, { ...line, h512: "0".repeat(128) })).toBe(false);
    expect(lineHashesOk(kernel, { ...line, prev256: "0".repeat(64) })).toBe(false);
    expect(lineHashesOk(kernel, { ...line, seq: line.seq + 1 })).toBe(false);
    expect(lineHashesOk({ sha256Bytes: (b) => kernel.sha256Bytes(b) }, line)).toBe(false); // a kernel without SHA-512 gives no tick
  });

  test("tick 2: the RFC 9162 inclusion proof leads to the root; a changed leaf, root, path or position fails", () => {
    expect(inclusionOk(kernel, proof.leaf, proof.index, proof.tree_size, proof.root, proof.path)).toBe(true);
    expect(inclusionOk(kernel, "ab".repeat(32), proof.index, proof.tree_size, proof.root, proof.path)).toBe(false);
    expect(inclusionOk(kernel, proof.leaf, proof.index, proof.tree_size, "cd".repeat(32), proof.path)).toBe(false);
    expect(inclusionOk(kernel, proof.leaf, proof.index, proof.tree_size, proof.root, proof.path.slice(1))).toBe(false);
    expect(inclusionOk(kernel, proof.leaf, proof.index + 1, proof.tree_size, proof.root, proof.path)).toBe(false);
    expect(inclusionOk(kernel, "not hex", proof.index, proof.tree_size, proof.root, proof.path)).toBe(false);
  });

  test("ticks 3 and 4: BOTH signatures of the head; a changed head, another key, a cut signature or another path fails", () => {
    expect(headSignedOk(kernel, keys, head)).toBe(true);
    expect(headSignedOk(kernel, keys, { ...head, text: head.text.replace(`\n${head.tree_size}\n`, "\n6\n") })).toBe(false);
    expect(headSignedOk(kernel, keys, { ...head, sig: head.sig.split(".").slice(0, 4).join(".") })).toBe(false);
    const pq = head.sig.split(".");
    pq[4] = pq[4]!.slice(0, -4) + (pq[4]!.endsWith("AAAA") ? "BBBB" : "AAAA");
    expect(headSignedOk(kernel, keys, { ...head, sig: pq.join(".") })).toBe(false); // the ML-DSA-65 half alone changed
    const ed = head.sig.split(".");
    ed[3] = ed[3]!.slice(0, -4) + (ed[3]!.endsWith("AAAA") ? "BBBB" : "AAAA");
    expect(headSignedOk(kernel, keys, { ...head, sig: ed.join(".") })).toBe(false); // the Ed25519 half alone changed
    expect(headSignedOk(kernel, { edPub: keys.edPub, pqPub: new Uint8Array(keys.pqPub.length) }, head)).toBe(false);
    expect(headSignedOk(kernel, keys, { ...head, path: "/receipt/other" })).toBe(false);
    expect(headSignedOk(kernel, keys, { ...head, sig: null })).toBe(false);
  });

  test("one failed check shows NO tick at all", () => {
    const cases: Array<[RecordLine, Receipt, ReturnType<typeof receiptTicks>["reason"]]> = [
      [{ ...line, text: line.text + "x" }, receipt, "hash"],
      [line, { ...receipt, head: null }, "head"],
      [line, { ...receipt, path: [] }, "proof"],
      [line, { ...receipt, tree_size: receipt.tree_size + 1 }, "head_moved"],
      [line, { ...receipt, head: { ...head, sig: head.sig.replace(/.$/, "A") === head.sig ? head.sig.replace(/.$/, "B") : head.sig.replace(/.$/, "A") } }, "signature"],
      [line, { ...receipt, leaf: "ab".repeat(32) }, "line"],
    ];
    for (const [l, r, why] of cases) {
      const t = receiptTicks(kernel, keys, l, r);
      expect(t).toEqual({ ...NO_TICKS, reason: why });
      expect(t.ed25519 || t.mldsa || t.sha || t.device).toBe(false);
    }
    expect(receiptTicks(kernel, null, line, receipt).device).toBe(false);
  });

  test("consistency: a tree that grew keeps its old part; a rewritten tree fails", () => {
    const leaves = Array.from({ length: 7 }, (_, i) => kernel.sha256Bytes(new TextEncoder().encode(`leaf${i}`)));
    const hx = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
    const h = (b: Uint8Array) => hx(Uint8Array.from(kernel.sha256Bytes(b).match(/../g)!.map((x) => parseInt(x, 16))));
    const bytes = (s: string) => Uint8Array.from(s.match(/../g)!.map((x) => parseInt(x, 16)));
    const mth = (l: string[]): string => {
      if (l.length === 1) return h(new Uint8Array([0, ...bytes(l[0]!)]));
      let k = 1;
      while (k * 2 < l.length) k *= 2;
      return h(new Uint8Array([1, ...bytes(mth(l.slice(0, k))), ...bytes(mth(l.slice(k)))]));
    };
    const sub = (m: number, l: string[], b: boolean): string[] => {
      if (m === l.length) return b ? [] : [mth(l)];
      let k = 1;
      while (k * 2 < l.length) k *= 2;
      return m <= k ? [...sub(m, l.slice(0, k), b), mth(l.slice(k))] : [...sub(m - k, l.slice(k), false), mth(l.slice(0, k))];
    };
    for (let m = 1; m < 7; m++) {
      expect(consistencyOk(kernel, m, 7, mth(leaves.slice(0, m)), mth(leaves), sub(m, leaves, true))).toBe(true);
      expect(consistencyOk(kernel, m, 7, mth(leaves.slice(0, m)), "cd".repeat(32), sub(m, leaves, true))).toBe(false);
    }
  });
});

describe("C5 meeting cost: CSV and ranges", () => {
  const r: CostReport = {
    from: "2026-12-01T00:00:00Z", to: "2027-01-01T00:00:00Z", currency: "GBP", meetings: 6, hours: 7, cost: 450, unpriced_hours: 0.5,
    recurring_series: 1, recurring_meetings: 5, recurring_hours: 5, recurring_cost: 300,
    departments: [{ name: "=HYPERLINK(\"x\")", hours: 4, cost: 300, unpriced_hours: 0 }, { name: 'Sales "EU"', hours: 3, cost: 150, unpriced_hours: 0.5 }], truncated: false,
  };
  test("a department name that looks like a formula is made plain text, quotes are doubled", () => {
    const csv = costCsv(r);
    expect(csv).toContain('"\'=HYPERLINK(""x"")"');
    expect(csv).toContain('"Sales ""EU"""');
    expect(csv.split("\r\n")[0]).toBe('"Department","Hours","Cost (GBP)","Hours without a rate"');
    expect(csv).toContain('"Whole company","7.00","450.00","0.50"');
    for (const bad of ["+1", "-1", "@SUM(A1)", "\tx", "\rx"]) expect(csvCell(bad).startsWith(`"'`)).toBe(true);
  });
  test("this month and the last three months are whole months", () => {
    const now = new Date(2026, 11, 17, 3, 0);
    expect(costRange("month", now)).toEqual({ from: new Date(2026, 11, 1), to: new Date(2027, 0, 1) });
    expect(costRange("quarter", now)).toEqual({ from: new Date(2026, 9, 1), to: new Date(2027, 0, 1) });
  });
});

describe("PREM-1: Business Premium is its own plan (it fell to Basic before)", () => {
  test("the name, the rank and the rail rules", () => {
    expect(normalizeWorkspacePlan("business_premium")).toBe("business_premium");
    expect(normalizeWorkspacePlan("Business Premium")).toBe("business_premium");
    expect(packageCopyName("business_premium", "business")).toBe("Business Premium");
    expect(surfaceFromSession({ workspace_plan: "business_premium", account_kind: "business" }).copyName).toBe("Business Premium");
    expect(isTopPlan("business_premium") && hasBusinessPlan("business_premium")).toBe(true);
  });
  test("C4 and C5 only on Business Premium and Business Max", () => {
    expect(showMeetingRecord("business_premium", null, "business")).toBe(true);
    expect(showMeetingRecord("business_max", null, "business")).toBe(true);
    for (const p of ["basic", "pro", "business", "business_pro", "", null]) expect(showMeetingRecord(p, null, "business")).toBe(false);
  });
});

describe("Every plan card carries its own Calendar section (his 17 Dec 2026 02:34 word)", () => {
  test("Basic, Pro, Business, Business Pro, Business Premium and Business Max each have one Calendar heading with their own lines", async () => {
    const { WORKSPACE_PLANS, CONTRACT_PLANS, CALENDAR_COUNT_LINES } = await import("./plans");
    const { isPlanHeading, BASIC_CALENDAR_LINES, PRO_CALENDAR_LINES, TOP_CALENDAR_LINES } = await import("./calendar-plan-pure");
    const all = [...WORKSPACE_PLANS, ...CONTRACT_PLANS];
    for (const id of ["basic", "pro", "business", "business_pro", "business_premium", "business_max"]) {
      const p = all.find((x) => x.id === id)!;
      expect(p.features.filter(isPlanHeading)).toEqual(["# Calendar"]);
    }
    const f = (id: string) => all.find((x) => x.id === id)!.features;
    expect(f("basic")).toContain(BASIC_CALENDAR_LINES[0]!);
    expect(f("pro")).toContain("2 public booking links");
    for (const l of PRO_CALENDAR_LINES) expect(f("pro")).toContain(l);
    expect(f("business")).toContain(CALENDAR_COUNT_LINES.business);
    expect(f("business_pro")).toContain(CALENDAR_COUNT_LINES.business_pro);
    for (const id of ["business_premium", "business_max"]) for (const l of TOP_CALENDAR_LINES) expect(f(id)).toContain(l);
    // the meeting record and the company meeting cost are named ONLY on Premium and Max
    for (const id of ["basic", "pro", "business", "business_pro"]) expect(f(id).join(" | ")).not.toContain("Meeting record");
    // every line after the heading belongs to the calendar (the heading is the last section of every card)
    for (const p of all.filter((x) => ["basic", "pro", "business", "business_pro", "business_premium", "business_max"].includes(x.id))) {
      expect(p.features.findIndex(isPlanHeading)).toBeGreaterThan(0);
    }
  });
});
