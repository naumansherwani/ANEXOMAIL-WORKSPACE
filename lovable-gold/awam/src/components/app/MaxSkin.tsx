import { useEffect, type CSSProperties, type ReactNode } from "react";

import { clearMaxLook, paintMaxLook, readMaxLook } from "@/lib/max-look-prefs";
import { DEVICE_CSS, paintDevice, readDevice } from "@/lib/max-settings-center";
import { MAX_SKIN_ATTR, MAX_SKIN_VALUE, maxSkinCss, tileStyle } from "@/lib/max-skin-pure";

/**
 * Business Max look (his 10 Dec 2026 order: same screens, own colours and icon tiles, nothing else).
 * Mounted ONLY when the billed plan is business_max (AppShell, one line). It sets one body attribute and renders
 * one style block of custom properties; every original widget keeps its code and its words. The attribute is
 * removed again when the component goes away, so another plan or a sign-out never keeps the Max colours.
 */
export function MaxSkin() {
  useEffect(() => {
    const body = document.body;
    const before = body.getAttribute(MAX_SKIN_ATTR);
    body.setAttribute(MAX_SKIN_ATTR, MAX_SKIN_VALUE);
    // his own Settings > Appearance switches for the Max look (device only); only a switched-off item is painted
    paintMaxLook(readMaxLook());
    // Settings Center device choices (eye comfort, grey after hours, text size, speed, slim sidebar), this browser only, every page
    paintDevice(readDevice());
    const tick = window.setInterval(() => paintDevice(readDevice()), 60_000);
    const repaint = () => {
      paintMaxLook(readMaxLook());
      paintDevice(readDevice());
    };
    window.addEventListener("ax:maxlook", repaint);
    window.addEventListener("storage", repaint);
    return () => {
      window.clearInterval(tick);
      for (const a of ["data-ax-eye", "data-ax-grey", "data-ax-textsize", "data-ax-speed", "data-ax-slim"]) document.documentElement.removeAttribute(a);
      window.removeEventListener("ax:maxlook", repaint);
      window.removeEventListener("storage", repaint);
      clearMaxLook();
      if (before === null) body.removeAttribute(MAX_SKIN_ATTR);
      else body.setAttribute(MAX_SKIN_ATTR, before);
    };
  }, []);
  return <style data-max-skin="">{maxSkinCss() + DEVICE_CSS}</style>;
}

/**
 * One coloured icon tile (the approved sidebar tile). Renders the icon plain when the label has no approved
 * colours. The icon passed in keeps its own size classes; the tile only draws the gradient square around it.
 */
export function MaxTile({ label, large, children }: { label: string; large?: boolean; children: ReactNode }) {
  const s = tileStyle(label);
  if (!s) return <>{children}</>;
  return (
    <span aria-hidden="true" className={large ? "axmx-tile axmx-tile-lg" : "axmx-tile"} style={s as CSSProperties}>
      {children}
    </span>
  );
}
