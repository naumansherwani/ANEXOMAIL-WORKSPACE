// ANEXOMAIL awam Z4c-3 (29 Nov 2026 PKT, his haan 19:18): the CUSTOMER screen where a Company Admin approves, denies or revokes a staff request to look at ONE case. This is the ONE new awam route file; no existing awam file is edited.
// Flow (AD41 + control-plane/src/customer.rs): inbox -> pick Approve / Deny / End access -> the server issues a one-time challenge bound to THIS request -> the browser signs it with the passkey (navigator.credentials.get)
// -> the server verifies the assertion and decides. The page only shows closed plain words; the database decides (active owner or admin of that company, one use, 120 s). Same code at 390 / 820 / 1200+.
// K11.3.E (29 Dec 2026): the four calls go through the Rust engine (consent.inbox / issue / decide / revoke), WebTransport primary, HTTP/3 fallback; the browser kernel checks both signatures of every answer before it is shown. If a door does not answer, the screen says "Not available yet" and decides nothing.
import { createFileRoute } from "@tanstack/react-router";
import { useCallback, useEffect, useState } from "react";
import { rpc } from "@/lib/rpc";

export const Route = createFileRoute("/app/consent")({
  head: () => ({ meta: [{ title: "Support access requests — ANEXOMAIL Workspace" }, { name: "robots", content: "noindex" }] }),
  component: ConsentScreen,
});

