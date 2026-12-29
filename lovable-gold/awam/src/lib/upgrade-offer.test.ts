import { describe, expect, test } from "bun:test";
import { offerFor } from "./upgrade-offer";

// src/lib/upgrade-offer.ts: his 29 Dec 2026 13:39 word, at the end of a package an offer with one button, never an error, never a lock sign
describe("upgrade-offer.ts", () => {
  test("Business at its 60 people is offered Business Pro with 570 people and the real price", () => {
    const o = offerFor("people", "business");
    expect(o?.plan).toBe("business_pro");
    expect(o?.title).toBe("Business Pro has 570 people");
    expect(o?.words).toMatch(/^£[\d,]+ a month, one price for the whole company\.$/);
  });
  test("the client page and invoices of Business and Business Pro point to Business Premium", () => {
    for (const p of ["business", "business_pro"]) {
      expect(offerFor("client-page", p)?.plan).toBe("business_premium");
      expect(offerFor("invoices", p)?.plan).toBe("business_premium");
    }
  });
  test("Business Max has nothing above it and a missing plan gets no offer", () => {
    for (const k of ["people", "pipelines", "stages", "forms", "fields", "rules", "client-page", "invoices"] as const) {
      expect(offerFor(k, "business_max")).toBeNull();
      expect(offerFor(k, null)).toBeNull();
    }
  });
  test("an offer never names a lock and never a technology word", () => {
    const o = offerFor("stages", "business");
    expect(JSON.stringify(o)).not.toMatch(/lock|locked|rust|sql|engine|database/i);
  });
});
