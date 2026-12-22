/**
 * ANEXOMAIL Workspace — Information Architecture (Phase 2, locked).
 *
 * Single source of truth for navigation, folders, roles and hierarchy.
 * Nothing here is display copy for the public site; this is the app surface.
 *
 * Hierarchy: Organization -> Domain -> Address (personal | shared)
 *            -> Mailbox -> Thread -> Message
 */

export type WorkspaceRole = "owner" | "admin" | "member";

export const ROLES: {
  id: WorkspaceRole;
  label: string;
  summary: string;
}[] = [
  {
    id: "owner",
    label: "Owner",
    summary: "Owns the organisation, billing and the domain. Cannot be removed.",
  },
  {
    id: "admin",
    label: "Admin",
    summary: "Manages domains, addresses, members, audit and exports.",
  },
  {
    id: "member",
    label: "Member",
    summary: "Uses their own mailbox and any shared address they are added to.",
  },
];

/**
 * Per-address capability, not a global role — keeps the role list short
 * while still giving shared addresses (sales@, support@) an owner.
 */
export const ADDRESS_MANAGER_FLAG = {
  id: "manager",
  label: "Address manager",
  summary:
    "Set on a single shared address. Can add or remove people on that address and change its routing.",
} as const;

export type MailFolder =
  | "inbox" | "snoozed" | "assigned" | "waiting" | "sent" | "drafts" | "archive" | "spam" | "trash"
  // Business Max mailbox views (his 23 Dec 2026 00:05 word: demo v3 APPROVED). Only a Max account sees or opens them.
  | "starred" | "allmail" | "scheduled" | "important" | "purchases";

export const MAIL_FOLDERS: { id: MailFolder; label: string }[] = [
  { id: "inbox", label: "Inbox" },
  { id: "snoozed", label: "Snoozed" },
  { id: "assigned", label: "Assigned to me" },
  { id: "waiting", label: "Waiting" },
  { id: "sent", label: "Sent" },
  { id: "drafts", label: "Drafts" },
  { id: "archive", label: "Archive" },
  { id: "spam", label: "Spam" },
  { id: "trash", label: "Trash" },
];

/** Business Max views (demo v3): kept OUT of MAIL_FOLDERS, so every older package keeps exactly its list. */
export const MAX_VIEW_FOLDERS: { id: MailFolder; label: string }[] = [
  { id: "starred", label: "Starred" },
  { id: "allmail", label: "All Mail" },
  { id: "scheduled", label: "Scheduled" },
  { id: "important", label: "Important" },
  { id: "purchases", label: "Purchases" },
];

/** Business Max only (demo v3): these views never show on another package. */
export const MAX_MAIL_VIEWS: readonly MailFolder[] = ["starred", "allmail", "scheduled", "important", "purchases"];
export function isMaxMailView(id: string): boolean {
  return (MAX_MAIL_VIEWS as readonly string[]).includes(id);
}

/** Business Max rail, approved demo v3: the main folders first, the rest behind "More". */
export const MAX_MAIL_MAIN: readonly MailFolder[] = ["inbox", "starred", "snoozed", "sent", "drafts", "purchases"];
export const MAX_MAIL_MORE: readonly MailFolder[] = ["important", "scheduled", "allmail", "assigned", "waiting", "archive", "spam", "trash"];
export function maxMailFolders(part: "main" | "more"): { id: MailFolder; label: string }[] {
  const ids = part === "main" ? MAX_MAIL_MAIN : MAX_MAIL_MORE;
  return ids.map((id) => [...MAIL_FOLDERS, ...MAX_VIEW_FOLDERS].find((f) => f.id === id)!).filter(Boolean);
}

/** T3b (his 17 Dec 2026 00:38 word): the Snoozed folder belongs to the Pro mail tools, so Basic never sees it. */
export function mailFoldersFor(proMail: boolean): { id: MailFolder; label: string }[] {
  return proMail ? MAIL_FOLDERS : MAIL_FOLDERS.filter((f) => f.id !== "snoozed");
}

