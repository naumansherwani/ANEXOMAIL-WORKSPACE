import { useEffect } from "react";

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
    return () => {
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

/** The Premium mark beside the Premium screens' headings: one thin copper ring and a serif P. Decorative only. The tiny ring text of the
 *  first version is removed (his 17 Dec 2026 03:21 word: the odd lines and text felt cheap). */
export function PremiumSeal({ className = "h-10 w-10" }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 40 40" aria-hidden="true" data-premium-seal="1">
      <circle cx="20" cy="20" r="18.5" fill="none" stroke="currentColor" strokeWidth="0.9" opacity="0.75" />
      <text x="20" y="25.6" textAnchor="middle" fill="currentColor" style={{ font: '600 17px "Cormorant Garamond", Georgia, serif' }}>
        P
      </text>
    </svg>
  );
}
