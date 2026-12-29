import { Link } from "@tanstack/react-router";

import { offerFor, type OfferKey } from "@/lib/upgrade-offer";
import { usePack } from "@/lib/tool-doors";

/** Shown where a package ends: what the next one has, its price, one button. Never an error and never a lock sign. */
export function UpgradeOffer({ what }: { what: OfferKey }) {
  const p = usePack(), o = offerFor(what, p.data?.plan);
  if (!o) return null;
  return (
    <section role="status" data-upgrade-offer={what} className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-border bg-card p-ax-4">
      <div className="min-w-0">
        <p className="text-[15px] font-bold text-foreground">{o.title}</p>
        <p className="mt-1 text-[14px] text-muted-foreground">{o.words}</p>
      </div>
      <Link to="/app/billing" className="ax-tap ax-press inline-flex min-h-11 items-center rounded-xl bg-primary px-4 text-[14px] font-semibold text-primary-foreground hover:bg-primary/90">Upgrade now</Link>
    </section>
  );
}
