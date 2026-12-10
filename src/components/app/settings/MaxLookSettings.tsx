import { Gem } from "lucide-react";
import { useEffect, useState } from "react";

import { Toggle } from "@/components/app/premium/PremiumBits";
import { MAX_LOOK_FEATURES, useMaxLook } from "@/lib/max-look-prefs";
import { MAX_SKIN_ATTR, isMaxSkin } from "@/lib/max-skin-pure";

/**
 * Settings > Appearance > Business Max look: the feature list of the Max look with one switch each (his 10 Dec
 * 2026 20:12 order). Shown ONLY when the Max look is on (MaxSkin sets the body attribute for the Max plan and
 * nothing else), so every other plan renders this page exactly as before. Device only, instant.
 */
export function MaxLookSettings() {
  const { look, set } = useMaxLook();
  const [isMax, setIsMax] = useState(false);

  useEffect(() => {
    const check = () => setIsMax(isMaxSkin(document.body.getAttribute(MAX_SKIN_ATTR)));
    check();
    const mo = new MutationObserver(check);
    mo.observe(document.body, { attributes: true, attributeFilter: [MAX_SKIN_ATTR] });
    return () => mo.disconnect();
  }, []);

  if (!isMax) return null;
  return (
    <section aria-labelledby="axmx-look-h" className="mt-ax-6" data-testid="max-look-settings">
      <p className="ax-eyebrow inline-flex items-center gap-1.5">
        <Gem className="size-3.5" aria-hidden="true" /> Business Max
      </p>
      <h2 id="axmx-look-h" className="ax-h2 mt-1 text-foreground">
        Business Max look
      </h2>
      <p className="ax-caption mt-1 text-muted-foreground">
        What makes your workspace feel like Business Max. Each one applies the moment you tap it, on this device only.
        Your animation and graphics settings above always win.
      </p>
      <div className="mt-ax-4 grid gap-ax-2">
        {MAX_LOOK_FEATURES.map((f) => (
          <Toggle key={f.key} label={f.label} hint={f.hint} checked={look[f.key]} onChange={(v) => set({ [f.key]: v })} />
        ))}
      </div>
    </section>
  );
}
