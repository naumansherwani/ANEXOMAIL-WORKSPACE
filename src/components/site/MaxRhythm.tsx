/**
 * Business Max: the yearly area is ONE dropdown, "Every 3 months" first and "Every 6 months" second (his 22 Dec 2026 03:46 word, R1).
 * The card price and one note line change with the choice; every feature line stays the same. Max monthly is never touched (R2).
 * R12 strict alternation: the choice the server says is blocked wears the block sign, cannot be bought, and says why in plain words.
 * The server is the judge (SQL E256, Rust billing.intent, Polar engine); this screen only shows what the signed answer says.
 */
import { Ban } from "lucide-react";
import { useEffect, useState } from "react";

import { CheckoutButton } from "@/components/site/PlanCheckoutButton";
import { useAuth } from "@/lib/auth";
import { MAX_RHYTHMS, blockedNote, firstAllowed, rhythmBlocked, rhythmById, useBillingRhythm, type MaxRhythm, type RhythmAnswer } from "@/lib/billing-rhythm";
import { money } from "@/lib/plans";
import { cn } from "@/lib/utils";

/** The card's price line for a rhythm (same shape as priceFor). */
export function maxRhythmPrice(id: MaxRhythm) {
  const r = rhythmById(id);
  return { big: money(r.price), suffix: `/ ${r.months} months`, note: r.note };
}

/** One choice per page (there is one Max card). A signed-in buyer never opens on a blocked choice. */
export function useMaxRhythmChoice(): [MaxRhythm, (r: MaxRhythm) => void, RhythmAnswer | undefined] {
  const { status } = useAuth();
  const ans = useBillingRhythm(status === "signed-in");
  const [rhythm, setRhythm] = useState<MaxRhythm>("quarterly");
  useEffect(() => {
    if (ans.data && rhythmBlocked(ans.data, rhythm)) setRhythm(firstAllowed(ans.data));
    // only when the answer arrives
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [ans.data]);
  return [rhythm, setRhythm, ans.data];
}

export function MaxRhythmSelect({
  value,
  onChange,
  answer,
  className,
}: {
  value: MaxRhythm;
  onChange: (r: MaxRhythm) => void;
  answer?: RhythmAnswer | undefined;
  className?: string;
}) {
  return (
    <label className={cn("block", className)} data-ax-max-rhythm>
      <span className="text-[11px] font-semibold tracking-[0.12em] text-muted-foreground uppercase">Billing period</span>
      <select
        value={value}
        onChange={(e) => onChange(e.target.value as MaxRhythm)}
        aria-label="Business Max billing period"
        className="mt-1.5 block min-h-11 w-full rounded-xl border border-border bg-card px-3 text-sm font-semibold text-foreground focus:outline-none focus-visible:ring-2 focus-visible:ring-primary"
      >
        {MAX_RHYTHMS.map((r) => (
          <option key={r.id} value={r.id}>
            {r.label} — {money(r.price)}
            {rhythmBlocked(answer, r.id) ? " (not available now)" : ""}
          </option>
        ))}
      </select>
    </label>
  );
}

export function MaxRhythmCheckout({
  rhythm,
  answer,
  source,
  className,
  label,
  changePlan = false,
}: {
  rhythm: MaxRhythm;
  answer?: RhythmAnswer | undefined;
  source: string;
  className?: string;
  /** Billing page (his 22 Dec 05:36 word): an existing customer sees Upgrade or Downgrade and the change goes through billing.changePlan (a rhythm period stacks, never cuts paid time). */
  label?: string;
  changePlan?: boolean;
}) {
  if (rhythmBlocked(answer, rhythm)) {
    return (
      <div className={className} data-ax-rhythm-blocked={rhythm}>
        <button
          type="button"
          disabled
          aria-disabled="true"
          title={blockedNote(rhythm)}
          className="flex h-auto w-full cursor-not-allowed items-center justify-center gap-2 rounded-xl border border-border py-3 text-sm font-semibold text-muted-foreground/70"
        >
          <Ban className="size-4" aria-hidden="true" />
          Not available now
        </button>
        <p className="mt-1.5 text-center text-[11px] leading-snug text-muted-foreground">{blockedNote(rhythm)}</p>
      </div>
    );
  }
  return (
    <div className={className}>
      {/* His 22 Dec 05:12 word: a visitor goes straight to the Polar checkout like every package. */}
      <CheckoutButton
        productKey={rhythmById(rhythm).productKey}
        source={`${source}:business_max:${rhythm}`}
        {...(label ? { label } : {})}
        {...(changePlan ? { changePlan: true, className: "h-9 rounded-xl py-0 text-[12px]" } : {})}
      />
    </div>
  );
}
