import { useCallback, useEffect, useRef, useState, type ReactNode } from "react";
import { loadState, registerPasskey } from "./desk_vault";
import { lockNow, lockStatus, registerPq, setDbscRule, unlockVault } from "./desk_vault_lock";
import { lockSay, mmss, pickKey, type LockStatus } from "./desk_vault_lock_pure";
import type { Pk } from "./desk_vault_pure";

/** ADMIN DESK Security Vault LOCK (SV-3, 1 Dec 2026). The folder opens only for the owner, only with a passkey touch (fingerprint or phone QR) AND the post-quantum key, for 5 minutes, only in this session.
 *  The content is not even requested while locked (the server answers 423 / 404). A hidden tab, a closed page or the 5 minutes lock it again. 390 / 820 / 1200+: one column, 44 px buttons. */
const CSS = `.dkl{display:grid;gap:12px;margin-top:14px;max-width:560px}.dkl-box{padding:18px;border:1px solid var(--line);border-radius:14px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.dkl-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}.dkl-btn{min-height:44px;padding:10px 18px;border-radius:12px;border:1px solid #8FB8FF;background:rgba(143,184,255,.12);color:inherit;font:inherit;cursor:pointer}
.dkl-btn:disabled{opacity:.5;cursor:default}.dkl-bar{display:flex;flex-wrap:wrap;gap:10px;align-items:center;justify-content:space-between;padding:8px 12px;border:1px solid var(--line);border-radius:12px;margin-top:14px}.dkl small{color:var(--mute)}`;
export function DeskLock({ children }: { children: ReactNode }) {
  const [s, setS] = useState<LockStatus | "loading">("loading"); const [left, setLeft] = useState(0); const [msg, setMsg] = useState(""); const [busy, setBusy] = useState(false);
  const end = useRef(0);
  const refresh = useCallback(async () => { const n = await lockStatus(); setS(n); if (n.kind === "ok") { end.current = Date.now() + n.secondsLeft * 1000; setLeft(n.secondsLeft); } }, []);
  useEffect(() => { void refresh(); }, [refresh]);
  const open = s !== "loading" && s.kind === "ok" && s.open && left > 0;
  const lockIt = useCallback(async (why: "user" | "hidden") => { await lockNow(why); end.current = 0; setLeft(0); void refresh(); }, [refresh]);
  useEffect(() => {
    if (!open) return;
    const t = window.setInterval(() => { const l = Math.ceil((end.current - Date.now()) / 1000); if (l <= 0) { setLeft(0); void refresh(); } else setLeft(l); }, 1000);
    const hide = () => { if (document.visibilityState === "hidden") void lockIt("hidden"); };
    document.addEventListener("visibilitychange", hide); window.addEventListener("pagehide", hide);
    return () => { window.clearInterval(t); document.removeEventListener("visibilitychange", hide); window.removeEventListener("pagehide", hide); void lockNow("hidden"); };
  }, [open, refresh, lockIt]);
  const run = async (f: (k: Pk) => Promise<void>) => {
    setBusy(true); setMsg("");
    try { const st = await loadState(); const k = pickKey(st?.passkeys ?? []); if (!k) { setMsg("Add a passkey first."); return; } await f(k); await refresh(); }
    catch (e) { setMsg(lockSay((e as { word?: string }).word ?? "refused")); void refresh(); } finally { setBusy(false); }
  };
  const add = async (where: "phone" | "computer") => {
    setBusy(true); setMsg("");
    try { const st = await loadState(); await registerPasskey(where === "phone" ? "Phone" : "Computer", st?.passkeys ?? [], where); await refresh(); }
    catch (e) { setMsg(lockSay((e as { word?: string }).word ?? "refused")); } finally { setBusy(false); }
  };
  if (s === "loading") return <p role="status">Loading…</p>;
  if (s.kind === "hidden") return <p>This page does not exist.</p>;
  if (s.kind === "error") return <p role="alert">Data unavailable.</p>;
  if (open) return <><style>{CSS}</style><div className="dkl-bar" role="status"><span>Unlocked · <b>{mmss(left)}</b> left</span><span><small>{s.kind === "ok" && s.dbsc ? "Device-bound session" : "Session not device-bound"}</small>{s.kind === "ok" && (s.dbsc || s.dbscRequired) && <> <button type="button" className="dkl-btn" disabled={busy} onClick={() => void run((k) => setDbscRule(k.cred, !s.dbscRequired))}>{s.dbscRequired ? "Stop requiring device-bound session" : "Require device-bound session"}</button></>}</span><button type="button" className="dkl-btn" onClick={() => void lockIt("user")}>Lock now</button></div>{msg && <p role="alert">{msg}</p>}{children}</>;
  return <><style>{CSS}</style><div className="dkl"><section className="dkl-box" aria-live="polite"><h3>Security Vault · locked</h3>
    <p>Only you can open this folder: touch your passkey (fingerprint or phone QR). It stays open for 5 minutes and locks again when you leave this tab.</p>
    {s.keys < s.needsKeys && <><p><small>You have {s.keys} passkey(s). Two are needed before the vault can open: add one now (your phone by QR is the best second key).</small></p>
      <div style={{ display: "flex", flexWrap: "wrap", gap: 10 }}><button type="button" className="dkl-btn" disabled={busy} onClick={() => void add("phone")}>Add phone (QR)</button><button type="button" className="dkl-btn" disabled={busy} onClick={() => void add("computer")}>Add this computer</button></div></>}
    {!s.pqKey ? <><p><small>One-time set-up: the post-quantum key (ML-DSA-65) is made inside this browser from your passkey. One touch.</small></p>
      <button type="button" className="dkl-btn" disabled={busy} onClick={() => void run((k) => registerPq(k.cred))}>{busy ? "Waiting for your touch…" : "Set up post-quantum key"}</button></>
      : <button type="button" className="dkl-btn" disabled={busy || s.keys < s.needsKeys} onClick={() => void run(async (k) => { const n = await unlockVault(k.cred); end.current = Date.now() + n * 1000; setLeft(n); })}>{busy ? "Waiting for your touch…" : "Unlock with fingerprint or QR"}</button>}
    {msg && <p role="alert">{msg}</p>}</section></div></>;
}
