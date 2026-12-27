import { useEffect, useRef, useState } from "react";
import { WorkspaceLoader } from "@/components/app/WorkspaceLoader";

type Props = {
  open: boolean;
  /** false = the next surface is not ready yet (sign-in still working): keep holding, never exit early. Default true. */
  ready?: boolean;
  onDone?: () => void;
};

/**
 * The sign-in "move-in" moment: shown after every successful authentication before routing the user into the workspace.
 */
export function CinematicSplash({ open, ready = true, onDone }: Props) {
  const [phase, setPhase] = useState<"closed" | "enter" | "hold" | "exit">("closed");
  const startedAt = useRef(0);

  useEffect(() => {
    if (!open) {
      setPhase("closed");
      return;
    }
    startedAt.current = Date.now();
    setPhase("enter");
    const hold = setTimeout(() => setPhase((p) => (p === "enter" ? "hold" : p)), 700);
    return () => clearTimeout(hold);
  }, [open]);

  // Exit only after the minimum show time AND when the destination is ready — so a slow sign-in holds the splash
  // instead of flashing away and leaving a blank gap.
  useEffect(() => {
    if (!open || !ready || phase === "closed" || phase === "exit") return;
    const wait = Math.max(0, 2200 - (Date.now() - startedAt.current));
    const exit = setTimeout(() => setPhase("exit"), wait);
    return () => clearTimeout(exit);
  }, [open, ready, phase]);

  // Exit = navigate NOW while the splash is still fully opaque. The route change unmounts the page (and this splash) and the
  // next surface's own loader takes over seamlessly — fading out first revealed the sign-in form for a moment (the
  // "dashboard -> sign-in -> dashboard" flash). Fallback: if navigation somehow did not unmount us, close after 4 s.
  useEffect(() => {
    if (phase !== "exit") return;
    onDone?.();
    const fallback = setTimeout(() => setPhase("closed"), 4000);
    return () => clearTimeout(fallback);
  }, [phase, onDone]);

  if (phase === "closed") return null;

  // His 28 Dec 2026 03:17 word: the old sign-in screen with the big product name is removed; the sign-in moment shows the
  // one loading scene of the whole website. The timing above (hold until ready, then leave) is unchanged.
  return (
    <div className="fixed inset-0 z-[100] overflow-hidden bg-background">
      <WorkspaceLoader />
    </div>
  );
}
