import { expect, test } from "bun:test";
import { REASONS, REASON_WORDS, VERDICTS, VERDICT_WORDS, buildGuardRead, describeLink, parseGuard, summaryLine, worstFirst } from "./desk_mailguard_pure";

const row = (o: Record<string, unknown> = {}) => ({ msg_ref: "a".repeat(64), at: "2026-11-29T20:00:00Z", verdict: "caution", reasons: ["dmarc_none"], trusted: true, dmarc: "none", spf: "pass", dkim: "pass", arc: "none", from_level: "ascii", links: 2, link_wrapped: 1, images_remote: 3, images_tracker: 1, ...o });
const wrap = (...r: unknown[]) => ({ items: r });

test("the request is strict", () => {
  expect(buildGuardRead(" C-000123 ")).toEqual({ case_ref: "C-000123" }); expect(buildGuardRead("")).toBeNull(); expect(buildGuardRead("a b")).toBeNull(); expect(buildGuardRead("x".repeat(65))).toBeNull();
});
test("a good answer parses and every word has plain text", () => {
  const p = parseGuard(wrap(row()))!; expect(p).toHaveLength(1); expect(p[0].verdict).toBe("caution"); expect(p[0].imagesBlocked).toBe(3);
  for (const r of REASONS) expect(REASON_WORDS[r].length).toBeGreaterThan(10); for (const v of VERDICTS) expect(VERDICT_WORDS[v].head.length).toBeGreaterThan(3);
});
test("fail closed: any other shape is not available", () => {
  expect(parseGuard(null)).toBeNull(); expect(parseGuard({})).toBeNull(); expect(parseGuard(wrap())).toBeNull();
  expect(parseGuard(wrap(row({ verdict: "fine" })))).toBeNull(); expect(parseGuard(wrap(row({ reasons: ["see https://evil.example"] })))).toBeNull();
  expect(parseGuard(wrap(row({ url: "https://x" })))).toBeNull(); expect(parseGuard(wrap(row({ dmarc: "pass" })))).toBeNull(); expect(parseGuard(wrap(row({ links: 501 })))).toBeNull();
  expect(parseGuard(wrap(row({ links: -1 })))).toBeNull(); expect(parseGuard(wrap(row({ links: 1.5 })))).toBeNull(); expect(parseGuard(wrap(row({ msg_ref: "xyz" })))).toBeNull(); expect(parseGuard(wrap(row({ at: "a\nb" })))).toBeNull();
  expect(parseGuard({ items: Array.from({ length: 201 }, () => row()) })).toBeNull(); expect(parseGuard(wrap(row({ trusted: "yes" })))).toBeNull();
});
test("the worst verdict is shown first and a spoof is never hidden by a newer clean one", () => {
  const p = parseGuard(wrap(row({ verdict: "clean", at: "2026-11-29T22:00:00Z", reasons: [] }), row({ verdict: "spoof", at: "2026-11-29T20:00:00Z", reasons: ["from_lookalike"], msg_ref: "b".repeat(64) }), row({ verdict: "caution", at: "2026-11-29T21:00:00Z", msg_ref: "c".repeat(64) })))!;
  expect(worstFirst(p).map((i) => i.verdict)).toEqual(["spoof", "caution", "clean"]);
});
test("tone is a word, spoof and suspicious are bad", () => { expect(VERDICT_WORDS.spoof.tone).toBe("bad"); expect(VERDICT_WORDS.suspicious.tone).toBe("bad"); expect(VERDICT_WORDS.clean.tone).toBe("ok"); });
test("summary line counts blocked images, trackers and unwrapped links", () => {
  const i = parseGuard(wrap(row()))![0]; expect(summaryLine(i)).toBe("3 remote images blocked · 1 tracker · 1 wrapped link resolved from the address · 2 links");
  const j = parseGuard(wrap(row({ images_remote: 0, images_tracker: 0, link_wrapped: 0, links: 1 })))![0]; expect(summaryLine(j)).toBe("1 link");
});
test("a link is always shown by its full address and a text that names another site is flagged", () => {
  expect(describeLink("click here", "https://example.org/a/b?x=1")).toEqual({ shown: "https://example.org/a/b?…", host: "example.org", mismatch: false, secure: true });
  const m = describeLink("www.apple.com", "https://evil.example/login")!; expect(m.mismatch).toBe(true); expect(m.shown).toBe("https://evil.example/login");
  expect(describeLink("apple.com", "https://id.apple.com/x")!.mismatch).toBe(false);
  expect(describeLink("x", "https://www.anexomail.com@evil.example/")!.shown).toContain("[hidden name]");
  expect(describeLink("x", "http://example.org/")!.secure).toBe(false);
  expect(describeLink("x", "javascript:alert(1)")).toBeNull(); expect(describeLink("x", "not a url")).toBeNull(); expect(describeLink("x", "mailto:a@b.c")).toBeNull();
});
