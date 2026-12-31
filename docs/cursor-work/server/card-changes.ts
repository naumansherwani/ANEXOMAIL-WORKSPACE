/**
 * CARD CHANGES (his 30 Dec 2026 11:33, 12:11 and 12:14 words). SQL E290 and the approved demos are installed and kept as he saw them; the cards moved on by his word.
 * CARDS-E290.json = cards and price table as E290 and the demos hold them. CARD-CHANGES-30DEC.json = every line that left or came since, with nothing else allowed.
 *   bun docs/cursor-work/server/card-changes.ts           checks, exit 1 on any other difference
 *   bun docs/cursor-work/server/card-changes.ts --write   writes the list again (only after his word on a card)
 */
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { ALL_PLAN_CARDS } from "../../../src/lib/plans";

const ROOT = new URL("../../../", import.meta.url).pathname;
type Row = { grp: string; pos: number; label: string; cells: string[] };
export const BEFORE = JSON.parse(readFileSync(`${ROOT}docs/claude/state/CARDS-E290.json`, "utf8")) as { cards: Record<string, string[]>; matrix: Row[] };
const FILE = `${ROOT}docs/claude/state/CARD-CHANGES-30DEC.json`;

export function priceTable(): Row[] {
  const s = readFileSync(`${ROOT}src/routes/plans.tsx`, "utf8");
  const i = s.indexOf("const compare: { group"), j = s.indexOf("\n];", i);
  // the table is plain data (strings only); it is read, never run with anything else in reach
  const groups = new Function(`"use strict";return (${s.slice(s.indexOf("= [", i) + 2, j + 2)})`)() as { group: string; rows: Record<string, string>[] }[];
  let pos = 0;
  return groups.flatMap((g) =>
    g.rows.map((r) => {
      const bp = r.business_pro ?? r.business, prem = r.business_premium ?? bp;
      const cells = [r.basic, r.pro, r.business, bp, prem, r.business_max ?? prem];
      if (cells.some((c) => typeof c !== "string" || !c)) throw new Error(`an empty cell in the price table: ${r.label}`);
      return { grp: g.group, pos: ++pos, label: r.label!, cells: cells as string[] };
    }),
  );
}
export function changes() {
  const cards: Record<string, { left: string[]; came: string[]; order_sha256: string }> = {};
  for (const c of ALL_PLAN_CARDS) {
    const old = BEFORE.cards[c.id]!, now = c.features as string[];
    const left = old.filter((x) => !now.includes(x)), came = now.filter((x) => !old.includes(x));
    if (new Set(now).size !== now.length) throw new Error(`a line stands twice on ${c.id}`);
    if (now.join("\n") !== old.join("\n")) cards[c.id] = { left, came, order_sha256: createHash("sha256").update(now.join("\n")).digest("hex") };
  }
  const text = (r: Row) => `${r.grp} | ${r.label} | ${r.cells.join(" | ")}`;
  const o = BEFORE.matrix.map(text), n = priceTable().map(text);
  return { cards, price: { left: o.filter((x) => !n.includes(x)), came: n.filter((x) => !o.includes(x)) } };
}
export const written = () => JSON.parse(readFileSync(FILE, "utf8")) as { his_words: string[] } & ReturnType<typeof changes>;

if (import.meta.main) {
  const now = changes();
  if (process.argv.includes("--write")) {
    const his_words = ["KOI BHI FEATURE COMING SOON NAHI HO ... JO LIVE HAI US KO LIVE KERO (31 Dec 03:49)", "VAADA HATAO CARD SE (30 Dec 11:33)", "CARDS PACKAGE PE SAAF LIKH DO (30 Dec 11:33)", "CARDS PACKAGE KE UPDATE KERO (30 Dec 12:11)", "HATA DO. HATA DO (30 Dec 12:11)", "ANEXOCHAT KA DEKHO KOI BHI CHEEZE EQUAL NAHI HAI (30 Dec 12:14)", "ANEXOHAT KE FEATURES REPO MAIN LIKHE HAIN WAHAN YEH LIKHO PRICE CARDS PE SE HATAO (30 Dec 13:20)", "YEH SUPPORT KI JAGA LIKHO Resolution Hub (SUPPORT) (31 Dec 06:01)"];
    writeFileSync(FILE, `${JSON.stringify({ his_words, ...now }, null, 1)}\n`);
  }
  const { cards, price } = written();
  if (JSON.stringify({ cards, price }) !== JSON.stringify(now)) {
    console.log("a card or the price table changed without a line in CARD-CHANGES-30DEC.json");
    process.exit(1);
  }
  console.log("card changes: OK");
}
