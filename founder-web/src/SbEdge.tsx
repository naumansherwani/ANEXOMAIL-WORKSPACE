import { useSyncExternalStore } from "react";
import { Switch } from "@/components/ui/switch";
import { sbEdgeOff, setSbEdgeOff } from "./sbedge_pure";

const sub = (cb: () => void) => { window.addEventListener("sbedge-change", cb); return () => window.removeEventListener("sbedge-change", cb); };

/** Settings row (this device): the light that travels along the sidebar edge. Default on. */
export function SbEdgeSwitch() {
  const off = useSyncExternalStore(sub, sbEdgeOff, () => false);
  return (
    <div className="setrow"><div><b>Sidebar edge light</b><p className="dim">The light that travels along the edge of the sidebar. Turn off for a still edge. This device only.</p></div>
      <Switch checked={!off} aria-label="Sidebar edge light" onCheckedChange={(v) => setSbEdgeOff(!v)} /></div>
  );
}
