/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file perf.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderPerf } from "@/lib/perf";

const get = <T>(procedure: string, path: string) => rpcOrRest<T>(procedure, { path });

export const useFounderPerf = () =>
  useQuery<FounderPerf, ApiError>({
    queryKey: ["founder", "perf"],
    queryFn: () => get<FounderPerf>("founder.perf", "/api/founder/perf/overview"),
    retry: false,
  });
