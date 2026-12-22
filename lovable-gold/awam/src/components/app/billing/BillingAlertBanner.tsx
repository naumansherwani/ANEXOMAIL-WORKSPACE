/**
 * The in-app billing reminder (his 22 Dec 2026 words: 04:24 "APP MEIN alert", 04:49 "5 DIN PEHLE AYE GA PHIR 3, PHIR 2 PHIR 1 PHIR
 * 3 GRACE DAYS KA PEHLA DIN COLOUR AYE GA PURPLE, 2ND DAY PE YELLOW ... 3RD DAY AYE GA RED").
 * Shown on every workspace page, not only on Billing, when the signed answer billing.rhythm says a reminder is due:
 * 5, 3, 2, 1 days before; grace day 1 purple, day 2 yellow, day 3 red; frozen red (cannot be closed). One click opens Billing. It can be closed for
 * this browser session; the next reminder level shows again. Mail reminders come only after the Hub mailbox exists.
 * Every word comes from billing-rhythm.ts alertText; a failed check of the answer shows nothing (never a guessed date).
 */
import { Link, useRouterState } from "@tanstack/react-router";
import { AlertTriangle, X } from "lucide-react";
import { useEffect, useState } from "react";

import { TONE_CLASS, alertText, alertTone, useBillingRhythm } from "@/lib/billing-rhythm";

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
  const text = alertText(level, q.data?.ok ? q.data.freeze_at : null);
  const tone = alertTone(level) ?? "amber";
  const closable = level !== "grace_3" && level !== "stopped";
  // the Billing page shows the same line itself; the last grace day and a frozen workspace can not be closed
  if (!text || (closable && closed === level) || pathname.startsWith("/app/billing")) return null;
  return (
    <div
      role="status"
      data-testid="billing-alert-banner"
      data-ax-freeze-ok=""
      data-tone={tone}
      className={`fixed inset-x-3 bottom-[4.75rem] z-40 mx-auto flex max-w-xl items-start gap-2 rounded-xl border bg-card/95 px-3 py-2.5 text-[12px] leading-snug shadow-elev-1 backdrop-blur md:bottom-4 ${TONE_CLASS[tone]}`}
    >
      <AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden="true" />
      <p className="flex-1">
        {text}{" "}
        <Link to="/app/billing" className="font-semibold text-foreground underline underline-offset-2">
          {level === "stopped" || level.startsWith("grace") ? "Pay now" : "Open Billing"}
        </Link>
      </p>
      {closable && (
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
      )}
    </div>
  );
}
