/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file integrations.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderIntegrations } from "@/lib/integrations";

const get = <T>(procedure: string, path: string, input?: unknown) =>
  rpcOrRest<T>(procedure, { path }, input);

export function useFounderIntegrations() {
  return useQuery<FounderIntegrations, ApiError>({
    queryKey: ["founder", "integrations"],
    queryFn: () =>
      get<FounderIntegrations>(
        "founderIntegrations.overview",
        "/api/founder/integrations/overview",
      ),
    retry: false,
  });
}
