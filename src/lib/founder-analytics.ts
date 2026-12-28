/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file analytics.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderAnalytics } from "@/lib/analytics";

const get = <T>(procedure: string, path: string) => rpcOrRest<T>(procedure, { path });

export const useFounderAnalytics = () =>
  useQuery<FounderAnalytics, ApiError>({
    queryKey: ["founder", "analytics"],
    queryFn: () =>
      get<FounderAnalytics>("founderAnalytics.overview", "/api/founder/analytics/overview"),
    retry: false,
  });
