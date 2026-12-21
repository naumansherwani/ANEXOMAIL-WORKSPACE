import { createFileRoute, useSearch } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { checkoutReturnOk } from "@/lib/return-context";
import { Button } from "@/components/ui/button";
import { BrandMark } from "@/components/site/BrandMark";
import { reportGlitch } from "@/lib/telemetry";
import { api, ApiError } from "@/lib/api";
import { rpcOrRest } from "@/lib/rpc";
import { isLate, LATE_BODY, LATE_HEADING, LATE_MAILTO, POLL_MS, pollStep, type SettleAnswer } from "@/lib/checkout-late"; // G11
import { useAuth } from "@/lib/auth";
import { useLocale } from "@/lib/i18n";
import { PlanSetup } from "@/components/app/PlanSetup"; // G4
import { WorkspaceLoader } from "@/components/app/WorkspaceLoader";
import { LOADER_MS, OPENING_MS, polarPaid, setupSteps, setupView } from "@/lib/plan-setup";

export const Route = createFileRoute("/checkout/done")({
  ssr: false,
  component: CheckoutDonePage,
  head: () => ({
    title: "Checkout — ANEXOMAIL",
    meta: [
      { name: "description", content: "ANEXOMAIL checkout confirmation." },
      { property: "og:title", content: "Checkout — ANEXOMAIL" },
      { property: "og:description", content: "ANEXOMAIL checkout confirmation." },
      { property: "og:type", content: "website" },
      { name: "twitter:card", content: "summary" },
    ],
  }),
});

