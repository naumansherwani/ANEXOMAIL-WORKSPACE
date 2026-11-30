import "./founder_recovery.css";
import { useCallback, useEffect, useState } from "react";
import { post } from "../api";
import { EXPLAIN, headline, parseRec, sayRec, type Rec } from "./recovery_pure";

/** FV-14: the founder Security folder RECOVERY card (founder-native). Start / cancel / finish a 72 hour time-locked recovery of the vault passkeys. Signed doors under /founder/v1/vault/ (RFC 9421 hmac-sha512 by the kernel).
 *  Two taps for the risky moves (start, finish): the first tap asks, the second does it. 390 / 820 / 1200+: one column, 44 px buttons. */
type Door = "start" | "cancel" | "state" | "complete";
async function call(d: Door): Promise<{ rec: Rec | null; why: string; revoked: number }> {
  try { const r = await post("/founder/v1/vault/recovery-" + d, {}); const b = r.body?.data ?? r.body; return { rec: parseRec(b), why: typeof b?.why === "string" ? b.why : "refused", revoked: typeof b?.passkeys_revoked === "number" ? b.passkeys_revoked : 0 }; }
  catch { return { rec: null, why: "refused", revoked: 0 }; }
}
export function FounderRecovery() {
  const [rec, setRec] = useState<Rec | null | "loading">("loading"); const [msg, setMsg] = useState(""); const [ask, setAsk] = useState<"" | "start" | "complete">(""); const [busy, setBusy] = useState(false);
  const load = useCallback(async () => { const r = await call("state"); setRec(r.rec); }, []);
  useEffect(() => { void load(); const t = setInterval(() => void load(), 15000); return () => clearInterval(t); }, [load]);
  const run = async (d: Door) => { setBusy(true); setAsk(""); const r = await call(d); setMsg(r.why === "ok" ? (d === "complete" ? `Finished: ${r.revoked} old passkey(s) retired.` : "Done.") : sayRec(r.why)); await load(); setBusy(false); };
  const r = rec === "loading" ? null : rec;
  return (
    <div className="fsv"><section className="fsv-box frc"><h3>Lost keys: recovery</h3>
      <p>{rec === "loading" ? "Loading…" : headline(r)}</p>
      <small>{EXPLAIN}</small>
      <div className="fsv-row">
        {r && r.state !== "open" && ask !== "start" && <button className="fsv-btn" disabled={busy} onClick={() => setAsk("start")}>Start a 72-hour recovery</button>}
        {ask === "start" && <><button className="fsv-btn frc-danger" disabled={busy} onClick={() => void run("start")}>Yes, start the 72 hours</button><button className="fsv-btn" onClick={() => setAsk("")}>No</button></>}
        {r && r.state === "open" && <button className="fsv-btn" disabled={busy} onClick={() => void run("cancel")}>Cancel the recovery</button>}
        {r && r.state === "open" && r.can_complete && ask !== "complete" && <button className="fsv-btn frc-danger" disabled={busy} onClick={() => setAsk("complete")}>Finish: retire the old passkeys</button>}
        {ask === "complete" && <><button className="fsv-btn frc-danger" disabled={busy} onClick={() => void run("complete")}>Yes, retire them now</button><button className="fsv-btn" onClick={() => setAsk("")}>No</button></>}
      </div>
      {msg && <p role="status">{msg}</p>}
    </section></div>
  );
}
