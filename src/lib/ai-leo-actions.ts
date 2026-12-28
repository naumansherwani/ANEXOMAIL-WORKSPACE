/**
 * ANEXOMAIL AI product (ai.anexomail.com, coming soon, its own phase): Leo Actions.
 * Moved out of src/lib/integrations.ts in K11.3.D by his 25 Dec 2026 05:26 word "AI KO SAB SE PEHLE ALAG KER DO. YEH HUMAN PRODUCT MAIN NAHI ATA HAI".
 * The list is asked only on the AI host; the switch has no human road at all.
 */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { ApiError } from "@/lib/api";
import { rpc, rpcOrRest } from "@/lib/rpc";
import { isAiHost } from "@/lib/host";
import type { LeoAction } from "@/lib/integrations";

const notHere = () => Promise.reject(new ApiError("Not available on this site.", 404, "not_on_this_site"));

export function useLeoActions() {
  return useQuery<{ actions: LeoAction[] }, ApiError>({
    queryKey: ["integrations", "leo-actions"],
    queryFn: () => (isAiHost() ? rpc<{ actions: LeoAction[] }>("integrations.leoActions") : notHere()),
    enabled: isAiHost(),
    retry: false,
  });
}

export function useToggleLeoAction() {
  const qc = useQueryClient();
  return useMutation<LeoAction, ApiError, { id: string; enabled: boolean }>({
    mutationFn: (body) =>
      isAiHost()
        ? rpcOrRest<LeoAction>("integrations.toggleLeoAction", { path: "/api/integrations/leo-actions/toggle", method: "POST", body }, body)
        : notHere(),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["integrations", "leo-actions"] }),
  });
}
