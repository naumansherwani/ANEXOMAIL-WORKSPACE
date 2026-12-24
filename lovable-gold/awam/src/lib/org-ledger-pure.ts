/**
 * ORG-S3 (12 Dec 2026, SQL E231): the pure rules of the ledger screen. The SAME closed lists as the database (org_export_kind231, org_export_filter231),
 * so the filter the screen shows and the filter the export uses mean the same thing. No I/O here; tested in org-ledger-pure.test.ts.
 */

export const LEDGER_KINDS = [
  ["member_revokes", "Member revokes"],
  ["role_changes", "Role changes"],
  ["policy_changes", "Policy changes"],
  ["session_kills", "Session kills"],
  ["break_glass", "Break-glass"],
  ["mailboxes", "Mailboxes"],
  ["exports", "Exports"],
  ["staff_access", "Staff access"],
] as const;

export type LedgerKind = (typeof LEDGER_KINDS)[number][0] | "scans" | "other";
export type LedgerResult = "all" | "ok" | "refused";

/** The kind of a chain line, the same rule as org_export_kind231 in SQL. */
export function kindOf(action: string): LedgerKind {
  if (action === "member.revoke" || action === "refused:member.revoke") return "member_revokes";
  // 25 Dec 2026 (audit K8, SQL E278): role changes of the E232 door get their own kind, the same rule as org_export_kind231 after E278.
  if (action === "member.role" || action === "refused:member.role") return "role_changes";
  if (action.startsWith("policy.")) return "policy_changes";
  if (action.startsWith("session.")) return "session_kills";
  if (action.startsWith("break_glass.")) return "break_glass";
  if (action.startsWith("mailbox.")) return "mailboxes";
  if (action.startsWith("export.")) return "exports";
  if (action.startsWith("staff.access:")) return "staff_access";
  if (action === "risk.scan") return "scans";
  return "other";
}

/** Success or Refused: a refused action is written as "refused:<action>". */
export function resultOf(action: string): "ok" | "refused" {
  return action.startsWith("refused:") ? "refused" : "ok";
}

export type LedgerFilter = { q: string; kinds: string[]; result: LedgerResult; from: string; to: string };
export const EMPTY_FILTER: LedgerFilter = { q: "", kinds: [], result: "all", from: "", to: "" };

/** Is any filter on (the empty line then says that nothing matches, not that nothing happened). */
export function filterIsOn(f: LedgerFilter): boolean {
  return f.q.trim() !== "" || f.kinds.length > 0 || f.result !== "all" || f.from !== "" || f.to !== "";
}

type Line = { seq: number; actor: string; action: string; target: string | null; created_at: string };

/** The filter on the lines already on screen. The search is plain text (no pattern), the days are whole days in the viewer's time zone. */
export function filterLines<T extends Line>(lines: T[], f: LedgerFilter): T[] {
  const q = f.q.trim().toLowerCase();
  const from = f.from ? new Date(`${f.from}T00:00:00`).getTime() : null;
  const to = f.to ? new Date(`${f.to}T23:59:59.999`).getTime() : null;
  return lines.filter((l) => {
    if (f.kinds.length > 0 && !f.kinds.includes(kindOf(l.action))) return false;
    if (f.result !== "all" && resultOf(l.action) !== f.result) return false;
    if (q !== "" && ![l.actor, l.action, l.target ?? "", String(l.seq)].join(" ").toLowerCase().includes(q)) return false;
    const t = new Date(l.created_at).getTime();
    if (from !== null && t < from) return false;
    if (to !== null && t > to) return false;
    return true;
  });
}

/** The filter as the export door wants it: days become the start and end of the day in the viewer's time zone, as ISO times. */
export function exportFilter(f: LedgerFilter): Record<string, unknown> {
  const out: Record<string, unknown> = { kinds: f.kinds, result: f.result };
  if (f.q.trim() !== "") out.q = f.q.trim().slice(0, 200);
  if (f.from) out.from = new Date(`${f.from}T00:00:00`).toISOString();
  if (f.to) out.to = new Date(`${f.to}T23:59:59.999`).toISOString();
  return out;
}

