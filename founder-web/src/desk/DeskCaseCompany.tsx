import { useEffect, useState } from "react";
import { deskCall } from "./desk_kernel";
import { UNAVAILABLE_TEXT } from "./desk_lookup_pure";
import { buildCaseCompany, cardWords, parseCaseCompany, type CaseCompany } from "./desk_case_company_pure";

/** ADMIN DESK B13 T3d (BL-46, 29 Nov 2026): the CASE CARD company state. Read-only: it says whether the case's company is confirmed, waiting for a second person, or not confirmed (with the reason in plain words and what unlocks it).
 *  Put it on any screen that has a case reference (the Folder 3 case card and list will place the same component). One signed read per reference, asked again when the reference changes; every answer is kernel-verified (Rule 52);
 *  one that cannot be trusted shows "Data unavailable". The mark carries a word, not only a colour. Same code on 390 / 820 / 1200+. */
const MARK = { ok: "Confirmed", wait: "Waiting", warn: "Not confirmed" } as const;
export function DeskCaseCompany({ caseRef }: { caseRef: string }) {
  const [card, setCard] = useState<CaseCompany | null>(null), [state, setState] = useState<"idle" | "loading" | "none" | "bad">("idle");
  useEffect(() => {
    setCard(null);
    const b = buildCaseCompany([caseRef]); if (!b) { setState("idle"); return; }
    let live = true; setState("loading");
    const t = setTimeout(() => {
      deskCall("POST", "/desk/v1/case/company", b).then((r) => {
        if (!live) return;
        if (r.status === 404) { setState("none"); return; }
        const p = r.status === 200 ? parseCaseCompany(r.json) : null;
        if (p && p.length === 1) { setCard(p[0]); setState("idle"); } else setState("bad");
      }).catch(() => { if (live) setState("bad"); });
    }, 400);
    return () => { live = false; clearTimeout(t); };
  }, [caseRef]);
  if (state === "idle" && !card) return null;
  const w = card ? cardWords(card) : null;
  return (
    <div role="status" aria-live="polite" style={{ marginTop: 10, padding: "10px 12px", border: "1px solid var(--line, rgba(255,255,255,.18))", borderRadius: 12, overflowWrap: "anywhere", minWidth: 0 }}>
      {state === "loading" && <small>Checking the company of this case…</small>}
      {state === "none" && <small>No case has that reference.</small>}
      {state === "bad" && <small><b>{UNAVAILABLE_TEXT}</b> The company of this case could not be verified.</small>}
      {w && <><b>{MARK[w.tone]}</b> · {w.head}<br /><small>{w.detail}</small></>}
    </div>
  );
}
