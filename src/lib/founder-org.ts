/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file org.ts, moved word for word. No awam file may import this. */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderOrgRow, type FounderOrgState } from "@/lib/org";

/* ------------------------------------------------------------------ reads */

const get = <T>(procedure: string, path: string, input?: unknown) =>
  rpcOrRest<T>(procedure, { path }, input);

export function useFounderOrgState() {
  return useQuery<FounderOrgState, ApiError>({
    queryKey: ["founder", "org", "state"],
    queryFn: () => get<FounderOrgState>("founder.org.state", "/api/founder/org/state"),
    retry: false,
  });
}

export function useFounderOrgList() {
  return useQuery<{ organisations: FounderOrgRow[] }, ApiError>({
    queryKey: ["founder", "org", "list"],
    queryFn: () =>
      get<{ organisations: FounderOrgRow[] }>("founder.org.list", "/api/founder/org/list"),
    retry: false,
  });
}

function useOrgMutation<TInput, TOutput>(procedure: string, path: string, invalidate: string[][]) {
  const qc = useQueryClient();
  return useMutation<TOutput, ApiError, TInput>({
    mutationFn: (input) =>
      rpcOrRest<TOutput>(procedure, { path, method: "POST", body: input }, input),
    onSuccess: () => {
      for (const key of invalidate) void qc.invalidateQueries({ queryKey: key });
    },
  });
}

export function useFounderOrgKillSwitch() {
  return useOrgMutation<
    { org_writes_enabled?: boolean; organisation_id?: string; writes_enabled?: boolean },
    { ok: true }
  >("founder.org.killSwitch", "/api/founder/org/kill-switch", [
    ["founder", "org", "state"],
    ["founder", "org", "list"],
  ]);
}

/** Impersonate-with-audit — the audit row is written before the session is minted. */
export function useImpersonate() {
  return useOrgMutation<{ user_id: string; reason: string }, { ok: true; audit_id: string }>(
    "founder.org.impersonate",
    "/api/founder/org/impersonate",
    [["org", "audit"]],
  );
}
