/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file revenue.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import { type ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type RevenueOverview } from "@/lib/revenue";

export function useFounderRevenue() {
  return useQuery<RevenueOverview, ApiError>({
    queryKey: ["founder", "revenue", "overview"],
    queryFn: () =>
      rpcOrRest<RevenueOverview>("founder.revenue.overview", {
        path: "/api/founder/revenue/overview",
      }),
    retry: false,
  });
}
