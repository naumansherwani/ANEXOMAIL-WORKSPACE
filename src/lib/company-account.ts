/**
 * "Create your company account" (P9 AW-ONB S1, SQL E257): the hooks of the form. The five doors live only in the engine
 * (server/rust/dnsauth_glue.rs, mail.company.*); there is no older road, so rpc() is used and nothing ever falls back.
 * The answers travel the signed mail. road and are checked before the form sees them.
 * 22 Dec 2026.
 */
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";
import type { CompanyCheck, CompanyCreated, CompanyOffer, CompanyTicks } from "@/lib/company-account-pure";
import type { InviteResult } from "@/lib/team-report";

export const COMPANY_KEYS = {
  offer: ["mail", "company", "offer"] as const,
  state: (id: string) => ["mail", "company", "state", id] as const,
};

/** What the form may show. An engine that does not have the doors yet answers an error: the form then shows nothing at all. */
export function useCompanyOffer(enabled: boolean) {
  return useQuery<CompanyOffer, ApiError>({
    queryKey: COMPANY_KEYS.offer,
    queryFn: () => rpc<CompanyOffer>("mail.company.offer", {}),
    enabled,
    retry: false,
    staleTime: 15_000,
  });
}

/** Is this name free right now (nothing is written). */
export function checkCompanyName(domain_id: string, local: string): Promise<CompanyCheck> {
  return rpc<CompanyCheck>("mail.company.check", { domain_id, local });
}

export type CompanyCreateInput = { domain_id: string; local: string; display_name: string; signin: boolean; idempotency_key: string };

/** ONE call makes everything or nothing. The same idempotency_key is sent again on a retry of the same details. */
export function useCreateCompanyAccount() {
  const qc = useQueryClient();
  return useMutation<CompanyCreated, ApiError, CompanyCreateInput>({
    mutationFn: (input) => rpc<CompanyCreated>("mail.company.create", input),
    onSuccess: (r) => {
      if (!r.ok) return;
      void qc.invalidateQueries({ queryKey: COMPANY_KEYS.offer });
      void qc.invalidateQueries({ queryKey: ["mail", "addresses"] });
      void qc.invalidateQueries({ queryKey: ["me", "signin-names"] });
    },
  });
}

/** The four ticks of one company account. */
export function fetchCompanyTicks(setup_id: string): Promise<CompanyTicks> {
  return rpc<CompanyTicks>("mail.company.state", { setup_id });
}

/** Sends the welcome mail again; never makes anything twice. */
export function useRetryCompanyWelcome() {
  return useMutation<CompanyTicks, ApiError, string>({
    mutationFn: (setup_id) => rpc<CompanyTicks>("mail.company.retry", { setup_id }),
  });
}

/** Step 4: one team member = an invitation to his own e-mail; the company mailbox is made for him when he joins and sets his own passkey. Never a password. */
export function useInviteTeamMember() {
  const qc = useQueryClient();
  return useMutation<InviteResult, ApiError, { email: string; mailbox: string; domain_id: string }>({
    mutationFn: ({ email, mailbox, domain_id }) => rpc<InviteResult>("team.invites.create", { emails: [email], role: "member", mailbox, domain_id }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["workspace", "invitations"] });
      void qc.invalidateQueries({ queryKey: ["workspace", "seats"] });
    },
  });
}
