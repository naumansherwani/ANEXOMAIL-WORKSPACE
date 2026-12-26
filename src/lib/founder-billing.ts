/**
 * Founder billing hooks (revenue truth and the founder reply queue). FOUNDER SIDE ONLY: moved out of the awam billing file on
 * 26 Dec 2026 by his 11:48 word ("AWAM AUR FOUNDER AUR HUB KABHI MIX NAHI HO SAKTAY FORERVER"), so no founder door sits in awam code
 * and the awam engine is never asked for a founder door. Used only by src/routes/app.founder_.billing.tsx.
 */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import type { WorkspacePlanId } from "@/lib/billing-platform";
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
