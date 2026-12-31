/**
 * Phase 13 — CRM Workspace (transport only).
 *
 * Mail-native CRM on anexomail.com for Pro / Business / Business Pro.
 * LEO insights stay off this host (AI-EXECUTE).
 * NO MOCK: a missing endpoint surfaces as an honest "not wired" state.
 */

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { liveRefetch } from "@/lib/live";
import type { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";

/* ------------------------------------------------------------------ types */

export type DealStage = "new" | "qualified" | "proposal" | "negotiation" | "won" | "lost";

export const STAGE_LABEL: Record<DealStage, string> = {
  new: "New",
  qualified: "Qualified",
  proposal: "Proposal",
  negotiation: "Negotiation",
  won: "Won",
  lost: "Lost",
};

export const STAGE_ORDER: DealStage[] = [
  "new",
  "qualified",
  "proposal",
  "negotiation",
  "won",
  "lost",
];

export type CrmOverview = {
  currency: string;
  pipeline_value: number;
  weighted_value: number;
  won_this_month: number;
  open_deals: number;
  leads_new: number;
  leads_unworked: number;
  stale_deals: number;
  avg_first_reply_minutes: number | null;
  /** deals in a currency the company has no rate for: they are not in the totals */
  no_rate_yet?: { currency: string; deals: number }[];
  stage_counts: { stage: DealStage; count: number; value: number }[];
};

export type Lead = {
  id: string;
  display_name: string | null;
  email: string;
  company: string | null;
  source: string | null;
  score: number | null;
  /** Server truth — why the score is what it is. */
  score_reason: string | null;
  owner: string | null;
  state: "new" | "working" | "converted" | "dropped" | "moved";
  last_touch_at: string | null;
  created_at: string;
};

export type Deal = {
  id: string;
  title: string;
  company: string | null;
  contact_email: string | null;
  stage: DealStage;
  value: number;
  currency: string;
  probability: number | null;
  owner: string | null;
  next_step: string | null;
  next_step_due: string | null;
  thread_id: string | null;
  stale_days: number | null;
  updated_at: string;
};

export type CrmActivity = {
  id: string;
  kind: "email_in" | "email_out" | "call" | "meeting" | "note" | "stage_change" | "task";
  actor: string | null;
  subject: string | null;
  body: string | null;
  deal_id: string | null;
  contact_email: string | null;
  created_at: string;
};

export type AiInsight = {
  id: string;
  agent: string;
  kind: "risk" | "opportunity" | "next_step" | "summary";
  title: string;
  detail: string;
  confidence: number | null;
  deal_id: string | null;
  created_at: string;
};

export type SharedItem = {
  id: string;
  kind: "inbox" | "draft";
  subject: string;
  preview: string;
  from_address: string;
  assigned_to: string | null;
  state: "unassigned" | "assigned" | "awaiting_approval" | "done";
  thread_id: string | null;
  created_at: string;
};

export type Mention = {
  id: string;
  actor: string;
  target: string;
  context: string;
  thread_id: string | null;
  deal_id: string | null;
  read: boolean;
  created_at: string;
};

export type Approval = {
  id: string;
  requested_by: string;
  subject: string;
  reason: string;
  amount: number | null;
  currency: string | null;
  state: "pending" | "approved" | "rejected";
  created_at: string;
};

export type CrmAuditEntry = {
  id: string;
  actor: string;
  action: string;
  target: string | null;
  ip: string | null;
  created_at: string;
};

export type TeamMemberPermission = {
  user_id: string;
  email: string;
  role: "owner" | "admin" | "member" | "viewer";
  can_see_all_deals: boolean;
  can_send_as_shared: boolean;
  can_approve: boolean;
};

export type FounderCrmState = {
  /** Kill switch — server truth. When false the public CRM refuses writes. */
  crm_enabled: boolean;
  ai_enabled: boolean;
  organisations: number;
  users: number;
  deals: number;
  leads: number;
  last_write_at: string | null;
};
// K11.3.C (28 Dec 2026): awam CRM doors are answered only by the Rust engine (signed crm. area, WebTransport first, checked by the kernel).
const getRust = <T>(procedure: string, input?: unknown) => rpc<T>(procedure, input);

export function useCrmOverview() {
  return useQuery<CrmOverview, ApiError>({
    queryKey: ["crm", "overview"],
    queryFn: () => getRust<CrmOverview>("crm.overview"),
    retry: false,
  });
}

export type CrmLiveAction = { kind: string; title: string; action: string; why: string; href: string };
export type CrmLiveRadar = { kind: string; title: string; why: string; source: string; href: string };
export type CrmLiveEvent = { at: string; kind: string; title: string; source?: string | null; href: string };
export type CrmLive = {
  radar: CrmLiveRadar[];
  next_actions: CrmLiveAction[];
  timeline: CrmLiveEvent[];
  people: {
    id: string;
    display_name: string | null;
    primary_address: string;
    company_name: string | null;
    relationship: string | null;
    health_score: number | null;
    last_contact_at: string | null;
    open_threads: number;
  }[];
  graph: { nodes: { id: string; kind: string; label: string; email?: string | null }[]; edges: { from: string; to: string; kind: string }[] };
  counts: { contacts: number; open_deals: number; overdue_tasks: number; promises: number };
};

export function useCrmLive() {
  return useQuery<CrmLive, ApiError>({
    queryKey: ["crm", "live"],
    queryFn: () => getRust<CrmLive>("crm.live"),
    retry: false,
    refetchInterval: liveRefetch(30_000),
  });
}

export type CrmMemory = {
  email: string;
  person: Record<string, unknown> | null;
  deals: Deal[];
  tasks: { id: string; title: string; status: string; due_at: string | null; thread_id: string | null }[];
  timeline: { at: string; kind: string; title: string; detail: string | null; href: string }[];
  next_actions: { action: string; why: string; href: string }[];
};

export function useCrmMemory(email: string | undefined) {
  const clean = String(email || "").trim().toLowerCase();
  return useQuery<CrmMemory, ApiError>({
    queryKey: ["crm", "memory", clean],
    queryFn: () => getRust<CrmMemory>("crm.memory", { email: clean }),
    enabled: clean.includes("@"),
    retry: false,
  });
}

export function useCrmLeads(state: Lead["state"] | "all") {
  return useQuery<{ leads: Lead[] }, ApiError>({
    queryKey: ["crm", "leads", state],
    queryFn: () => getRust<{ leads: Lead[] }>("crm.leads", { state }),
    retry: false,
  });
}

/** People who wrote you in the last 30 days and are not on the book yet. */
export type SuggestedLead = { email: string; message_count: number; last_mail_at: string };

export function useCrmLeadSuggestions() {
  return useQuery<{ suggestions: SuggestedLead[] }, ApiError>({
    queryKey: ["crm", "leads", "suggest"],
    queryFn: () => getRust<{ suggestions: SuggestedLead[] }>("crm.leads.suggest"),
    retry: false,
    staleTime: 60_000,
  });
}

export function useCrmDeals() {
  return useQuery<{ deals: Deal[] }, ApiError>({
    queryKey: ["crm", "deals"],
    queryFn: () => getRust<{ deals: Deal[] }>("crm.deals"),
    retry: false,
  });
}

export function useCrmActivities(dealId?: string) {
  return useQuery<{ activities: CrmActivity[] }, ApiError>({
    queryKey: ["crm", "activities", dealId ?? "all"],
    queryFn: () =>
      getRust<{ activities: CrmActivity[] }>(
        "crm.activities",
        dealId ? { deal_id: dealId } : {},
      ),
    retry: false,
  });
}

export function useCrmInsights(dealId?: string) {
  return useQuery<{ insights: AiInsight[] }, ApiError>({
    queryKey: ["crm", "insights", dealId ?? "all"],
    queryFn: () =>
      getRust<{ insights: AiInsight[] }>(
        "crm.insights",
        dealId ? { deal_id: dealId } : {},
      ),
    retry: false,
  });
}

export function useSharedItems(kind: SharedItem["kind"]) {
  return useQuery<{ items: SharedItem[] }, ApiError>({
    queryKey: ["crm", "shared", kind],
    queryFn: () =>
      getRust<{ items: SharedItem[] }>("crm.shared", { kind }),
    retry: false,
  });
}

export function useMentions() {
  return useQuery<{ mentions: Mention[] }, ApiError>({
    queryKey: ["crm", "mentions"],
    queryFn: () => getRust<{ mentions: Mention[] }>("crm.mentions"),
    retry: false,
  });
}

export function useApprovals() {
  return useQuery<{ approvals: Approval[] }, ApiError>({
    queryKey: ["crm", "approvals"],
    queryFn: () => getRust<{ approvals: Approval[] }>("crm.approvals"),
    retry: false,
  });
}

export function useCrmAudit() {
  return useQuery<{ entries: CrmAuditEntry[] }, ApiError>({
    queryKey: ["crm", "audit"],
    queryFn: () => getRust<{ entries: CrmAuditEntry[] }>("crm.audit"),
    retry: false,
  });
}

export function useTeamPermissions() {
  return useQuery<{ members: TeamMemberPermission[] }, ApiError>({
    queryKey: ["crm", "permissions"],
    queryFn: () =>
      getRust<{ members: TeamMemberPermission[] }>("crm.permissions"),
    retry: false,
  });
}

/* --------------------------------------------------------------- mutations */

function useCrmMutationRust<TOut, TIn>(procedure: string, invalidate: string[]) {
  const qc = useQueryClient();
  return useMutation<TOut, ApiError, TIn>({
    mutationFn: (input) => rpc<TOut>(procedure, input),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["crm", ...invalidate] });
    },
  });
}

