import { Ban } from "lucide-react";
import type { ReactNode } from "react";

import { COMING_SOON, PARKED_WORDS, type ParkedProduct } from "@/lib/coming-soon-pure";

/**
 * Coming soon pieces for the two parked products (his 21 Dec 2026 22:42 word: Managed Move-In and ANEXOChat say
 * Coming soon everywhere and the cursor shows the block sign). Nothing here is clickable: no link, no checkout,
 * no form. The original code of each page stays as it is.
 */

export function ComingSoonChip({ className = "" }: { className?: string }) {
  return (
    <span
      data-coming-soon
      className={`ml-2 inline-flex items-center rounded-full border border-border px-2 py-0.5 align-middle text-[10px] font-semibold tracking-normal normal-case text-muted-foreground ${className}`}
    >
      {COMING_SOON}
    </span>
  );
}

/** A button-shaped block in place of a working button: blocked cursor, no action, says Coming soon. */
export function ComingSoonButton({ label, className = "" }: { label: ReactNode; className?: string }) {
  return (
    <span
      role="button"
      aria-disabled="true"
      tabIndex={-1}
      title={COMING_SOON}
      data-coming-soon
      className={`inline-flex min-h-11 cursor-not-allowed select-none items-center justify-center gap-2 rounded-lg border border-border px-6 py-3 text-sm font-semibold text-muted-foreground/70 ${className}`}
    >
      <Ban aria-hidden className="size-4 shrink-0" />
      <span>{label}</span>
      <ComingSoonChip className="ml-0" />
    </span>
  );
}

/** A plain text link turned off: same words, blocked cursor, Coming soon chip. */
export function ComingSoonText({ label, className = "" }: { label: ReactNode; className?: string }) {
  return (
    <span
      aria-disabled="true"
      title={COMING_SOON}
      data-coming-soon
      className={`cursor-not-allowed select-none text-muted-foreground/60 ${className}`}
    >
      {label}
    </span>
  );
}

/** The banner at the top of a parked page. */
export function ComingSoonBanner({ product, className = "" }: { product: ParkedProduct; className?: string }) {
  const w = PARKED_WORDS[product];
  return (
    <div
      role="status"
      data-coming-soon
      title={COMING_SOON}
      className={`cursor-not-allowed rounded-2xl border border-border bg-card/70 px-5 py-4 ${className}`}
    >
      <p className="flex items-center gap-2 text-sm font-semibold text-foreground">
        <Ban aria-hidden className="size-4 shrink-0 text-muted-foreground" />
        {w.title}
      </p>
      <p className="mt-1.5 text-[13px] leading-relaxed text-muted-foreground">{w.body}</p>
    </div>
  );
}
