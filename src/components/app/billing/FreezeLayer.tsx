/**
 * FREEZE MODE (his 22 Dec 2026 04:49 word, every package): an account is NEVER closed for a payment.
 * "account chalta rahay ga login bhi hoga lekin apps freeze mode main jaye gi jis pe bhi click karay ga user popup aye ga
 *  please pay your bill and continue your services ... koi mail nahi open ya kuch bhi nahi hoga cursor block ka nishan
 *  aye ga sirf billing wala open hoga".
 * The server decides (account_state stop_reason "paid_until_passed" after the 3 grace days, frozen at 12:00 UTC of day 3);
 * this layer only follows it: every click outside Billing is caught before it acts, the block cursor shows, and the popup
 * says his line with Pay now (Billing) and Sign out. Nothing is deleted; incoming mail is kept by the server.
 */
import { useNavigate, useRouterState } from "@tanstack/react-router";
import { Ban } from "lucide-react";
import { useEffect, useState } from "react";

import { FREEZE_POPUP } from "@/lib/billing-rhythm";
import { useAuth } from "@/lib/auth";

/** Pure: may this click pass while the workspace is frozen? Billing (link or page), the popup itself and marked controls pass. */
export function freezeAllows(target: Element | null, pathname: string): boolean {
  if (!target) return false;
  if (target.closest("[data-ax-freeze-ok]")) return true;
  const a = target.closest("a[href]");
  if (a && /^\/app\/billing(\/|$|\?|#)/.test(a.getAttribute("href") ?? "")) return true;
  if (/^\/app\/billing(\/|$)/.test(pathname) && target.closest("main")) return true;
  return false;
}

export function FreezeLayer({ frozen }: { frozen: boolean }) {
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  const navigate = useNavigate();
  const { signOut } = useAuth();
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (!frozen) {
      document.documentElement.removeAttribute("data-ax-frozen");
      return;
    }
    document.documentElement.setAttribute("data-ax-frozen", "on");
    const stop = (e: Event) => {
      if (freezeAllows(e.target instanceof Element ? e.target : null, window.location.pathname)) return;
      e.preventDefault();
      e.stopPropagation();
      if (e.type === "click") setOpen(true);
    };
    const key = (e: KeyboardEvent) => {
      if (e.key !== "Enter" && e.key !== " ") return;
      stop(e);
      if (!freezeAllows(e.target instanceof Element ? e.target : null, window.location.pathname)) setOpen(true);
    };
    document.addEventListener("click", stop, true);
    document.addEventListener("pointerdown", stop, true);
    document.addEventListener("keydown", key, true);
    return () => {
      document.removeEventListener("click", stop, true);
      document.removeEventListener("pointerdown", stop, true);
      document.removeEventListener("keydown", key, true);
      document.documentElement.removeAttribute("data-ax-frozen");
    };
  }, [frozen]);

  if (!frozen) return null;
  const onBilling = /^\/app\/billing(\/|$)/.test(pathname);
  return (
    <>
      <style>{`html[data-ax-frozen] body, html[data-ax-frozen] body * { cursor: not-allowed; }
html[data-ax-frozen] [data-ax-freeze-ok], html[data-ax-frozen] [data-ax-freeze-ok] *, html[data-ax-frozen] a[href^="/app/billing"], html[data-ax-frozen] a[href^="/app/billing"] * { cursor: pointer; }
${onBilling ? 'html[data-ax-frozen] main, html[data-ax-frozen] main * { cursor: auto; } html[data-ax-frozen] main button, html[data-ax-frozen] main a { cursor: pointer; }' : ""}`}</style>
      {open && (
        <div
          data-ax-freeze-ok=""
          role="dialog"
          aria-modal="true"
          aria-labelledby="ax-freeze-title"
          data-testid="freeze-popup"
          className="fixed inset-0 z-[60] flex items-center justify-center bg-black/60 px-4"
          onClick={() => setOpen(false)}
        >
          <div className="w-full max-w-sm rounded-2xl border border-red-500/50 bg-card p-5 shadow-elev-2" onClick={(e) => e.stopPropagation()}>
            <div className="flex items-center gap-2 text-red-400">
              <Ban className="size-5" aria-hidden="true" />
              <h2 id="ax-freeze-title" className="text-[15px] font-semibold">
                {FREEZE_POPUP}
              </h2>
            </div>
            <p className="mt-2 text-[12px] leading-relaxed text-muted-foreground">
              Your workspace is frozen until your bill is paid. Nothing is deleted and your incoming mail is kept safe.
            </p>
            <div className="mt-4 flex flex-wrap gap-2">
              <button
                type="button"
                className="h-11 flex-1 rounded-xl bg-primary px-4 text-[13px] font-semibold text-primary-foreground"
                onClick={() => {
                  setOpen(false);
                  void navigate({ to: "/app/billing" });
                }}
              >
                Pay now
              </button>
              <button
                type="button"
                className="h-11 rounded-xl border border-border px-4 text-[13px] text-muted-foreground"
                onClick={() => void signOut()}
              >
                Sign out
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
