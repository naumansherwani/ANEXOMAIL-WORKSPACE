/**
 * AW-PACKAGE-TRUTH seed (his 29 Dec 2026 09:06 word): the package cards (src/lib/plans.ts), the price table (src/routes/plans.tsx) and the
 * approved demos become the data of SQL E290, word for word. Nothing is typed twice.
 *   bun docs/cursor-work/server/package-truth-seed.ts            prints the seed
 *   bun docs/cursor-work/server/package-truth-seed.ts --write    writes it between the two marks of the E290 source
 */
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { ALL_PLAN_CARDS } from "../../../src/lib/plans";

const ROOT = new URL("../../../", import.meta.url).pathname;
export const SRC = `${ROOT}docs/cursor-work/sql-src/E290_package_truth.sql`;
export const MARK = ["-- SEED-BEGIN (made by docs/cursor-work/server/package-truth-seed.ts, never typed by hand)", "-- SEED-END"] as const;
const DEMO = "docs/claude/awam-demo/";
export const DEMOS = [
  ["business", `${DEMO}AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html`, "V2"],
  ["business_pro", `${DEMO}AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html`, "V2"],
  ["business_premium", `${DEMO}AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html`, "V1"],
  ["business_max", `${DEMO}AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html`, "V5"],
] as const;
const PLANS = ["basic", "pro", "business", "business_pro", "business_premium", "business_max"] as const;
type Plan = (typeof PLANS)[number];

const q = (s: string | null) => (s === null ? "null" : `'${s.replace(/'/g, "''")}'`);
const arr = (a: string[]) => (a.length ? `array[${a.map(q).join(",")}]` : "'{}'::text[]");

/** A line that states a strength; the same strength in a higher package takes its place. */
const SLOTS: [string, RegExp][] = [
  ["users", /^(Up to [\d,]+ users|Unlimited users)\b/],
  ["storage", /shared storage/],
  ["domains", /company domains?\b(?!.*verified)/i],
  ["transfer", /monthly transfer/],
  ["attachment", /^Email attachments up to/],
  ["devices", /\b[24] trusted devices$/],
  ["support_hours", /human support —/i],
  ["open_tasks", /open tasks, promises and decisions/],
  ["booking_links", /public booking links?\b/],
  ["deal_stages", /deal stages|Unlimited pipelines, stages/],
  ["pipelines", /one pipeline|up to 3 pipelines|Unlimited pipelines/],
  ["rules", /automation rules/],
  ["key_revoke", /^A revoked mail key/],
  ["chat_file", /send files .*in chat$/i],
  ["chat_call", /^(8K v|V)ideo calls/],
  ["chat_included", /^ANEXOChat included/],
];
/** The words of a replaced line that are not its number, so they are not lost. */
const REST: Record<string, string> = {
  "Email attachments up to 25MB, undo send (30s)": "Undo send (30s)",
  "Passkey sign-in and 2 trusted devices": "Passkey sign-in",
  "Bring your own company domain (1 domain)": "Bring your own company domain",
  "Up to 5 custom deal stages, one pipeline": "Your own deal stages",
};
const AREA: Record<string, string> = { Calendar: "calendar", CRM: "crm", "CRM and sales": "crm", "CRM, billing and customer portal": "crm", Enterprise: "enterprise", ANEXOChat: "chat" };
const areaOf = (heading: string, line: string): string => {
  if (heading) {
    const a = AREA[heading] ?? "";
    if (line.startsWith("Priority Support included") || line.startsWith("Support access")) return "support";
    if (!a) throw new Error(`a card heading without an area: ${heading}`);
    return a;
  }
  if (/mail key|Post-quantum/i.test(line)) return "mail_keys";
  if (/support/i.test(line)) return "support";
  if (/^CRM|leads/.test(line)) return "crm";
  if (/task|promise|dependenc|commitments|Boards/i.test(line)) return "work";
  if (/storage|transfer|file/i.test(line)) return "storage";
  if (/attachment|email|snooze|inbox|scan|alias|mailboxes/i.test(line)) return "mail";
  if (/sign.?in|passkey|device|signs in/i.test(line)) return "sign_in";
  return "company";
};
const slug = (s: string) =>
  s.toLowerCase().replace(/&/g, " and ").replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "").split("_").slice(0, 7).join("_").slice(0, 56).replace(/_+$/, "");

/** screen of every card line in the approved demos */
function screens(): Record<Plan, Map<string, string>> {
  const biz = readFileSync(ROOT + DEMOS[0][1], "utf8"), prem = readFileSync(ROOT + DEMOS[2][1], "utf8"), max = readFileSync(ROOT + DEMOS[3][1], "utf8");
  const list = (d: string) => JSON.parse(/^const LIST=(\[.*\]);$/m.exec(d)![1]!) as [string, [string, string][]][];
  const b = list(biz), p = list(prem);
  const m = JSON.parse(/const MAXCARD=(\[\[.*?\]\]);/s.exec(max)![1]!) as [string, string][];
  return { business: new Map(b[0]![1]), business_pro: new Map(b[1]![1]), basic: new Map(b[2]![1]), pro: new Map(b[3]![1]), business_premium: new Map(p[0]![1]), business_max: new Map(m) };
}

