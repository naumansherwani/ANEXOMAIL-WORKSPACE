/**
 * PlanCheckoutButton — Polar checkout with dual-path resilience.
 *
 * The checkout opens through the Rust engine only (K11.3.D): billing.intent (signed-in), billing.guestIntent (guest),
 *                billing.changePlan (a plan change) → Polar checkout URL → /checkout/done
 *
 * FALLBACK path: if primary fails (502 / 503 / network) → user sees
 *                clear error + link to /plans so they can retry manually.
 *
 * Two Polar webhook endpoints are registered in the Polar dashboard:
 *   PRIMARY  https://polarpayments.anexomail.com/api/v1/polar-webhook  → Rust :3400
 *   BACKUP   https://anexomail.com/api/v1/polar-webhook                → Rust :3400
 * Both forward to the same Rust engine — no frontend change needed for webhooks.
 *
 * Return-to (locked):
 *   signed-in, business, not onboarded → /onboarding
 *   signed-in, all other               → /dashboard
 *   guest                              → /auth
 *
 * plans.ts NO-TOUCH. billing-products.ts product IDs NO-TOUCH.
 */

import { BrandSpinner } from "@/components/state/BrandLoader";
import { workReturnTarget } from "@/lib/return-context";
import { ExternalLink } from "lucide-react";
import { useEffect, useRef, useState } from "react";

import { Button } from "@/components/ui/button";
import { ApiError } from "@/lib/api";
import { rpc } from "@/lib/rpc";
import { warmKernel } from "@/lib/kernel/boot";

/** HIS 20 Dec 2026 22:47 WORD: "CHECKOUT KO WEBTRANSPORT PE LE JAO". The checkout doors go to the Rust engine over WebTransport (the kernel
 *  road); the kernel is woken when the plan button appears, so it is ready before the click. The old route stays only as the fallback. */
export const CHECKOUT_VIA_RUST = true;
import { useAuth } from "@/lib/auth";
import { browserTimeZone } from "@/lib/signx";
import { startAddress } from "@/lib/signup-flow";
import type { BillingCycle } from "@/lib/plans";
import { cn } from "@/lib/utils";

// ─── product key helper (used by PlanCheckoutButton) ─────────────────────────
function productKey(planId: string, cycle: BillingCycle) {
  return `POLAR_PRODUCT_PLAN_${planId.toUpperCase()}_${cycle.toUpperCase()}`;
}

// ─── shared checkout opener ───────────────────────────────────────────────────
/**
 * One place that posts a product_key to a billing endpoint and follows the
 * answer. Used by CheckoutButton and by ConvertToBusiness (E21 part 4) so
 * there is no second copy of the redirect/safety logic (Rule 6).
 *
 *  - `{ ok: true }` without a url  → /change-plan changed the subscription in
 *    place; nothing to open, go straight to `returnTo`.
 *  - `{ url }`                     → Polar checkout; only https://polar.sh/ is
 *    ever followed.
 *
 * Throws on any failure; the caller shows the message.
 */
export type CheckoutDoor = "billing.intent" | "billing.guestIntent" | "billing.changePlan";

export async function openPolarCheckout({
  productKey: pk,
  door,
  returnTo,
}: {
  productKey: string;
  door: CheckoutDoor;
  returnTo: string;
}): Promise<void> {
  type CheckoutAnswer = { url?: string; guest_token?: string; ok?: boolean };
  const body = { product_key: pk, seats: 1, return_to: returnTo, zone: browserTimeZone() };
  // K11.3.D: Rust only, over WebTransport (his 20 Dec 2026 22:47 word "CHECKOUT KO WEBTRANSPORT PE LE JAO"). The old Bun checkout routes are retired;
  // the Polar engine, the products and the prices are untouched. A refusal of the engine is shown as it is, nothing is opened on another road.
  const result = await rpc<CheckoutAnswer>(door, body);

  // change-plan changed the subscription in place — no checkout to open.
  if (result.ok && !result.url) {
    window.location.assign(returnTo);
    return;
  }

  if (!result.url) {
    throw new Error("Checkout could not be opened.");
  }

  // Validate Polar URL (safety — never redirect to an unknown domain)
  if (!result.url.startsWith("https://polar.sh/")) {
    throw new Error("Checkout URL is not from polar.sh — aborted for safety.");
  }

  // Persist tokens for /checkout/done
  if (result.guest_token) {
    window.sessionStorage.setItem("anexo.guest.checkout_token", result.guest_token);
  }
  window.sessionStorage.setItem("anexo.pending.checkout", pk);
  window.sessionStorage.setItem("anexo.pending.return_to", returnTo);

  // Navigate to Polar
  window.location.assign(result.url);
}

/**
 * Server answers with short error codes; turn the ones a person can actually
 * run into on the plan-change path into a sentence. Unknown codes pass
 * through unchanged (same as before).
 */
const BILLING_ERROR_TEXT: Record<string, string> = {
  convert_to_business_first:
    "Convert your account to a Business workspace first, then pick this plan.",
  product_not_available_for_account_kind:
    "This plan isn't available for your account type.",
  change_plan_failed:
    "We couldn't change your plan just now. Nothing was charged — please try again in a minute.",
};

export function billingErrorMessage(caught: unknown): string {
  const raw =
    caught instanceof Error && caught.message ? caught.message : "Checkout could not be opened.";
  return BILLING_ERROR_TEXT[raw] ?? raw;
}

