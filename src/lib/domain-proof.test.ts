import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { proofWords } from "./domains";

describe("domain proof (SQL E243) and the own-resolver lookup", () => {
  test("a signed proof line is said in plain words, nothing is said without one", () => {
    expect(proofWords({ recorded: true, seq: 7, head: { signed: true, stored: true, alg: "ed25519+ml-dsa-65" } })).toBe(
      "Check 7 of your company's domain record, signed with Ed25519 and ML-DSA-65.",
    );
    expect(proofWords({ recorded: true, seq: 3, head: { signed: false, stored: false, alg: "x" } })).toBe("Check 3 of your company's domain record, saved.");
    expect(proofWords({ recorded: false, reason: "too_many" })).toBeNull();
    expect(proofWords(null)).toBeNull();
    expect(proofWords(undefined)).toBeNull();
  });

  test("the Domains page never asks an outside DNS service from the browser", () => {
    const src = readFileSync(new URL("../routes/app.domains.tsx", import.meta.url), "utf8");
    expect(src.includes("dns-query")).toBe(false);
    expect(src.includes("lookupDomain(")).toBe(true);
    expect(src.includes("Back — fix the domain")).toBe(true);
    expect(src.includes("Make me the owner")).toBe(true);
  });
});

import { domainErrorText } from "./domains";
test("internal codes never reach the customer screen (15 Dec live look)", () => {
  for (const c of ["procedure_not_in_rust", "unknown_proc", "migration_sql_missing", "some_internal_code", undefined]) {
    const w = domainErrorText(c as string | undefined);
    expect(w).not.toMatch(/_/);
    expect(w).not.toMatch(/\(/);
  }
  expect(domainErrorText("procedure_not_in_rust")).toBe("This part is not available yet. Please try again a little later.");
  expect(domainErrorText("owner_already_set")).toBe("This mailbox already has an owner.");
});