function CheckoutDonePage() {
  const { session, status: authStatus } = useAuth();
  const { t } = useLocale();
  const search = useSearch({ from: "/checkout/done" }) as {
    checkout_id?: string;
    return_to?: string;
  };
  const checkoutId = search.checkout_id;
  // F3 loophole closed (17 Dec 2026): "/\\host" passed the old check and a browser reads it as another website;
  // both the stored and the query address now pass the one internal-path rule (policy-return.ts safeReturn).
  let storedRaw: string | null = null;
  try {
    storedRaw = typeof window !== "undefined" ? window.sessionStorage.getItem("anexo.pending.return_to") : null;
  } catch {
    storedRaw = null;
  }
  const stored = checkoutReturnOk(storedRaw);
  const fromQuery = checkoutReturnOk(search.return_to);
  const fromKind =
    authStatus === "loading"
      ? null
      : authStatus === "signed-in" && session
        ? session.user.account_kind === "business" && !session.user.onboarded
          ? "/onboarding"
          : "/dashboard"
        : "/auth";
  const returnTo = fromQuery || stored || fromKind;
  const [status, setStatus] = useState<"loading" | "success" | "failed" | "missing">("loading");
  const [detail, setDetail] = useState<string>("");
  // E23: Polar's "confirmed" is not enough — our own intent must be settled so the
  // plan is entitled and the account goes active. false = payment seen, still activating.
  const [settled, setSettled] = useState(true);
  // G11 (21 Dec 2026): the engine says the payment has waited 15 minutes or more for its switch-on -> show the contact line.
  const [late, setLate] = useState(false);
  // G4 (21 Dec 2026, his word OPTION C): Polar has taken the money -> "Setting up your plan" at once, for every package;
  // after the switch-on the third step shows, then the ORIGINAL ANEXOMAIL loader, then the workspace (the setup that exists today).
  const [paid, setPaid] = useState(false);
  const [handoff, setHandoff] = useState(false);

  useEffect(() => {
    if (!checkoutId) {
      setStatus("missing");
      return;
    }
    let cancelled = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    let attempts = 0;
    const verify = async () => {
      try {
        const data = await api<{ status: string }>(`/api/billing/checkout/${checkoutId}`);
        if (cancelled) return;
        setDetail(data.status);
        if (polarPaid(data.status)) {
          setPaid(true);
          // Settle our intent now (same pull-truth the cron uses) instead of waiting
          // for the sweep; retry briefly while the entitlement is written.
          let ok = false;
          for (let i = 0; i < 8 && !cancelled && !ok; i += 1) {
            try {
              // E23: Rust /rpc/billing.settle PRIMARY; Bun /api/billing/settle only
              // when Rust is down or the checkout is still "open" (Polar pull is Bun).
              const r = await rpcOrRest<SettleAnswer & { settled: boolean }>(
                "billing.settle",
                { path: "/api/billing/settle", method: "POST", body: { checkout_id: checkoutId } },
                { checkout_id: checkoutId },
              );
              ok = r.settled;
              if (!cancelled) setLate(isLate(r));
            } catch (e: unknown) {
              // 404 = no intent for this checkout (older path) — nothing to settle.
              if (e instanceof ApiError && e.status === 404) {
                ok = true;
                break;
              }
            }
            if (!ok) await new Promise((r) => setTimeout(r, 2000));
          }
          if (cancelled) return;
          setSettled(ok);
          setStatus("success");
          return;
        }

        attempts += 1;
        if (attempts < 20) timer = setTimeout(() => void verify(), 3000);
        else setStatus("failed");
      } catch (e: unknown) {
        if (cancelled) return;
        console.error("checkout verify", e);
        const message = e instanceof Error ? e.message : String(e);
        reportGlitch("checkout_error", `checkout verify failed: ${message}`, {
          severity: "critical",
          fingerprint: "checkout_error|verify",
          meta: { checkout_id: checkoutId },
        });
        setStatus("failed");
      }
    };
    void verify();
    return () => {
      cancelled = true;
      if (timer) clearTimeout(timer);
    };
  }, [checkoutId]);

  useEffect(() => {
    if (status !== "success" || !returnTo || !settled) return;
    try {
      window.sessionStorage.removeItem("anexo.pending.return_to");
    } catch {
      /* ignore */
    }
    // G4: third step lit, then the original loader, then the workspace
    const toLoader = setTimeout(() => setHandoff(true), OPENING_MS);
    const timer = setTimeout(() => window.location.assign(returnTo), OPENING_MS + LOADER_MS);
    return () => {
      clearTimeout(toLoader);
      clearTimeout(timer);
    };
  }, [status, returnTo, settled]);
  // the plan is on but the place to go is not known yet (sign-in still loading): the third step, then the loader, waits for it
  useEffect(() => {
    if (status !== "success" || !settled || returnTo) return;
    const toLoader = setTimeout(() => setHandoff(true), OPENING_MS);
    return () => clearTimeout(toLoader);
  }, [status, settled, returnTo]);

  const view = setupView({ status, paid, settled, handoff });

  // G11: while the plan is still being switched on, ask again every 15 seconds (read only) so the page turns green by itself,
  // or shows the contact line the moment the engine says 15 minutes have passed. Stops when settled or when the page closes.
  useEffect(() => {
    if (status !== "success" || settled || !checkoutId) return;
    let stop = false;
    const startedAt = Date.now();
    let lastStatus: number | null = null;
    const id = window.setInterval(async () => {
      // G11 AUDIT: no asking while the tab is hidden, at most two hours, and never again after the server refuses this visitor.
      const step = pollStep({ hidden: document.hidden, elapsedMs: Date.now() - startedAt, lastStatus });
      if (step === "stop") {
        window.clearInterval(id);
        return;
      }
      if (step === "skip") return;
      try {
        const r = await rpcOrRest<SettleAnswer & { settled: boolean }>(
          "billing.settle",
          { path: "/api/billing/settle", method: "POST", body: { checkout_id: checkoutId } },
          { checkout_id: checkoutId },
        );
        if (stop) return;
        if (r.settled) setSettled(true);
        setLate(isLate(r));
      } catch (e: unknown) {
        /* a failed look keeps the page as it is; a refusal stops the asking, any other fault tries again next time */
        lastStatus = e instanceof ApiError ? e.status : null;
      }
    }, POLL_MS);
    return () => {
      stop = true;
      window.clearInterval(id);
    };
  }, [status, settled, checkoutId]);

  if (view === "loader") return <WorkspaceLoader label={t("Opening your workspace")} />;
  if (view === "activating" || view === "opening") {
    return (
      <PlanSetup steps={setupSteps(view)}>
        {view === "activating" && late && (
          <div role="status" data-testid="checkout-late-line" className="mt-6 w-full space-y-2 rounded-lg border border-amber-500/30 bg-amber-500/5 p-4 text-left">
            <p className="text-sm font-medium">{t(LATE_HEADING)}</p>
            <p className="text-sm text-muted-foreground">{t(LATE_BODY)}</p>
            <Button asChild variant="outline" className="min-h-11 w-full">
              <a href={LATE_MAILTO}>{t("Write to support")}</a>
            </Button>
          </div>
        )}
      </PlanSetup>
    );
  }

  return (
    <main className="min-h-screen flex flex-col items-center justify-center px-6">
      <div className="w-full max-w-md space-y-8 text-center">
        <BrandMark className="mx-auto h-12 w-12" />
        <h1 className="text-2xl font-semibold tracking-tight">{t("ANEXOMAIL Checkout")}</h1>

        {status === "loading" && (
          <div className="space-y-2">
            <p className="text-muted-foreground">{t("Checking payment confirmation…")}</p>
            {detail && (
              <p className="text-xs text-muted-foreground">
                {t("Status")}: {detail}
              </p>
            )}
          </div>
        )}

        {status === "failed" && (
          <div className="space-y-4 rounded-xl border p-6 bg-destructive/5 border-destructive/20">
            <p className="text-lg font-medium text-destructive">{t("Confirmation failed")}</p>
            <p className="text-sm text-muted-foreground">
              {t("If the payment was taken, wait 2–3 minutes and refresh. If it is still wrong, write to")}{" "}
              <a href="mailto:hello@anexomail.com" className="underline">
                hello@anexomail.com
              </a>
              .
            </p>
            <Button asChild variant="outline" className="w-full">
              <a href="/">{t("Back to home")}</a>
            </Button>
          </div>
        )}

        {status === "missing" && (
          <div className="space-y-4 rounded-xl border p-6">
            <p className="text-muted-foreground">{t("Checkout ID is missing.")}</p>
            <Button asChild variant="outline" className="w-full">
              <a href="/">{t("Back to home")}</a>
            </Button>
          </div>
        )}
      </div>
    </main>
  );
}
