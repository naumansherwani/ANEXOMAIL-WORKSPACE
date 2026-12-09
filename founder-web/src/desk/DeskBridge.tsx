import { useCallback, useEffect, useState } from "react";
import { deskCall } from "./desk_kernel";
import { BRIDGE } from "./desk_plain_pure";
import type { Nav } from "./DeskNav";
import { DeskBridgeRefused } from "./DeskBridgeRefused";
import { DeskBridgeReliability } from "./DeskBridgeReliability";
import { loadState, tap } from "./desk_vault";
import { pickKey } from "./desk_vault_lock_pure";
import {
  LEASE_MINUTES, LEASE_WORDS, SECURITY_WORDS, UNAVAILABLE, agoWords, availWords, barCells, checkWords, parseAvail, parseCheck, type Avail, type CheckView, attention, closeBody, dueWords, filterCases, filterCounts, isAdministrator, keyAgeWords, keyLabel, kpiCards, openBody, parseLease, parseScreen,
  priorityWords, purposeWords, reasonWords, refusalGroups, remainingWords, statusWords, tabsFor, type CaseRow, type LeaseView, type Screen, type TabId,
} from "./desk_bridge_screen_pure";

/** ADMIN DESK BL-29CC1-D5 (2 Dec 2026): the Bridge screen = the Executive Command link. ONE code for 390 / 820 / 1200+ (fluid grids, 44 px targets, no sideways scroll). Role aware: an Agent reads, the Administrator also has the Security tab.
 *  Every answer is kernel-verified through deskCall (Rule 52); a bad answer shows "Data unavailable" and keeps nothing. The screen polls the one read door every 15 s (no WebSocket). Tabs, filters, KPI cards and all words come from desk_bridge_screen_pure.ts (config). */
