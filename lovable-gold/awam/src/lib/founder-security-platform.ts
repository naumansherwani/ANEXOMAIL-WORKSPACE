/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file security-platform.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderSecurity } from "@/lib/security-platform";

const get = <T>(procedure: string, path: string) => rpcOrRest<T>(procedure, { path });

export const useFounderSecurity = () =>
  useQuery<FounderSecurity, ApiError>({
    queryKey: ["founder", "security"],
    queryFn: () =>
      get<FounderSecurity>("founderSecurity.overview", "/api/founder/security/overview"),
    retry: false,
  });
