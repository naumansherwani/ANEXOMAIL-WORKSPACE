/**
 * The tamper-evident audit ledger: title row with "Verify chain", the verdict, and the entries — one component used by
 * Organisation → Audit ledger and Admin → Audit log, so both always say (and show) the same thing.
 */
import { Download, Link2, ShieldCheck } from "lucide-react";
import { useEffect, useRef, useState } from "react";

import { CardBody, StatSkeleton } from "@/components/app/dashboard/DashboardCard";
import { LedgerExport } from "@/components/app/org/LedgerExport";
import { LedgerLineDetails } from "@/components/app/org/LedgerLineDetails";
import { Chip, SectionTitle } from "@/components/app/org/OrgBits";
import { Button } from "@/components/ui/button";
import { relativeTime } from "@/lib/mail";
import { notify } from "@/lib/notify";
import { useOrgLedger, useOrgMembers, useVerifyLedger, type LedgerVerdict } from "@/lib/org";
import { EMPTY_FILTER, exportAvailability, filterIsOn, filterLines, LEDGER_KINDS, personLabel, type LedgerFilter, type LedgerResult, resultOf } from "@/lib/org-ledger-pure";

export function LedgerPanel({ title, hint, empty }: { title: string; hint: string; empty?: string }) {
  const ledger = useOrgLedger();
  // 25 Dec 2026 (audit K8): the person's address in place of the id the chain keeps (members of this company only; an unknown id stays as it is).
  const people = useOrgMembers("all");
  const names: Record<string, string> = Object.fromEntries((people.data?.members ?? []).map((m) => [m.user_id, m.email]));
  const verify = useVerifyLedger();
  const [verdict, setVerdict] = useState<LedgerVerdict | null>(null);
  // ORG-S3 (12 Dec 2026, ORG-136 and ORG-137): search, days, kinds, result, export
  const [filter, setFilter] = useState<LedgerFilter>(EMPTY_FILTER);
  const [exporting, setExporting] = useState(false);
  // ORG-154: no ledger line at all = nothing to export; the button says so instead of failing
  const exportOffer = exportAvailability(ledger.data ? ledger.data.entries.length : undefined);
  const search = useRef<HTMLInputElement>(null);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const tag = (e.target as HTMLElement | null)?.tagName ?? "";
      if (e.key === "/" && tag !== "INPUT" && tag !== "TEXTAREA" && tag !== "SELECT") {
        e.preventDefault();
        search.current?.focus();
      }
    };
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, []);
  const set = (p: Partial<LedgerFilter>) => setFilter((f) => ({ ...f, ...p }));
  const toggleKind = (k: string) => set({ kinds: filter.kinds.includes(k) ? filter.kinds.filter((x) => x !== k) : [...filter.kinds, k] });

  const runVerify = () =>
    verify.mutate(
      {},
      {
        onSuccess: (v) => {
          setVerdict(v);
          if (v.ok) notify.done("Chain intact", `${v.checked} entries verified.`);
          else
            notify.failed("Chain broken", {
              description: `First break at entry #${v.broken_at_seq}.`,
            });
        },
        onError: (e) =>
          notify.failed("Could not verify", {
            description: e.message,
          }),
      },
    );

  return (
    <>
      <div className="mb-ax-4 flex flex-wrap items-end gap-3">
        <div className="min-w-0 flex-1 basis-60">
          <SectionTitle title={title} hint={hint} />
        </div>
        {ledger.error?.status !== 403 && (
          <Button
            variant="secondary"
            className="ax-tap max-sm:w-full"
            disabled={verify.isPending}
            onClick={runVerify}
          >
            <ShieldCheck className="size-4" aria-hidden="true" />
            {verify.isPending ? "Verifying…" : "Verify chain"}
          </Button>
        )}
      </div>

      {verdict && (
        <div
          role="status"
          className={`mb-ax-4 rounded-2xl border p-ax-4 ${
            verdict.ok ? "border-success/40 bg-success/5" : "border-danger/40 bg-danger/5"
          }`}
        >
          <p className="text-[13px] font-bold text-foreground">
            {verdict.ok ? "Chain intact" : `Chain broken at entry #${verdict.broken_at_seq}`}
          </p>
          <p className="ax-caption mt-1 text-muted-foreground">
            {verdict.checked} entries checked · verified {relativeTime(verdict.verified_at)}
          </p>
        </div>
      )}

      {ledger.error?.status !== 403 && (
        <div className="mb-ax-4 space-y-ax-3">
          <div className="flex flex-wrap items-center gap-2" role="search">
            <input
              ref={search}
              type="search"
              aria-label="Search entries"
              placeholder="Search a person, an action or a line number"
              value={filter.q}
              onChange={(e) => set({ q: e.target.value })}
              className="ax-tap min-h-9 min-w-0 flex-1 basis-56 rounded-xl border border-border bg-card px-3 text-sm text-foreground"
            />
            <input type="date" aria-label="From day" value={filter.from} onChange={(e) => set({ from: e.target.value })} className="ax-tap min-h-9 rounded-xl border border-border bg-card px-3 text-sm text-foreground" />
            <input type="date" aria-label="To day" value={filter.to} onChange={(e) => set({ to: e.target.value })} className="ax-tap min-h-9 rounded-xl border border-border bg-card px-3 text-sm text-foreground" />
          </div>
          <div className="flex flex-wrap gap-1.5" role="group" aria-label="Filter by kind">
            {LEDGER_KINDS.map(([k, label]) => (
              <button
                key={k}
                type="button"
                aria-pressed={filter.kinds.includes(k)}
                onClick={() => toggleKind(k)}
                className={`min-h-9 rounded-full border px-3 text-xs font-semibold ${filter.kinds.includes(k) ? "border-ring bg-secondary text-foreground" : "border-border text-muted-foreground"}`}
              >
                {label}
              </button>
            ))}
          </div>
          <div className="flex flex-wrap items-center gap-1.5" role="group" aria-label="Filter by result">
            <span className="ax-caption mr-1 text-muted-foreground">Result</span>
            {([["all", "All"], ["ok", "Success"], ["refused", "Refused"]] as [LedgerResult, string][]).map(([r, label]) => (
              <button
                key={r}
                type="button"
                aria-pressed={filter.result === r}
                onClick={() => set({ result: r })}
                className={`min-h-9 rounded-full border px-3 text-xs font-semibold ${filter.result === r ? "border-ring bg-secondary text-foreground" : "border-border text-muted-foreground"}`}
              >
                {label}
              </button>
            ))}
          </div>
          <div className="flex flex-wrap items-center gap-3">
            <Button
              variant="secondary"
              className="ax-tap"
              aria-expanded={exporting}
              disabled={!exportOffer.ok}
              aria-describedby={exportOffer.reason ? "ledger-export-why" : undefined}
              onClick={() => setExporting((x) => !x)}
            >
              <Download className="size-4" aria-hidden="true" />
              Export…
            </Button>
            {exportOffer.reason && (
              <span id="ledger-export-why" className="ax-caption text-muted-foreground">
                {exportOffer.reason}
              </span>
            )}
            <span className="ax-caption text-muted-foreground">
              Press <kbd className="rounded border border-border px-1 font-mono">/</kbd> to search
            </span>
          </div>
        </div>
      )}
      {exporting && exportOffer.ok && ledger.error?.status !== 403 && <LedgerExport filter={filter} onClose={() => setExporting(false)} />}

      {ledger.error?.status === 403 ? (
        <p className="ax-plane rounded-2xl p-ax-4 text-sm text-muted-foreground" role="status">
          Only a workspace owner or admin can read the audit ledger. Ask your owner if you need to see it.
        </p>
      ) : (
        <CardBody
          query={{
            data: ledger.data,
            isPending: ledger.isPending,
            error: ledger.error ?? null,
            refetch: () => void ledger.refetch(),
          }}
          endpoint="/api/org/audit"
          skeleton={<StatSkeleton rows={8} />}
        >
          {(data) => {
            const shown = filterLines(data.entries, filter);
            return shown.length === 0 ? (
              <p className="ax-caption text-muted-foreground" role="status">
                {filterIsOn(filter) && data.entries.length > 0
                  ? "No entries match these filters. Clear them to see everything."
                  : (empty ?? "Nothing recorded yet.")}
              </p>
            ) : (
              <ul className="space-y-1.5">
                {data.entries.length >= 200 && (
                  <li className="ax-caption text-muted-foreground">Showing the newest 200 entries. An export covers the whole ledger.</li>
                )}
                {shown.map((e) => (
                  <li key={e.id} className="rounded-xl border border-border px-ax-3 py-ax-2">
                    <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
                      <Chip>#{e.seq}</Chip>
                      <span className="text-[13px] font-semibold text-foreground">{e.action.replace(/^refused:/, "")}</span>
                      <Chip tone={resultOf(e.action) === "refused" ? "bad" : "good"}>{resultOf(e.action) === "refused" ? "Refused" : "Success"}</Chip>
                      <span className="ax-caption min-w-0 break-words text-muted-foreground">
                        {e.actor}
                        {e.target ? ` → ${personLabel(e.target, names)}` : ""}
                        {e.ip ? ` · ${e.ip}` : ""}
                      </span>
                      <span className="ax-caption ml-auto text-muted-foreground">
                        {relativeTime(e.created_at)}
                      </span>
                    </div>
                    <p className="ax-caption mt-1 flex items-center gap-1.5 truncate font-mono text-muted-foreground">
                      <Link2 className="size-3 shrink-0" aria-hidden="true" />
                      {e.hash.slice(0, 16)}… ←{" "}
                      {e.prev_hash ? `${e.prev_hash.slice(0, 16)}…` : "genesis"}
                    </p>
                    <LedgerLineDetails entry={e} />
                  </li>
                ))}
              </ul>
            );
          }}
        </CardBody>
      )}
    </>
  );
}
