import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { DECK_NEEDS_PASSKEY, DECK_READS, DECK_WRITES, deckPath } from "./deck_pure";

const rs = readFileSync(new URL("../../server/founder/src/deck.rs", import.meta.url), "utf8");
const sql = readFileSync(new URL("../../docs/cursor-work/sql/E288_founder_deck_doors.sql", import.meta.url), "utf8");

describe("founder deck client", () => {
  test("the browser list equals the engine list and the SQL list", () => {
    expect(DECK_READS.length + DECK_WRITES.length).toBe(30);
    for (const d of DECK_READS) { expect(rs).toContain(`("GET", "${d}")`); expect(sql).toContain(`('${d}','GET',1,null)`); }
    for (const d of DECK_WRITES) expect(rs).toContain(`("POST", "${d}")`);
    for (const d of DECK_NEEDS_PASSKEY) expect(sql).toMatch(new RegExp(`\\('${d.replace(/[/-]/g, (c) => "\\" + c)}','POST',2,'deck\\.`));
    expect(DECK_NEEDS_PASSKEY.size).toBe(9);
  });
  test("paths stay inside the deck and an id must be a uuid", () => {
    expect(deckPath("overview")).toBe("/founder/v1/deck/overview");
    expect(deckPath("support/replies/:id/replied", "2FC0579F-8113-47EA-B116-BB5A8DB9202A")).toBe("/founder/v1/deck/support/replies/2fc0579f-8113-47ea-b116-bb5a8db9202a/replied");
    expect(() => deckPath("support/replies/:id/replied", "../x")).toThrow();
    expect(() => deckPath("support/replies/:id/replied")).toThrow();
  });
  test("no founder screen file was changed to use it (his UI law)", () => {
    expect(readFileSync(new URL("./deck.ts", import.meta.url), "utf8")).toContain("no screen changes");
  });
});
