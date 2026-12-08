import { useEffect, useMemo, useRef, useState } from "react";
import { BrandMark } from "../signin/BrandMark";
import { DeskAvatar } from "./DeskAvatar";
import { deskCall } from "./desk_kernel";
import { openPhotoDialog } from "./DeskPhoto";
import { headline, leftWords, NOTE, parseBoard, sourceWords, TREND_WORDS, type StaffBoard, type StaffPerson } from "./desk_staff_pure";
import { filterCounts, hasHistory, isFounder, isMe, meOf, slashWantsSearch, nameOf, presenceOf, profileFacts, readView, roleOf, statusOf, TEAM_FILTERS, TEAM_WORDS as W, teamHeadline, teamList, writeView, type TeamFilter, type TeamView } from "./desk_team_pure";

/** RESOLUTION HUB, D5c PART 3f PP-25 (9 Dec 2026, his word: codes likho real, Hub colours and UI intact): the Anexo Team page (his 04:07 word: all the data of the old staff dashboard card lives HERE under the one name Anexo Team: the numbers, the 24 hour line, who holds temporary access). ONE code for 390 / 820 / 1200+ (fluid grid, 44 px targets, no sideways scroll).
 *  Every person comes from the signed staff board door (kernel-verified, Ed25519 AND ML-DSA-65); every picture from the signed photo doors (SHA-256 checked before it is drawn). Nothing is typed in by hand; doubt = nobody shown.
 *  Hub colours only (ink, mute, glass, line, the Hub blue 8FB8FF); no green; presence is a shape and a word. */
