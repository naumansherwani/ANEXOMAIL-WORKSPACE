import type { BillingCycle } from "@/lib/plans";

type Props = {
  value: BillingCycle;
  onChange: (v: BillingCycle) => void;
  /** Small line rendered inside the pill next to "Yearly". */
  yearlyNote?: string;
  className?: string;
};

/**
 * Monthly / Yearly pill. Single control, no default blue card — the active
 * segment is a quiet raised chip, exactly like the reference.
 */
export function BillingToggle({ value, onChange, yearlyNote = "2 months free", className }: Props) {
  return (
    <div
      role="group"
      aria-label="Billing period"
      className={`inline-flex items-center gap-1 rounded-full border border-border bg-secondary/40 p-1 ${className ?? ""}`}
    >
      <button
        type="button"
        aria-pressed={value === "monthly"}
        onClick={() => onChange("monthly")}
        className={`ax-press rounded-full px-4 py-2 text-[13px] font-semibold transition-colors ${
          value === "monthly"
            ? "border border-border bg-card text-foreground"
            : "border border-transparent text-muted-foreground hover:text-foreground"
        }`}
      >
        Monthly
      </button>
      <button
        type="button"
        aria-pressed={value === "yearly"}
        onClick={() => onChange("yearly")}
        className={`ax-press flex items-center gap-2 rounded-full px-4 py-2 text-[13px] font-semibold transition-colors ${
          value === "yearly"
            ? "border border-border bg-card text-foreground"
            : "border border-transparent text-muted-foreground hover:text-foreground"
        }`}
      >
        Yearly
        <span className="text-[12px] font-semibold text-primary">{yearlyNote}</span>
      </button>
    </div>
  );
}

/**
 * The same button for one plan of the price book (his 1 Jan 2027 01:23 picture): Monthly and Yearly, or the three rhythms of Business Max.
 * What a longer rhythm saves is worked out of the two prices themselves, never typed.
 */
export function CycleToggle({ cycles, value, onChange, words }: { cycles: { cycle: string; pence: number }[]; value: string; onChange: (c: string) => void; words: Record<string, string> }) {
  return (
    <div role="group" aria-label="How often you pay" className="inline-flex max-w-full flex-wrap items-center justify-center gap-0.5 rounded-[24px] border border-border bg-secondary/40 p-[3px]">
      {cycles.map((c) => (
        <button
          key={c.cycle}
          type="button"
          aria-pressed={value === c.cycle}
          onClick={() => onChange(c.cycle)}
          className={`ax-press flex min-h-11 items-center gap-1.5 rounded-full border px-3 text-[12px] font-semibold lg:min-h-8 transition-colors ${
            value === c.cycle ? "border-border bg-card text-foreground" : "border-transparent text-muted-foreground hover:text-foreground"
          }`}
        >
          {words[c.cycle] ?? c.cycle}
          {c.cycle === "yearly" && savedPence(cycles, c.cycle) > 0 && <span className="text-[11px] font-semibold text-primary">Save with yearly</span>}
        </button>
      ))}
    </div>
  );
}
const MONTHS: Record<string, number> = { monthly: 1, quarterly: 3, six_monthly: 6, yearly: 12 };
/** Pence saved against paying the same months one by one; 0 when nothing is saved or it is not known. */
export function savedPence(cycles: { cycle: string; pence: number }[], cycle: string): number {
  const month = cycles.find((c) => c.cycle === "monthly")?.pence, now = cycles.find((c) => c.cycle === cycle)?.pence, n = MONTHS[cycle];
  return month && now && n ? Math.max(0, month * n - now) : 0;
}
