import { useCallback, useEffect, useRef, useState } from "react";
import { AUTO_LOCK_MS, nextStep, say, stepList, type Pk, type VaultState } from "./desk_vault_pure";
import { KeyTransferRow } from "./DeskKeyTransfer";
import { RenewCard } from "./DeskVaultRenew";
import { backupText, loadState, lock, proveHeld, registerPasskey, runCeremony, unlock, VaultWord, type Ctx } from "./desk_vault";

/** ADMIN DESK sealed vault (BL-48, B12 G3v): the security@ key is made in THIS browser by the Rust kernel, sealed with two hardware keys (PRF) and stored as ciphertext only. Only the owner sees this card.
 *  Open = one touch; the key then lives only in the kernel memory of this tab and is wiped on lock, hide, close and after 5 minutes. 390 / 820 / 1200+: one column, 44 px buttons. */
const CSS = `
.dkv{display:grid;gap:14px;margin-top:14px}.dkv-box{padding:14px 16px;border:1px solid var(--line);border-radius:14px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.dkv-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}.dkv small{color:var(--mute)}
.dkv-list{list-style:none;margin:10px 0;padding:0;display:grid;gap:8px}.dkv-list li{padding:10px 14px;min-height:44px;border:1px solid var(--line);border-radius:12px;display:flex;align-items:center;gap:10px;min-width:0}
.dkv-list li[data-done=true]{border-color:#8FB8FF}.dkv-btn{min-height:44px;padding:10px 18px;border-radius:12px;border:1px solid #8FB8FF;background:rgba(143,184,255,.12);color:inherit;font:inherit;cursor:pointer;max-width:100%}
.dkv-btn:disabled{opacity:.5;cursor:default}.dkv-row{display:flex;flex-wrap:wrap;gap:10px;margin-top:8px}.dkv-fp{font-family:ui-monospace,monospace;font-size:12px;word-break:break-all}`;
export function DeskVault() {
  const [st, setSt] = useState<{ passkeys: Pk[]; vault: VaultState } | null | "loading">("loading");
  const [msg, setMsg] = useState(""); const [busy, setBusy] = useState(false);
  const [open, setOpen] = useState<{ fp: string; proven: boolean } | null>(null); const [saved, setSaved] = useState<Ctx | null>(null); const [renewing, setRenewing] = useState(false);
  const ctx = useRef<Ctx>({}); const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const reload = useCallback(async () => setSt(await loadState()), []);
  useEffect(() => { void reload(); }, [reload]);
  const doLock = useCallback(async () => { if (timer.current) clearTimeout(timer.current); await lock(); setOpen(null); }, []);
  useEffect(() => {
    const hide = () => { if (document.visibilityState === "hidden") void doLock(); };
    document.addEventListener("visibilitychange", hide); window.addEventListener("pagehide", doLock);
    return () => { document.removeEventListener("visibilitychange", hide); window.removeEventListener("pagehide", doLock); void lock(); };
  }, [doLock]);
  const run = async (f: () => Promise<void>) => { setBusy(true); setMsg(""); try { await f(); } catch (e) { setMsg(say(e instanceof VaultWord ? e.word : "refused")); } finally { setBusy(false); void reload(); } };
  if (st === "loading") return <div className="dkv"><style>{CSS}</style><section className="dkv-box"><small>Checking the vault…</small></section></div>;
  if (st === null) return <div className="dkv"><style>{CSS}</style><section className="dkv-box"><p role="status" style={{ margin: 0 }}><b>Data unavailable.</b> The vault is only for the Chairman.</p></section></div>;
  const step = nextStep(st.passkeys, st.vault); const prfKeys = st.passkeys.filter((p) => p.prf);
  const nextLabel = `Security key ${prfKeys.length + 1}`;
  return (
    <div className="dkv"><style>{CSS}</style>
      <section className="dkv-box"><h3>Security key vault</h3>
        {step !== "done" && <>
          <p style={{ margin: 0 }}>The key of security@anexomail.com is made in this browser and locked with two of your passkeys (your phone by QR code, this computer, or a hardware key). The server keeps only ciphertext.</p>
          <ul className="dkv-list">{stepList(st.passkeys, st.vault).map((s) => <li key={s.id} data-done={s.done}><span aria-hidden="true">{s.done ? "✓" : "○"}</span><span>{s.text}</span></li>)}</ul>
          <div className="dkv-row">
            {step === "passkeys" && (["phone", "computer"] as const).map((w) => <button key={w} className="dkv-btn" disabled={busy} onClick={() => run(async () => { setMsg(w === "phone" ? "Scan the QR code with your phone and approve." : "Approve with this computer (Windows Hello / Touch ID)."); await registerPasskey(nextLabel + " " + w, st.passkeys, w); })}>Register key {prfKeys.length + 1} of 2: {w === "phone" ? "my phone (QR)" : "this computer"}</button>)}
            {step === "make" && <button className="dkv-btn" disabled={busy} onClick={() => run(async () => { const done = await runCeremony(st.passkeys, 1, ctx.current, setMsg); setSaved(done); ctx.current = {}; setMsg("The vault is sealed and saved. Keep the offline copy."); })}>{ctx.current.fingerprint ? "Continue" : "Make the key and seal it"}</button>}
          </div>
        </>}
        {step === "done" && <>
          <p role="status" style={{ margin: 0 }}><b>Sealed.</b> Version {st.vault.version}, {st.vault.passkeys} keys can open it.</p>
          {!open && !renewing && <div className="dkv-row">{prfKeys.map((p) => <button key={p.cred} className="dkv-btn" disabled={busy} onClick={() => run(async () => { const fp = await unlock(p.cred); setOpen({ fp, proven: true }); timer.current = setTimeout(() => void doLock(), AUTO_LOCK_MS); setMsg("Opened in this tab only. It locks by itself in 5 minutes."); })}>Open with {p.label || "key"}</button>)}</div>}
          {open && <><p style={{ margin: "10px 0 0" }}><b>Open in this tab.</b> Key <span className="dkv-fp">{open.fp}</span></p>
            <div className="dkv-row"><button className="dkv-btn" disabled={busy} onClick={() => run(async () => { const f = await proveHeld(); setOpen({ fp: f, proven: f === open.fp }); setMsg(f === open.fp ? "Proof passed: encrypted, decrypted, signed and verified." : "Proof failed."); })}>Prove it works</button>
              <button className="dkv-btn" onClick={() => { void doLock(); setMsg("Locked."); }}>Lock now</button></div></>}
          <RenewCard keys={st.passkeys} all={st.passkeys} onActive={setRenewing} onChange={() => void reload()} onSaved={setSaved} />
          <KeyTransferRow keys={prfKeys} />
        </>}
        {saved && <div className="dkv-row"><button className="dkv-btn" onClick={() => { const u = URL.createObjectURL(new Blob([backupText(saved)], { type: "application/json" })); const a = document.createElement("a"); a.href = u; a.download = "security-vault-sealed.json"; a.click(); URL.revokeObjectURL(u); }}>Download the sealed copy</button></div>}
        {msg && <p role="status" style={{ margin: "10px 0 0" }}>{msg}</p>}
        <p style={{ margin: "10px 0 0" }}><small>If both keys are lost the key is lost. A passkey must support the secret feature (PRF): Android and iPhone passkeys do, Windows Hello only on an updated Windows 11 with a new Chrome.</small></p>
      </section>
    </div>
  );
}
