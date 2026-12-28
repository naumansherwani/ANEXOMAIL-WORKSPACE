/**
 * Phase 15 — Organization Center (transport only).
 *
 * NO DUPLICATE rule: seats, roles, capability matrix, policy simulation, blast
 * radius, anomaly detection, hash-chain ledger and DNS proof ALL live on the
 * server (Server 2 -> Supabase 4). This file only speaks HTTP/RPC.
 * NO MOCK rule: a missing endpoint surfaces as an honest "not wired" state.
 *
 * Awam surface: anexomail.com -> /app/org/*
 * Founder surface: founderworkspace.anexomail.com/app/founder/org (IP locked)
 * No AI on this surface — AI belongs to ai.anexomail.com only.
 */

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";

import type { ApiError } from "@/lib/api";
import { rpc, rpcOrRest } from "@/lib/rpc";

/* ------------------------------------------------------------------ types */

export type OrgRole = "owner" | "admin" | "manager" | "member" | "viewer";

export type OrgOverview = {
  name: string;
  primary_domain: string | null;
  plan: string | null;
  seats_used: number;
  seats_total: number;
  members_active: number;
  members_suspended: number;
  departments: number;
  policies_active: number;
  /** 0-100, server-computed from MFA, DNS, sessions, privilege findings. */
  security_score: number | null;
  dns_all_green: boolean | null;
  open_risks: number;
  last_audit_at: string | null;
};

export type OrgMember = {
  user_id: string;
  email: string;
  display_name: string | null;
  role: OrgRole;
  department: string | null;
  status: "active" | "invited" | "suspended" | "revoked";
  mfa: boolean;
  sessions: number;
  last_active_at: string | null;
  /** Least-privilege radar input — null means never used. */
  admin_power_last_used_at: string | null;
};

export type Capability = { key: string; label: string; roles: OrgRole[] };

export type RoleSummary = {
  role: OrgRole;
  label: string;
  description: string;
  members: number;
};

export type PrivilegeFinding = {
  user_id: string;
  email: string;
  role: OrgRole;
  days_unused: number;
  recommendation: string;
};

export type Department = {
  id: string;
  name: string;
  shared_address: string | null;
  members: number;
  sla_minutes: number | null;
  escalation_chain: string[];
  budget_monthly: number | null;
  currency: string | null;
  open_threads: number;
  breached_sla: number;
};

export type Policy = {
  id: string;
  name: string;
  kind: "access" | "retention" | "sending" | "device" | "sharing";
  description: string;
  enabled: boolean;
  updated_at: string | null;
};

export type PolicySimulation = {
  policy_id: string;
  members_blocked: number;
  workflows_broken: number;
  examples: string[];
};

export type BlastRadius = {
  user_id: string;
  threads_orphaned: number;
  shared_addresses: number;
  pending_approvals: number;
  calendar_events: number;
  transfer_to: string | null;
};

export type SessionDevice = {
  id: string;
  email: string;
  ip: string | null;
  city: string | null;
  country: string | null;
  device: string | null;
  browser: string | null;
  current: boolean;
  last_seen_at: string;
};

export type AnomalyAlert = {
  id: string;
  kind: "impossible_travel" | "new_country" | "brute_force" | "mass_export" | "token_reuse";
  email: string;
  detail: string;
  severity: "low" | "medium" | "high";
  state: "open" | "frozen" | "cleared";
  created_at: string;
};

export type ProofTile = {
  key: "SPF" | "DKIM" | "DMARC" | "MTA-STS" | "TLS-RPT" | "DNSSEC";
  state: "ok" | "warn" | "fail";
  detail: string;
  checked_at: string | null;
};

export type LedgerEntry = {
  id: string;
  seq: number;
  actor: string;
  action: string;
  target: string | null;
  ip: string | null;
  hash: string;
  prev_hash: string | null;
  created_at: string;
};

export type LedgerVerdict = {
  ok: boolean;
  checked: number;
  broken_at_seq: number | null;
  verified_at: string;
};

export type GraphNode = {
  id: string;
  email: string;
  label: string;
  role: OrgRole;
  department: string | null;
  /** Server truth: how central this person is to company communication. */
  centrality: number | null;
  bottleneck: boolean;
};

export type GraphEdge = { from: string; to: string; weight: number };

export type OrgGraph = {
  nodes: GraphNode[];
  edges: GraphEdge[];
  window_days: number;
};

