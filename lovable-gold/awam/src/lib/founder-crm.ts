/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file crm.ts, moved word for word. No awam file may import this. */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderCrmState } from "@/lib/crm";

/* ------------------------------------------------------------------ reads */

const get = <T>(procedure: string, path: string, input?: unknown) =>
  rpcOrRest<T>(procedure, { path }, input);

export function useFounderCrmState() {
  return useQuery<FounderCrmState, ApiError>({
    queryKey: ["crm", "founder-state"],
    queryFn: () => get<FounderCrmState>("crm.founderState", "/api/founder/crm/state"),
    retry: false,
  });
}

function useCrmMutation<TOut, TIn>(procedure: string, path: string, invalidate: string[]) {
  const qc = useQueryClient();
  return useMutation<TOut, ApiError, TIn>({
    mutationFn: (input) => rpcOrRest<TOut>(procedure, { path, method: "POST", body: input }, input),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["crm", ...invalidate] });
    },
  });
}

/** Founder kill switch — stops every public CRM write instantly. */
export function useCrmKillSwitch() {
  return useCrmMutation<FounderCrmState, { crm_enabled?: boolean; ai_enabled?: boolean }>(
    "crm.founderToggle",
    "/api/founder/crm/toggle",
    ["founder-state"],
  );
}
