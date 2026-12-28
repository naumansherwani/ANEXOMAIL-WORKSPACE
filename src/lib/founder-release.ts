/** Founder code only (K11.3.C, 28 Dec 2026): the founder hooks that sat in the awam file release.ts, moved word for word. No awam file may import this. */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { type ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { type RevenuePipeline, type RoadmapItem, type ReleaseLock, type Deployment, type ChecklistItem, type ReleaseRun, type ReleaseCheck, type ReleaseOverview } from "@/lib/release";

/* -------------------------------- founder ------------------------------- */

export function useReleaseOverview() {
  return useQuery<ReleaseOverview, ApiError>({
    queryKey: ["release", "overview"],
    queryFn: () =>
      rpcOrRest<ReleaseOverview>("founder.release.overview", {
        path: "/api/founder/release/overview",
      }),
    retry: false,
  });
}

export function useReleaseChecks() {
  return useQuery<{ runs: ReleaseRun[]; checks: ReleaseCheck[] }, ApiError>({
    queryKey: ["release", "checks"],
    queryFn: () =>
      rpcOrRest<{ runs: ReleaseRun[]; checks: ReleaseCheck[] }>("founder.release.checks", {
        path: "/api/founder/release/checks",
      }),
    retry: false,
  });
}

/** Single-flight: ek waqt mein ek hi run — server bhi 409 deta hai. */
export function useRunQa() {
  const qc = useQueryClient();
  return useMutation<{ run: ReleaseRun; checks: ReleaseCheck[] }, ApiError, { suite?: string }>({
    mutationFn: (input) =>
      rpcOrRest<{ run: ReleaseRun; checks: ReleaseCheck[] }>(
        "founder.release.run",
        { path: "/api/founder/release/run", method: "POST", body: { suite: input.suite ?? "all" } },
        { suite: input.suite ?? "all" },
      ),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["release"] });
    },
  });
}

export function useChecklist() {
  return useQuery<{ items: ChecklistItem[] }, ApiError>({
    queryKey: ["release", "checklist"],
    queryFn: () =>
      rpcOrRest<{ items: ChecklistItem[] }>("founder.release.checklist", {
        path: "/api/founder/release/checklist",
      }),
    retry: false,
  });
}

export function useChecklistUpdate() {
  const qc = useQueryClient();
  return useMutation<ChecklistItem, ApiError, { id: string; state: ChecklistItem["state"] }>({
    mutationFn: (input) =>
      rpcOrRest<ChecklistItem>(
        "founder.release.checklist.item",
        { path: "/api/founder/release/checklist/item", method: "POST", body: input },
        input,
      ),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["release"] });
    },
  });
}

export function useDeployments() {
  return useQuery<{ deployments: Deployment[] }, ApiError>({
    queryKey: ["release", "deployments"],
    queryFn: () =>
      rpcOrRest<{ deployments: Deployment[] }>("founder.release.deployments", {
        path: "/api/founder/release/deployments",
      }),
    retry: false,
  });
}

export function useLocks() {
  return useQuery<{ locks: ReleaseLock[] }, ApiError>({
    queryKey: ["release", "locks"],
    queryFn: () =>
      rpcOrRest<{ locks: ReleaseLock[] }>("founder.release.lock.list", {
        path: "/api/founder/release/lock",
      }),
    retry: false,
  });
}

export function useSignLock() {
  const qc = useQueryClient();
  return useMutation<
    ReleaseLock,
    ApiError,
    { version: string; notes?: string; override_reason?: string }
  >({
    mutationFn: (input) =>
      rpcOrRest<ReleaseLock>(
        "founder.release.lock.create",
        { path: "/api/founder/release/lock", method: "POST", body: input },
        input,
      ),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["release"] });
    },
  });
}

export function useRoadmap() {
  return useQuery<{ items: RoadmapItem[] }, ApiError>({
    queryKey: ["release", "roadmap"],
    queryFn: () =>
      rpcOrRest<{ items: RoadmapItem[] }>("founder.release.roadmap.list", {
        path: "/api/founder/release/roadmap",
      }),
    retry: false,
  });
}

export function useRoadmapAdd() {
  const qc = useQueryClient();
  return useMutation<
    RoadmapItem,
    ApiError,
    Omit<RoadmapItem, "id" | "state"> & { state?: RoadmapItem["state"] }
  >({
    mutationFn: (input) =>
      rpcOrRest<RoadmapItem>(
        "founder.release.roadmap.create",
        { path: "/api/founder/release/roadmap", method: "POST", body: input },
        input,
      ),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["release", "roadmap"] });
    },
  });
}

export function useRevenuePipeline() {
  return useQuery<RevenuePipeline, ApiError>({
    queryKey: ["founder", "revenue", "pipeline"],
    queryFn: () =>
      rpcOrRest<RevenuePipeline>("founder.revenue.pipeline", {
        path: "/api/founder/revenue/pipeline",
      }),
    retry: false,
  });
}