const CSS = `
.dbr{display:grid;gap:16px;margin-top:6px}.dbr *{box-sizing:border-box}.dbr-box{padding:16px 18px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.dbr-box h3{margin:0 0 10px;font-size:12px;letter-spacing:.12em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dbr-head{display:flex;flex-wrap:wrap;gap:10px 14px;align-items:center}.dbr-head p{margin:0;color:var(--mute);max-width:46rem;line-height:1.5}
.dbr-pill{display:inline-block;padding:3px 11px;border-radius:999px;font-size:12px;border:1px solid var(--line)}.dbr-pill[data-t="ok"]{background:rgba(80,200,140,.14);color:#7fd1a0;border-color:rgba(80,200,140,.35)}
.dbr-pill[data-t="bad"]{background:rgba(255,107,122,.14);color:#ff9aa6;border-color:rgba(255,107,122,.35)}.dbr-pill[data-t="warn"]{background:rgba(230,184,79,.14);color:#e6c36a;border-color:rgba(230,184,79,.35)}.dbr-pill[data-t="plain"]{color:var(--mute)}
.dbr-tabs{display:flex;gap:2px;border-bottom:1px solid var(--line);overflow-x:auto}.dbr-tab{min-height:44px;padding:0 16px;background:transparent;border:0;border-bottom:2px solid transparent;color:var(--mute);font:inherit;cursor:pointer;white-space:nowrap}
.dbr-tab[aria-selected="true"]{color:inherit;border-bottom-color:#8FB8FF;font-weight:600}
.dbr-kpis{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,13rem),1fr))}.dbr-kpi{padding:14px 16px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0}
.dbr-kpi small{display:block;color:var(--mute)}.dbr-kpi b{display:block;font-size:26px;font-weight:300;letter-spacing:-.01em;margin:4px 0}.dbr-kpi[data-t="bad"] small:last-child{color:#ff9aa6}.dbr-kpi[data-t="warn"] small:last-child{color:#e6c36a}
.dbr-two{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,20rem),1fr))}
.dbr-li{display:flex;gap:10px;align-items:flex-start;line-height:1.45;margin:6px 0}.dbr-dot{margin-top:6px;width:8px;height:8px;border-radius:50%;flex:none;background:#8FB8FF}.dbr-dot[data-t="bad"]{background:#ff6b7a}.dbr-dot[data-t="warn"]{background:#e6b84f}
.dbr-bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between}.dbr-chips{display:flex;flex-wrap:wrap;gap:6px}
.dbr-chip{min-height:44px;padding:0 14px;border-radius:999px;border:1px solid var(--line);background:transparent;color:inherit;font:inherit;cursor:pointer}.dbr-chip[aria-pressed="true"]{border-color:#8FB8FF;background:rgba(143,184,255,.14)}
.dbr input,.dbr select{min-height:44px;padding:10px 12px;border-radius:12px;border:1px solid var(--line);background:var(--glass);color:inherit;font:inherit;min-width:0;max-width:100%}
.dbr-btn{min-height:44px;padding:0 18px;border-radius:12px;border:1px solid rgba(160,200,255,.5);background:rgba(120,170,255,.16);color:inherit;font:inherit;cursor:pointer}.dbr-btn:disabled{opacity:.5;cursor:default}
.dbr-btn[data-t="bad"]{border-color:rgba(255,107,122,.5);background:rgba(255,107,122,.12)}
.dbr button:focus-visible,.dbr input:focus-visible{outline:2px solid #8FB8FF;outline-offset:3px}
.dbr-rows{list-style:none;margin:0;padding:0}.dbr-row{display:flex;flex-wrap:wrap;gap:4px 14px;align-items:center;width:100%;text-align:left;border:0;border-top:1px solid var(--line);background:transparent;color:inherit;font:inherit;padding:12px 4px;min-height:56px;cursor:pointer}
.dbr-row:hover,.dbr-row[aria-expanded="true"]{background:rgba(143,184,255,.08)}.dbr-row .c1{flex:0 0 6.5rem;font-weight:600}.dbr-row .c2{flex:1 1 14rem;min-width:0}.dbr-row .c3{flex:0 0 auto}.dbr-row .c4{flex:0 1 13rem;text-align:right;margin-left:auto}
.dbr-due[data-t="bad"]{color:#ff9aa6}.dbr-due[data-t="warn"]{color:#e6c36a}.dbr-due[data-t="done"]{color:var(--mute)}
.dbr-draw{position:fixed;top:0;right:0;bottom:0;width:min(26rem,100%);z-index:40;background:#0f1530;border-left:1px solid var(--line);box-shadow:-20px 0 40px rgba(0,0,0,.4);padding:18px;display:grid;gap:12px;align-content:start;overflow:auto}
.dbr-note{color:var(--mute);font-size:13px;line-height:1.6}
.dbr-av{display:grid;grid-template-columns:repeat(24,minmax(0,1fr));gap:3px;margin:10px 0 6px}.dbr-av button{height:44px;padding:0;border:0;border-radius:6px;background:rgba(255,255,255,.07);cursor:pointer;position:relative;overflow:hidden;color:inherit}
.dbr-av button i{position:absolute;left:0;right:0;bottom:0;background:#7fd1a0}.dbr-av button[data-t="future"]{background:transparent;border:1px dashed var(--line);cursor:default}.dbr-av button:focus-visible{outline:2px solid #8FB8FF;outline-offset:2px}
.dbr-how summary{cursor:pointer;min-height:44px;display:flex;align-items:center;color:var(--mute);font-size:13px}.dbr-how[open] summary{color:inherit}
.dbr-avl{display:flex;justify-content:space-between;color:var(--mute);font-size:12px}.dbr-chk li{display:flex;gap:8px;align-items:center;margin:6px 0;list-style:none}.dbr-chk ul{margin:10px 0 0;padding:0}`;
const POLL_MS = 15000;

