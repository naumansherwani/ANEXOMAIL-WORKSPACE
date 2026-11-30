import { useCallback, useEffect, useRef, useState } from "react";
import { AUTO_LOCK_MS, nextStep, say, stepList, type Folder } from "./vault_pure";
import { backupText, closeFolder, loadFolder, openFolder, proveHeld, publicCert, registerPasskey, runCeremony, unlock, VaultWord, wipeKernel, type Ctx } from "./vault_api";

/** FOUNDER SECURITY FOLDER (phase FV): the security@ key is made in THIS browser by the Rust kernel, sealed with two of the founder's passkeys (PRF) and stored as ciphertext only.
 *  The folder is LOCKED until a fresh passkey touch (user verification); it locks again by itself after 5 minutes, on hide and on close. The key lives only in kernel memory and is wiped on lock.
 *  390 / 820 / 1200+: one column, 44 px buttons. Founder only: the awam site and the Command Center OS never carry this screen. */
const CSS = `
.fsv{display:grid;gap:14px;margin-top:14px;max-width:992px;text-align:left}.fsv .fsv-box{padding:14px 16px;border:1px solid rgba(160,200,255,.16);border-radius:14px;background:rgba(12,22,46,.62);color:rgb(232,238,249);min-width:0;overflow-wrap:anywhere}
.fsv .fsv-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:rgb(159,179,214);font-weight:600}.fsv small{color:rgb(159,179,214)}
.fsv .fsv-list{list-style:none;margin:10px 0;padding:0;display:grid;gap:8px}
.fsv .fsv-list li{display:flex;grid-template-columns:none;align-items:center;justify-content:flex-start;gap:10px;min-height:44px;padding:10px 14px;border:1px solid rgba(160,200,255,.16);border-radius:12px;font-size:14px;min-width:0;text-align:left}
.fsv .fsv-list li[data-done=true]{border-color:#8FB8FF}
.fsv .fsv-btn,.fsv .fsv-btn:hover{min-height:44px;padding:10px 18px;border-radius:12px;border:1px solid #8FB8FF;background:rgba(143,184,255,.12);color:inherit;font:inherit;cursor:pointer;max-width:100%}
.fsv .fsv-btn:hover{background:rgba(143,184,255,.22)}.fsv .fsv-btn:disabled{opacity:.5;cursor:default}
.fsv .fsv-row{display:flex;flex-wrap:wrap;gap:10px;margin-top:8px}.fsv .fsv-fp{font-family:ui-monospace,monospace;font-size:12px;word-break:break-all}`;
function save(name: string, bytes: BlobPart, type: string) { const u = URL.createObjectURL(new Blob([bytes], { type })); const a = document.createElement("a"); a.href = u; a.download = name; a.click(); URL.revokeObjectURL(u); }

