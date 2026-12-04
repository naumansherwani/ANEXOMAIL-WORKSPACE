// BL-29CC1-F4 (SIDE: FOUNDER): the "Command Center" page = Anexomail Command Center OS inside the Founder OS. ADDITIVE: this file + command_center.css + command_center_pure.ts + one sidebar entry and one mount line in App.tsx.
// The old Bridge, the orb and every other screen are NOT touched (UI law). Cinematic look kept: aurora from the shell, glass cards (dx-card), gradient greeting (.greet/.hello), one-hue ring.
// RULE 52: every answer goes through the Rust WASM kernel over HTTP/3 (api.post -> kernelRpc -> verifyBody): a body whose signature the kernel cannot prove is NEVER parsed, so the page shows "Data unavailable" and no number.
// The Command Center's own two signatures (Ed25519 AND ML-DSA-65) were already checked by the founder server before it signed this answer to the kernel (bridge_reader.rs). No WebSocket, no new fetch.
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { post } from "./api";
import { receiptVerify } from "./kernel";
import * as P from "./command_center_pure";
import { GlassSelect } from "./GlassSelect";
import { SendA } from "./SendA";
import "./command_center.css";

type Asked<T> = { ok: true; data: T } | { ok: false };
async function ask<T>(path: string, body: unknown = {}): Promise<Asked<T>> {
  try { const r = await post(path, body); return r.status === 200 && r.body ? { ok: true, data: r.body as T } : { ok: false }; } catch { return { ok: false }; }
}
const TONE_VAR: Record<P.Tone, string> = { ok: "#5eead4", warn: "#fbbf24", bad: "#f87171", wait: "#8fb4ff" };

function Ring({ c }: { c: P.Conn }) {   // his pick 4 Dec 2026: glass orb always; Off = zero arc, link open = the aurora ring (navy, blue, violet of the page lights) turning round it; no white
  return (
    <div className={"cc-ring cc-orb-" + c.tone} role="img" aria-label={`${c.text}. ${c.sub}`}>
      {c.tone === "ok" && <i className="cc-aurora" aria-hidden="true" />}
      <span className="cc-orb"><b className="cc-ring-t">{c.text.length > 14 ? c.text.slice(0, 13) + "…" : c.text}</b></span>
    </div>
  );
}