/** Move a deal between stages. Server rewrites probability + writes audit. */
export function useMoveDeal() {
  return useCrmMutationRust<{ deal: Deal }, { id: string; stage: DealStage; reason?: string; words?: string }>(
    "crm.moveDeal",
    ["deals", "live", "evidence"],
  );
}

/** The company of an address: name, industry and size as the company writes them on its own website. The engine fills an empty company by itself; a failure changes nothing. */
export function lookUpCompany(email: string): Promise<boolean> {
  const domain = email.trim().toLowerCase().split("@")[1] ?? "";
  return domain ? rpc("crm.company.details", { domain }).then(() => true, () => false) : Promise.resolve(false);
}

export function useCreateLead() {
  return useCrmMutationRust<{ ok: boolean; id?: string }, { email: string; display_name?: string; company?: string }>(
    "crm.createLead",
    ["leads", "overview", "live", "evidence"],
  );
}

/** Imported leads -> People (one bulk confirm in the UI). The server only ever moves the caller's own organisation's leads. */
export function useMoveLeadsToPeople() {
  return useCrmMutationRust<
    { ok: boolean; moved: number; added_to_people: number; already_in_people: number },
    { source: "import" } | { ids: string[] }
  >("crm.leadsMoveToPeople", ["leads", "overview", "live", "evidence"]);
}

