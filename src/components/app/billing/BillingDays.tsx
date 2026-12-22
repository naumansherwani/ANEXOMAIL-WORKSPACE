/**
 * Billing page: your own billing dates, for EVERY package (his 22 Dec 2026 03:46 word, R6, R7, R12).
 *  - The month starts on the day you bought, never a fixed day of the month. Day N of M and the days left are counted
 *    from the real calendar (a 31-day month counts 31, a 30-day month 30).
 *  - "Paid until" is the date your account stays open until (E256: entitlement_state.active_until = paid until).
 *  - Business Max: which period comes next (strict alternation), the alert before the end, and the plan ahead.
 *  - Settings > Appearance > Billing day counter turns the counting off and on (device only).
 * Every number comes from the signed door billing.rhythm, checked by the Rust WASM kernel; a failed check shows nothing.
 */
import { AlertTriangle, CalendarClock, Settings2 } from "lucide-react";
import { Link } from "@tanstack/react-router";

import { alertText, cycleWords, dayLine, monthLine, rhythmById, useBillingRhythm, useDayCounter , alertTone, TONE_CLASS} from "@/lib/billing-rhythm";
import { MaxRhythmCheckout, MaxRhythmSelect, maxRhythmPrice } from "@/components/site/MaxRhythm";
import { firstAllowed, rhythmBlocked, type MaxRhythm } from "@/lib/billing-rhythm";
import { money } from "@/lib/plans";
import { useEffect, useState } from "react";
import { cn } from "@/lib/utils";

const fmt = (iso: string | null | undefined) =>
  iso ? new Date(iso).toLocaleDateString(undefined, { day: "numeric", month: "short", year: "numeric" }) : null;

export function BillingDays() {
  const [on] = useDayCounter();
  const q = useBillingRhythm(true);
  const a = q.data;
  if (!a?.ok || !a.period?.known) return null;
  const p = a.period;
  const alert = alertText(a.alert, a.freeze_at);
  const tone = alertTone(a.alert);
  const day = on ? dayLine(p) : null;
  const month = on ? monthLine(p) : null;
  const next = a.rhythm?.has_periods ? a.rhythm.next_cycle : null;
  const isMax = p.plan === "business_max";

  return (
    <div className="ax-plane mt-3 rounded-2xl p-ax-4" data-testid="billing-days">
      {alert && (
        <p
          role="status"
          className={cn(
            "mb-3 flex items-start gap-2 rounded-xl border px-3 py-2 text-[12px] leading-snug",
            tone ? TONE_CLASS[tone] : "border-amber-500/40 text-amber-400",
          )}
        >
          <AlertTriangle className="mt-0.5 size-3.5 shrink-0" aria-hidden="true" />
          {alert}
        </p>
      )}
      <div className="flex flex-wrap items-center gap-x-5 gap-y-2 text-[12px] text-muted-foreground">
        <span className="inline-flex items-center gap-1.5 font-semibold text-foreground">
          <CalendarClock className="size-3.5" aria-hidden="true" />
          {cycleWords(p.cycle) || "Your billing period"}
        </span>
        {fmt(p.period_start) && fmt(p.period_end) && (
          <span>
            {fmt(p.period_start)} – {fmt(p.period_end)}
          </span>
        )}
        {day && <span className="font-semibold text-foreground" data-testid="billing-day-line">{day}</span>}
        {month && <span>{month}</span>}
        {fmt(p.paid_until) && (
          <span>
            Paid until <span className="font-semibold text-foreground">{fmt(p.paid_until)}</span>
            {p.advance_paid ? " (next period already paid)" : ""}
          </span>
        )}
        {p.renews === false && <span>Does not renew by itself</span>}
      </div>

      {next && (
        <p className="mt-2 text-[12px] text-muted-foreground" data-testid="billing-next-rhythm">
          Your next Business Max period: <span className="font-semibold text-foreground">{rhythmById(next).label}</span>,{" "}
          {money(rhythmById(next).price)}. You can pay it any time before your paid period ends; its months start after it.
        </p>
      )}

      {a.plan_ahead && a.plan_ahead.rows.length > 0 && (
        <div className="mt-3 overflow-x-auto">
          <table className="w-full min-w-[420px] text-left text-[12px]">
            <caption className="pb-1.5 text-left text-[11px] font-semibold tracking-[0.12em] text-muted-foreground uppercase">
              Your next twelve months
            </caption>
            <thead className="text-muted-foreground">
              <tr>
                <th className="py-1 pr-3 font-medium">Period</th>
                <th className="py-1 pr-3 font-medium">From</th>
                <th className="py-1 pr-3 font-medium">To</th>
                <th className="py-1 pr-3 text-right font-medium">Amount</th>
                <th className="py-1 font-medium">State</th>
              </tr>
            </thead>
            <tbody>
              {a.plan_ahead.rows.map((r) => (
                <tr key={r.starts} className="border-t border-border">
                  <td className="py-1.5 pr-3 text-foreground">{rhythmById(r.cycle).label}</td>
                  <td className="py-1.5 pr-3">{fmt(r.starts)}</td>
                  <td className="py-1.5 pr-3">{fmt(r.ends)}</td>
                  <td className="py-1.5 pr-3 text-right text-foreground">{money(r.amount_gbp)}</td>
                  <td className="py-1.5">{r.paid ? "Paid" : "To pay"}</td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="mt-1.5 text-[11px] text-muted-foreground">
            {money(a.plan_ahead.total_gbp)} in all, which is {money(a.plan_ahead.saving_gbp)} less than twelve monthly payments.
          </p>
        </div>
      )}

      {isMax && <PayNextPeriod answer={a} />}

      <Link
        to="/app/settings/appearance"
        hash="billing-days"
        className="mt-3 inline-flex min-h-9 items-center gap-1.5 text-[11px] font-semibold text-muted-foreground hover:text-foreground"
      >
        <Settings2 className="size-3" aria-hidden="true" />
        {on ? "Hide the day counter" : "Show the day counter"} in Settings
      </Link>
    </div>
  );
}

/** Business Max: pay the next 3-month or 6-month period from the Billing page (also while the workspace is paused). */
function PayNextPeriod({ answer }: { answer: NonNullable<ReturnType<typeof useBillingRhythm>["data"]> }) {
  const [rhythm, setRhythm] = useState<MaxRhythm>(firstAllowed(answer));
  useEffect(() => {
    if (rhythmBlocked(answer, rhythm)) setRhythm(firstAllowed(answer));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [answer]);
  const price = maxRhythmPrice(rhythm);
  return (
    <div className="mt-4 max-w-sm rounded-xl border border-border p-3" data-testid="billing-pay-next">
      <p className="text-[12px] font-semibold text-foreground">Pay a Business Max period</p>
      <MaxRhythmSelect value={rhythm} onChange={setRhythm} answer={answer} className="mt-2" />
      <p className="mt-2 text-[12px] text-muted-foreground">
        <span className="font-semibold text-foreground">{price.big}</span> {price.suffix} · {price.note}
      </p>
      <MaxRhythmCheckout rhythm={rhythm} answer={answer} source="billing" className="mt-2" />
    </div>
  );
}
