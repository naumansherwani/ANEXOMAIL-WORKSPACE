import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";

// His 14 Dec 2026 word on the seat policy wording: LIKH DO I LIKE IT.
const page = readFileSync(join(import.meta.dir, "..", "routes", "billing-policy.tsx"), "utf8");

describe("billing policy: users and seats", () => {
  test("the approved wording is on the page", () => {
    expect(page).toContain("Users and seats");
    expect(page).toContain("Basic 5, Pro 20, Business 60");
    expect(page).toContain("Business Max includes unlimited users");
    expect(page).toContain("A company can never have more users than its plan includes");
    expect(page).toContain("share the seats of that account");
    expect(page).toContain("resolved@anexomail.com");
    expect(page).toContain("within 48 business hours (Monday to Friday)");
  });
  test("the backend cap is never named", () => {
    // the Business Max PRICE (£125,000 a month) is public; the backend user cap is never named as a number of people
    expect(page).not.toMatch(/125[,.]?000\s*(users|people|seats|user)/i);
  });
});
