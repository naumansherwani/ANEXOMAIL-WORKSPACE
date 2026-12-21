import { Link } from "@tanstack/react-router";

import { ComingSoonBanner } from "@/components/site/ComingSoon";
import type { ParkedProduct } from "@/lib/coming-soon-pure";

/**
 * The page a parked product shows inside the workspace (his 21 Dec 2026 22:42 word: Managed Move-In and ANEXOChat
 * say Coming soon everywhere, the cursor shows the block sign). The real page code stays in its route file,
 * unmounted; it comes back only on his word (PARKED_PRODUCTS in coming-soon-pure.ts).
 */
export function ParkedPage({ product, heading }: { product: ParkedProduct; heading: string }) {
  return (
    <div className="mx-auto w-full max-w-2xl px-4 py-10 sm:px-6">
      <h1 className="text-2xl font-semibold tracking-tight text-foreground">{heading}</h1>
      <ComingSoonBanner product={product} className="mt-5" />
      <Link
        to="/app"
        className="mt-6 inline-flex min-h-11 items-center rounded-lg border border-border px-4 text-sm font-semibold text-foreground hover:bg-secondary/60"
      >
        Back to dashboard
      </Link>
    </div>
  );
}
