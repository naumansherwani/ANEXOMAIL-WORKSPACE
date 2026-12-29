/**
 * The first-run setup of a new company owner. Its state is {step 0..4, done} in the person's own preferences in the database
 * (awam_ui_pref.extra, E58); the engine never lets a finished setup open again. Nothing is made up and nothing is filled in for anyone.
 */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";

import { rpc } from "@/lib/rpc";

export type FirstRunState = { step: number; done: boolean };
const KEY = ["first-run"] as const;

/** Whether the wizard stands now. No stored state = only a company with no lead and no deal is offered it. */
export function useFirstRun(on: boolean) {
  const q = useQuery({
    queryKey: KEY,
    enabled: on,
    retry: false,
    staleTime: Infinity,
    queryFn: async (): Promise<FirstRunState | null> => {
      const s = (await rpc<{ extra?: { onboarding?: FirstRunState } }>("locale.uipref")).extra?.onboarding;
      if (s) return s.done ? null : s;
      const [d, l] = await Promise.all([rpc<{ deals: unknown[] }>("crm.deals"), rpc<{ leads: unknown[] }>("crm.leads")]);
      return d.deals?.length || l.leads?.length ? null : { step: 0, done: false };
    },
  });
  const qc = useQueryClient();
  const save = useMutation({ mutationFn: (s: FirstRunState) => rpc("locale.uipref.set", { extra: { onboarding: s } }) });
  return {
    state: on ? (q.data ?? null) : null,
    /** The screen moves at once; the database is told. A failed write only means the wizard is offered once more. */
    go: (step: number, done = false) => {
      qc.setQueryData(KEY, done ? null : { step, done });
      save.mutate({ step: Math.min(step, 4), done });
    },
  };
}
