/**
 * What a company gets one step up when it reaches the end of its package (his 29 Dec 2026 13:39 word: no error, an offer with an Upgrade button).
 * The names and prices come from the one price list; the numbers are the package table's own (SQL E290, held equal by package-truth.test.ts).
 */
import { ALL_PLAN_CARDS, money } from "@/lib/plans";

export type OfferKey = "people" | "pipelines" | "stages" | "forms" | "fields" | "rules" | "client-page" | "invoices";
type Plan = "business" | "business_pro" | "business_premium" | "business_max";
const NEXT: Record<OfferKey, Partial<Record<string, [Plan, string]>>> = {
  people: { pro: ["business", "60 people"], business: ["business_pro", "570 people"], business_pro: ["business_premium", "7,000 people"], business_premium: ["business_max", "unlimited people"] },
  pipelines: { pro: ["business_pro", "3 pipelines"], business: ["business_pro", "3 pipelines"], business_pro: ["business_premium", "unlimited pipelines"] },
  stages: { pro: ["business_pro", "unlimited deal stages"], business: ["business_pro", "unlimited deal stages"] },
  forms: { pro: ["business", "3 web forms"], business: ["business_pro", "unlimited web forms"] },
  fields: { pro: ["business", "25 custom fields"], business: ["business_pro", "unlimited custom fields"] },
  rules: { business_pro: ["business_premium", "unlimited automation rules"] },
  "client-page": { business: ["business_premium", "the client page, where your clients see their quotes, invoices and cases"], business_pro: ["business_premium", "the client page, where your clients see their quotes, invoices and cases"] },
  invoices: { business: ["business_premium", "invoices and payment tracking"], business_pro: ["business_premium", "invoices and payment tracking"] },
};

/** The offer for this end, or null when there is nothing above it. */
export function offerFor(key: OfferKey, plan: string | null | undefined): { plan: Plan; title: string; words: string } | null {
  const n = NEXT[key][plan ?? ""], card = n && ALL_PLAN_CARDS.find((x) => x.id === n[0]);
  return n && card ? { plan: n[0], title: `${card.name} has ${n[1]}`, words: `${money(card.monthly)} a month, one price for the whole company.` } : null;
}
