import { useEffect, useState } from "react";
import { deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { COUNT_WORDS, headline, LOOK_KEYS, LOOK_WORDS, monthWords, MUST_BE_ZERO, NOT_YOURS, NOTE, parseBoard, share, STEP_TITLES, TREND_WORDS, waitsOn, type Board } from "./desk_movein_pure";

/** RESOLUTION HUB M5 (BL-HUB-MOVEIN, sidebar item Managed Move-In, R4-11 / B7), 21 Dec 2026, from the approved demo HUB-M5-MANAGED-MOVEIN-CARD-DEMO-21DEC.html.
 *  One read-only door; the Control Plane answer is signed and checked by the Desk, and the kernel verifies the whole reply in this browser (Rule 52, deskCall). A person who may not open a customer gets "This is for people who may open a customer";
 *  an answer that cannot be trusted (wrong shape or numbers that do not add up) shows "Data unavailable" and no number at all. Counts only: no company, address or mail. Ice-blue marks, no red. */
const CSS = `
.dmi{display:grid;gap:14px;margin-top:6px}.dmi-box{padding:14px 16px;border:1px solid var(--line);border-radius:14px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.dmi-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}.dmi small{color:var(--mute)}
.dmi-top{display:flex;flex-wrap:wrap;gap:18px;align-items:center}.dmi-n{font-size:44px;line-height:1}.dmi-sp{flex:1 1 11rem;min-width:0}
.dmi-stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(9.5rem,1fr));gap:10px;margin-top:12px}.dmi-stat{padding:10px 12px;border:1px solid var(--line);border-radius:12px;min-width:0}.dmi-stat b{display:block;font-size:24px}
.dmi-stat[data-hot=y]{border-color:#8FB8FF;box-shadow:0 0 0 1px rgba(143,184,255,.55),0 0 18px rgba(143,184,255,.22)}
.dmi-steps{list-style:none;margin:0;padding:0;display:grid;gap:8px}.dmi-step{display:grid;grid-template-columns:2rem minmax(0,1fr) auto auto;gap:10px;align-items:center;min-height:44px;padding:6px 12px;border:1px solid var(--line);border-radius:12px}
.dmi-num{width:28px;height:28px;border-radius:99px;display:grid;place-items:center;border:1px solid rgba(143,184,255,.5);font-size:12px}.dmi-who{font-size:11px;padding:2px 8px;border-radius:99px;border:1px solid var(--line);color:var(--mute);white-space:nowrap}
.dmi-who[data-w=customer]{border-color:rgba(255,170,70,.55);color:#FFC98A}.dmi-who[data-w=both]{border-color:rgba(255,170,70,.55)}
.dmi-slots{display:grid;grid-template-columns:repeat(auto-fit,minmax(7.5rem,1fr));gap:10px}.dmi-slot{padding:10px 12px;border:1px solid var(--line);border-radius:12px}.dmi-bar{height:8px;border-radius:99px;background:rgba(143,184,255,.14);overflow:hidden;margin-top:6px}.dmi-bar i{display:block;height:100%;background:#8FB8FF;border-radius:99px}
.dmi-list{list-style:none;margin:0;padding:0;display:grid;gap:10px}.dmi-s{padding:12px 14px;min-height:44px;border:1px solid var(--line);border-radius:12px;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:4px 12px;align-items:center}
.dmi-s[data-hot=y]{border-color:#8FB8FF;box-shadow:0 0 0 1px rgba(143,184,255,.55),0 0 18px rgba(143,184,255,.22)}
.dmi-go{display:inline-flex;align-items:center;min-height:44px;padding:0 18px;border-radius:12px;border:1px solid rgba(160,200,255,.5);background:rgba(120,170,255,.16);color:inherit;text-decoration:none;cursor:pointer;font:inherit}
@media (max-width:520px){.dmi-step{grid-template-columns:2rem minmax(0,1fr) auto}.dmi-step .dmi-who{grid-column:2}}`;

function Line({ v }: { v: (number | null)[] }) {
  const W = 160, H = 34, step = W / (v.length - 1), max = Math.max(1, ...v.map((n) => n ?? 0)), segs: string[] = []; let cur: string[] = [];
  v.forEach((n, i) => { if (n === null) { if (cur.length) segs.push(cur.join(" ")); cur = []; } else cur.push(`${(i * step).toFixed(1)},${(H - 3 - (n / max) * (H - 6)).toFixed(1)}`); }); if (cur.length) segs.push(cur.join(" "));
  return <svg viewBox={`0 0 ${W} ${H}`} width="100%" height={H} role="img" aria-label="Open moves over the last 24 hours; gaps mean nobody had this screen open that hour" preserveAspectRatio="none">
    {segs.map((p, i) => (p.includes(" ") ? <polyline key={i} points={p} fill="none" stroke="#8FB8FF" strokeWidth="1.6" strokeLinejoin="round" strokeLinecap="round" /> : <circle key={i} cx={p.split(",")[0]} cy={p.split(",")[1]} r="1.8" fill="#8FB8FF" />))}
  </svg>;
}
const WHO: Record<string, string> = { us: "us", customer: "customer", both: "us and customer", "": "" };

export function DeskMoveIn({ openConsent }: { openConsent?: () => void }) {
  const [v, setV] = useState<Board | null>(null), [bad, setBad] = useState(false), [no, setNo] = useState(false);
  useEffect(() => {
    let live = true;
    const go = () => deskCall("POST", "/desk/v1/movein/board", {}).then((r) => {
      if (!live) return;
      if (r.status === 403) { setNo(true); setV(null); setBad(false); return; }
      const p = r.status === 200 ? parseBoard(r.json) : null; setNo(false); if (p) { setV(p); setBad(false); } else { setV(null); setBad(true); }
    }, () => { if (live) { setV(null); setBad(true); } });
    void go(); const t = setInterval(() => void go(), 60000);
    return () => { live = false; clearInterval(t); };
  }, []);
  const d = v?.d;
  return (
    <div className="dmi"><style>{CSS}</style>
      {no && <section className="dmi-box"><p style={{ margin: 0 }}><b>{NOT_YOURS}</b> The Move-In counts are shown only to people who may open a customer.</p></section>}
      {!no && bad && <section className="dmi-box"><p role="status" style={{ margin: 0 }}><b>{UNAVAILABLE_TEXT}</b> The numbers could not be verified, so none are shown.</p></section>}
      {!no && !bad && v === null && <section className="dmi-box"><small>Loading…</small></section>}
      {v && d && <>
        <section className="dmi-box"><h3>Every company we are moving</h3>
          <div className="dmi-top"><span className="dmi-n">{d.open_moves}</span><span>{headline(d)}<br /><small>{TREND_WORDS[v.trend]} · {d.handed_over} handed over · updated {d.generated_at.slice(11, 16)} UTC</small></span>
            <div className="dmi-sp"><Line v={v.spark} /><small>Last 24 hours</small></div></div>
          <div className="dmi-stats">{COUNT_WORDS.map((c) => (
            <div key={c.key} className="dmi-stat" data-hot={c.key === "stuck_ours_24h" && d[c.key] > 0 ? "y" : "n"}><b>{d[c.key]}</b><span>{c.label}</span><br /><small>{c.hint}</small></div>))}</div>
        </section>
        <section className="dmi-box"><h3>Where the moves are · 11 steps</h3>
          <ol className="dmi-steps">{d.steps.slice(1).map((s) => { const w = s.step === 11 ? "" : waitsOn(s); return (
            <li key={s.step} className="dmi-step"><span className="dmi-num" aria-hidden="true">{s.step}</span><span>{STEP_TITLES[s.step]}</span>{s.step === 11 ? <span className="dmi-who">done</span> : w ? <span className="dmi-who" data-w={w}>{WHO[w]}</span> : <span />}<b>{s.count}</b></li>); })}</ol>
          <p style={{ margin: "10px 0 0" }}><small>Step 0 (on hold) is counted apart: <b>{d.steps[0].count}</b>. Cancelled moves are not counted.</small></p>
        </section>
        <section className="dmi-box"><h3>Move slots · next 6 months</h3>
          <div className="dmi-slots">{d.slots.map((s) => (
            <div key={s.month} className="dmi-slot"><small>{monthWords(s.month)}</small><br /><b>{s.booked}</b> <small>of {s.total} booked</small><span className="dmi-bar" aria-hidden="true"><i style={{ width: `${share(s.booked, s.total)}%` }} /></span></div>))}</div>
          <p style={{ margin: "8px 0 0" }}><small>The total of each month is set in the database; this card only reads it.</small></p>
        </section>
        <section className="dmi-box"><h3>Needs a look</h3>
          <ul className="dmi-list">{LOOK_KEYS.map((k) => (
            <li key={k} className="dmi-s" data-hot={d.look[k] > 0 ? "y" : "n"}><span><b>{LOOK_WORDS[k]}</b>{MUST_BE_ZERO.includes(k) && <><br /><small>Must always be 0</small></>}</span><b>{d.look[k]}</b></li>))}</ul>
        </section>
        <section className="dmi-box"><h3>Look inside one move</h3>
          <p style={{ margin: "0 0 10px" }}>This card never names a company. To open one move, send a request with a case number; the customer approves it with their passkey, access ends by itself, and every look is one line on that company's own record.</p>
          {openConsent && <button type="button" className="dmi-go" onClick={openConsent}>Open Customer data access</button>}
          <p style={{ margin: "10px 0 0" }}><small>{NOTE}</small></p>
        </section></>}
    </div>
  );
}
