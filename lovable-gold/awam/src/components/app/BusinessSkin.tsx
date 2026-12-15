import { useEffect } from "react";

import { BUSINESS_SKIN_ATTR, businessSkinCss, type BusinessSkinPlan } from "@/lib/business-skin-pure";

/**
 * Business and Business Pro look (his 16 Dec 2026 03:02 word: the approved Hub demo colours, only colours change).
 * Mounted ONLY when the billed plan is business or business_pro (AppShell, one line). It sets one body attribute and
 * renders one style block; every original widget keeps its code and its words. The attribute is put back when the
 * component goes away, so another plan or a sign-out never keeps these colours.
 */
export function BusinessSkin({ plan }: { plan: BusinessSkinPlan }) {
  useEffect(() => {
    const body = document.body;
    const before = body.getAttribute(BUSINESS_SKIN_ATTR);
    body.setAttribute(BUSINESS_SKIN_ATTR, plan);
    return () => {
      if (before === null) body.removeAttribute(BUSINESS_SKIN_ATTR);
      else body.setAttribute(BUSINESS_SKIN_ATTR, before);
    };
  }, [plan]);
  return <style data-business-skin={plan}>{businessSkinCss(plan)}</style>;
}
