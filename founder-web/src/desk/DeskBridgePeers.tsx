import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import * as P from "./desk_peers_pure";
import { TOO_FEW, type WindowId } from "./desk_reliability_pure";

/** ADMIN DESK / RESOLUTION HUB BL-29CC1-D5C part 6 step 1 U11 (9 Dec 2026): the PEER screen parts = demo V2 as real code (the sending program of every arrival line).
 *  Three pieces, ONE code for 390 / 820 / 1200+ (fluid grids, 44 px targets, no sideways scroll): <PeerPanel> on the Reliability tab (program map, ruler of labels, seal), <ProgramFilter> and <PeerRows> on the Refused Crossings screen (program filter, program card).
 *  Every answer is kernel-verified through deskCall (Rule 52: Ed25519 AND ML-DSA-65); a bad answer shows "Data unavailable" and keeps nothing. ONE-WAY LAW: this file only READS, nothing here calls Executive Command, no chart is drawn (his fake-graph rule).
 *  The program is the label the sender put on its own request; the two signatures are the proof, and the screen says so in words. All words, numbers and rules live in desk_peers_pure.ts. */
const CSS = `
.dpe-map{display:grid;grid-template-columns:minmax(0,1fr) 64px minmax(0,1fr);align-items:center;gap:0;margin:4px 0 14px}
.dpe-node{padding:12px 14px;border:1px solid var(--line);border-radius:14px;background:var(--glass);min-width:0}.dpe-node small{display:block;color:var(--mute);font-size:12.5px;margin-top:2px}.dpe-node b{display:block}
.dpe-edge{position:relative;height:2px;background:rgba(160,200,255,.35)}.dpe-edge::after{content:"";position:absolute;right:-1px;top:-4px;border-left:8px solid rgba(160,200,255,.6);border-top:5px solid transparent;border-bottom:5px solid transparent}
@media(max-width:620px){.dpe-map{grid-template-columns:1fr;gap:8px}.dpe-edge{width:2px;height:24px;margin:0 auto}.dpe-edge::after{right:-4px;top:auto;bottom:-1px;border:5px solid transparent;border-top:8px solid rgba(160,200,255,.6)}}
.dpe-tg{display:inline-flex;align-items:center;gap:8px;min-height:44px;padding:0 4px;border:0;background:transparent;color:inherit;font:inherit;font-weight:600;cursor:pointer;text-align:left}.dpe-tg i{display:inline-block;width:8px;height:8px;border-right:2px solid #8FB8FF;border-bottom:2px solid #8FB8FF;transform:rotate(-45deg);transition:transform .15s}.dpe-tg[aria-expanded="true"] i{transform:rotate(45deg)}
:root[data-hub-motion="reduced"] .dpe-tg i{transition:none}
.dpe-kid>span:first-child{padding-left:22px;color:var(--mute)}
.dpe-ruler{display:flex;height:14px;border-radius:7px;overflow:hidden;border:1px solid var(--line);margin:6px 0 4px}.dpe-ruler i{display:block;min-width:0}.dpe-ruler .a{background:rgba(138,147,166,.25)}.dpe-ruler .b{background:#6FA6F2}
.dpe-rl{display:flex;justify-content:space-between;color:var(--mute);font-size:12px;gap:8px;flex-wrap:wrap}
.dpe-seal{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;padding:10px 14px;border:1px solid rgba(143,184,255,.4);border-radius:12px;margin-top:10px}.dpe-seal[data-t="red"]{border-color:rgba(255,154,166,.55);color:#ff9aa6}.dpe-seal p{margin:0;min-width:0;flex:1 1 16rem}
.dpe-btn{min-height:44px;padding:0 16px;border-radius:999px;border:1px solid var(--line);background:var(--glass);color:var(--mute);font:inherit;cursor:pointer}.dpe-btn:disabled{opacity:.5;cursor:default}
.dpe-fil{display:flex;flex-wrap:wrap;gap:8px;margin:0 0 10px}.dpe-fil button{min-height:44px;padding:0 16px;border-radius:999px;border:1px solid var(--line);background:var(--glass);color:var(--mute);font:inherit;cursor:pointer}.dpe-fil button[aria-pressed="true"]{background:#1b3157;color:inherit;border-color:#2c4f93}.dpe-fil b{color:inherit;margin-left:6px}
.dpe-by{display:inline-flex;align-items:center;gap:6px;padding:2px 10px;border-radius:999px;border:1px solid rgba(143,184,255,.5);color:#8FB8FF;font-size:12px;white-space:nowrap}.dpe-by.old{border-color:var(--line);color:var(--mute)}
.dpe-note{margin:8px 0 0;color:var(--mute);font-size:13px;line-height:1.5}
.dpe-id{display:inline-block;padding:1px 8px;border-radius:6px;background:rgba(143,184,255,.1);border:1px solid var(--line);font-family:ui-monospace,SFMono-Regular,Menlo,monospace;font-size:12.5px;overflow-wrap:anywhere}
.dpe button:focus-visible,.dpe-fil button:focus-visible,.dpe-btn:focus-visible{outline:2px solid #8FB8FF;outline-offset:2px}
`;
export const PeerStyle = () => <style>{CSS}</style>;
const POLL_MS = 60000;

