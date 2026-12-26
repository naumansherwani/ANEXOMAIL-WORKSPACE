import { useCallback, useEffect, useRef, useState } from "react";
import { deskKeyCopy, deskKeyCopyMailbox, deskKeyCopyPast, forgetKeyCopyHead, keyCopyFingerprints } from "./desk_kernel";
import { MAIL_WORD, MAILBOX, MAILBOX_EMPTY, MAILBOX_FOLDER, MAILBOX_NOTE, type Mailbox } from "./desk_keycopy_pure";
import { CAUGHT, CHECK_NOTE, grewLine, LOOKBACK_LIMIT, LOOKBACK_NOTE, MATCH, pkt, places, reasonLine, REFUSED, REFUSED_HELP, secondChannel, signalList, SIGNALS_NOTE, SIGNALS_NONE, SIGNALS_ALL, plain, tampered, tiles, TITLE, UNTRUSTED, WORD, type Card, type Past, type View } from "./desk_keycopy_pure";

/** RESOLUTION HUB, Security Vault: the ONE new box "Attachment key copy" (awam P7 K11.1 LV-13, 26 Dec 2026), the approved demo v2 as real code. The boxes above it are untouched.
 *  verifyAnswer = both signatures and both fingerprints are checked by the Rust WASM kernel before anything is drawn (B-12, B-18); secondChannel = the number and mark for the server look line (B-17); this browser keeps the last
 *  ledger head and demands the RFC 9162 growth proof (B-19). A refused or missing answer shows no number at all. No sample data: the sample states of the demo are not here. One code for 390 / 820 / 1200+. */
