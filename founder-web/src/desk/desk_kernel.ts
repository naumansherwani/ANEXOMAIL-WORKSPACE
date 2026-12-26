// ADMIN DESK deskCall() (R3d stage B, 22 Nov 2026): the ONLY way a Desk page talks to the Desk server (Rule 52).
// Every answer must pass the Desk's OWN Rust WASM kernel (admin-desk/kernel, built into ./kernel): Ed25519 signature by the pinned Desk key,
// bound to this call's method + path + nonce, fresh clock. After sign-in every request carries the HKDF/HMAC request MAC made in the kernel.
// An answer that fails is THROWN (DeskRefused), never shown. Transport = the shared pre-session helper realDeps().fetch (no new raw fetch);
// the browser rides HTTP/3 to the Desk when Alt-Svc is taken. Nothing from the founder kernel or founder keys is used here.
import init, { key_copy_fingerprints, key_copy_mailbox, key_copy_view, key_log_view, lookup_view, request_headers, signature_headers, verify_answer, vault_make, vault_open, vault_pq_public, vault_pq_sign_pop, vault_pq_sign_unlock, vault_prove_held, vault_seal, vault_wipe } from "./kernel/anexomail_desk_kernel.js";
import { realDeps } from "../signin_passkey";
import { DESK_SESSION_KEY } from "./desk_pure";
import { LOOKUP_PATH, parseLookupView, UNAVAILABLE, type LookupState } from "./desk_lookup_pure";
import { parseCard, parseHead, parseMailbox, parsePast, type Card, type Mailbox, type Past, type View } from "./desk_keycopy_pure";
import { parseKeyView, parsePrev, UNAVAILABLE as KEYLOG_UNAVAILABLE, wanted, type KeyLogView } from "./desk_keylog_pure";

export const DESK_PIN_KEY = "anexo.desk.kernelpin";
export const DESK_PQ_PIN_KEY = "anexo.desk.kernelpin.pq";
export class DeskRefused extends Error {}
export type DeskAnswer = { status: number; json: unknown };

let ready: Promise<unknown> | null = null;
let pinned: string | null = null;
let pinnedPq = "";
const hex = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
const nowS = () => Math.floor(Date.now() / 1000);
const read = (k: string) => { try { return window.localStorage.getItem(k); } catch { return null; } };

/** The Desk public key: pinned on first sight; a different key later is REFUSED (a swapped server cannot pass). */
async function pin(): Promise<string> {
  if (pinned) return pinned;
  const r = await realDeps().fetch("/desk/v1/key", { method: "GET", cache: "no-store", credentials: "same-origin" });
  if (r.status !== 200) throw new DeskRefused("desk_key_unavailable");
  const k = (await r.json()) as { pub?: string; alg?: string; aud?: string; pq?: { alg?: string; pub?: string } };
  if (k.alg !== "ed25519" || k.aud !== "desk" || typeof k.pub !== "string" || !/^[0-9a-f]{64}$/.test(k.pub)) throw new DeskRefused("desk_key_bad");
  const old = read(DESK_PIN_KEY);
  if (old && old !== k.pub) throw new DeskRefused("desk_key_changed");
  if (!old) { try { window.localStorage.setItem(DESK_PIN_KEY, k.pub); } catch { /* storage blocked: pinned for this tab only */ } }
  // B12 step E: the post-quantum (ML-DSA-65) key is pinned the same way: first sight is kept, a different key later is REFUSED. A Desk that stops offering it keeps the old pin,
  // so the key log check then demands the post-quantum half and refuses a head without it (no silent downgrade).
  const oldQ = read(DESK_PQ_PIN_KEY) ?? "";
  if (k.pq && k.pq.alg === "ml-dsa-65" && typeof k.pq.pub === "string" && /^[0-9a-f]{3904}$/.test(k.pq.pub)) {
    if (oldQ && oldQ !== k.pq.pub) throw new DeskRefused("desk_key_changed");
    if (!oldQ) { try { window.localStorage.setItem(DESK_PQ_PIN_KEY, k.pq.pub); } catch { /* storage blocked: pinned for this tab only */ } }
    pinnedPq = k.pq.pub;
  } else pinnedPq = oldQ;
  pinned = k.pub; return pinned;
}