export type Feature = { feat: string; area: string; words: string; from: Plan; soon: boolean; slots: string[]; rest: string | null };
export type Line = { plan: Plan; pos: number; kind: "heading" | "inherit" | "feature"; feat: string | null; shown: string; screen: string | null };

export function build(): { features: Feature[]; lines: Line[]; matrix: { grp: string; pos: number; label: string; cells: string[] }[] } {
  const at = screens();
  const byWords = new Map<string, Feature>();
  const names = new Set<string>();
  const lines: Line[] = [];
  for (const plan of PLANS) {
    const card = ALL_PLAN_CARDS.find((c) => c.id === plan)!;
    let heading = "";
    card.features.forEach((shown, i) => {
      if (/^#~? /.test(shown)) {
        heading = shown.replace(/^#~? /, "");
        lines.push({ plan, pos: i + 1, kind: "heading", feat: null, shown, screen: null });
        return;
      }
      const words = shown.replace(/^~ /, ""), soon = shown.startsWith("~ ");
      const screen = at[plan].get(words) || null;
      if (words.startsWith("Everything in ")) {
        lines.push({ plan, pos: i + 1, kind: "inherit", feat: null, shown, screen });
        return;
      }
      let x = byWords.get(words);
      if (!x) {
        const area = areaOf(heading, words);
        const support = words.startsWith("Support access only with your approval");
        let feat = support ? "support.access" : `${area}.${slug(words)}`;
        while (names.has(feat)) feat += "_2";
        names.add(feat);
        x = { feat, area, words, from: plan, soon, slots: SLOTS.filter((s) => s[1].test(words)).map((s) => s[0]), rest: REST[words] ?? null };
        byWords.set(words, x);
      }
      if (x.soon !== soon) throw new Error(`one line, two states: ${words}`);
      lines.push({ plan, pos: i + 1, kind: "feature", feat: x.feat, shown, screen });
    });
  }
  const s = readFileSync(`${ROOT}src/routes/plans.tsx`, "utf8");
  const i = s.indexOf("const compare: { group"), j = s.indexOf("\n];", i);
  // the table is plain data (strings only); it is read, never run with anything else in reach
  const groups = new Function(`"use strict";return (${s.slice(s.indexOf("= [", i) + 2, j + 2)})`)() as { group: string; rows: Record<string, string>[] }[];
  let pos = 0;
  const matrix = groups.flatMap((g) =>
    g.rows.map((r) => {
      const bp = r.business_pro ?? r.business, prem = r.business_premium ?? bp;
      const cells = [r.basic, r.pro, r.business, bp, prem, r.business_max ?? prem];
      if (cells.some((c) => typeof c !== "string" || !c)) throw new Error(`an empty cell in the price table: ${r.label}`);
      return { grp: g.group, pos: ++pos, label: r.label!, cells: cells as string[] };
    }),
  );
  return { features: [...byWords.values()], lines, matrix };
}

export function seed(): string {
  const { features, lines, matrix } = build();
  const out: string[] = [];
  const put = (head: string, rows: string[], tail: string) => {
    out.push(head, rows.map((r) => `  ${r}`).join(",\n"), tail, "");
  };
  put("insert into pkg_seed_feature (feat, area, words, from_plan, soon, slots, rest) values",
    features.map((f) => `(${q(f.feat)}, ${q(f.area)}, ${q(f.words)}, ${q(f.from)}, ${f.soon}, ${arr(f.slots)}, ${q(f.rest)})`), ";");
  put("insert into pkg_seed_card (plan, pos, kind, feat, shown, screen) values",
    lines.map((l) => `(${q(l.plan)}, ${l.pos}, ${q(l.kind)}, ${q(l.feat)}, ${q(l.shown)}, ${q(l.screen)})`), ";");
  put("insert into pkg_seed_price (pos, grp, label, basic, pro, business, business_pro, business_premium, business_max) values",
    matrix.map((m) => `(${m.pos}, ${q(m.grp)}, ${q(m.label)}, ${m.cells.map(q).join(", ")})`), ";");
  put("insert into pkg_seed_demo (plan, file, version, sha256, sha512) values",
    DEMOS.map(([p, f, v]) => {
      const b = readFileSync(ROOT + f);
      return `(${q(p)}, ${q(f)}, ${q(v)}, ${q(createHash("sha256").update(b).digest("hex"))}, ${q(createHash("sha512").update(b).digest("hex"))})`;
    }), ";");
  return out.join("\n").replace(/\n;/g, ";").trimEnd();
}

if (import.meta.main) {
  if (process.argv.includes("--write")) {
    const s = readFileSync(SRC, "utf8"), a = s.indexOf(MARK[0]), b = s.indexOf(MARK[1]);
    if (a < 0 || b < a) throw new Error("the seed marks are missing in the E290 source");
    writeFileSync(SRC, s.slice(0, a) + MARK[0] + "\n" + seed() + "\n" + s.slice(b));
  } else console.log(seed());
}