export function DeskBridge({ role = "", nav }: { role?: string; nav?: Nav }) {
  const admin = isAdministrator(role), tabs = tabsFor(admin);
  const [av, setAv] = useState<Avail | null>(null), [s, setS] = useState<Screen | null>(null), [bad, setBad] = useState(false), [tab, setTab] = useState<TabId>("overview"), [filter, setFilter] = useState("all"), [q, setQ] = useState(""), [sel, setSel] = useState<string | null>(null), [now, setNow] = useState(Date.now());
  const load = useCallback(async () => {
    try { const r = await deskCall("POST", "/desk/v1/bridge/screen", {}); const p = r.status === 200 ? parseScreen(r.json) : null; if (p) { setS(p); setBad(false); } else { setS(null); setBad(true); } } catch { setS(null); setBad(true); }
    try { const r = await deskCall("POST", "/desk/v1/bridge/avail", {}); setAv(r.status === 200 ? parseAvail(r.json) : null); } catch { setAv(null); }
    setNow(Date.now());
  }, []);
  useEffect(() => { void load(); const t = window.setInterval(() => void load(), POLL_MS), c = window.setInterval(() => setNow(Date.now()), 30000); return () => { window.clearInterval(t); window.clearInterval(c); }; }, [load]);
  useEffect(() => { const k = (e: KeyboardEvent) => { if (e.key === "Escape") setSel(null); }; window.addEventListener("keydown", k); return () => window.removeEventListener("keydown", k); }, []);
  const cur = tabs.some((t) => t.id === tab) ? tab : "overview";
  const picked = s?.cases.find((c) => c.caseNo === sel) ?? null;
  return (
    <div className="dbr"><style>{CSS}</style>
      <div className="dbr-head"><h3 style={{ margin: 0, fontWeight: 500, fontSize: 22, letterSpacing: 0, textTransform: "none", color: "inherit" }}>{BRIDGE.title}</h3>
        {s && <span className="dbr-pill" data-t={s.open ? "ok" : "plain"}>{s.open ? BRIDGE.on : <><span className="dsk-hollow" aria-hidden="true" />{BRIDGE.off}</>}</span>}
        <p>{BRIDGE.subline}</p></div>
      <div className="dbr-tabs" role="tablist">{tabs.map((t) => <button key={t.id} type="button" role="tab" className="dbr-tab" aria-selected={cur === t.id} onClick={() => { setTab(t.id); setSel(null); }}>{t.label}{t.id === "escalations" && s ? ` ${s.cases.length}` : ""}</button>)}</div>
      {bad && <p role="alert" className="dbr-box">{UNAVAILABLE}. The Desk could not give a verified answer, so nothing is shown.</p>}
      {!s && !bad && <p role="status">Loading…</p>}
      {s && cur === "overview" && <Overview s={s} av={av} now={now} admin={admin} />}
      {s && (cur === "overview" || cur === "escalations") && <Cases s={s} now={now} filter={filter} setFilter={setFilter} q={q} setQ={setQ} sel={sel} setSel={setSel} nav={nav} />}
      {s && cur === "activity" && <Activity s={s} now={now} />}
      {cur === "refused" && <DeskBridgeRefused nav={nav} />}
      {cur === "reliability" && <DeskBridgeReliability nav={nav} />}
      <p className="dbr-note">{BRIDGE.howBody}</p>
      {picked && <Drawer c={picked} now={now} close={() => setSel(null)} />}
    </div>
  );
}

function Overview({ s, av, now, admin }: { s: Screen; av: Avail | null; now: number; admin: boolean }) {
  const att = attention(s, now, admin), quiet = !s.open && att.length === 1 && att[0].id === "w";
  return <>
    <div className="dbr-kpis">{kpiCards(s.kpi).map((k) => <div key={k.id} className="dbr-kpi" data-t={k.tone}><small>{k.label}</small><b>{k.value}</b><small>{k.note}</small></div>)}</div>
    <AvailBar av={av} />
    <div className="dbr-two">
      <section className="dbr-box"><h3>{BRIDGE.connectionBox}</h3><p style={{ margin: 0 }}>{BRIDGE.lastMessage} <b>{agoWords(s.lastCrossingAt, now)}</b>. {s.open ? <>{BRIDGE.offIn} <b>{remainingWords(s.secondsLeft)}</b>.</> : BRIDGE.offNow}</p>
        {refusalGroups(s.refused).length > 0 ? <ul className="dbr-rows" style={{ marginTop: 10 }}>{refusalGroups(s.refused).map((g) => <li key={g.key} className="dbr-li"><span className="dbr-dot" data-t="warn" aria-hidden="true" />{g.label}: <b>{g.n}</b> in 24 h</li>)}</ul> : <p className="dbr-note">{BRIDGE.noDeclined}</p>}</section>
      <CheckBox />
      <section className="dbr-box"><h3>{quiet ? BRIDGE.quietTitle : BRIDGE.attentionTitle}</h3>{quiet && <p role="status" style={{ margin: "0 0 6px", fontWeight: 600 }}>{BRIDGE.quietHead}</p>}{att.map((a) => <div key={a.id} className="dbr-li"><span className="dbr-dot" data-t={a.tone === "info" ? "" : a.tone} aria-hidden="true" /><span>{a.text}</span></div>)}</section>
    </div></>;
}

