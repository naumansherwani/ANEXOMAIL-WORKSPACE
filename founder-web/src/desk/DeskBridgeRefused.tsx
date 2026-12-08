import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import type { Nav } from "./DeskNav";
import * as P from "./desk_refused_pure";

/** ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 5 U10 (8 Dec 2026): the REFUSED CROSSINGS screen = demo V3 as real code.
 *  ONE code for 390 / 820 / 1200+ (fluid grids, 44 px targets, no sideways scroll). Every answer is kernel-verified through deskCall (Rule 52); a bad answer shows "Data unavailable" and keeps nothing.
 *  ONE-WAY LAW: this screen only READS (and marks a problem seen, and checks the record). There is no send-again button and nothing here ever calls Executive Command. All words, states, filters and exports live in desk_refused_pure.ts. */
const CSS = `
.drf{display:grid;gap:16px;margin-top:6px}.drf *{box-sizing:border-box}.drf-box{padding:16px 18px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.drf-box h3,.drf h3.drf-h{margin:0 0 10px;font-size:12px;letter-spacing:.12em;text-transform:uppercase;color:var(--mute);font-weight:600}
.drf-head{display:flex;flex-wrap:wrap;gap:10px 14px;align-items:center;justify-content:space-between}.drf-head p{margin:4px 0 0;color:var(--mute);max-width:46rem;line-height:1.5}.drf-tools{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.drf-pill{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;flex:none;padding:3px 11px;border-radius:999px;font-size:12px;border:1px solid var(--line);min-height:28px}
.drf-pill[data-t="blue"]{background:rgba(143,184,255,.14);color:#9fc2ff;border-color:rgba(143,184,255,.35)}.drf-pill[data-t="red"]{background:rgba(255,107,122,.14);color:#ff9aa6;border-color:rgba(255,107,122,.35)}
.drf-pill[data-t="amber"]{background:rgba(230,184,79,.14);color:#e6c36a;border-color:rgba(230,184,79,.35)}.drf-pill[data-t="violet"]{background:rgba(109,91,208,.2);color:#b7a8ff;border-color:rgba(109,91,208,.5)}.drf-pill[data-t="mute"]{color:var(--mute)}
.drf-btn,.drf-seg button,.drf-chip,.drf-tab,.drf-live{min-height:44px;padding:0 16px;border-radius:12px;border:1px solid var(--line);background:transparent;color:inherit;font:inherit;cursor:pointer}
.drf-btn{border-color:rgba(160,200,255,.5);background:rgba(120,170,255,.16)}.drf-btn:disabled{opacity:.5;cursor:default}.drf-btn.alt{background:transparent;border-color:var(--line)}
.drf-seg{display:inline-flex;border:1px solid var(--line);border-radius:12px;overflow:hidden}.drf-seg button{border:0;border-radius:0}.drf-seg button[aria-pressed="true"],.drf-chip[aria-pressed="true"]{background:rgba(143,184,255,.18);border-color:#8FB8FF}
.drf-chip{border-radius:999px}.drf-live{display:inline-flex;align-items:center;gap:8px;border-radius:999px}.drf-live i{width:8px;height:8px;border-radius:50%;background:#8FB8FF;box-shadow:0 0 0 0 rgba(143,184,255,.6)}.drf-live[data-on="1"] i{animation:drfp 1.8s infinite}
:root[data-hub-motion="reduced"] .drf-live i{animation:none}@keyframes drfp{70%{box-shadow:0 0 0 7px rgba(143,184,255,0)}100%{box-shadow:0 0 0 0 rgba(143,184,255,0)}}
.drf-menu{position:relative}.drf-pop{position:absolute;right:0;top:calc(100% + 6px);z-index:30;min-width:16rem;max-width:calc(100vw - 32px);padding:6px;border:1px solid var(--line);border-radius:14px;background:#0f1530;box-shadow:0 20px 40px rgba(0,0,0,.45);display:grid}
.drf-pop button{min-height:44px;text-align:left;padding:0 12px;border:0;border-radius:10px;background:transparent;color:inherit;font:inherit;cursor:pointer}.drf-pop button:hover{background:rgba(143,184,255,.12)}
.drf-tiles{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,11rem),1fr))}.drf-tile{padding:14px 16px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0}
.drf-tile small{display:block;color:var(--mute)}.drf-tile b{display:block;font-size:26px;font-weight:300;letter-spacing:-.01em;margin:4px 0}.drf-tile[data-t="red"] small:last-child{color:#ff9aa6}.drf-tile[data-t="amber"] small:last-child{color:#e6c36a}
.drf-chart{display:grid;grid-template-columns:minmax(0,1fr);gap:8px}.drf-plot{position:relative;height:150px;display:flex;align-items:flex-end;gap:2px;border-bottom:1px solid var(--line)}.drf-plot>span{flex:1 1 0;min-width:0;display:flex;flex-direction:column;justify-content:flex-end;height:100%}
.drf-plot i{display:block;width:100%}.drf-plot i.a{background:#4a76c4;border-radius:3px 3px 0 0}.drf-plot i.r{background:#ff9aa6;border-radius:3px 3px 0 0}.drf-svg{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}
.drf-lab{display:flex;justify-content:space-between;color:var(--mute);font-size:12px}.drf-leg{display:flex;flex-wrap:wrap;gap:6px 14px;color:var(--mute);font-size:12px}.drf-leg i{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:6px}
.drf-dates{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.drf input,.drf select{min-height:44px;padding:10px 12px;border-radius:12px;border:1px solid var(--line);background:var(--glass);color:inherit;font:inherit;min-width:0;max-width:100%}
.drf-alerts{display:grid;gap:10px;grid-template-columns:repeat(auto-fit,minmax(min(100%,16rem),1fr))}.drf-al{display:flex;gap:10px;justify-content:space-between;align-items:flex-start;padding:10px 12px;border:1px solid var(--line);border-radius:12px}.drf-al small{display:block;color:var(--mute);margin-top:2px}
.drf-tabs{display:flex;gap:2px;border-bottom:1px solid var(--line);overflow-x:auto}.drf-tab{border:0;border-radius:0;border-bottom:2px solid transparent;color:var(--mute);white-space:nowrap}.drf-tab[aria-selected="true"]{color:inherit;border-bottom-color:#8FB8FF;font-weight:600}
.drf-bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between}.drf-chips{display:flex;flex-wrap:wrap;gap:6px}
.drf-rows{list-style:none;margin:0;padding:0}.drf-row{display:flex;flex-wrap:wrap;gap:6px 14px;align-items:center;width:100%;text-align:left;border:0;border-top:1px solid var(--line);background:transparent;color:inherit;font:inherit;padding:12px 4px;min-height:56px;cursor:pointer}
.drf-row:hover,.drf-row[aria-expanded="true"],.drf-row[data-cur="1"]{background:rgba(143,184,255,.08)}.drf-row .c1{flex:0 0 9rem;font-weight:600;min-width:0}.drf-row .c2{flex:1 1 14rem;min-width:0}.drf-row .c3{flex:0 0 auto}.drf-row .c4{flex:0 1 11rem;text-align:right;margin-left:auto;color:var(--mute)}
.drf-spark{display:inline-flex;align-items:flex-end;gap:2px;height:20px}.drf-spark i{display:block;width:4px;background:#4a76c4;border-radius:2px}
.drf-open{padding:6px 4px 16px;border-top:1px dashed var(--line);display:grid;gap:14px}.drf-open h4{margin:0 0 6px;font-size:12px;letter-spacing:.1em;text-transform:uppercase;color:var(--mute);font-weight:600}
.drf-jr{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,9rem),1fr));gap:10px}.drf-jr div{padding:10px 12px;border:1px solid var(--line);border-radius:12px;min-width:0}.drf-jr b{display:flex;gap:8px;align-items:center}.drf-jr small{display:block;color:var(--mute);margin-top:4px}
.drf-dot{display:inline-block;width:9px;height:9px;border-radius:50%;flex:none}.drf-tlx{list-style:none;margin:0;padding:0}.drf-tlx li{display:flex;gap:10px;align-items:flex-start;margin:8px 0;line-height:1.45}.drf-tlx li span.w{margin-left:auto;color:var(--mute);white-space:nowrap;padding-left:8px}
.drf-two{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,18rem),1fr))}.drf-only{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,14rem),1fr))}.drf-only div{padding:12px 14px;border:1px solid rgba(143,184,255,.35);border-radius:14px;background:rgba(74,118,196,.1)}.drf-only b{display:block;margin-bottom:4px}
.drf-note{color:var(--mute);font-size:13px;line-height:1.6}.drf button:focus-visible,.drf input:focus-visible,.drf select:focus-visible{outline:2px solid #8FB8FF;outline-offset:3px}
.drf-sw{display:inline-flex;gap:10px;align-items:center;min-height:44px;cursor:pointer}.drf-sw input{width:26px;height:26px;min-height:0;padding:0;accent-color:#6FA6F2;color-scheme:dark}
`;
const POLL_MS = 15000;
const OPEN_FILTER: P.FilterId = "all";
const toneColor = (t: P.Tone): string => (t === "red" ? "#ff9aa6" : t === "amber" ? "#e6c36a" : t === "violet" ? "#a78bfa" : t === "mute" ? "#8A93A6" : "#6FA6F2");
const dateInput = (ms: number): string => { const d = new Date(ms - new Date(ms).getTimezoneOffset() * 60000); return d.toISOString().slice(0, 16); };
function save(name: string, mime: string, body: string) {
  try { const u = URL.createObjectURL(new Blob([body], { type: mime })), a = document.createElement("a"); a.href = u; a.download = name; document.body.appendChild(a); a.click(); a.remove(); window.setTimeout(() => URL.revokeObjectURL(u), 4000); } catch { /* the browser refused the download: nothing else to do */ }
}
const store = (): P.Store | null => { try { return window.localStorage; } catch { return null; } };