/** One sealed round trip: returns what the server said (status + envelope text) plus the nonce and pinned key this call used. NOTHING is trusted here; callers verify in the kernel. */
async function sealedFetch(method: "GET" | "POST", path: string, body?: unknown): Promise<{ status: number; text: string; nonce: string; pub: string }> {
  await (ready ??= init());
  const pub = await pin();
  const nonce = hex(crypto.getRandomValues(new Uint8Array(16))), ts = nowS();
  const b = body === undefined ? "" : JSON.stringify(body);
  const headers: Record<string, string> = { "x-desk-nonce": nonce };
  const token = read(DESK_SESSION_KEY);
  if (token) {
    const h = JSON.parse(request_headers(token, method, path, nonce, ts, b)) as { ts: number; mac: string };
    headers["x-desk-ts"] = String(h.ts); headers["x-desk-mac"] = h.mac; headers.authorization = `Bearer ${token}`;
    // B13 T4f: the literal RFC 9421 headers (Content-Digest, Signature-Input, Signature) built by the kernel; the old MAC above STAYS until both ends are proven
    const s = JSON.parse(signature_headers(token, method, path, "application/json", nonce, ts, b)) as Record<string, string>;
    headers["signature-input"] = s["signature-input"]; headers["signature"] = s["signature"]; if (s["content-digest"]) headers["content-digest"] = s["content-digest"];
  }
  if (b) headers["content-type"] = "application/json";
  const r = await realDeps().fetch(path, { method, headers, body: b || undefined, cache: "no-store", credentials: "same-origin" });
  return { status: r.status, text: await r.text(), nonce, pub };
}

export async function deskCall(method: "GET" | "POST", path: string, body?: unknown): Promise<DeskAnswer> {
  const { status, text, nonce, pub } = await sealedFetch(method, path, body);
  let verified: string;
  try { verified = verify_answer(pub, method, path, nonce, nowS(), text); }
  catch (e) { throw new DeskRefused(e instanceof Error ? e.message : String(e)); }
  return { status, json: JSON.parse(verified) as unknown };
}

/** D5a-5 (phase 1i): the customer lookup. The kernel's lookup_view is the ONLY door to a screen: fresh (15 s), this request id, this company, signature, path, nonce.
 *  ANY doubt (network error, 503, stale, replayed, other request, malformed) returns {state:"unavailable"}; nothing from an earlier call is ever returned or kept. */
export async function deskLookup(company: string, reason: string, fields: string[], requestId: string): Promise<LookupState> {
  try {
    const { status, text, nonce, pub } = await sealedFetch("POST", LOOKUP_PATH, { company_ref: company, reason, fields });
    return parseLookupView(lookup_view(pub, nonce, nowS(), requestId, company, status, text));
  } catch { return UNAVAILABLE; }
}

export const KEYLOG_PREV_KEY = "anexo.desk.keylog.head";
/** B12 part 3 (BL-48 Key Transparency): check the company key log IN THIS BROWSER. Every answer of the three signed doors is first verified by the kernel (deskCall), then the kernel's key_log_view checks the Ed25519 signed head,
 *  every RFC 9162 inclusion proof against the SIGNED root, and (against the head this browser saw last) the consistency proof, so the log can grow but never shrink, fork or rewrite. Any doubt = unavailable; nothing is kept unless verified. */
export async function deskKeyLog(): Promise<KeyLogView> {
  try {
    await (ready ??= init());
    const pub = await pin();
    const st = await deskCall("POST", "/desk/v1/keys/state");
    if (st.status === 403) return { state: "forbidden" };
    const sg = (st.json as { signed?: { state?: string; tree_size?: number } } | null)?.signed;
    if (st.status !== 200 || !sg) return KEYLOG_UNAVAILABLE;
    if (sg.state === "none") return parseKeyView(key_log_view(pub, pinnedPq, JSON.stringify(sg), "[]", "", ""));
    const size = typeof sg.tree_size === "number" ? sg.tree_size : 0;
    const nos = wanted(size); if (!nos.length) return KEYLOG_UNAVAILABLE;
    const incs: unknown[] = [];
    for (let i = 0; i < nos.length; i += 8) {
      const part = await Promise.all(nos.slice(i, i + 8).map((n) => deskCall("POST", "/desk/v1/keys/inclusion", { leaf_no: n, size })));
      for (const r of part) { if (r.status !== 200) return KEYLOG_UNAVAILABLE; incs.push(r.json); }
    }
    let saved: string | null = null; try { saved = window.localStorage.getItem(KEYLOG_PREV_KEY); } catch { /* storage blocked: no past to compare */ }
    const prev = parsePrev(saved); let cons = "";
    if (prev) { const ps = (JSON.parse(prev) as { size: number }).size; if (ps < size) { const c = await deskCall("POST", "/desk/v1/keys/consistency", { old: ps, new: size }); if (c.status !== 200) return KEYLOG_UNAVAILABLE; cons = JSON.stringify(c.json); } }
    const v = parseKeyView(key_log_view(pub, pinnedPq, JSON.stringify(sg), JSON.stringify(incs), prev, cons));
    if (v.state === "verified") { try { window.localStorage.setItem(KEYLOG_PREV_KEY, JSON.stringify({ size: v.size, root_b64: v.root_b64 })); } catch { /* storage blocked */ } }
    return v;
  } catch { return KEYLOG_UNAVAILABLE; }
}

