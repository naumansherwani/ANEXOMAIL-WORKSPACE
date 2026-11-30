import { describe, expect, test } from "bun:test";
import { headline, MAX_SHOWN, newestFirst, parseKeyView, parsePrev, wanted, WHY, addressOf, SIGNED_TWICE, SIGNED_ONCE } from "./desk_keylog_pure";
const good = () => ({ state: "verified", size: 3, checked: 3, of: 3, all: true, hybrid: true, root_b64: "WjjkgkU1oF2DaVo+lfNwz5uGX1089DgORseWfa/jyTA=", leaves: [
  { no: 1, kind: "publish", local: "hello", algo: "v6_pqc", fp: "AB12" }, { no: 2, kind: "rotate", local: "billing", algo: "v6_pqc", fp: "CD34" }, { no: 3, kind: "revoke", local: "hello", algo: "v6_pqc", fp: "AB12" }] });
describe("parseKeyView", () => {
  test("verified", () => { const v = parseKeyView(JSON.stringify(good())); expect(v.state).toBe("verified"); if (v.state === "verified") { expect(headline(v)).toBe("Key log verified 3 of 3 in this browser."); expect(newestFirst(v)[0].no).toBe(3); expect(addressOf(v.leaves[0])).toBe("hello@anexomail.com"); } });
  test("hybrid is only what the kernel says and the two lines of words differ", () => { const g: any = good(); g.hybrid = false; const v = parseKeyView(JSON.stringify(g)); expect(v.state === "verified" && v.hybrid).toBe(false); expect(SIGNED_TWICE).not.toBe(SIGNED_ONCE); expect(SIGNED_TWICE + SIGNED_ONCE).not.toMatch(/\bB1\d\b|BL-\d|ML-DSA|Merkle|RFC/i); });
  test("a partial check says it is partial", () => { const g: any = good(); g.size = 9; g.of = 9; g.all = false; g.checked = 3; const v = parseKeyView(JSON.stringify(g)); if (v.state === "verified") expect(headline(v)).toBe("Key log verified 3 of 9 (the newest 3) in this browser."); else throw new Error("not verified"); });
  test("empty and refused keep only closed words", () => {
    expect(parseKeyView('{"state":"empty"}')).toEqual({ state: "empty" });
    expect(parseKeyView('{"state":"refused","why":"proof_failed"}')).toEqual({ state: "refused", why: "proof_failed" });
    expect(parseKeyView('{"state":"refused","why":"<script>"}')).toEqual({ state: "unavailable" });
  });
  test("every doubt is unavailable", () => {
    for (const f of [(v: any) => (v.of = 4), (v: any) => (v.checked = 2), (v: any) => (v.all = false), (v: any) => (v.leaves[0].kind = "steal"), (v: any) => (v.leaves[0].local = "a b"), (v: any) => (v.leaves[0].no = 9),
      (v: any) => (v.leaves[1].fp = "x".repeat(65)), (v: any) => (v.size = -1), (v: any) => (v.leaves = null), (v: any) => (v.state = "ok"), (v: any) => v.leaves.push(null), (v: any) => (v.root_b64 = "short"), (v: any) => delete v.root_b64, (v: any) => delete v.hybrid, (v: any) => (v.hybrid = "yes")]) {
      const g: any = good(); f(g); expect(parseKeyView(JSON.stringify(g))).toEqual({ state: "unavailable" }); }
    expect(parseKeyView("not json")).toEqual({ state: "unavailable" }); expect(parseKeyView("[]")).toEqual({ state: "unavailable" }); expect(parseKeyView("null")).toEqual({ state: "unavailable" });
  });
});
describe("wanted and prev", () => {
  test("all when short, newest MAX_SHOWN when long", () => { expect(wanted(3)).toEqual([1, 2, 3]); const w = wanted(MAX_SHOWN + 50); expect(w.length).toBe(MAX_SHOWN); expect(w[0]).toBe(51); expect(w.at(-1)).toBe(MAX_SHOWN + 50); expect(wanted(0)).toEqual([]); expect(wanted(1.5)).toEqual([]); });
  test("prev only when exactly well formed", () => {
    const r = "WjjkgkU1oF2DaVo+lfNwz5uGX1089DgORseWfa/jyTA=";
    expect(parsePrev(JSON.stringify({ size: 5, root_b64: r }))).toBe(JSON.stringify({ size: 5, root_b64: r }));
    for (const t of [null, "", "x", JSON.stringify({ size: 0, root_b64: r }), JSON.stringify({ size: 5, root_b64: "no" }), JSON.stringify({ size: 5, root_b64: r, extra: 1 })]) expect(parsePrev(t as any)).toBe("");
  });
  test("every kernel refusal word has plain words and no phase name", () => {
    for (const w of ["head_other_key", "bad_head_signature", "head_other_log", "head_not_canonical", "head_fields_differ", "proof_failed", "proof_for_another_head", "proof_root_differs", "leaf_twice", "leaf_not_canonical", "pq_missing", "bad_pq_signature", "pq_other_key", "pq_other_algorithm", "bad_pinned_pq_key", "log_shrank", "log_forked", "past_rewritten", "bad_pinned_key"]) { expect(WHY[w]).toBeTruthy(); expect(WHY[w]).not.toMatch(/\bB1\d\b|BL-\d|Merkle|RFC|AD\d/i); }
  });
});
