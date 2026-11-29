import { useEffect, useRef, useState } from "react";
import { DeskRefused, deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { UNVERIFIED_TEXT, leftWords, tenantOk } from "./desk_bind_pure";
import { buildHistory, parseHistory, type Held } from "./desk_registry_pure";
import { END_REASONS, askWords, buildDecideIdent, buildEnd, buildProposeNumber, identOutcomeWords, outcomeOfIdent, parsePendingIdent, type PendingIdent } from "./desk_identifier_pure";

/** ADMIN DESK B13 T4I-6 (BL-46, 29 Nov 2026): record or end a company's REGISTRY NUMBER with a second person. One staff person proposes (the country, register and number are chosen in the finder above), a DIFFERENT person with the right to assign cases confirms or declines
 *  in his OWN session, and he confirms only what his screen shows (the confirmation carries the 12-character hash of that exact item). Nobody confirms their own proposal; a proposal runs out after 24 hours; every step is a ledger line that never holds the number.
 *  Every answer is kernel-verified (Rule 52); one that cannot be trusted shows "Data unavailable". Same code on 390 / 820 / 1200+ (the dbx styles of Company confirmation). */
export function DeskIdentifier({ tenantId, regId, register, number }: { tenantId: string; regId: number | null; register: string; number: string }) {
  const [busy, setBusy] = useState(false), [msg, setMsg] = useState(""), [items, setItems] = useState<PendingIdent[] | null>(null), [bad, setBad] = useState(false), [tick, setTick] = useState(0), [now, setNow] = useState(Date.now());
  const [held, setHeld] = useState<Held[] | null>(null), [why, setWhy] = useState<string>(END_REASONS[0][0]);
  const asked = useRef(0);
  const body = buildProposeNumber(tenantId, regId, number);
  useEffect(() => {
    let live = true; asked.current = Date.now();
    deskCall("POST", "/desk/v1/identifier/pending", {}).then((r) => { if (!live) return; const p = r.status === 200 ? parsePendingIdent(r.json) : null; if (p) { setItems(p); setBad(false); } else { setItems(null); setBad(true); } })
      .catch(() => { if (live) { setItems(null); setBad(true); } });
    return () => { live = false; };
  }, [tick]);
  useEffect(() => {
    setHeld(null);
    const b = buildHistory(tenantId); if (!b || !tenantOk(tenantId)) return;
    let live = true;
    deskCall("POST", "/desk/v1/registry/history", b).then((r) => { if (!live) return; const h = r.status === 200 ? parseHistory(r.json) : null; setHeld(h); }).catch(() => { if (live) setHeld(null); });
    return () => { live = false; };
  }, [tenantId, tick]);
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 1000); return () => clearInterval(t); }, []);
  const left = (secs: number) => Math.max(0, secs - Math.floor((now - asked.current) / 1000));
  useEffect(() => { if (items && items.some((m) => left(m.secondsLeft) === 0)) setTick((n) => n + 1); });   // a proposal ran out: ask the Desk again
  async function call(path: string, b: unknown) {
    setBusy(true); setMsg("");
    try { const r = await deskCall("POST", path, b); const w = outcomeOfIdent(r.json); setMsg(identOutcomeWords(r.status === 200 || r.status === 409 || r.status === 403 ? w : null)); }
    catch (e) { setMsg(e instanceof DeskRefused ? UNVERIFIED_TEXT : "The Desk could not be reached. Look at the list below before you try again."); }
    setBusy(false); setTick((n) => n + 1);
  }
  const propose = () => { if (!body) { setMsg("Choose the country, register and number above, and a company with Use this company or its ID."); return; } void call("/desk/v1/identifier/propose", body); };
  const decide = (m: PendingIdent, confirm: boolean) => { const b = buildDecideIdent(m.id, confirm, confirm ? m.hash : null); if (b) void call("/desk/v1/identifier/decide", b); };
  const withdraw = (m: PendingIdent) => { void call("/desk/v1/identifier/withdraw", { proposal_id: m.id }); };
  const end = (h: Held) => { const b = buildEnd(h.id, why); if (b) void call("/desk/v1/identifier/end", b); };
  const live = (held ?? []).filter((h) => h.validTo === null);
  return (
    <>
      <section className="dbx-box" aria-labelledby="dbx-id-h"><h3 id="dbx-id-h">Record the registry number for a company</h3>
        <p style={{ margin: 0 }}><small>{body ? <>Ready: number <b>{number.trim()}</b> in <b>{register || "the chosen register"}</b> for the company ID below.</> : "Choose the country, register and number in the finder above, then choose the company (Use this company, or type its ID in the box further down)."}</small></p>
        <p style={{ margin: "8px 0 0" }}><small>A different person with the right to assign cases has to confirm it. It runs out after 24 hours. The number is never written to the audit trail.</small></p>
        <div style={{ marginTop: 12 }}><button type="button" className="dbx-btn" disabled={busy || !body} onClick={propose}>Send number for confirmation</button></div>
        {msg && <p role="status">{msg}</p>}
      </section>
      {tenantOk(tenantId) && <section className="dbx-box"><h3>Numbers on record for this company</h3>
        {held === null && <small>Loading…</small>}
        {held && live.length === 0 && <small>No number is on record.</small>}
        {live.length > 0 && <>
          <label className="dbx-f" style={{ display: "grid", gap: 6, marginBottom: 10, fontSize: 13 }}>Reason to end <select value={why} onChange={(e) => setWhy(e.target.value)}>{END_REASONS.map(([k, w]) => <option key={k} value={k}>{w}</option>)}</select></label>
          <ul className="dbx-list">{live.map((h) => <li key={h.id} className="dbx-row"><span><b>{h.number}</b> · {h.register} ({h.country})<br /><small>On record since {h.validFrom.slice(0, 10)}</small></span>
            <span className="dbx-act"><button type="button" className="dbx-btn" disabled={busy} onClick={() => end(h)}>Propose to end</button></span></li>)}</ul></>}
      </section>}
      <section className="dbx-box"><h3>Registry numbers waiting for confirmation</h3>
        {bad && <p role="status"><b>{UNAVAILABLE_TEXT}</b> The open proposals could not be verified, so none are shown.</p>}
        {!bad && items === null && <small>Loading…</small>}
        {items && items.length === 0 && <small>Nothing is waiting.</small>}
        {items && items.length > 0 && <ul className="dbx-list">{items.map((m) => {
          const l = left(m.secondsLeft);
          return (<li key={m.id} className="dbx-row"><span>{askWords(m)}<br /><small>Company <code>{m.tenantId}</code></small><br /><small>Proposed by a {m.proposerRole} · {leftWords(l)}</small></span>
            <span className="dbx-act">{m.mine
              ? <button type="button" className="dbx-btn" disabled={busy || l === 0} onClick={() => withdraw(m)}>Take back</button>
              : <><button type="button" className="dbx-btn" disabled={busy || l === 0} onClick={() => decide(m, true)}>Confirm</button><button type="button" className="dbx-btn" disabled={busy || l === 0} onClick={() => decide(m, false)}>Decline</button></>}</span></li>);
        })}</ul>}
      </section>
    </>
  );
}