export function FounderVault() {
  const [st, setSt] = useState<Folder | { why: string } | "loading">("loading");
  const [msg, setMsg] = useState(""); const [busy, setBusy] = useState(false);
  const [open, setOpen] = useState<{ fp: string } | null>(null); const [saved, setSaved] = useState<Ctx | null>(null);
  const ctx = useRef<Ctx>({}); const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const reload = useCallback(async () => { const r = await loadFolder(); setSt(r.ok ? r.folder : { why: r.why }); }, []);
  useEffect(() => { void reload(); }, [reload]);
  const doLock = useCallback(async () => { if (timer.current) clearTimeout(timer.current); setOpen(null); await closeFolder(); void reload(); }, [reload]);
  useEffect(() => {
    const hide = () => { if (document.visibilityState === "hidden") void doLock(); };
    document.addEventListener("visibilitychange", hide); window.addEventListener("pagehide", hide);
    return () => { document.removeEventListener("visibilitychange", hide); window.removeEventListener("pagehide", hide); void closeFolder(); };
  }, [doLock]);
  const run = async (f: () => Promise<void>) => { setBusy(true); setMsg(""); try { await f(); } catch (e) { setMsg(say(e instanceof VaultWord ? e.word : "refused")); } finally { setBusy(false); void reload(); } };
  if (st === "loading") return <div className="fsv"><style>{CSS}</style><section className="fsv-box"><small>Checking the Security folder…</small></section></div>;
  if ("why" in st) return <div className="fsv"><style>{CSS}</style><section className="fsv-box"><h3>Security key vault</h3><p role="alert" style={{ margin: 0 }}><b>The Security folder could not be read.</b> {st.why}</p><div className="fsv-row"><button className="fsv-btn" onClick={() => { setSt("loading"); void reload(); }}>Try again</button></div></section></div>;

  const arm = () => { if (timer.current) clearTimeout(timer.current); timer.current = setTimeout(() => void doLock(), AUTO_LOCK_MS); };
  const reg = (w: "phone" | "computer", n: number) => run(async () => { setMsg(w === "phone" ? "Scan the QR code with your phone and approve." : "Approve with this computer (Windows Hello / Touch ID)."); await registerPasskey("Security key " + n + " " + w, st.passkeys, w); });

  if (st.gate === "locked" || (st.gate === "no_passkeys" && false)) return (
    <div className="fsv"><style>{CSS}</style><section className="fsv-box"><h3>Security key vault</h3>
      <p style={{ margin: 0 }}><b>Locked.</b> Touch your passkey (fingerprint, face or device PIN) to open this folder. It closes by itself after 5 minutes.</p>
      <div className="fsv-row"><button className="fsv-btn" disabled={busy} onClick={() => run(async () => { await openFolder(); arm(); setMsg("Opened for 5 minutes."); })}>Unlock with my passkey</button></div>
      {msg && <p role="status" style={{ margin: "10px 0 0" }}>{msg}</p>}</section></div>);

  const prfKeys = st.passkeys.filter((p) => p.prf); const step = st.gate === "no_passkeys" ? "passkeys" : nextStep(st.passkeys, st.vault);
  return (
    <div className="fsv"><style>{CSS}</style>
      <section className="fsv-box"><h3>Security key vault</h3>
        {st.gate === "open" && <div className="fsv-row" style={{ marginTop: 0 }}><button className="fsv-btn" onClick={() => { void doLock(); setMsg("Locked."); }}>Lock the folder now</button></div>}
        {step !== "done" && <>
          <p style={{ margin: "10px 0 0" }}>The key of security@anexomail.com is made in this browser and locked with two of your passkeys (your phone by QR code, this computer, or a hardware key). The server keeps only ciphertext.</p>
          <ul className="fsv-list">{stepList(st.passkeys, st.vault).map((s) => <li key={s.id} data-done={s.done}><span aria-hidden="true">{s.done ? "✓" : "○"}</span><span>{s.text}</span></li>)}</ul>
          <div className="fsv-row">
            {step === "passkeys" && (["phone", "computer"] as const).map((w) => <button key={w} className="fsv-btn" disabled={busy} onClick={() => reg(w, prfKeys.length + 1)}>Register key {prfKeys.length + 1} of 2: {w === "phone" ? "my phone (QR)" : "this computer"}</button>)}
            {step === "make" && <button className="fsv-btn" disabled={busy} onClick={() => run(async () => { arm(); const done = await runCeremony(st.passkeys, 1, ctx.current, setMsg); setSaved(done); ctx.current = {}; setMsg("The vault is sealed and saved. Keep the offline copy."); })}>{ctx.current.fingerprint ? "Continue" : "Make the key and seal it"}</button>}
          </div>
        </>}
        {step === "done" && <>
          <p role="status" style={{ margin: "10px 0 0" }}><b>Sealed.</b> Version {st.vault.version}, {st.vault.passkeys} keys can open it.</p>
          {!open && <div className="fsv-row">{prfKeys.map((p) => <button key={p.cred} className="fsv-btn" disabled={busy} onClick={() => run(async () => { const fp = await unlock(p.cred); setOpen({ fp }); arm(); setMsg("Opened in this tab only. It locks by itself in 5 minutes."); })}>Open the key with {p.label || "key"}</button>)}</div>}
          {open && <><p style={{ margin: "10px 0 0" }}><b>Open in this tab.</b> Key <span className="fsv-fp">{open.fp}</span></p>
            <div className="fsv-row"><button className="fsv-btn" disabled={busy} onClick={() => run(async () => { const f = await proveHeld(); setMsg(f === open.fp ? "Proof passed: encrypted, decrypted, signed and verified." : "Proof failed."); })}>Prove it works</button>
              <button className="fsv-btn" disabled={busy} onClick={() => run(async () => { const c = await publicCert(); if (!c) throw new VaultWord("refused"); save("security-public-key.pgp", Uint8Array.from(atob(c.cert.replace(/\s/g, "")), (x) => x.charCodeAt(0)), "application/pgp-keys"); setMsg("Public certificate saved (fingerprint " + c.fingerprint.slice(0, 16) + "…). Only this public part may leave."); })}>Save the public certificate</button>
              <button className="fsv-btn" onClick={() => { void wipeKernel(); setOpen(null); setMsg("Key wiped from this tab."); }}>Wipe the key from this tab</button></div></>}
        </>}
        {saved && <div className="fsv-row"><button className="fsv-btn" onClick={() => save("security-vault-sealed.json", backupText(saved), "application/json")}>Download the sealed copy</button></div>}
        {msg && <p role="status" style={{ margin: "10px 0 0" }}>{msg}</p>}
        <p style={{ margin: "10px 0 0" }}><small>If both keys are lost the key is lost. A passkey must support the secret feature (PRF): Android and iPhone passkeys do, Windows Hello only on an updated Windows 11 with a new Chrome.</small></p>
      </section>
    </div>
  );
}
