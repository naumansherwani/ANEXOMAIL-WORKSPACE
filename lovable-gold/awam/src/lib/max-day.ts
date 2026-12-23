// The one question behind the top of the Business Max dashboard. dashboard.max.day is a door of the signed dashboard area: WebTransport first, signed HTTP/3 fallback, and the
// browser kernel checks Ed25519 AND ML-DSA-65, the HMAC and the SHA-512 seal before anything is drawn. New mail and calendar changes refresh it at once (live-core), a quiet
// question once a minute moves the rest. Rust only: there is no older road, and nothing is ever made up.
import { useQuery } from "@tanstack/react-query";

import type { MaxDay } from "@/lib/max-day-pure";
import { rpc } from "@/lib/rpc";
import { zoneCity } from "@/lib/timeFormat";

export function useMaxDay(enabled: boolean) {
  const tz = typeof window === "undefined" ? "UTC" : zoneCity().iana || "UTC";
  return useQuery<MaxDay>({
    queryKey: ["dashboard", "max-day", tz],
    queryFn: () => rpc<MaxDay>("dashboard.max.day", { tz }),
    enabled,
    retry: 1,
    staleTime: 30_000,
    refetchInterval: (q) => Math.max(30, q.state.data?.day.refresh_seconds ?? 60) * 1000,
  });
}
