import { useCallback, useEffect, useRef, useState } from "react";
import { deskCall } from "./desk_kernel";
import type { Call } from "./desk_settings_sync";
import { readRow, rowOf } from "./desk_settings_pure";
import { EXTEND, LATER_DEFAULT_SAFETY, LATER_PRESETS, SAFETY, actBody, cancelWord, canCancel, canExtend, canKeep, changeLine, countWord, firstOther, fromLocalInput, laterProblem, laterRows, leftWords, newRequestId, parseList, presetAt, safetyWord, scheduleBody, stateWord, whenLine, toLocalInput, toneOf, valueChoices, whyWords, type LaterAction, type LaterList } from "./desk_later_pure";

/** HUB PART 3e Apply later (SIDE: ADMIN DESK (RESOLUTION HUB)): the form, the list and the three actions Keep it, Extend and Cancel. Every call goes through the signed doors (deskCall), the answer is read strictly (parseList), and any doubt shows "Data unavailable". */
export const LATER_CSS = `
.dlt-form{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px 16px;padding:14px 0}.dlt-form label{display:grid;gap:5px;align-content:start;align-self:start;font-size:12.5px;color:var(--mute);min-width:0}.dlt-form .wide{grid-column:1/-1}
.dlt-form .dst-fld,.dlt-form select.dst-fld{width:100%;min-width:0;box-sizing:border-box}.dlt-pre{display:flex;gap:8px;flex-wrap:wrap;margin-top:6px}.dlt-pre button{min-height:44px;padding:0 14px;border:1px solid var(--line);border-radius:99px;background:transparent;color:var(--mute);font:600 12.5px inherit;font-family:inherit;cursor:pointer}.dlt-pre button:hover{color:var(--ink);background:rgba(255,255,255,.05)}
.dlt-bar{display:flex;align-items:center;gap:12px;flex-wrap:wrap;padding:10px 0 14px}.dlt-bar span{color:var(--mute);font-size:12.5px;flex:1 1 220px;min-width:0}.dlt-bar .dst-btn:disabled{opacity:.5;cursor:not-allowed}
.dlt-list{list-style:none;margin:0;padding:0}.dlt-list li{display:grid;gap:8px;padding:14px 0;border-top:1px solid var(--line)}.dlt-list li:first-child{border-top:0}
.dlt-top{display:flex;justify-content:space-between;align-items:flex-start;gap:10px;flex-wrap:wrap}.dlt-top b{font-size:14px;min-width:0;flex:1 1 220px}
.dlt-chip{display:inline-flex;align-items:center;gap:6px;border:1px solid var(--line);border-radius:99px;padding:4px 11px;font-size:12px;font-weight:600;white-space:nowrap}.dlt-chip i{width:7px;height:7px;border-radius:50%;background:#8da4cc}
.dlt-chip[data-tone="live"]{border-color:rgba(255,217,168,.5);color:#FFD9A8}.dlt-chip[data-tone="live"] i{background:#FFD9A8}.dlt-chip[data-tone="wait"]{border-color:rgba(111,166,242,.45);color:#9cc0ff}.dlt-chip[data-tone="wait"] i{background:#6fa6f2}.dlt-chip[data-tone="done"] i{background:#7fd1a0}.dlt-chip[data-tone="stop"]{color:var(--mute)}
.dlt-meta{color:var(--mute);font-size:12.5px;overflow-wrap:anywhere}.dlt-act{display:flex;gap:8px;flex-wrap:wrap;align-items:center}
.dlt-msg{padding:10px 0;font-size:13px}.dlt-msg[data-ok="0"]{color:#FFD9A8}
@media (max-width:820px){.dlt-form{grid-template-columns:minmax(0,1fr)}}
`;
const when = (ms: number) => new Date(ms).toLocaleString();

