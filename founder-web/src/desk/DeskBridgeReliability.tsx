import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import type { Nav } from "./DeskNav";
import * as P from "./desk_reliability_pure";
import { PeerPanel, PeerSeal, usePeers } from "./DeskBridgePeers";

/** ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 6 step 1 U11 (9 Dec 2026): the RELIABILITY tab of the Executive Command link.
 *  ONE code for 390 / 820 / 1200+ (fluid grids, 44 px targets, no sideways scroll). Every answer is kernel-verified through deskCall (Rule 52: Ed25519 AND ML-DSA-65); a bad answer shows "Data unavailable" and keeps nothing.
 *  ONE-WAY LAW: this tab only READS. Nothing here calls Executive Command. All words, numbers and rules live in desk_reliability_pure.ts (a number built from too few rows is shown as "Too few to show", never as zero). */
const CSS = `
.drl{display:grid;gap:12px;margin-top:6px}.drl *{box-sizing:border-box}.drl-box{padding:14px 16px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0;overflow-wrap:anywhere;position:relative;overflow:hidden}
@media(prefers-reduced-motion:no-preference){.drl-box::before{content:"";position:absolute;left:-30%;top:0;width:30%;height:1px;background:linear-gradient(90deg,transparent,#8FB8FF,#a78bfa,transparent);animation:drlrun 7s linear infinite}}@keyframes drlrun{to{left:100%}}
:root[data-hub-motion="reduced"] .drl-box::before{animation:none}
.drl h3.drl-h3{margin:0;font-size:12px;letter-spacing:.12em;text-transform:uppercase;color:var(--mute);font-weight:600}
.drl-head{display:flex;flex-wrap:wrap;gap:10px 14px;align-items:flex-end;justify-content:space-between}.drl-head h1{font-size:26px;margin:0;font-weight:600;background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent;width:fit-content}.drl-head p{margin:2px 0 12px;color:var(--mute);font-size:13.5px;max-width:62ch}
.drl-tools{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.drl-pill{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;flex:none;padding:3px 10px;border-radius:999px;font-size:12px;border:1px solid var(--line);min-height:26px}
.drl-pill[data-t="blue"]{color:#8FB8FF;border-color:rgba(143,184,255,.5)}.drl-pill[data-t="red"]{color:#ff9aa6;border-color:rgba(255,154,166,.45)}
.drl-pill[data-t="amber"]{color:#e6c36a;border-color:rgba(230,195,106,.45)}.drl-pill[data-t="violet"]{color:#c9b6ff;border-color:rgba(167,139,250,.5)}.drl-pill[data-t="mute"]{color:var(--mute)}
.drl-btn,.drl-seg button{min-height:44px;padding:0 14px;border-radius:10px;border:1px solid var(--line);background:transparent;color:inherit;font:inherit;font-size:13.5px;cursor:pointer}
.drl-btn{border-color:rgba(143,184,255,.5);background:rgba(143,184,255,.12)}.drl-btn:disabled{opacity:.5;cursor:default}.drl-btn.alt{background:transparent;border-color:var(--line);color:var(--mute)}
.drl-seg{display:inline-flex;flex-wrap:wrap;max-width:100%;border:1px solid var(--line);border-radius:10px;overflow:hidden}.drl-seg button{border:0;border-radius:0;color:var(--mute);white-space:nowrap}.drl-seg button[aria-pressed="true"]{background:linear-gradient(180deg,#1b3157,#14264a);color:inherit}
.drl-live{display:inline-flex;align-items:center;gap:8px;min-height:44px;padding:0 14px;border-radius:999px;border:1px solid rgba(143,184,255,.4);font-size:13px}.drl-live i{width:8px;height:8px;border-radius:50%;background:#6FA6F2;box-shadow:0 0 8px #6FA6F2}.drl-live[data-on="1"] i{animation:drlp 1.6s ease-in-out infinite}
:root[data-hub-motion="reduced"] .drl-live i{animation:none}@keyframes drlp{50%{opacity:.35}}
.drl-tiles{display:grid;gap:10px;grid-template-columns:repeat(auto-fit,minmax(min(100%,11rem),1fr))}.drl-tile b{font-size:24px;display:block;line-height:1.15;font-weight:700}.drl-tile span{font-size:12px;color:var(--mute)}.drl-tile small{display:block;font-size:11.5px;color:var(--mute);margin-top:2px}
.drl-tile[data-t="red"] b{color:#ff9aa6}.drl-tile[data-t="amber"] b{color:#e6c36a}.drl-tile[data-t="mute"] b{font-size:15px;color:var(--mute);font-weight:600;padding:5px 0}
.drl-g2{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:12px}@media(max-width:860px){.drl-g2{grid-template-columns:minmax(0,1fr)}}
.drl-hd{display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px}
.drl-dates{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.drl input[type="datetime-local"]{min-height:44px;padding:0 14px;border-radius:12px;border:1px solid var(--line);background:rgba(6,11,25,.55);color:inherit;font:inherit;min-width:0;max-width:100%;color-scheme:dark}
.drl-sw{display:inline-flex;gap:10px;align-items:center;min-height:44px;cursor:pointer;flex:none;white-space:nowrap;font-size:13px;color:var(--mute)}.drl-sw input{width:26px;height:26px;min-height:0;padding:0;accent-color:#6FA6F2;color-scheme:dark}
.drl-big{font-size:20px;font-weight:650;margin:0 0 4px}.drl-note{color:var(--mute);font-size:13px;line-height:1.6;margin:2px 0 0}.drl-foot{color:var(--mute);font-size:12.5px;margin:2px 0 0}
.drl-bar{position:relative;height:10px;border-radius:999px;background:rgba(143,184,255,.12);overflow:hidden;margin:10px 0 4px}.drl-bar i{position:absolute;left:0;top:0;bottom:0;border-radius:999px;background:#6FA6F2}.drl-bar[data-t="amber"] i{background:#e6c36a}.drl-bar[data-t="red"] i{background:#ff9aa6}
.drl-plot{position:relative;height:120px;display:flex;align-items:flex-end;gap:2px;margin-top:6px}.drl-plot>span{flex:1 1 0;min-width:0;display:flex;flex-direction:column;justify-content:flex-end;height:100%;position:relative}
.drl-plot i{display:block;width:100%}.drl-plot i.a{background:rgba(111,166,242,.55);border-radius:2px 2px 0 0}.drl-plot i.r{background:#ff9aa6}.drl-plot>span[data-over="1"]{box-shadow:0 3px 0 #ff9aa6;border-radius:2px}
.drl-plot>span[data-u="1"]::after{content:"";position:absolute;top:-2px;left:50%;width:8px;height:8px;margin-left:-4px;background:#a78bfa;transform:rotate(45deg);border-radius:1px}
.drl-plot2{display:flex;align-items:flex-end;gap:2px;height:56px;margin-top:10px}.drl-plot2>span{flex:1 1 0;min-width:0;display:flex;align-items:flex-end;height:100%}.drl-plot2 i{display:block;width:100%;background:rgba(143,184,255,.55);border-radius:2px 2px 0 0}.drl-plot2>span[data-u="1"] i{background:#a78bfa}.drl-plot2>span[data-n="1"]{border-bottom:1px dashed rgba(138,147,166,.5)}
.drl-lab{display:flex;justify-content:space-between;color:var(--mute);font-size:11px;margin-top:4px}.drl-leg{display:flex;flex-wrap:wrap;gap:6px 14px;color:var(--mute);font-size:12px;margin-top:6px}.drl-leg i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:5px;vertical-align:-1px}
.drl-leg i.d{transform:rotate(45deg);width:8px;height:8px;background:#a78bfa}
.drl-row{display:grid;grid-template-columns:minmax(0,1fr) auto auto;gap:8px 14px;align-items:center;min-height:44px;border-top:1px solid var(--line);font-size:13.5px}.drl-row:first-of-type{border-top:0}.drl-row.h{color:var(--mute);font-size:12px;min-height:30px}.drl-row b{font-weight:600}.drl-row span:not(:first-child){text-align:right;white-space:nowrap}
.drl-prow{display:grid;grid-template-columns:minmax(7rem,1.2fr) repeat(4,minmax(0,1fr));gap:8px 12px;align-items:center;min-height:44px;border-top:1px solid var(--line);font-size:13.5px}.drl-prow:first-of-type{border-top:0}.drl-prow.h{color:var(--mute);font-size:12px;min-height:30px}
@media(max-width:620px){.drl-prow{grid-template-columns:minmax(0,1fr) minmax(0,1fr)}.drl-prow.h{display:none}.drl-prow>span:first-child{grid-column:1/-1;font-weight:600}.drl-prow>span[data-k]::before{content:attr(data-k) ": ";color:var(--mute)}}
.drl-tbl{overflow-x:auto;max-height:340px;overflow-y:auto}.drl-tbl table{border-collapse:collapse;width:100%;font-size:13px}.drl-tbl th,.drl-tbl td{text-align:left;padding:8px 10px;border-top:1px solid var(--line);white-space:nowrap}.drl-tbl th{color:var(--mute);font-weight:600;position:sticky;top:0;background:#0d1a36}
.drl summary{min-height:44px;display:flex;align-items:center;cursor:pointer;color:var(--mute);font-size:13px}
.drl code{font-family:ui-monospace,SFMono-Regular,Menlo,monospace;font-size:12.5px;overflow-wrap:anywhere}
.drl button:focus-visible,.drl input:focus-visible,.drl summary:focus-visible{outline:2px solid #8FB8FF;outline-offset:2px}
.drl-toast{position:fixed;right:16px;bottom:16px;z-index:40;max-width:calc(100vw - 32px);background:#0d1a36;border:1px solid rgba(143,184,255,.5);border-radius:12px;padding:10px 14px;font-size:13.5px}
`;
const POLL_MS = 60000;
const dateInput = (ms: number): string => { const d = new Date(ms - new Date(ms).getTimezoneOffset() * 60000); return d.toISOString().slice(0, 16); };
const store = (): Storage | null => { try { return window.localStorage; } catch { return null; } };
const KEY = "desk.reliability.window";

