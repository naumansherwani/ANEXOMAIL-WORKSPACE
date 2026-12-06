// B12 SEALED VAULT, browser part: WebAuthn (create + get with the PRF extension) and the six signed doors. Every call goes through deskCall (kernel RFC 9421 HMAC-SHA-512 under /desk/v1/vault/, sealed answers verified in the kernel). No raw fetch here.
import { deskCall, vaultKernel } from "./desk_kernel";
import { b64u, fromHex, LOCAL, parseState, RP_ID, saltFor, toHex, unb64u, USER_ID, type Pk, type VaultState } from "./desk_vault_pure";

export class VaultWord extends Error { constructor(public word: string) { super(word); } }
async function door(path: string, body: unknown): Promise<Record<string, unknown>> {
  const a = await deskCall("POST", "/desk/v1/vault/" + path, body);
  const j = (a.json ?? {}) as Record<string, unknown>;
  if (a.status >= 400) throw new VaultWord(String(j.outcome ?? j.error ?? "refused"));
  return j;
}
export async function loadState(): Promise<{ passkeys: Pk[]; vault: VaultState } | null> { try { return parseState(await door("state", { local: LOCAL })); } catch { return null; } }
async function challenge(purpose: "register" | "assert"): Promise<string> { const j = await door("challenge", { purpose }); return String(j.challenge); }

export type Where = "phone" | "computer" | "any";
export async function registerPasskey(label: string, existing: Pk[], where: Where = "any"): Promise<void> {
  const ch = await challenge("register");
  let c: PublicKeyCredential | null;
  try {
    c = (await navigator.credentials.create({ publicKey: { rp: { id: RP_ID, name: "Anexomail Command Center OS" }, user: { id: crypto.getRandomValues(new Uint8Array(16)), name: "resolutionhub@anexomail.com", displayName: "Command Head" }, challenge: fromHex(ch),
      pubKeyCredParams: [{ type: "public-key", alg: -7 }], authenticatorSelection: { userVerification: "required", residentKey: "preferred" }, attestation: "none", timeout: 120000,
      ...(where === "any" ? {} : { hints: where === "phone" ? ["hybrid"] : ["client-device"] }),
      excludeCredentials: existing.map((p) => ({ type: "public-key" as const, id: fromHex(p.cred) })), extensions: { prf: {} } as AuthenticationExtensionsClientInputs } })) as PublicKeyCredential | null;
  } catch { throw new VaultWord("cancelled"); }
  if (!c) throw new VaultWord("cancelled");
  const r = c.response as AuthenticatorAttestationResponse;
  const prf = ((c.getClientExtensionResults() as { prf?: { enabled?: boolean } }).prf?.enabled) === true;
  const spki = r.getPublicKey(); if (!spki) throw new VaultWord("pk_bad_key");
  await door("passkey-register", { challenge: ch, credential_id: b64u(c.rawId), client_data_json: b64u(r.clientDataJSON), authenticator_data: b64u(r.getAuthenticatorData()), public_key_spki: b64u(spki), prf, label: label.slice(0, 60) });
  if (!prf) throw new VaultWord("prf_missing");
}

/** One tap = one verified touch AND the PRF output of that key (input = the key's fixed salt). */
export async function tap(credHex: string): Promise<{ touch: number; prf: string }> {
  const ch = await challenge("assert"); const salt = await saltFor(credHex);
  let c: PublicKeyCredential | null;
  try { c = (await navigator.credentials.get({ publicKey: { challenge: fromHex(ch), rpId: RP_ID, allowCredentials: [{ type: "public-key", id: fromHex(credHex) }], userVerification: "required", timeout: 60000,
    extensions: { prf: { eval: { first: fromHex(salt) } } } as AuthenticationExtensionsClientInputs } })) as PublicKeyCredential | null; } catch { throw new VaultWord("cancelled"); }
  if (!c) throw new VaultWord("cancelled");
  const r = c.response as AuthenticatorAssertionResponse;
  const out = (c.getClientExtensionResults() as { prf?: { results?: { first?: ArrayBuffer } } }).prf?.results?.first;
  if (!out || out.byteLength !== 32) throw new VaultWord("prf_missing");
  const j = await door("touch", { challenge: ch, credential_id: b64u(c.rawId), client_data_json: b64u(r.clientDataJSON), authenticator_data: b64u(r.authenticatorData), signature: b64u(r.signature) });
  return { touch: Number(j.touch), prf: b64u(out) };
}

/** The create ceremony as a resumable machine: the made key stays INSIDE the kernel between taps; a retry never makes a second key. */
export type Ctx = { fingerprint?: string; certB64?: string; certSha?: string; a?: { cred: string; prf: string }; published?: boolean; body?: Record<string, unknown>; saved?: boolean };
export async function runCeremony(pks: Pk[], version: number, ctx: Ctx, say: (t: string) => void): Promise<Ctx> {
  const k = await vaultKernel(); const two = pks.filter((p) => p.prf).slice(0, 2); if (two.length < 2) throw new VaultWord("needs_two_credentials");
  if (!ctx.fingerprint) { say("Making the key in this browser (a few seconds)…"); const m = JSON.parse(k.vault_make(USER_ID)) as { fingerprint: string; cert_b64: string; cert_sha256: string }; ctx.fingerprint = m.fingerprint; ctx.certB64 = m.cert_b64; ctx.certSha = m.cert_sha256; }
  if (!ctx.published) {
    say("Touch the first key.");
    const t = await tap(two[0].cred); ctx.a = { cred: two[0].cred, prf: t.prf };
    say("Publishing the public certificate…");
    try { await door("publish", { touch: t.touch, local: LOCAL, fingerprint: ctx.fingerprint, cert: ctx.certB64 }); } catch (e) { if (!(e instanceof VaultWord) || e.word !== "already_published") throw e; throw new VaultWord("already_published"); }
    ctx.published = true;
  }
  if (!ctx.body) {
    say("Touch the second key.");
    const t = await tap(two[1].cred);
    const a = ctx.a!; const creds = [{ cred: a.cred, prf: a.prf, salt: await saltFor(a.cred) }, { cred: two[1].cred, prf: t.prf, salt: await saltFor(two[1].cred) }];
    ctx.body = { touch: t.touch, ...JSON.parse(k.vault_seal(LOCAL, version, ctx.certSha!, JSON.stringify(creds))) };
  }
  say("Saving the sealed vault…");
  await door("put", ctx.body);
  k.vault_wipe();
  return ctx;
}
/** The sealed ciphertext as a file the owner can keep offline (it opens only with his keys). */
export function backupText(ctx: Ctx): string { const b = { ...(ctx.body ?? {}) } as Record<string, unknown>; delete b.touch; return JSON.stringify({ kind: "anexomail-security-vault", fingerprint: ctx.fingerprint, ...b }); }

export async function unlock(credHex: string): Promise<string> {
  const k = await vaultKernel();
  const t = await tap(credHex);
  const v = await door("open", { touch: t.touch, local: LOCAL });
  return k.vault_open(JSON.stringify(v), credHex, t.prf);
}
export async function proveHeld(): Promise<string> { return (await vaultKernel()).vault_prove_held(); }
export async function lock(): Promise<void> { (await vaultKernel()).vault_wipe(); }
export const _t = { toHex, unb64u };