export function useCreateDeal() {
  return useCrmMutationRust<
    { ok: boolean; id?: string },
    { title: string; company?: string; contact_email?: string; value?: number; next_step?: string }
  >("crm.createDeal", ["deals", "overview", "live", "evidence"]);
}

export function useDealToWork() {
  return useCrmMutationRust<{ ok: boolean; task_id?: string }, { id: string }>(
    "crm.dealWork",
    ["deals", "live", "evidence"],
  );
}

export function useAttachDealThread() {
  return useCrmMutationRust<{ ok: boolean; thread_id?: string }, { id: string }>(
    "crm.dealThread",
    ["deals", "live", "overview", "evidence"],
  );
}

export type CrmEvidenceEntry = {
  id: string;
  actor: string | null;
  decision: string;
  why: string | null;
  source_table: string | null;
  source_id: string | null;
  action: string | null;
  result: string | null;
  created_at: string;
};

export function useCrmEvidence() {
  return useQuery<{ entries: CrmEvidenceEntry[] }, ApiError>({
    queryKey: ["crm", "evidence"],
    queryFn: () => getRust<{ entries: CrmEvidenceEntry[] }>("crm.evidence"),
    retry: false,
  });
}

export function useConvertLead() {
  return useCrmMutationRust<{ deal_id: string }, { id: string }>(
    "crm.convertLead",
    ["leads", "deals", "overview", "live", "evidence"],
  );
}

export function useAssignShared() {
  return useCrmMutationRust<{ ok: boolean }, { id: string; assignee: string }>(
    "crm.assignShared",
    ["shared"],
  );
}

export function useDecideApproval() {
  return useCrmMutationRust<{ ok: boolean }, { id: string; decision: "approved" | "rejected" }>(
    "crm.decideApproval",
    ["approvals"],
  );
}

/* ------------------------------------------------------------------ format */

export function probabilityPercent(value: number | null | undefined): number | null {
  if (value === null || value === undefined || Number.isNaN(Number(value))) return null;
  const n = Number(value);
  return Math.max(0, Math.min(100, Math.round(n <= 1 ? n * 100 : n)));
}

/** A total over deals: each currency apart, never two currencies added as one. */
export function moneyTotal(items: { value?: number | null; currency: string | null }[]) {
  if (items.some((d) => d.value === undefined)) return AMOUNT_HIDDEN;
  const by = new Map<string, number>();
  for (const d of items) by.set(d.currency || "USD", (by.get(d.currency || "USD") ?? 0) + Number(d.value ?? 0));
  return [...by].map(([c, v]) => money(v, c)).join(" + ") || "0";
}

/** The plain line under a total when some deals could not be counted. */
export function noRateLine(o: Pick<CrmOverview, "no_rate_yet">) {
  const l = o.no_rate_yet ?? [];
  return l.length ? `Not in these totals: ${l.map((x) => `${x.deals} ${x.deals === 1 ? "deal" : "deals"} in ${x.currency}`).join(", ")}. No rate is written yet.` : null;
}

/** Your company decides who sees amounts (CRM Settings). A hidden amount says so; it is never drawn as nothing. */
export const AMOUNT_HIDDEN = "Amount hidden";
export function money(value: number | undefined, currency = "USD") {
  if (value === undefined) return AMOUNT_HIDDEN;
  try {
    return new Intl.NumberFormat("en-GB", {
      style: "currency",
      currency,
      maximumFractionDigits: 0,
    }).format(Math.round(value) || 0); // -0 / -0.3 => "£0", never "-£0"
  } catch {
    return `${currency} ${Math.round(value) || 0}`;
  }
}
