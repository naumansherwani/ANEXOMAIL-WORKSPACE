import type { ReactNode } from "react";

import { MaxSwitch, useMaxSkin } from "@/components/app/settings/MaxSwitch";

/** Phase 29 — shared premium-experience primitives. Presentation only. */

export function Toggle({
  label,
  hint,
  checked,
  onChange,
  disabled,
  disabledNote,
}: {
  label: string;
  hint: string;
  checked: boolean;
  onChange: (next: boolean) => void;
  disabled?: boolean;
  disabledNote?: string;
}) {
  // O-87: on Business Max this shared switch is the ONE Max switch (demo v4); every other package keeps it as before.
  const maxLook = useMaxSkin();
  return (
    <div className="flex items-start gap-3 rounded-xl border border-border bg-card px-3 py-3">
      <span className="min-w-0 flex-1">
        <span className="block text-sm font-semibold text-foreground">{label}</span>
        <span className="mt-0.5 block text-[12px] leading-relaxed text-muted-foreground">
          {disabled && disabledNote ? disabledNote : hint}
        </span>
      </span>
      {maxLook ? (
        <MaxSwitch on={checked} onChange={onChange} label={label} disabled={disabled} />
      ) : (
      <button
        type="button"
        role="switch"
        aria-checked={checked}
        aria-label={label}
        disabled={disabled}
        onClick={() => onChange(!checked)}
        className={
          "ax-press ax-tap mt-0.5 inline-flex h-6 w-11 shrink-0 items-center rounded-full border transition-colors " +
          (checked ? "border-ring/60 bg-secondary" : "border-border bg-background") +
          (disabled ? " opacity-50" : "")
        }
      >
        <span
          aria-hidden="true"
          className={
            "mx-0.5 block size-4 rounded-full transition-transform " +
            (checked ? "translate-x-5 bg-success" : "translate-x-0 bg-steel")
          }
        />
      </button>
      )}
    </div>
  );
}

const VERDICT: Record<string, string> = {
  green: "border-success/40 bg-success/10 text-success",
  watch: "border-warning/40 bg-warning/10 text-warning",
  fail: "border-danger/40 bg-danger/10 text-danger",
};

export function Verdict({
  verdict,
  children,
}: {
  verdict: "green" | "watch" | "fail";
  children: ReactNode;
}) {
  return (
    <span
      className={"rounded-md border px-1.5 py-0.5 text-[11px] font-semibold " + VERDICT[verdict]}
    >
      {children}
    </span>
  );
}

/**
 * Segmented choice — three states, one row, no dropdown. Applies on tap so the
 * user feels the change while their finger is still on the control.
 */
export function Segmented<T extends string>({
  label,
  hint,
  value,
  options,
  onChange,
}: {
  label: string;
  hint: string;
  value: T;
  options: { value: T; label: string }[];
  onChange: (next: T) => void;
}) {
  return (
    <div className="rounded-xl border border-border bg-card px-3 py-3">
      <span className="block text-sm font-semibold text-foreground">{label}</span>
      <span className="mt-0.5 block text-[12px] leading-relaxed text-muted-foreground">{hint}</span>
      <div
        role="group"
        aria-label={label}
        className="mt-2 inline-flex rounded-lg border border-border p-0.5"
      >
        {options.map((o) => {
          const active = o.value === value;
          return (
            <button
              key={o.value}
              type="button"
              aria-pressed={active}
              onClick={() => onChange(o.value)}
              className={
                "ax-press ax-tap rounded-md px-3 py-1 text-[12px] font-semibold transition-colors " +
                (active
                  ? "bg-foreground text-background"
                  : "text-muted-foreground hover:text-foreground")
              }
            >
              {o.label}
            </button>
          );
        })}
      </div>
    </div>
  );
}