export function DeskBridgeRefused({ nav }: { nav?: Nav }) {
  const [v, setV] = useState<P.View | null>(null), [bad, setBad] = useState(false), [live, setLive] = useState(true), [tz, setTz] = useState<P.Tz>("local"), [range, setRange] = useState<P.Range>("24h"), [test, setTest] = useState(false);
  const [asOf, setAsOf] = useState<number | null>(null), [from, setFrom] = useState(""), [to, setTo] = useState(""), [tab, setTab] = useState<P.TabId>("p"), [filter, setFilter] = useState<P.FilterId>(OPEN_FILTER), [q, setQ] = useState("");
  const [sel, setSel] = useState<string | null>(null), [cur, setCur] = useState(-1), [menu, setMenu] = useState(false), [msg, setMsg] = useState(""), [views, setViews] = useState<P.SavedView[]>(() => P.loadViews(store())), [busy, setBusy] = useState("");
  const [chk, setChk] = useState<Record<string, string>>({}), [now, setNow] = useState(Date.now());
  const wanted = useRef<string | null>(null);
  useEffect(() => { try { wanted.current = P.pkFromSearch(window.location.search); } catch { wanted.current = null; } }, []);

  const body = useMemo(() => {
    const b: Record<string, unknown> = { range, test };
    if (asOf !== null) b.as_of = asOf;
    if (range === "custom") { const f = Date.parse(from), t = Date.parse(to); if (!Number.isFinite(f) || !Number.isFinite(t)) return null; b.from = f; b.to = t; }
    return b;
  }, [range, test, asOf, from, to]);
  const load = useCallback(async () => {
    if (!body) return;
    try { const r = await deskCall("POST", "/desk/v1/bridge/refused", body); const p = r.status === 200 ? P.parseRefused(r.json) : null; if (p) { setV(p); setBad(false); if (wanted.current && p.problems.some((x) => x.pk === wanted.current)) { setSel(wanted.current); wanted.current = null; } } else { setV(null); setBad(true); } } catch { setV(null); setBad(true); }
    setNow(Date.now());
  }, [body]);
  useEffect(() => { void load(); }, [load]);
  useEffect(() => { if (!live || asOf !== null) return; const t = window.setInterval(() => void load(), POLL_MS); return () => window.clearInterval(t); }, [live, asOf, load]);
  useEffect(() => { const c = window.setInterval(() => setNow(Date.now()), 30000); return () => window.clearInterval(c); }, []);

  const problems = useMemo(() => (v ? P.filterProblems(v.problems, filter, q) : []), [v, filter, q]);
  const arrivals = useMemo(() => (v ? P.filterArrivals(v.arrivals, q) : []), [v, q]);
  const counts = useMemo(() => (v ? P.filterCounts(v.problems) : { all: 0, open: 0, ack: 0, done: 0 }), [v]);
  const chosen = v?.problems.find((p) => p.pk === sel) ?? null;
  const clock = v?.now ?? now;

  const copy = useCallback(async (text: string, done: string) => { try { await navigator.clipboard.writeText(text); setMsg(done); } catch { setMsg("The browser did not allow copying. Select the text and copy it yourself."); } }, []);
  const mark = useCallback(async (pk: string) => {
    setBusy("mark"); setMsg("");
    try { const r = await deskCall("POST", "/desk/v1/bridge/refused/seen", { problem: pk }); const j = r.json as { why?: string } | null; setMsg(r.status === 200 ? P.alertStaysLine : j?.why === "slow_down" ? "Too many marks too fast. Wait a moment." : P.UNAVAILABLE); await load(); } catch { setMsg(P.UNAVAILABLE); } finally { setBusy(""); }
  }, [load]);
  const check = useCallback(async (pk: string) => {
    setBusy("check");
    try { const r = await deskCall("POST", "/desk/v1/bridge/refused/check", {}); const j = r.json as { result?: string; rows?: number; head?: string } | null; setChk((c) => ({ ...c, [pk]: r.status === 200 && j && j.result === "ok" ? `Record is whole: ${j.rows} lines recomputed from the first one, head ${String(j.head ?? "").slice(0, 12)}.` : r.status === 200 ? "The record does not match. Do not rely on it. Report it now." : P.UNAVAILABLE })); } catch { setChk((c) => ({ ...c, [pk]: P.UNAVAILABLE })); } finally { setBusy(""); }
  }, []);
  const proof = useCallback(async (problem?: string) => {
    if (!v) return; setBusy("proof"); setMsg("");
    try { const r = await deskCall("POST", "/desk/v1/bridge/refused/proof", { from: v.from, to: v.to, ...(problem ? { problem } : {}), test: v.test }); const p = r.status === 200 ? P.parseProof(r.json) : null; if (p) { save(`arrival-record-proof-${P.fileStamp(p.exportedAt)}.json`, "application/json", P.proofJson(p)); setMsg(`Proof pack saved: ${p.count} signed record lines${p.more ? " (more exist: narrow the dates)" : ""}.`); } else setMsg(P.UNAVAILABLE); } catch { setMsg(P.UNAVAILABLE); } finally { setBusy(""); }
  }, [v]);
  const exportAs = useCallback((id: P.ExportId) => {
    setMenu(false); if (!v) return; const stamp = P.fileStamp(v.now);
    if (id === "csv") { save(`refused-crossings-${stamp}.csv`, "text/csv", tab === "a" ? P.arrivalsCsv(arrivals) : P.problemsCsv(problems)); setMsg("List saved as CSV."); }
    else if (id === "json") { save(`refused-crossings-${stamp}.json`, "application/json", P.listJson(v)); setMsg("List saved as JSON."); }
    else if (id === "proof") void proof(chosen?.pk);
    else if (chosen) { save(`trace-${stamp}.svg`, "image/svg+xml", P.traceSvg(chosen, tz, v.now)); setMsg("Trace picture saved."); } else setMsg("Open a row first, then save its trace picture.");
  }, [v, tab, arrivals, problems, chosen, tz, proof]);

  useEffect(() => {
    const k = (e: KeyboardEvent) => {
      if (e.key === "Escape") { setMenu(false); return; }
      const t = e.target as HTMLElement | null, typing = !!t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.tagName === "SELECT" || t.isContentEditable);
      const c = P.keyCommand(e.key, typing, e.ctrlKey || e.metaKey || e.altKey); if (!c) return;
      if (c === "pause") { setLive((x) => !x); return; }
      if (tab !== "p") return;
      if (c === "next" || c === "prev") { e.preventDefault(); setCur((i) => P.moveIndex(i, problems.length, c)); }
      else if (c === "open") { const p = problems[cur]; if (p) setSel((s) => (s === p.pk ? null : p.pk)); }
      else if (c === "ack") { const p = problems[cur]; if (p && P.canMark(p)) void mark(p.pk); }
      else if (c === "copy") { const p = problems[cur]; if (p) void copy(p.requestId ?? p.pk, "Request number copied."); }
    };
    window.addEventListener("keydown", k); return () => window.removeEventListener("keydown", k);
  }, [tab, problems, cur, mark, copy]);

  const applyView = (s: P.SavedView) => { setTab(s.tab === "v" ? "p" : s.tab); setFilter(s.filter); setQ(s.q); setRange(s.range === "custom" ? "24h" : s.range); setTest(s.test); setMsg(`View "${s.name}" opened.`); };
  const hasAlert = v ? P.activeAlerts(v) : 0;

  return (
    <div className="drf"><style>{CSS}</style>
      <div className="drf-head">
        <div><h3 className="drf-h" style={{ margin: 0, fontWeight: 500, fontSize: 22, letterSpacing: 0, textTransform: "none", color: "inherit" }}>{P.HEAD.title}</h3><p>{P.HEAD.line}</p></div>
        <div className="drf-tools">
          <button type="button" className="drf-live" data-on={live && asOf === null ? "1" : "0"} aria-pressed={live} aria-keyshortcuts="P" onClick={() => setLive(!live)}><i aria-hidden="true" />{asOf !== null ? "Past moment" : live ? "Live" : "Paused"}</button>
          <div className="drf-seg" role="group" aria-label="Time shown as">{P.TIME_MODES.map((m) => <button key={m.id} type="button" aria-pressed={tz === m.id} onClick={() => setTz(m.id)}>{m.label}</button>)}</div>
          <div className="drf-menu"><button type="button" className="drf-btn" aria-haspopup="menu" aria-expanded={menu} disabled={!v} onClick={() => setMenu(!menu)}>Export</button>
            {menu && <div className="drf-pop" role="menu">{P.EXPORTS.map((e) => <button key={e.id} type="button" role="menuitem" onClick={() => exportAs(e.id)}>{e.label}</button>)}</div>}</div>
        </div>
      </div>
      {bad && <p role="alert" className="drf-box">{P.UNAVAILABLE}. The Hub could not give a verified answer, so nothing is shown.</p>}
      {!v && !bad && <p role="status">Loading…</p>}
      {v && <>
        {hasAlert > 0 && <p role="status" className="drf-box" style={{ borderColor: "rgba(255,107,122,.45)" }}><span className="drf-pill" data-t="red">{hasAlert} firing</span> {hasAlert === 1 ? "One alert is firing." : `${hasAlert} alerts are firing.`} Details are in the alert box below.</p>}
        <div className="drf-tiles">{P.tilesView(v).map((t) => <div key={t.id} className="drf-tile" data-t={t.tone}><small>{t.label}</small><b>{t.value}</b><small>{t.note}</small></div>)}</div>
        <Chart v={v} tz={tz} range={range} setRange={setRange} from={from} to={to} setFrom={setFrom} setTo={setTo} />
        <section className="drf-box"><h3>Alerts</h3><div className="drf-alerts">{P.alertsView(v, tz).map((a) => <div key={a.id} className="drf-al"><div><b>{a.title}</b><small>{a.note}</small></div><span className="drf-pill" data-t={a.tone}>{a.label}</span></div>)}</div></section>
        <section className="drf-box">
          <div className="drf-tabs" role="tablist">{P.TABS.map((t) => <button key={t.id} type="button" role="tab" className="drf-tab" aria-selected={tab === t.id} onClick={() => setTab(t.id)}>{t.label}{t.id === "p" ? ` ${counts.all}` : t.id === "a" ? ` ${v.arrivals.length}${v.arrivalsMore ? "+" : ""}` : views.length ? ` ${views.length}` : ""}</button>)}</div>
          {tab !== "v" && <div style={{ display: "grid", gap: 10, margin: "12px 0" }}>
            <label style={{ display: "grid", gap: 6, color: "var(--mute)", fontSize: 13 }}>Search request number, company, reason or case<input value={q} onChange={(e) => setQ(e.target.value)} autoComplete="off" spellCheck={false} /></label>
            <div className="drf-bar">
              {tab === "p" ? <div className="drf-chips" role="group" aria-label="Filters">{P.FILTERS.map((f) => <button key={f.id} type="button" className="drf-chip" aria-pressed={filter === f.id} onClick={() => setFilter(f.id)}>{f.label} <small>{counts[f.id]}</small></button>)}</div> : <span />}
              <div className="drf-tools"><button type="button" className="drf-btn alt" onClick={() => { setViews(P.saveView(store(), { tab, filter, q, range, test }, views)); setMsg("View saved on this device."); }}>Save this view</button></div>
            </div>
            <div className="drf-tools" style={{ justifyContent: "space-between" }}>
              <label className="drf-sw"><input type="checkbox" checked={test} onChange={(e) => setTest(e.target.checked)} /> Include test traffic</label>
              <label style={{ display: "flex", gap: 8, alignItems: "center", flexWrap: "wrap", color: "var(--mute)", fontSize: 13 }}>See this screen as it was at
                <input type="datetime-local" value={asOf === null ? "" : dateInput(asOf)} max={dateInput(Date.now())} onChange={(e) => { const t = Date.parse(e.target.value); setAsOf(Number.isFinite(t) ? t : null); }} aria-label="Past moment" />
                {asOf !== null && <button type="button" className="drf-btn alt" onClick={() => setAsOf(null)}>Back to now</button>}</label>
            </div>
          </div>}
          {tab === "p" && <Problems v={v} rows={problems} tz={tz} clock={clock} sel={sel} setSel={(s) => { setSel(s); }} cur={cur} nav={nav} mark={mark} check={check} chk={chk} copy={copy} busy={busy} />}
          {tab === "a" && <ArrivalsList rows={arrivals} tz={tz} clock={clock} more={v.arrivalsMore} />}
          {tab === "v" && <SavedViews views={views} open={applyView} drop={(n) => setViews(P.dropView(store(), n, views))} />}
          {msg && <p role="status" className="drf-note" style={{ margin: "10px 0 0" }}>{msg}</p>}
        </section>
        <section className="drf-only" aria-label="Only in Anexomail">{P.ONLY_BOXES.map((b) => <div key={b.title}><b>{b.title}</b><span className="drf-note">{b.text}</span></div>)}</section>
        <p className="drf-note" style={{ margin: 0 }}>{P.KEYS_LINE}</p>
      </>}
    </div>
  );
}

