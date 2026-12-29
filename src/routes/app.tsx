import { Outlet, createFileRoute, useNavigate, useRouterState } from "@tanstack/react-router";
import { lazy, Suspense, useEffect, useState } from "react";

import { AppShell } from "@/components/app/AppShell";
import { PlanSurfaceGate } from "@/components/app/PlanSurfaceGate";
import { BillingAlertBanner } from "@/components/app/billing/BillingAlertBanner";
import { FreezeLayer } from "@/components/app/billing/FreezeLayer";
import { MailKeyWatcher } from "@/components/app/mailkey/MailKeyWatcher";
import { WorkspaceLoader } from "@/components/app/WorkspaceLoader";
import { ErrorState } from "@/components/state/StateBlock";
import { sessionToken } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { useRegisterDevice } from "@/lib/chat-safety";

import { useExperience } from "@/lib/experience";
import { useAccountState } from "@/lib/trial";
import { setFounderPreview, workspaceTourFromUrl } from "@/lib/founder-preview";

const FirstRun = lazy(async () => ({ default: (await import("@/components/app/FirstRun")).FirstRun }));

export const Route = createFileRoute("/app")({
  // Session lives in the browser, so the gate runs client-side only.
  ssr: false,
  // Refresh par EK hi loader: server HTML (ssr:false => pending) aur client ka auth-confirm WorkspaceLoader ek jaisa — pehle router ka
  // PageLoader phir WorkspaceLoader (do alag loading) dikhte the. pendingMs 0 / min 0 = turant wahi scene, koi atka hua flash nahi.
  pendingComponent: () => <WorkspaceLoader />,
  pendingMs: 0,
  pendingMinMs: 0,
  head: () => ({
    meta: [
      { title: "Workspace — ANEXOMAIL" },
      {
        name: "description",
        content:
          "The ANEXOMAIL workspace: mail, people, calendar and work on one surface, with Cmd+K across everything.",
      },
      { name: "robots", content: "noindex" },
    ],
  }),
  component: AppLayout,
});