export type ComplianceSnapshot = {
  retention_days: number | null;
  export_enabled: boolean;
  delete_is_real: boolean;
  data_region: string | null;
  dpa_url: string | null;
  subprocessors: { name: string; purpose: string; region: string }[];
  evidence_pack_ready: boolean;
};

export type BreakGlassGrant = {
  id: string;
  actor: string;
  reason: string;
  granted_at: string;
  expires_at: string;
  state: "active" | "expired" | "revoked";
};

export type FounderOrgState = {
  /** Kill switch — server truth. False = every org write refused. */
  org_writes_enabled: boolean;
  organisations: number;
  users: number;
  seats_paid: number;
  mrr: number;
  currency: string;
  break_glass_active: number;
  ledger_ok: boolean | null;
  last_write_at: string | null;
};

export type FounderOrgRow = {
  id: string;
  name: string;
  primary_domain: string | null;
  plan: string | null;
  seats_used: number;
  seats_paid: number;
  writes_enabled: boolean;
  security_score: number | null;
  created_at: string;
};

/* ------------------------------------------------------------------ reads */

const get = <T>(procedure: string, path: string, input?: unknown) =>
  rpcOrRest<T>(procedure, { path }, input);
// K11.3.C (28 Dec 2026): awam Org doors are answered only by the Rust engine (signed org. area, WebTransport first, checked by the kernel).
const getRust = <T>(procedure: string, input?: unknown) => rpc<T>(procedure, input);

export function useOrgOverview() {
  return useQuery<OrgOverview, ApiError>({
    queryKey: ["org", "overview"],
    queryFn: () => getRust<OrgOverview>("org.overview"),
    retry: false,
  });
}

export function useOrgMembers(status: OrgMember["status"] | "all") {
  return useQuery<{ members: OrgMember[] }, ApiError>({
    queryKey: ["org", "members", status],
    queryFn: () =>
      getRust<{ members: OrgMember[] }>("org.members", { status }),
    retry: false,
  });
}

export function useOrgRoles() {
  return useQuery<{ roles: RoleSummary[]; capabilities: Capability[] }, ApiError>({
    queryKey: ["org", "roles"],
    queryFn: () =>
      getRust<{ roles: RoleSummary[]; capabilities: Capability[] }>("org.roles"),
    retry: false,
  });
}

export function usePrivilegeRadar() {
  return useQuery<{ findings: PrivilegeFinding[] }, ApiError>({
    queryKey: ["org", "privilege-radar"],
    queryFn: () =>
      getRust<{ findings: PrivilegeFinding[] }>("org.privilegeRadar"),
    retry: false,
  });
}

export function useDepartments() {
  return useQuery<{ departments: Department[] }, ApiError>({
    queryKey: ["org", "departments"],
    queryFn: () => getRust<{ departments: Department[] }>("org.departments"),
    retry: false,
  });
}

export function usePolicies() {
  return useQuery<{ policies: Policy[] }, ApiError>({
    queryKey: ["org", "policies"],
    queryFn: () => getRust<{ policies: Policy[] }>("org.policies"),
    retry: false,
  });
}

export function useOrgSessions() {
  return useQuery<{ sessions: SessionDevice[] }, ApiError>({
    queryKey: ["org", "sessions"],
    queryFn: () => getRust<{ sessions: SessionDevice[] }>("org.sessions"),
    retry: false,
  });
}

export function useAnomalies() {
  return useQuery<{ alerts: AnomalyAlert[] }, ApiError>({
    queryKey: ["org", "anomalies"],
    queryFn: () => getRust<{ alerts: AnomalyAlert[] }>("org.anomalies"),
    retry: false,
  });
}

export function useOwnershipProof() {
  return useQuery<{ tiles: ProofTile[]; domain: string | null; pdf_url: string | null }, ApiError>({
    queryKey: ["org", "proof"],
    queryFn: () =>
      getRust<{ tiles: ProofTile[]; domain: string | null; pdf_url: string | null }>(
        "org.proof",
      ),
    retry: false,
  });
}

export function useOrgLedger() {
  return useQuery<{ entries: LedgerEntry[] }, ApiError>({
    queryKey: ["org", "audit"],
    queryFn: () => getRust<{ entries: LedgerEntry[] }>("org.audit"),
    retry: false,
  });
}

export type OrgMailbox = {
  id: string;
  address: string;
  display_name: string;
  active: boolean;
  purpose: string;
  box_type?: string;
};

