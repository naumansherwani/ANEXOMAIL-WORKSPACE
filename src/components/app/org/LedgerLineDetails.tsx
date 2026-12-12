/**
 * ORG-S3 (12 Dec 2026, checklist ORG-137): Details of one ledger line: where it came from, its line id with a Copy button, and the two hashes that chain it.
 * Only what the chain really holds is shown. There is no "person id" or "trace id" in the chain, so none is invented: the person is the actor already shown on the line.
 */
import { useState } from "react";

import { Button } from "@/components/ui/button";
import type { LedgerEntry } from "@/lib/org";

export function LedgerLineDetails({ entry }: { entry: LedgerEntry }) {
  const [open, setOpen] = useState(false);
  const [msg, setMsg] = useState("");
  const copy = () => {
    try {
      void navigator.clipboard.writeText(entry.id).then(
        () => setMsg("Copied."),
        () => setMsg("Select the line id and copy it."),
      );
    } catch {
      setMsg("Select the line id and copy it.");
    }
  };
  return (
    <div className="mt-ax-2">
      <Button variant="secondary" size="sm" className="min-h-9" aria-expanded={open} onClick={() => setOpen((x) => !x)}>
        Details
      </Button>
      {open && (
        <dl className="ax-caption mt-ax-2 grid gap-1 text-muted-foreground" aria-label={`Details of entry ${entry.seq}`}>
          <div>
            <dt className="inline font-semibold text-foreground">From </dt>
            <dd className="inline">{entry.ip ? entry.ip : "no network address was recorded for this line"}</dd>
          </div>
          <div className="min-w-0 break-all">
            <dt className="inline font-semibold text-foreground">Line id </dt>
            <dd className="inline font-mono">{entry.id}</dd>
          </div>
          <div className="min-w-0 break-all">
            <dt className="inline font-semibold text-foreground">Hash </dt>
            <dd className="inline font-mono">{entry.hash}</dd>
          </div>
          <div className="min-w-0 break-all">
            <dt className="inline font-semibold text-foreground">Previous hash </dt>
            <dd className="inline font-mono">{entry.prev_hash ?? "none (first line)"}</dd>
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <Button variant="secondary" size="sm" className="min-h-9" onClick={copy}>
              Copy line id
            </Button>
            <span role="status">{msg}</span>
          </div>
        </dl>
      )}
    </div>
  );
}
