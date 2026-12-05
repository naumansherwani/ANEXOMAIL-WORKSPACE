import { useCallback, useEffect, useRef, useState } from "react";
import { say, type Pk } from "./desk_vault_pure";
import { registerPasskey, VaultWord, type Ctx } from "./desk_vault";
import { loadRenewHistory, loadRenewStatus, runRenew, type RenewCtx } from "./desk_vault_renew";
import { ALERT_LINE, blocksOpen, NO_HISTORY, READY_LINE, buttonLabel, DONE_LINE, historyLine, nextVersion, RENEW_WORDS, renewView, REVIEW, stepText, TITLE_NEW, TITLE_RESUME, WHY_KEYS, WHY_NEW, WHY_RESUME,
  type RenewHistory, type RenewStatus } from "./desk_vault_renew_pure";

/** BL-R3A0-MIGRATE MIG-4d part 3: the new-vault card inside the Security key vault box (only the Chairman sees the Vault).
 *  It shows ONLY when no key of this address can open the sealed vault (renew) or a second key is missing (needs_keys); otherwise the existing screen stays exactly as it is.
 *  One column, 44 px buttons, the same box style (.dkv-*) at 390 / 820 / 1200+. */
export function RenewCard({ keys, all, onActive, onChange, onSaved }: { keys: Pk[]; all: Pk[]; onActive: (on: boolean) => void; onChange: () => void; onSaved?: (c: Ctx) => void }) {
  const [st, setSt] = useState<RenewStatus | null>(null); const [hist, setHist] = useState<RenewHistory | null>(null);
  const [busy, setBusy] = useState(false); const [msg, setMsg] = useState(""); const [failed, setFailed] = useState(false); const [done, setDone] = useState(false);
  const [step, setStep] = useState(""); const ctx = useRef<RenewCtx>({});
  const reload = useCallback(async () => { const [s, h] = await Promise.all([loadRenewStatus(), loadRenewHistory()]); setSt(s); setHist(h); }, []);
  useEffect(() => { void reload(); }, [reload]);
  const view = renewView(st, hist, !!ctx.current.renewed);
  useEffect(() => { onActive(blocksOpen(view)); }, [view, onActive]);
  const word = (e: unknown) => { const w = e instanceof VaultWord ? e.word : "refused"; return RENEW_WORDS[w] ?? say(w); };
  const make = () => {
    if (!st) return;
    setBusy(true); setFailed(false); setMsg(""); setDone(false);
    void (async () => {
      try {
        const c = await runRenew(keys, nextVersion(st), ctx.current, (p) => setStep(stepText(p)));
        onSaved?.({ fingerprint: c.fingerprint, body: c.body }); ctx.current = {}; setStep(""); setDone(true);
      } catch (e) { setFailed(true); setMsg(word(e)); }
      finally { setBusy(false); await reload(); onChange(); }
    })();
  };
  const addKey = (w: "phone" | "computer") => {
    setBusy(true); setMsg(w === "phone" ? "Scan the QR code with your phone and approve." : "Approve with this computer.");
    void (async () => { try { await registerPasskey(`Security key ${keys.length + 1} ${w}`, all, w); setMsg(""); } catch (e) { setMsg(word(e)); } finally { setBusy(false); await reload(); onChange(); } })();
  };
  return <>
    {view === "ready" && <div className="dkv-box" style={{ marginTop: 12 }}>
      <p style={{ margin: 0 }}><b>{TITLE_NEW}</b></p>
      <p style={{ margin: "6px 0 0" }}>{READY_LINE}</p>
    </div>}
    {view === "needs_keys" && <div className="dkv-box" style={{ marginTop: 12 }}>
      <p style={{ margin: 0 }}><b>{TITLE_NEW}</b></p>
      <p style={{ margin: "6px 0 0" }}>{WHY_KEYS}</p>
      <div className="dkv-row">{(["phone", "computer"] as const).map((w) => <button key={w} className="dkv-btn" disabled={busy} onClick={() => addKey(w)}>Add a second key: {w === "phone" ? "my phone (QR)" : "this computer"}</button>)}</div>
    </div>}
    {(view === "renew" || view === "resume") && <div className="dkv-box" style={{ marginTop: 12 }}>
      <p style={{ margin: 0 }}><b>{view === "resume" ? TITLE_RESUME : TITLE_NEW}</b></p>
      <p style={{ margin: "6px 0 0" }}>{view === "resume" ? WHY_RESUME : WHY_NEW}</p>
      <p style={{ margin: "6px 0 0" }}><small>{REVIEW}</small></p>
      {step && <p role="status" style={{ margin: "8px 0 0" }}>{step}</p>}
      <div className="dkv-row"><button className="dkv-btn" disabled={busy || keys.length < 2} onClick={make}>{buttonLabel(view, failed, ctx.current)}</button></div>
    </div>}
    {done && <p role="status" style={{ margin: "10px 0 0" }}>{DONE_LINE} <small>{ALERT_LINE}</small></p>}
    {msg && <p role="status" style={{ margin: "10px 0 0" }}>{msg}</p>}
    {view !== "hidden" && hist && <div style={{ marginTop: 12 }}>
      <p style={{ margin: 0 }}><small><b>Vault history</b></small></p>
      {hist.rows.length === 0 ? <p style={{ margin: "4px 0 0" }}><small>{NO_HISTORY}</small></p>
        : <ul className="dkv-list">{hist.rows.map((r) => <li key={r.at + r.newEnd}><small>{historyLine(r)}</small></li>)}</ul>}
    </div>}
  </>;
}