/** BL-29CC1-D5b: the last 24 hours as 24 hourly cells (green = the window was open, part-filled = open part of the hour, empty = closed). Each cell is a button with the exact words; nothing is invented for hours before the first record. */
function AvailBar({ av }: { av: Avail | null }) {
  const [pick, setPick] = useState<number | null>(null);
  if (!av) return <section className="dbr-box"><h3>{BRIDGE.barTitle}</h3><p role="status" className="dbr-note">{UNAVAILABLE}.</p></section>;
  const cells = barCells(av);
  return <section className="dbr-box"><h3>{BRIDGE.barTitle}</h3>
    <p style={{ margin: 0 }}>{availWords(av)}</p>
    <div className="dbr-av" role="group" aria-label={BRIDGE.barGroup}>{cells.map((c, i) => <button key={c.startMs} type="button" data-t={c.tone} aria-label={c.label} title={c.label} onClick={() => setPick(pick === i ? null : i)}><i style={{ height: `${c.pct}%` }} /></button>)}</div>
    <div className="dbr-avl" aria-hidden="true"><span>24 hours ago</span><span>Now</span></div>
    <p role="status" className="dbr-note" style={{ margin: "6px 0 0" }}>{pick !== null ? cells[pick].label : BRIDGE.barHint}</p></section>;
}

/** BL-29CC1-D5b: Check records. The Desk recomputes the four records from the first row and says true or false with the row counts and the time. */
function CheckBox() {
  const [v, setV] = useState<CheckView | null>(null), [busy, setBusy] = useState(false), [bad, setBad] = useState(false);
  async function run() { setBusy(true); setBad(false); try { const r = await deskCall("POST", "/desk/v1/bridge/check", {}); const p = r.status === 200 ? parseCheck(r.json) : null; setV(p); setBad(!p); } catch { setV(null); setBad(true); } finally { setBusy(false); } }
  return <section className="dbr-box dbr-chk"><h3>{BRIDGE.recordsTitle}</h3>
    <p style={{ margin: "0 0 10px" }}>{BRIDGE.recordsLine}</p>
    <button type="button" className="dbr-btn" disabled={busy} onClick={() => void run()}>{busy ? "Checking…" : "Check records"}</button>
    {bad && <p role="alert" className="dbr-note">{UNAVAILABLE}. The Desk could not give a verified answer.</p>}
    {v && <div role="status"><p style={{ margin: "10px 0 0" }}><span className="dbr-pill" data-t={v.result === "ok" ? "ok" : "bad"}>{v.result === "ok" ? "✓ Verified" : "Broken"}</span> {checkWords(v)}</p>
      <ul>{v.parts.map((p) => <li key={p.id}><span className="dbr-dot" data-t={p.ok ? "" : "bad"} aria-hidden="true" />{p.ok ? <span aria-hidden="true">✓ </span> : <span aria-hidden="true">✗ </span>}{p.label}: <b>{p.ok ? "matches" : "does not match"}</b>{p.rows ? <small style={{ color: "var(--mute)" }}> ({p.rows} record{p.rows === 1 ? "" : "s"})</small> : null}</li>)}</ul>
      <p className="dbr-note" style={{ margin: 0 }}>Checked {new Date(v.checkedAtMs).toLocaleTimeString()}.</p></div>}</section>;
}

