/**
 * Business Max look switches (his 10 Dec 2026 20:12 order: the feature list of the Max look lives in Settings >
 * Appearance). Device-only, instant, no server round trip, same pattern as lib/experience.ts. Only a switched-off
 * item is painted on <html>; the default is everything on (the approved Max look). Pure helpers first, hook last.
 */
import { useCallback, useEffect, useState } from "react";

import { MAX_LOOK_ATTR } from "@/lib/max-skin-pure";

export type MaxLookKey = keyof typeof MAX_LOOK_ATTR;
export type MaxLook = Record<MaxLookKey, boolean>;

export const MAX_LOOK_KEY = "ax.maxlook.v1";
export const MAX_LOOK_KEYS: MaxLookKey[] = ["light", "glow", "tiles", "rail"];

/** The feature list shown in Settings > Appearance. Words only describe what the code really does. */
export const MAX_LOOK_FEATURES: { key: MaxLookKey; label: string; hint: string }[] = [
  {
    key: "light",
    label: "Running light on the top line",
    hint: "A thin light travels along the line under the top bar, from one end to the other.",
  },
  {
    key: "glow",
    label: "Sapphire glow",
    hint: "A slow, soft blue and violet glow drifts behind your workspace, with a thin amber rim at the bottom.",
  },
  {
    key: "tiles",
    label: "Coloured icon tiles",
    hint: "Each item in the side menu wears its own coloured tile so you find it at a glance.",
  },
  {
    key: "rail",
    label: "Sidebar light",
    hint: "A thin light travels up and down the edge of the side menu, from ice blue to sapphire to amber.",
  },
];

export function defaultMaxLook(): MaxLook {
  return { light: true, glow: true, tiles: true, rail: true };
}

/** Reads a stored value; anything that is not a clean boolean falls back to the approved default (on). */
export function parseMaxLook(raw: string | null | undefined): MaxLook {
  const base = defaultMaxLook();
  if (!raw) return base;
  try {
    const p = JSON.parse(raw) as Partial<Record<MaxLookKey, unknown>>;
    for (const k of MAX_LOOK_KEYS) if (typeof p?.[k] === "boolean") base[k] = p[k] as boolean;
  } catch {
    /* damaged value: keep the default */
  }
  return base;
}

export function readMaxLook(): MaxLook {
  if (typeof window === "undefined") return defaultMaxLook();
  try {
    return parseMaxLook(window.localStorage.getItem(MAX_LOOK_KEY));
  } catch {
    return defaultMaxLook();
  }
}

/** Paints (or clears) the switches on <html>. Only "off" is written, so an untouched account carries no attribute. */
export function paintMaxLook(look: MaxLook, el: HTMLElement = document.documentElement) {
  for (const k of MAX_LOOK_KEYS) {
    if (look[k]) el.removeAttribute(MAX_LOOK_ATTR[k]);
    else el.setAttribute(MAX_LOOK_ATTR[k], "off");
  }
}

export function clearMaxLook(el: HTMLElement = document.documentElement) {
  for (const k of MAX_LOOK_KEYS) el.removeAttribute(MAX_LOOK_ATTR[k]);
}

export function useMaxLook() {
  const [look, setLook] = useState<MaxLook>(() => readMaxLook());

  useEffect(() => {
    const sync = () => setLook(readMaxLook());
    sync();
    window.addEventListener("ax:maxlook", sync as EventListener);
    window.addEventListener("storage", sync);
    return () => {
      window.removeEventListener("ax:maxlook", sync as EventListener);
      window.removeEventListener("storage", sync);
    };
  }, []);

  const set = useCallback((patch: Partial<MaxLook>) => {
    const next = { ...readMaxLook(), ...patch };
    try {
      window.localStorage.setItem(MAX_LOOK_KEY, JSON.stringify(next));
    } catch {
      /* private mode: stays for this tab only */
    }
    paintMaxLook(next);
    window.dispatchEvent(new Event("ax:maxlook"));
    setLook(next);
  }, []);

  return { look, set };
}