type Row = { consent: string; case_ref: string; scope: "metadata" | "headers"; reason: string; minutes: number; status: string; asked_at: number; window_end: number | null };
/** One line of the company's own record of support access (SQL E290), signed by the server and checked with the answer. */
type Line = { line: number; at: string; kind: string; case_ref: string; scope: string; until: string | null; what: string; line256: string; sig: string | null };
export const LINE_WORDS: Record<string, string> = { asked: "Support asked", approved: "You said yes", denied: "You said no", cancelled: "Support withdrew the request", revoked: "You ended the access", looked: "Support looked" };
type Inbox = { requests: Row[]; allowed?: boolean };
type Issued = { stepup: string; challenge: string; expires_at: number; purpose: string };
export const SCOPE_WORDS: Record<Row["scope"], string> = { metadata: "message details only (no content)", headers: "message headers" };
export const STATUS_WORDS: Record<string, string> = { requested: "Waiting for you", approved: "Approved, access is open", denied: "Denied", cancelled: "Withdrawn by support", revoked: "Ended by you", expired: "Expired" };
/** Closed outcome words from the database (AD41) in plain language. Anything unknown is shown as the safe default: nothing was decided. */
export const OUTCOME_WORDS: Record<string, string> = {
  ok: "Done.", expired: "That took too long (2 minutes). Nothing was decided. Please try again.", replayed: "That confirmation was already used. Nothing was decided.",
  mismatch: "The request changed, so nothing was decided. Please reload.", wrong_user: "This confirmation belongs to another person. Nothing was decided.",
  wrong_purpose: "Nothing was decided. Please try again.", passkey_unknown: "This passkey is not on your account. Nothing was decided.", passkey_refused: "Your passkey could not be confirmed. Nothing was decided.", refused: "This was not allowed. Nothing was decided.", not_waiting: "This request is no longer waiting. Nothing was decided.", bad_shape: "Nothing was decided. Please try again.", unknown: "Nothing was decided. Please try again.",
};
export const outcomeWords = (w: unknown): string => OUTCOME_WORDS[typeof w === "string" ? w : ""] ?? "Nothing was decided. Please try again.";
const hexToBytes = (h: string) => Uint8Array.from(h.match(/../g) ?? [], (b) => parseInt(b, 16));
const b64u = (b: ArrayBuffer): string => btoa(String.fromCharCode(...new Uint8Array(b))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function signWithPasskey(challengeHex: string) {
  const cred = (await navigator.credentials.get({ publicKey: { challenge: hexToBytes(challengeHex), userVerification: "required", timeout: 110_000 } })) as PublicKeyCredential | null;
  if (!cred) throw new Error("cancelled");
  const r = cred.response as AuthenticatorAssertionResponse;
  return { id: cred.id, rawId: b64u(cred.rawId), type: cred.type, response: { clientDataJSON: b64u(r.clientDataJSON), authenticatorData: b64u(r.authenticatorData), signature: b64u(r.signature), userHandle: r.userHandle ? b64u(r.userHandle) : null } };
}

function ConsentScreen() {
  const [rows, setRows] = useState<Row[] | null>(null), [allowed, setAllowed] = useState(true), [down, setDown] = useState(false), [msg, setMsg] = useState(""), [busy, setBusy] = useState("");
  const [lines, setLines] = useState<Line[] | null>(null), [whole, setWhole] = useState(true);
  const load = useCallback(() => { rpc<{ lines?: Line[]; verifies?: boolean; allowed?: boolean }>("consent.receipts", {}).then((r) => { setLines(r.allowed && Array.isArray(r.lines) ? r.lines : null); setWhole(r.verifies !== false); }).catch(() => setLines(null)); rpc<Inbox>("consent.inbox", {}).then((r) => { if (!Array.isArray(r.requests)) throw new Error("shape"); setRows(r.requests); setAllowed(r.allowed !== false); setDown(false); }).catch(() => { setRows(null); setDown(true); }); }, []);
  useEffect(() => { load(); const t = setInterval(load, 30_000); return () => clearInterval(t); }, [load]);
  async function act(row: Row, purpose: "approve" | "deny" | "revoke") {
    setBusy(row.consent + purpose); setMsg("");
    try {
      const nonce = Array.from(crypto.getRandomValues(new Uint8Array(16)), (b) => b.toString(16).padStart(2, "0")).join("");
      const s = await rpc<Issued | { outcome: string }>("consent.issue", { consent: row.consent, purpose, nonce });
      if (!("stepup" in s)) { setMsg(outcomeWords((s as { outcome: string }).outcome)); return; }
      const assertion = await signWithPasskey(s.challenge);
      const r = await rpc<{ outcome: string }>(purpose === "revoke" ? "consent.revoke" : "consent.decide", { stepup: s.stepup, decision: purpose, assertion });
      setMsg(outcomeWords(r.outcome)); load();
    } catch { setMsg("Nothing was decided. Please try again."); } finally { setBusy(""); }
  }
  return (
    <main style={{ maxWidth: 960, margin: "0 auto", padding: "24px max(16px, env(safe-area-inset-left, 0px))", minWidth: 0 }}>
      <h1 style={{ fontSize: "1.5rem", margin: "0 0 4px" }}>Support access requests</h1>
      <p style={{ margin: "0 0 16px", opacity: 0.8 }}>Support can only look at one case, for a short time, and only after you approve. Every choice asks for your passkey.</p>
      {msg ? <p role="status" style={{ padding: "10px 12px", border: "1px solid currentColor", borderRadius: 12 }}>{msg}</p> : null}
      {down ? <p role="status">Not available yet. Nothing can be decided right now.</p> : rows === null ? <p>Loading…</p> : !allowed ? <p>Only an owner or admin of your company can see and answer these requests.</p> : rows.length === 0 ? <p>No requests. When support needs to look at a case, the request appears here.</p> : (
        <ul style={{ listStyle: "none", margin: 0, padding: 0, display: "grid", gap: 12 }}>
          {rows.map((r) => (
            <li key={r.consent} style={{ padding: "14px 16px", border: "1px solid currentColor", borderRadius: 14, minWidth: 0, overflowWrap: "anywhere" }}>
              <strong>Case {r.case_ref}</strong> · {STATUS_WORDS[r.status] ?? "Not available"}
              <p style={{ margin: "6px 0" }}>Support wants to see: {SCOPE_WORDS[r.scope] ?? "Not available"}, for {r.minutes} minutes.</p>
              <p style={{ margin: "6px 0" }}>Why: {r.reason}</p>
              <div style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
                {r.status === "requested" ? (<>
                  <button type="button" disabled={busy !== ""} onClick={() => act(r, "approve")} style={{ minHeight: 44, padding: "0 18px" }}>Approve</button>
                  <button type="button" disabled={busy !== ""} onClick={() => act(r, "deny")} style={{ minHeight: 44, padding: "0 18px" }}>Deny</button>
                </>) : null}
                {r.status === "approved" ? <button type="button" disabled={busy !== ""} onClick={() => act(r, "revoke")} style={{ minHeight: 44, padding: "0 18px" }}>End access now</button> : null}
              </div>
            </li>
          ))}
        </ul>
      )}
      {lines && lines.length > 0 ? (
        <section style={{ marginTop: 28 }}>
          <h2 style={{ fontSize: "1.15rem", margin: "0 0 4px" }}>Record of support access</h2>
          <p style={{ margin: "0 0 12px", opacity: 0.8 }}>{whole ? "Every request, answer and look is written here and can not be changed." : "This record does not add up. Please contact security@anexomail.com."}</p>
          <ul style={{ listStyle: "none", margin: 0, padding: 0, display: "grid", gap: 8 }}>
            {lines.map((l) => (
              <li key={l.line} style={{ padding: "10px 14px", border: "1px solid currentColor", borderRadius: 12, minWidth: 0, overflowWrap: "anywhere" }}>
                <strong>{l.line}. {LINE_WORDS[l.kind] ?? "Not available"}</strong> · case {l.case_ref} · {new Date(l.at).toLocaleString()} · {l.sig ? "signed" : "waiting for its signature"}
              </li>
            ))}
          </ul>
        </section>
      ) : null}
    </main>
  );
}
