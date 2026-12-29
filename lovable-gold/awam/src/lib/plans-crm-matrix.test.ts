// His 29 Dec 2026 05:22 word: his CRM table stands in the price matrix. Not built yet, so no new row may say Included.
import { describe, expect, it } from "bun:test";
import { readFileSync } from "node:fs";

const page = readFileSync("src/routes/plans.tsx", "utf8");
const group = page.slice(page.indexOf('group: "CRM and sales"'), page.indexOf('group: "Ownership and control"'));
const ROWS = [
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
    for (const r of ROWS.slice(15)) {
      const b = group.slice(group.indexOf(`label: "${r}"`)).split("},")[0];
      expect(b).toContain('business_premium: "—"');
      expect(b).toContain('business_max: "Coming soon"');
    }
  });
});
