import { money, type CostReport } from "@/lib/meeting-record";

/** C5 Meeting cost: the numbers of one report (whole company). Pure view; the page asks the server (calendar.cost.report, Premium and Max only). */
export function MeetingCostView({ r }: { r: CostReport }) {
  const stats: Array<[string, string]> = [
    ["Meetings", String(r.meetings)],
    ["Hours in meetings", r.hours.toLocaleString(undefined, { maximumFractionDigits: 1 })],
    ["Cost", money(r.cost, r.currency)],
  ];
  return (
    <>
      <div className="mt-ax-4 grid grid-cols-1 gap-3 sm:grid-cols-3">
        {stats.map(([k, v]) => (
          <div key={k} className="rounded-xl border border-border bg-card/60 p-ax-4">
            <p className="ax-caption text-muted-foreground">{k}</p>
            <p className="mt-1 text-2xl font-semibold tabular-nums">{v}</p>
          </div>
        ))}
      </div>
      <p className="ax-caption mt-ax-3 text-muted-foreground" data-testid="recurring-line">
        Repeating meetings: {r.recurring_series} {r.recurring_series === 1 ? "series" : "series"}, {r.recurring_meetings} meetings,{" "}
        {r.recurring_hours.toLocaleString(undefined, { maximumFractionDigits: 1 })} hours, {money(r.recurring_cost, r.currency)}.
      </p>
      {r.unpriced_hours > 0 ? (
        <p className="ax-caption mt-1 text-muted-foreground">
          {r.unpriced_hours.toLocaleString(undefined, { maximumFractionDigits: 1 })} hours have no saved rate, so no money is added for them.
        </p>
      ) : null}
      {r.truncated ? <p className="ax-caption mt-1 text-muted-foreground">Only the first 5,000 meetings of this range are counted. Choose a shorter range for all of them.</p> : null}
      <div className="mt-ax-4 overflow-x-auto rounded-xl border border-border">
        <table className="w-full min-w-[420px] text-left text-[13px]">
          <thead className="bg-muted/40 text-muted-foreground">
            <tr>
              <th className="px-3 py-2 font-medium">Department</th>
              <th className="px-3 py-2 text-right font-medium">Hours</th>
              <th className="px-3 py-2 text-right font-medium">Cost</th>
            </tr>
          </thead>
          <tbody>
            {r.departments.length === 0 ? (
              <tr>
                <td className="px-3 py-3 text-muted-foreground" colSpan={3}>
                  No meetings in this range.
                </td>
              </tr>
            ) : (
              r.departments.map((d) => (
                <tr key={d.name} className="border-t border-border">
                  <td className="px-3 py-2">{d.name}</td>
                  <td className="px-3 py-2 text-right tabular-nums">{d.hours.toLocaleString(undefined, { maximumFractionDigits: 1 })}</td>
                  <td className="px-3 py-2 text-right tabular-nums">{money(d.cost, r.currency)}</td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </>
  );
}
