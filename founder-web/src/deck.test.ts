import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { DECK_NEEDS_PASSKEY, DECK_READS, DECK_WRITES, deckPath } from "./deck_pure";

const rs = readFileSync(new URL("../../server/founder/src/deck.rs", import.meta.url), "utf8");
const sql = readFileSync(new URL("../../docs/cursor-work/sql/E288_founder_deck_doors.sql", import.meta.url), "utf8");

describe("founder deck client", () => {
  test("the browser list equals the engine list and the SQL list", () => {
    expect(DECK_READS.length + DECK_WRITES.length).toBe(6);
    for (const d of DECK_READS) { expect(rs).toContain(`("GET", "${d}")`); expect(sql).toContain(`('${d}','GET',1,null)`); }
    for (const d of DECK_WRITES) expect(rs).toContain(`("POST", "${d}")`);
    for (const d of DECK_NEEDS_PASSKEY) expect(sql).toMatch(new RegExp(`\\('${d.replace(/[/-]/g, (c) => "\\" + c)}','POST',2,'deck\\.`));
    expect(DECK_NEEDS_PASSKEY.size).toBe(1);
  });
  test("a customer matter is never a founder door (his 28 Dec 08:29 law)", () => {
    expect(deckPath("overview")).toBe("/founder/v1/deck/overview");
    for (const d of [...DECK_READS, ...DECK_WRITES]) expect(d).not.toMatch(/^(org|crm|mailboxes|storage|support|glitch|perf|admin|movein)/);
  });
  test("no founder screen file was changed to use it (his UI law)", () => {
    expect(readFileSync(new URL("./deck.ts", import.meta.url), "utf8")).toContain("no screen changes");
  });
});
