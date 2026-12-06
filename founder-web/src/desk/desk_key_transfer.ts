// BL-R3A0-MIGRATE MIG-4 (SIDE: ADMIN DESK (RESOLUTION HUB)), browser part of the key transfer: the four signed doors /desk/v1/vault/transfer/* and the WebAuthn create on the new address.
// Every call goes through deskCall (kernel RFC 9421 HMAC-SHA-512 under /desk/v1/vault/; the answer is checked by the kernel: Ed25519 AND ML-DSA-65). No raw fetch here.
import { deskCall } from "./desk_kernel";
import { route } from "./desk_cards";
import { HUB_HOST } from "./desk_host_pure";
import { tap, VaultWord } from "./desk_vault";
import { b64u, fromHex } from "./desk_vault_pure";
import { clearStash, isFinishHost, parseStatus, readSecret, stash, transferTarget, unstash, type TransferStatus } from "./desk_key_transfer_pure";

async function door(path: string, body: unknown): Promise<Record<string, unknown>> {
  const a = await deskCall("POST", "/desk/v1/vault/" + path, body);
  const j = (a.json ?? {}) as Record<string, unknown>;
  if (a.status >= 400) throw new VaultWord(String(j.outcome ?? j.error ?? "refused"));
  return j;
}
const store = (): Storage | null => { try { return window.sessionStorage; } catch { return null; } };

/** The link of a started transfer is kept in memory only (this tab, never stored), so a re-drawn screen can still show Copy link. */
let mem: { link: string; expiresAt: string } | null = null;
export function startedLink(): { link: string; expiresAt: string } | null { if (mem && Date.parse(mem.expiresAt) <= Date.now()) mem = null; return mem; }

export async function transferStatus(): Promise<TransferStatus | null> { try { return parseStatus(await door("transfer/status", {})); } catch { return null; } }

/** On the address he is signed in at: one fresh touch of his key, then the one-time grant for the new address. */
export async function startTransfer(credHex: string): Promise<{ link: string; expiresAt: string }> {
  const to = transferTarget(HUB_HOST); if (!to) throw new VaultWord("same_host");
  const t = await tap(credHex);
  const j = await door("transfer/start", { touch: t.touch, to });
  if (j.outcome !== "ok" || typeof j.link !== "string" || typeof j.expires_at !== "string" || !readSecret(j.link.slice(j.link.indexOf("#")))) throw new VaultWord(String(j.outcome === "ok" ? "refused" : j.outcome ?? "refused"));
  mem = { link: j.link, expiresAt: j.expires_at };
  return mem;
}
export async function cancelTransfer(): Promise<void> { await door("transfer/cancel", {}); mem = null; }

/** The secret kept for this tab, if this page is the address where a transfer is finished. */
export function pendingSecret(): string | null { const s = store(); return s && isFinishHost(HUB_HOST) ? unstash(s, Date.now()) : null; }
export function dropSecret(): void { const s = store(); if (s) clearStash(s); }

/** On the new address: make the key here (WebAuthn create bound to THIS address) and bind it through the grant. */
export async function enrolHere(secret: string): Promise<void> {
  const ch = String((await door("challenge", { purpose: "register" })).challenge ?? "");
  let c: PublicKeyCredential | null;
  try {
    c = (await navigator.credentials.create({ publicKey: { rp: { id: HUB_HOST, name: "Anexomail Command Center OS" }, user: { id: crypto.getRandomValues(new Uint8Array(16)), name: "resolutionhub@anexomail.com", displayName: "Command Head" }, challenge: fromHex(ch),
      pubKeyCredParams: [{ type: "public-key", alg: -7 }], authenticatorSelection: { userVerification: "required", residentKey: "preferred" }, attestation: "none", timeout: 120000,
      extensions: { prf: {} } as AuthenticationExtensionsClientInputs } })) as PublicKeyCredential | null;
  } catch { throw new VaultWord("cancelled"); }
  if (!c) throw new VaultWord("cancelled");
  const r = c.response as AuthenticatorAttestationResponse;
  const prf = ((c.getClientExtensionResults() as { prf?: { enabled?: boolean } }).prf?.enabled) === true;
  const spki = r.getPublicKey(); if (!spki) throw new VaultWord("pk_bad_key");
  const j = await door("transfer/enrol", { secret, challenge: ch, credential_id: b64u(c.rawId), client_data_json: b64u(r.clientDataJSON), authenticator_data: b64u(r.getAuthenticatorData()), public_key_spki: b64u(spki), prf, label: "Security key 1" });
  if (j.outcome !== "ok") throw new VaultWord(String(j.outcome ?? "refused"));
  dropSecret();
}

/** At page load (main.tsx): take the secret out of the address bar into this tab's session store, then bring a signed-in Chairman to the Security Vault page where the transfer is finished. */
export function bootTransfer(): void {
  const s = store(); if (!s || !isFinishHost(HUB_HOST)) return;
  const sec = readSecret(window.location.hash);
  if (sec) { stash(s, sec, Date.now()); try { window.history.replaceState(null, "", window.location.pathname + window.location.search); } catch { /* the address bar keeps the fragment; the secret still never leaves the browser */ } }
  const path = window.location.pathname.replace(/\/+$/, "") || "/";
  if (unstash(s, Date.now()) && (path === "/" || path === "/dashboard")) window.location.replace(route("security"));
}