function Chart({ v, tz, range, setRange, from, to, setFrom, setTo }: { v: P.View; tz: P.Tz; range: P.Range; setRange: (r: P.Range) => void; from: string; to: string; setFrom: (s: string) => void; setTo: (s: string) => void }) {
  const c = P.chartModel(v, tz);
  return <section className="drf-box"><div className="drf-bar"><h3 style={{ margin: 0 }}>Arrivals over time</h3>
    <div className="drf-seg" role="group" aria-label="Time range">{P.RANGES.map((r) => <button key={r.id} type="button" aria-pressed={range === r.id} onClick={() => setRange(r.id)}>{r.label}</button>)}</div></div>
    {range === "custom" && <div className="drf-dates" style={{ margin: "10px 0" }}><label style={{ color: "var(--mute)", fontSize: 13 }}>From <input type="datetime-local" value={from} onChange={(e) => setFrom(e.target.value)} /></label><label style={{ color: "var(--mute)", fontSize: 13 }}>To <input type="datetime-local" value={to} onChange={(e) => setTo(e.target.value)} /></label>{(!from || !to) && <span className="drf-note">Pick both dates to draw the chart.</span>}</div>}
    <div className="drf-chart" role="img" aria-label={`Bar chart of arrivals, ${v.tiles.accepted} accepted and ${v.tiles.refused} refused`}>
      <div className="drf-plot">{c.bars.map((b, i) => <span key={i} title={b.title}><i className="r" style={{ height: `${b.refH}%` }} /><i className="a" style={{ height: `${b.accH}%` }} /></span>)}
        <svg className="drf-svg" viewBox="0 0 240 100" preserveAspectRatio="none" aria-hidden="true"><line x1="0" x2="240" y1={c.limitY} y2={c.limitY} stroke="#e6c36a" strokeWidth="1" strokeDasharray="4 3" vectorEffect="non-scaling-stroke" />{c.line && <polyline points={c.line} fill="none" stroke="#a78bfa" strokeWidth="2" vectorEffect="non-scaling-stroke" />}</svg></div>
      <div className="drf-lab"><span>{c.labels[0]}</span><span>{c.labels[1]}</span><span>{c.labels[2]}</span></div>
      <div className="drf-leg"><span><i style={{ background: "#4a76c4" }} />Accepted</span><span><i style={{ background: "#ff9aa6" }} />Refused</span><span><i style={{ background: "#a78bfa" }} />Refusal rate (0 to {c.axisMax}%)</span><span><i style={{ background: "#e6c36a" }} />{P.LIMIT_PCT}% limit</span></div></div></section>;
}