const CSS = `
.dtm{display:grid;gap:14px;margin-top:6px;min-width:0}.dtm small{color:var(--mute)}
.dtm-head{display:flex;gap:12px;align-items:flex-end;justify-content:space-between;flex-wrap:wrap}.dtm-head p{margin:0;color:var(--mute)}
.dtm-bar{display:flex;gap:10px;flex-wrap:wrap;align-items:center}
.dtm-find{flex:1 1 240px;min-width:0;display:flex;align-items:center;gap:10px;min-height:44px;padding:0 12px;border:1px solid var(--line);border-radius:14px;background:var(--glass)}
.dtm-find input{flex:1;min-width:0;min-height:42px;border:0;outline:0;background:transparent;color:var(--ink);font:inherit}.dtm-find:focus-within{box-shadow:0 0 0 2px rgba(143,184,255,.55)}
.dtm-find svg{width:18px;height:18px;stroke:var(--mute);fill:none;stroke-width:1.8;stroke-linecap:round;flex:none}
.dtm-chips{display:flex;gap:8px;flex-wrap:wrap}
.dtm-chip{min-height:44px;padding:0 14px;border-radius:999px;border:1px solid var(--line);background:var(--glass);color:var(--ink);font:inherit;font-size:13px;display:inline-flex;align-items:center;gap:8px}
.dtm-chip[aria-pressed=true]{border-color:rgba(143,184,255,.7);background:rgba(143,184,255,.14)}
.dtm-seg{display:inline-flex;border:1px solid var(--line);border-radius:14px;overflow:hidden;background:var(--glass)}
.dtm-seg button{min-height:44px;min-width:56px;padding:0 14px;border:0;background:transparent;color:var(--mute);font:inherit}.dtm-seg button[aria-pressed=true]{color:var(--ink);background:rgba(143,184,255,.14)}
.dtm-btn{min-height:44px;padding:0 18px;border-radius:14px;border:1px solid #8FB8FF;background:rgba(143,184,255,.12);color:var(--ink);font:inherit}
.dtm button:focus-visible,.dtm [tabindex]:focus-visible,.dtm-dr button:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px}
.dtm-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:14px}
.dtm-card{position:relative;min-width:0;display:grid;justify-items:center;gap:4px;text-align:center;padding:18px 14px 14px;border:1px solid var(--line);border-radius:18px;background:var(--glass);color:inherit;font:inherit;overflow-wrap:anywhere;transition:transform .25s,border-color .25s,box-shadow .25s}
.dtm-card:hover,.dtm-card:focus-visible{transform:translateY(-3px);border-color:rgba(143,184,255,.55);box-shadow:0 14px 34px rgba(2,8,22,.55)}
.dtm-card[data-me="1"]{border-color:rgba(143,184,255,.6)}.dtm-card b{font-size:15px;font-weight:600}
.dtm-avw{position:relative;display:inline-grid}.dtm-pr{position:absolute;right:0;bottom:0;width:16px;height:16px;border-radius:50%;border:2px solid #0b1430;background:#0b1430;box-shadow:inset 0 0 0 2px #8A93A6}
.dtm-pr[data-s=on]{background:#8FB8FF;box-shadow:0 0 8px rgba(143,184,255,.7)}.dtm-pr[data-s=gap]{background:linear-gradient(90deg,#8FB8FF 50%,#0b1430 50%);box-shadow:inset 0 0 0 2px #8FB8FF}
.dtm-role{display:inline-flex;margin-top:4px;padding:2px 10px;border:1px solid var(--line);border-radius:999px;font-size:11px;letter-spacing:.08em;text-transform:uppercase;color:#BFD6FF}
.dtm-st{display:inline-flex;align-items:center;gap:8px;font-size:12.5px;color:var(--mute)}.dtm-st i{width:9px;height:9px;border-radius:50%;border:2px solid #8A93A6;flex:none}
.dtm-st[data-s=on] i{border-color:#8FB8FF;background:#8FB8FF}.dtm-st[data-s=gap] i{border-color:#8FB8FF;background:linear-gradient(90deg,#8FB8FF 50%,transparent 50%)}
.dtm-cam{position:absolute;right:10px;top:10px;width:44px;height:44px;border-radius:50%;border:1px solid var(--line);background:rgba(8,16,38,.7);color:var(--ink);display:grid;place-items:center}
.dtm-cam svg{width:18px;height:18px;stroke:currentColor;fill:none;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
.dtm-tw{overflow-x:auto;border:1px solid var(--line);border-radius:18px;background:var(--glass)}.dtm-tw table{border-collapse:collapse;width:100%;min-width:560px}
.dtm-tw th,.dtm-tw td{text-align:left;padding:10px 14px;border-bottom:1px solid var(--line)}.dtm-tw tr:last-child td{border-bottom:0}
.dtm-tw th{font-size:11px;letter-spacing:.1em;text-transform:uppercase;color:var(--mute);font-weight:500}.dtm-tw tbody tr{cursor:pointer}.dtm-tw tbody tr:hover,.dtm-tw tbody tr:focus-visible{background:rgba(143,184,255,.07)}
.dtm-who{display:flex;align-items:center;gap:12px;min-width:0}
.dtm-box{padding:22px;border:1px dashed var(--line);border-radius:18px;text-align:center;color:var(--mute)}.dtm-box b{display:block;color:var(--ink);font-size:16px;margin-bottom:4px}
.dtm-sk{height:170px;border-radius:18px;border:1px solid var(--line);background:linear-gradient(100deg,rgba(255,255,255,.03) 20%,rgba(255,255,255,.08) 40%,rgba(255,255,255,.03) 60%);background-size:200% 100%;animation:dtmsh 1.4s linear infinite}
@keyframes dtmsh{to{background-position:-200% 0}}
.dtm-ov{position:fixed;inset:0;z-index:60;background:rgba(2,8,22,.62);overflow:hidden}
.dtm-dr{position:absolute;right:0;top:0;bottom:0;width:min(420px,100%);display:grid;align-content:start;gap:14px;padding:20px;padding-right:max(20px,env(safe-area-inset-right,0px));overflow-y:auto;border-left:1px solid var(--line);background:rgba(10,18,38,.97);color:var(--ink)}
.dtm-dr h3{margin:0;font-size:20px;font-weight:500;letter-spacing:0;text-transform:none;color:inherit}.dtm-top{display:flex;gap:14px;align-items:center;min-width:0;overflow-wrap:anywhere}
.dtm-facts{display:grid;grid-template-columns:auto minmax(0,1fr);gap:6px 14px;margin:0;padding:12px 14px;border:1px solid var(--line);border-radius:14px}.dtm-facts dt{color:var(--mute)}.dtm-facts dd{margin:0;overflow-wrap:anywhere}
.dtm-seal{display:flex;gap:10px;align-items:flex-start;padding:10px 12px;border:1px solid rgba(143,184,255,.45);border-radius:14px;background:rgba(143,184,255,.07);font-size:13px}
.dtm-seal svg{width:18px;height:18px;stroke:#BFD6FF;fill:none;stroke-width:2;flex:none;margin-top:2px}.dtm-row{display:flex;gap:10px;flex-wrap:wrap}
.dtm-sum{padding:14px 16px;border:1px solid var(--line);border-radius:18px;background:var(--glass);min-width:0}.dtm-sum h3,.dtm-tmp h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dtm-top2{display:flex;flex-wrap:wrap;gap:18px;align-items:center}.dtm-n{font-size:44px;line-height:1}.dtm-sp{flex:1 1 11rem;min-width:0}
.dtm-stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(7.5rem,1fr));gap:10px;margin-top:12px}.dtm-stat{padding:10px 12px;border:1px solid var(--line);border-radius:12px;min-width:0}.dtm-stat b{display:block;font-size:22px}
.dtm-tmp{padding:14px 16px;border:1px solid var(--line);border-radius:18px;background:var(--glass);min-width:0}.dtm-el{list-style:none;margin:0;padding:0;display:grid;gap:10px}
.dtm-e{padding:12px 14px;border:1px solid var(--line);border-radius:12px;min-width:0;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:4px 12px;align-items:center}.dtm-e[data-g=y]{border-color:#8FB8FF;box-shadow:0 0 0 1px rgba(143,184,255,.55)}
.dcp[aria-label="Anexo Team"]>.dcp-title{display:none}
.dtm-brand{display:flex;align-items:center;gap:14px;margin:2px 0 4px}.dtm-brand svg{width:52px;height:52px;flex:none}.dtm-bw{display:inline-flex;flex-direction:column;line-height:1}
.dtm-b1{display:block;font-size:34px;font-weight:800;letter-spacing:-.02em;white-space:nowrap}.dtm-b2{display:flex;justify-content:space-between;width:100%;margin-top:7px;font-size:15px;font-weight:600}
.dtm-intro{margin:0;color:var(--mute);line-height:1.55}.dtm-em{font-size:12.5px;color:var(--mute);overflow-wrap:anywhere}
.dtm-kbd{flex:none;min-width:22px;padding:0 7px;border:1px solid var(--line);border-radius:7px;font:500 12px/20px Inter,ui-sans-serif,system-ui,sans-serif;color:var(--mute);text-align:center}
.dtm-toast{position:fixed;left:50%;transform:translateX(-50%);bottom:max(22px,env(safe-area-inset-bottom,0px));z-index:80;max-width:min(92vw,420px);padding:12px 18px;border:1px solid rgba(143,184,255,.55);border-radius:14px;background:rgba(10,18,38,.97);color:var(--ink);box-shadow:0 14px 34px rgba(2,8,22,.6)}
.dtm-pill{display:inline-flex}
@media (prefers-reduced-motion:reduce){.dtm-card,.dtm-sk{transition:none;animation:none}.dtm-card:hover{transform:none}}`;
const POLL_MS = 30000;
const CAM = <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 8h3l2-3h6l2 3h3v11H4z" /><circle cx="12" cy="13" r="3.5" /></svg>;

