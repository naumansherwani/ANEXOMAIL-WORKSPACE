import type { ReactNode } from "react";
import { BrandMark } from "@/components/site/BrandMark";
import { useLocale } from "@/lib/i18n";
import { SETUP_BODY, SETUP_HEADING, SETUP_STEPS, type StepState } from "@/lib/plan-setup";

/**
 * PlanSetup: the cinematic "Setting up your plan" scene of the checkout page (G4, his word OPTION C, 21 Dec 2026).
 * The same light language as the sign-in splash and the original WorkspaceLoader (vignette, grain, key light),
 * the ANEXOMAIL A turning inside a ring, his words, three steps. The ring turns green when the plan is on.
 * One build for phone, tablet and computer; only the layout flexes. Calm and reduced motion stop every animation.
 */
export function PlanSetup({ steps, children }: { steps: [StepState, StepState, StepState]; children?: ReactNode }) {
  const { t } = useLocale();
  const done = steps[1] === "ok";
  return (
    <main
      role="status"
      aria-live="polite"
      data-testid="plan-setup"
      className="ax-setup-stage relative flex min-h-screen flex-col items-center justify-center overflow-hidden bg-background px-4 py-10"
    >
      <div className="ax-splash-vignette pointer-events-none fixed inset-0" />
      <div className="ax-splash-grain pointer-events-none fixed inset-0" />
      <div className="pointer-events-none fixed inset-0 flex items-center justify-center">
        <div className="ax-splash-keylight h-[26rem] w-[26rem] max-w-full rounded-full blur-[120px]" />
      </div>
      <div className="relative z-10 flex w-full max-w-md flex-col items-center">
        <div className={`ax-setup-orbit${done ? " is-done" : ""}`} aria-hidden="true">
          <span className="ax-setup-ring" />
          <span className="ax-setup-ring ax-setup-ring-inner" />
          <span className="ax-setup-arc" />
          <BrandMark compact home={false} className="ax-setup-mark justify-center [&_svg]:size-24" />
        </div>
        <h1 className="ax-setup-heading mt-7 text-center text-foreground">{t(SETUP_HEADING)}</h1>
        <p className="mt-2 max-w-[44ch] text-center text-[15px] leading-relaxed text-muted-foreground">{t(SETUP_BODY)}</p>
        <ol className="mt-6 grid w-full gap-2.5">
          {SETUP_STEPS.map((label, i) => (
            <li key={label} data-state={steps[i]} className="ax-setup-step">
              <span className="ax-setup-dot" aria-hidden="true" />
              <span>{t(label)}</span>
              {steps[i] === "ok" ? <span className="sr-only">{t("done")}</span> : null}
              {steps[i] === "now" ? <span className="sr-only">{t("in progress")}</span> : null}
            </li>
          ))}
        </ol>
        {children}
      </div>
    </main>
  );
}
