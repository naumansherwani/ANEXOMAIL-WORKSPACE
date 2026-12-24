import { useEffect, useState } from "react";

import { MaxSwitch } from "@/components/app/settings/MaxSwitch";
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
  // Demo v4: one card, the group heading inside it, one row per feature with the ONE Max switch (never the Premium toggle: Premium and Max are never mixed).
  return (
    <section aria-labelledby="axmx-look-h" className="mxs-card mt-[14px]" data-testid="max-look-settings">
      <h2 id="axmx-look-h" className="mxs-grp">Business Max look</h2>
      {MAX_LOOK_FEATURES.map((f) => (
        <div key={f.key} className="mxs-row">
          <div className="mxs-text">
            <p className="mxs-t">{f.label}</p>
            <p className="mxs-d">{f.hint} This device only.</p>
          </div>
          <MaxSwitch label={f.label} on={look[f.key]} onChange={(v) => set({ [f.key]: v })} />
        </div>
      ))}
    </section>
  );
}