const whoName = (n: string): string => nameOf({ name: n, role: "agent", online: false, scheduled: false, on_shift: false, signed_in_minutes: null });
function Line({ v }: { v: (number | null)[] }) {
  const W = 160, H = 34, step = W / 23, max = Math.max(1, ...v.map((n) => n ?? 0)), segs: string[] = []; let cur: string[] = [];
  v.forEach((n, i) => { if (n === null) { if (cur.length) segs.push(cur.join(" ")); cur = []; } else cur.push(`${(i * step).toFixed(1)},${(H - 3 - (n / max) * (H - 6)).toFixed(1)}`); }); if (cur.length) segs.push(cur.join(" "));
  return <svg viewBox={`0 0 ${W} ${H}`} width="100%" height={H} role="img" aria-label="People online over the last 24 hours; gaps mean nobody had this screen open that hour" preserveAspectRatio="none">
    {segs.map((p, i) => (p.includes(" ") ? <polyline key={i} points={p} fill="none" stroke="#8FB8FF" strokeWidth="1.6" strokeLinejoin="round" strokeLinecap="round" /> : <circle key={i} cx={p.split(",")[0]} cy={p.split(",")[1]} r="1.8" fill="#8FB8FF" />))}
  </svg>;
}
export function DeskTeam() {
  const [board, setBoard] = useState<StaffBoard | null>(null), [bad, setBad] = useState(false), [no, setNo] = useState(false);
  const [me, setMe] = useState<{ id: string | null; email: string | null }>({ id: null, email: null });
  const [q, setQ] = useState(""), [f, setF] = useState<TeamFilter>("all"), [sel, setSel] = useState<number | null>(null);
  const [view, setView] = useState<TeamView>(() => readView((k) => window.localStorage.getItem(k)));
  const back = useRef<HTMLElement | null>(null), panel = useRef<HTMLElement | null>(null), find = useRef<HTMLInputElement | null>(null);
  const [toast, setToast] = useState<string | null>(null);
  useEffect(() => { if (!toast) return; const id = window.setTimeout(() => setToast(null), 2400); return () => window.clearTimeout(id); }, [toast]);
  const copy = async (v: string) => { try { await navigator.clipboard.writeText(v); setToast(W.copied); } catch { setToast(W.copyFailed); } };
  useEffect(() => {
    let live = true;
    const go = () => deskCall("POST", "/desk/v1/staff/board", {}).then((r) => {
      if (!live) return;
      if (r.status === 403) { setNo(true); setBoard(null); setBad(false); return; }
      const p = r.status === 200 ? parseBoard(r.json) : null; setNo(false);
      if (p) { setBoard(p); setBad(false); } else { setBoard(null); setBad(true); }
    }, () => { if (live) { setBoard(null); setBad(true); } });
    void go(); const t = window.setInterval(() => void go(), POLL_MS);
    deskCall("GET", "/desk/v1/auth/me").then((r) => { if (live && r.status === 200) setMe(meOf(r.json)); }, () => { /* without it the screen still works, only the You mark is missing */ });
    return () => { live = false; window.clearInterval(t); };
  }, []);
  const people: StaffPerson[] | null = board ? board.people : null;
  const rows = useMemo(() => (people ? teamList(people, f, q, me.id) : []), [people, f, q, me.id]);
  const counts = useMemo(() => filterCounts(people ?? []), [people]);
  const picked = sel !== null && rows[sel] ? rows[sel] : null;
  useEffect(() => {
    const on = (e: KeyboardEvent) => { const el = e.target as HTMLElement | null; if (slashWantsSearch(e.key, e.ctrlKey, e.metaKey, e.altKey, el?.tagName ?? "", !!el?.isContentEditable, picked !== null) && find.current) { e.preventDefault(); find.current.focus(); } };
    window.addEventListener("keydown", on); return () => window.removeEventListener("keydown", on);
  }, [picked]);
  const open = (i: number) => { back.current = document.activeElement as HTMLElement | null; setSel(i); };
  const close = () => { setSel(null); back.current?.focus?.(); };
  useEffect(() => { if (picked) panel.current?.querySelector<HTMLElement>("button")?.focus(); }, [picked]);
  const pickView = (v: TeamView) => { setView(v); writeView((k, x) => window.localStorage.setItem(k, x), v); };
  const key = (e: React.KeyboardEvent, i: number) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(i); } };
  const trap = (e: React.KeyboardEvent) => {
    if (e.key === "Escape") { e.stopPropagation(); close(); return; }
    if (e.key !== "Tab" || !panel.current) return;
    const els = Array.from(panel.current.querySelectorAll<HTMLElement>("button:not([disabled])")); if (!els.length) return;
    const a = els[0], z = els[els.length - 1];
    if (e.shiftKey && document.activeElement === a) { e.preventDefault(); z.focus(); } else if (!e.shiftKey && document.activeElement === z) { e.preventDefault(); a.focus(); }
  };
  const Av = ({ p, px }: { p: StaffPerson; px: number }) => <span className="dtm-avw"><DeskAvatar actor={p.id} name={nameOf(p)} size={px > 48 ? "big" : "small"} px={px} /><i className="dtm-pr" data-s={presenceOf(p)} aria-hidden="true" /></span>;
  const St = ({ p }: { p: StaffPerson }) => <span className="dtm-st" data-s={presenceOf(p)}>{!isFounder(p) && <i aria-hidden="true" />}{statusOf(p)}</span>;
  return (
    <div className="dtm"><style>{CSS}</style>
      <div className="dtm-brand" role="heading" aria-level={2} aria-label="Anexo Team"><BrandMark compact home={false} /><span className="dtm-bw" aria-hidden="true"><span className="ax-platinum-text dtm-b1">ANEXO</span><span className="dtm-b2 text-steel">{"TEAM".split("").map((c, i) => <span key={`${c}-${i}`}>{c}</span>)}</span></span></div>
      <p className="dtm-intro">Everyone who works in this Hub: picture, role, who is online and on shift now, and who holds temporary access.</p>
      {no && <div className="dtm-box"><b>{W.notYours}</b>{W.notYoursBody}</div>}
      {!no && bad && <div className="dtm-box" role="status"><b>Data unavailable</b>{W.unavailable}</div>}
      {!no && !bad && people === null && <div className="dtm-grid" aria-busy="true" aria-label="Loading the team">{[0, 1, 2, 3].map((i) => <div key={i} className="dtm-sk" />)}</div>}
      {people && <>
        <div className="dtm-head"><p role="status">{teamHeadline(people)}</p><button type="button" className="dtm-btn" onClick={openPhotoDialog}>{W.mine}</button></div>
        {board && <section className="dtm-sum" aria-label="Online now"><h3>Online now</h3>
          <div className="dtm-top2"><span className="dtm-n">{board.counts.online}</span><span>{headline(board.counts)}<br /><small>{TREND_WORDS[board.trend]}</small></span>{hasHistory(board.spark) && <div className="dtm-sp"><Line v={board.spark} /><small>Last 24 hours</small></div>}</div>
          <div className="dtm-stats"><div className="dtm-stat"><b>{board.counts.on_shift}</b><small>on shift now</small></div><div className="dtm-stat"><b>{board.counts.covered}</b><small>on shift and online</small></div><div className="dtm-stat"><b>{board.counts.gap}</b><small>on shift, not online</small></div><div className="dtm-stat"><b>{board.counts.elevations + board.counts.breakglass}</b><small>temporary access</small></div></div>
        </section>}
        <div className="dtm-bar" role="search">
          <label className="dtm-find"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="m20 20-3.5-3.5" /></svg><input ref={find} type="search" aria-keyshortcuts="/" value={q} onChange={(e) => { setQ(e.target.value); setSel(null); }} placeholder={W.search} aria-label={W.search} autoComplete="off" spellCheck={false} /><kbd className="dtm-kbd" aria-hidden="true" title={W.slashHint}>/</kbd></label>
          <div className="dtm-chips" role="group" aria-label="Filter the team">{TEAM_FILTERS.map((x) => <button key={x.id} type="button" className="dtm-chip" aria-pressed={f === x.id} onClick={() => { setF(x.id); setSel(null); }}>{x.label} <small>{counts[x.id]}</small></button>)}</div>
          <div className="dtm-seg" role="group" aria-label="View"><button type="button" aria-pressed={view === "cards"} onClick={() => pickView("cards")}>Cards</button><button type="button" aria-pressed={view === "list"} onClick={() => pickView("list")}>List</button></div>
        </div>
        {rows.length === 0 ? <div className="dtm-box" role="status"><b>{people.length === 0 ? "No active staff account yet" : W.none}</b>{people.length === 0 ? "People show here as soon as their accounts exist." : W.noneHelp}</div>
          : view === "cards" ? <div className="dtm-grid">{rows.map((p, i) => (
            <div key={`${p.id ?? p.name}-${i}`} className="dtm-card" role="button" tabIndex={0} data-me={isMe(p, me.id) ? "1" : undefined} aria-label={W.open(nameOf(p))} onClick={() => open(i)} onKeyDown={(e) => key(e, i)}>
              {isMe(p, me.id) && <button type="button" className="dtm-cam" aria-label={W.mine} onClick={(e) => { e.stopPropagation(); openPhotoDialog(); }}>{CAM}</button>}
              <Av p={p} px={72} /><b>{nameOf(p)}{isMe(p, me.id) ? ` (${W.you})` : ""}</b>{isMe(p, me.id) && me.email && <span className="dtm-em">{me.email}</span>}{!isFounder(p) && <span className="dtm-role">{roleOf(p)}</span>}<St p={p} />
            </div>))}</div>
            : <div className="dtm-tw"><table><thead><tr><th scope="col">Name</th><th scope="col">Role</th><th scope="col">Status</th><th scope="col">Last sign-in</th></tr></thead><tbody>{rows.map((p, i) => (
              <tr key={`${p.id ?? p.name}-${i}`} tabIndex={0} aria-label={W.open(nameOf(p))} onClick={() => open(i)} onKeyDown={(e) => key(e, i)}>
                <td><div className="dtm-who"><Av p={p} px={40} /><b>{nameOf(p)}{isMe(p, me.id) ? ` (${W.you})` : ""}</b></div></td><td>{roleOf(p)}</td><td><St p={p} /></td><td><small>{profileFacts(p, me).find((x) => x.k === "Last sign-in")?.v ?? ""}</small></td>
              </tr>))}</tbody></table></div>}
        {board && <section className="dtm-tmp" aria-label="Temporary access right now"><h3>Temporary access right now</h3>
          {board.elevations.length === 0 ? <small>Nobody holds temporary access or break-glass right now.</small> :
            <ul className="dtm-el">{board.elevations.map((e, i) => (
              <li key={`${e.who}-${i}`} className="dtm-e" data-g={e.source === "breakglass" ? "y" : "n"}><span className="dtm-who"><DeskAvatar actor={e.whoId} name={whoName(e.who)} px={30} /><span><b>{whoName(e.who)}</b><br /><small>{sourceWords(e.source)} · {e.relation} on {e.unit}</small></span></span><span>{leftWords(e.minutes_left)}</span></li>))}</ul>}
          <p style={{ margin: "10px 0 0" }}><small>{NOTE}</small></p>
        </section>}
      </>}
      {picked && <div className="dtm-ov" onPointerDown={(e) => { if (e.target === e.currentTarget) close(); }}>
        <aside className="dtm-dr" role="dialog" aria-modal="true" aria-label={nameOf(picked)} ref={panel} onKeyDown={trap}>
          <div className="dtm-top"><Av p={picked} px={96} /><div><h3>{nameOf(picked)}</h3>{!isFounder(picked) && <span className="dtm-role">{roleOf(picked)}</span>}<div style={{ marginTop: 6 }}><St p={picked} /></div></div></div>
          <dl className="dtm-facts">{profileFacts(picked, me).map((x) => <div key={x.k} style={{ display: "contents" }}><dt>{x.k}</dt><dd>{x.v}</dd></div>)}</dl>
          <div className="dtm-seal"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6z" /><path d="m9 12 2 2 4-4" /></svg><div><b>{W.seal}</b> {W.sealBody}</div></div>
          <div className="dtm-row">{isMe(picked, me.id) && me.email && <button type="button" className="dtm-btn" onClick={() => void copy(me.email as string)}>{W.copyEmail}</button>}{isMe(picked, me.id) && <button type="button" className="dtm-btn" onClick={() => { close(); openPhotoDialog(); }}>{W.mine}</button>}<button type="button" className="dtm-btn" onClick={close}>{W.close}</button></div>
          {!isMe(picked, me.id) && <small>{W.onlySelf(nameOf(picked))}</small>}
        </aside></div>}
      {toast && <div className="dtm-toast" role="status">{toast}</div>}
    </div>
  );
}
