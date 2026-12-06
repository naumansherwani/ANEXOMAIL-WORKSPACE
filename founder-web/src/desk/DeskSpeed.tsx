import { useEffect, useRef, useState } from "react";
import type { StreamState } from "./desk_stream_pure";
import type { SpeedView } from "./desk_speed_pure";
import { speedView } from "./desk_speed_pure";
/** The round trip number inside the Live verified chip (P2 T2). A screen reader hears a change only when the word moves between normal, slower and very slow (WCAG 4.1.3: status, no focus move). */
export function DeskSpeedNum({ state, rtt, view }: { state: StreamState; rtt: number | undefined; view?: SpeedView }) {
  const v = view ?? speedView(state, rtt);
  const [say, setSay] = useState(""), last = useRef("");
  const level = v.show ? v.level : "";
  useEffect(() => { if (v.show && last.current !== "" && last.current !== level) setSay(v.say); if (!v.show) { last.current = ""; setSay(""); } else last.current = level; }, [level, v.show]); // eslint-disable-line react-hooks/exhaustive-deps
  if (!v.show) return null;
  return <><em className="dsk-spd" data-q={v.level} tabIndex={0} aria-label={v.tip} title={v.tip}>{v.text}</em><span className="dsk-sr" role="status">{say}</span></>;
}
