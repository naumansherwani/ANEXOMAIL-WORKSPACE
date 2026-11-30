import "./founder_security.css";
import { useEffect, useState } from "react";
import { keyLog, UNAVAILABLE_TEXT } from "./keylog_api";
import { addressOf, headline, newestFirst, NOT_YOURS, NOTE, REFUSED_FALLBACK, SIGNED_ONCE, SIGNED_TWICE, WHAT, WHY, type KeyLogView } from "./keylog_pure";

/** FOUNDER company keys (BL-48 Key Transparency, part 4), inside the Security health card. Read-only. The founder's own Rust WebAssembly kernel checks the signed key log HERE in the browser (signature, every entry, and that the log only grows);
 *  this card shows only what passed. Nothing passed = "Data unavailable" or a plain refusal sentence, never a count. Ice-blue marks, no red. 390 / 820 / 1200+: one column that wraps, 44 px rows. */
export function FounderKeyLog() {
  const [v, setV] = useState<KeyLogView | null>(null);
  useEffect(() => {
    let live = true;
    const go = () => keyLog().then((x) => { if (live) setV(x); });
    void go(); const t = setInterval(() => void go(), 300000);
    return () => { live = false; clearInterval(t); };
  }, []);
  return (
    <div className="dkl">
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