function Cases({ s, now, filter, setFilter, q, setQ, sel, setSel, nav }: { nav?: Nav; s: Screen; now: number; filter: string; setFilter: (f: string) => void; q: string; setQ: (v: string) => void; sel: string | null; setSel: (v: string | null) => void }) {
  const rows = filterCases(s.cases, filter, q, now), counts = filterCounts(s.cases, now);
  return <section className="dbr-box"><div className="dbr-bar"><h3 style={{ margin: 0 }}>Escalations from Executive Command</h3>
    <div className="dbr-chips" role="group" aria-label="Filters">{counts.map((f) => <button key={f.id} type="button" className="dbr-chip" aria-pressed={filter === f.id} onClick={() => setFilter(f.id)}>{f.label} <small>{f.n}</small></button>)}</div></div>
    <label style={{ display: "grid", gap: 6, margin: "12px 0", color: "var(--mute)", fontSize: 13 }}>Search case number, company or topic<input value={q} onChange={(e) => setQ(e.target.value)} autoComplete="off" spellCheck={false} /></label>
    {rows.length === 0 ? <p role="status" className="dbr-note">{s.cases.length === 0 ? <><b>{BRIDGE.caughtUp}</b><br />{BRIDGE.caughtUpEsc}{nav && <><br /><button type="button" className="dbr-btn" style={{ marginTop: 10 }} onClick={() => nav("/dashboard/escalations")}>{BRIDGE.openEsc}</button></>}</> : "No escalation matches this view."}</p> :
      <ul className="dbr-rows">{rows.map((c) => { const d = dueWords(c, now); return <li key={c.caseNo}><button type="button" className="dbr-row" aria-expanded={sel === c.caseNo} onClick={() => setSel(sel === c.caseNo ? null : c.caseNo)}>
        <span className="c1">{c.caseNo}</span><span className="c2">{reasonWords(c.reason)}<br /><small style={{ color: "var(--mute)" }}>{c.company}</small></span>
        <span className="c3"><span className="dbr-pill" data-t={c.priority === "urgent" ? "bad" : c.priority === "high" ? "warn" : "plain"}>{priorityWords(c.priority)}</span></span>
        <span className="c3"><small>{statusWords(c.status)}</small></span><span className="c4 dbr-due" data-t={d.tone}>{d.text}</span></button></li>; })}</ul>}
    <p className="dbr-note" style={{ margin: "10px 0 0" }}>The answer time is a target, not a promise.</p></section>;
}

function Activity({ s, now }: { s: Screen; now: number }) {
  return <section className="dbr-box"><h3>Activity, accepted requests</h3>
    {s.activity.length === 0 ? <p className="dbr-note"><b>{BRIDGE.caughtUp}</b><br />{BRIDGE.caughtUpAct}</p> : <ul className="dbr-rows">{s.activity.map((a, i) => <li key={a.at + i} className="dbr-row" style={{ cursor: "default" }}><span className="c1">{agoWords(a.at, now)}</span><span className="c2">{purposeWords(a.purpose)}</span><span className="c3"><span className="dbr-pill" data-t="ok">Accepted</span></span></li>)}</ul>}
    {refusalGroups(s.refused).length > 0 && <><h3 style={{ marginTop: 16 }}>{BRIDGE.declinedTitle}</h3>{refusalGroups(s.refused).map((g) => <div key={g.key} className="dbr-li"><span className="dbr-dot" data-t="warn" aria-hidden="true" />{g.label}: <b>{g.n}</b></div>)}</>}</section>;
}

function Drawer({ c, now, close }: { c: CaseRow; now: number; close: () => void }) {
  const d = dueWords(c, now);
  return <aside className="dbr-draw" aria-label="Case detail"><div className="dbr-bar"><small style={{ color: "var(--mute)", letterSpacing: ".1em", textTransform: "uppercase" }}>Escalation</small><button type="button" className="dbr-btn" aria-label="Close detail" onClick={close}>×</button></div>
    <div><b style={{ fontSize: 22, fontWeight: 500 }}>{c.caseNo}</b><br />{reasonWords(c.reason)}<br /><small style={{ color: "var(--mute)" }}>{c.company}</small></div>
    <div className="dbr-chips"><span className="dbr-pill" data-t={c.priority === "urgent" ? "bad" : c.priority === "high" ? "warn" : "plain"}>{priorityWords(c.priority)}</span><span className="dbr-due" data-t={d.tone}>{d.text}</span></div>
    <div className="dbr-box" style={{ lineHeight: 1.7 }}>Status <b>{statusWords(c.status)}</b><br />Arrived <b>{agoWords(c.arrivedAt, now)}</b> over the link<br />Answer target <b>{c.targetMinutes} min</b></div>
    <p className="dbr-note">Arrived from Executive Command, signed and verified. The case continues in Escalations.</p></aside>;
}

/** His word 6 Dec 2026: the window and key controls live ONLY in the Security Vault page (sidebar Restricted Vault Perimeter), never a second time in the Bridge. Mounted there inside DeskLock. */
export function BridgeWindow() { return <div className="dbr"><style>{CSS}</style><Controls onChanged={() => {}} /></div>; }