const CSS = `
.dkc{margin-top:14px}.dkc *{box-sizing:border-box}.dkc-box{padding:14px 16px;border:1px solid var(--line);border-radius:14px;min-width:0;overflow-wrap:anywhere}
.dkc-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;font-weight:600}
.dkc-in{margin-top:12px;padding:12px 14px;border:1px solid var(--line);border-radius:12px;background:rgba(255,255,255,.02)}
.dkc-in h4{margin:0 0 8px;font-size:11px;letter-spacing:.16em;text-transform:uppercase;color:var(--mute);font-weight:600}
.dkc-box .dkc-note{font-size:12.5px;color:var(--mute);margin:0 0 8px;line-height:1.55}
.dkc-state{font-size:20px;font-weight:600}.dkc-state[data-o=healthy]{color:#BFD6FF}.dkc-state[data-o=watch]{color:#f0c27a}.dkc-state[data-o=attention]{color:#ff6b7a}.dkc-state[data-o=not_ready]{color:var(--mute)}
.dkc-seg{display:flex;flex-wrap:wrap;gap:8px}
.dkc-btn{min-height:44px;padding:0 16px;border-radius:12px;border:1px solid var(--line);background:rgba(255,255,255,.04);color:inherit;font:inherit;font-size:13px;font-weight:600;cursor:pointer;max-width:100%}
.dkc-btn[aria-pressed=true]{border-color:#8FB8FF;background:rgba(143,184,255,.12);box-shadow:0 0 0 1px rgba(143,184,255,.55)}.dkc-btn[data-go]{border-color:#8FB8FF;background:rgba(143,184,255,.12)}
.dkc-btn:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px}.dkc-btn:disabled{opacity:.5;cursor:default}
.dkc-three{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px;margin-top:12px}
.dkc-place{border:1px solid var(--line);border-radius:12px;padding:12px;min-width:0;background:rgba(255,255,255,.02)}
.dkc-place .n{font-size:11px;color:var(--mute);letter-spacing:.14em;text-transform:uppercase}.dkc-place .v{font-weight:600;margin-top:4px}.dkc-place .w{font-size:12.5px;color:var(--mute);margin-top:6px}
.dkc-dot{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:7px;background:#8A93A6}.dkc-dot[data-t=ok]{background:#6FA6F2;box-shadow:0 0 0 3px rgba(111,166,242,.25)}.dkc-dot[data-t=bad]{background:#ff6b7a}
.dkc-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-top:12px}
.dkc-k{border:1px solid var(--line);border-radius:12px;padding:10px 12px;min-width:0;background:rgba(255,255,255,.02)}.dkc-k .n{font-size:11px;letter-spacing:.08em;color:var(--mute)}.dkc-k .v{font-size:16px;font-weight:600;font-variant-numeric:tabular-nums}
.dkc-bar{height:6px;border-radius:6px;background:var(--line);margin-top:6px;overflow:hidden}.dkc-bar i{display:block;height:100%;background:linear-gradient(90deg,#4a76c4,#8FB8FF)}
.dkc-sig{list-style:none;margin:0;padding:0;display:grid;gap:8px}.dkc-sig li{border:1px solid var(--line);border-radius:12px;padding:4px 12px;min-width:0}
.dkc-sig li[data-on=true]{border-color:rgba(240,194,122,.7)}.dkc-sig li[data-l=critical][data-on=true]{border-color:rgba(255,92,92,.7)}
.dkc-lv{font-size:10.5px;letter-spacing:.08em;text-transform:uppercase;padding:1px 8px;border-radius:999px;margin-right:8px;background:rgba(111,166,242,.2)}
.dkc-lv[data-l=critical]{background:rgba(255,92,92,.18);color:#ffb3ba}.dkc-lv[data-l=high]{background:rgba(240,180,80,.16);color:#f0c27a}.dkc-lv[data-l=info]{color:#BFD6FF}
.dkc-box summary{cursor:pointer;min-height:44px;display:flex;align-items:center;flex-wrap:wrap}.dkc-box summary:focus-visible{outline:2px solid #BFD6FF;outline-offset:2px;border-radius:8px}
.dkc-mono{font-family:ui-monospace,Menlo,monospace;font-size:12px;word-break:break-all;color:#D5E1F7}
.dkc-res{margin-top:8px;padding:10px 12px;border-radius:12px;border:1px solid var(--line)}.dkc-res[data-t=ok]{border-color:#8FB8FF;box-shadow:0 0 18px rgba(143,184,255,.18)}.dkc-res[data-t=bad]{border-color:rgba(255,92,92,.7)}
.dkc-chart{display:flex;gap:3px;align-items:flex-end;height:60px;margin-top:6px;border-bottom:1px solid rgba(169,186,214,.28)}.dkc-chart i{flex:1;background:rgba(111,166,242,.12);border-top:2px solid #6FA6F2}.dkc-chart i[data-zero]{background:none;border:0;height:0}
.dkc-box input[type=range]{width:100%;min-height:44px;accent-color:#8FB8FF}
.dkc-lim{margin:0;padding-left:18px}.dkc-lim li{margin:6px 0}
.dkc-tw{overflow-x:auto}.dkc-tw table{border-collapse:collapse;width:100%;min-width:680px;font-size:13px}.dkc-tw th,.dkc-tw td{border-bottom:1px solid var(--line);text-align:left;padding:9px 8px;vertical-align:top}
.dkc-tw th{color:var(--mute);font-weight:600;font-size:11px;letter-spacing:.1em;text-transform:uppercase}.dkc-tw td:first-child{white-space:nowrap}.dkc-tw a{color:#BFD6FF}
.dkc-st{white-space:nowrap;font-size:11px;padding:2px 9px;border-radius:999px}.dkc-st[data-s=live]{background:rgba(111,166,242,.22);color:#E8EEF9}.dkc-st[data-s=engine]{background:rgba(240,180,80,.16);color:#f0c27a}.dkc-st[data-s=card]{background:rgba(167,139,250,.2);color:#d6caff}.dkc-st[data-s=broken]{background:rgba(255,92,92,.18);color:#ffb3ba}
.dkc-mail{list-style:none;margin:0;padding:0;display:grid;gap:8px}.dkc-mail li{border:1px solid var(--line);border-radius:12px;padding:10px 12px;min-width:0;display:grid;gap:4px}
.dkc-mail .t{display:flex;flex-wrap:wrap;gap:6px 10px;align-items:center;font-weight:600}.dkc-mail .s{font-size:12.5px;color:var(--mute)}
.dkc-mail li[data-s=failed]{border-color:rgba(255,92,92,.7)}.dkc-mail li[data-s=queued]{border-color:rgba(240,194,122,.6)}
@media (max-width:980px){.dkc-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}@media (max-width:620px){.dkc-three{grid-template-columns:1fr}}`;
const EVERY_MS = 60_000;
/** The kernel verified this answer (both signatures, both fingerprints, the growth proof) or the card draws nothing of it. */
const verifyAnswer = deskKeyCopy;

