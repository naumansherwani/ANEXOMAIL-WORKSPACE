/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file admin-center.ts, moved word for word. No awam file may import this. */
import { useQuery } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type FounderAdmin } from "@/lib/admin-center";

const get = <T>(procedure: string, path: string) => rpcOrRest<T>(procedure, { path });

export const useFounderAdmin = () =>
  useQuery<FounderAdmin, ApiError>({
    queryKey: ["founder", "admin"],
    queryFn: () => get<FounderAdmin>("founderAdmin.overview", "/api/founder/admin/overview"),
    retry: false,
  });
