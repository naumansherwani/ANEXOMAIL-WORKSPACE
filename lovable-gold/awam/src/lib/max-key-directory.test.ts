import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { NOT_FOUND_WORDS, OFF_CONFIRM, publishWords, rowState } from "./max-key-directory";

describe("Business Max key directory screen (his 23 Dec 2026 20:38 word)", () => {
  test("row words follow key, hidden and the company switch", () => {
    const r = { id: "a", address: "a@x.com", mine: true, key: true, hidden: false, listed: true, can_change: true };
    expect(rowState(r, true).label).toBe("Listed");
    expect(rowState({ ...r, hidden: true }, true).label).toBe("Hidden");
    expect(rowState(r, false).label).toBe("Directory off");
    expect(rowState({ ...r, key: false }, true).label).toBe("No key yet");
    expect(publishWords(true)).toContain("On.");
    expect(publishWords(false)).toContain("Off.");
  });
  test("plain words only, Max only mount, doors over the signed mail road", () => {
    const words = [publishWords(true), publishWords(false), OFF_CONFIRM, NOT_FOUND_WORDS].join(" ");
    expect(words).not.toMatch(/WKD|OpenPGP|ML-DSA|SHA|Merkle|Rust/);
    const max = readFileSync(new URL("../components/app/mailkey/MaxMailKey.tsx", import.meta.url), "utf8");
    expect(max).toContain("<MaxKeyDirectory />");
    const prem = readFileSync(new URL("../components/app/mailkey/PremiumMailKey.tsx", import.meta.url), "utf8");
    expect(prem).not.toContain("MaxKeyDirectory");
    const lib = readFileSync(new URL("./max-key-directory.ts", import.meta.url), "utf8");
    for (const d of ["mail.wkd.state", "mail.wkd.publish", "mail.wkd.hide", "mail.wkd.check"]) expect(lib).toContain(`"${d}"`);
    const rs = readFileSync(new URL("../../server/rust/dnsauth_glue.rs", import.meta.url), "utf8");
    expect(rs).toContain('matches!(proc, "mail.wkd.state" | "mail.wkd.publish" | "mail.wkd.hide" | "mail.wkd.check")');
  });
});