function Problems({ v, rows, tz, clock, sel, setSel, cur, nav, mark, check, chk, copy, busy }: { v: P.View; rows: P.Problem[]; tz: P.Tz; clock: number; sel: string | null; setSel: (s: string | null) => void; cur: number; nav?: Nav; mark: (pk: string) => Promise<void>; check: (pk: string) => Promise<void>; chk: Record<string, string>; copy: (t: string, d: string) => Promise<void>; busy: string }) {
  if (rows.length === 0) return <p role="status" className="drf-note"><b>{v.problems.length === 0 ? "No refused crossing in this time range." : "No problem matches."}</b><br />{v.problems.length === 0 ? "Everything Executive Command sent was accepted, or nothing was sent." : "Change the filter or the search."}</p>;
  const waitingNote = v.tiles.waiting > 0 ? <p className="drf-note" style={{ margin: "0 0 8px" }}><b>Still waiting at sender</b>: {v.tiles.waiting} problem{v.tiles.waiting === 1 ? "" : "s"} did not get through yet. The Hub sees only what arrived; the sender tries again by itself.</p> : null;
  return <div>{waitingNote}<ul className="drf-rows">{rows.map((p, i) => { const chip = P.chipOf(p), open = sel === p.pk; return <li key={p.pk}>
    <button type="button" className="drf-row" aria-expanded={open} data-cur={cur === i ? "1" : "0"} onClick={() => setSel(open ? null : p.pk)}>
      <span className="c1">{p.requestId ?? `Key ${p.keyId}`}</span>
      <span className="c2">{P.problemTitle(p)}<br /><small style={{ color: "var(--mute)" }}>{P.problemDetail(p)}</small></span>
      <span className="c3 drf-spark" aria-hidden="true">{P.sparkHeights(p.spark).map((h, k) => <i key={k} style={{ height: `${h}%` }} />)}</span>
      <span className="c3"><span className="drf-pill" data-t={chip.tone}>{chip.label}</span></span>
      <span className="c4">seen {p.n} time{p.n === 1 ? "" : "s"}<br />last {P.fmtTime(p.lastAt, tz, clock)}</span></button>
    {open && <Open p={p} tz={tz} clock={clock} nav={nav} mark={mark} check={check} chk={chk[p.pk]} copy={copy} busy={busy} />}</li>; })}</ul></div>;
}