export const KEYCOPY_PATH = "/desk/v1/vault/keycopy", KEYCOPY_HEAD_KEY = "anexo.hub.keycopy.head";
/** awam K11.1 LV-13: the attachment key copy card. The answer is first verified by deskCall, then the kernel's key_copy_view demands Ed25519 AND ML-DSA-65 over the same bytes, both fingerprints of the exact database text and the RFC 9162 proof
 *  that the ledger this browser saw last is the beginning of today's. Only a verified head is remembered. Any doubt = refused or unavailable, never a number. days 0 = now, 1..399 = a look back. */
async function keyCopyRaw(days: number): Promise<{ state: "locked" } | { state: "ok"; raw: unknown } | { state: "unavailable" }> {
  try {
    const head = days > 0 ? null : parseHead(read(KEYCOPY_HEAD_KEY));
    const r = await deskCall("POST", KEYCOPY_PATH, days > 0 ? { days_back: days } : { seen: head?.size ?? 0 });
    if (r.status === 423) return { state: "locked" };
    const signed = (r.json as { signed?: unknown } | null)?.signed; if (r.status !== 200 || !signed) return { state: "unavailable" };
    return { state: "ok", raw: JSON.parse(key_copy_view(await pin(), pinnedPq, nowS(), days, JSON.stringify(signed), head ? JSON.stringify(head) : "")) as unknown };
  } catch { return { state: "unavailable" }; }
}
export async function deskKeyCopy(): Promise<View<Card>> {
  const a = await keyCopyRaw(0); if (a.state !== "ok") return { state: a.state };
  const v = parseCard(a.raw);
  if (v.state === "verified" && v.v.ledgerOk) { try { window.localStorage.setItem(KEYCOPY_HEAD_KEY, JSON.stringify({ size: v.v.checkpoint.size, root256: v.v.checkpoint.root256 })); } catch { /* storage blocked: nothing to compare next time */ } }
  return v;
}
export async function deskKeyCopyPast(days: number): Promise<View<Past>> { const a = await keyCopyRaw(days); return a.state === "ok" ? parsePast(a.raw) : { state: a.state }; }
/** The security@anexomail.com folder (SQL E283): the same signed door, method mailbox; the kernel's key_copy_mailbox demands both signatures and both fingerprints. */
export async function deskKeyCopyMailbox(): Promise<View<Mailbox>> {
  try {
    const r = await deskCall("POST", KEYCOPY_PATH, { mailbox: true });
    if (r.status === 423) return { state: "locked" };
    const signed = (r.json as { signed?: unknown } | null)?.signed; if (r.status !== 200 || !signed) return { state: "unavailable" };
    return parseMailbox(JSON.parse(key_copy_mailbox(await pin(), pinnedPq, nowS(), JSON.stringify(signed))) as unknown);
  } catch { return { state: "unavailable" }; }
}
/** Only after a refusal and only by the Chairman's own press: forget the old head and start from the ledger of now. */
export function forgetKeyCopyHead(): void { try { window.localStorage.removeItem(KEYCOPY_HEAD_KEY); } catch { /* storage blocked */ } }
/** Both fingerprints of a text, worked out by the kernel in this browser. */
export async function keyCopyFingerprints(text: string): Promise<{ sha256: string; sha512: string }> { await (ready ??= init()); return JSON.parse(key_copy_fingerprints(text)) as { sha256: string; sha512: string }; }

/** Plain words for a refused answer (no technology words on screen). */
export function refusedMessage(code: string): string {
  if (code === "stale_answer") return "Your device clock looks wrong. Set the time automatically and try again.";
  if (code === "desk_key_changed") return "The Desk's identity changed. Stop and tell the Chairman before signing in.";
  if (code === "desk_key_unavailable") return "The Desk is not ready on the server yet.";
  return "The answer from the server could not be trusted, so it was not shown.";
}

/** B12 sealed vault: the kernel's vault functions (key made, sealed, opened and held ONLY inside the kernel; JS never gets the secret). */
export async function vaultKernel() { await (ready ??= init()); return { vault_make, vault_seal, vault_open, vault_prove_held, vault_wipe, vault_pq_public, vault_pq_sign_unlock, vault_pq_sign_pop }; }