// ─── core checkout button ─────────────────────────────────────────────────────
export function CheckoutButton({
  productKey: pk,
  label = "Get started",
  source,
  className,
  requireSignIn = false,
  changePlan = false,
}: {
  productKey: string;
  label?: string;
  source: string;
  className?: string | undefined;
  /**
   * E21 (13 Oct 2026): personal-tier products now 403 for guest checkout
   * (account_kind enforcement, billing-sync.ts). Set this for personal
   * products so a guest is sent to sign up first instead of hitting that
   * 403 as a raw error string.
   */
  requireSignIn?: boolean;
  /**
   * E21/E22: use /api/billing/change-plan instead of /api/billing/intent.
   * Founder rule: moving to another package = the new package's full price,
   * no credit for the old one, and the old subscription is closed (by the
   * Rust payment engine, only after the new one is active). So this still
   * opens a normal Polar checkout; the server just records which
   * subscription it replaces. `{ ok: true, unchanged }` comes back when the
   * user is already on that exact product. Signed-in only — never set this
   * for a guest-visible button.
   */
  changePlan?: boolean;
}) {
  const { status, session } = useAuth();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [showFallback, setShowFallback] = useState(false);
  const resetTimer = useRef<number | null>(null);

  // The button stays "Opening secure checkout…" while the browser navigates to
  // Polar. If the user comes BACK (browser back button restores the page from
  // the back/forward cache with its old state) or the navigation never happens,
  // it would spin forever. Reset on pageshow and after a safety timeout.
  // WebTransport ready before the click: wake the kernel as soon as a plan button is on the page.
  useEffect(() => {
    if (CHECKOUT_VIA_RUST) warmKernel();
  }, []);

  useEffect(() => {
    const onShow = () => setBusy(false);
    window.addEventListener("pageshow", onShow);
    return () => {
      window.removeEventListener("pageshow", onShow);
      if (resetTimer.current !== null) window.clearTimeout(resetTimer.current);
    };
  }, []);

  const startCheckout = async () => {
    setError(null);
    setShowFallback(false);

    // Personal products — guest must sign up first (account_kind is decided
    // at signup; there is no "guest personal" to attach a kind to).
    if (requireSignIn && status !== "signed-in") {
      window.location.assign("/signup");
      return;
    }

    // AW-SIGNUP-FLOW (his 31 Dec 2026 06:57 words): a visitor writes who he is on Create your workspace first, then the checkout opens there.
    const start = status !== "signed-in" ? startAddress(pk) : null;
    if (start) {
      window.location.assign(start);
      return;
    }

    setBusy(true);
    try {
      // ── Dual-path: signed-in vs guest ──────────────────────────
      // PRIMARY: /api/billing/intent (Brain :3100 → Polar API → checkout URL)
      // GUEST:   /api/public/billing/guest-intent
      // changePlan: /api/billing/change-plan (signed-in only)
      const door: CheckoutDoor =
        status === "signed-in" ? (changePlan ? "billing.changePlan" : "billing.intent") : "billing.guestIntent";

      // Return-to (locked rule: personal → /dashboard, business unboarded → /onboarding, guest → /auth)
      const returnTo =
        status === "signed-in"
          ? session?.user.account_kind === "business" && !session.user.onboarded
            ? "/onboarding"
            : workReturnTarget("/dashboard") /* F3 (his 17 Dec 2026 word): back to the working page he came from */
          : "/auth";

      await openPolarCheckout({ productKey: pk, door, returnTo });
      // Navigation has been started; if we are still here after 20s it did not
      // happen (blocked / cancelled) — free the button instead of spinning.
      resetTimer.current = window.setTimeout(() => setBusy(false), 20000);
    } catch (caught) {
      setBusy(false);

      const isServerError =
        caught instanceof ApiError
          ? caught.status >= 500 || caught.status === 0
          : true;

      setError(billingErrorMessage(caught));

      // Show fallback link to /plans if it looks like a server/network failure
      if (isServerError) setShowFallback(true);
    }
  };

  return (
    <div>
      <Button
        type="button"
        variant="outline"
        className={cn(
          "h-auto w-full rounded-xl py-3 transition-colors duration-200 hover:border-primary hover:bg-primary hover:text-primary-foreground",
          className,
        )}
        data-ax-price-cta={source}
        disabled={busy || status === "loading"}
        onClick={() => void startCheckout()}
      >
        {busy ? (
          <>
            <BrandSpinner className="size-4" />
            Opening secure checkout…
          </>
        ) : (
          label
        )}
      </Button>

      {/* Primary error */}
      {error && (
        <p className="mt-1.5 text-center text-[11px] text-destructive">{error}</p>
      )}

      {/* Fallback link — shown only on server/network failure */}
      {showFallback && (
        <a
          href="/plans"
          className="mt-1 flex items-center justify-center gap-1 text-[11px] font-semibold text-muted-foreground underline-offset-2 hover:text-foreground hover:underline"
        >
          <ExternalLink className="size-3" />
          Try on the plans page
        </a>
      )}
    </div>
  );
}

// ─── named export for plan pages ──────────────────────────────────────────────
export function PlanCheckoutButton({
  planId,
  cycle,
  className,
  source,
}: {
  planId: string;
  cycle: BillingCycle;
  className?: string | undefined;
  source: string;
}) {
  return (
    <CheckoutButton
      productKey={productKey(planId, cycle)}
      source={`${source}:${planId}`}
      className={className}
    />
  );
}