function LookBack({ now }: { now: Card }) {
  const [d, setD] = useState(0), [p, setP] = useState<View<Past> | "loading" | null>(null); const last = useRef(0);
  useEffect(() => {
    const mine = ++last.current; if (d === 0) { setP(null); return; }
    setP("loading"); const t = setTimeout(() => void deskKeyCopyPast(d).then((v) => { if (mine === last.current) setP(v); }), 350);
    return () => clearTimeout(t);
  }, [d]);
  const past = p && p !== "loading" && p.state === "verified" ? p.v : null;
  return (
    <div className="dkc-in"><h4>Look back</h4><p className="dkc-note">{LOOKBACK_NOTE}</p>
      <input type="range" min={0} max={30} value={d} aria-label="Days back" aria-valuetext={d === 0 ? "Now" : `${d} days ago`} onChange={(e) => setD(Number(e.target.value))} />
      <div aria-live="polite">
        <p style={{ margin: "6px 0 0" }}><b>{d === 0 ? "Now" : `${d} ${d === 1 ? "day" : "days"} ago`}</b> <small>({pkt(d === 0 ? Date.parse(now.asOf) : past ? Date.parse(past.asOf) : now.answeredAt * 1000 - d * 864e5)})</small>: {d === 0 ? `${WORD[now.outcome]}.` : p === "loading" || p === null ? "Looking…" : past ? `${WORD[past.outcome]}. ${past.size === 0 ? "The key copy record had no line yet." : `The ledger had ${past.size} lines (mark ${past.mark}).`}` : "Data unavailable."}</p>
        <p className="dkc-note" style={{ margin: "2px 0 0" }}>{LOOKBACK_LIMIT}</p>
      </div>
    </div>
  );
}

function CheckIt({ c }: { c: Card }) {
  const [tamper, setTamper] = useState(false), [res, setRes] = useState<{ ok: boolean; a: string; b: string } | null>(null), [chan, setChan] = useState(false);
  useEffect(() => setRes(null), [c.sha256, tamper]);
  const run = async () => { const f = await keyCopyFingerprints(tamper ? tampered(c.text) : c.text); setRes({ ok: f.sha256 === c.sha256 && f.sha512 === c.sha512, a: f.sha256, b: f.sha512 }); };
  const second = secondChannel(c.checkpoint);
  return (
    <div className="dkc-in"><h4>Check it yourself</h4><p className="dkc-note">{CHECK_NOTE}</p>
      <div className="dkc-seg"><button type="button" className="dkc-btn" data-go="" onClick={() => void run()}>Check both fingerprints</button><button type="button" className="dkc-btn" aria-pressed={tamper} onClick={() => setTamper(!tamper)}>Change one letter</button><button type="button" className="dkc-btn" data-go="" aria-expanded={chan} onClick={() => setChan(!chan)}>Compare on a second channel</button></div>
      <div aria-live="polite">
        {res && <div role="status" className="dkc-res" data-t={res.ok ? "ok" : "bad"}><b>{res.ok ? MATCH : CAUGHT}</b><div className="dkc-mono">Fingerprint 1 sent {c.sha256.slice(0, 24)}… worked out {res.a.slice(0, 24)}…</div><div className="dkc-mono">Fingerprint 2 sent {c.sha512.slice(0, 24)}… worked out {res.b.slice(0, 24)}…</div></div>}
        {chan && <div role="status" className="dkc-res" data-t="ok"><b>{second.head}</b> {second.how}<p className="dkc-note" style={{ margin: "6px 0 0" }}>{second.wrong}</p></div>}
      </div>
      <p className="dkc-note" style={{ margin: "8px 0 0" }}>{grewLine(c)}</p>
    </div>
  );
}