/**
 * ORG-154 (12 Dec 2026): the Export button is offered only when the company has at least one ledger line. The v4 demo disables it on an empty company with the reason
 * in words; a button that can only fail ("We could not confirm the result") is a mistake, not a feature. The lines the screen holds are the whole ledger as the server
 * sent it (filters only narrow what is SHOWN), so no line at all means nothing to export, whatever the filter says. While the ledger is still loading nothing is offered.
 */
export function exportAvailability(lineCount: number | undefined): { ok: boolean; reason: string } {
  if (lineCount === undefined) return { ok: false, reason: "" };
  if (lineCount <= 0) return { ok: false, reason: "Nothing to export yet. The first admin action in your company becomes the first line." };
  return { ok: true, reason: "" };
}

/** Every answer of the export doors in plain words; anything unknown is the safe default (the result is not known). */
export const EXPORT_WORDS: Record<string, string> = {
  nothing_to_export: "Nothing to export yet.",
  export_burst: "Ten exports in ten minutes is the limit. Try again in a few minutes.",
  forbidden: "Only a workspace owner or admin can export the ledger. Ask your owner.",
  expired: "This download link has expired. Make a new export.",
  export_changed: "This export no longer matches the ledger. Do not rely on it. An alert has been opened.",
  org_writes_disabled: "Changes are switched off for your organisation right now, so no export can be recorded.",
  bad_input: "These filters can not be used for an export. Clear them and try again.",
  bad_format: "Choose CSV or JSON.",
  export_not_found: "This export was not found. Make a new export.",
  too_many_lines: "More than 5,000 lines match. Pick fewer days or kinds and export in parts.",
};
export const exportWords = (code: string | undefined): string =>
  (code && EXPORT_WORDS[code]) ?? "We could not confirm the result. It may already be saved. Press Refresh to see the real state.";

/** The words of the Run scan answer. A count of -1 means the call itself failed (the status says why); a failed call never claims that nothing was found. */
export function scanWords(
  opened: number,
  byKind: Record<string, number>,
  status?: number,
  code?: string,
): { tone: "good" | "warn"; title: string; body: string } {
  if (opened < 0) {
    if (status === 403 || code === "forbidden") return { tone: "warn", title: "No permission", body: "Only a workspace owner or admin can run a scan. Ask your owner." };
    if (status === 423 || code === "org_writes_disabled") return { tone: "warn", title: "Scan not run", body: "Changes are switched off for your organisation right now. Try again later." };
    return { tone: "warn", title: "Result unknown", body: "We could not confirm the result. It may already be saved. Press Refresh to see the real state." };
  }
  if (opened === 0) return { tone: "good", title: "Scan finished. No new alerts.", body: "If something is found, an alert opens in Alerts above and the owner is notified." };
  const parts = Object.entries(byKind).map(([k, n]) => `${n} ${k.replace(/_/g, " ")}`).join(", ");
  return { tone: "warn", title: `Scan finished. ${opened} new ${opened === 1 ? "alert" : "alerts"}.`, body: parts ? `Found: ${parts}. See Alerts above.` : "See Alerts above." };
}

/**
 * ORG-S3 (E232, checklist ORG-166): who set a person's role or status, in plain words. Only what the member history holds: a real name when an Organisation door made the change,
 * a plain "not recorded" otherwise. Never an invented name. An answer from before E232 carries no field, and then nothing is said.
 */
export function setByWords(m: { set_by?: string | null; set_by_known?: boolean; op?: string }): string {
  if (m.set_by_known === undefined) return "";
  if (m.set_by_known && m.set_by) return `Set by ${m.set_by}`;
  if (m.op === "snapshot") return "In place when history began";
  return "Who set this was not recorded";
}

/**
 * 25 Dec 2026 (audit K8): a ledger line names a person by the id the chain keeps. The screen shows the person's address when that id
 * belongs to a member of this company (the list the page already has); an unknown id stays as it is, nothing is invented.
 */
export function personLabel(target: string | null | undefined, names: Record<string, string>): string {
  const t = (target ?? "").trim();
  if (!t) return "";
  const n = names[t];
  return n && n.trim() ? n.trim() : t;
}
