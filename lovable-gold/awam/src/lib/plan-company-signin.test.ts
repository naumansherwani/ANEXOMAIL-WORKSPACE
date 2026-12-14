import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import * as plans from "./plans";

// S5 TWO-ID (his 15 Dec 2026 word): both card lines on every Business package, never on Basic or Pro (they keep name@anexomail.com only).
const all = (plans as unknown as { ALL_PLAN_CARDS: Array<{ id: string; features: string[] }> }).ALL_PLAN_CARDS;

describe("company sign-in lines on the plan cards", () => {
  test("his two lines, word for word", () => {
    expect(plans.COMPANY_SIGNIN_LINES).toEqual([
      "Sign in with your company address too, once your domain is verified",
      "Your team signs in with name@yourcompany.com or name@anexomail.com — same account",
    ]);
  });
  test("Business, Business Pro, Business Premium and Business Max carry both lines", () => {
    for (const id of plans.COMPANY_SIGNIN_PLANS) {
      const card = all.find((c) => c.id === id);
      expect(card).toBeTruthy();
      for (const l of plans.COMPANY_SIGNIN_LINES) expect(card!.features).toContain(l);
    }
  });
  test("Basic and Pro do not (their sign-in name is @anexomail.com only)", () => {
    for (const id of ["basic", "pro"]) {
      const card = all.find((c) => c.id === id);
      expect(card).toBeTruthy();
      for (const l of plans.COMPANY_SIGNIN_LINES) expect(card!.features).not.toContain(l);
    }
  });
  test("the SQL rule names the same four packages and never Basic or Pro", () => {
    const sql = readFileSync(new URL("../../docs/cursor-work/sql/E242_two_id_sign_in_names.sql", import.meta.url), "utf8");
    expect(sql).toContain("in ('business', 'business_pro', 'business_premium', 'business_max')");
  });
});