export type OrgMailboxList = {
  ok: true;
  mailboxes: OrgMailbox[];
  plan: string;
  limit: number | null;
  used: number;
  remaining: boolean;
};

export function useOrgMailboxes() {
  return useQuery<OrgMailboxList, ApiError>({
    queryKey: ["org", "mailboxes"],
    queryFn: () => getRust<OrgMailboxList>("org.mailboxes.list"),
    retry: false,
  });
}

export function useOrgGraph(days: number) {
  return useQuery<OrgGraph, ApiError>({
    queryKey: ["org", "graph", days],
    queryFn: () => getRust<OrgGraph>("org.graph", { days }),
    retry: false,
  });
}

export function useCompliance() {
  return useQuery<ComplianceSnapshot, ApiError>({
    queryKey: ["org", "compliance"],
    queryFn: () => getRust<ComplianceSnapshot>("org.compliance"),
    retry: false,
  });
}

export function useBreakGlass() {
  return useQuery<{ grants: BreakGlassGrant[] }, ApiError>({
    queryKey: ["org", "break-glass"],
    queryFn: () => getRust<{ grants: BreakGlassGrant[] }>("org.breakGlass"),
    retry: false,
  });
}

export function useFounderOrgState() {
  return useQuery<FounderOrgState, ApiError>({
    queryKey: ["founder", "org", "state"],
    queryFn: () => get<FounderOrgState>("founder.org.state", "/api/founder/org/state"),
    retry: false,
  });
}

export function useFounderOrgList() {
  return useQuery<{ organisations: FounderOrgRow[] }, ApiError>({
    queryKey: ["founder", "org", "list"],
    queryFn: () =>
      get<{ organisations: FounderOrgRow[] }>("founder.org.list", "/api/founder/org/list"),
    retry: false,
  });
}

/* -------------------------------------------------------------- mutations */

function useOrgMutationRust<TInput, TOutput>(procedure: string, invalidate: string[][]) {
  const qc = useQueryClient();
  return useMutation<TOutput, ApiError, TInput>({
    mutationFn: (input) => rpc<TOutput>(procedure, input),
    onSuccess: () => {
      for (const key of invalidate) void qc.invalidateQueries({ queryKey: key });
    },
  });
}

function useOrgMutation<TInput, TOutput>(procedure: string, path: string, invalidate: string[][]) {
  const qc = useQueryClient();
  return useMutation<TOutput, ApiError, TInput>({
    mutationFn: (input) =>
      rpcOrRest<TOutput>(procedure, { path, method: "POST", body: input }, input),
    onSuccess: () => {
      for (const key of invalidate) void qc.invalidateQueries({ queryKey: key });
    },
  });
}

/** Instant revoke — one call, server does sessions + devices + aliases + handover. */
export function useRevokeMember() {
  return useOrgMutationRust<{ user_id: string; transfer_to?: string }, { ok: true; ms: number }>(
    "org.members.revoke",
    [
      ["org", "members"],
      ["org", "overview"],
      ["org", "audit"],
      ["org", "sessions"],
    ],
  );
}

export function useCreateMailbox() {
  return useOrgMutationRust<
    { address: string },
    { ok: true; mailbox: OrgMailbox; plan: string; remaining: boolean }
  >("org.mailboxes.create", [
    ["org", "mailboxes"],
    ["org", "overview"],
    ["org", "audit"],
  ]);
}

/** Blast radius preview — never destructive, read-only POST. */
export function useBlastRadius() {
  return useOrgMutationRust<{ user_id: string }, BlastRadius>(
    "org.members.blastRadius",
    [],
  );
}

export function useKillSession() {
  return useOrgMutationRust<{ session_id: string }, { ok: true }>(
    "org.sessions.kill",
    [
      ["org", "sessions"],
      ["org", "audit"],
    ],
  );
}

export function useSimulatePolicy() {
  return useOrgMutationRust<{ policy_id: string }, PolicySimulation>(
    "org.policies.simulate",
    [],
  );
}

export function useTogglePolicy() {
  return useOrgMutationRust<{ policy_id: string; enabled: boolean }, { ok: true }>(
    "org.policies.toggle",
    [
      ["org", "policies"],
      ["org", "overview"],
      ["org", "audit"],
    ],
  );
}

export function useVerifyLedger() {
  return useOrgMutationRust<Record<string, never>, LedgerVerdict>(
    "org.audit.verify",
    [],
  );
}