/** ONE read of the peer door: one call at a time (the Hub allows one in flight per person), a bad answer keeps nothing, a 429 keeps what is on screen. */
export function usePeers(win: WindowId, test: boolean, on: boolean): { v: P.View | null; bad: string | null; busy: boolean; reload: () => void } {
  const [v, setV] = useState<P.View | null>(null), [bad, setBad] = useState<string | null>(null), [busy, setBusy] = useState(false);
  const seq = useRef(0), inflight = useRef(false), again = useRef(false);
  const body = useMemo(() => P.requestBody(win, test), [win, test]);
  const load = useCallback(async () => {
    if (!body || !on) return;
    if (inflight.current) { again.current = true; return; }
    inflight.current = true; const mine = ++seq.current; setBusy(true);
    try {
      const r = await deskCall("POST", "/desk/v1/bridge/peers", body); if (mine !== seq.current) return;
      const p = r.status === 200 ? P.parsePeers(r.json) : null;
      if (p) { setV(p); setBad(null); } else if (r.status === 429) { /* keep what is on screen, it is still true */ } else { setV(null); setBad(P.errorWords(r.status === 403 ? 403 : 503)); }
    } catch { if (mine === seq.current) { setV(null); setBad(P.errorWords(503)); } }
    finally { inflight.current = false; setBusy(false); if (again.current) { again.current = false; void load(); } }
  }, [body, on]);
  useEffect(() => { void load(); }, [load]);
  useEffect(() => { if (!on) return; const t = window.setInterval(() => void load(), POLL_MS); return () => window.clearInterval(t); }, [on, load]);
  const reload = useCallback(() => void load(), [load]);
  return { v, bad, busy, reload };
}

/** A problem that arrived after the program answer was made is not known yet: ask the Hub once more for that exact set, never in a loop (the same set is asked only once). */
export function useAskAgain(v: P.View | null, pks: string[], reload: () => void): void {
  const miss = P.missingPks(v, pks).join("|"), asked = useRef("");
  useEffect(() => { if (miss !== "" && miss !== asked.current) { asked.current = miss; reload(); } }, [miss, reload]);
}

export type PeerAnswer = ReturnType<typeof usePeers>;

/** The program map at the very top of the Reliability tab (demo V2, section 1): Founder program to Hub door, then a table whose program row opens into its kinds of request. Hidden while the screen shows a past moment. */
export function PeerPanel({ a, asOf }: { a: PeerAnswer; asOf: number | null }) {
  const { v, bad, busy, reload } = a;
  const [open, setOpen] = useState<string[]>([]);
  const groups = useMemo(() => (v ? P.mapGroups(v) : []), [v]);
  const toggle = (id: string) => setOpen((o) => (o.includes(id) ? o.filter((x) => x !== id) : [...o, id]));
  if (asOf !== null) return <section className="drl-box dpe" aria-label="Sending programs"><PeerStyle /><p className="dpe-note">{P.asOfNote}</p></section>;
  return <section className="drl-box dpe" aria-label="Sending programs"><PeerStyle />
    <div className="drl-hd"><h3 className="drl-h3">{P.MAP_TITLE}</h3>{v && <button type="button" className="drl-btn alt" disabled={busy} onClick={reload}>{busy ? "Refreshing…" : "Refresh"}</button>}</div>
    {bad && <p role="alert" className="dpe-note">{bad}</p>}
    {!v && !bad && <p role="status" className="dpe-note">Loading…</p>}
    {v && <>
      <div className="dpe-map"><div className="dpe-node"><b>{P.peerLabel("founder-bridge")}</b><small>program id {P.PEERS["founder-bridge"].id}</small></div><div className="dpe-edge" aria-hidden="true" /><div className="dpe-node"><b>Hub door</b><small>closed requests only, HTTP/3</small></div></div>
      {P.mapIsEmpty(v) ? <p className="dpe-note">{P.MAP_EMPTY}</p> : <div role="table" aria-label={P.MAP_TITLE}>
        <div className="drl-prow h" role="row"><span>Program / request</span><span>Arrived</span><span>Got through</span><span>Refused</span><span>Typical delay</span></div>
        {groups.map((g) => { const isOpen = open.includes(g.peer); return <div key={g.peer} role="rowgroup">
          <div className="drl-prow" role="row"><span><button type="button" className="dpe-tg" aria-expanded={isOpen} disabled={g.kinds.length === 0} onClick={() => toggle(g.peer)}><i aria-hidden="true" />{g.head.label}</button></span>
            <span data-k="Arrived">{g.head.arrived}</span><span data-k="Got through">{g.head.through}</span><span data-k="Refused">{g.head.refused}</span><span data-k="Typical delay">{g.head.typical}</span></div>
          {isOpen && g.kinds.map((k) => <div key={k.id} className="drl-prow dpe-kid" role="row"><span>{k.label}</span><span data-k="Arrived">{k.arrived}</span><span data-k="Got through">{k.through}</span><span data-k="Refused">{k.refused}</span><span data-k="Typical delay">{k.typical}</span></div>)}
        </div>; })}
      </div>}
      <p className="dpe-note">{P.MAP_NOTE}</p>
      <p className="dpe-note">{P.LABEL_NOTE}</p>
    </>}
  </section>;
}