/** seed: only for the screen test, which draws the card from a real sealed answer at a real time; the live page never passes it. */
/** The security@anexomail.com folder: only the key copy notices, each drawn only after the kernel verified the folder. */
export function KeyCopyMailbox({ seed }: { seed?: View<Mailbox> } = {}) {
  const [m, setM] = useState<View<Mailbox> | null>(seed ?? null);
  useEffect(() => { if (seed) return; let on = true; const go = () => void deskKeyCopyMailbox().then((r) => { if (on) setM(r); }); go();
    const t = setInterval(() => { if (document.visibilityState === "visible") go(); }, EVERY_MS); return () => { on = false; clearInterval(t); }; }, [seed]);
  if (m?.state === "locked") return null;
  const b = m?.state === "verified" ? m.v : null;
  return (
    <section className="dkl-box dkc-box" aria-label={MAILBOX} style={{ marginTop: 14 }}><h3>{MAILBOX}</h3>
      <div className="dkc-in"><h4>{MAILBOX_FOLDER}{b ? ` (${b.count})` : ""}</h4><p className="dkc-note">{MAILBOX_NOTE}</p>
        {m === null && <small>Checking the folder in this browser…</small>}
        {(m?.state === "unavailable" || m?.state === "refused") && <p role="status" style={{ margin: 0 }}><b>Data unavailable.</b> {UNTRUSTED}</p>}
        {b && (b.mails.length === 0 ? <p style={{ margin: 0 }}>{MAILBOX_EMPTY}</p> :
          <ul className="dkc-mail">{b.mails.map((x) => <li key={x.id} data-s={x.state}>
            <div className="t"><span className="dkc-lv" data-l={x.level}>{x.level}</span>Notice {x.notice}<span className="s">{MAIL_WORD[x.state]}</span></div>
            <div className="s">Record line {x.record}, mark {x.mark}. Countersigned by {x.witnessed} of 2 witnesses.</div>
            <div className="s">Written {pkt(Date.parse(x.queuedAt))}{x.sentAt ? `, sent ${pkt(Date.parse(x.sentAt))}` : ""}.</div>
          </li>)}</ul>)}
      </div>
    </section>
  );
}

