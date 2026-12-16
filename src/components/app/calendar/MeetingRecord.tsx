import { useQuery } from "@tanstack/react-query";
import { useState } from "react";
import { Check, Download, Loader2, ShieldCheck, X } from "lucide-react";

import { PremiumSeal } from "@/components/app/PremiumSkin";
import { Button } from "@/components/ui/button";
import { useAuth } from "@/lib/auth";
import { checkLine, fetchRecord, fetchReceipt, NO_TICKS, receiptFile, tickWords, type RecordLine, type TickState } from "@/lib/meeting-record";
import { isPremiumSkin } from "@/lib/premium-skin-pure";
import { surfaceFromSession } from "@/lib/plan-surface";

/**
 * C4 Meeting record (his 17 Dec 2026 01:33 and 02:34 words): every change of this meeting, each with its Receipt. Four ticks, checked on THIS device with the
 * Rust WebAssembly kernel: Ed25519, ML-DSA-65, SHA-256 + SHA-512, Checked on this device. One failed check = no tick at all. Mounted ONLY for Business Premium and
 * Business Max (EventDetail, one line with useMeetingRecord); the server refuses every other package too. No title, agenda or guest address is in the record:
 * only what changed, when, and the hashes.
 */

const KIND_WORDS: Record<string, string> = {
  created: "Meeting created",
  changed: "Changed",
  cancelled: "Cancelled",
  restored: "Brought back",
  deleted: "Removed",
  guests: "Guests changed",
};
const FIELD_WORDS: Record<string, string> = {
  title: "title", starts_at: "start time", ends_at: "end time", location: "place", all_day: "all day", agenda: "agenda", status: "status",
  cancelled_at: "cancelled", rrule: "repeat", exdates: "skipped dates", tz: "time zone", organiser: "organiser", owner_id: "owner", kind: "type", guests: "guests",
};

export function lineWords(l: Pick<RecordLine, "kind" | "fields">): string {
  const k = KIND_WORDS[l.kind] ?? "Changed";
  if (l.kind !== "changed" || l.fields.length === 0) return k;
  return `${k}: ${l.fields.map((f) => FIELD_WORDS[f] ?? f).join(", ")}`;
}

function when(at: string): string {
  const d = new Date(at);
  return Number.isNaN(d.getTime()) ? at : d.toLocaleString(undefined, { dateStyle: "medium", timeStyle: "short" });
}

const TICKS: Array<[keyof Omit<TickState, "reason" | "device">, string]> = [
  ["ed25519", "Ed25519"],
  ["mldsa", "ML-DSA-65"],
  ["sha", "SHA-256 + SHA-512"],
];

function Ticks({ t }: { t: TickState }) {
  return (
    <div className="mt-ax-2 flex flex-wrap gap-2" data-testid="record-ticks">
      {t.device ? (
        <>
          {TICKS.map(([k, label]) => (
            <span key={k} className="inline-flex min-h-8 items-center gap-1 rounded-full border border-border px-2.5 text-[12px] font-medium">
              <Check className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              {label}
            </span>
          ))}
          <span className="inline-flex min-h-8 items-center gap-1 rounded-full border border-primary/60 px-2.5 text-[12px] font-semibold">
            <ShieldCheck className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            {tickWords(t)}
          </span>
        </>
      ) : (
        <span className="inline-flex min-h-8 items-center gap-1 text-[12px] text-muted-foreground">
          <X className="h-3.5 w-3.5" aria-hidden="true" />
          {tickWords(t)}
        </span>
      )}
    </div>
  );
}

function RecordRow({ line, org }: { line: RecordLine; org: string | null }) {
  const [state, setState] = useState<TickState | null>(null);
  const [busy, setBusy] = useState(false);
  const check = async () => {
    setBusy(true);
    setState(await checkLine(line));
    setBusy(false);
  };
  const download = async () => {
    try {
      const r = await fetchReceipt(line.seq);
      const blob = new Blob([receiptFile(org, line, r)], { type: "application/json" });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = `meeting-receipt-${line.seq}.json`;
      a.click();
      setTimeout(() => URL.revokeObjectURL(url), 2000);
    } catch {
      setState({ ...NO_TICKS, reason: "unreachable" });
    }
  };
  return (
    <li className="rounded-xl border border-border bg-card/60 p-ax-3">
      <div className="flex flex-wrap items-center gap-2">
        <span className="text-[13px] font-semibold">{lineWords(line)}</span>
        <span className="ax-caption text-muted-foreground">{when(line.at)}</span>
        <div className="ml-auto flex gap-2">
          <Button size="sm" variant="outline" className="min-h-10" onClick={() => void check()} disabled={busy} aria-label={`Check the receipt of change ${line.seq}`}>
            {busy ? <Loader2 className="h-4 w-4 animate-spin" aria-hidden="true" /> : null}
            Receipt
          </Button>
          <Button size="sm" variant="ghost" className="min-h-10" onClick={() => void download()} aria-label={`Download the receipt of change ${line.seq}`}>
            <Download className="h-4 w-4" aria-hidden="true" />
          </Button>
        </div>
      </div>
      {state ? <Ticks t={state} /> : null}
    </li>
  );
}

export function MeetingRecord({ eventId }: { eventId: string }) {
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  const q = useQuery({ queryKey: ["calendar", "record", eventId], queryFn: () => fetchRecord(eventId), staleTime: 15_000, retry: false });
  const premium = isPremiumSkin(billed);

  return (
    <section className="mt-ax-6" aria-label="Meeting record" data-testid="meeting-record">
      <div className="flex items-center gap-2">
        {premium ? <PremiumSeal className="h-8 w-8 text-primary" /> : null}
        <p className="ax-eyebrow">Meeting record</p>
      </div>
      {q.isPending ? <p className="ax-caption mt-ax-2 text-muted-foreground">Loading the record…</p> : null}
      {q.error ? (
        <p className="ax-caption mt-ax-2 text-muted-foreground">
          The record could not be loaded.{" "}
          <button type="button" className="min-h-10 underline underline-offset-4" onClick={() => void q.refetch()}>
            Try again
          </button>
        </p>
      ) : null}
      {q.data ? (
        q.data.lines.length === 0 ? (
          <p className="ax-caption mt-ax-2 text-muted-foreground">No change has been recorded for this meeting yet. Every change from now on is kept here with its receipt.</p>
        ) : (
          <ul className="mt-ax-3 space-y-2">
            {[...q.data.lines].reverse().map((l) => (
              <RecordRow key={l.seq} line={l} org={organisation?.id ?? null} />
            ))}
          </ul>
        )
      ) : null}
      {q.data && q.data.gaps > 0 ? (
        <p className="ax-caption mt-ax-2 text-muted-foreground">{q.data.gaps === 1 ? "One change" : `${q.data.gaps} changes`} could not be recorded. Our team has been told.</p>
      ) : null}
    </section>
  );
}
