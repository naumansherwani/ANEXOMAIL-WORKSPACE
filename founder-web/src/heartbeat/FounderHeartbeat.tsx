import "./founder_heartbeat.css";
import { useEffect, useState } from "react";
import { heartbeat } from "./heartbeat_api";
import { dotWords, isStale, overallDot, parseHeartbeat, rowDot, STATE_WORDS, type Heartbeat } from "./heartbeat_pure";

/** One shared poll (every 4 s) for the card and the top-bar dot; the last good answer and its time are kept, so an answer older than 12 s turns stale instead of staying green. */
function useHeartbeat(): { h: Heartbeat | null; stale: boolean } {
  const [h, setH] = useState<Heartbeat | null>(null), [okAt, setOkAt] = useState<number | null>(null), [now, setNow] = useState(Date.now());
  useEffect(() => {
    let live = true;
    const go = () => heartbeat().then((x) => { if (!live) return; if (x) { setH(x); setOkAt(Date.now()); } setNow(Date.now()); });
    void go(); const t = setInterval(() => void go(), 4000); const c = setInterval(() => setNow(Date.now()), 2000);
    return () => { live = false; clearInterval(t); clearInterval(c); };
  }, []);
  return { h, stale: isStale(okAt, now) };
}
export { parseHeartbeat };
/** Systems page card: one row per service, same dot colours as the Trust pill. Unmeasured services say "No signal", never green. */
export function FounderHeartbeat() {
  const { h, stale } = useHeartbeat();
  return (
    <div className="fhb">
      <div className="fhb-head"><span><span className={`sdot ${overallDot(h, stale)}`} /> {dotWords(overallDot(h, stale))}</span></div>
      {h === null ? <p className="fhb-note" role="status">Data unavailable</p> : <ul className="fhb-list">{h.rows.map((r) => (
        <li key={r.service} className="fhb-row"><span className={`sdot ${rowDot(r, stale)}`} /><b>{r.label}</b><small>{stale ? "Old answer" : STATE_WORDS[r.state]}{!stale && r.latencyMs !== null && r.state !== "unknown" ? ` · ${r.latencyMs} ms` : ""}</small></li>))}</ul>}
      <p className="fhb-note">A result older than 12 seconds counts as no signal. The server measures the database, the answer signer, the HTTP/3 edge, the audit chain, mail in and out and the virus scanner where their address is set; anything else stays "No signal".</p>
    </div>
  );
}
/** Small dot for the top bar beside the Trust pill. */
export function HeartbeatDot() {
  const { h, stale } = useHeartbeat(); const d = overallDot(h, stale);
  return <span className="fhb-dot" role="img" aria-label={dotWords(d)} title={dotWords(d)}><span className={`sdot ${d}`} /></span>;
}
