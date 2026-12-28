/**
 * Founder billing hooks (revenue truth only). FOUNDER SIDE ONLY: moved out of the awam billing file on
 * 26 Dec 2026 by his 11:48 word ("AWAM AUR FOUNDER AUR HUB KABHI MIX NAHI HO SAKTAY FORERVER"), so no founder door sits in awam code
 * and the awam engine is never asked for a founder door. Used only by src/routes/app.founder_.billing.tsx.
 * His 28 Dec 2026 09:23 words: "MERE PASS SIRF POLAR NE PAISA SEND KERNA HAI ACCOUNTS MAIN WOH MERI TARF AYE GA, BILLING MAILBOXES MERE PASS KAHAN PE HAI??? YEH FIX KERO":
 * the customer reply queue of billing@ left the founder; it is the Resolution Hub door support/replies (AD87). The founder keeps only what Polar pays him.
 */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";

const get = <T>(procedure: string, path: string, input?: unknown) =>
  rpcOrRest<T>(procedure, { path }, input);

export type RevenueTruth = {
  mrr: number;
  arr: number;
  currency: string;
  paying_tenants: number;
  trialing: number;
  past_due: number;
  churn_30d: number;
  by_plan: { plan: string; tenants: number; mrr: number }[];
  unpaid_total: number;
};

export function useRevenueTruth() {
  return useQuery<RevenueTruth, ApiError>({
    queryKey: ["billing", "founder", "revenue"],
    queryFn: () => get<RevenueTruth>("billing.revenueTruth", "/api/founder/billing/revenue"),
    retry: false,
  });
}