/** Chairman only, inside the open Security Vault (the same lock as the Security page). Every change needs a fresh passkey touch; Emergency stop only closes. */
function Controls({ onChanged }: { onChanged: () => void }) {
  const [v, setV] = useState<LeaseView | null>(null), [bad, setBad] = useState(false), [minutes, setMinutes] = useState<number>(60), [fp, setFp] = useState(""), [busy, setBusy] = useState(false), [msg, setMsg] = useState("");
  const load = useCallback(async () => { try { const r = await deskCall("POST", "/desk/v1/bridge/lease/status", {}); const p = r.status === 200 ? parseLease(r.json) : null; setV(p); setBad(!p); } catch { setV(null); setBad(true); } }, []);
  useEffect(() => { void load(); const t = window.setInterval(() => void load(), 15000); return () => window.clearInterval(t); }, [load]);
  const word = (j: unknown, status: number): string => { const w = (j as { why?: string; error?: string } | null)?.why ?? (j as { error?: string } | null)?.error ?? (status === 200 ? "ok" : "refused"); return SECURITY_WORDS[w] ?? SECURITY_WORDS.refused; };
  async function act(kind: "open" | "close" | "panic") {
    setBusy(true); setMsg("");
    try {
      let body: object = {};
      if (kind !== "panic") {
        const st = await loadState(); const k = pickKey(st?.passkeys ?? []); if (!k) { setMsg("Add a passkey in the Security Vault first."); return; }
        const t = await tap(k.cred); const b = kind === "open" ? openBody(t.touch, minutes, fp) : closeBody(t.touch);
        if (!b) { setMsg(SECURITY_WORDS.bad_input); return; } body = b;
      }
      const r = await deskCall("POST", `/desk/v1/bridge/lease/${kind}`, body); setMsg(word(r.json, r.status)); await load(); onChanged();
    } catch (e) { setMsg(SECURITY_WORDS[(e as { word?: string }).word ?? "refused"] ?? SECURITY_WORDS.refused); } finally { setBusy(false); }
  }
  if (bad) return <p role="alert" className="dbr-box">{UNAVAILABLE}.</p>;
  if (!v) return <p role="status">Loading…</p>;
  return <div className="dbr-two">
    <section className="dbr-box"><h3>Window</h3>
      <p style={{ margin: "0 0 8px" }}>{v.open ? <>Open, closes in <b>{remainingWords(v.secondsLeft)}</b>.</> : "Closed."} <small style={{ color: "var(--mute)" }}>The link works only while a window is open. A window closes by itself. Each change needs a fresh passkey touch.</small></p>
      <div className="dbr-chips" role="group" aria-label="Window length">{LEASE_MINUTES.map((m) => <button key={m} type="button" className="dbr-chip" aria-pressed={minutes === m} onClick={() => setMinutes(m)}>{LEASE_WORDS[m]}</button>)}</div>
      <label style={{ display: "grid", gap: 6, margin: "12px 0", color: "var(--mute)", fontSize: 13 }}>Executive Command key fingerprint (64 characters, compared out of band)<input value={fp} onChange={(e) => setFp(e.target.value)} autoComplete="off" spellCheck={false} /></label>
      <div className="dbr-chips"><button type="button" className="dbr-btn" disabled={busy} onClick={() => void act("open")}>{busy ? "Waiting for touch…" : `Open window, ${LEASE_WORDS[minutes]}`}</button><button type="button" className="dbr-btn" disabled={busy || !v.open} onClick={() => void act("close")}>Close window</button><button type="button" className="dbr-btn" data-t="bad" disabled={busy || !v.open} onClick={() => void act("panic")}>Emergency stop</button></div>
      {msg && <p role="status" style={{ marginBottom: 0 }}>{msg}</p>}</section>
    <section className="dbr-box"><h3>Keys and trust</h3>
      {v.keys.length === 0 ? <p className="dbr-note">No Executive Command key is registered yet.</p> : v.keys.map((k, i) => <div key={k.keyId} className="dbr-li"><span className="dbr-dot" data-t={k.level === "ok" ? "" : k.level === "warn" ? "warn" : "bad"} aria-hidden="true" /><span><b>{keyLabel(i, v.keys.length)}</b><br /><small style={{ color: "var(--mute)" }}>{keyAgeWords(k)}</small></span></div>)}
      <p className="dbr-note">{v.testCases} test case{v.testCases === 1 ? "" : "s"} made by the link, left out of every count.</p></section></div>;
}
