/**
 * ANEXOMAIL AI product (ai.anexomail.com, coming soon, its own phase): the Leo compose hooks.
 * Moved out of src/lib/compose.ts in K11.3.D by his 25 Dec 2026 05:26 word "AI KO SAB SE PEHLE ALAG KER DO. YEH HUMAN PRODUCT MAIN NAHI ATA HAI".
 * Every call is refused on any host that is not the AI host, so no human page can reach this road by any path.
 */
import { useMutation } from "@tanstack/react-query";
import { api, ApiError } from "@/lib/api";
import { isAiHost } from "@/lib/host";
import type { ComposeTone } from "@/lib/compose";

const notHere = () => Promise.reject(new ApiError("Not available on this site.", 404, "not_on_this_site"));


export type LeoComposeTask =
  | { task: "COMPOSE"; intent: string }
  | { task: "REWRITE"; tone: ComposeTone }
  | { task: "SUBJECT" }
  | { task: "TRANSLATE"; language: string }
  | { task: "COACH" };

export type LeoComposeResult = {
  reply: string;
  subject?: string;
  language?: string;
  notes?: string[];
};

/** Draft coach / rewrite / subject / translate — all one Leo COMPOSE surface. */
export function useLeoCompose() {
  return useMutation<
    LeoComposeResult,
    ApiError,
    LeoComposeTask & { body?: string; subject?: string; thread_id?: string; to?: string }
  >({
    mutationFn: (payload) =>
      isAiHost()
        ? api<LeoComposeResult>("/api/leo/chat", { method: "POST", body: JSON.stringify(payload) })
        : notHere(),
  });
}

/** Feature 21 — Jimmy escalation (paid/business tier, Sherlock-audited draft). */
export function useAskJimmy() {
  return useMutation<
    LeoComposeResult & { audited_by?: string },
    ApiError,
    { thread_id?: string; to?: string; subject?: string; body?: string; question?: string }
  >({
    // 24 Dec 2026: this is the ANEXOMAIL AI product (ai.anexomail.com, coming soon, its own phase); the awam site never calls it.
    // The button is drawn only on the AI host already; this guard makes sure no awam page can reach the old route by any path.
    mutationFn: (payload) =>
      isAiHost()
        ? api("/api/leo/escalate", { method: "POST", body: JSON.stringify(payload) })
        : notHere(),
  });
}

