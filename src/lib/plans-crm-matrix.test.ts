// His 29 Dec 2026 05:22 word: his CRM table stands in the price matrix. Not built yet, so no new row may say Included.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

import { soonLine } from "./coming-soon-pure";
import { ALL_PLAN_CARDS, CRM_SOON } from "./plans";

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
  "Single sign-on (SAML)",
  "Audit record export",
  "One account for many companies and domains",
  "Dedicated account manager",
  "Dedicated server resources",
  "On your own servers or a private cloud",
  "Uptime guarantee (99.99%)"
];

describe("CRM rows of the price matrix", () => {
  it("every row of his table is there once", () => {
    for (const r of ROWS) expect(group.split(`label: "${r}"`).length).toBe(2);
  });
  it("only what works today says Included", () => {
    expect(group.match(/"Included"/g)?.length).toBe(2);
  });
  it("the enterprise rows belong to Business Max alone", () => {
    for (const r of ROWS.slice(ROWS.indexOf("Single sign-on (SAML)"))) {
      const b = group.slice(group.indexOf(`label: "${r}"`)).split("},")[0];
      expect(b).toContain('business_premium: "—"');
      expect(b).toContain('business_max: "Coming soon"');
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
  it("no line is lost: 24, 27, 22, 17", () => {
    expect(Object.values(CRM_SOON).map((l) => l.length)).toEqual([24, 27, 22, 17]);
  });
  it("no second factor is promised (his 10 Nov 2026 law)", () => {
    expect(ALL_PLAN_CARDS.flatMap((c) => c.features).join(" ")).not.toMatch(/two-factor|2FA/i);
  });
});

it("his 29 Dec 06:23 final word: these lines stand on no card and in no matrix row", () => {
  const t = (readFileSync("src/lib/plans.ts", "utf8") + readFileSync("src/routes/plans.tsx", "utf8")).toLowerCase();
  for (const w of ["two-factor authentication", "data stays on your own server", "unlimited everything", "unlimited storage", "whatsapp", "stripe"]) expect(t.includes(w)).toBe(false);
});
