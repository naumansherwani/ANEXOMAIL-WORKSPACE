/**
 * Phase 21 — Billing Platform (transport only).
 *
 * Workspace plans (Basic £40 · Pro £105 · Business £360 · Business Pro £2,850 — flat per company) sirf anexomail.com ke
 * liye — AI plans yahan kabhi nahi (woh ai.anexomail.com par hai).
 * NO DUPLICATE: proration, tax, invoice numbering, VAT aur receipts sab server
 * par. UI sirf sach dikhati hai.
 */

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";

import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";

export type WorkspacePlanId = "basic" | "pro" | "business" | "business_pro" | "business_max";

export type Subscription = {
  plan: WorkspacePlanId | null;
  state: "trialing" | "active" | "past_due" | "cancelled" | "none";
  seats: number;
  seats_used: number;
  price_per_seat: number;
  /** Family account: plan muft aur umar bhar ka (baqi sab asli buyer jaisa). */
  lifetime?: boolean;
  currency: string;
  interval: "month" | "year";
  renews_at: string | null;
  cancel_at: string | null;
  storage_per_mailbox_gb: number | null;
  /** E87: v6 flat plan ka user cap (Basic = 5); null = purane per-seat plans. */
  user_cap?: number | null;
  /** E87: shared pool GB (Basic = 15); null = per-mailbox model. */
  storage_pooled_gb?: number | null;
  /** E230 (12 Dec 2026): the package name the server reads from the chart (package_fact, workspace_plans) for every package, Business Premium and Business Max included. */
  display_name?: string | null;
};

export type Invoice = {
  id: string;
  number: string;
  state: "paid" | "open" | "void";
  subtotal: number;
  tax: number;
  total: number;
  currency: string;
  period_start: string | null;
  period_end: string | null;
  issued_at: string;
  paid_at: string | null;
  pdf_url: string | null;
};

export type TaxProfile = {
  legal_name: string | null;
  country: string | null;
  vat_number: string | null;
  vat_validated: boolean;
  reverse_charge: boolean;
  address: string | null;
};

export type PaymentMethod = {
  id: string;
  brand: string;
  last4: string;
  exp: string;
  default: boolean;
};

export type PlanChangePreview = {
  plan: WorkspacePlanId;
  seats: number;
  charge_now: number;
  credit_back: number;
  next_total: number;
  currency: string;
  effective_at: string;
};

const get = <T>(procedure: string, path: string, input?: unknown) =>
  rpcOrRest<T>(procedure, { path }, input);

export function useSubscription() {
  return useQuery<Subscription, ApiError>({
    queryKey: ["billing", "subscription"],
    queryFn: () => get<Subscription>("billing.subscription", "/api/billing/subscription"),
    retry: false,
  });
}

export function useInvoices() {
  return useQuery<{ invoices: Invoice[] }, ApiError>({
    queryKey: ["billing", "invoices"],
    queryFn: () => get<{ invoices: Invoice[] }>("billing.invoices", "/api/billing/invoices"),
    retry: false,
  });
}

export function useTaxProfile() {
  return useQuery<TaxProfile, ApiError>({
    queryKey: ["billing", "tax"],
    queryFn: () => get<TaxProfile>("billing.tax", "/api/billing/tax"),
    retry: false,
  });
}

export function usePaymentMethods() {
  return useQuery<{ methods: PaymentMethod[] }, ApiError>({
    queryKey: ["billing", "methods"],
    queryFn: () => get<{ methods: PaymentMethod[] }>("billing.methods", "/api/billing/methods"),
    retry: false,
  });
}

export function useSaveTaxProfile() {
  const qc = useQueryClient();
  return useMutation<TaxProfile, ApiError, Partial<TaxProfile>>({
    mutationFn: (body) =>
      rpcOrRest<TaxProfile>(
        "billing.saveTax",
        { path: "/api/billing/tax", method: "POST", body },
        body,
      ),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["billing", "tax"] }),
  });
}

export function usePreviewPlanChange() {
  return useMutation<PlanChangePreview, ApiError, { plan: WorkspacePlanId; seats: number }>({
    mutationFn: (body) =>
      rpcOrRest<PlanChangePreview>(
        "billing.previewChange",
        { path: "/api/billing/preview", method: "POST", body },
        body,
      ),
  });
}

export function useChangePlan() {
  const qc = useQueryClient();
  return useMutation<Subscription, ApiError, { plan: WorkspacePlanId; seats: number }>({
    mutationFn: (body) =>
      rpcOrRest<Subscription>(
        "billing.changePlan",
        { path: "/api/billing/change", method: "POST", body },
        body,
      ),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["billing", "subscription"] });
      void qc.invalidateQueries({ queryKey: ["billing", "invoices"] });
    },
  });
}

/**
 * B6 (G16): Polar customer portal — cancel / card / VAT. Server (Rust `billing.portal`, Bun fallback) signs the
 * request to the Polar engine; the browser only receives the portal URL. No secret, no card form here.
 */
export function useBillingPortal() {
  return useMutation<{ url: string }, ApiError, void>({
    mutationFn: () =>
      rpcOrRest<{ url: string }>("billing.portal", { path: "/api/billing/portal", method: "POST", body: {} }, {}),
  });
}

/** Founder view: revenue truth across every tenant. */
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

export type FounderReply = {
  id: string;
  user_id: string | null;
  thread_id: string | null;
  customer_email: string;
  subject: string;
  plan: WorkspacePlanId;
  response_due_hours: 12 | 24 | 48 | 72;
  received_at: string;
  respond_by: string;
  state: "awaiting_reply" | "replied" | "closed";
  replied_at: string | null;
  overdue: boolean;
  remaining_minutes: number;
};

export function useFounderReplyQueue() {
  return useQuery<{ replies: FounderReply[] }, ApiError>({
    queryKey: ["billing", "founder", "reply-queue"],
    queryFn: () =>
      get<{ replies: FounderReply[] }>("billing.founderReplyQueue", "/api/founder/support/replies"),
    retry: false,
  });
}

export function useMarkFounderReplySent() {
  const qc = useQueryClient();
  return useMutation<{ id: string; state: "replied"; replied_at: string }, ApiError, string>({
    mutationFn: (id) =>
      rpcOrRest(
        "billing.markFounderReplySent",
        { path: `/api/founder/support/replies/${id}/replied`, method: "POST" },
        { id },
      ),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["billing", "founder", "reply-queue"] }),
  });
}

export const PLAN_LABEL: Record<WorkspacePlanId, string> = {
  basic: "Basic — £40",
  pro: "Pro — £105",
  business: "Business — £360",
  business_pro: "Business Pro — £2,850",
  business_max: "Business Max — £125,000",
};

export const gbp = (v: number) => `£${v.toFixed(2)}`;
