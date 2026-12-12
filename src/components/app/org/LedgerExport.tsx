/**
 * ORG-S3 (12 Dec 2026, SQL E231, checklist ORG-136): Export entries. The export uses the filters of the ledger screen, is itself written in the ledger,
 * keeps SHA-256 AND SHA-512 of its lines, and its download link expires. Nothing is kept in the browser.
 */
import { Download } from "lucide-react";
import { useState } from "react";

import { Button } from "@/components/ui/button";
import { type LedgerExportFile, useFetchExport, useMakeExport } from "@/lib/org";
import { exportFilter, exportWords, type LedgerFilter } from "@/lib/org-ledger-pure";

const FORMAT_NOTE = { csv: "A plain table for a spreadsheet.", json: "Every field of every line, for your own tools." } as const;

function save(x: LedgerExportFile) {
  const blob = new Blob([x.content], { type: x.format === "csv" ? "text/csv;charset=utf-8" : "application/json;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = x.filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  window.setTimeout(() => URL.revokeObjectURL(url), 1000);
}

export function LedgerExport({ filter, onClose }: { filter: LedgerFilter; onClose: () => void }) {
  const [format, setFormat] = useState<"csv" | "json">("csv");
  const [ready, setReady] = useState<LedgerExportFile | null>(null);
  const [msg, setMsg] = useState("");
  const make = useMakeExport();
  const again = useFetchExport();

  const run = () => {
    setMsg("");
    make.mutate(
      { format, filter: exportFilter(filter) },
      {
        onSuccess: (x) => {
          setReady(x);
          save(x);
        },
        onError: (e) => setMsg(exportWords(e.status === 0 ? undefined : e.code)),
      },
    );
  };
  const download = () => {
    if (!ready) return;
    setMsg("");
    again.mutate({ export_id: ready.export_id }, { onSuccess: save, onError: (e) => setMsg(exportWords(e.status === 0 ? undefined : e.code)) });
  };

  return (
    <div className="ax-plane mb-ax-4 rounded-2xl p-ax-5" role="region" aria-label="Export entries">
      <div className="flex flex-wrap items-start gap-3">
        <div className="min-w-0 flex-1 basis-60">
          <p className="text-[15px] font-bold text-foreground">Export entries</p>
          <p className="ax-caption mt-1 text-muted-foreground">
            Uses the filters above. Every export is itself written in this ledger: who exported, what and when.
          </p>
        </div>
        <Button variant="secondary" className="ax-tap" onClick={onClose}>
          Close
        </Button>
      </div>
      <div className="mt-ax-4 flex flex-wrap items-center gap-2" role="group" aria-label="Format">
        <span className="ax-caption min-w-[4.5rem] text-muted-foreground">Format</span>
        {(["csv", "json"] as const).map((f) => (
          <button
            key={f}
            type="button"
            aria-pressed={format === f}
            onClick={() => setFormat(f)}
            className={`ax-tap min-h-9 rounded-full border px-4 text-[13px] font-semibold ${format === f ? "border-ring bg-secondary text-foreground" : "border-border text-muted-foreground"}`}
          >
            {f.toUpperCase()}
          </button>
        ))}
      </div>
      <p className="ax-caption mt-2 text-muted-foreground">{FORMAT_NOTE[format]}</p>
      <div className="mt-ax-4 flex flex-wrap items-center gap-3">
        <Button className="ax-tap" disabled={make.isPending} onClick={run}>
          <Download className="size-4" aria-hidden="true" />
          {make.isPending ? "Making the file…" : "Make the file"}
        </Button>
        <span className="ax-caption text-muted-foreground">The download link works for 2 hours, then it expires.</span>
      </div>
      {ready && (
        <div role="status" className="mt-ax-4 rounded-2xl border border-success/40 bg-success/5 p-ax-4">
          <p className="text-[13px] font-bold text-foreground">
            Export ready · {ready.rows} {ready.rows === 1 ? "entry" : "entries"}
          </p>
          <p className="ax-caption mt-1 text-muted-foreground">
            The link works until {new Date(ready.expires_at).toLocaleString()}, then it expires. Ledger line #{ready.line_seq} records this export.
          </p>
          <Button variant="secondary" className="ax-tap mt-ax-3" disabled={again.isPending} onClick={download}>
            {again.isPending ? "Checking…" : "Download again"}
          </Button>
        </div>
      )}
      {msg && (
        <p role="alert" className="ax-caption mt-ax-3 text-muted-foreground">
          {msg}
        </p>
      )}
    </div>
  );
}
