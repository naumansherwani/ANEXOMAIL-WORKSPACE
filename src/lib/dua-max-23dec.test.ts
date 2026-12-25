import { describe, expect, test } from "bun:test";
import { PART_BYTES, partCount, partRange, useChunked, wtFrame } from "./chunked-upload-pure";
import { nudgeWords } from "./nudge-pure";
import { filterBlocks, slashTrigger } from "./slash-blocks";
import { mailSecurityBadges } from "./mail-security-badges";

describe("chunked upload rules", () => {
  test("every package, every size (K11.1 ATT-4)", () => {
    for (const p of ["business", "business_pro", "business_premium", "business_max"]) expect(useChunked(p, PART_BYTES + 1)).toBe(true);
    // K11.1 ATT-4 (his 25 Dec 2026 05:50 word): Basic and Pro and one-part files use the same parts road now
    for (const p of ["basic", "pro"]) expect(useChunked(p, 5)).toBe(true);
    expect(useChunked(undefined, 200_000_000)).toBe(false);
    expect(useChunked("business_max", PART_BYTES)).toBe(true);
    expect(useChunked("business_max", 0)).toBe(false);
  });
  test("parts cover the file exactly", () => {
    const size = 262_144_000;
    const n = partCount(size);
    let sum = 0;
    for (let i = 0; i < n; i++) sum += partRange(i, size)[1] - partRange(i, size)[0];
    expect(sum).toBe(size);
  });
  test("a stream frame is length, header, bytes", () => {
    const f = wtFrame({ "x-part": "0" }, new Uint8Array([7, 8]));
    const n = new DataView(f.buffer).getUint32(0);
    expect(JSON.parse(new TextDecoder().decode(f.slice(4, 4 + n)))).toEqual({ "x-part": "0" });
    expect(Array.from(f.slice(4 + n))).toEqual([7, 8]);
  });
});

describe("nudge, slash menu and badges", () => {
  test("nudge words", () => {
    expect(nudgeWords({ thread_id: "1", subject: "s", to: ["a@b.co", "c@d.co"], sent_at: "", days: 4 })).toBe("No reply for 4 days from a@b.co and 1 more");
  });
  test("slash trigger and filter", () => {
    expect(slashTrigger("hello /tab")).toEqual({ query: "tab", length: 4 });
    expect(slashTrigger("http://x")).toBeNull();
    expect(filterBlocks("table").length).toBeGreaterThan(0);
  });
  test("security badges never claim verified", () => {
    const b = mailSecurityBadges({ body_text: "-----BEGIN PGP MESSAGE-----\nx", attachments: [{ filename: "smime.p7s", mime_type: "application/pkcs7-signature" }] } as never);
    expect(b.length).toBeGreaterThanOrEqual(2);
    expect(JSON.stringify(b).toLowerCase()).not.toContain("verified");
  });
});
