// SV-3 SECURITY VAULT LOCK, browser part (1 Dec 2026). Every call goes through deskCall (kernel RFC 9421 HMAC-SHA-512 under /desk/v1/vault/, answers verified in the Rule 52 kernel). No raw fetch.
// Unlock = ONE touch that gives TWO signatures over the same one-time challenge: the WebAuthn hardware assertion (classical) AND an ML-DSA-65 signature made in the kernel from the passkey PRF (post-quantum). The server needs both.
// LAYERS NOTE: the ML-DSA seed is software-derived from the PRF at every touch and never stored or sent; only the 1952-byte public key is registered.
import { deskCall, vaultKernel } from "./desk_kernel";
import { b64u, fromHex, RP_ID, saltFor } from "./desk_vault_pure";
import { tap, VaultWord } from "./desk_vault";

export { clampLeft, lockSay, parseStatus, type LockStatus } from "./desk_vault_lock_pure";
import { clampLeft, parseStatus, type LockStatus } from "./desk_vault_lock_pure";
async function call(path: string, body: unknown) { const a = await deskCall("POST", "/desk/v1/vault/" + (path === "challenge" || path === "unlock" ? "" : "lock/") + path, body); return { status: a.status, j: (a.json ?? {}) as Record<string, unknown> }; }
export async function lockStatus(): Promise<LockStatus> { try { const r = await call("status", {}); return parseStatus(r.status, r.j); } catch { return { kind: "error" }; } }
export async function lockNow(reason: "user" | "hidden"): Promise<void> { try { await call("lock", { reason }); } catch { /* the server also closes at 5 minutes */ } }
/** INSIDE the open vault: stop the 5 minute timer (up to 12 hours after it opened, no new touch). Returns the seconds left. */
export async function keepOpenNow(): Promise<number> { const r = await call("keep", {}); if (r.status !== 200) throw new VaultWord(String(r.j.outcome ?? r.j.error ?? "refused")); return clampLeft(r.j.seconds_left, 43200); }
/** Register the ML-DSA-65 public key: one touch (burned), the key is derived in the kernel from that passkey's PRF, proof of possession signed. */
export async function registerPq(credHex: string): Promise<void> {
  const k = await vaultKernel(); const t = await tap(credHex); const salt = await saltFor(credHex);
  const pub = k.vault_pq_public(t.prf, salt); const pop = k.vault_pq_sign_pop(t.prf, salt, t.touch);
  const r = await call("pq-register", { touch: t.touch, pq_public: pub, pop });
  if (r.status !== 200) throw new VaultWord(String(r.j.outcome ?? r.j.error ?? "refused"));
}
/** Unlock: one touch, two signatures. Returns the seconds left (<= 300, or <= 43200 with keep = the option that stops the 5 minute timer). */
export async function unlockVault(credHex: string, keep = false): Promise<number> {
  const k = await vaultKernel(); const salt = await saltFor(credHex);
  const c = await call("challenge", { purpose: "assert" }); if (c.status !== 200) throw new VaultWord(String(c.j.outcome ?? "refused"));
  const ch = String(c.j.challenge); let cr: PublicKeyCredential | null;
  try { cr = (await navigator.credentials.get({ publicKey: { challenge: fromHex(ch), rpId: RP_ID, allowCredentials: [{ type: "public-key", id: fromHex(credHex) }], userVerification: "required", timeout: 60000,
    extensions: { prf: { eval: { first: fromHex(salt) } } } as AuthenticationExtensionsClientInputs } })) as PublicKeyCredential | null; } catch { throw new VaultWord("cancelled"); }
  if (!cr) throw new VaultWord("cancelled");
  const r = cr.response as AuthenticatorAssertionResponse;
  const prf = (cr.getClientExtensionResults() as { prf?: { results?: { first?: ArrayBuffer } } }).prf?.results?.first; if (!prf || prf.byteLength !== 32) throw new VaultWord("prf_missing");
  const pq_sig = k.vault_pq_sign_unlock(b64u(prf), salt, ch);
  const u = await call("unlock", { challenge: ch, credential_id: b64u(cr.rawId), client_data_json: b64u(r.clientDataJSON), authenticator_data: b64u(r.authenticatorData), signature: b64u(r.signature), pq_sig, keep });
  if (u.status !== 200) throw new VaultWord(String(u.j.outcome ?? u.j.error ?? "refused"));
  return clampLeft(u.j.seconds_left, keep ? 43200 : 300);
}
/** Switch "a device-bound (DBSC) session is required to open the vault" on or off: one touch. */
export async function setDbscRule(credHex: string, require: boolean): Promise<void> {
  const t = await tap(credHex); const r = await call("policy", { touch: t.touch, require_dbsc: require });
  if (r.status !== 200) throw new VaultWord(String(r.j.outcome ?? r.j.error ?? "refused"));
}
