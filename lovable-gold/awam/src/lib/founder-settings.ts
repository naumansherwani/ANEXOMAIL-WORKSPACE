/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file settings.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderSettings } from "@/lib/settings";

// The founder overview is founder code and keeps its own road (never mixed with awam).
const founderGet = <T>(procedure: string, path: string, input?: unknown) => rpcOrRest<T>(procedure, { path }, input);

export function useFounderSettings() {
  return useQuery<FounderSettings, ApiError>({
    queryKey: ["founder", "settings"],
    queryFn: () =>
      founderGet<FounderSettings>("founderSettings.overview", "/api/founder/settings/overview"),
    retry: false,
  });
}
