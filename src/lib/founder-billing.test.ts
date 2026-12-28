// His 26 Dec 2026 11:50 word: "AWAM AUR FOUNDER AUR HUB KABHI MIX NAHI HO SAKTAY FORERVER". The founder billing hooks live only in
// src/lib/founder-billing.ts and are used only by founder routes; no awam file asks a founder door.
import { describe, expect, test } from "bun:test";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

const root = join(import.meta.dir, "..");
function walk(d: string, out: string[] = []): string[] {
  for (const n of readdirSync(d)) {
    const p = join(d, n);
    if (statSync(p).isDirectory()) walk(p, out);
    else if (/\.(ts|tsx)$/.test(n) && !/\.test\./.test(n)) out.push(p);
  }
  return out;
}
const isFounder = (p: string) => /\/routes\/app\.founder_/.test(p) || /\/lib\/founder-/.test(p);

describe("founder doors never sit in awam code", () => {
  const files = walk(root);
  test("the billing@ reply queue is no longer on the founder side (his 28 Dec 2026 09:23 word: it is the Resolution Hub's)", () => {
    const callers = files.filter((p) => /"billing\.(markFounderReplySent|founderReplyQueue)"|\/api\/founder\/support\/replies/.test(readFileSync(p, "utf8")));
    expect(callers).toEqual([]);
  });
  test("only founder routes import the founder billing hooks", () => {
    const importers = files.filter((p) => /from "@\/lib\/founder-billing"/.test(readFileSync(p, "utf8")));
    expect(importers.filter((p) => !isFounder(p))).toEqual([]);
  });
  test("the awam billing file carries no founder door", () => {
    const s = readFileSync(join(root, "lib/billing-platform.ts"), "utf8");
    expect(/\/api\/founder\/|markFounderReplySent|founderReplyQueue|revenueTruth/.test(s)).toBe(false);
  });
});
