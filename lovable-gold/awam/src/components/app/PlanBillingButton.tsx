import { Link } from "@tanstack/react-router";
import { CreditCard } from "lucide-react";

import { useLocale } from "@/lib/i18n";

// His 17 Dec 2026 01:18 PKT word: under "This page is not part of your plan" add "or please upgrade your plan" and a
// Billing button with its icon; a click takes the person to the Billing page (the one shop of the site). Nothing else
// is named: no other package, no price, no preview (his 00:38 strict tier isolation still stands).
export const PLEASE_UPGRADE = "or please upgrade your plan";

export function PlanBillingButton() {
  const { t } = useLocale();
  return (
    <Link
      to="/app/billing"
      className="ax-tap ax-focus inline-flex min-h-11 items-center gap-2 rounded-xl bg-primary px-4 text-[13px] font-semibold text-primary-foreground transition-colors hover:bg-primary/90"
    >
      <CreditCard className="size-4 shrink-0" aria-hidden="true" />
      {t("Billing")}
    </Link>
  );
}
