import { useCallback, useEffect, useState } from "react";
import { DeskAvatar } from "./DeskAvatar";
import { deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { reasonLabel } from "./desk_case_pure";
import type { Nav } from "./DeskNav";
import { DOT_COLOURS, DOT_WORDS, dotOf, PATH, KIND_WORDS, WHO_TABS, WORDS, asOfIso, caseLink, crossingWords, filterEvents, firstAnswer, nextWords, parseCase, pathStep, proofWords, toClose, viewersWords, type Answer, type Case, type Who } from "./desk_case_detail_pure";

/** ADMIN DESK (RESOLUTION HUB) D5c part 5 DETAILS U9 (his 8 Dec word: REAL CODES LIKHO for demo V3): the page of ONE case at /dashboard/escalations?case=ANEXO-M-ESC-...
 *  ONE signed answer (AD70 desk.fadm_escalation_case through POST /desk/v1/escalations/case), checked by the kernel (Ed25519 AND ML-DSA-65); anything unproven shows "Data unavailable".
 *  Hub colours only (no green); every control 44 px; keys J next, K previous, Esc back, 1 2 3 tabs, C copy number. */
const CSS = `
.dcd{display:grid;gap:14px;color-scheme:dark}
.dcd-head{position:sticky;top:0;z-index:2;display:flex;flex-wrap:wrap;gap:10px;align-items:flex-start;justify-content:space-between;padding:12px 14px;border:1px solid var(--line);border-radius:16px;background:rgba(10,23,48,.92);backdrop-filter:blur(10px)}
.dcd-h1{margin:0;font-size:22px;background:linear-gradient(90deg,#E8EEF9,#8FB8FF);-webkit-background-clip:text;background-clip:text;color:transparent;overflow-wrap:anywhere}
.dcd-by{display:inline-flex;align-items:center;gap:6px}.dcd-chips{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}.dcd-chip{border:1px solid var(--line);border-radius:99px;padding:3px 10px;font-size:12.5px;color:var(--mute)}
.dcd-chip[data-p=urgent]{color:#ff9aa6;border-color:#ff9aa6}.dcd-chip[data-p=high]{color:#e6c36a;border-color:#e6c36a}.dcd-chip[data-p=normal]{color:#8FB8FF;border-color:#8FB8FF}
.dcd-btns{display:flex;flex-wrap:wrap;gap:8px}.dcd button,.dcd input{min-height:44px;font:inherit;color:inherit}
.dcd button{padding:0 14px;border-radius:12px;border:1px solid rgba(143,184,255,.4);background:rgba(143,184,255,.08);cursor:pointer}.dcd button:disabled{opacity:.45;cursor:not-allowed}
.dcd-path{display:flex;overflow-x:auto;border:1px solid var(--line);border-radius:12px}.dcd-path span{flex:1 0 auto;padding:10px 14px;font-size:13px;color:var(--mute);text-align:center;white-space:nowrap;border-left:1px solid var(--line)}
.dcd-path{background:var(--glass)}
.dcd input{background:rgba(255,255,255,.04);border:1px solid var(--line);border-radius:12px;padding:0 10px}
.dcd-path span:first-child{border-left:0}.dcd-path span[data-s=done]{color:#BFD6FF}.dcd-path span[data-s=now]{background:linear-gradient(135deg,oklch(0.50 0.098 258),oklch(0.295 0.066 258));color:#E8EEF9}
.dcd-clocks{display:grid;grid-template-columns:repeat(auto-fit,minmax(14rem,1fr));gap:10px}
.dcd-box{border:1px solid var(--line);border-radius:16px;padding:14px;background:var(--glass);min-width:0}
.dcd-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.08em;text-transform:uppercase;color:var(--mute)}
.dcd-bar{height:8px;border-radius:99px;background:rgba(255,255,255,.08);overflow:hidden;margin-top:8px}.dcd-bar i{display:block;height:100%;background:#6FA6F2}
[data-t=warn] .dcd-bar i{background:#FFD9A8}[data-t=late] .dcd-bar i{background:#ff9aa6}[data-t=warn] b{color:#FFD9A8}[data-t=late] b{color:#ff9aa6}[data-t=ok] b{color:#BFD6FF}
.dcd-cols{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,2fr) minmax(0,1fr);gap:12px}@media(max-width:1000px){.dcd-cols{grid-template-columns:1fr}}
.dcd dl{display:grid;grid-template-columns:7.5rem minmax(0,1fr);gap:6px 10px;margin:0}.dcd dt{color:var(--mute)}.dcd dd{margin:0;overflow-wrap:anywhere}
.dcd ol{list-style:none;margin:0;padding:0}.dcd li{display:grid;grid-template-columns:6.5rem 14px minmax(0,1fr);gap:8px;padding:8px 0;border-top:1px solid var(--line)}.dcd li:first-child{border-top:0}.dcd time{color:var(--mute);font-size:13px}.dcd-dot{width:10px;height:10px;border-radius:50%;margin-top:6px;display:block}
.dcd-tabs{display:flex;flex-wrap:wrap;gap:6px;margin-bottom:8px}.dcd-tabs button[aria-selected=true]{border-color:#8FB8FF;background:rgba(143,184,255,.18)}
.dcd-seal{border:1px solid #6FA6F2;border-radius:12px;padding:10px;color:#BFD6FF}.dcd-seal[data-bad]{border-color:#ff9aa6;color:#ff9aa6}
.dcd-view{color:#FFD9A8;font-size:13px;margin-top:6px}.dcd-mute{color:var(--mute);font-size:13px}.dcd a{color:#8FB8FF}
`;
const time = (s: string) => { const d = new Date(s); return d.toLocaleString(undefined, { day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" }); };
const local = (ms: number) => { const d = new Date(ms - new Date(ms).getTimezoneOffset() * 60000); return d.toISOString().slice(0, 16); };

export function DeskCaseDetail({ publicNo, nav }: { publicNo: string; nav: Nav }) {
  const [ans, setAns] = useState<Answer | null | "wait">("wait");
  const [asOf, setAsOf] = useState<string | null>(null);
  const [tab, setTab] = useState<"activity" | "crossings" | "proof">("activity");
  const [who, setWho] = useState<Who>("everything");
  const [msg, setMsg] = useState("");
  const [now, setNow] = useState(Date.now());
  const load = useCallback(() => {
    let live = true; setAns("wait");
    deskCall("POST", "/desk/v1/escalations/case", asOf ? { case_no: publicNo, as_of: asOf } : { case_no: publicNo })
      .then((r) => { if (live) setAns(r.status === 200 ? parseCase(r.json) : null); }).catch(() => { if (live) setAns(null); });
    return () => { live = false; };
  }, [publicNo, asOf]);
  useEffect(() => load(), [load]);
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 30000); return () => clearInterval(t); }, []);
  const c: Case | null = ans && ans !== "wait" && ans.kind === "ok" ? ans.c : null;
  const copy = (text: string, done: string) => { navigator.clipboard?.writeText(text).then(() => setMsg(done), () => setMsg("Copy did not work here. Select the number and copy it.")); };
  useEffect(() => {
    const k = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement | null; if (t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.isContentEditable) || e.metaKey || e.ctrlKey || e.altKey) return;
      if (e.key === "Escape") nav("/dashboard/escalations"); else if (e.key === "j" && c?.nextNo) nav(caseLink(c.nextNo)); else if (e.key === "k" && c?.prevNo) nav(caseLink(c.prevNo));
      else if (e.key === "1") setTab("activity"); else if (e.key === "2") setTab("crossings"); else if (e.key === "3") setTab("proof"); else if (e.key === "c" && c) copy(c.publicNo, "Number copied.");
    };
    window.addEventListener("keydown", k); return () => window.removeEventListener("keydown", k);
  }, [c, nav]);

  const head = (
    <div className="dcd-btns">
      <button type="button" disabled={!c?.prevNo} onClick={() => c?.prevNo && nav(caseLink(c.prevNo))} aria-keyshortcuts="K">Previous</button>
      <button type="button" disabled={!c?.nextNo} onClick={() => c?.nextNo && nav(caseLink(c.nextNo))} aria-keyshortcuts="J">Next</button>
      <button type="button" onClick={() => nav("/dashboard/escalations")} aria-keyshortcuts="Escape">Back to the list</button>
    </div>
  );
  if (ans === "wait") return <section className="dcd" aria-busy="true"><style>{CSS}</style><p role="status">Loading the case…</p></section>;
  if (ans === null) return <section className="dcd"><style>{CSS}</style><p role="alert">{UNAVAILABLE_TEXT}</p>{head}</section>;
  if (ans.kind === "word") return <section className="dcd"><style>{CSS}</style><p role="alert">{WORDS[ans.why]}</p>{head}</section>;
  if (ans.kind === "not_yet") return <section className="dcd"><style>{CSS}</style><p role="status">At that moment this case did not exist yet. It was opened {time(ans.createdAt)}.</p><button type="button" onClick={() => setAsOf(null)}>Show it as it is now</button></section>;
  const cs = c!, step = pathStep(cs.status), fa = firstAnswer(cs, now), tc = toClose(cs, now), view = viewersWords(cs.viewers);
  const min = Date.parse(cs.createdAt);
  return (
    <section className="dcd" aria-label={`Case ${cs.publicNo}`}>
      <style>{CSS}</style>
      <div className="dcd-head">
        <div style={{ minWidth: 0 }}>
          <h3 className="dcd-h1">{cs.publicNo}</h3>
          <div className="dcd-chips"><span className="dcd-chip">{cs.company}</span><span className="dcd-chip">{reasonLabel(cs.reason)}</span><span className="dcd-chip" data-p={cs.priority}>{cs.priority[0].toUpperCase() + cs.priority.slice(1)}</span>
            <span className="dcd-chip">{cs.route === "executive_command" ? "Goes to Executive Command" : "Stays with your team"}</span><span className="dcd-chip dcd-by"><DeskAvatar actor={cs.byId} name={cs.by} px={20} />Opened by {cs.by}</span>{!cs.live && <span className="dcd-chip" data-p="high">As of {time(cs.asOf)}</span>}</div>
          {view && <div className="dcd-view" role="status">{view}</div>}
          <div className="dcd-btns" style={{ marginTop: 8 }}><button type="button" onClick={() => copy(cs.publicNo, "Number copied.")} aria-keyshortcuts="C">Copy number</button><button type="button" onClick={() => copy(location.origin + caseLink(cs.publicNo), "Link copied.")}>Copy link</button></div>
          {msg && <p className="dcd-mute" role="status">{msg}</p>}
        </div>
        {head}
      </div>
      {step < 0 ? <p className="dcd-seal" data-bad="1" role="alert">{KIND_WORDS.stuck}</p> :
        <div className="dcd-path" aria-label="Case path">{PATH.map((p, i) => <span key={p} data-s={i < step ? "done" : i === step ? "now" : "next"} aria-current={i === step ? "step" : undefined}>{i < step ? "✓ " : ""}{p}</span>)}</div>}
      <div className="dcd-clocks">
        <div className="dcd-box" data-t={fa.tone}><h3>First answer</h3><b>{fa.words}</b><div className="dcd-bar" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(fa.used * 100)}><i style={{ width: `${fa.used * 100}%` }} /></div></div>
        <div className="dcd-box" data-t={tc.tone}><h3>Time to close</h3><b>{tc.words}</b><div className="dcd-bar" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(tc.used * 100)}><i style={{ width: `${tc.used * 100}%` }} /></div><p className="dcd-mute">Amber at half the time, red at 90 percent. Server clock.</p></div>
        <div className="dcd-box"><h3>Proof</h3><p className="dcd-seal" data-bad={cs.recordOk ? undefined : "1"}>{proofWords(cs)}</p><button type="button" onClick={load}>Check again</button></div>
      </div>
      <div className="dcd-cols">
        <div className="dcd-box"><h3>Company</h3><dl><dt>Company</dt><dd>{cs.company}</dd><dt>Open cases</dt><dd>{cs.relatedOpen} other</dd><dt>Closed, 90 days</dt><dd>{cs.relatedClosed90}</dd></dl>
          {cs.related.length > 0 && <ol style={{ marginTop: 8 }}>{cs.related.map((r) => <li key={r.publicNo}><a href={caseLink(r.publicNo)} onClick={(e) => { e.preventDefault(); nav(caseLink(r.publicNo)); }}>{r.publicNo.slice(8)}</a><span>{reasonLabel(r.reason)} · {KIND_WORDS[r.status]}</span></li>)}</ol>}
          {cs.guide && <p className="dcd-mute">Guide for this reason: <a href={`/dashboard/runbooks#${encodeURIComponent(cs.guide)}`} onClick={(e) => { e.preventDefault(); nav(`/dashboard/runbooks#${encodeURIComponent(cs.guide!)}`); }}>{cs.guide}</a></p>}
        </div>
        <div className="dcd-box">
          <h3>See this case at an earlier time</h3>
          <div className="dcd-btns"><input type="datetime-local" aria-label="Earlier time" min={local(min)} max={local(now)} value={asOf ? local(Date.parse(asOf)) : local(now)} onChange={(e) => setAsOf(asOfIso(new Date(e.target.value).getTime(), Date.now()))} /><button type="button" disabled={!asOf} onClick={() => setAsOf(null)}>Now</button></div>
          <div className="dcd-tabs" role="tablist" style={{ marginTop: 10 }}>{([["activity", "Activity"], ["crossings", "Crossings"], ["proof", "Proof"]] as const).map(([k, l], i) => <button key={k} type="button" role="tab" aria-selected={tab === k} aria-keyshortcuts={String(i + 1)} onClick={() => setTab(k)}>{l}</button>)}</div>
          {tab === "activity" && <><div className="dcd-tabs">{WHO_TABS.map(([k, l]) => <button key={k} type="button" aria-pressed={who === k} aria-selected={who === k} onClick={() => setWho(k)}>{l}</button>)}</div>
            <ol>{filterEvents(cs.events, who).length === 0 ? <li><span /><span /><span className="dcd-mute">Nothing in this view.</span></li> : filterEvents(cs.events, who).map((e, i) => <li key={i}><time dateTime={e.at}>{time(e.at)}</time><i className="dcd-dot" data-dot={dotOf(e)} style={{ background: DOT_COLOURS[dotOf(e)] }} role="img" aria-label={DOT_WORDS[dotOf(e)]} title={DOT_WORDS[dotOf(e)]} /><span>{KIND_WORDS[e.kind]}<br /><span className="dcd-mute dcd-by"><DeskAvatar actor={e.byId} name={e.by} px={22} />{e.by}</span></span></li>)}</ol></>}
          {tab === "crossings" && <dl><dt>How it came</dt><dd>{crossingWords(cs)}</dd>{cs.crossing && <><dt>Arrived</dt><dd>{time(cs.crossing.at)}</dd></>}<dt>Retries</dt><dd>The sender tries again by itself. Nothing to press here.</dd></dl>}
          {tab === "proof" && <dl><dt>Record</dt><dd>{proofWords(cs)}</dd><dt>Signatures</dt><dd>This answer was signed by the Command Center OS and checked in your browser with both signatures.</dd><dt>Your look</dt><dd>Written to the read record of this case.</dd></dl>}
        </div>
        <div className="dcd-box"><h3>Details</h3><dl><dt>Opened</dt><dd>{time(cs.createdAt)}</dd><dt>Due</dt><dd>{time(cs.dueAt)}</dd><dt>Target</dt><dd>{cs.targetMin} min</dd><dt>Reason</dt><dd>{reasonLabel(cs.reason)}</dd><dt>Engine number</dt><dd>{cs.caseNo}</dd></dl>
          <h3 style={{ marginTop: 12 }}>What happens next</h3><p style={{ margin: 0 }}>{nextWords(cs)}</p></div>
      </div>
      <p className="dcd-mute">Keys: J next, K previous, Esc back, 1 2 3 tabs, C copy number.</p>
    </section>
  );
}
