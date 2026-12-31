import { describe, expect, test } from "bun:test";
import { readFileSync } from "node:fs";
import { join } from "node:path";

import { MAX_MONTHLY_PRICE, MAX_RHYTHMS, alertText,
  alertTone, blockedNote, cycleWords, dayLine, firstAllowed, monthLine, parseDayCounter, rhythmBlocked, rhythmSaving, type RhythmAnswer } from "./billing-rhythm";
import { BILLING_PRODUCTS } from "../../server/config/billing-products";
import { PRICE_VERIFIED } from "./answer-verify";

const root = join(import.meta.dir, "..", "..");
const r = (p: string) => readFileSync(join(root, p), "utf8");

// His 22 Dec 2026 03:46 PKT words (R1..R14), row 11 P8 AW-BILL.
describe("Business Max billing rhythm", () => {
  test("R1: 3 months first, 6 months second; prices are 2.25x and 4.5x monthly (25% saving each)", () => {
    expect(MAX_RHYTHMS.map((x) => x.id)).toEqual(["quarterly", "six_monthly"]);
    expect(MAX_RHYTHMS.map((x) => x.label)).toEqual(["Every 3 months", "Every 6 months"]);
    expect(MAX_RHYTHMS.map((x) => x.price)).toEqual([281250, 562500]);
    expect(MAX_RHYTHMS[0]!.price).toBe(MAX_MONTHLY_PRICE * 2.25);
    expect(MAX_RHYTHMS[1]!.price).toBe(MAX_MONTHLY_PRICE * 4.5);
    expect([rhythmSaving("quarterly"), rhythmSaving("six_monthly")]).toEqual([93750, 187500]);
    expect(2 * rhythmSaving("quarterly") + rhythmSaving("six_monthly")).toBe(375000); // his policy line: £375,000 over twelve months
  });

  test("R14: the five product ids are the same in the browser list, the Bun list and the Rust list", () => {
    const rust = r("server/rust/billx_core.rs");
    const want: [string, string, number][] = [
      ["POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY", "44ba4f25-03ae-4993-b446-12a3ca855ea6", 21000],
      ["POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY", "49dbf040-e3be-4b12-8ce8-e2dc2ad944e0", 210000],
      ["POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY", "ed0708d6-9772-4991-9dce-8f76b01ea237", 125000],
      ["POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH", "5463349a-5ac6-4f41-8247-6fcba43b75c7", 562500],
      ["POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH", "ca01ff21-45fb-4293-bbbc-0ad8026a9ae4", 281250],
    ];
    const ts = r("server/config/billing-products.ts");
    const inst = r("docs/cursor-work/server/polar-engine-install.sh");
    const sql = r("docs/cursor-work/sql/E256_max_billing_rhythm.sql");
    for (const [key, id, price] of want) {
      expect(rust).toContain(`p("${key}", "${id}"`);
      expect(rust).toMatch(new RegExp(`p\\("${key}", "${id}".*${price}\\)`));
      expect(ts).toContain(key);
      expect(ts).toContain(id);
      expect(inst).toContain(`${key} ${id}`);
      expect(sql).toContain(id);
      expect((BILLING_PRODUCTS as Record<string, unknown>)[key]).toBeDefined();
    }
    expect(MAX_RHYTHMS[0]!.productKey).toBe("POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH");
    expect(MAX_RHYTHMS[1]!.productKey).toBe("POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH");
  });

  test("R12: strict alternation on screen follows the server answer; an unknown answer blocks nothing on screen", () => {
    const after3: RhythmAnswer = { ok: true, rhythm: { has_periods: true, last_cycle: "quarterly", next_cycle: "six_monthly", blocked_cycle: "quarterly" } };
    const after6: RhythmAnswer = { ok: true, rhythm: { has_periods: true, last_cycle: "six_monthly", next_cycle: "quarterly", blocked_cycle: "six_monthly" } };
    expect([rhythmBlocked(after3, "quarterly"), rhythmBlocked(after3, "six_monthly")]).toEqual([true, false]);
    expect([rhythmBlocked(after6, "quarterly"), rhythmBlocked(after6, "six_monthly")]).toEqual([false, true]);
    expect([firstAllowed(after3), firstAllowed(after6), firstAllowed(undefined)]).toEqual(["six_monthly", "quarterly", "quarterly"]);
    expect(rhythmBlocked(undefined, "quarterly")).toBe(false);
    expect(rhythmBlocked({ ok: false }, "quarterly")).toBe(false);
    expect(rhythmBlocked({ ok: true, rhythm: { has_periods: false, last_cycle: null, next_cycle: null, blocked_cycle: null } }, "six_monthly")).toBe(false);
    expect(blockedNote("quarterly")).toContain("next period is 6 months");
    expect(blockedNote("six_monthly")).toContain("next period is 3 months");
  });

  test("R6: the day counter says only what the numbers say; 31-day and 30-day months; the switch", () => {
    expect(dayLine({ known: true, month_day: 1, month_days: 31, month_days_left: 30 })).toBe("Day 1 of 31 · 30 days left");
    expect(dayLine({ known: true, month_day: 30, month_days: 30, month_days_left: 0 })).toBe("Day 30 of 30 · 0 days left");
    expect(dayLine({ known: true, month_day: 29, month_days: 30, month_days_left: 1 })).toBe("Day 29 of 30 · 1 day left");
    expect(dayLine({ known: true, day: 3, period_days: 28, days_left: 25 })).toBe("Day 3 of 28 · 25 days left");
    expect(dayLine({ known: false, month_day: 1, month_days: 31, month_days_left: 30 })).toBeNull();
    expect(dayLine({ known: true })).toBeNull();
    expect(dayLine({ known: true, month_day: 0, month_days: 31, month_days_left: 31 })).toBeNull();
    expect(dayLine(null)).toBeNull();
    expect(monthLine({ known: true, month: 2, months: 6 })).toBe("Month 2 of 6");
    expect(monthLine({ known: true, month: 1, months: 1 })).toBeNull();
    expect([parseDayCounter(null), parseDayCounter("on"), parseDayCounter("off"), parseDayCounter("x")]).toEqual([true, true, false, true]);
    expect([cycleWords("quarterly"), cycleWords("six_monthly"), cycleWords("monthly"), cycleWords("zzz")]).toEqual(["Every 3 months", "Every 6 months", "Monthly", ""]);
  });

  test("alerts 5, 3, 2, 1 days, grace purple yellow red, frozen; none says nothing", () => {
    for (const k of ["days_5", "days_3", "days_2", "day_1", "grace_1", "grace_2", "grace_3", "stopped"]) expect(alertText(k)).toBeTruthy();
    expect(alertText("days_14")).toBeNull();
    expect(alertTone("grace_1")).toBe("purple");
    expect(alertTone("grace_2")).toBe("yellow");
    expect(alertTone("grace_3")).toBe("red");
    expect(alertText("grace_3", "2027-03-03T12:00:00Z")).toContain("12:00 UTC on 3 March");
    expect(alertText("none")).toBeNull();
    expect(alertText(undefined)).toBeNull();
    expect(alertText("stopped")).toContain("mail is kept safe");
    expect(alertText("stopped")).toContain("Please pay your bill and continue your services.");
  });

  test("R13: the answer travels the signed road, and the screens are wired", () => {
    expect(PRICE_VERIFIED).toContain("billing.rhythm");
    expect(r("server/rust/ansign_core.rs")).toContain("/rpc/billing.rhythm");
    expect(r("src/lib/billing-rhythm.ts")).toContain('rpc<RhythmAnswer>("billing.rhythm"');
    for (const f of ["src/routes/plans.tsx", "src/routes/index.tsx"]) {
      const s = r(f);
      expect(s).toContain('p.id === "business_max" && cycle === "yearly"');
      expect(s).toContain("<MaxRhythmSelect");
      expect(s).toContain("<MaxRhythmCheckout");
      expect(s).toContain("<PlanCheckoutButton"); // every other card and Max monthly keep their own button (R2)
    }
    expect(r("src/routes/app.billing.tsx")).toContain("<BillingDays />");
    expect(r("src/routes/app.settings.appearance.tsx")).toContain("<BillingDaySettings />");
    expect(r("src/components/site/MaxRhythm.tsx")).not.toContain("requireSignIn"); // his 05:12 word: Max goes straight to the Polar checkout
    expect(r("src/routes/app.tsx")).toContain('stop_reason === "paid_until_passed"');
    expect(r("src/routes/trial-ended.tsx")).toContain("Your paid period has ended");
    expect(r("src/routes/app.tsx")).toContain("<BillingAlertBanner />"); // the reminder shows inside the app, on every page
    expect(r("src/components/app/billing/BillingAlertBanner.tsx")).toContain("alertText(level,");
    expect(r("src/components/app/billing/FreezeLayer.tsx")).toContain("FREEZE_POPUP");
    expect(r("src/routes/app.tsx")).toContain("<FreezeLayer");
    expect(r("src/routes/app.billing.tsx")).toContain('label="Pay now"');
    // his 22 Dec 05:36 word: Business Premium and Business Max on the Billing page too, Max with the same 3/6-month dropdown
    expect(r("src/routes/app.billing.tsx")).toContain("{ALL_PLAN_CARDS.map((plan) => (");
    expect(r("src/routes/app.billing.tsx")).not.toContain("{WORKSPACE_PLANS.map((plan) => (");
    expect(r("src/routes/app.billing.tsx")).toContain("<MaxRhythmCheckout rhythm={rhythm} answer={rhythmAnswer} source=\"billing\" label={label} changePlan />");
  });

  test("R2: Max monthly is untouched; R8: best value is never shown", () => {
    const plans = r("src/lib/plans.ts");
    expect(plans).toContain("monthly: 125000");
    expect(r("src/components/site/PlanCheckoutButton.tsx")).toContain("`POLAR_PRODUCT_PLAN_${planId.toUpperCase()}_${cycle.toUpperCase()}`");
    for (const f of ["src/components/site/MaxRhythm.tsx", "src/routes/billing-policy.tsx", "src/components/app/billing/BillingDays.tsx", "src/routes/plans.tsx", "src/routes/index.tsx"]) {
      expect(r(f).toLowerCase()).not.toContain("best value");
    }
    for (const x of MAX_RHYTHMS) expect(x.note.toLowerCase()).not.toContain("best value");
  });

  test("R9, R10, R11: the Billing Policy page, the card line and the footer section", () => {
    const p = r("src/routes/billing-policy.tsx");
    for (const id of ["plans-and-prices", "billing-and-renewal", "business-max-periods", "changing-your-package", "users-and-seats", "cancelling", "refunds", "payments", "billing-faq"]) {
      expect(p).toContain(`id="${id}"`);
    }
    expect(p).toContain("Why we do not refund");
    expect(p).toContain("The two periods take turns.");
    expect(p).toContain("Your billing period starts on the day you buy.");
    expect(p).toContain("merchant of record");
    expect(p).toContain("single, predictable payment");
    expect(p).toContain("We give a 3-day trial"); // his own refund reason, first in the list (his 22 Dec 04:32 word)
    expect(p).toContain("one\n          dropdown");
    expect(p).not.toContain("three billing cycles");
    expect(p).not.toContain("over twelve months");
    expect(p).toContain("3 grace days");
    expect(p).toContain("Please pay your bill and continue your services.");
    expect(p).toContain("For enquiries, write to");
    expect(p).toContain("Two 3-month periods in a row are never possible");
    expect(p).toContain("merchant of record");
    expect(p).not.toContain("Need a different arrangement");
    expect(p).toContain("<SiteNav />");
    expect(p.toLowerCase()).not.toContain("money back");
    const link = r("src/components/site/PolicyGuidanceLink.tsx");
    expect(link).toContain("For further questions, please visit our");
    expect(link).toContain("Billing &amp; Seats Policy");
    const foot = r("src/components/site/SiteFooter.tsx");
    expect(foot).toContain('title: "Billing & Seats Policy"'); // his 31 Dec 2026 23:07 word: one name, all its information in one place
    expect(foot).not.toContain('label: "Billing Policy"');
    expect(foot).toContain('hash: "refunds"');
    expect(foot).toContain('hash: "users-and-seats"');
  });
});
