import { useEffect, useRef, useState } from "react";
import { DeskRefused, deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { UNVERIFIED_TEXT, caseRefOk, leftWords, tenantOk } from "./desk_bind_pure";
import { REASON_MAX, askCorrectionWords, buildCorrection, buildDecideCorrection, buildHistoryOf, confirmedWords, correctionOutcomeWords, historyWords, outcomeOfCorrection, parseCaseHistory, parseConfirmed, parsePendingCorrection, reasonProblem, type HistoryStep, type PendingCorrection } from "./desk_correction_pure";

/** ADMIN DESK B13 T5 (BL-46, 29 Nov 2026): CORRECT a wrong case-to-company binding with a second person. One staff person proposes (the case and the company it really belongs to, with a reason), a DIFFERENT person with the right to assign cases
 *  confirms in his OWN session, and he confirms only what his screen shows (the confirmation carries the 12-character hash of that exact item). Nobody confirms their own proposal; it runs out after 24 hours. The old binding is never edited: the correction is added as history.
 *  When it is confirmed, every open consent request and live access window of the case is closed and the screen shows the counts and the old company, so the people can be told. The reason is for the second person only; it never reaches the audit trail.
 *  Every answer is kernel-verified (Rule 52); one that cannot be trusted shows "Data unavailable". Same code on 390 / 820 / 1200+ (the dbx styles of Company confirmation). */
export function DeskCaseCorrection() {
  const [caseRef, setCaseRef] = useState(""), [toTenant, setToTenant] = useState(""), [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false), [msg, setMsg] = useState(""), [items, setItems] = useState<PendingCorrection[] | null>(null), [bad, setBad] = useState(false), [tick, setTick] = useState(0), [now, setNow] = useState(Date.now());
  const [hist, setHist] = useState<HistoryStep[] | null>(null), [histMsg, setHistMsg] = useState("");
  const asked = useRef(0);
  const body = buildCorrection(caseRef, toTenant, reason), rp = reason.trim() === "" ? null : reasonProblem(reason);
  useEffect(() => {
    let live = true; asked.current = Date.now();
    deskCall("POST", "/desk/v1/case/correction/pending", {}).then((r) => { if (!live) return; const p = r.status === 200 ? parsePendingCorrection(r.json) : null; if (p) { setItems(p); setBad(false); } else { setItems(null); setBad(true); } })
      .catch(() => { if (live) { setItems(null); setBad(true); } });
    return () => { live = false; };
  }, [tick]);
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 1000); return () => clearInterval(t); }, []);
  const left = (secs: number) => Math.max(0, secs - Math.floor((now - asked.current) / 1000));
  useEffect(() => { if (items && items.some((m) => left(m.secondsLeft) === 0)) setTick((n) => n + 1); });   // a proposal ran out: ask the Desk again
  async function call(path: string, b: unknown) {
    setBusy(true); setMsg("");
    try {
      const r = await deskCall("POST", path, b);
      const c = r.status === 200 ? parseConfirmed(r.json) : null;
      setMsg(c ? confirmedWords(c) : correctionOutcomeWords(r.status === 200 || r.status === 409 || r.status === 403 ? outcomeOfCorrection(r.json) : null));
    } catch (e) { setMsg(e instanceof DeskRefused ? UNVERIFIED_TEXT : "The Desk could not be reached. Look at the list below before you try again."); }
    setBusy(false); setTick((n) => n + 1);
  }
  async function showHistory() {
    setHist(null); setHistMsg("");
    const b = buildHistoryOf(caseRef); if (!b) { setHistMsg("Write the case reference first."); return; }
    try { const r = await deskCall("POST", "/desk/v1/case/correction/history", b); const h = r.status === 200 ? parseCaseHistory(r.json) : null; if (h) setHist(h); else setHistMsg(r.status === 404 ? "This case has no binding yet." : UNAVAILABLE_TEXT); }
    catch (e) { setHistMsg(e instanceof DeskRefused ? UNVERIFIED_TEXT : "The Desk could not be reached."); }
  }
  const propose = () => { if (!body) { setMsg("Write the case reference, the ID of the company it really belongs to, and a reason."); return; } void call("/desk/v1/case/correction/propose", body); };
  const decide = (m: PendingCorrection, confirm: boolean) => { const b = buildDecideCorrection(m.id, confirm, confirm ? m.hash : null); if (b) void call("/desk/v1/case/correction/decide", b); };
  const withdraw = (m: PendingCorrection) => { void call("/desk/v1/case/correction/withdraw", { proposal_id: m.id }); };
  return (
    <>
      <section className="dbx-box" aria-labelledby="dbx-cc-h"><h3 id="dbx-cc-h">Correct a wrong company on a case</h3>
        <p style={{ margin: 0 }}><small>Use this only when a case was tied to the wrong company. The old entry stays in the history; the case moves to the right company, and every open consent request and live access window of the case is closed.</small></p>
        <div className="dbx-grid" style={{ marginTop: 12 }}>
          <label>Case reference <input value={caseRef} onChange={(e) => setCaseRef(e.target.value)} autoComplete="off" spellCheck={false} placeholder="C-000123" aria-invalid={caseRef !== "" && !caseRefOk(caseRef)} /></label>
          <label>ID of the right company <input value={toTenant} onChange={(e) => setToTenant(e.target.value)} autoComplete="off" spellCheck={false} placeholder="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx" aria-invalid={toTenant !== "" && !tenantOk(toTenant)} /></label>
        </div>
        <label style={{ marginTop: 12 }}>Why you are sure ({[...reason.trim()].length}/{REASON_MAX}) <textarea rows={2} value={reason} maxLength={REASON_MAX} onChange={(e) => setReason(e.target.value.replace(/[\r\n]+/g, " "))} /></label>
        <p style={{ margin: "8px 0 0" }}><small>A different person with the right to assign cases has to confirm it. It runs out after 24 hours. The reason is for that person only; it is never written to the audit trail.</small></p>
        {rp && <p role="status"><small>{rp}</small></p>}
        <div style={{ marginTop: 12, display: "flex", gap: 8, flexWrap: "wrap" }}>
          <button type="button" className="dbx-btn" disabled={busy || !body} onClick={propose}>Send correction for confirmation</button>
          <button type="button" className="dbx-btn" disabled={busy || !caseRefOk(caseRef)} onClick={() => void showHistory()}>Show this case's history</button>
        </div>
        {msg && <p role="status">{msg}</p>}
        {histMsg && <p role="status"><small>{histMsg}</small></p>}
        {hist && <ol className="dbx-list" aria-label="History of the case binding">{hist.map((h) => <li key={h.step} className="dbx-row"><span>{historyWords(h)}<br /><small>Company <code>{h.tenantId}</code></small></span></li>)}</ol>}
      </section>
      <section className="dbx-box"><h3>Corrections waiting for confirmation</h3>
        {bad && <p role="status"><b>{UNAVAILABLE_TEXT}</b> The open corrections could not be verified, so none are shown.</p>}
        {!bad && items === null && <small>Loading…</small>}
        {items && items.length === 0 && <small>Nothing is waiting.</small>}
        {items && items.length > 0 && <ul className="dbx-list">{items.map((m) => {
          const l = left(m.secondsLeft);
          return (<li key={m.id} className="dbx-row"><span>{askCorrectionWords(m)}<br /><small>Reason given: {m.reason}</small><br /><small>Proposed by a {m.proposerRole} · {leftWords(l)}</small></span>
            <span className="dbx-act">{m.mine
              ? <button type="button" className="dbx-btn" disabled={busy || l === 0} onClick={() => withdraw(m)}>Take back</button>
              : <><button type="button" className="dbx-btn" disabled={busy || l === 0} onClick={() => decide(m, true)}>Confirm</button><button type="button" className="dbx-btn" disabled={busy || l === 0} onClick={() => decide(m, false)}>Decline</button></>}</span></li>);
        })}</ul>}
      </section>
    </>
  );
}
