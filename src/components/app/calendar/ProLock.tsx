import { Link } from "@tanstack/react-router";
import { Lock } from "lucide-react";

import { Popover, PopoverContent, PopoverTrigger } from "@/components/ui/popover";
import { CAL_PRO_PREVIEW, type CalLockKey } from "@/lib/calendar-plan-pure";
import { cn } from "@/lib/utils";

/**
 * A Pro calendar tool as Basic sees it (his 16 Dec 2026 07:29 word: Pro, visible lock on Basic).
 * The button stays in its place with a small lock; a click shows ONE crisp line of what the tool changes
 * in a meeting, never a boring upgrade pop-up. The server refuses the tool for Basic as well (cal_core.rs).
 */
function PreviewBody({ k }: { k: CalLockKey }) {
  const p = CAL_PRO_PREVIEW[k];
  return (
    <div data-testid={`cal-pro-preview-${k}`}>
      <p className="ax-eyebrow flex items-center gap-1.5">
        <Lock className="size-3" aria-hidden /> {p.title} · Pro
      </p>
      <p className="ax-body mt-1.5 text-foreground">{p.line}</p>
      <Link
        to="/app/billing"
        className="ax-caption mt-2 inline-block font-semibold text-primary underline-offset-4 hover:underline"
      >
        See the Pro plan
      </Link>
    </div>
  );
}

/** Toolbar button form (Avail., Load). `className` is the look of the real button it stands in for. */
export function ProLockButton({ k, label, className }: { k: CalLockKey; label?: string; className?: string }) {
  const p = CAL_PRO_PREVIEW[k];
  return (
    <Popover>
      <PopoverTrigger asChild>
        <button
          type="button"
          aria-label={`${p.title} (Pro)`}
          data-testid={`cal-pro-lock-${k}`}
          className={cn("inline-flex items-center justify-center gap-1", className)}
        >
          <Lock className="size-3 shrink-0 opacity-70" aria-hidden />
          {label ?? p.label}
        </button>
      </PopoverTrigger>
      <PopoverContent align="end" className="w-72 max-w-[calc(100vw-2rem)]">
        <PreviewBody k={k} />
      </PopoverContent>
    </Popover>
  );
}

/** Section form inside a meeting (Files, Aim): the heading with its lock, the line opens on a click. */
export function ProLockSection({ k, className }: { k: CalLockKey; className?: string }) {
  const p = CAL_PRO_PREVIEW[k];
  return (
    <section className={cn("mt-ax-6", className)} aria-label={`${p.title} (Pro)`}>
      <Popover>
        <PopoverTrigger asChild>
          <button
            type="button"
            data-testid={`cal-pro-lock-${k}`}
            className="ax-press ax-tap inline-flex min-h-11 items-center gap-2 rounded-lg border border-dashed border-border px-3 text-left text-muted-foreground"
          >
            <Lock className="size-3.5 shrink-0" aria-hidden />
            <span className="ax-eyebrow">{p.title}</span>
            <span className="rounded-full border border-border px-2 py-0.5 text-[10px] font-semibold">Pro</span>
          </button>
        </PopoverTrigger>
        <PopoverContent align="start" className="w-72 max-w-[calc(100vw-2rem)]">
          <PreviewBody k={k} />
        </PopoverContent>
      </Popover>
    </section>
  );
}