function Open({ p, tz, clock, nav, mark, check, chk, copy, busy }: { p: P.Problem; tz: P.Tz; clock: number; nav?: Nav; mark: (pk: string) => Promise<void>; check: (pk: string) => Promise<void>; chk?: string; copy: (t: string, d: string) => Promise<void>; busy: string }) {
  const j = P.journey(p, tz, clock), t = P.timelineWords(p, tz, clock), go = P.goOf(p), sig = P.sigChips(p);
  return <div className="drf-open">
    <div><h4>The whole journey</h4><div className="drf-jr">{j.map((s) => <div key={s.title}><b><i className="drf-dot" style={{ background: P.DOT_COLOR[s.dot] }} aria-hidden="true" />{s.title}</b><small>{s.text}</small></div>)}</div></div>
    <div className="drf-two">
      <div><h4>What the Hub saw</h4><ul className="drf-tlx">{t.map((e, i) => <li key={i}><i className="drf-dot" style={{ background: e.when === "Next" ? "#e6c36a" : P.DOT_COLOR[e.dot], marginTop: 6 }} aria-hidden="true" /><span>{e.text}</span>{e.when && <span className="w">{e.when}</span>}</li>)}</ul></div>
      <div><h4>Details</h4><div className="drf-note" style={{ lineHeight: 1.8 }}>
        Reason: <b style={{ color: "inherit" }}>{P.reasonWords(p.why)}</b><br />Request: <b style={{ color: "inherit" }}>{p.requestId ?? "none (read request)"}</b><br />{p.company && <>Company: <b style={{ color: "inherit" }}>{p.company}</b><br /></>}Key: <b style={{ color: "inherit" }}>{p.keyId}</b><br />Record: <b style={{ color: "inherit" }}>{P.recordLine(p)}</b>{p.test && <><br /><span className="drf-pill" data-t="mute">Test traffic</span></>}</div>
        <div className="drf-chips" style={{ marginTop: 8 }}>{sig.map((s) => <span key={s.label} className="drf-pill" data-t={s.ok === true ? "blue" : s.ok === false ? "red" : "mute"} title={s.text}>{s.ok === true ? "✓ " : s.ok === false ? "✗ " : "– "}{s.text}</span>)}</div></div>
    </div>
    <div><h4>What happens next</h4><p className="drf-note" style={{ margin: 0 }}>{P.nextWords(p)}</p></div>
    <div className="drf-chips">
      <button type="button" className="drf-btn alt" aria-keyshortcuts="C" onClick={() => void copy(p.requestId ?? p.pk, "Request number copied.")}>Copy request number</button>
      {nav && <button type="button" className="drf-btn alt" onClick={() => nav(go.path)}>{go.label}</button>}
      <button type="button" className="drf-btn alt" disabled={busy === "check"} onClick={() => void check(p.pk)}>{busy === "check" ? "Checking…" : "Check record"}</button>
      {P.canMark(p) && <button type="button" className="drf-btn" aria-keyshortcuts="A" disabled={busy === "mark"} onClick={() => void mark(p.pk)}>Mark seen</button>}
      <button type="button" className="drf-btn alt" onClick={() => { let o = ""; try { o = window.location.origin; } catch { o = ""; } void copy(P.linkFor(o, p.pk), "Link copied."); }}>Copy link</button>
    </div>
    {chk && <p role="status" className="drf-note" style={{ margin: 0 }}>{chk}</p>}
    {p.seenAt !== null && <p className="drf-note" style={{ margin: 0 }}>Seen by {p.seenBy ?? "the team"} {P.fmtTime(p.seenAt, tz, clock)}. {P.alertStaysLine.replace("Marked seen. ", "")}</p>}
    <p className="drf-note" style={{ margin: 0 }}>{P.NO_SEND_AGAIN}</p>
  </div>;
}

