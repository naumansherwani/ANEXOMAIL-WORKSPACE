// His 29 Dec 2026 05:22 word: his CRM table stands in the price matrix. A cell says more than Coming soon only with a live proof for that very package.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import { soonLine } from "./coming-soon-pure";
import { ALL_PLAN_CARDS, chatLines, CRM_SOON } from "./plans";

const page = readFileSync("src/routes/plans.tsx", "utf8");
const group = page.slice(page.indexOf('group: "CRM and sales"'), page.indexOf('group: "Ownership and control"'));
const ROWS = [
  "Sales pipelines and stages",
  "Drag and drop web forms",
  "Every email becomes a trackable lead",
  "Shared team inbox: mails assigned like tickets",
  "Every email, call note, invoice and case of a customer on one timeline",
  "Email sequences that stop when the customer answers",
  "If this, then that: your own rules",
  "Quote and proposal builder",
  "Customer signs the quote with a click",
  "Invoices and payments on the customer record",
  "Customer portal: quotes, invoices, cases, documents",
  "Your own logo on the portal and quotes",
  "Forecast against target, per person",
  "Build your own reports",
  "Reports mailed to management on a schedule",
  "Lead scoring by your own rules",
  "New leads shared out in turn",
  "Response timers and escalation",
  "API and events to your own systems",
  "Audit record export",
  "One account for many companies and domains",
];

describe("CRM rows of the price matrix", () => {
  it("every row of his table is there once", () => {
    for (const r of ROWS) expect(group.split(`label: "${r}"`).length).toBe(2);
  });
  it("only what works today says Included", () => {
    const seen = (JSON.parse(readFileSync("docs/claude/state/LIVE-FEATURE-PROOF.json", "utf8")) as { proofs: { line: string; packages: string[] }[] }).proofs;
    for (const r of ROWS) {
      const b = group.slice(group.indexOf(`label: "${r}"`)).split("},")[0]!;
      for (const [, plan, cell] of b.matchAll(/(basic|pro|business\w*): "([^"]*)"/g))
        if (cell !== "—" && !cell!.startsWith("Coming soon")) expect([r, plan, seen.some((p) => p.line === r && p.packages.includes(plan!))]).toEqual([r, plan, true]);
    }
  });
  it("the enterprise rows belong to Business Max alone", () => {
    for (const r of ROWS.slice(ROWS.indexOf("Audit record export"))) {
      const b = group.slice(group.indexOf(`label: "${r}"`)).split("},")[0];
      expect(b).toContain('business_premium: "—"');
      expect(b).toMatch(/business_max: "(Coming soon|Included)"/);
    }
  });
});

describe("his 29 Dec 2026 05:36 lists on the four company cards", () => {
  it("every line stands on its own card, marked Coming soon, once", () => {
    for (const [id, lines] of Object.entries(CRM_SOON)) {
      const card = ALL_PLAN_CARDS.find((c) => c.id === id)!;
      for (const l of lines) expect(card.features.filter((f) => f === soonLine(l)).length).toBe(1);
    }
  });
  it("no line is lost after his 30 Dec 2026 words: 22, 27, 22, 8", () => {
    expect(Object.values(CRM_SOON).map((l) => l.length)).toEqual([22, 27, 22, 8]);
  });
  it("no second factor is promised (his 10 Nov 2026 law)", () => {
    expect(ALL_PLAN_CARDS.flatMap((c) => c.features).join(" ")).not.toMatch(/two-factor|2FA/i);
  });
});

it("his 29 Dec 06:23 final word: these lines stand on no card and in no matrix row", () => {
  const t = (readFileSync("src/lib/plans.ts", "utf8") + readFileSync("src/routes/plans.tsx", "utf8")).toLowerCase();
  for (const w of ["two-factor authentication", "data stays on your own server", "unlimited everything", "unlimited storage", "whatsapp", "stripe"]) expect(t.includes(w)).toBe(false);
});

it("his 30 Dec 2026 11:33 and 12:11 words: what he deleted stands on no card and in no matrix row", () => {
  const t = (readFileSync("src/lib/plans.ts", "utf8") + readFileSync("src/routes/plans.tsx", "utf8")).toLowerCase();
  for (const w of ["single sign-on", "saml", "99.99", "account manager", "dedicated server", "on-premise", "private cloud", "white-glove", "training sessions", "quarterly business review", "direct engineering", "security review and compliance", "open tracking on", "click tracking on", "clients pay online"])
    expect([w, t.includes(w)]).toEqual([w, false]);
});

it("two people on one quote: only Business Premium and Business Max", () => {
  const has = ALL_PLAN_CARDS.filter((c) => c.features.some((f) => f.includes("Two people write one quote together"))).map((c) => c.id as string);
  expect(has).toEqual(["business_premium", "business_max"]);
});

it("ANEXOChat stands on no card and in no price row (his 30 Dec 2026 13:20 word); its waiting list is equal for every company package (his 12:14 word)", () => {
  const plain = (id: Parameters<typeof chatLines>[0]) => chatLines(id).map((l) => l.replace(/[\d.]+(MB|GB)/, "N").replace(/^(~ )(8K v|V)ideo calls, up to \d+/, "$1Video calls, up to N"));
  for (const id of ["business", "business_pro", "business_premium", "business_max"] as const) {
    expect(ALL_PLAN_CARDS.find((c) => c.id === id)!.features.some((f) => chatLines(id).includes(f))).toBe(false);
  }
  expect(readFileSync("src/routes/plans.tsx", "utf8")).not.toMatch(/label: "[^"]*ANEXOChat/);
  expect(plain("business_premium")).toEqual(plain("business_pro"));
  expect(plain("business_max")).toEqual(plain("business_pro"));
  expect(plain("business_pro").slice(0, plain("business").length)).toEqual(plain("business"));
});