function AppLayout() {
  const navigate = useNavigate();
  const home = useRouterState({ select: (r) => r.location.pathname.replace(/\/$/, "") === "/app" });
  const { status, unavailableReason, refresh } = useAuth();
  // Phase 29 — paints calm / delight / focus-audit preferences onto <html>.
  useExperience();
  // Tour without login: ONLY `?founder=1` on this URL (not sticky preview key).
  const [preview, setPreview] = useState(() => workspaceTourFromUrl());
  // Phase 32 — DB is the authority. Trial khatam / frozen ho to business data
  // band, aur user ko /trial-ended pe le jaate hain (account+billing khula rehta hai).
  const account = useAccountState();

  // Founder preview strip is fixed at the bottom — reserve its height so the
  // sidebar's bottom section is never covered.
  const stripVisible = preview && status !== "signed-in";
  useEffect(() => {
    const el = document.documentElement;
    if (stripVisible) el.style.setProperty("--ax-bottom-strip", "2.25rem");
    else el.style.removeProperty("--ax-bottom-strip");
    return () => {
      el.style.removeProperty("--ax-bottom-strip");
    };
  }, [stripVisible]);

  useEffect(() => {
    // Session confirm se pehle /auth nahi. loading = confirm nahi hua.
    // Token abhi hai = /api/auth/session confirm pending — 401/slow ko signed-out mat samjho.
    if (preview) return;
    if (status === "loading") return;
    if (status === "unavailable") return;
    if (status === "signed-out" && sessionToken.get()) return;
    if (status === "signed-out") void navigate({ to: "/auth", replace: true });
  }, [status, preview, navigate]);

  // Login-loop guard (21 Oct 2026): token maujood hai magar cache "signed-out" dikha raha hai (purana null result)
  // => loader mein atakna nahi: server se ek dafa asli session dobara poochho. Asli 401 ho to token saaf hoga aur /auth khulega.
  useEffect(() => {
    if (preview || status !== "signed-out" || !sessionToken.get()) return;
    const t = setTimeout(() => void refresh(), 500);
    return () => clearTimeout(t);
  }, [status, preview, refresh]);

  // PHASE 19 — device safety vault: sign-in ke baad ek dafa is device ka
  // minimized signal set seal ho kar record hota hai (banned/suspicious device
  // detection ke liye). Session mein ek se zyada dafa nahi.
  const register = useRegisterDevice();
  useEffect(() => {
    if (status !== "signed-in" || preview) return;
    if (sessionStorage.getItem("ax.device.vault") === "done") return;
    sessionStorage.setItem("ax.device.vault", "done");
    register.mutate(undefined, { onError: () => sessionStorage.removeItem("ax.device.vault") });
    // register identity is stable for this mount
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status, preview]);

  useEffect(() => {
    if (preview) return;
    const s = account.data?.state;
    if (s === "expired" || s === "frozen" || s === "released") {
      // His 22 Dec 2026 04:49 word: an account is NEVER closed for a payment. After the 3 grace days it FREEZES: sign-in stays,
      // the workspace stays on screen, every app is frozen and only Billing opens (FreezeLayer). No redirect away from /app.
      if (s === "expired" && account.data?.stop_reason === "paid_until_passed") return;
      void navigate({ to: "/trial-ended", replace: true });
    } else if (s === "pending_plan") {
      // E20 (13 Oct 2026): claim ho gaya, koi plan abhi select/pay nahi
      // hua — /app ke kisi bhi route par seedha /plans. Payment confirm
      // (trial_subscribe → status 'active') hote hi yeh state kabhi nahi
      // milega, normal /app flow milta hai.
      void navigate({ to: "/plans", replace: true });
    }
  }, [account.data?.state, account.data?.stop_reason, preview, navigate]);

  useEffect(() => {
    if (preview || !account.data?.trial_limited) return;
    const allowed = [
      "/app",
      "/app/mail",
      "/app/people",
      "/app/calendar",
      "/app/search",
      "/app/account",
      "/app/security",
      "/app/billing",
    ];
    const path = window.location.pathname.replace(/\/$/, "") || "/app";
    const canOpen = allowed.some((prefix) => path === prefix || path.startsWith(`${prefix}/`));
    if (!canOpen) void navigate({ to: "/app", replace: true });
  }, [account.data?.trial_limited, preview, navigate]);

  if (status === "loading" || (status === "signed-out" && !preview)) {
    return <WorkspaceLoader />;
  }

  if (status === "unavailable" && !preview) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-background px-4">
        <ErrorState
          title="Workspace server unreachable"
          body={unavailableReason ?? "We couldn't confirm your session."}
          onRetry={() => void refresh()}
        />
      </div>
    );
  }

  return (
    <AppShell>
      {stripVisible && (
        <div className="fixed inset-x-0 bottom-0 z-50 flex items-center justify-center gap-3 border-t border-border bg-secondary/95 px-3 py-1.5 backdrop-blur">
          <span className="ax-caption font-semibold text-foreground">
            Founder preview — no session. Panels show real API state, nothing faked.
          </span>
          <button
            type="button"
            onClick={() => {
              setFounderPreview(false);
              setPreview(false);
            }}
            className="ax-press ax-caption rounded-md border border-border px-2 py-0.5 font-semibold text-muted-foreground"
          >
            Exit
          </button>
        </div>
      )}
      {/* His 22 Dec 2026 word: the paid-until reminder (5, 3, 2, 1 days; then 3 grace days) shows inside the app, on every page. */}
      {status === "signed-in" && !preview && <BillingAlertBanner />}
      {status === "signed-in" && !preview && <MailKeyWatcher />}
      {/* His 29 Dec 2026 12:22 word: a new company owner is walked through four short steps, once. */}
      {status === "signed-in" && !preview && home && (
        <Suspense fallback={null}>
          <FirstRun />
        </Suspense>
      )}
      {/* His 22 Dec 2026 04:49 word: frozen after the 3 grace days; only Billing opens, every other click shows his popup. */}
      {status === "signed-in" && !preview && (
        <FreezeLayer frozen={account.data?.state === "expired" && account.data?.stop_reason === "paid_until_passed"} />
      )}
      <PlanSurfaceGate>
        <Outlet />
      </PlanSurfaceGate>
    </AppShell>
  );
}
