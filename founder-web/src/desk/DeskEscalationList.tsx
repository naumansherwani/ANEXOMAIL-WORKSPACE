import { useCallback, useEffect, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { reasonLabel, statusWords, companyOk } from "./desk_case_pure";
import { ALL_NOTE, COLS, SIZES, SLOW_NOTE, SORT_NOTE, addView, answerTarget, dropView, dueWords, facetWords, facetsBody, infoWords, page2Body, parseDetail, parseFacets, parsePage2, readSize, readViews, readVis, routeWords, setCol, showCase, WHERE_NOTE, timeWords, writeSize, writeViews, writeVis, type ColKey, type Detail, type Dir, type Facets, type Page2, type PageRow, type Query, type Size, type View, type Vis } from "./desk_list_pure";
import { readRow, setRow } from "./desk_settings_pure";
import { caseLink } from "./desk_case_detail_pure";

/** ADMIN DESK (RESOLUTION HUB) D5c part 4 LISTS U8: the Escalations list inside the Escalations sidebar item. Every page is a signed answer checked in the kernel (Ed25519 AND ML-DSA-65); a page that cannot be proven shows "Data unavailable" and keeps nothing.
 *  Keyset paging (AD68): first, previous, next, last; no jump to a page number. Hub colours as they are; the cinematic parts (aurora comes from the shell, edge light here) sit on top and stop under reduced motion or their own switch. */
const CSS = `
.dl{position:relative;overflow:hidden;display:grid;gap:12px;padding:14px;border:1px solid var(--line);border-radius:18px;background:var(--glass);box-shadow:0 10px 30px rgba(2,8,22,.35)}
.dl:fullscreen{padding:24px;background:#0A1730;overflow:auto;border-radius:0}
.dl-edge{position:absolute;left:0;top:0;width:100%;height:2px;pointer-events:none;background:linear-gradient(90deg,transparent,#2c4f93,#8FB8FF,#eaf2ff,#8FB8FF,#2c4f93,transparent);background-size:50% 100%;background-repeat:no-repeat;animation:dlrail 4s ease-in-out infinite alternate;will-change:background-position}
@keyframes dlrail{from{background-position:-10% 0}to{background-position:110% 0}}
html[data-hub-reduce="on"] .dl-edge,html[data-hub-listlight="off"] .dl-edge{animation:none;display:none}
@media (prefers-reduced-motion:reduce){.dl-edge{animation:none;display:none}}
.dl h3{margin:0;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dl-bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center}
.dl input,.dl select,.dl button{font:inherit;color:inherit;min-height:44px;border-radius:12px;border:1px solid #8FB8FF;background:rgba(143,184,255,.12);padding:0 12px;cursor:pointer;min-width:0;max-width:100%}
.dl input[type=search],.dl input[type=date],.dl input[type=text]{cursor:text;background:rgba(255,255,255,.04);border-color:var(--line);color-scheme:dark}.dl select{color-scheme:dark}
.dl button:hover,.dl select:hover{background:rgba(143,184,255,.12)}.dl button:disabled{opacity:.4;cursor:not-allowed}
.dl button:focus-visible,.dl input:focus-visible,.dl select:focus-visible,.dl [tabindex]:focus-visible{outline:2px solid #8FB8FF;outline-offset:2px}
.dl-grow{flex:1 1 180px}.dl-menu{position:relative}.dl-pop{position:absolute;z-index:6;top:50px;left:0;min-width:220px;padding:10px;border:1px solid var(--line);border-radius:14px;background:rgba(10,18,38,.97)}
.dl-pop label{display:flex;align-items:center;gap:10px;min-height:44px;font-size:14px;cursor:pointer}.dl-pop button{width:100%;margin-top:6px;text-align:left}
.dl-seg{display:inline-flex;border:1px solid #8FB8FF;border-radius:12px;overflow:hidden}.dl-seg button{border:0;border-radius:0;background:transparent}.dl-seg button[aria-pressed=true]{background:rgba(143,184,255,.28)}
.dl-sel{display:flex;flex-wrap:wrap;gap:8px;align-items:center;border:1px solid #8FB8FF;border-radius:12px;padding:6px 10px;background:rgba(143,184,255,.12);box-shadow:0 0 22px rgba(74,118,196,.25)}
.dl-tw{overflow-x:auto;max-width:100%}.dl td[data-k=state],.dl td[data-k=reason]{white-space:normal;min-width:9rem;line-height:1.3;padding-block:6px}.dl table{width:100%;border-collapse:collapse;font-size:14px;min-width:640px}.dl th,.dl td{text-align:left;padding:0 12px;height:48px;border-bottom:1px solid var(--line);white-space:nowrap}
.dl[data-density=compact] th,.dl[data-density=compact] td{height:36px}.dl th{font-size:11px;letter-spacing:.1em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dl th button{border:0;background:transparent !important;padding:0;font-size:11px;letter-spacing:.1em;text-transform:uppercase;color:var(--mute);font-weight:600}.dl th button[data-on=true]{color:var(--ink)}
.dl tr[data-sel=true] td{background:rgba(143,184,255,.14);box-shadow:inset 0 0 18px rgba(143,184,255,.10)}.dl tr[data-sel=true] td:first-child{box-shadow:inset 3px 0 0 #8FB8FF}
.dl input[type=checkbox]{width:20px;height:20px;min-height:0;accent-color:#8FB8FF;padding:0}.dl td.c,.dl th.c{width:44px}
.dl-pill{display:inline-block;padding:3px 10px;border-radius:99px;font-size:12px;font-weight:600;border:1px solid var(--line)}
.dl-pill[data-p=urgent]{background:rgba(255,107,122,.14);color:#ff9aa6;border-color:rgba(255,107,122,.35)}.dl-pill[data-p=high]{background:rgba(230,184,79,.14);color:#e6c36a;border-color:rgba(230,184,79,.35)}.dl-pill[data-p=normal]{background:rgba(143,184,255,.12);color:#8FB8FF;border-color:#8FB8FF}
.dl-foot{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;font-size:13px;color:var(--mute)}.dl-pg{display:flex;flex-wrap:wrap;gap:6px;align-items:center}.dl-pg button{min-width:44px}
.dl-where{margin:0;display:grid;gap:8px;grid-template-columns:repeat(auto-fit,minmax(min(100%,18rem),1fr))}.dl-where div{padding:10px 12px;border:1px solid var(--line);border-radius:12px}.dl-where dt{font-weight:600;font-size:13px}.dl-where dd{margin:4px 0 0;font-size:13px;color:var(--mute)}
.dl-h{background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent !important;width:fit-content}
.dl-facets{display:flex;flex-wrap:wrap;gap:6px}.dl-facets span{padding:4px 10px;border:1px solid var(--line);border-radius:99px;font-size:12px;color:var(--mute)}.dl-facets span[data-late=true]{background:rgba(255,107,122,.14);color:#ff9aa6;border-color:rgba(255,107,122,.35)}
.dl-tl{list-style:none;margin:4px 0 0;padding:0 0 0 14px;border-left:2px solid #8FB8FF;display:grid;gap:8px}.dl-tl li{display:flex;justify-content:space-between;gap:12px;font-size:13px}.dl-tl span{color:var(--mute)}
.dl-cards{display:none}.dl-hint{margin:0;font-size:12px;color:var(--mute)}.dl-det{display:grid;gap:6px;padding:12px 14px;border:1px solid var(--line);border-radius:14px}.dl-det div{display:flex;justify-content:space-between;gap:12px;font-size:14px}.dl-det span:first-child{color:var(--mute)}
@media(max-width:640px){.dl-tw{display:none}.dl-cards{display:grid;gap:10px}.dl-card{border:1px solid var(--line);border-radius:14px;padding:12px;display:grid;gap:6px;background:rgba(255,255,255,.03)}.dl-card[data-sel=true]{background:rgba(143,184,255,.14)}.dl-card .r{display:flex;justify-content:space-between;gap:8px;font-size:13px}.dl-card .k{color:var(--mute)}}`;

const cell = (r: PageRow, k: ColKey, now: number) => k === "case" ? <b>{showCase(r.caseNo)}</b> : k === "reason" ? reasonLabel(r.reason) : k === "company" ? r.company : k === "urgency" ? <span className="dl-pill" data-p={r.priority}>{r.priority[0].toUpperCase() + r.priority.slice(1)}</span> : k === "due" ? dueWords(r, now) : statusWords(r.status);

export function DeskEscalationList({ role = "", nav }: { role?: string; nav?: (to: string) => void }) {
  const chair = role.trim().toLowerCase() === "owner";
  const [qy, setQy] = useState<Query>({ company: "", q: "", from: "", to: "", size: readSize() });
  const [page, setPage] = useState<Page2 | null>(null), [facets, setFacets] = useState<Facets | null>(null), [all, setAll] = useState(false), [det, setDet] = useState<Detail | null>(null), [detBad, setDetBad] = useState(false), [bad, setBad] = useState(false), [busy, setBusy] = useState(false), [msg, setMsg] = useState("");
  const [vis, setVis] = useState<Vis>(readVis()), [sort, setSort] = useState<ColKey>("due"), [asc, setAsc] = useState(false), [views, setViews] = useState<View[]>(readViews());
  const [sel, setSel] = useState<Set<string>>(new Set()), [menu, setMenu] = useState<"" | "cols" | "views">(""), [openAt, setOpenAt] = useState<number | null>(null), [full, setFull] = useState(false);
  const [density, setDensity] = useState(readRow("appearance.density")), [now, setNow] = useState(Date.now());
  const box = useRef<HTMLDivElement>(null), seq = useRef(0), sortR = useRef<{ sort: ColKey; asc: boolean; all: boolean }>({ sort: "due", asc: false, all: false }), last = useRef<{ dir: Dir; cursor: string | null }>({ dir: "first", cursor: null });
  const companyBad = qy.company.trim() !== "" && !companyOk(qy.company);

  const load = useCallback(async (dir: Dir, cursor: string | null, q: Query, so: ColKey = sortR.current.sort, up: boolean = sortR.current.asc, al: boolean = sortR.current.all) => {
    const my = ++seq.current; setBusy(true); setBad(false); last.current = { dir, cursor };
    try {
      const r = await deskCall("POST", "/desk/v1/escalations/page2", page2Body({ ...q, all: al, sort: so, asc: up }, dir, cursor));
      if (my !== seq.current) return;                       // a slower earlier answer is dropped
      const p = r.status === 200 ? parsePage2(r.json) : null;
      if (p) { setPage(p); setNow(Date.now()); } else { setPage(null); setBad(true); }
    } catch { if (my === seq.current) { setPage(null); setBad(true); } }
    if (my === seq.current) setBusy(false);
  }, []);
  // a new question (search, dates, size, company, sort, all companies) starts again from the first page; the counts follow the same question
  useEffect(() => { if (companyBad) return; sortR.current = { sort, asc, all }; const t = setTimeout(() => {
    void load("first", null, qy, sort, asc, all);
    deskCall("POST", "/desk/v1/escalations/facets", facetsBody({ ...qy, all, sort, asc })).then((r) => setFacets(r.status === 200 ? parseFacets(r.json) : null), () => setFacets(null));
  }, 250); return () => clearTimeout(t); }, [qy, companyBad, load, sort, asc, all]);
  // Open selected: the case with its whole timeline comes from the detail door, kernel-checked like every answer
  useEffect(() => { setDet(null); setDetBad(false); if (openAt === null) return; const ch = (page ? page.rows : []).filter((r) => sel.has(r.caseNo)); const c = ch[Math.min(openAt, ch.length - 1)]; if (!c) return; let live = true;
    deskCall("POST", "/desk/v1/escalations/detail", { case_no: c.caseNo }).then((r) => { if (!live) return; const d = r.status === 200 ? parseDetail(r.json) : null; if (d) setDet(d); else setDetBad(true); }, () => { if (live) setDetBad(true); });
    return () => { live = false; }; }, [openAt, page, sel]);
  useEffect(() => { const f = () => setFull(document.fullscreenElement === box.current); document.addEventListener("fullscreenchange", f); return () => document.removeEventListener("fullscreenchange", f); }, []);

  const rows: PageRow[] = page ? page.rows : [], cols = COLS.filter((c) => vis[c[0]]);
  const toggle = (no: string, on: boolean) => setSel((s) => { const n = new Set(s); if (on) n.add(no); else n.delete(no); return n; });
  const allOn = rows.length > 0 && rows.every((r) => sel.has(r.caseNo));
  const chosen = rows.filter((r) => sel.has(r.caseNo)), shown = openAt !== null && chosen.length > 0 ? chosen[Math.min(openAt, chosen.length - 1)] : null;
  const headClick = (k: ColKey) => { if (sort === k) setAsc(!asc); else { setSort(k); setAsc(true); } };
  const pickCol = (k: ColKey, on: boolean) => { const v = setCol(vis, k, on); setVis(v); writeVis(v); };
  const saveView = () => { const nv: View = { name: `View ${views.length + 1} (${COLS.find((c) => c[0] === sort)?.[1] ?? sort})`, q: qy.q, from: qy.from, to: qy.to, size: qy.size, sort, asc, vis }; const n = addView(views, nv); setViews(n); writeViews(n); setMsg("View saved on this device."); };
  const useView = (v: View) => { setQy({ ...qy, q: v.q, from: v.from, to: v.to, size: v.size }); setSort(v.sort); setAsc(v.asc); setVis(v.vis); setMenu(""); setMsg(`Showing ${v.name}.`); };
  const setSize = (n: Size) => { writeSize(n); setQy({ ...qy, size: n }); };
  const setDens = (d: string) => { setRow("appearance.density", d); setDensity(d); };
  const goFull = async () => { try { if (document.fullscreenElement) await document.exitFullscreen(); else await box.current?.requestFullscreen(); } catch { setMsg("Full screen is not allowed here."); } };
  const reload = () => { setMsg("Reloaded."); void load(last.current.dir, last.current.cursor, qy); };

  return (
    <div className="dl" ref={box} data-density={density} aria-label="Escalations list"><style>{CSS}</style><div className="dl-edge" aria-hidden="true" />
      <h3 className="dl-h">All cases</h3>
      <dl className="dl-where">{WHERE_NOTE.map(([k, v]) => (<div key={k}><dt>{k}</dt><dd>{v}</dd></div>))}</dl>
      <div className="dl-bar">
        <input className="dl-grow" type="search" placeholder="Search case number or company" aria-label="Search case number or company" value={qy.q} onChange={(e) => setQy({ ...qy, q: e.target.value })} />
        <input type="text" placeholder="Company (optional)" aria-label="Company reference, optional" aria-invalid={companyBad} value={qy.company} onChange={(e) => setQy({ ...qy, company: e.target.value })} autoComplete="off" spellCheck={false} />
        <input type="date" aria-label="From date" value={qy.from} onChange={(e) => setQy({ ...qy, from: e.target.value })} /><input type="date" aria-label="To date" value={qy.to} onChange={(e) => setQy({ ...qy, to: e.target.value })} />
        <div className="dl-menu"><button type="button" aria-expanded={menu === "cols"} onClick={() => setMenu(menu === "cols" ? "" : "cols")}>Columns</button>
          {menu === "cols" && <div className="dl-pop">{COLS.map((c) => (<label key={c[0]}><input type="checkbox" checked={vis[c[0]]} onChange={(e) => pickCol(c[0], e.target.checked)} /> {c[1]}</label>))}</div>}</div>
        <div className="dl-menu"><button type="button" aria-expanded={menu === "views"} onClick={() => setMenu(menu === "views" ? "" : "views")}>Saved views</button>
          {menu === "views" && <div className="dl-pop"><button type="button" onClick={saveView}>Save this view</button>{views.map((v) => (<div key={v.name} style={{ display: "flex", gap: 6 }}><button type="button" onClick={() => useView(v)}>{v.name}</button><button type="button" aria-label={`Delete ${v.name}`} style={{ width: 44 }} onClick={() => { const n = dropView(views, v.name); setViews(n); writeViews(n); }}>×</button></div>))}</div>}</div>
        <span className="dl-seg" role="group" aria-label="Row height"><button type="button" aria-pressed={density !== "compact"} onClick={() => setDens("comfortable")}>Comfortable</button><button type="button" aria-pressed={density === "compact"} onClick={() => setDens("compact")}>Compact</button></span>
        {chair && <button type="button" aria-pressed={all} disabled={qy.company.trim() !== ""} onClick={() => setAll(!all)}>{ALL_NOTE}</button>}
        <button type="button" onClick={reload} disabled={busy}>Reload</button>
        <button type="button" onClick={() => void goFull()} aria-pressed={full}>{full ? "Leave full screen" : "Full screen"}</button>
      </div>
      {companyBad && <p role="status" className="dl-hint">The company reference can have letters, numbers and . _ : - only (3 to 64).</p>}
      {sel.size > 0 && <div className="dl-sel" role="status"><span>{sel.size} selected</span><button type="button" onClick={() => setOpenAt(0)}>Open selected</button><button type="button" onClick={() => { setSel(new Set()); setOpenAt(null); }}>Clear</button></div>}
      {facets && <div className="dl-facets" role="status">{facetWords(facets).map((w, i) => (<span key={i} data-late={i === 1 && facets.late > 0}>{w}</span>))}</div>}
      {page?.slow && <p role="status" className="dl-hint">{SLOW_NOTE}</p>}
      {bad && <p role="status"><b>{UNAVAILABLE_TEXT}</b> This page of cases could not be verified, so none are shown.</p>}
      {!bad && page === null && <small>Loading…</small>}
      {page && !bad && <>
        <div className="dl-tw"><table><thead><tr><th className="c"><input type="checkbox" aria-label="Select all on this page" checked={allOn} onChange={(e) => setSel((s) => { const n = new Set(s); rows.forEach((r) => (e.target.checked ? n.add(r.caseNo) : n.delete(r.caseNo))); return n; })} /></th>
          {cols.map((c) => (<th key={c[0]} aria-sort={sort === c[0] ? (asc ? "ascending" : "descending") : "none"}><button type="button" data-on={sort === c[0]} onClick={() => headClick(c[0])}>{c[1]}{sort === c[0] ? (asc ? " ↑" : " ↓") : ""}</button></th>))}</tr></thead>
          <tbody>{rows.length === 0 ? <tr><td colSpan={cols.length + 1} style={{ padding: 24, color: "var(--mute)" }}>No cases match. Clear the search or the dates.</td></tr> : rows.map((r) => (<tr key={r.caseNo} data-sel={sel.has(r.caseNo)}><td className="c"><input type="checkbox" aria-label={`Select ${r.caseNo}`} checked={sel.has(r.caseNo)} onChange={(e) => toggle(r.caseNo, e.target.checked)} /></td>{cols.map((c) => (<td key={c[0]} data-k={c[0]}>{cell(r, c[0], now)}</td>))}</tr>))}</tbody></table></div>
        <div className="dl-cards">{rows.map((r) => (<div key={r.caseNo} className="dl-card" data-sel={sel.has(r.caseNo)}><div className="r"><label><input type="checkbox" aria-label={`Select ${r.caseNo}`} checked={sel.has(r.caseNo)} onChange={(e) => toggle(r.caseNo, e.target.checked)} /> <b>{showCase(r.caseNo)}</b></label><span className="dl-pill" data-p={r.priority}>{r.priority[0].toUpperCase() + r.priority.slice(1)}</span></div>{cols.filter((c) => c[0] !== "case" && c[0] !== "urgency").map((c) => (<div key={c[0]} className="r"><span className="k">{c[1]}</span><span>{cell(r, c[0], now)}</span></div>))}</div>))}</div>
        <div className="dl-foot" role="status" aria-live="polite"><span>{infoWords(rows.length, page)}</span>
          <span className="dl-pg"><label>Rows <select value={qy.size} onChange={(e) => setSize(Number(e.target.value) as Size)}>{SIZES.map((n) => (<option key={n} value={n}>{n}</option>))}</select></label>
            <button type="button" disabled={busy || !page.hasPrev} onClick={() => void load("first", null, qy)}>First</button>
            <button type="button" disabled={busy || !page.hasPrev || page.prevCursor === null} onClick={() => void load("prev", page.prevCursor, qy)}>Previous</button>
            <button type="button" disabled={busy || !page.hasNext || page.nextCursor === null} onClick={() => void load("next", page.nextCursor, qy)}>Next</button>
            <button type="button" disabled={busy || !page.hasNext} onClick={() => void load("last", null, qy)}>Last</button></span></div>
        <p className="dl-hint">{SORT_NOTE}</p>
      </>}
      {msg && <p role="status" className="dl-hint">{msg}</p>}
      {shown && <section className="dl-det" aria-label="Selected case"><div><b>{showCase(shown.caseNo)}</b><span>{(openAt ?? 0) + 1} of {chosen.length}</span>{nav && <a className="dl-btn" style={{display:"inline-flex",alignItems:"center",minHeight:44,padding:"0 14px"}} href={caseLink(showCase(shown.caseNo))} onClick={(e) => { e.preventDefault(); nav(caseLink(showCase(shown.caseNo))); }}>Open the case page</a>}</div>
        <div><span>Reason</span><span>{reasonLabel(shown.reason)}</span></div><div><span>Company</span><span>{shown.company}</span></div><div><span>Goes to</span><span>{routeWords(shown)}</span></div>
        <div><span>Arrived</span><span>{timeWords(shown.createdAt)}</span></div><div><span>Due</span><span>{dueWords(shown, now)} · target {answerTarget(shown)}</span></div><div><span>State</span><span>{statusWords(shown.status)}</span></div>
        {detBad && <p role="status" className="dl-hint"><b>{UNAVAILABLE_TEXT}</b> The timeline of this case could not be verified.</p>}
        {det && det.caseNo === shown.caseNo && <ol className="dl-tl" aria-label="Timeline">{det.events.map((e, i) => (<li key={i}><b>{statusWords(e.kind)}</b><span>{timeWords(e.at)}</span></li>))}</ol>}
        <div style={{ gap: 8, justifyContent: "flex-start" }}><button type="button" disabled={(openAt ?? 0) === 0} onClick={() => setOpenAt((openAt ?? 0) - 1)}>Previous case</button><button type="button" disabled={(openAt ?? 0) >= chosen.length - 1} onClick={() => setOpenAt((openAt ?? 0) + 1)}>Next case</button><button type="button" onClick={() => setOpenAt(null)}>Close</button></div></section>}
    </div>
  );
}
