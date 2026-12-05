import { useCallback, useEffect, useState } from "react";
import { cancelTransfer, dropSecret, enrolHere, pendingSecret, startedLink, startTransfer, transferStatus } from "./desk_key_transfer";
import { leftSeconds, linkIsDead, maskLink, mmss, transferSay, transferTarget, type TransferStatus } from "./desk_key_transfer_pure";
import { HUB_HOST } from "./desk_host_pure";
import type { Pk } from "./desk_vault_pure";

/** BL-R3A0-MIGRATE MIG-4 (SIDE: ADMIN DESK (RESOLUTION HUB)): the two screen parts of the key transfer, in the look of the Security key vault box (classes dkv-*, DeskVault.tsx).
 *  KeyTransferRow = ONE row inside the Security key vault: Move to the new address, Start key transfer (one fresh touch), the one-time link (10 minutes, Copy link, Cancel transfer).
 *  KeyTransferFinish = the box on the new address: Add my key here. 390 / 820 / 1200+: one column, 44 px buttons. The secret of the link is never drawn. */
const word = (e: unknown) => transferSay((e as { word?: string }).word ?? "refused");

export function KeyTransferRow({ keys }: { keys: Pk[] }) {
  const to = transferTarget(HUB_HOST);
  const [st, setSt] = useState<TransferStatus | null>(null); const [busy, setBusy] = useState(false); const [msg, setMsg] = useState(""); const [left, setLeft] = useState(0); const [copied, setCopied] = useState(false);
  const [link, setLink] = useState(startedLink());
  const reload = useCallback(async () => setSt(await transferStatus()), []);
  useEffect(() => { if (to) void reload(); }, [to, reload]);
  const ends = link?.expiresAt ?? st?.expiresAt ?? null, open = !!link || !!st?.open;
  useEffect(() => {
    if (!open || !ends) return;
    const tick = () => { const l = leftSeconds(ends, Date.now()); setLeft(l); if (l <= 0) { setLink(null); void reload(); } };
    tick(); const t = window.setInterval(tick, 1000); return () => window.clearInterval(t);
  }, [open, ends, reload]);
  if (!to || !st || keys.length === 0) return null;   // already on the new address, or no proven answer: nothing is shown (fail closed)
  const run = async (f: () => Promise<void>) => { setBusy(true); setMsg(""); try { await f(); } catch (e) { setMsg(word(e)); } finally { setBusy(false); void reload(); } };
  const copy = async () => { if (!link) return; try { await navigator.clipboard.writeText(link.link); setCopied(true); } catch { setMsg("Copy did not work in this browser. Use Open the new address."); } };
  return (
    <div style={{ marginTop: 14 }}>
      {!open && <>
        <p style={{ margin: 0 }}><b>Move to the new address.</b> Your security key works only at the address where it was added. Start here, then finish at {to}.</p>
        <div className="dkv-row"><button type="button" className="dkv-btn" disabled={busy} onClick={() => void run(async () => { setMsg("Touch your security key to confirm it is you."); setCopied(false); setLink(await startTransfer(keys[0].cred)); setMsg("Your change is saved."); })}>{busy ? "Waiting…" : "Start key transfer"}</button></div>
      </>}
      {open && <>
        <p style={{ margin: 0 }}><b>Transfer started.</b> {link ? <>Open this link on this computer. It works once and ends in <b>{mmss(left)}</b>.</> : <>It ends in <b>{mmss(left)}</b>. The link was shown once; if you did not copy it, cancel and start again.</>}</p>
        {link && <p className="dkv-fp" style={{ margin: "8px 0 0" }}>{maskLink(link.link)}</p>}
        <div className="dkv-row">
          {link && <button type="button" className="dkv-btn" disabled={busy} onClick={() => void copy()}>{copied ? "Copied" : "Copy link"}</button>}
          {link && <a className="dkv-btn" href={link.link} target="_blank" rel="noreferrer" referrerPolicy="no-referrer" style={{ textDecoration: "none", display: "inline-flex", alignItems: "center" }}>Open the new address</a>}
          <button type="button" className="dkv-btn" disabled={busy} onClick={() => void run(async () => { await cancelTransfer(); setLink(null); setCopied(false); setMsg("The transfer is cancelled."); })}>Cancel transfer</button>
        </div>
      </>}
      {msg && <p role="status" style={{ margin: "10px 0 0" }}>{msg}</p>}
    </div>
  );
}

export function KeyTransferFinish() {
  const [secret, setSecret] = useState<string | null>(() => pendingSecret()); const [busy, setBusy] = useState(false); const [msg, setMsg] = useState(""); const [state, setState] = useState<"ready" | "done" | "dead">("ready");
  if (!secret && state === "ready") return null;
  const add = async () => {
    if (!secret) return; setBusy(true); setMsg("");
    try { await enrolHere(secret); setSecret(null); setState("done"); }
    catch (e) { const w = (e as { word?: string }).word ?? "refused"; if (linkIsDead(w)) { dropSecret(); setSecret(null); setState("dead"); } else setMsg(transferSay(w)); }
    finally { setBusy(false); }
  };
  return (
    <div className="dkv" style={{ maxWidth: 560 }}><style>{CSS}</style>
      <section className="dkv-box" aria-live="polite"><h3>Finish key transfer</h3>
        {state === "ready" && <>
          <p style={{ margin: 0 }}>Add your security key to this address. After this you sign in here with your key, as before.</p>
          <div className="dkv-row"><button type="button" className="dkv-btn" disabled={busy} onClick={() => void add()}>{busy ? "Waiting…" : "Add my key here"}</button></div>
          {msg && <p role="status" style={{ margin: "10px 0 0" }}>{msg}</p>}
          <p style={{ margin: "10px 0 0" }}><small>Use the same key you use today.</small></p>
        </>}
        {state === "done" && <>
          <p role="status" style={{ margin: 0 }}><b>Done.</b> Your security key now works at this address.</p>
          <p style={{ margin: "10px 0 0" }}><small>The transfer link is used up and cannot be opened again.</small></p>
        </>}
        {state === "dead" && <>
          <p role="status" style={{ margin: 0 }}><b>This link has ended or was already used.</b> Nothing was changed.</p>
          <p style={{ margin: "10px 0 0" }}><small>Start a new transfer from the Security key vault.</small></p>
        </>}
      </section>
    </div>
  );
}
// the box rules of DeskVault.tsx, repeated here because this box is drawn BEFORE the Vault is unlocked (DeskVault is not on the page then)
const CSS = `.dkv{display:grid;gap:14px;margin-top:14px}.dkv-box{padding:14px 16px;border:1px solid var(--line);border-radius:14px;background:var(--glass);min-width:0;overflow-wrap:anywhere}
.dkv-box h3{margin:0 0 8px;font-size:12px;letter-spacing:.14em;text-transform:uppercase;color:var(--mute);font-weight:600}.dkv small{color:var(--mute)}
.dkv-btn{min-height:44px;padding:10px 18px;border-radius:12px;border:1px solid #8FB8FF;background:rgba(143,184,255,.12);color:inherit;font:inherit;cursor:pointer;max-width:100%}
.dkv-btn:disabled{opacity:.5;cursor:default}.dkv-row{display:flex;flex-wrap:wrap;gap:10px;margin-top:8px}`;
