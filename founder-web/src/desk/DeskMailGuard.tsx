import { useEffect, useState } from "react";
import { deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { REASON_WORDS, VERDICT_WORDS, buildGuardRead, parseGuard, summaryLine, worstFirst, type GuardItem } from "./desk_mailguard_pure";

/** ADMIN DESK B11 (BL-49, 29 Nov 2026): the SPOOF AND LINK GUARD card of a case. Read-only: the database decided the verdict, this card only shows it with the reasons in plain words. Worst message first; the mark carries a WORD, not only a colour.
 *  Put it on any screen that has a case reference (the Folder 3 case card places the same component). One signed read per reference, every answer kernel-verified; an answer that cannot be trusted shows "Data unavailable". Same code on 390 / 820 / 1200+. */
const MARK = { ok: "Genuine", warn: "Care", bad: "Warning" } as const;
export function DeskMailGuard({ caseRef }: { caseRef: string }) {
  const [items, setItems] = useState<GuardItem[] | null>(null), [state, setState] = useState<"idle" | "loading" | "none" | "bad">("idle");
  useEffect(() => {
    setItems(null);
    const b = buildGuardRead(caseRef); if (!b) { setState("idle"); return; }
    let live = true; setState("loading");
    const t = setTimeout(() => {
      deskCall("POST", "/desk/v1/case/mailguard", b).then((r) => {
        if (!live) return;
        if (r.status === 404) { setState("none"); return; }
        const p = r.status === 200 ? parseGuard(r.json) : null;
        if (p) { setItems(worstFirst(p)); setState("idle"); } else setState("bad");
      }).catch(() => { if (live) setState("bad"); });
    }, 400);
    return () => { live = false; clearTimeout(t); };
  }, [caseRef]);
  if (state === "idle" && !items) return null;
  const worst = items?.[0];
  return (
    <div role="status" aria-live="polite" style={{ marginTop: 10, padding: "10px 12px", border: "1px solid var(--line, rgba(255,255,255,.18))", borderRadius: 12, overflowWrap: "anywhere", minWidth: 0 }}>
      {state === "loading" && <small>Checking the senders and links of this case…</small>}
      {state === "none" && <small>No message of this case has been checked yet.</small>}
      {state === "bad" && <small><b>{UNAVAILABLE_TEXT}</b> The sender and link check of this case could not be verified.</small>}
      {worst && <>
        <b>{MARK[VERDICT_WORDS[worst.verdict].tone]}</b> · {VERDICT_WORDS[worst.verdict].head}<br /><small>{VERDICT_WORDS[worst.verdict].detail}</small>
        {worst.reasons.length > 0 && <ul style={{ margin: "6px 0 0", paddingLeft: 18 }}>{worst.reasons.map((r) => <li key={r}><small>{REASON_WORDS[r]}</small></li>)}</ul>}
        <br /><small>{summaryLine(worst)}{items!.length > 1 ? ` · ${items!.length} messages checked, the worst is shown` : ""}</small>
      </>}
    </div>
  );
}