function ArrivalsList({ rows, tz, clock, more }: { rows: P.Arrival[]; tz: P.Tz; clock: number; more: boolean }) {
  if (rows.length === 0) return <p role="status" className="drf-note"><b>No arrival in this time range.</b></p>;
  return <div><ul className="drf-rows">{rows.map((a) => { const sg = P.sigChips(a); return <li key={a.id} className="drf-row" style={{ cursor: "default" }}>
    <span className="c1">#{a.id}</span><span className="c2">{a.outcome === "accepted" ? "Accepted" : P.reasonWords(a.why)}<br /><small style={{ color: "var(--mute)" }}>{a.requestId ?? `read request, key ${a.keyId}`}{a.company ? ` · ${a.company}` : ""}{a.caseNo ? ` · case ${a.caseNo}` : ""}</small></span>
    <span className="c3">{sg.map((s) => <span key={s.label} className="drf-pill" data-t={s.ok === true ? "blue" : s.ok === false ? "red" : "mute"} title={s.text} style={{ marginRight: 4 }}>{s.ok === true ? "✓" : s.ok === false ? "✗" : "–"} {s.label}</span>)}</span>
    <span className="c3"><span className="drf-pill" data-t={a.outcome === "accepted" ? "blue" : "red"}>{a.outcome === "accepted" ? "Accepted" : "Refused"}</span></span>
    <span className="c4">{P.fmtTime(a.at, tz, clock)}<br />{a.answerMs !== null ? `answered in ${a.answerMs} ms` : "no answer sent"}</span></li>; })}</ul>
    {more && <p className="drf-note">Showing the newest {rows.length}. Export the proof pack to get every line.</p>}</div>;
}

function SavedViews({ views, open, drop }: { views: P.SavedView[]; open: (v: P.SavedView) => void; drop: (n: string) => void }) {
  if (views.length === 0) return <p role="status" className="drf-note" style={{ marginTop: 12 }}><b>No saved views yet.</b><br />Set a filter, search or time range, then press Save this view. Views stay on this device only.</p>;
  return <ul className="drf-rows" style={{ marginTop: 12 }}>{views.map((s) => <li key={s.name} className="drf-row" style={{ cursor: "default" }}><span className="c2" style={{ fontWeight: 600 }}>{s.name}</span><button type="button" className="drf-btn" onClick={() => open(s)}>Open</button><button type="button" className="drf-btn alt" aria-label={`Delete view ${s.name}`} onClick={() => drop(s.name)}>Delete</button></li>)}</ul>;
}