export function CommandCenterView() {
  const [wire, setWire] = useState<P.Wire>(undefined), [glance, setGlance] = useState<P.Glance>(undefined), [items, setItems] = useState<P.Item[] | null>(null);
  const [bad, setBad] = useState({ glance: false, list: false });
  const [now, setNow] = useState(() => Math.floor(Date.now() / 1000));
  const [form, setForm] = useState<P.Form>(() => ({ requestId: P.newRequestId(), company: "", reason: "", priority: "normal", note: "" }));
  const [busy, setBusy] = useState(false), [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null), [shown, setShown] = useState(false);
  const alive = useRef(true);
  // note box light (his word 4 Dec 2026): the light goes round the box while nobody types; the first typed letter stops it, about a second after the last letter it starts again
  const [typing, setTyping] = useState(false); const typeTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const noteTyped = () => { setTyping(true); if (typeTimer.current) clearTimeout(typeTimer.current); typeTimer.current = setTimeout(() => { if (alive.current) setTyping(false); }, P.NOTE_LIGHT_REST_MS); };
  useEffect(() => () => { if (typeTimer.current) clearTimeout(typeTimer.current); }, []);
  useEffect(() => { alive.current = true; return () => { alive.current = false; }; }, []);

  const load = useCallback(async () => {
    const [w, g, l] = await Promise.all([ask<P.Wire>("/founder/v1/command-center/wire"), ask<P.Glance>("/founder/v1/command-center/glance"), ask<{ why?: string; items?: P.Item[] }>("/founder/v1/command-center/escalations")]);
    if (!alive.current) return;
    setWire(w.ok ? w.data : null); setGlance(g.ok ? g.data : null);
    setBad({ glance: !g.ok, list: !l.ok || (l.ok && l.data?.why !== "ok") });
    if (l.ok && l.data?.why === "ok" && Array.isArray(l.data.items)) setItems(l.data.items);
    setNow(Math.floor(Date.now() / 1000));
  }, []);
  useEffect(() => { void load(); const id = setInterval(() => { if (document.visibilityState === "visible") void load(); }, 20000); return () => clearInterval(id); }, [load]);

  const conn = useMemo(() => P.connection(wire, glance), [wire, glance]);
  const [toast, setToast] = useState<string | null>(null), [toastOn, setToastOn] = useState(true), prevOn = useRef<boolean | null>(null), toastTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  useEffect(() => {
    const r = P.connToast(prevOn.current, conn);
    prevOn.current = r.on;
    if (r.text) { setToastOn(r.on === true); setToast(r.text); if (toastTimer.current) clearTimeout(toastTimer.current); toastTimer.current = setTimeout(() => setToast(null), P.TOAST_MS); }
  }, [conn]);
  useEffect(() => () => { if (toastTimer.current) clearTimeout(toastTimer.current); }, []);
  const tiles = useMemo(() => P.tiles(glance), [glance]);
  const probs = useMemo(() => P.problems(form), [form]);
  const edit = (patch: Partial<P.Form>) => { setForm((f) => ({ ...f, ...patch, requestId: P.newRequestId() })); setMsg(null); };   // a changed form is a new request; the same form pressed twice keeps its id and is never sent twice
  const err = (f: P.Problem["field"]) => (shown ? probs.find((x) => x.field === f)?.text : undefined);

  async function send(e: React.FormEvent) {
    e.preventDefault(); setShown(true);
    if (busy || !P.canSend(form)) return;
    setBusy(true); setMsg(null);
    try {
      const r = await post("/founder/v1/command-center/escalate", P.sendBody(form));
      const out = P.sendResult(r.status, r.body); setMsg(out);
      if (out.ok) { setForm({ requestId: P.newRequestId(), company: form.company, reason: "", priority: "normal", note: "" }); setShown(false); void load(); }
    } catch { setMsg({ ok: false, text: "Could not queue it right now. Nothing was sent. Try again in a moment." }); }
    finally { if (alive.current) setBusy(false); }
  }
  const [rc, setRc] = useState<{ id: string; ok: boolean; text: string } | null>(null), [rcBusy, setRcBusy] = useState<string | null>(null);
  async function getReceipt(requestId: string) {   // F4-OPEN-2: ask the door, show plain words, save the file; nothing is made up when it fails
    if (rcBusy) return; setRcBusy(requestId); setRc(null);
    try {
      const r = await post("/founder/v1/command-center/receipt", P.receiptBody(requestId)); const out = P.receiptResult(r.status, r.body);
      if (out.ok) { const v = out.keys ? await receiptVerify({ file: out.json, ed_pk: out.keys.ed_pk, pq_pk: out.keys.pq_pk }) : null; const g = P.receiptKernelGate(out, v); if (!g.save) { if (alive.current) setRc({ id: requestId, ok: false, text: g.text }); return; } out.text = g.text; const url = URL.createObjectURL(new Blob([out.json], { type: "application/json" })); const a = document.createElement("a"); a.href = url; a.download = out.fileName; document.body.appendChild(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(url), 4000); }
      if (alive.current) setRc({ id: requestId, ok: out.ok, text: out.text });
    } catch { if (alive.current) setRc({ id: requestId, ok: false, text: "Receipt not available right now. Nothing was made up." }); }
    finally { if (alive.current) setRcBusy(null); }
  }
  const ka = P.keyNote(wire?.key_level);
  const pl = P.placesLine(wire?.places);
  const act = items ? P.activity(items) : [];

  return (
    <div className="cc">
      {toast && <div className={"cc-toast" + (toastOn ? "" : " off")} role="status"><b aria-hidden="true">{toastOn ? "\u2713" : "!"}</b><span>{toast}</span><button type="button" aria-label="Close" onClick={() => setToast(null)}>{"\u00d7"}</button></div>}
      <p className="bsub cc-lead">Anexomail Command Center OS. Only money matters reach you. Your team fixes the rest.</p>

      <section className="dx-card cc-hero" aria-label="Connection status">
        <Ring c={conn} />
        <div className="cc-hero-t">
          <div className="cc-top">
            <span className={"cc-sw" + (conn.tone === "ok" ? " on" : "")} role="img" aria-label={conn.tone === "ok" ? "Connection is on" : "Connection is off"} title="Shows the state of the connection. It is opened and closed in the Hub by the administrator."><span>{conn.tone === "ok" ? "On" : "Off"}</span><i /></span>
          </div>
          <p role="status" aria-live="polite">{conn.sub}</p>
          <span className="cc-eyebrow">Command Center connection</span>
          {ka && <p className="cc-warn">{ka}</p>}
          <div className="cc-chips">
            {conn.tone === "ok" && <><span className="cc-chip">Classic signature checked by your server</span><span className="cc-chip cc-chip-v">Quantum-safe signature checked by your server</span></>}
            {pl && <span className={pl.tone === "ok" ? "cc-chip" : "cc-chip cc-chip-w"} title={pl.sub} data-places={pl.chip}>{pl.chip}</span>}
            {wire?.why === "ok" && (wire.escalations_waiting ?? 0) > 0 && <span className="cc-chip cc-chip-w">{wire.escalations_waiting} waiting to be sent</span>}
          </div>
          <button type="button" className="dx-pill cc-btn" onClick={() => void load()}>Refresh</button>
        </div>
      </section>

      <div className="cc-tiles" aria-label="The Command Center at a glance">
        {tiles.map((t) => <div className="dx-card cc-tile" key={t.label}><span>{t.label}</span><b style={{ color: TONE_VAR[t.tone] }}>{t.value}</b><small>{t.sub}</small></div>)}
        {!tiles.length && <div className="dx-card cc-tile cc-wide" role="status">{bad.glance ? P.unavailableText : glance === undefined ? "Asking the Command Center…" : "Numbers appear here when the connection is open. Counts only, never names or mail."}</div>}
      </div>

      <div className="cc-cols">
        <section className="dx-card cc-card" aria-labelledby="cc-h-send">
          <h2 id="cc-h-send">Send a money matter</h2>
          <p className="cc-sub">Only these reasons can be chosen. Your team handles everything else.</p>
          <form onSubmit={send} noValidate>
            <label className="cc-f">Company ID
              <input value={form.company} onChange={(e) => edit({ company: e.target.value })} autoComplete="off" spellCheck={false} maxLength={64} aria-invalid={!!err("company")} aria-describedby="cc-e-company" placeholder="anexomail" />
              <em id="cc-e-company" role="alert">{err("company")}</em>
            </label>
            <div className="cc-two">
              <div className="cc-f"><span id="cc-l-reason">Reason</span>
                <GlassSelect value={form.reason} options={P.FORM_REASONS.map((r) => ({ word: r.word, label: r.label }))} onChange={(w) => edit({ reason: w })} placeholder="Choose a reason" invalid={!!err("reason")} describedBy="cc-l-reason cc-e-reason" />
                <em id="cc-e-reason" role="alert">{err("reason")}</em>
              </div>
              <div className="cc-f"><span id="cc-l-priority">Priority</span>
                <GlassSelect value={form.priority} options={P.PRIORITIES} onChange={(w) => edit({ priority: w })} placeholder="Choose a priority" describedBy="cc-l-priority" tones />
              </div>
            </div>
            <label className="cc-f">Short note, up to {P.NOTE_MAX} characters
              <span className={"cc-note" + (typing ? " typing" : "")}><textarea value={form.note} onChange={(e) => { edit({ note: e.target.value }); noteTyped(); }} maxLength={P.NOTE_MAX + 40} rows={5} aria-invalid={!!err("note")} aria-describedby="cc-e-note" /><i className="cc-note-ring" aria-hidden="true"><i /></i></span>
              <span className="cc-count" aria-live="off">{form.note.length} / {P.NOTE_MAX}</span>
              <em id="cc-e-note" role="alert">{err("note")}</em>
            </label>
            <div className="cc-actions">
              <button type="submit" className="cc-go sa-hover" data-gsel-stop="" disabled={busy}><SendA busy={busy} />{busy ? "Sending…" : "Send to Command Center"}</button>
              <span className="cc-sub">Pressing twice never sends twice.</span>
            </div>
            {msg && <p className={msg.ok ? "cc-ok" : "cc-no"} role="status">{msg.text}</p>}
          </form>
        </section>

        <section className="dx-card cc-card" aria-labelledby="cc-h-how">
          <h2 id="cc-h-how">How every number reaches you</h2>
          <ol className="cc-steps">
            <li><b>Your browser asks over HTTP/3 only.</b> The newest, encrypted connection. No older kind is allowed.</li>
            <li><b>Your server asks the Command Center.</b> Signed twice, with a fresh time and a one-time number.</li>
            <li><b>The Command Center answers signed twice.</b> Your server checks both signatures before it passes anything on.</li>
            <li><b>Your browser checks the answer again.</b> If it cannot be proven, you see "Data unavailable". Nothing is guessed.</li>
          </ol>
        </section>
      </div>

      <section className="dx-card cc-card" aria-labelledby="cc-h-list">
        <h2 id="cc-h-list">Sent matters</h2>
        <p className="cc-sub">Each one shows its case number and when an answer is due. The note is never shown again.</p>
        {items === null ? <p className="cc-empty" role="status">{bad.list ? P.unavailableText : "Loading…"}</p> : items.length === 0 ? <p className="cc-empty">Nothing sent yet. When you send a matter it appears here.</p> : (
          <ul className="cc-list">
            {items.map((it) => { const s = P.statusOf(it); return (
              <li key={it.id} className="cc-row">
                <span className="cc-r-a"><b>{P.reasonLabel(it.reason)}</b><small>{it.company} · {P.priorityLabel(it.priority)}</small></span>
                <span className="cc-r-b"><i className={`cc-dot ${s.tone}`} aria-hidden="true" />{s.text}</span>
                <span className="cc-r-c">{P.caseText(it.case_no)}</span>
                <span className="cc-r-d">{it.state === "sent" ? P.dueText(it.due_at, now) : ""}</span>
                {P.receiptAvailable(it) && <span className="cc-r-e"><button type="button" className="dx-pill cc-btn cc-rcpt" disabled={rcBusy !== null} onClick={() => void getReceipt(it.request_id)} aria-label={`Get the receipt for ${P.caseText(it.case_no)}`}>{rcBusy === it.request_id ? "Making receipt…" : "Receipt"}</button>{rc?.id === it.request_id && <small className={rc.ok ? "cc-ok" : "cc-no"} role="status">{rc.text}</small>}</span>}
              </li>); })}
          </ul>
        )}
      </section>

      <section className="dx-card cc-card" aria-labelledby="cc-h-act">
        <h2 id="cc-h-act">Activity</h2>
        {act.length === 0 ? <p className="cc-empty">No activity yet.</p> : (
          <ul className="cc-list">{act.map((a) => <li key={a.key} className="cc-act"><i className={`cc-dot ${a.tone}`} aria-hidden="true" /><span><b>{a.text}</b><small>{a.sub}</small></span></li>)}</ul>
        )}
      </section>
    </div>
  );
}
