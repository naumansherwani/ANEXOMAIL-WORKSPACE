/**
 * FX — ek hi jagah jahan tay hota hai ke 3D / graphics chalein ya nahi (founder 21 Oct 2026).
 *
 * Tier:
 *   "off"  — user ne Settings → Appearance mein Graphics band ki, ya calm / OS reduced-motion, ya Data-saver, ya WebGL nahi.
 *   "lite" — phone / tablet / kamzor device: kam polygons, kam particles, dpr 1.
 *   "full" — laptop / desktop: poora scene, pointer parallax.
 * Sab scenes lazy-load hote hain (pehle page, phir 3D) aur sirf tab chalte hain jab screen par dikhein.
 */
import { useEffect, useState } from "react";

import { useExperience } from "@/lib/experience";

export type FxTier = "off" | "lite" | "full";

/** Plan -> orb rang (PLAN-3D-PARKED.md, CEO faisla 21 Oct 2026). */
export const PLAN_ORB: Record<string, { core: string; glow: string; ring?: string; layers: number; label: string }> = {
  // 16 Dec 2026 04:16 his word: locked colours, Basic = graphite and indigo (C), Pro = Hub navy with a clean blue line (B)
  // (src/lib/basic-pro-skin-pure.ts BASIC_PRO_ORB). History: Basic #3B82F6 / #60A5FA, Pro #8B5CF6 / #A78BFA until 16 Dec 2026.
  basic: { core: "#6366F1", glow: "#A5B4FC", layers: 1, label: "Basic" },
  pro: { core: "#3E7BFA", glow: "#8FB8FF", layers: 2, label: "Pro" },
  // 16 Dec 2026 his word: the approved Hub demo line colours (src/lib/business-skin-pure.ts BUSINESS_ORB; old gold and ruby kept there as history).
  business: { core: "#4a76c4", glow: "#8FB8FF", ring: "#FFAA46", layers: 3, label: "Business" },
  business_pro: { core: "#4a76c4", glow: "#8FB8FF", ring: "#FFAA46", layers: 4, label: "Business Pro" },
  // Business Premium (his 17 Dec 2026 02:34 word): Carbon and Copper (src/lib/premium-skin-pure.ts PREMIUM_ORB). The other plans above are untouched.
  business_premium: { core: "#CF7A45", glow: "#F2C2A0", ring: "#7E4022", layers: 5, label: "Business Premium" },
  // Business Max: its own sapphire ambient with a thin amber rim (the approved Max skin); before this it fell back to the Basic blue.
  business_max: { core: "#2F6FD0", glow: "#5FA8FF", ring: "#FFAA46", layers: 5, label: "Business Max" },
};

export function orbFor(plan: string | null | undefined) {
  const k = String(plan || "basic").toLowerCase().replace(/[\s-]+/g, "_");
  return PLAN_ORB[k] ?? PLAN_ORB.basic;
}

function webglOk(): boolean {
  try {
    const c = document.createElement("canvas");
    return !!(c.getContext("webgl2") || c.getContext("webgl"));
  } catch {
    return false;
  }
}

function measure(): FxTier {
  if (typeof window === "undefined") return "off";
  const nav = navigator as Navigator & { connection?: { saveData?: boolean }; deviceMemory?: number };
  if (nav.connection?.saveData) return "off";
  if (!webglOk()) return "off";
  const small = window.matchMedia("(max-width: 1023px)").matches;
  const coarse = window.matchMedia("(pointer: coarse)").matches;
  const weak = (nav.deviceMemory ?? 8) <= 2 || (navigator.hardwareConcurrency ?? 8) <= 2;
  return small || coarse || weak ? "lite" : "full";
}

/** Current FX tier; re-evaluates on resize/rotation and whenever Settings change. */
export function useFxTier(): FxTier {
  const exp = useExperience();
  const [tier, setTier] = useState<FxTier>("off");
  useEffect(() => {
    const run = () => setTier(measure());
    run();
    window.addEventListener("resize", run);
    return () => window.removeEventListener("resize", run);
  }, []);
  if (!exp.graphics || !exp.motionAllowed) return "off";
  return tier;
}
