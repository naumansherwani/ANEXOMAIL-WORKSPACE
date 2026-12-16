/**
 * Business Premium look switch (his 17 Dec 2026 04:07 word, demo v5 approved): Settings > Appearance > Business Premium look >
 * Sidebar light. Device only, instant, no server round trip (the pattern of lib/max-look-prefs.ts). Default ON; only "off" is
 * painted on <html>, so an untouched account carries no attribute. Pure helpers first, hook last.
 */
import { useCallback, useEffect, useState } from "react";

import { PREMIUM_RAIL_LIGHT_ATTR } from "@/lib/premium-skin-pure";

export type PremiumLook = { railLight: boolean };
export const PREMIUM_LOOK_KEY = "ax.premiumlook.v1";
export const PREMIUM_LOOK_EVENT = "ax:premiumlook";

/** Words only describe what the code really does. */
export const PREMIUM_LOOK_FEATURES: { key: keyof PremiumLook; label: string; hint: string }[] = [
  {
    key: "railLight",
    label: "Sidebar light",
    hint: "A soft light travels along the edge of the side menu in champagne, copper, rose gold and bronze.",
  },
];

export function defaultPremiumLook(): PremiumLook {
  return { railLight: true };
}

/** A stored value that is not a clean boolean falls back to the approved default (on). */
export function parsePremiumLook(raw: string | null | undefined): PremiumLook {
  const base = defaultPremiumLook();
  if (!raw) return base;
  try {
    const p = JSON.parse(raw) as Partial<Record<keyof PremiumLook, unknown>>;
    if (typeof p?.railLight === "boolean") base.railLight = p.railLight;
  } catch {
    /* damaged value: keep the default */
  }
  return base;
}

export function readPremiumLook(): PremiumLook {
  if (typeof window === "undefined") return defaultPremiumLook();
  try {
    return parsePremiumLook(window.localStorage.getItem(PREMIUM_LOOK_KEY));
  } catch {
    return defaultPremiumLook();
  }
}

export function paintPremiumLook(look: PremiumLook, el: HTMLElement = document.documentElement) {
  if (look.railLight) el.removeAttribute(PREMIUM_RAIL_LIGHT_ATTR);
  else el.setAttribute(PREMIUM_RAIL_LIGHT_ATTR, "off");
}

export function clearPremiumLook(el: HTMLElement = document.documentElement) {
  el.removeAttribute(PREMIUM_RAIL_LIGHT_ATTR);
}

export function usePremiumLook() {
  const [look, setLook] = useState<PremiumLook>(() => readPremiumLook());
  useEffect(() => {
    const sync = () => setLook(readPremiumLook());
    sync();
    window.addEventListener(PREMIUM_LOOK_EVENT, sync as EventListener);
    window.addEventListener("storage", sync);
    return () => {
      window.removeEventListener(PREMIUM_LOOK_EVENT, sync as EventListener);
      window.removeEventListener("storage", sync);
    };
  }, []);
  const set = useCallback((patch: Partial<PremiumLook>) => {
    const next = { ...readPremiumLook(), ...patch };
    try {
      window.localStorage.setItem(PREMIUM_LOOK_KEY, JSON.stringify(next));
    } catch {
      /* private window: applies now, not kept */
    }
    paintPremiumLook(next);
    setLook(next);
    try {
      window.dispatchEvent(new Event(PREMIUM_LOOK_EVENT));
    } catch {
      /* ignore */
    }
  }, []);
  return { look, set };
}
