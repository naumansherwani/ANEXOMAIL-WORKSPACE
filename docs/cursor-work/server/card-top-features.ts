/**
 * CARD TOP FEATURES (his 31 Dec 2026 06:57 word: "22 TOP FEATURES JO KE MOAT HAI SIRF WOH DEKHAO WOH REPO CODES SE DEKH LO TABLE SE DEKH LO").
 * By his 23 Dec 2026 06:05 word the Feature Matrix of the pricing page holds only the features that are a moat. So the "Top features"
 * list of a card is made from that matrix, never typed by hand: a row comes when that package has it today (not "—", not Coming soon),
 * what it adds over the package below first, then the rest, at most 22. Run with --write to make src/lib/plan-top-features.ts; without it, it fails when that file is stale.
 */
import { readFileSync, writeFileSync } from "node:fs";

const PLANS = ["basic", "pro", "business", "business_pro", "business_premium", "business_max"] as const;
const LIMIT = 22;
const src = readFileSync("src/routes/plans.tsx", "utf8");
const a = src.indexOf("const compare: { group: string; rows: Row[] }[] = [");
const b = src.indexOf("\nconst faqs = [");
if (a < 0 || b < a) throw new Error("the Feature Matrix block of plans.tsx was not found");
const body = src.slice(src.indexOf("= [", a) + 2, src.lastIndexOf("];", b) + 1);
// the matrix is plain data (strings, objects, arrays, comments); it is read as data, nothing of the page runs
type Row = { label: string; basic: string; pro: string; business: string; business_pro?: string; business_premium?: string; business_max?: string };
const compare = new Function(`return ${body};`)() as { group: string; rows: Row[] }[];

const cell = (r: Row, p: (typeof PLANS)[number]): string => {
  const bp = r.business_pro ?? r.business;
  const prem = r.business_premium ?? bp;
  return { basic: r.basic, pro: r.pro, business: r.business, business_pro: bp, business_premium: prem, business_max: r.business_max ?? prem }[p];
};
const live = (c: string) => !!c && c !== "—" && !/coming soon/i.test(c);
const SKIP = new Set(["Price per month", "Users included"]); // already in the head of the card
const out: Record<string, string[]> = {};
PLANS.forEach((p, i) => {
  const below = i > 0 ? PLANS[i - 1] : null;
  const first: string[] = [], rest: string[] = [];
  for (const g of compare) for (const r of g.rows) {
    if (SKIP.has(r.label)) continue;
    const c = cell(r, p);
    if (!live(c) || /^add-on/i.test(c.trim())) continue;
    const line = /^included$/i.test(c.trim()) ? r.label : `${r.label}: ${c}`;
    // what this package adds over the one below it comes first, then what it carries from below
    (below && cell(r, below) !== c ? first : rest).push(line);
  }
  out[p] = [...first, ...rest].slice(0, LIMIT);
});
const file = `/** MADE BY docs/cursor-work/server/card-top-features.ts FROM THE FEATURE MATRIX OF src/routes/plans.tsx. Never edit by hand.
 *  His 31 Dec 2026 06:57 word: the top features of a card are only the moat features, taken from the repo table; at most ${LIMIT}. */
export const PLAN_TOP_FEATURES: Record<string, readonly string[]> = ${JSON.stringify(out, null, 2)};
`;
const path = "src/lib/plan-top-features.ts";
if (process.argv.includes("--write")) { writeFileSync(path, file); console.log(Object.entries(out).map(([k, v]) => `${k} ${v.length}`).join(", ")); }
else {
  let now = ""; try { now = readFileSync(path, "utf8"); } catch {}
  if (now !== file) { console.error("plan-top-features.ts is not what the Feature Matrix gives; run: bun docs/cursor-work/server/card-top-features.ts --write"); process.exit(1); }
  console.log("CARD TOP FEATURES: same as the Feature Matrix");
}
