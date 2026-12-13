/**
 * Phase 28 — Cross-Platform: connection awareness.
 *
 * Low-data mode: on 2g/slow-2g (or Save-Data), images and avatars stop
 * loading so a thread costs well under 50KB. Founder/user can pin the mode
 * on or off; "auto" follows the radio.
 */

import { useEffect, useState } from "react";

export type DataMode = "auto" | "low" | "full";

const KEY = "ax.data.mode";

type NavigatorConnection = {
  effectiveType?: string;
  saveData?: boolean;
  downlink?: number;
  addEventListener?: (t: string, fn: () => void) => void;
  removeEventListener?: (t: string, fn: () => void) => void;
};

function conn(): NavigatorConnection | undefined {
  if (typeof navigator === "undefined") return undefined;
  return (navigator as Navigator & { connection?: NavigatorConnection }).connection;
}

export function readDataMode(): DataMode {
  if (typeof window === "undefined") return "auto";
  const raw = window.localStorage.getItem(KEY);
  return raw === "low" || raw === "full" ? raw : "auto";
}

export function writeDataMode(mode: DataMode) {
  if (typeof window === "undefined") return;
  window.localStorage.setItem(KEY, mode);
  window.dispatchEvent(new Event("ax:data-mode"));
}

/**
 * The ONE rule for low-data mode (his 13 Dec 2026 order: the "Low data mode - images off" pop-up came back for six months and must never come back).
 *
 * ROOT CAUSE: the old rule also treated effectiveType "2g" or "slow-2g" as low data. effectiveType is only Chrome's ESTIMATE from recent round-trip
 * times, not the real network: on a fast laptop link it drops to "2g" for a moment (an idle tab, a UDP or QUIC hiccup, a busy server) and fires a `change`
 * event, so the chip popped up and went away by itself, whatever the link really was. Earlier fixes only hid the chip on some pages and the cause stayed.
 *
 * NOW: low data is ON only when the person asked for it: he pinned "low" himself, or his browser's own Save-Data setting is on (a deliberate choice, stable).
 * The radio estimate is never used. "full" always wins over Save-Data.
 */
export function resolveLowData(mode: DataMode, saveData: boolean): boolean {
  if (mode === "low") return true;
  if (mode === "full") return false;
  return saveData;
}

export type NetworkState = {
  online: boolean;
  effectiveType: string;
  saveData: boolean;
  /** Resolved answer — this is what UI should branch on. */
  lowData: boolean;
  mode: DataMode;
  setMode: (mode: DataMode) => void;
};

/** Client-only: reads live after hydration, never during SSR. */
export function useNetwork(): NetworkState {
  const [state, setState] = useState({
    online: true,
    effectiveType: "unknown",
    saveData: false,
    mode: "auto" as DataMode,
  });

  useEffect(() => {
    const read = () => {
      const c = conn();
      setState({
        online: navigator.onLine,
        effectiveType: c?.effectiveType ?? "unknown",
        saveData: Boolean(c?.saveData),
        mode: readDataMode(),
      });
    };
    read();
    const c = conn();
    c?.addEventListener?.("change", read);
    window.addEventListener("online", read);
    window.addEventListener("offline", read);
    window.addEventListener("ax:data-mode", read);
    return () => {
      c?.removeEventListener?.("change", read);
      window.removeEventListener("online", read);
      window.removeEventListener("offline", read);
      window.removeEventListener("ax:data-mode", read);
    };
  }, []);

  const lowData = resolveLowData(state.mode, state.saveData);

  return { ...state, lowData, setMode: writeDataMode };
}
