/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file movein.ts, moved word for word. No awam file may import this. */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { api, type ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type MoveInResult, type EvidenceBundle, type Cockpit } from "@/lib/movein";

/* ------------------------------- founder ------------------------------- */

export function useMoveInCockpit() {
  return useQuery<Cockpit, ApiError>({
    queryKey: ["founder", "movein", "cockpit"],
    queryFn: () => rpcOrRest<Cockpit>("founder.movein.cockpit", { path: "/api/founder/movein/cockpit" }, {}),
    retry: false,
  });
}

export function useMoveInDeal(id: string | null) {
  return useQuery<{ deal: EvidenceBundle }, ApiError>({
    queryKey: ["founder", "movein", "deal", id],
    queryFn: () =>
      rpcOrRest<{ deal: EvidenceBundle }>(
        "founder.movein.deal",
        { path: `/api/founder/movein/deal/${id}` },
        { id },
      ),
    enabled: !!id,
    retry: false,
  });
}

function useCockpitMutation<TBody>(path: string) {
  const qc = useQueryClient();
  return useMutation<Record<string, unknown>, ApiError, TBody>({
    mutationFn: (body) => api(path, { method: "POST", body: JSON.stringify(body) }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["founder", "movein"] });
    },
  });
}

export const useMoveInTransition = () =>
  useCockpitMutation<{ deal_id: string; to: string; reason?: string; evidence?: string }>(
    "/api/founder/movein/transition",
  );

export const useMoveInSchedule = () =>
  useCockpitMutation<{
    deal_id: string;
    month: string;
    window_start?: string;
    window_end?: string;
  }>("/api/founder/movein/schedule");

export const useMoveInArm = () =>
  useCockpitMutation<{ deal_id: string }>("/api/founder/movein/arm");

export const useMoveInRunbookStep = () =>
  useCockpitMutation<{
    deal_id: string;
    step_key: string;
    result: MoveInResult;
    evidence?: string;
  }>("/api/founder/movein/runbook");

export const useMoveInMailbox = () =>
  useCockpitMutation<Record<string, unknown>>("/api/founder/movein/mailbox");

export const useMoveInDnsCheck = () =>
  useCockpitMutation<{
    deal_id: string;
    domain: string;
    record: string;
    phase?: "PRE" | "POST";
    result?: MoveInResult;
    observed?: string;
    resolver?: string;
    expected?: string;
    reason?: string;
  }>("/api/founder/movein/dns");

export const useMoveInException = () =>
  useCockpitMutation<
    | {
        deal_id: string;
        reason: string;
        scope?: string;
        ref?: string;
        severity?: MoveInResult;
        required_action?: string;
        blocks_cutover?: boolean;
      }
    | { deal_id: string; resolve_id: string }
  >("/api/founder/movein/exception");

export const useMoveInRollback = () =>
  useCockpitMutation<{ deal_id: string; label?: string; use_id?: string; reason?: string }>(
    "/api/founder/movein/rollback",
  );

export const useMoveInInvoice = () =>
  useCockpitMutation<{
    deal_id: string;
    leg: "deposit" | "final";
    intent_id?: string;
    due_at?: string;
  }>("/api/founder/movein/invoice");
