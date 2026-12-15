import { useEffect } from "react";

import { BASIC_PRO_SKIN_ATTR, basicProSkinCss, type BasicProSkinPlan } from "@/lib/basic-pro-skin-pure";

/**
 * Basic and Pro look (his 16 Dec 2026 03:44 word: the approved demo v2 look in each package's own colours).
 * Mounted ONLY for a Basic or Pro account that has its plan (AppShell, one line). It sets one body attribute and renders
 * one style block; every original widget keeps its code and its words. The attribute is put back when the component goes
 * away, so another plan or a sign-out never keeps these colours.
 */
export function BasicProSkin({ plan }: { plan: BasicProSkinPlan }) {
  useEffect(() => {
    const body = document.body;
    const before = body.getAttribute(BASIC_PRO_SKIN_ATTR);
    body.setAttribute(BASIC_PRO_SKIN_ATTR, plan);
    return () => {
      if (before === null) body.removeAttribute(BASIC_PRO_SKIN_ATTR);
      else body.setAttribute(BASIC_PRO_SKIN_ATTR, before);
    };
  }, [plan]);
  return <style data-basic-pro-skin={plan}>{basicProSkinCss(plan)}</style>;
}