export function DeskKeyCopy({ seed }: { seed?: View<Card> } = {}) {
  const [v, setV] = useState<View<Card> | null>(seed ?? null); const alive = useRef(true);
  const load = useCallback(async () => { const r = await verifyAnswer(); if (alive.current) setV(r); }, []);
  useEffect(() => {
    alive.current = true; void load();
    const t = setInterval(() => { if (document.visibilityState === "visible") void load(); }, EVERY_MS);
    return () => { alive.current = false; clearInterval(t); };
  }, [load]);
  if (v?.state === "locked") return null;   // the vault closed: the lock above says so, nothing of this card stays on the screen
  const c = v?.state === "verified" ? v.v : null; const peak = c ? Math.max(1, ...c.days.map((d) => d.opened)) : 1; const total = c ? c.days.reduce((a, d) => a + d.opened, 0) : 0;
  return (
    <div className="dkc"><style>{CSS}</style>
      <section className="dkl-box dkc-box" aria-label={TITLE}><h3>{TITLE}</h3>
        {v === null && <small>Checking the key copy in this browser…</small>}
        {v?.state === "unavailable" && <p role="status" style={{ margin: 0 }}><b>Data unavailable.</b> {UNTRUSTED}</p>}
        {v?.state === "refused" && <div role="alert"><p style={{ margin: 0 }}><b>{REFUSED[v.why] ?? "Data unavailable."}</b> {REFUSED[v.why] ? "" : UNTRUSTED}</p>
          {(v.why === "record_shrank" || v.why === "record_rewritten") && <><p className="dkc-note" style={{ margin: "8px 0" }}>{REFUSED_HELP}</p><button type="button" className="dkc-btn" onClick={() => { forgetKeyCopyHead(); setV(null); void load(); }}>Start again from the ledger of now</button></>}</div>}
        {c && <>
          <div className="dkc-state" data-o={c.outcome}>{WORD[c.outcome]}</div><p className="dkc-note" style={{ margin: "2px 0 0" }}>{plain(reasonLine(c))} Updated {pkt(c.answeredAt * 1000)}.</p>
          <div className="dkc-three">{places(c).map((p) => <div key={p.name} className="dkc-place"><div className="n">{p.name}</div><div className="v"><span className="dkc-dot" data-t={p.tone} aria-hidden="true" />{p.state}</div><div className="w">{p.what}. {p.why}</div></div>)}</div>
          <div className="dkc-grid">{tiles(c).map((t) => <div key={t.name} className="dkc-k"><div className="n">{t.name}</div><div className="v">{t.value}</div>{t.bar !== undefined && <div className="dkc-bar" aria-hidden="true"><i style={{ width: `${t.bar * 100}%` }} /></div>}</div>)}</div>
          <div className="dkc-in"><h4>Signals</h4><p className="dkc-note">{SIGNALS_NOTE}</p>
            {signalList(c.open).some((s) => s.on) ? <ul className="dkc-sig">{signalList(c.open).filter((s) => s.on).map((s) => <li key={`${s.key}-${s.on}`} data-on={s.on} data-l={s.level}><details open={s.on}><summary><span className="dkc-lv" data-l={s.level}>{s.level}</span>{plain(s.label)}{s.on ? " (on now)" : ""}</summary><p className="dkc-note">{s.source === "derived" ? "Worked out by the Hub." : "Opened by the key copy."} What to do: {plain(s.runbook)}</p></details></li>)}</ul> : <p style={{ margin: "4px 0 8px" }}><b>{SIGNALS_NONE}</b></p>}
            <details><summary>{SIGNALS_ALL} ({signalList(c.open).length})</summary><ul className="dkc-sig">{signalList(c.open).filter((s) => !s.on).map((s) => <li key={`${s.key}-${s.on}`} data-on={s.on} data-l={s.level}><details open={s.on}><summary><span className="dkc-lv" data-l={s.level}>{s.level}</span>{plain(s.label)}{s.on ? " (on now)" : ""}</summary><p className="dkc-note">{s.source === "derived" ? "Worked out by the Hub." : "Opened by the key copy."} What to do: {plain(s.runbook)}</p></details></li>)}</ul></details></div>
          <div className="dkc-in"><h4>Alerts, last 30 days</h4><div className="dkc-chart" role="img" aria-label={`Alerts per day over the last 30 days, ${total} in all`}>{c.days.map((d) => d.opened > 0 ? <i key={d.day} title={`${d.day}: ${d.opened}`} style={{ height: `${Math.max(4, Math.round((d.opened / peak) * 56))}px` }} /> : <i key={d.day} data-zero="" title={`${d.day}: no alert`} />)}</div><p className="dkc-note" style={{ margin: "6px 0 0" }}>{total} {total === 1 ? "alert" : "alerts"} in 30 days, {c.alertsOpen} open now.</p></div>
          <LookBack now={c} /><CheckIt c={c} />
        </>}
      </section>
      {c && <KeyCopyMailbox />}
    </div>
  );
}
