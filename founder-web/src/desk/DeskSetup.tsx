import { useCallback, useEffect, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import * as S from "./desk_setup_pure";

/** ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 6 U12 (9 Dec 2026): the BRIDGE SETUP WIZARD = the approved demo SETUP-WIZARD-DEMO-09DEC.html as real code. It sits in the sidebar group Restricted Vault Perimeter beside the Security Vault,
 *  behind the same passkey lock (DeskLock), for the Chairman alone (his 22:03 and 22:08 words). ONE code for 390 / 820 / 1200+ (fluid grids, 44 px targets, no sideways scroll).
 *  Every answer is kernel-verified through deskCall (Rule 52: Ed25519 AND ML-DSA-65); a bad answer shows "Data unavailable" and keeps nothing. ONE-WAY LAW: this screen reads, starts one run and asks the Hub to check its own record; nothing here calls Executive Command,
 *  opens the link window or sends the test (the test matter is sent from Executive Command; the Hub only answers). No chart, no invented number: each line below is read from a record the Hub keeps. All words and rules live in desk_setup_pure.ts. */
const CSS = `
.dsu{display:grid;gap:12px;margin-top:6px}.dsu *{box-sizing:border-box}
.dsu-box{padding:14px 16px;border:1px solid var(--line);border-radius:16px;background:var(--glass);min-width:0;overflow-wrap:anywhere;margin:0}
.dsu-hd{display:flex;justify-content:space-between;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:8px}
.dsu-h3{margin:0;font-size:12px;letter-spacing:.12em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dsu-note{color:var(--mute);font-size:13px;line-height:1.6;margin:6px 0 0}
.dsu-chip{display:inline-block;border:1px solid rgba(230,195,106,.5);color:#e6c36a;border-radius:999px;padding:3px 12px;font-size:12.5px}
.dsu-chip[data-t="ok"]{border-color:rgba(143,184,255,.55);color:#8FB8FF}.dsu-chip[data-t="r"]{border-color:rgba(255,154,166,.55);color:#ff9aa6}.dsu-chip[data-t="m"]{border-color:var(--line);color:var(--mute)}
.dsu-id{display:inline-block;padding:1px 8px;border-radius:6px;background:rgba(143,184,255,.1);border:1px solid var(--line);font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;font-size:12.5px;overflow-wrap:anywhere}
.dsu-win{display:flex;gap:12px;align-items:center;justify-content:space-between;flex-wrap:wrap;padding:12px 14px;border:1px solid var(--line);border-radius:14px;background:var(--glass)}
.dsu-win b{display:block}.dsu-win small{color:var(--mute);font-size:12.5px}
.dsu-steps{list-style:none;margin:0;padding:0;display:grid;gap:8px}
.dsu-step{display:grid;grid-template-columns:36px minmax(0,1fr) auto;gap:12px;align-items:start;padding:12px 14px;border:1px solid var(--line);border-radius:14px;background:var(--glass)}
.dsu-n{width:30px;height:30px;border-radius:50%;display:grid;place-items:center;font-weight:600;border:1px solid var(--line);color:var(--mute)}
.dsu-step[data-t="ok"] .dsu-n{background:rgba(111,166,242,.18);border-color:rgba(143,184,255,.6);color:#8FB8FF}.dsu-step[data-t="w"] .dsu-n{border-color:rgba(230,195,106,.6);color:#e6c36a}.dsu-step[data-t="r"] .dsu-n{border-color:rgba(255,154,166,.6);color:#ff9aa6}
.dsu-step b{display:block}.dsu-step p{margin:2px 0 0;color:var(--mute);font-size:13px}
.dsu-ev{margin-top:6px;display:grid;gap:3px;font-size:13px}.dsu-ev span{color:var(--mute)}.dsu-ev em{font-style:normal}
.dsu-run{position:relative;overflow:hidden;border-color:rgba(143,184,255,.45);box-shadow:0 0 18px rgba(74,118,196,.2)}
.dsu-run::before{content:"";position:absolute;inset:0 0 auto 0;height:3px;background:linear-gradient(90deg,#1b2f66,#2c4f93,#4a76c4,#6d5bd0,#4a3a9a)}
.dsu-pre{display:flex;flex-wrap:wrap;gap:8px;margin:8px 0}
.dsu-act{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:10px 0 4px}
.dsu-why{color:#e6c36a;font-size:13px}
.dsu-btn{min-height:44px;padding:0 16px;border-radius:999px;border:1px solid var(--line);background:var(--glass);color:var(--mute);font:inherit;cursor:pointer}
.dsu-btn[data-go="1"]{background:#1b3157;color:inherit;border-color:#2c4f93}.dsu-btn:disabled{opacity:.55;cursor:not-allowed}
.dsu-btn:focus-visible{outline:2px solid #8FB8FF;outline-offset:2px}
.dsu-tr{display:grid;grid-template-columns:repeat(auto-fit,minmax(92px,1fr));row-gap:14px;margin:10px 0 12px}
.dsu-tr>div{position:relative;padding:22px 6px 0;text-align:center;font-size:12.5px;color:var(--mute);min-width:0}.dsu-tr>div b{display:block;font-size:13px;color:inherit;font-weight:600}
.dsu-tr>div::before{content:"";position:absolute;top:6px;left:0;right:0;height:2px;background:rgba(160,200,255,.25)}
.dsu-tr>div::after{content:"";position:absolute;top:1px;left:50%;margin-left:-6px;width:12px;height:12px;border-radius:50%;background:#8A93A6}
.dsu-tr>div[data-t="ok"]::after{background:#6FA6F2;box-shadow:0 0 8px #6FA6F2}.dsu-tr>div[data-t="w"]::after{background:#e6c36a;box-shadow:0 0 8px #e6c36a}.dsu-tr>div[data-t="r"]::after{background:#ff9aa6;box-shadow:0 0 8px #ff9aa6}
.dsu-dg{display:grid;gap:6px;font-size:13.5px;margin:6px 0 0}.dsu-dg>div{display:grid;grid-template-columns:10rem minmax(0,1fr);gap:8px}.dsu-dg span{color:var(--mute)}
.dsu-small{font-size:11.5px;color:var(--mute)}
@media(max-width:620px){.dsu-step{grid-template-columns:36px minmax(0,1fr)}.dsu-step .dsu-chip{grid-column:2;justify-self:start}.dsu-dg>div{grid-template-columns:1fr}}
`;
const Chip = ({ t, children }: { t: S.Tone; children: string }) => <span className="dsu-chip" data-t={t}>{children}</span>;
const Val = ({ value, id }: { value: string; id?: boolean }) => (id ? <span className="dsu-id">{value}</span> : <>{value}</>);

export function DeskSetup() {
  const [v, setV] = useState<S.View | null>(null), [bad, setBad] = useState<string | null>(null), [busy, setBusy] = useState(false), [msg, setMsg] = useState<string | null>(null);
  const [chk, setChk] = useState<S.Check | null>(null), [chkBad, setChkBad] = useState(false), [, setTick] = useState(0);
  const asked = useRef(0), inflight = useRef(false), expiredAsk = useRef("");
  const load = useCallback(async () => {
    if (inflight.current) return;
    inflight.current = true;
    try {
      const r = await deskCall("POST", S.PATH_STATE, {});
      const p = r.status === 200 ? S.parseState(r.json) : null;
      if (p) { setV(p); setBad(null); asked.current = Date.now(); } else if (r.status === 429) { /* keep what is on screen, it is still true */ } else { setV(null); setBad(S.errorWords(r.status)); }
    } catch { setV(null); setBad(S.errorWords(503)); }
    finally { inflight.current = false; }
  }, []);
  useEffect(() => { void load(); }, [load]);
  const open = v?.run?.state === "open";
  useEffect(() => {
    const t = window.setInterval(() => { if (document.visibilityState === "visible") void load(); }, open ? S.POLL_OPEN_MS : S.POLL_IDLE_MS);
    return () => window.clearInterval(t);
  }, [open, load]);
  useEffect(() => { if (!v) return; const t = window.setInterval(() => setTick((n) => n + 1), 1000); return () => window.clearInterval(t); }, [v === null]);
  const now = Date.now();
  const linkLeft = v ? S.countdown(v.link.leftS, asked.current, now) : 0;
  const run = v ? S.shownRun(v) : null, runLeft = run && v ? S.countdown(run.leftS, asked.current, now) : 0;
  // when the 15 minutes of an open run are over, ask the Hub once: it closes the run by itself and the screen shows the plain reason
  useEffect(() => { if (v && run && run.state === "open" && runLeft === 0 && expiredAsk.current !== run.code) { expiredAsk.current = run.code; void load(); } }, [runLeft, v, run, load]);

  const start = async () => {
    setBusy(true); setMsg(null); setChk(null);
    try {
      const r = await deskCall("POST", S.PATH_START, {});
      if (r.status === 200 && S.parseStart(r.json)) { await load(); }
      else { const e = r.json && typeof r.json === "object" ? (r.json as Record<string, unknown>).error : null; setMsg(S.startErrorWords(r.status, typeof e === "string" ? e : null)); await load(); }
    } catch { setMsg(S.errorWords(503)); } finally { setBusy(false); }
  };
  const check = async () => {
    setBusy(true); setChkBad(false); setChk(null);
    try { const r = await deskCall("POST", S.PATH_CHECK, {}); const c = r.status === 200 ? S.parseCheck(r.json) : null; if (c) setChk(c); else setChkBad(true); }
    catch { setChkBad(true); } finally { setBusy(false); }
  };

  const panel = v ? S.runPanel(v, run, linkLeft, runLeft, v.latest !== null && run !== null && v.latest.run === run.code) : null;
  const chkWords = S.checkWords(chk, chkBad);
  return (
    <div className="dsu" aria-label={S.TITLE}>
      <style>{CSS}</style>
      {bad && <p role="alert" className="dsu-box">{bad}</p>}
      {!v && !bad && <p role="status" className="dsu-note">Loading…</p>}
      {v && panel && (<>
        <div className="dsu-hd"><h3 className="dsu-h3">Setup</h3><Chip t={S.headerChip(v).tone}>{S.headerChip(v).text}</Chip></div>
        <div className="dsu-win"><div><b>{S.windowLine(v, linkLeft).title}</b><small>{S.WIN_SMALL}</small></div><Chip t={v.link.on ? "ok" : "m"}>{S.windowLine(v, linkLeft).chip}</Chip></div>

        <ol className="dsu-steps">
          {S.steps(v).map((s) => (
            <li key={s.n} className="dsu-step" data-t={s.tone}>
              <span className="dsu-n" aria-hidden="true">{s.n}</span>
              <div><b>{s.title}</b><p>{s.text}</p><div className="dsu-ev">{s.evidence.map((e) => <div key={e.label}><span>{e.label}</span><em><Val value={e.value} id={e.id} /></em></div>)}</div></div>
              <Chip t={s.tone}>{s.chip}</Chip>
            </li>
          ))}
        </ol>

        <section className="dsu-box dsu-run" aria-label={S.RUN_TITLE}>
          <div className="dsu-hd"><h3 className="dsu-h3">{S.RUN_TITLE}</h3><Chip t={panel.chip.tone}>{panel.chip.text}</Chip></div>
          {panel.lead && <p className="dsu-note" style={{ margin: "0 0 8px" }}>{S.RUN_NOTE_PRE} <span className="dsu-id">TEST-</span> {S.RUN_NOTE_POST}</p>}
          {panel.pre.length > 0 && <div className="dsu-pre">{panel.pre.map((p) => <Chip key={p.text} t={p.tone}>{p.text}</Chip>)}</div>}
          {panel.rows.length > 0 && <div className="dsu-dg">{panel.rows.map((r) => <div key={r.label}><span>{r.label}</span><em style={{ fontStyle: "normal" }}><Val value={r.value} id={r.id} /></em></div>)}</div>}
          <div className="dsu-tr" role="list" aria-label="The six stages of a test">{panel.trace.map((t) => <div key={t.name} role="listitem" data-t={t.tone}><b>{t.name}</b>{t.word}</div>)}</div>
          {panel.showNote && panel.note && <p className="dsu-note">{panel.note}</p>}
          <div className="dsu-act">
            <button type="button" className="dsu-btn" data-go={panel.action.kind === "start" || panel.action.kind === "again" ? "1" : "0"} disabled={panel.action.disabled || busy} onClick={() => void (panel.action.kind === "check" ? check() : start())}>{panel.action.label}</button>
            {panel.why && <span className="dsu-why">{panel.why}</span>}
            {msg && <span role="alert" className="dsu-why">{msg}</span>}
            {chkWords && <span role="status" className="dsu-chip" data-t={chkWords.tone}>{chkWords.text}</span>}
          </div>
          {panel.lead && <p className="dsu-note">{S.RUN_FOOT}</p>}
        </section>

        <section className="dsu-box" aria-label={S.REASONS_TITLE}>
          <div className="dsu-hd"><h3 className="dsu-h3">{S.REASONS_TITLE}</h3><Chip t="m">{S.REASONS_CHIP}</Chip></div>
          <div className="dsu-dg">{[...S.REASONS, S.MIDWAY].map((r) => <div key={r.word}><span>{r.word}</span><em style={{ fontStyle: "normal" }}>{r.fix}</em></div>)}</div>
          <p className="dsu-note">{S.REASONS_NOTE}</p>
        </section>

        <section className="dsu-box" aria-label={S.EXPECT_TITLE}>
          <div className="dsu-hd"><h3 className="dsu-h3">{S.EXPECT_TITLE}</h3></div>
          <div className="dsu-dg">{S.EXPECT.map(([a, b]) => <div key={a}><span>{a}</span><em style={{ fontStyle: "normal" }}>{b}</em></div>)}</div>
          <p className="dsu-note">{S.EXPECT_NOTE}</p>
        </section>
      </>)}
    </div>
  );
}
