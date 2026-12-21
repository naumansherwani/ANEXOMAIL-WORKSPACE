/**
 * The in-app billing reminder (his 22 Dec 2026 word, line 19 of his paste: "Paid until se 14, 7, 3 aur 1 din pehle APP MEIN alert").
 * Shown on every workspace page, not only on Billing, when the signed answer billing.rhythm says a reminder is due
 * (14, 7, 3, 1 days before the paid-until date of a Business Max period). One click opens Billing. It can be closed for
 * this browser session; the next reminder level shows again. Mail reminders come only after the Hub mailbox exists.
 * Every word comes from billing-rhythm.ts alertText; a failed check of the answer shows nothing (never a guessed date).
 */
import { Link, useRouterState } from "@tanstack/react-router";
import { AlertTriangle, X } from "lucide-react";
import { useEffect, useState } from "react";

import { alertText, useBillingRhythm } from "@/lib/billing-rhythm";

const KEY = "ax.billingalert.closed";

export function BillingAlertBanner() {
  const q = useBillingRhythm(true);
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  const level = q.data?.ok ? (q.data.alert ?? "none") : "none";
  const [closed, setClosed] = useState<string | null>(null);
  useEffect(() => {
    try {
      setClosed(window.sessionStorage.getItem(KEY));
    } catch {
      setClosed(null);
    }
  }, []);
  const text = alertText(level);
  // the Billing page shows the same line itself; a stopped workspace is on the paused page, not here
  if (!text || level === "stopped" || closed === level || pathname.startsWith("/app/billing")) return null;
  return (
    <div
      role="status"
      data-testid="billing-alert-banner"
      className="fixed inset-x-3 bottom-[4.75rem] z-40 mx-auto flex max-w-xl items-start gap-2 rounded-xl border border-amber-500/40 bg-card/95 px-3 py-2.5 text-[12px] leading-snug text-amber-400 shadow-elev-1 backdrop-blur md:bottom-4"
    >
      <AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
      <p className="flex-1">
        {text}{" "}
        <Link to="/app/billing" className="font-semibold text-foreground underline underline-offset-2">
          Open Billing
        </Link>
      </p>
      <button
        type="button"
        aria-label="Close this reminder"
        className="-m-1 inline-flex size-9 items-center justify-center rounded-lg text-muted-foreground hover:text-foreground"
        onClick={() => {
          try {
            window.sessionStorage.setItem(KEY, level);
          } catch {
            /* private window: closes for this page only */
          }
          setClosed(level);
        }}
      >
        <X className="size-4" aria-hidden="true" />
      </button>
    </div>
  );
}