export function DeskBridgeReliability({ nav }: { nav?: Nav }) {
  void nav;
  const [v, setV] = useState<P.View | null>(null), [bad, setBad] = useState<string | null>(null), [live, setLive] = useState(true), [utc, setUtc] = useState(false);
  const [win, setWin] = useState<P.WindowId>(() => { try { const s = store()?.getItem(KEY); return s === "30d" || s === "90d" ? s : "24h"; } catch { return "24h"; } });
  const [test, setTest] = useState(false), [asOf, setAsOf] = useState<number | null>(null), [pick, setPick] = useState(""), [msg, setMsg] = useState(""), [busy, setBusy] = useState(false);
  const seq = useRef(0), inflight = useRef(false), again = useRef(false);
  const peers = usePeers(win, test, asOf === null, live);

  const body = useMemo(() => P.requestBody(win, test, asOf, Date.now()), [win, test, asOf]);
  const load = useCallback(async () => {
    if (!body) return;
    if (inflight.current) { again.current = true; return; }   // the Hub allows one call at a time for each person: never two at once
    inflight.current = true; const mine = ++seq.current; setBusy(true);
    try {
      const r = await deskCall("POST", "/desk/v1/bridge/reliability", body); if (mine !== seq.current) return;
      const p = r.status === 200 ? P.parseReliability(r.json) : null;
      if (p) { setV(p); setBad(null); setMsg(""); }
      else if (r.status === 429) setMsg(P.errorWords(429));          // keep what is on screen, it is still true
      else { setV(null); setBad(P.errorWords(r.status === 403 ? 403 : 503)); }
    } catch { if (mine === seq.current) { setV(null); setBad(P.errorWords(503)); } }
    finally { inflight.current = false; setBusy(false); if (again.current) { again.current = false; void load(); } }
  }, [body]);
  useEffect(() => { void load(); }, [load]);
  useEffect(() => { if (!live || asOf !== null) return; const t = window.setInterval(() => void load(), POLL_MS); return () => window.clearInterval(t); }, [live, asOf, load]);
  useEffect(() => { if (!msg) return; const t = window.setTimeout(() => setMsg(""), 6000); return () => window.clearTimeout(t); }, [msg]);
  useEffect(() => { const k = (e: KeyboardEvent) => { const t = e.target as HTMLElement | null; if (t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.tagName === "SELECT" || t.isContentEditable)) return; if (e.ctrlKey || e.metaKey || e.altKey) return; if (e.key === "p" || e.key === "P") setLive((x) => !x); }; window.addEventListener("keydown", k); return () => window.removeEventListener("keydown", k); }, []);
  const choose = (w: P.WindowId) => { setWin(w); try { store()?.setItem(KEY, w); } catch { /* the browser refused storage: the choice lasts until the page closes */ } };
  const openMoment = () => { const t = Date.parse(pick); if (!Number.isFinite(t)) { setMsg("Pick a date and time first."); return; } if (P.requestBody(win, test, t, Date.now()) === null) { setMsg(`Pick a moment in the last ${P.AS_OF_MAX_DAYS} days.`); return; } setAsOf(t); };

  const tiles = useMemo(() => (v ? P.tilesView(v) : []), [v]);
  const chart = useMemo(() => (v ? P.chartBars(v, utc) : null), [v, utc]);
  const p95 = useMemo(() => (v ? P.p95Bars(v) : []), [v]);
  const clock = v?.now ?? Date.now();
  const nowIn = dateInput(clock);

  return (
    <div className="drl"><style>{CSS}</style>
      <div className="drl-head">
        <div><h1>{P.HEAD.title}</h1><p>{P.HEAD.line}</p></div>
        <div className="drl-tools">
          <span className="drl-live" role="status" data-on={live && asOf === null ? "1" : "0"}><i aria-hidden="true" /><span>{asOf !== null ? "Past moment" : live ? "Live" : "Paused"}</span></span>
          <button type="button" className="drl-btn alt" aria-keyshortcuts="P" disabled={asOf !== null} onClick={() => setLive(!live)}>{live ? "Pause" : "Resume"}</button>
          <button type="button" className="drl-btn alt" disabled={busy} onClick={() => { void load(); peers.reload(); }}>{busy ? "Refreshing…" : "Refresh"}</button>
          <div className="drl-seg" role="group" aria-label="Time shown as">{[{ id: false, label: "Local" }, { id: true, label: "UTC" }].map((m) => <button key={String(m.id)} type="button" aria-pressed={utc === m.id} onClick={() => setUtc(m.id)}>{m.label}</button>)}</div>
        </div>
      </div>
      <div className="drl-dates">
        <div className="drl-seg" role="group" aria-label="Window">{P.WINDOWS.map((w) => <button key={w.id} type="button" aria-pressed={win === w.id} title={w.note} onClick={() => choose(w.id)}>{w.label}</button>)}</div>
        <label className="drl-sw"><input type="checkbox" checked={test} onChange={(e) => setTest(e.target.checked)} /><span>Include test lines</span></label>
        <input type="datetime-local" aria-label="Open this screen as it stood at" value={pick} min={dateInput(clock - P.AS_OF_MAX_DAYS * 86400000)} max={nowIn} onChange={(e) => setPick(e.target.value)} />
        <button type="button" className="drl-btn" onClick={openMoment}>Open this moment</button>
        {asOf !== null && <button type="button" className="drl-btn alt" onClick={() => { setAsOf(null); setPick(""); }}>Back to now</button>}
      </div>
      {asOf !== null && <p role="status" className="drl-box">Showing the link as it stood at <b>{P.fmtMoment(asOf, utc)}</b>. Numbers are counted from the signed record up to that moment. Live updates are off.</p>}
      {bad && <p role="alert" className="drl-box">{bad}</p>}
      {!v && !bad && <p role="status">Loading…</p>}
      {v && chart && <>
        <PeerPanel a={peers} asOf={asOf} />
        <div className="drl-tiles">{tiles.map((t) => <div key={t.id} className="drl-box drl-tile" data-t={t.tone}><b>{t.value}</b><span>{t.label}</span><small>{t.note}</small></div>)}</div>
        <div className="drl-g2">
          <section className="drl-box" aria-label="Refusal limit"><div className="drl-hd"><h3 className="drl-h3">Refusal limit ({P.LIMIT_PCT} in 100)</h3>{v.success.band && <span className="drl-pill" data-t={P.BAND_WORDS[v.success.band].tone}>{P.BAND_WORDS[v.success.band].label}</span>}</div>
            <p className="drl-big">{P.successLines(v).head}</p>
            <div className="drl-bar" data-t={v.success.band ? P.BAND_WORDS[v.success.band].tone : "mute"} role="img" aria-label={v.success.limitUsed === null ? P.TOO_FEW : `${Math.round(Math.min(v.success.limitUsed, 1) * 100)} percent of the limit used`}><i style={{ width: `${v.success.limitUsed === null ? 0 : Math.min(100, Math.round(v.success.limitUsed * 100))}%` }} /></div>
            <p className="drl-note">{v.success.limitUsed === null ? P.successLines(v).note : `${Math.round(v.success.limitUsed * 100)}% of the limit used. ${P.successLines(v).range}. ${P.successLines(v).note}`}</p>
            <p className="drl-note">{P.requestLine(v)}</p><p className="drl-note">{P.attemptsLine(v)}</p></section>
          <section className="drl-box" aria-label="Speed"><div className="drl-hd"><h3 className="drl-h3">Speed</h3><span className="drl-pill" data-t="mute">{P.fmtCount(v.lag.n)} accepted</span></div>
            <div className="drl-row h"><span>Measured as</span><span>Delay on the way</span><span>Hub answer</span></div>
            {P.latencyRows(v).map((r) => <div key={r.label} className="drl-row"><span>{r.label}</span><b>{r.lag}</b><b>{r.answer}</b></div>)}
            {P.latencyNotes(v).map((n) => <p key={n} className="drl-note">{n}</p>)}</section>
        </div>
        <section className="drl-box" aria-label="History"><div className="drl-hd"><h3 className="drl-h3">History · {P.WINDOWS.find((w) => w.id === v.window.name)?.label}</h3><span className="drl-pill" data-t={v.overLimitBuckets > 0 ? "red" : "blue"}>{chart.limitNote}</span></div>
          <div className="drl-plot" role="img" aria-label={P.chartLabel(v)}>{chart.bars.map((b) => <span key={b.t} title={b.title} data-over={b.over ? "1" : "0"} data-u={b.unusual ? "1" : "0"}><i className="r" style={{ height: `${b.refusedH}%` }} /><i className="a" style={{ height: `${b.arrivedH}%` }} /></span>)}</div>
          <div className="drl-plot2" aria-hidden="true">{p95.map((b) => <span key={b.t} data-u={b.unusual ? "1" : "0"} data-n={b.has ? "0" : "1"}><i style={{ height: `${b.h}%` }} /></span>)}</div>
          <div className="drl-lab"><span>{P.fmtBucket(v.history[0].t, v.window.bucketS, utc)}</span><span>{P.fmtBucket(v.history[v.history.length - 1].t, v.window.bucketS, utc)}</span></div>
          <div className="drl-leg"><span><i style={{ background: "rgba(111,166,242,.55)" }} />Accepted</span><span><i style={{ background: "#ff9aa6" }} />Refused</span><span><i style={{ height: 3, marginTop: 7, background: "#ff9aa6" }} />Over the limit</span><span><i className="d" />Unusual for this window</span><span>Lower row: slow end (p95); dashed = too few to show</span></div>
          <p className="drl-note">{P.unusualLine(v)}</p>
          <details><summary>Show the numbers as a table</summary><div className="drl-tbl"><table><thead><tr><th>When</th><th>Arrived</th><th>Refused</th><th>Refusal rate</th><th>Slow end (p95)</th><th>Note</th></tr></thead><tbody>{P.tableRows(v, utc).map((r) => <tr key={r.when}><td>{r.when}</td><td>{r.arrived}</td><td>{r.refused}</td><td>{r.rate}</td><td>{r.p95}</td><td>{r.mark}</td></tr>)}</tbody></table></div></details></section>
        <div className="drl-g2">
          <section className="drl-box" aria-label="Signatures"><div className="drl-hd"><h3 className="drl-h3">Both signatures</h3><span className="drl-pill" data-t={P.hybridView(v).tone}>{P.hybridView(v).label}</span></div>
            <p className="drl-note">{P.hybridView(v).note}</p>
            {P.hybridView(v).rows.map((r) => <div key={r.label} className="drl-row"><span>{r.label}</span><b>{P.fmtCount(r.n)}</b><span /></div>)}
            <p className="drl-foot">Pair checked: <code>{v.hybrid.alg}</code></p></section>
          <section className="drl-box" aria-label="Why messages were refused"><div className="drl-hd"><h3 className="drl-h3">Why messages were refused</h3><span className="drl-pill" data-t="mute">{P.fmtCount(v.success.refused)} refused</span></div>
            {v.reasons.length === 0 ? <p className="drl-note">Nothing was refused in this window.</p> : P.reasonRows(v).map((r) => <div key={r.why} className="drl-row"><span>{r.label}</span><b>{P.fmtCount(r.n)}</b><span>{r.share}</span></div>)}</section>
        </div>
        <section className="drl-box" aria-label="Per request type"><div className="drl-hd"><h3 className="drl-h3">By kind of request</h3></div>
          <div className="drl-prow h"><span>Kind</span><span>Arrived</span><span>Got through</span><span>Typical delay</span><span>Slow end</span></div>
          {P.purposeRows(v).map((r) => <div key={r.id} className="drl-prow"><span>{r.label}</span><span data-k="Arrived">{P.fmtCount(r.arrived)}</span><span data-k="Got through">{r.success}</span><span data-k="Typical delay">{r.p50}</span><span data-k="Slow end">{r.p95}</span></div>)}
          <p className="drl-note">Tries per request: Escalation {P.purposeRows(v)[1].tries}; Daily glance {P.purposeRows(v)[0].tries}. One average never hides a slow door, so each kind is counted on its own.</p></section>
        <div className="drl-g2">
          <section className="drl-box" aria-label="Saved days"><div className="drl-hd"><h3 className="drl-h3">Saved days and their proof</h3><span className="drl-pill" data-t={P.frozenView(v).tone}>{P.frozenView(v).state}</span></div>
            {P.frozenView(v).lines.map((l) => <p key={l} className="drl-note">{l}</p>)}
            <p className="drl-foot">Head of the saved days: <code title={v.frozen.head}>{P.shortHead(v.frozen.head)}</code></p>
            <button type="button" className="drl-btn alt" onClick={() => { void (async () => { try { await navigator.clipboard.writeText(v.frozen.head); setMsg("Head copied."); } catch { setMsg("The browser did not allow copying. Select the text and copy it yourself."); } })(); }}>Copy head</button></section>
          <section className="drl-box" aria-label="Data quality"><div className="drl-hd"><h3 className="drl-h3">Data quality</h3><span className="drl-pill" data-t={v.quality.clean ? "blue" : "amber"}>{v.quality.clean ? "Clean" : "Check"}</span></div>
            {P.qualityLines(v).map((l) => <p key={l} className="drl-note">{l}</p>)}
            {P.NOTES.map((n) => <p key={n} className="drl-note">{n}</p>)}</section>
        </div>
        <PeerSeal a={peers} asOf={asOf} utc={utc} />
        <p className="drl-foot">{P.FOOT} Keys: P pauses live.</p>
      </>}
      {msg && <div role="status" className="drl-toast">{msg}</div>}
    </div>
  );
}