export function useGrantBreakGlass() {
  return useOrgMutationRust<{ reason: string; minutes: number }, BreakGlassGrant>(
    "org.breakGlass.grant",
    [
      ["org", "break-glass"],
      ["org", "audit"],
    ],
  );
}

export function useFounderOrgKillSwitch() {
  return useOrgMutation<
    { org_writes_enabled?: boolean; organisation_id?: string; writes_enabled?: boolean },
    { ok: true }
  >("founder.org.killSwitch", "/api/founder/org/kill-switch", [
    ["founder", "org", "state"],
    ["founder", "org", "list"],
  ]);
}

/** Impersonate-with-audit — the audit row is written before the session is minted. */
export function useImpersonate() {
  return useOrgMutation<{ user_id: string; reason: string }, { ok: true; audit_id: string }>(
    "founder.org.impersonate",
    "/api/founder/org/impersonate",
    [["org", "audit"]],
  );
}

/* ---------------------------------------------------------- ORG-S3 (12 Dec 2026): Rust-only doors (SQL E224 and E231), no Bun twin exists, so they are called with rpc(), never with a Bun fallback */

export type StaffAccessLine = { seq: number; actor: string; action: string; target: string | null; ip: string | null; hash: string; created_at: string };

/** Every time Anexomail staff touched this company's data: the lines "staff.access:<scope>" on the company's own chain. */
export function useStaffAccess() {
  return useQuery<{ entries: StaffAccessLine[] }, ApiError>({
    queryKey: ["org", "staff-access"],
    queryFn: () => rpc<{ entries: StaffAccessLine[] }>("org.staffAccess", {}),
    retry: false,
  });
}

/** End an emergency grant now (owner or admin). The SQL door works even while writes are switched off: ending access is a safety action. */
export function useEndBreakGlass() {
  const qc = useQueryClient();
  return useMutation<{ id: string; state: string }, ApiError, { grant_id: string }>({
    mutationFn: (input) => rpc<{ id: string; state: string }>("org.breakGlass.revoke", input),
    onSuccess: () => {
      for (const key of [["org", "break-glass"], ["org", "audit"], ["org", "staff-access"]]) void qc.invalidateQueries({ queryKey: key });
    },
  });
}

export type MemberAsOf = { user_id: string; email: string | null; role: string | null; status: string | null; department: string | null; mfa: boolean | null; active: boolean; since: string; set_by?: string | null; set_by_known?: boolean; via?: string | null; op?: string };
export type MembersAsOf = { as_of: string; known_since: string | null; complete: boolean; members: MemberAsOf[] };

/** The people and their roles as they were at a moment (from the append-only member history of E224). */
export function useMembersAsOf() {
  return useMutation<MembersAsOf, ApiError, { at: string }>({
    mutationFn: (input) => rpc<MembersAsOf>("org.membersAsOf", input),
  });
}

export type LedgerExportFile = {
  export_id: string;
  format: "csv" | "json";
  filename: string;
  content: string;
  rows: number;
  sha256: string;
  sha512: string;
  expires_at: string;
  line_seq: number;
};

/** Make an export (SQL E231): the export is itself a ledger line, both hashes are kept, the link expires. */
export function useMakeExport() {
  const qc = useQueryClient();
  return useMutation<LedgerExportFile, ApiError, { format: "csv" | "json"; filter: Record<string, unknown> }>({
    mutationFn: (input) => rpc<LedgerExportFile>("org.export.make", input),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["org", "audit"] }),
  });
}

/** Download an export again while its link lives; the database refuses an expired link and a changed chain. */
export function useFetchExport() {
  return useMutation<LedgerExportFile, ApiError, { export_id: string }>({
    mutationFn: (input) => rpc<LedgerExportFile>("org.export.fetch", input),
  });
}

export type RiskScanResult = { opened: number; by_kind: Record<string, number> };

/** Run the risk scan now (owner or admin): impossible travel and admins who went quiet (K9: no second-check signal in awam). The SQL door (E224) checks the role again and respects the kill switch. */
export function useRiskScan() {
  const qc = useQueryClient();
  return useMutation<RiskScanResult, ApiError, Record<string, never>>({
    mutationFn: (input) => rpc<RiskScanResult>("org.riskScan", input),
    onSuccess: () => {
      for (const key of [["org", "anomalies"], ["org", "audit"], ["org", "overview"]]) void qc.invalidateQueries({ queryKey: key });
    },
  });
}

