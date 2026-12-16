import { Gem } from "lucide-react";
import { useEffect, useState } from "react";

import { Toggle } from "@/components/app/premium/PremiumBits";
import { PREMIUM_LOOK_FEATURES, usePremiumLook } from "@/lib/premium-look-prefs";
import { PREMIUM_SKIN_ATTR, PREMIUM_SKIN_VALUE } from "@/lib/premium-skin-pure";

/**
 * Settings > Appearance > Business Premium look (his 17 Dec 2026 04:07 word, demo v5 approved): one switch, Sidebar light.
 * Shown ONLY when the Premium look is on (PremiumSkin sets the body attribute for business_premium and nothing else), so every
 * other plan renders this page exactly as before. Device only, instant. His animation settings above always win.
 */
export function PremiumLookSettings() {
  const { look, set } = usePremiumLook();
  const [isPremium, setIsPremium] = useState(false);

  useEffect(() => {
    const check = () => setIsPremium(document.body.getAttribute(PREMIUM_SKIN_ATTR) === PREMIUM_SKIN_VALUE);
    check();
    const mo = new MutationObserver(check);
    mo.observe(document.body, { attributes: true, attributeFilter: [PREMIUM_SKIN_ATTR] });
    return () => mo.disconnect();
  }, []);

  if (!isPremium) return null;
  return (
    <section aria-labelledby="axpm-look-h" className="mt-ax-6" data-testid="premium-look-settings">
      <p className="ax-eyebrow inline-flex items-center gap-1.5">
        <Gem className="size-3.5" aria-hidden="true" /> Business Premium
      </p>
      <h2 id="axpm-look-h" className="ax-h2 mt-1 text-foreground">
        Business Premium look
      </h2>
      <p className="ax-caption mt-1 text-muted-foreground">
        Applies the moment you tap it, on this device only. Your animation settings above always win.
      </p>
      <div className="mt-ax-4 grid gap-ax-2">
        {PREMIUM_LOOK_FEATURES.map((f) => (
          <Toggle key={f.key} label={f.label} hint={f.hint} checked={look[f.key]} onChange={(v) => set({ [f.key]: v })} />
        ))}
      </div>
    </section>
  );
}
