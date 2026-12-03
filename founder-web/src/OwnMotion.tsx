import { useSyncExternalStore } from "react";
import { Switch } from "@/components/ui/switch";
import { OWN_PARTS, ownOff, setOwnOff, type OwnPart } from "./own_motion_pure";

const sub = (cb: () => void) => { window.addEventListener("own-motion-change", cb); return () => window.removeEventListener("own-motion-change", cb); };
function Row({ part, title, text }: { part: OwnPart; title: string; text: string }) {
  const off = useSyncExternalStore(sub, () => ownOff(part), () => false);
  return (<div className="setrow"><div><b>{title}</b><p className="dim">{text}</p></div><Switch checked={!off} aria-label={title} onCheckedChange={(v) => setOwnOff(part, !v)} /></div>);
}
/** Settings rows (this device): each moving part has its own switch, apart from Animations. Default on. */
export function OwnMotionSwitches() { return <>{OWN_PARTS.map((p) => <Row key={p.part} {...p} />)}</>; }
