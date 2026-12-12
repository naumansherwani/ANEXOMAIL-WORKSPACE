/**
 * ORG-S3 (12 Dec 2026, checklist ORG-152): Run scan now. Looks for impossible travel, admins without a second check and admins who have gone quiet.
 * The answer is the real count the database gives; nothing is shown as a last-scan time because a scan that finds nothing leaves no line to read it from.
 */
import { Search } from "lucide-react";
import { useState } from "react";

import { SectionTitle } from "@/components/app/org/OrgBits";
import { Button } from "@/components/ui/button";
import { useRiskScan } from "@/lib/org";
import { scanWords } from "@/lib/org-ledger-pure";

export function RiskScanSection() {
  const scan = useRiskScan();
  const [out, setOut] = useState<{ tone: "good" | "warn"; title: string; body: string } | null>(null);
  const run = () => {
    setOut(null);
    scan.mutate(
      {},
      {
        onSuccess: (r) => setOut(scanWords(r.opened, r.by_kind)),
        onError: (e) => setOut(scanWords(-1, {}, e.status, e.code)),
      },
    );
  };
  return (
    <section className="mt-10">
      <SectionTitle
        title="Risk scan"
        hint="Looks for impossible travel, admins without a second check, and admins who have gone quiet. It runs by itself; run it now if you want an answer today."
      />
      <div className="ax-plane rounded-2xl p-ax-5">
        <Button className="ax-tap" disabled={scan.isPending} onClick={run}>
          <Search className="size-4" aria-hidden="true" />
          {scan.isPending ? "Scanning…" : "Run scan now"}
        </Button>
        <div role="status" className="mt-ax-3">
          {out && (
            <div className={`rounded-2xl border p-ax-4 ${out.tone === "good" ? "border-success/40 bg-success/5" : "border-warning/40 bg-warning/5"}`}>
              <p className="text-[13px] font-bold text-foreground">{out.title}</p>
              <p className="ax-caption mt-1 text-muted-foreground">{out.body}</p>
            </div>
          )}
        </div>
      </div>
    </section>
  );
}
