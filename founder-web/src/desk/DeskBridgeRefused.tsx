import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import type { Nav } from "./DeskNav";
import * as P from "./desk_refused_pure";
import * as PE from "./desk_peers_pure";
import { LabelNote, PeerRows, ProgramFilter, useAskAgain, usePeers } from "./DeskBridgePeers";

/** ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 5 U10 (8 Dec 2026): the REFUSED CROSSINGS screen = demo V3 as real code.
 *  ONE code for 390 / 820 / 1200+ (fluid grids, 44 px targets, no sideways scroll). Every answer is kernel-verified through deskCall (Rule 52); a bad answer shows "Data unavailable" and keeps nothing.
 *  ONE-WAY LAW: this screen only READS (and marks a problem seen, and checks the record). There is no send-again button and nothing here ever calls Executive Command. All words, states, filters and exports live in desk_refused_pure.ts. */
const CSS = `
.drf{display:grid;gap:12px;margin-top:6px}.drf *{box-sizing:border-box}.drf-box{padding:14px 16px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0;overflow-wrap:anywhere;position:relative;overflow:hidden}
@media(prefers-reduced-motion:no-preference){.drf-box::before{content:"";position:absolute;left:-30%;top:0;width:30%;height:1px;background:linear-gradient(90deg,transparent,#8FB8FF,#a78bfa,transparent);animation:drfrun 7s linear infinite}}@keyframes drfrun{to{left:100%}}
:root[data-hub-motion="reduced"] .drf-box::before{animation:none}
.drf h3.drf-h3{margin:0;font-size:12px;letter-spacing:.12em;text-transform:uppercase;color:var(--mute);font-weight:600}
.drf-head{display:flex;flex-wrap:wrap;gap:10px 14px;align-items:flex-end;justify-content:space-between}.drf-head h1{font-size:26px;margin:0;font-weight:600;background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent;width:fit-content}.drf-head p{margin:2px 0 12px;color:var(--mute);max-width:74ch;line-height:1.5}.drf-tools{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.drf-pill{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;flex:none;padding:3px 10px;border-radius:999px;font-size:12px;border:1px solid var(--line);min-height:26px}
.drf-pill[data-t="blue"]{color:#8FB8FF;border-color:rgba(143,184,255,.5)}.drf-pill[data-t="red"]{color:#ff9aa6;border-color:rgba(255,154,166,.45)}
.drf-pill[data-t="amber"]{color:#e6c36a;border-color:rgba(230,195,106,.45)}.drf-pill[data-t="violet"]{color:#c9b6ff;border-color:rgba(167,139,250,.5)}.drf-pill[data-t="mute"]{color:var(--mute)}
.drf-btn,.drf-seg button,.drf-chip,.drf-tab{min-height:44px;padding:0 14px;border-radius:10px;border:1px solid var(--line);background:transparent;color:inherit;font:inherit;font-size:13.5px;cursor:pointer}
.drf-btn{border-color:rgba(143,184,255,.5);background:rgba(143,184,255,.12)}.drf-btn:disabled{opacity:.5;cursor:default}.drf-btn.alt{background:transparent;border-color:var(--line);color:var(--mute)}
.drf-seg{display:inline-flex;flex-wrap:wrap;max-width:100%;border:1px solid var(--line);border-radius:10px;overflow:hidden}.drf-seg button{border:0;border-radius:0;color:var(--mute);white-space:nowrap}.drf-seg button[aria-pressed="true"]{background:linear-gradient(180deg,#1b3157,#14264a);color:inherit}
.drf-chip{border-radius:999px;color:var(--mute)}.drf-chip[aria-pressed="true"]{background:#1b3157;color:inherit;border-color:#2c4f93}
.drf-live{display:inline-flex;align-items:center;gap:8px;min-height:44px;padding:0 14px;border-radius:999px;border:1px solid rgba(143,184,255,.4);font-size:13px}.drf-live i{width:8px;height:8px;border-radius:50%;background:#6FA6F2;box-shadow:0 0 8px #6FA6F2}.drf-live[data-on="1"] i{animation:drfp 1.6s ease-in-out infinite}
:root[data-hub-motion="reduced"] .drf-live i{animation:none}@keyframes drfp{50%{opacity:.35}}
.drf-menu{position:relative}.drf-pop{position:absolute;right:0;top:48px;z-index:30;min-width:230px;max-width:calc(100vw - 32px);padding:6px;border:1px solid var(--line);border-radius:12px;background:#0d1a36;box-shadow:0 20px 40px rgba(0,0,0,.45);display:grid}
.drf-pop button{min-height:44px;text-align:left;padding:0 12px;border:0;border-radius:8px;background:transparent;color:inherit;font:inherit;font-size:13.5px;cursor:pointer}.drf-pop button:hover{background:rgba(143,184,255,.1)}
.drf-tiles{display:grid;gap:10px;grid-template-columns:repeat(auto-fit,minmax(min(100%,9.5rem),1fr))}.drf-tile b{font-size:24px;display:block;line-height:1.15;font-weight:700}.drf-tile span{font-size:12px;color:var(--mute)}.drf-tile small{display:block;font-size:11.5px;color:var(--mute)}
.drf-tile[data-t="red"] b{color:#ff9aa6}
.drf-g2{display:grid;grid-template-columns:minmax(0,1.6fr) minmax(0,1fr);gap:12px}@media(max-width:860px){.drf-g2{grid-template-columns:minmax(0,1fr)}}
.drf-hd{display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px}
.drf-plot{position:relative;height:96px;display:flex;align-items:flex-end;gap:3px}.drf-plot>span{flex:1 1 0;min-width:0;display:flex;flex-direction:column;justify-content:flex-end;gap:1px;height:100%}
.drf-plot i{display:block;width:100%;border-radius:2px}.drf-plot i.a{background:rgba(111,166,242,.5)}.drf-plot i.r{background:#ff9aa6}.drf-svg{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}
.drf-lab{display:flex;justify-content:space-between;color:var(--mute);font-size:11px;margin-top:4px}.drf-leg{display:flex;flex-wrap:wrap;gap:14px;color:var(--mute);font-size:12px;margin-top:6px}.drf-leg i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:5px;vertical-align:-1px}
.drf-dates{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.drf input,.drf select{min-height:44px;padding:0 14px;border-radius:12px;border:1px solid var(--line);background:rgba(6,11,25,.55);color:inherit;font:inherit;min-width:0;max-width:100%}
.drf-rule{display:grid;grid-template-columns:1fr auto;gap:8px;align-items:center;min-height:44px;border-top:1px solid var(--line);font-size:13.5px}.drf-rule:first-of-type{border-top:0}.drf-rule small{display:block;color:var(--mute)}
.drf-tabs{display:flex;gap:4px;border-bottom:1px solid var(--line);margin:4px 0 10px;overflow-x:auto}.drf-tab{border:0;border-radius:0;border-bottom:2px solid transparent;color:var(--mute);white-space:nowrap}.drf-tab[aria-selected="true"]{color:inherit;border-bottom-color:#8FB8FF}
.drf-find{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:10px}.drf-find input{flex:1 1 220px}
.drf-rows{list-style:none;margin:0;padding:0;display:grid;gap:8px}
.drf-prow{background:var(--glass);border:1px solid var(--line);border-radius:14px;overflow:hidden}.drf-prow[data-open="true"]{border-color:rgba(143,184,255,.45);box-shadow:0 0 18px rgba(74,118,196,.25)}
.drf-prow>button{display:grid;grid-template-columns:minmax(0,1fr) 92px auto auto;gap:12px;align-items:center;width:100%;min-height:60px;padding:10px 14px;cursor:pointer;border:0;background:transparent;color:inherit;font:inherit;text-align:left}.drf-prow>button:hover,.drf-prow>button[data-cur="1"]{background:rgba(143,184,255,.06)}
.drf-prow .y b{display:block}.drf-prow .y small{color:var(--mute)}.drf-prow .n{color:var(--mute);font-size:12.5px;white-space:nowrap;text-align:right}
.drf-spark{display:flex;align-items:flex-end;gap:2px;height:26px}.drf-spark i{display:block;flex:1;background:rgba(143,184,255,.55);border-radius:1px;min-height:2px}
.drf-arow{display:flex;flex-wrap:wrap;gap:6px 14px;align-items:center;background:var(--glass);border:1px solid var(--line);border-radius:14px;padding:10px 14px;min-height:56px}.drf-arow .c1{flex:0 0 5rem;font-weight:600}.drf-arow .c2{flex:1 1 14rem;min-width:0}.drf-arow .c3{flex:0 0 auto}.drf-arow .c4{flex:0 1 11rem;text-align:right;margin-left:auto;color:var(--mute)}
.drf-d{border-top:1px solid var(--line);padding:14px}.drf-d h3.drf-h3{margin-bottom:6px}
.drf-trace{display:grid;grid-template-columns:repeat(4,1fr);gap:0;margin:6px 0 14px}.drf-trace div{position:relative;padding:22px 8px 0;text-align:center;font-size:12.5px;color:var(--mute);min-width:0}.drf-trace div b{display:block;color:inherit;font-size:13px}.drf-trace div b{color:#E8EEF9}
.drf-trace div::before{content:"";position:absolute;top:6px;left:0;right:0;height:2px;background:var(--c)}.drf-trace div::after{content:"";position:absolute;top:1px;left:50%;margin-left:-6px;width:12px;height:12px;border-radius:50%;background:var(--dot);box-shadow:0 0 8px var(--dot)}
@media(max-width:620px){.drf-trace{grid-template-columns:1fr 1fr;row-gap:12px}.drf-prow>button{grid-template-columns:minmax(0,1fr) auto}.drf-prow>button .drf-spark,.drf-prow>button .n{display:none}}
.drf-prow{display:block;container-type:inline-size}
@container (max-width:620px){.drf-prow>button{grid-template-columns:minmax(0,1fr) auto}.drf-prow>button .drf-spark{display:none}.drf-prow>button .drf-pill{grid-column:2;grid-row:1}.drf-prow>button .n{display:block;grid-column:1/-1;grid-row:2;text-align:left;white-space:normal}.drf-trace{grid-template-columns:1fr 1fr;row-gap:12px}.drf-dg{grid-template-columns:1fr}}
.drf-dg{display:grid;grid-template-columns:1fr 1fr;gap:16px}@media(max-width:760px){.drf-dg{grid-template-columns:1fr}}
.drf-tl{border-left:2px solid rgba(160,200,255,.2);margin:8px 0 0 5px;padding-left:14px;display:grid;gap:10px}.drf-tl div{position:relative;font-size:13.5px}.drf-tl div::before{content:"";position:absolute;left:-20px;top:6px;width:10px;height:10px;border-radius:50%;background:var(--dot)}.drf-tl small{display:block;color:var(--mute)}
.drf dl{display:grid;grid-template-columns:8.5rem 1fr;gap:6px 10px;margin:8px 0 10px;font-size:13.5px}.drf dt{color:var(--mute)}.drf dd{margin:0;overflow-wrap:anywhere}
.drf-next{background:rgba(111,166,242,.1);border:1px solid rgba(111,166,242,.3);border-radius:10px;padding:10px 12px;font-size:13.5px}
.drf-act{display:flex;gap:8px;flex-wrap:wrap;margin-top:10px}
.drf-only{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,13rem),1fr));gap:10px;margin-top:2px}.drf-only div{border:1px solid rgba(167,139,250,.35);border-radius:12px;padding:10px 12px;font-size:13px;color:var(--mute)}.drf-only b{color:#E8EEF9;display:block}
.drf-note{color:var(--mute);font-size:13px;line-height:1.6}.drf-foot{color:var(--mute);font-size:12.5px;margin:2px 0 0}.drf button:focus-visible,.drf input:focus-visible,.drf select:focus-visible{outline:2px solid #8FB8FF;outline-offset:2px}
.drf-sw{display:inline-flex;gap:10px;align-items:center;min-height:44px;cursor:pointer;flex:none;white-space:nowrap;font-size:13px;color:var(--mute)}.drf-sw input{width:26px;height:26px;min-height:0;padding:0;accent-color:#6FA6F2;color-scheme:dark}
.drf-toast{position:fixed;right:16px;bottom:16px;z-index:40;max-width:calc(100vw - 32px);background:#0d1a36;border:1px solid rgba(143,184,255,.5);border-radius:12px;padding:10px 14px;font-size:13.5px}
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
  const [openKeys, setOpenKeys] = useState<string[]>([]), [cur, setCur] = useState(-1), [menu, setMenu] = useState(false), [msg, setMsg] = useState(""), [views, setViews] = useState<P.SavedView[]>(() => P.loadViews(store())), [busy, setBusy] = useState("");
  const [chk, setChk] = useState<Record<string, string>>({}), [now, setNow] = useState(Date.now());
  const [prog, setProg] = useState<PE.Filter>("all"), peerAns = usePeers(PE.windowForRange(range), test, asOf === null, live), peers = asOf === null ? peerAns.v : null;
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
    try { const r = await deskCall("POST", "/desk/v1/bridge/refused", body); const p = r.status === 200 ? P.parseRefused(r.json) : null; if (p) { setV(p); setBad(false); if (wanted.current && p.problems.some((x) => x.pk === wanted.current)) { setOpenKeys([wanted.current]); wanted.current = null; } } else { setV(null); setBad(true); } } catch { setV(null); setBad(true); }
    setNow(Date.now());
  }, [body]);
  useEffect(() => { void load(); }, [load]);
  useEffect(() => { if (!live || asOf !== null) return; const t = window.setInterval(() => void load(), POLL_MS); return () => window.clearInterval(t); }, [live, asOf, load]);
  useEffect(() => { const c = window.setInterval(() => setNow(Date.now()), 30000); return () => window.clearInterval(c); }, []);

  const base = useMemo(() => (v ? P.filterProblems(v.problems, filter, q) : []), [v, filter, q]);
  const problems = useMemo(() => PE.filterByProgram(base, peers, prog), [base, peers, prog]);
  useAskAgain(peers, base.map((x) => x.pk), peerAns.reload);
  const arrivals = useMemo(() => (v ? P.filterArrivals(v.arrivals, q) : []), [v, q]);
  const counts = useMemo(() => (v ? P.filterCounts(v.problems) : { all: 0, open: 0, ack: 0, done: 0 }), [v]);
  const autoOpened = useRef(false);
  useEffect(() => { if (autoOpened.current || !v) return; if (v.problems.length > 0) { autoOpened.current = true; if (wanted.current === null) { setOpenKeys((o) => (o.length === 0 ? [v.problems[0].pk] : o)); setCur(0); } } }, [v]);
  useEffect(() => { if (!msg) return; const t = window.setTimeout(() => setMsg(""), 6000); return () => window.clearTimeout(t); }, [msg]);
  const toggle = useCallback((pk: string) => setOpenKeys((o) => (o.includes(pk) ? o.filter((x) => x !== pk) : [...o, pk])), []);
  const chosen = v ? [...openKeys].reverse().map((k) => v.problems.find((p) => p.pk === k)).find((p) => !!p) ?? null : null;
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
      else if (c === "open") { const p = problems[cur]; if (p) toggle(p.pk); }
      else if (c === "ack") { const p = problems[cur]; if (p && P.canMark(p)) void mark(p.pk); }
      else if (c === "copy") { const p = problems[cur]; if (p) void copy(p.requestId ?? p.pk, "Request number copied."); }
    };
    window.addEventListener("keydown", k); return () => window.removeEventListener("keydown", k);
  }, [tab, problems, cur, mark, copy, toggle]);

  const applyView = (s: P.SavedView) => { setTab(s.tab === "v" ? "p" : s.tab); setFilter(s.filter); setQ(s.q); setRange(s.range === "custom" ? "24h" : s.range); setTest(s.test); setMsg(`View "${s.name}" opened.`); };
  return (
    <div className="drf"><style>{CSS}</style>
      <div className="drf-head">
        <div><h1>{P.HEAD.title}</h1><p>{P.HEAD.line}</p></div>
        <div className="drf-tools">
          <span className="drf-live" role="status" data-on={live && asOf === null ? "1" : "0"}><i aria-hidden="true" /><span>{asOf !== null ? "Past moment" : live ? "Live" : "Paused"}</span></span>
          <button type="button" className="drf-btn alt" aria-keyshortcuts="P" disabled={asOf !== null} onClick={() => setLive(!live)}>{live ? "Pause" : "Resume"}</button>
          <div className="drf-seg" role="group" aria-label="Time shown as">{P.TIME_MODES.map((m) => <button key={m.id} type="button" aria-pressed={tz === m.id} onClick={() => setTz(m.id)}>{m.label}</button>)}</div>
          <div className="drf-menu"><button type="button" className="drf-btn" aria-haspopup="menu" aria-expanded={menu} disabled={!v} onClick={() => setMenu(!menu)}>Export</button>
            {menu && <div className="drf-pop" role="menu">{P.EXPORTS.map((e) => <button key={e.id} type="button" role="menuitem" onClick={() => exportAs(e.id)}>{e.label}</button>)}</div>}</div>
        </div>
      </div>
      {bad && <p role="alert" className="drf-box">{P.UNAVAILABLE}. The Hub could not give a verified answer, so nothing is shown.</p>}
      {!v && !bad && <p role="status">Loading…</p>}
      {v && <>
        <div className="drf-tiles">{P.tilesView(v).map((t) => <div key={t.id} className="drf-box drf-tile" data-t={t.tone}><b>{t.value}</b><span>{t.label}</span><small>{t.note}</small></div>)}</div>
        <div className="drf-g2">
          <Chart v={v} tz={tz} range={range} setRange={setRange} from={from} to={to} setFrom={setFrom} setTo={setTo} />
          <section className="drf-box"><div className="drf-hd"><h3 className="drf-h3">Alerts</h3><span className="drf-pill" data-t={P.alertsChip(v).tone}>{P.alertsChip(v).label}</span></div>
            {P.alertsView(v, tz).map((a) => <div key={a.id} className="drf-rule"><span>{a.title}<small>{a.note}</small></span><span className="drf-pill" data-t={a.tone}>{a.label}</span></div>)}</section>
        </div>
        <div>
          <div className="drf-tabs" role="tablist">{P.TABS.map((t) => <button key={t.id} type="button" role="tab" className="drf-tab" aria-selected={tab === t.id} onClick={() => setTab(t.id)}>{P.tabLabel(t.id, v, views.length)}</button>)}</div>
          {tab !== "v" && <>
            <div className="drf-find">
              <input type="search" value={q} onChange={(e) => setQ(e.target.value)} placeholder={P.SEARCH_WORDS} aria-label="Find" autoComplete="off" spellCheck={false} />
              {tab === "p" && P.FILTERS.map((f) => <button key={f.id} type="button" className="drf-chip" aria-pressed={filter === f.id} onClick={() => setFilter(f.id)}>{f.label}</button>)}
              <button type="button" className="drf-btn alt" onClick={() => { setViews(P.saveView(store(), { tab, filter, q, range, test }, views)); setMsg("View saved on this device."); }}>Save this view</button>
            </div></>}
          {tab === "p" && <ProgramFilter v={peers} pks={base.map((x) => x.pk)} value={prog} onChange={setProg} />}
          {tab === "p" && <Problems v={v} peers={peers} rows={problems} tz={tz} clock={clock} open={openKeys} toggle={toggle} cur={cur} nav={nav} mark={mark} check={check} chk={chk} copy={copy} busy={busy} />}
          {tab === "p" && <LabelNote v={peers} empty={base.length === 0} />}
          {tab === "a" && <ArrivalsList rows={arrivals} tz={tz} clock={clock} more={v.arrivalsMore} />}
          {tab === "v" && <SavedViews views={views} open={applyView} drop={(n) => setViews(P.dropView(store(), n, views))} />}
        </div>
        <section className="drf-only" aria-label="Only in Anexomail">{P.ONLY_BOXES.map((b) => <div key={b.title}><b>{b.title}</b>{b.text}</div>)}</section>
        <div className="drf-find drf-past" style={{ alignItems: "center", margin: "12px 0 0" }} role="group" aria-label="Test traffic and past moment">
          <label className="drf-sw"><input type="checkbox" role="switch" checked={test} onChange={(e) => setTest(e.target.checked)} /><span>{P.TEST_SWITCH.label}<small style={{ display: "block", color: "var(--mute)", fontSize: 11.5 }}>{P.TEST_SWITCH.note}</small></span></label>
          <span className="drf-note" style={{ margin: "0 4px 0 auto" }}>See this screen as it was at</span>
          <div className="drf-seg" role="group" aria-label="Quick past moments">{P.PAST_PRESETS.map((x) => <button key={x.id} type="button" aria-pressed={false} onClick={() => setAsOf(P.pastAt(clock, x.id))}>{x.label}</button>)}</div>
          <input type="datetime-local" value={asOf === null ? "" : dateInput(asOf)} min={dateInput(P.pastBounds(clock).min)} max={dateInput(P.pastBounds(clock).max)} onChange={(e) => { const m = Date.parse(e.target.value); if (!Number.isFinite(m)) setAsOf(null); else if (P.pastValid(m, clock)) setAsOf(m); else setMsg("Pick a moment between 90 days ago and now."); }} aria-label="Past moment" />
          {asOf !== null && <button type="button" className="drf-btn alt" onClick={() => setAsOf(null)}>Back to now</button>}
          <p className="drf-note" style={{ margin: 0, flex: "1 1 100%" }}>{P.pastWords(asOf, tz, clock)}</p>
        </div>
        <p className="drf-foot">{P.KEYS_LINE}</p>
      </>}
      {msg && <div className="drf-toast" role="status">{msg}</div>}
    </div>
  );
}

function Chart({ v, tz, range, setRange, from, to, setFrom, setTo }: { v: P.View; tz: P.Tz; range: P.Range; setRange: (r: P.Range) => void; from: string; to: string; setFrom: (s: string) => void; setTo: (s: string) => void }) {
  const c = P.chartModel(v, tz);
  return <section className="drf-box"><div className="drf-hd"><h3 className="drf-h3">{P.CHART_TITLE}</h3>
    <div className="drf-seg" role="group" aria-label="Time range">{P.RANGES.map((r) => <button key={r.id} type="button" aria-pressed={range === r.id} onClick={() => setRange(r.id)}>{r.label}</button>)}</div></div>
    {range === "custom" && <div className="drf-dates" style={{ margin: "0 0 10px" }}><label style={{ color: "var(--mute)", fontSize: 13 }}>From <input type="datetime-local" value={from} onChange={(e) => setFrom(e.target.value)} /></label><label style={{ color: "var(--mute)", fontSize: 13 }}>To <input type="datetime-local" value={to} onChange={(e) => setTo(e.target.value)} /></label>{(!from || !to) && <span className="drf-note">Pick both dates to draw the chart.</span>}</div>}
    {!c.enough ? <p role="status" className="drf-note"><b>{P.chartTooFew(c.seen)}</b></p> : <div role="img" aria-label={`Bar chart of arrivals, ${v.tiles.accepted} accepted and ${v.tiles.refused} refused`}>
      <div className="drf-plot">{c.bars.map((b, i) => <span key={i} title={b.title}>{b.refH > 0 && <i className="r" style={{ height: `${b.refH}%` }} />}<i className="a" style={{ height: `${Math.max(b.accH, 2)}%` }} /></span>)}
        <svg className="drf-svg" viewBox="0 0 240 96" preserveAspectRatio="none" aria-hidden="true"><line x1="0" x2="240" y1={c.limitY} y2={c.limitY} stroke="#e6c36a" strokeWidth="1" strokeDasharray="3 3" vectorEffect="non-scaling-stroke" />{c.runs.map((r, i) => <polyline key={i} points={r} fill="none" stroke="#a78bfa" strokeWidth="1.5" vectorEffect="non-scaling-stroke" />)}{c.dots.map((d, i) => <line key={`d${i}`} x1={d.x} x2={d.x} y1={d.y} y2={d.y} stroke="#a78bfa" strokeWidth="6" strokeLinecap="round" vectorEffect="non-scaling-stroke" />)}</svg></div>
      <div className="drf-lab"><span>{c.labels[0]}</span><span>{c.labels[1]}</span><span>{c.labels[2]}</span></div>
      <div className="drf-leg">{P.LEGEND.map((l) => <span key={l.id}><i style={{ background: l.color }} />{l.label}</span>)}</div></div>}</section>;
}

function Problems({ v, peers, rows, tz, clock, open: openKeys, toggle, cur, nav, mark, check, chk, copy, busy }: { v: P.View; peers: PE.View | null; rows: P.Problem[]; tz: P.Tz; clock: number; open: string[]; toggle: (s: string) => void; cur: number; nav?: Nav; mark: (pk: string) => Promise<void>; check: (pk: string) => Promise<void>; chk: Record<string, string>; copy: (t: string, d: string) => Promise<void>; busy: string }) {
  if (rows.length === 0) return <p role="status" className="drf-note"><b>{v.problems.length === 0 ? "No refused crossing in this time range." : "No problem matches."}</b><br />{v.problems.length === 0 ? "Everything Executive Command sent was accepted, or nothing was sent." : "Change the filter or the search."}</p>;
  return <ul className="drf-rows">{rows.map((p, i) => { const chip = P.chipOf(p, clock), open = openKeys.includes(p.pk); return <li key={p.pk} className="drf-prow" data-open={open}>
    <button type="button" aria-expanded={open} data-cur={cur === i ? "1" : "0"} onClick={() => toggle(p.pk)}>
      <span className="y"><b>{P.problemTitle(p)}</b><small>{P.problemDetail(p)}</small></span>
      <span className="drf-spark" title="Arrivals over the last 8 hours" aria-hidden="true">{P.sparkHeights(p.spark).map((h, k) => <i key={k} style={{ height: `${h}%` }} />)}</span>
      <span className="n">seen {p.n} time{p.n === 1 ? "" : "s"}<br />last {P.fmtTime(p.lastAt, tz, clock)}</span>
      <span className="drf-pill" data-t={chip.tone}>{chip.label}</span></button>
    {open && <Open p={p} peers={peers} tz={tz} clock={clock} nav={nav} mark={mark} check={check} chk={chk[p.pk]} copy={copy} busy={busy} />}</li>; })}</ul>;
}

function Open({ p, peers, tz, clock, nav, mark, check, chk, copy, busy }: { p: P.Problem; peers: PE.View | null; tz: P.Tz; clock: number; nav?: Nav; mark: (pk: string) => Promise<void>; check: (pk: string) => Promise<void>; chk?: string; copy: (t: string, d: string) => Promise<void>; busy: string }) {
  const j = P.journey(p, tz, clock), t = P.timelineWords(p, tz, clock), go = P.goOf(p), sig = P.sigChips(p);
  return <div className="drf-d">
    <h3 className="drf-h3">The whole journey</h3>
    <div className="drf-trace">{j.map((s) => <div key={s.title} title={s.hint} style={{ ["--dot" as string]: P.DOT_COLOR[s.dot], ["--c" as string]: `${P.DOT_COLOR[s.dot]}55` }}><b>{s.title}</b>{s.text}</div>)}</div>
    <div className="drf-dg">
      <div><h3 className="drf-h3">What the Hub saw</h3><div className="drf-tl">{t.map((e, i) => <div key={i} title={e.hint} style={{ ["--dot" as string]: e.when === "Next" ? "#e6c36a" : P.DOT_COLOR[e.dot] }}>{e.text}{e.when && <small>{e.when}</small>}</div>)}</div></div>
      <div><h3 className="drf-h3">Details</h3>
        <dl><dt>Request number</dt><dd>{p.requestId ?? "None (read request)"}</dd><dt>Company</dt><dd>{p.company ?? "None"}</dd><PeerRows v={peers} pk={p.pk} keyId={p.keyId} utc={tz === "utc"} /><dt>Reason</dt><dd>{P.reasonWords(p.why)}</dd><dt>Detail</dt><dd>{P.detailOnly(p)}</dd><dt>Arrivals seen</dt><dd>{p.n}</dd><dt>Record line</dt><dd>{P.recordLine(p)}</dd></dl>
        <div className="drf-act" style={{ margin: "0 0 10px" }}>{sig.map((s) => <span key={s.label} className="drf-pill" data-t={s.ok === true ? "blue" : "mute"} title={s.text}>{s.text}</span>)}</div>
        <div className="drf-next"><b>What happens next</b><br />{P.nextWords(p, clock)}</div>
        <div className="drf-act">
          <button type="button" className="drf-btn" aria-keyshortcuts="C" onClick={() => void copy(p.requestId ?? p.pk, "Request number copied.")}>Copy request number</button>
          {nav && <button type="button" className="drf-btn" onClick={() => nav(go.path)}>{go.label}</button>}
          <button type="button" className="drf-btn" disabled={busy === "check"} onClick={() => void check(p.pk)}>{busy === "check" ? "Checking…" : "Check record"}</button>
          {P.canMark(p) && <button type="button" className="drf-btn alt" aria-keyshortcuts="A" disabled={busy === "mark"} onClick={() => void mark(p.pk)}>Mark seen</button>}
          <button type="button" className="drf-btn alt" onClick={() => { let o = ""; try { o = window.location.origin; } catch { o = ""; } void copy(P.linkFor(o, p.pk), "Link copied."); }}>Copy link</button>
        </div>
        {chk && <p role="status" className="drf-note" style={{ margin: "10px 0 0" }}>{chk}</p>}
      </div>
    </div>
  </div>;
}

function ArrivalsList({ rows, tz, clock, more }: { rows: P.Arrival[]; tz: P.Tz; clock: number; more: boolean }) {
  if (rows.length === 0) return <p role="status" className="drf-note"><b>No arrival in this time range.</b></p>;
  return <div><ul className="drf-rows">{rows.map((a) => { const sg = P.sigChips(a); return <li key={a.id} className="drf-arow">
    <span className="c1">#{a.id}</span><span className="c2">{a.outcome === "accepted" ? "Accepted" : P.reasonWords(a.why)}<br /><small style={{ color: "var(--mute)" }}>{a.requestId ?? `read request, key ${a.keyId}`}{a.company ? ` · ${a.company}` : ""}{a.caseNo ? ` · case ${a.caseNo}` : ""}</small></span>
    <span className="c3">{sg.map((s) => <span key={s.label} className="drf-pill" data-t={s.ok === true ? "blue" : s.ok === false ? "red" : "mute"} title={s.text} style={{ marginRight: 4 }}>{s.ok === true ? "✓" : s.ok === false ? "✗" : "–"} {s.label}</span>)}</span>
    <span className="c3"><span className="drf-pill" data-t={a.outcome === "accepted" ? "blue" : "red"}>{a.outcome === "accepted" ? "Accepted" : "Refused"}</span></span>
    <span className="c4">{P.fmtTime(a.at, tz, clock)}<br />{a.answerMs !== null ? `answered in ${a.answerMs} ms` : "no answer sent"}</span></li>; })}</ul>
    {more && <p className="drf-note">Showing the newest {rows.length}. Export the proof pack to get every line.</p>}</div>;
}

function SavedViews({ views, open, drop }: { views: P.SavedView[]; open: (v: P.SavedView) => void; drop: (n: string) => void }) {
  if (views.length === 0) return <p role="status" className="drf-note" style={{ marginTop: 12 }}><b>No saved views yet.</b><br />Set a filter, search or time range, then press Save this view. Views stay on this device only.</p>;
  return <ul className="drf-rows">{views.map((s) => <li key={s.name} className="drf-arow"><span className="c2" style={{ fontWeight: 600 }}>{s.name}</span><button type="button" className="drf-btn" onClick={() => open(s)}>Open</button><button type="button" className="drf-btn alt" aria-label={`Delete view ${s.name}`} onClick={() => drop(s.name)}>Delete</button></li>)}</ul>;
}