/** Where the labels begin, and the seal (demo V2, section 3): a 30 day ruler and one line that proves the program record was not touched. The check runs once when the answer first arrives, so the line already says its result; "Check again" asks the Hub again. */
export function PeerSeal({ a, asOf, utc }: { a: PeerAnswer; asOf: number | null; utc: boolean }) {
  const { v } = a;
  const [chk, setChk] = useState<P.Check | null>(null), [note, setNote] = useState(""), [sealBusy, setSealBusy] = useState(false), ran = useRef(false);
  const ruler = useMemo(() => (v ? P.ruler(v, utc) : null), [v, utc]);
  const check = useCallback(async () => {
    setSealBusy(true); setNote("");
    try {
      const r = await deskCall("POST", "/desk/v1/bridge/peers/check", {}); const c = r.status === 200 ? P.parseCheck(r.json) : null;
      if (c) setChk(c); else setNote(r.status === 429 ? "Wait ten seconds, then check again." : P.errorWords(r.status === 403 ? 403 : 503));
    } catch { setNote(P.errorWords(503)); } finally { setSealBusy(false); }
  }, []);
  const haveV = v !== null;
  useEffect(() => { if (haveV && asOf === null && !ran.current) { ran.current = true; void check(); } }, [haveV, asOf, check]);
  if (asOf !== null || !v || !ruler) return null;
  return <section className="drl-box dpe" aria-label="Program labels"><PeerStyle />
    <div className="drl-hd"><h3 className="drl-h3">Program labels, last {P.RULER_DAYS} days</h3></div>
    <div className="dpe-ruler" role="img" aria-label={ruler.begin}><i className="a" style={{ flex: ruler.beginPct ?? 100 }} />{ruler.beginPct !== null && ruler.beginPct < 100 && <i className="b" style={{ flex: 100 - ruler.beginPct }} />}</div>
    <div className="dpe-rl"><span>{ruler.from}</span><span>{ruler.begin}</span><span>{ruler.to}</span></div>
    <p className="dpe-note">{P.RULER_NOTE}</p>
    <div className="dpe-seal" data-t={chk?.result === "broken" ? "red" : "ok"}><p role="status" aria-live="polite">{note || P.sealLine(chk, v.labels.lines)}</p>
      <button type="button" className="dpe-btn" disabled={sealBusy} onClick={() => void check()}>{sealBusy ? "Checking…" : chk ? "Check again" : "Check record"}</button></div>
  </section>;
}

/** The Refused Crossings screen part: one filter row, All programs / Founder program / Not recorded, each with its count (demo V2, section 2). With no problem in the range the screen already says so; this adds only the new sentence. */
export function ProgramFilter({ v, pks, value, onChange }: { v: P.View | null; pks: string[]; value: P.Filter; onChange: (f: P.Filter) => void }) {
  if (!v) return null;
  if (pks.length === 0) return <p className="dpe-note"><PeerStyle />{P.FILTER_EMPTY_TAIL}</p>;
  return <div className="dpe-fil" role="group" aria-label="Program"><PeerStyle />{P.chips(v, pks).map((c) => <button key={c.id} type="button" aria-pressed={value === c.id} onClick={() => onChange(c.id)}>{c.label}<b>{c.n}</b></button>)}</div>;
}

/** The sentence under the list: the label is the sender's own word, the two signatures are the proof. Shown only when the Hub gave a verified answer. */
export function LabelNote({ v }: { v: P.View | null }) {
  return v ? <p className="dpe-note"><PeerStyle />{P.LABEL_NOTE}</p> : null;
}

/** The program card as rows of the Details list, in the order of demo V2: Sent by, Program id with its key id, Key, First and last seen. A row the Hub did not list in this answer shows nothing: a program is never guessed. */
export function PeerRows({ v, pk, keyId, utc }: { v: P.View | null; pk: string; keyId: string; utc: boolean }) {
  const c = P.card(v, pk, utc, keyId);
  if (!c) return null;
  return <>
    <dt>Sent by</dt><dd><span className={c.recorded ? "dpe-by" : "dpe-by old"}>{c.sentBy}</span></dd>
    <dt>Program id</dt><dd>{c.recorded ? <><span className="dpe-id">{c.programId}</span> &nbsp;key <span className="dpe-id">{c.keyId}</span></> : c.programId}</dd>
    <dt>Key</dt><dd>{c.key}</dd>
    {c.seen !== null && <><dt>First and last seen</dt><dd>{c.seen}</dd></>}
    {c.note !== "" && <><dt>Labels</dt><dd>{c.note}</dd></>}
  </>;
}

export { TOO_FEW };
