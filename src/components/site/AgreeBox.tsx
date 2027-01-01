/** The box he ticks himself (his 1 Jan 2027 03:15 word: "I AGREE WITH PRIVACY POLICIES TERMS AND CONDITIONS"). It is never ticked for him; both texts open in a tab of their own, so nothing he wrote is lost. */
const A = "font-semibold text-foreground underline underline-offset-4";

export function AgreeBox({ id, checked, onChange }: { id: string; checked: boolean; onChange: (on: boolean) => void }) {
  return (
    <div className="flex items-start gap-3 rounded-lg border border-border p-3" data-testid="agree-box">
      <label htmlFor={id} className="-m-2 grid min-h-11 min-w-11 shrink-0 cursor-pointer place-items-center">
        <input id={id} type="checkbox" required checked={checked} onChange={(e) => onChange(e.target.checked)} aria-describedby={`${id}-words`} className="size-5 cursor-pointer accent-[#2563eb]" />
        <span className="sr-only">I agree</span>
      </label>
      <p id={`${id}-words`} className="min-w-0 text-[13px] leading-relaxed text-muted-foreground">
        I have read and I agree to the{" "}
        <a href="/terms" target="_blank" rel="noopener" className={A}>
          Terms of use
        </a>{" "}
        and the{" "}
        <a href="/privacy" target="_blank" rel="noopener" className={A}>
          Privacy &amp; account integrity
        </a>{" "}
        page.
        <span className="mt-1.5 block">
          For further guidance, please visit our page{" "}
          <a href="/privacy" target="_blank" rel="noopener" className={A} data-testid="guidance">
            Privacy &amp; account integrity
          </a>
          .
        </span>
      </p>
    </div>
  );
}
export const PLEASE_AGREE = "Please read the terms and the privacy page and tick the box.";
