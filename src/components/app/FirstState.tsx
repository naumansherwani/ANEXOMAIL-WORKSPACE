/** What an empty list says: what will stand here, how to start, and at most two ways to do it. It draws no sample row, ever. */
export type Cta = { label: string; action: () => void };
export function FirstState({ title, hint, primaryCta, secondaryCta }: { title: string; hint: string; primaryCta?: Cta; secondaryCta?: Cta }) {
  return (
    <div data-empty-state="" className="flex flex-col items-center gap-2 px-4 py-8 text-center">
      <p className="text-[15px] font-bold text-foreground">{title}</p>
      <p className="ax-caption max-w-[52ch] text-muted-foreground">{hint}</p>
      {primaryCta || secondaryCta ? (
        <div className="mt-2 flex flex-wrap justify-center gap-2">
          {primaryCta ? <button type="button" onClick={primaryCta.action} className="ax-press ax-tap inline-flex min-h-11 items-center rounded-[10px] bg-primary px-4 text-[13px] font-semibold text-primary-foreground">{primaryCta.label}</button> : null}
          {secondaryCta ? <button type="button" onClick={secondaryCta.action} className="ax-press ax-tap inline-flex min-h-11 items-center rounded-[10px] border border-border px-4 text-[13px] font-semibold text-foreground">{secondaryCta.label}</button> : null}
        </div>
      ) : null}
    </div>
  );
}
