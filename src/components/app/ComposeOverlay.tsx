import { Minus, X } from "lucide-react";
import { useState } from "react";

import { cn } from "@/lib/utils";
import { useAuth } from "@/lib/auth";
import { isMaxPlan, surfaceFromSession } from "@/lib/plan-surface";
import { MaxComposeWindow } from "@/components/app/mail/max/MaxComposeWindow";

import { ComposeStudio } from "@/components/app/compose/ComposeStudio";

/**
 * Compose overlay — locked behaviour: a new email never takes over the
 * surface. It floats bottom-right so the panel behind it keeps its context.
 * (Replies inside a thread stay inline; that lives in the thread view.)
 *
 * Sending is the backend's job: POST /api/mail/send. Until that route exists
 * the failure is shown honestly — the draft is never silently dropped.
 */
export function ComposeOverlay({
  onClose,
  onSent,
  initialTo = "",
  initialSubject = "",
  initialBody = "",
  initialIdentity = "",
  initialDraftId,
  threadId,
}: {
  onClose: () => void;
  /** Called once the mail was accepted for sending (before the overlay closes). */
  onSent?: () => void;
  initialTo?: string;
  initialSubject?: string;
  initialBody?: string;
  initialIdentity?: string;
  /** Reopen a saved draft from the Drafts folder. */
  initialDraftId?: string;
  /** The conversation this text answers, so a reply stays in it. */
  threadId?: string;
}) {
  const [minimised, setMinimised] = useState(false);
  // HIS WORD 23 Dec 2026 02:06: the shimmer send. Once the mail is accepted a light runs across the card, then it flies out.
  const [sent, setSent] = useState(false);
  const { session, organisation } = useAuth();
  // HIS WORD 23 Dec 2026 01:55 / 01:57: Business Max opens compose as its own window (drag, resize, minimise, maximise),
  // founder-inspired, every Max compose feature inside. Every other package keeps this overlay exactly as it was.
  if (isMaxPlan(surfaceFromSession(session?.user, organisation?.slug).billed)) {
    return (
      <MaxComposeWindow title="New email" onClose={onClose} sent={sent}>
        <ComposeStudio
          variant="overlay"
          look="max"
          onDiscard={onClose}
          initialTo={initialTo}
          initialSubject={initialSubject}
          initialBody={initialBody}
          initialIdentity={initialIdentity}
          {...(initialDraftId ? { initialDraftId } : {})}
          {...(threadId ? { threadId } : {})}
          onSent={() => {
            onSent?.();
            setSent(true);
            const still = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
            window.setTimeout(onClose, still ? 0 : 950);
          }}
        />
      </MaxComposeWindow>
    );
  }

  return (
    <aside
      aria-label="New email"
      data-ax-compose="overlay"
      data-ax-min={minimised ? "1" : "0"}
      className={cn(
        // his 23 Dec 01:46 word: the text of the page behind showed through the compose window on every package
        // (bg-card is see-through glass in the package looks). bg-popover is a solid colour in every look.
        "ax-in fixed z-50 flex flex-col overflow-y-auto border-border bg-popover shadow-2xl",
        // Phone (Rule 19): poori screen (dvh + safe-area), keyboard khule to bhi Send nazar aaye. Minimise = nav ke upar patti.
        "inset-x-0 w-full pb-[env(safe-area-inset-bottom,0px)] sm:inset-x-auto sm:bottom-6 sm:right-4 sm:w-[min(34rem,calc(100vw-2rem))] sm:rounded-2xl sm:border sm:pb-0",
        minimised
          ? "bottom-[calc(3.5rem+env(safe-area-inset-bottom,0px))] rounded-t-2xl border-t"
          : "top-0 h-dvh rounded-none pt-[env(safe-area-inset-top,0px)] sm:top-auto sm:h-auto sm:max-h-[min(85vh,calc(100dvh-3rem))] sm:pt-0",
      )}
    >
      <header className="flex items-center gap-ax-2 border-b border-border px-ax-4 py-ax-3">
        <h2 className="ax-label text-foreground">New email</h2>
        <div className="ml-auto flex items-center gap-1">
          <button
            type="button"
            aria-label={minimised ? "Expand compose" : "Minimise compose"}
            onClick={() => setMinimised((v) => !v)}
            className="ax-press ax-tap rounded-lg p-1.5 text-steel hover:bg-secondary"
          >
            <Minus className="size-4" />
          </button>
          <button
            type="button"
            aria-label="Close compose"
            onClick={onClose}
            className="ax-press ax-tap rounded-lg p-1.5 text-steel hover:bg-secondary"
          >
            <X className="size-4" />
          </button>
        </div>
      </header>

      {!minimised && (
        <ComposeStudio
          variant="overlay"
          initialTo={initialTo}
          initialSubject={initialSubject}
          initialBody={initialBody}
          initialIdentity={initialIdentity}
          {...(initialDraftId ? { initialDraftId } : {})}
          {...(threadId ? { threadId } : {})}
          onSent={() => {
            onSent?.();
            onClose();
          }}
        />
      )}
    </aside>
  );
}