export function DeskLater({ call = deskCall as Call }: { call?: Call }) {
  const [list, setList] = useState<LaterList | null>(null), [down, setDown] = useState(false), [now, setNow] = useState(() => Date.now()), [tick, setTick] = useState(0);
  const [key, setKey] = useState("appearance.density"), [to, setTo] = useState(() => firstOther(rowOf("appearance.density")!, readRow("appearance.density"))), [whenIn, setWhenIn] = useState(""), [safety, setSafety] = useState<number | null>(LATER_DEFAULT_SAFETY), [why, setWhy] = useState("");
  const [busy, setBusy] = useState(false), [msg, setMsg] = useState<{ ok: boolean; t: string } | null>(null), [ext, setExt] = useState<Record<string, number>>({});
  const idRef = useRef<{ sig: string; id: string } | null>(null);
  const row = rowOf(key)!, cur = readRow(key), choices = valueChoices(row);
  const form = { key, to, whenMs: fromLocalInput(whenIn), safetyS: safety, reason: why }, problem = laterProblem(form, now);
  useEffect(() => { const t = window.setInterval(() => setNow(Date.now()), 1000); return () => window.clearInterval(t); }, []);
  useEffect(() => { const on = () => setTick((n) => n + 1); window.addEventListener("hub-settings-change", on); window.addEventListener("hub-later-change", on); return () => { window.removeEventListener("hub-settings-change", on); window.removeEventListener("hub-later-change", on); }; }, []);
  const load = useCallback(async () => {
    try { const t0 = Date.now(), r = await call("POST", "/desk/v1/settings/list", {}), l = r.status === 200 ? parseList(r.json, t0) : null; if (l) { setList(l); setDown(false); } else setDown(true); } catch { setDown(true); }
  }, [call]);
  useEffect(() => { void load(); const t = window.setInterval(() => void load(), 15000); return () => window.clearInterval(t); }, [load, tick]);
  const pickKey = (k: string) => { const r = rowOf(k); if (!r) return; setKey(k); setTo(firstOther(r, readRow(k))); };
  const schedule = async () => {
    if (problem || busy) return;
    const body = scheduleBody(form, "x"), sig = JSON.stringify({ ...body, request_id: "" });
    if (!idRef.current || idRef.current.sig !== sig) idRef.current = { sig, id: newRequestId() };
    setBusy(true); setMsg(null);
    try {
      const r = await call("POST", "/desk/v1/settings/schedule", { ...body, request_id: idRef.current.id });
      const j = (r.json ?? {}) as { ok?: boolean; duplicate?: boolean };
      if (r.status === 200 && j.ok) { setMsg({ ok: true, t: j.duplicate ? "This change was already scheduled. Nothing was added twice." : `Scheduled. ${row.title} changes at ${when(form.whenMs)}.` }); idRef.current = null; setWhy(""); setWhenIn(""); await load(); }
      else setMsg({ ok: false, t: whyWords(r.status, r.json) });
    } catch { setMsg({ ok: false, t: "Data unavailable. Nothing was changed." }); }
    setBusy(false);
  };
  const act = async (id: string, action: LaterAction) => {
    if (busy) return; setBusy(true); setMsg(null);
    try {
      const r = await call("POST", "/desk/v1/settings/act", actBody(id, action, ext[id] ?? 3600)), j = (r.json ?? {}) as { ok?: boolean; state?: string };
      if (r.status === 200 && j.ok) {
        setMsg({ ok: true, t: j.state === "kept" ? "Kept. The change stays and the safety timer is over." : j.state === "cancelled" ? "Cancelled. Nothing was changed." : j.state === "rolled_back" ? "Put back. The setting is at its old value again." : "The safety timer was set again. It counts from now." });
        try { window.dispatchEvent(new Event("hub-later-poke")); } catch { /* no window */ }
        await load();
      } else setMsg({ ok: false, t: whyWords(r.status, r.json) });
    } catch { setMsg({ ok: false, t: "Data unavailable. Nothing was changed." }); }
    setBusy(false);
  };
  return (
    <section aria-label="Apply later">
      <style>{LATER_CSS}</style>
      <h3>Apply later</h3>
      <div className="dst-box">
        <div className="dst-row"><div><b>Change a setting at a time you choose</b><small>It changes by itself at that time. With a safety timer it returns by itself unless you keep it. The server clock decides, so it works with this page closed.</small></div></div>
        <div className="dlt-form">
          <label>Setting<select className="dst-fld" aria-label="Setting to change" value={key} onChange={(e) => pickKey(e.target.value)}>{laterRows().map((r) => <option key={r.key} value={r.key}>{r.title}</option>)}</select></label>
          <label>New value
            {row.kind === "text" ? <input className="dst-fld" aria-label="New value" value={to} maxLength={row.max} onChange={(e) => setTo(e.target.value)} /> : <select className="dst-fld" aria-label="New value" value={to} onChange={(e) => setTo(e.target.value)}>{choices.map(([v, t]) => <option key={v} value={v}>{t}{v === cur ? " (now)" : ""}</option>)}</select>}
          </label>
          <label>Apply at (your device time)<input className="dst-fld" type="datetime-local" aria-label="Apply at" value={whenIn} onChange={(e) => setWhenIn(e.target.value)} />
            <span className="dlt-pre">{LATER_PRESETS.map((p) => <button key={p.id} type="button" onClick={() => setWhenIn(toLocalInput(presetAt(p.id, Date.now())))}>{p.label}</button>)}</span></label>
          <label>Safety<select className="dst-fld" aria-label="Safety timer" value={safety === null ? "" : String(safety)} onChange={(e) => setSafety(e.target.value === "" ? null : Number(e.target.value))}>{SAFETY.map(([v, t]) => <option key={String(v)} value={v === null ? "" : String(v)}>{t}</option>)}</select></label>
          <label className="wide">Reason (kept in the record)<input className="dst-fld" aria-label="Reason" value={why} maxLength={300} placeholder="Why this change, in a few words" onChange={(e) => setWhy(e.target.value)} /></label>
        </div>
        <div className="dlt-bar"><button type="button" className="dst-btn" disabled={problem !== null || busy} onClick={() => void schedule()}>Schedule</button><span role="status">{problem ?? "Ready. The time and the safety timer are checked again on the server."}</span></div>
        {msg && <div className="dlt-msg" role="status" data-ok={msg.ok ? "1" : "0"}>{msg.t}</div>}
      </div>
      <h3 style={{ marginTop: 14 }}>Scheduled changes</h3>
      <div className="dst-box">
        {down && <div className="dst-empty" role="alert">Data unavailable. Nothing is shown that could not be checked.</div>}
        {!down && list && <div className="dlt-bar"><span role="status">{countWord(list)}</span></div>}
        {!down && list && list.items.length === 0 && <div className="dst-empty">Nothing scheduled yet.</div>}
        {!down && list && list.items.length > 0 && <ul className="dlt-list">{list.items.map((it) => (
          <li key={it.id}>
            <div className="dlt-top"><b>{changeLine(it)}</b><span className="dlt-chip" data-tone={toneOf(it)}><i aria-hidden="true" />{stateWord(it)}</span></div>
            <div className="dlt-meta">{whenLine(it, now, list.skew)} · Safety: {safetyWord(it.safetyS)}</div>
            <div className="dlt-meta">Reason: {it.reason}</div>
            {(canKeep(it) || canCancel(it)) && <div className="dlt-act">
              {canKeep(it) && <button type="button" className="dst-btn" disabled={busy} onClick={() => void act(it.id, "keep")}>Keep it</button>}
              {canExtend(it) && <><select className="dst-fld" style={{ minWidth: 110 }} aria-label="Extend by" value={String(ext[it.id] ?? 3600)} onChange={(e) => setExt({ ...ext, [it.id]: Number(e.target.value) })}>{EXTEND.map(([v, t]) => <option key={v} value={v}>{t}</option>)}</select><button type="button" className="dst-btn" disabled={busy} onClick={() => void act(it.id, "extend")}>Extend</button></>}
              {canCancel(it) && <button type="button" className="dst-btn" disabled={busy} onClick={() => void act(it.id, "cancel")}>{cancelWord(it)}</button>}
            </div>}
          </li>))}</ul>}
      </div>
    </section>
  );
}
