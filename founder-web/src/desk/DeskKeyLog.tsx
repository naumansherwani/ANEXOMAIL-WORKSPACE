import { useEffect, useState } from "react";
import { deskKeyLog } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { addressOf, headline, newestFirst, NOT_YOURS, NOTE, REFUSED_FALLBACK, SIGNED_ONCE, SIGNED_TWICE, WHAT, WHY, type KeyLogView } from "./desk_keylog_pure";

/** ADMIN DESK company keys (BL-48 Key Transparency, part 4), inside the Security health card. Read-only. The Desk's own Rust WebAssembly kernel checks the signed key log HERE in the browser (signature, every entry, and that the log only grows);
 *  this card shows only what passed. Nothing passed = "Data unavailable" or a plain refusal sentence, never a count. Ice-blue marks, no red. 390 / 820 / 1200+: one column that wraps, 44 px rows. */
const CSS = `
.dkl{display:grid;gap:14px;margin-top:14px}.dkl-box{padding:14px 16px;border:1px solid var(--line);border-radius:14px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.dkl-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}.dkl small{color:var(--mute)}
.dkl-list{list-style:none;margin:10px 0 0;padding:0;display:grid;gap:8px}.dkl-r{padding:10px 14px;min-height:44px;border:1px solid var(--line);border-radius:12px;min-width:0;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:2px 12px;align-items:center}
.dkl-r[data-k=revoke]{opacity:.8}.dkl-bad{border-color:#8FB8FF;box-shadow:0 0 0 1px rgba(143,184,255,.55),0 0 18px rgba(143,184,255,.22)}`;
export function DeskKeyLog() {
  const [v, setV] = useState<KeyLogView | null>(null);
  useEffect(() => {
    let live = true;
    const go = () => deskKeyLog().then((x) => { if (live) setV(x); });
    void go(); const t = setInterval(() => void go(), 300000);
    return () => { live = false; clearInterval(t); };
  }, []);
  return (
    <div className="dkl"><style>{CSS}</style>
      {v === null && <section className="dkl-box"><small>Checking the company keys in this browser…</small></section>}
      {v?.state === "forbidden" && <section className="dkl-box"><p style={{ margin: 0 }}><b>{NOT_YOURS}</b></p></section>}
      {v?.state === "unavailable" && <section className="dkl-box"><p role="status" style={{ margin: 0 }}><b>{UNAVAILABLE_TEXT}</b> The company keys could not be verified, so none are shown.</p></section>}
      {v?.state === "refused" && <section className="dkl-box dkl-bad"><p role="alert" style={{ margin: 0 }}><b>{WHY[v.why] ?? REFUSED_FALLBACK}</b><br /><small>Nothing from the key log is shown. Tell the owner.</small></p></section>}
      {v?.state === "empty" && <section className="dkl-box"><h3>Company keys</h3><p style={{ margin: 0 }}>No company key has been published yet.</p></section>}
      {v?.state === "verified" && (
        <section className="dkl-box"><h3>Company keys</h3>
          <p role="status" style={{ margin: 0 }}><b>{headline(v)}</b><br /><small>{v.hybrid ? SIGNED_TWICE : SIGNED_ONCE}</small></p>
          <ul className="dkl-list">{newestFirst(v).map((l) => (
            <li key={l.no} className="dkl-r" data-k={l.kind}><span><b>{addressOf(l)}</b><br /><small>Key {l.fp}</small></span><span><small>{WHAT[l.kind]}</small></span></li>
          ))}</ul>
          <p style={{ margin: "10px 0 0" }}><small>{NOTE}</small></p>
        </section>
      )}
    </div>
  );
}