export function isMailFolder(value: string): value is MailFolder {
  return MAIL_FOLDERS.some((f) => f.id === value) || MAX_VIEW_FOLDERS.some((f) => f.id === value);
}

/** Thread is the unit of work — this is the status ladder for it. */
export const THREAD_STATUSES = ["open", "waiting", "done"] as const;
export type ThreadStatus = (typeof THREAD_STATUSES)[number];

export const ADMIN_SECTIONS: {
  to: string;
  label: string;
  summary: string;
}[] = [
  { to: "/app/admin", label: "Domains", summary: "DNS, DKIM, SPF, DMARC, TLS" },
  { to: "/app/admin/members", label: "Members", summary: "People and roles" },
  { to: "/app/admin/teams", label: "Teams", summary: "Groups that own shared work" },
  { to: "/app/admin/migrate", label: "Import mail", summary: "Bring your old mailbox over" },
  {
    to: "/app/admin/addresses",
    label: "Addresses",
    summary: "Personal and shared addresses",
  },
  { to: "/app/admin/audit", label: "Audit", summary: "Every action, who and when" },
  { to: "/app/admin/export", label: "Export", summary: "Take your data out, any time" },
  // Phase 25 — Admin Center
  { to: "/app/admin/health", label: "Health", summary: "Checks that fix themselves" },
  { to: "/app/admin/monitoring", label: "Monitoring", summary: "Delivery watchtower, live" },
  { to: "/app/admin/storage", label: "Storage", summary: "Days until full, not just used" },
  { to: "/app/admin/logs", label: "Logs", summary: "Readable logs and incidents" },
  { to: "/app/admin/reports", label: "Reports", summary: "Board-ready, real numbers" },
  { to: "/app/admin/diagnostics", label: "Diagnostics", summary: "Whole-stack signed proof pack" },
];

/** Phase 26 — Security Platform. NO API KEYS: Device Trust unki jagah. */
export const SECURITY_SECTIONS: {
  to:
    | "/app/security"
    | "/app/security/devices"
    | "/app/security/vault"
    | "/app/security/sessions"
    | "/app/security/history"
    | "/app/security/encryption"
    | "/app/security/proof";
  label: string;
  summary: string;
}[] = [
  { to: "/app/security", label: "Overview", summary: "Score, ledger, what to fix next" },
  {
    to: "/app/security/devices",
    label: "Device trust",
    summary: "Fingerprint, score, one-click kill",
  },
  {
    to: "/app/security/vault",
    label: "Device vault",
    summary: "Sealed device identity, retention, revoke",
  },
  {
    to: "/app/security/sessions",
    label: "Sessions",
    summary: "Live sessions and blast-radius kill",
  },
  {
    to: "/app/security/history",
    label: "Login replay",
    summary: "Every login with its risk story",
  },
  {
    to: "/app/security/encryption",
    label: "Encryption",
    summary: "At rest, in transit, with proof",
  },
  {
    to: "/app/security/proof",
    label: "Ownership proof",
    summary: "DKIM, SPF, DMARC, TLS — signed",
  },
];

export const PERF_SECTIONS: {
  to:
    | "/app/perf"
    | "/app/perf/budgets"
    | "/app/perf/prefetch"
    | "/app/perf/search"
    | "/app/perf/devices"
    | "/app/perf/regressions";
  label: string;
  summary: string;
}[] = [
  { to: "/app/perf", label: "Overview", summary: "Speed score, slowest actions, advice" },
  {
    to: "/app/perf/budgets",
    label: "Speed receipts",
    summary: "p50/p95/p99 vs budget, per action",
  },
  {
    to: "/app/perf/prefetch",
    label: "Prefetch brain",
    summary: "Predicted opens, ms saved, cold map",
  },
  { to: "/app/perf/search", label: "Query lab", summary: "Stage waterfall of a real query" },
  { to: "/app/perf/devices", label: "Device twins", summary: "Which device is slow, and where" },
  {
    to: "/app/perf/regressions",
    label: "Regression sentinel",
    summary: "Release-over-release latency diff",
  },
];
