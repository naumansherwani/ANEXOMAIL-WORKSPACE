/**
 * CARD LIVE LAW (his 30 Dec 2026 20:11 word, docs/claude/CARD-LIVE-AND-CORE-RULES-LAW-30DEC.md).
 * CARD-LIVE-BASE.json = cards and "Feature Matrix by Plan" on 30 Dec 2026; it never moves. LIVE-FEATURE-PROOF.json = what was seen working live since.
 *   bun docs/cursor-work/server/card-live-law.ts          checks, exit 1 with one line per fault
 *   bun docs/cursor-work/server/card-live-law.ts --base   writes the base, only when there is none
 */
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { ALL_PLAN_CARDS } from "../../../src/lib/plans";
import { priceTable } from "./card-changes";

const ROOT = new URL("../../../", import.meta.url).pathname;
const BASE = `${ROOT}docs/claude/state/CARD-LIVE-BASE.json`;
export const PLANS = ["basic", "pro", "business", "business_pro", "business_premium", "business_max"] as const;
export type State = { cards: Record<string, string[]>; matrix: Record<string, string[]> };
export type Proof = { line: string; packages: string[]; seen: string; page: string; what: string; moat?: string };

/** The site writes a waiting card line with a leading "~ " and a waiting cell with the words Coming soon. */
export const waits = (s: string) => /^~ |coming soon/i.test(s);
const says = (cell: string) => cell !== "—" && !waits(cell);

export function now(): State {
  return {
    cards: Object.fromEntries(ALL_PLAN_CARDS.map((c) => [c.id, [...(c.features as string[])]])),
    matrix: Object.fromEntries(priceTable().map((r) => [r.label, r.cells])),
  };
}
const full = (p: Proof) =>
  /\d{1,2} [A-Z][a-z]{2} 20\d\d \d\d:\d\d PKT/.test(p.seen ?? "") && /^https:\/\/[a-z.-]*anexomail\.com\//.test(p.page ?? "") && (p.what ?? "").length >= 20;

export function faults(base: State, cur: State, proofs: Proof[]): string[] {
  const out: string[] = [];
  const proof = (line: string, plan: string) => proofs.find((p) => p.line === line && p.packages?.includes(plan) && full(p));
  for (const p of proofs) if (!full(p)) out.push(`the live proof of "${p.line}" is not whole (time in PKT, page of anexomail.com, what was seen)`);
  for (const [plan, lines] of Object.entries(cur.cards)) {
    const old = base.cards[plan] ?? [];
    if (lines.length > old.length) out.push(`the ${plan} card has ${lines.length} lines, more than the ${old.length} of 30 Dec: a new line takes the place of a weaker one`);
    for (const l of lines.filter((x) => !old.includes(x))) {
      if (waits(l)) { out.push(`${plan} card: a new Coming soon line is not allowed: "${l}"`); continue; }
      const p = proof(l, plan);
      if (!p) out.push(`${plan} card: "${l}" has no live proof`);
      else if ((p.moat ?? "").length < 20) out.push(`${plan} card: "${l}" does not say what sets us apart; it belongs in the matrix`);
    }
  }
  for (const [label, cells] of Object.entries(cur.matrix)) {
    cells.forEach((cell, i) => {
      const was = base.matrix[label]?.[i] ?? "—";
      if (cell === was) return;
      if (waits(cell)) out.push(`matrix: a new Coming soon cell is not allowed: "${label}", ${PLANS[i]}`);
      else if (says(cell) && !proof(label, PLANS[i]!)) out.push(`matrix: "${label}" says "${cell}" for ${PLANS[i]} without a live proof`);
    });
  }
  return out;
}

if (import.meta.main) {
  const cur = now();
  if (process.argv.includes("--base")) {
    if (existsSync(BASE)) { console.log("the base of 30 Dec stands and is never written again"); process.exit(1); }
    writeFileSync(BASE, `${JSON.stringify(cur, null, 1)}\n`);
  }
  const base = JSON.parse(readFileSync(BASE, "utf8")) as State;
  const f = faults(base, cur, (JSON.parse(readFileSync(`${ROOT}docs/claude/state/LIVE-FEATURE-PROOF.json`, "utf8")) as { proofs: Proof[] }).proofs);
  if (f.length) { console.log(f.join("\n")); process.exit(1); }
  const rows = Object.values(cur.matrix).filter((c) => c.some(waits)).length;
  console.log(`CARD LIVE LAW: OK; Coming soon still to build or to see live: ${rows} matrix rows, ${Object.values(cur.cards).flat().filter(waits).length} card lines`);
}
