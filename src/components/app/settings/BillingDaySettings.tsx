import { CalendarClock } from "lucide-react";

import { Toggle } from "@/components/app/premium/PremiumBits";
import { useDayCounter } from "@/lib/billing-rhythm";

/**
 * Settings > Appearance > Billing day counter (his 22 Dec 2026 03:46 word, R6): every package. ON by default; OFF hides
 * "Day N of M · K days left" on the Billing page. Device only, instant. The dates themselves (paid until) always stay.
 */
export function BillingDaySettings() {
  const [on, set] = useDayCounter();
  return (
    <section id="billing-days" aria-labelledby="ax-billing-days-h" className="mt-ax-6" data-testid="billing-day-settings">
      <p className="ax-eyebrow inline-flex items-center gap-1.5">
        <CalendarClock className="size-3.5" aria-hidden="true" /> Billing
      </p>
      <h2 id="ax-billing-days-h" className="ax-h2 mt-1 text-foreground">
        Billing day counter
      </h2>
      <div className="mt-ax-4 grid gap-ax-2">
        <Toggle
          label="Count the days of my billing period"
          hint="Shows Day 1, Day 2, Day 3 and the days left on the Billing page. Your month starts on the day you bought, so a 31-day month counts 31 days and a 30-day month counts 30."
          checked={on}
          onChange={set}
        />
      </div>
    </section>
  );
}
