import { createFileRoute } from "@tanstack/react-router";
import { useQuery } from "@tanstack/react-query";
import { useState } from "react";
import { CalendarClock, Download } from "lucide-react";

import { PremiumSeal } from "@/components/app/PremiumSkin";
import { Button } from "@/components/ui/button";
import { useAuth } from "@/lib/auth";
import { MeetingCostView } from "@/components/app/calendar/MeetingCostView";
import { costCsv, costRange, fetchCostReport } from "@/lib/meeting-record";
import { isPremiumSkin } from "@/lib/premium-skin-pure";
import { surfaceFromSession } from "@/lib/plan-surface";
import { useMeetingRecord } from "@/lib/use-pro-calendar";

/**
 * C5 Meeting cost (his 17 Dec 2026 01:33 and 02:34 words): the meetings of the WHOLE company: hours, cost, repeating meetings, a table by department, Export CSV.
 * ONLY Business Premium and Business Max, and only for an owner or admin of the company (the server refuses everyone else: calrec_glue + SQL E249).
 * Hours are person-hours (a one hour meeting of four people = four hours). A person with no saved rate adds hours but no money: nothing is estimated.
 */
export const Route = createFileRoute("/app/analytics/meeting-cost")({
  head: () => ({
    meta: [
      { title: "Analytics · Meeting cost — ANEXOMAIL Workspace" },
      { name: "description", content: "What the company's meetings cost: hours, money, repeating meetings and every department." },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: MeetingCostPage,
});

type Which = "month" | "quarter";

function MeetingCostPage() {
  const allowed = useMeetingRecord();
  const { session, organisation } = useAuth();
  const { billed } = surfaceFromSession(session?.user, organisation?.slug);
  const [which, setWhich] = useState<Which>("month");
  const q = useQuery({
    queryKey: ["calendar", "cost", which],
    queryFn: () => {
      const { from, to } = costRange(which);
      return fetchCostReport(from, to);
    },
    enabled: allowed,
    retry: false,
    staleTime: 60_000,
  });
  // the typed address on another package: the one plain line of every page outside a plan (PlanSurfaceGate also covers it)
  if (!allowed) return <p className="px-6 py-8 text-[15px] font-semibold">This page is not part of your plan</p>;

  const exportCsv = () => {
    if (!q.data) return;
    const blob = new Blob([costCsv(q.data)], { type: "text/csv;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `meeting-cost-${which === "month" ? "this-month" : "last-3-months"}.csv`;
    a.click();
    setTimeout(() => URL.revokeObjectURL(url), 2000);
  };

  return (
    <div className="min-h-0 flex-1 overflow-y-auto">
      <div className="mx-auto w-full max-w-3xl px-ax-4 py-8 md:px-8">
        <div className="flex items-center gap-3">
          {isPremiumSkin(billed) ? <PremiumSeal className="h-10 w-10 text-primary" /> : <CalendarClock className="h-6 w-6 text-primary" aria-hidden="true" />}
          <div>
            <h2 className="ax-heading">Meeting cost</h2>
            <p className="ax-caption text-muted-foreground">The whole company. Hours are person-hours.</p>
          </div>
        </div>
        <div className="mt-ax-4 flex flex-wrap gap-2" role="group" aria-label="Range">
          {(["month", "quarter"] as const).map((w) => (
            <Button key={w} size="sm" variant={which === w ? "default" : "outline"} className="min-h-10" aria-pressed={which === w} onClick={() => setWhich(w)}>
              {w === "month" ? "This month" : "Last 3 months"}
            </Button>
          ))}
          <Button size="sm" variant="outline" className="ml-auto min-h-10" onClick={exportCsv} disabled={!q.data}>
            <Download className="h-4 w-4" aria-hidden="true" /> Export CSV
          </Button>
        </div>
        {q.isPending ? <p className="ax-caption mt-ax-4 text-muted-foreground">Loading…</p> : null}
        {q.error ? (
          <p className="ax-caption mt-ax-4 text-muted-foreground">
            {(q.error as { message?: string }).message || "The report could not be loaded."}{" "}
            <button type="button" className="min-h-10 underline underline-offset-4" onClick={() => void q.refetch()}>
              Try again
            </button>
          </p>
        ) : null}
        {q.data ? <MeetingCostView r={q.data} /> : null}
      </div>
    </div>
  );
}
