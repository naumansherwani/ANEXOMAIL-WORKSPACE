import { useEffect } from "react";

import { clearPremiumLook, paintPremiumLook, readPremiumLook } from "@/lib/premium-look-prefs";
import { PREMIUM_HEADING_FONT_URL, PREMIUM_SKIN_ATTR, PREMIUM_SKIN_VALUE, premiumSkinCss } from "@/lib/premium-skin-pure";

/**
 * Business Premium look, Carbon and Copper (his 17 Dec 2026 02:34 word: "YEH WALA APPROVED HAAN HAI", the other packages' colours untouched).
 * Mounted ONLY when the billed plan is business_premium (AppShell, one line). It sets one body attribute, renders one style block and the one
 * serif font link of the Premium headings; every original widget keeps its code and its words. The attribute is put back when the component goes
 * away, so another plan or a sign-out never keeps these colours.
 */
export function PremiumSkin() {
  useEffect(() => {
    const body = document.body;
    const before = body.getAttribute(PREMIUM_SKIN_ATTR);
    body.setAttribute(PREMIUM_SKIN_ATTR, PREMIUM_SKIN_VALUE);
    // Settings > Appearance > Business Premium look (Sidebar light): painted while the Premium look is on, cleared when it goes away.
    paintPremiumLook(readPremiumLook());
    return () => {
      clearPremiumLook();
      if (before === null) body.removeAttribute(PREMIUM_SKIN_ATTR);
      else body.setAttribute(PREMIUM_SKIN_ATTR, before);
    };
  }, []);
  return (
    <>
      <link rel="stylesheet" href={PREMIUM_HEADING_FONT_URL} data-premium-font="1" />
      <style data-premium-skin={PREMIUM_SKIN_VALUE}>{premiumSkinCss()}</style>
    </>
  );
}

/** The Premium hallmark seal of the approved demo (used beside the Premium screens' headings). Decorative only. */
export function PremiumSeal({ className = "h-10 w-10" }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 40 40" aria-hidden="true" data-premium-seal="1">
      <circle cx="20" cy="20" r="19" fill="none" stroke="currentColor" strokeWidth="0.8" />
      <circle cx="20" cy="20" r="14.5" fill="none" stroke="currentColor" strokeWidth="0.8" />
      <defs>
        <path id="axpm-ring" d="M20,20 m-16.6,0 a16.6,16.6 0 1,1 33.2,0 a16.6,16.6 0 1,1 -33.2,0" />
      </defs>
      <text fill="currentColor" style={{ font: "600 6.2px Inter, sans-serif", letterSpacing: ".18em" }}>
        <textPath href="#axpm-ring">ANEXOMAIL · PREMIUM · ANEXOMAIL · PREMIUM ·</textPath>
      </text>
      <text x="20" y="23.2" textAnchor="middle" fill="currentColor" style={{ font: '600 9px "Cormorant Garamond", Georgia, serif' }}>
        P
      </text>
    </svg>
  );
}
