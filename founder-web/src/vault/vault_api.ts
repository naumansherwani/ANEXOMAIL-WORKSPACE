// FV4 FOUNDER SECURITY VAULT, browser part. WebAuthn (create + get with the PRF extension) and the /founder/v1/vault/* doors through the founder API layer (signed writes, kernel RPC where available: no raw fetch here).
// The secret key is made, sealed, opened and held ONLY inside the founder kernel (vault@1); this file only moves ciphertext, public data and PRF outputs.
import { post } from "../api";
import { vaultCall, vaultSeed } from "../kernel";
import { b64u, fromHex, LOCAL, parseState, rpId, saltFor, say, USER_ID, type Folder, type Pk } from "./vault_pure";

export class VaultWord extends Error { constructor(public word: string) { super(word); } }
async function door(path: string, body: unknown): Promise<Record<string, unknown>> {
  const r = await post("/founder/v1/vault/" + path, body);
  const raw = (r.body ?? {}) as Record<string, unknown>;
  const j = (r.status >= 400 && raw.data && typeof raw.data === "object" ? raw.data : raw) as Record<string, unknown>; // a refusal is a signed envelope that the API layer does not unwrap
  if (r.status >= 400) throw new VaultWord(String(j.outcome ?? j.error ?? "refused"));
  return j;
}
const kern = async (op: Record<string, unknown>) => { const r = await vaultCall(op); if (!r.ok) throw new VaultWord(r.word); return r.data; };
const seeded = async (op: Record<string, unknown>) => { const s = await vaultSeed(); if (!s.ok) throw new VaultWord(s.word); return kern(op); };

/** The folder state, or the REAL reason it could not be read (never a guess about the account). */
export async function loadFolder(): Promise<{ ok: true; folder: Folder } | { ok: false; why: string }> {
  try { const f = parseState(await door("state", { label: LOCAL })); return f ? { ok: true, folder: f } : { ok: false, why: "The server answered something this screen does not understand." }; }
  catch (e) { return { ok: false, why: e instanceof VaultWord ? say(e.word) : e instanceof Error && e.message ? e.message : "The request failed." }; }
}
async function challenge(purpose: "register" | "assert"): Promise<string> { return String((await door("challenge", { purpose })).challenge); }

export type Where = "phone" | "computer" | "any";
export async function registerPasskey(label: string, existing: Pk[], where: Where = "any"): Promise<void> {
  const ch = await challenge("register");
  let c: PublicKeyCredential | null;
  try {
    c = (await navigator.credentials.create({ publicKey: { rp: { id: rpId(), name: "Anexomail Founder" }, user: { id: crypto.getRandomValues(new Uint8Array(16)), name: "founder@" + rpId(), displayName: "Founder" }, challenge: fromHex(ch),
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

/** One tap = one verified touch (and, when `credHex` is given, the PRF output of that key for its fixed salt). Without `credHex` any registered key may answer (to open the folder). */
export async function tap(credHex?: string): Promise<{ touch: number; prf: string }> {
  const ch = await challenge("assert");
  let c: PublicKeyCredential | null;
  try {
    c = (await navigator.credentials.get({ publicKey: { challenge: fromHex(ch), rpId: rpId(), userVerification: "required", timeout: 60000,
      allowCredentials: credHex ? [{ type: "public-key", id: fromHex(credHex) }] : [],
      ...(credHex ? { extensions: { prf: { eval: { first: fromHex(await saltFor(credHex)) } } } as AuthenticationExtensionsClientInputs } : {}) } })) as PublicKeyCredential | null;
  } catch { throw new VaultWord("cancelled"); }
  if (!c) throw new VaultWord("cancelled");
  const r = c.response as AuthenticatorAssertionResponse;
  let prf = "";
  if (credHex) { const out = (c.getClientExtensionResults() as { prf?: { results?: { first?: ArrayBuffer } } }).prf?.results?.first; if (!out || out.byteLength !== 32) throw new VaultWord("prf_missing"); prf = b64u(out); }
  const j = await door("touch", { challenge: ch, credential_id: b64u(c.rawId), client_data_json: b64u(r.clientDataJSON), authenticator_data: b64u(r.authenticatorData), signature: b64u(r.signature) });
  return { touch: Number(j.touch), prf };
}

/** Open the Security folder (database lock) with one fresh touch. Opens for five minutes. */
export async function openFolder(): Promise<void> { const t = await tap(); await door("unlock", { touch: t.touch }); }
export async function closeFolder(): Promise<void> { try { await kern({ op: "wipe" }); } catch { /* kernel not running: nothing held */ } try { await door("lock", {}); } catch { /* already locked */ } }

/** The create ceremony as a resumable machine: the made key stays INSIDE the kernel between taps; a retry never makes a second key. */
export type Ctx = { fingerprint?: string; certB64?: string; certSha?: string; a?: { cred: string; prf: string }; published?: boolean; body?: Record<string, unknown> };
const pinKey = "anexo.fvault.pin.v1";
const note = (o: { sha?: string; version?: number }) => { try { const p = JSON.parse(window.localStorage.getItem(pinKey) || "{}"); window.localStorage.setItem(pinKey, JSON.stringify({ ...p, ...o })); } catch { /* per-viewer convenience only */ } };
const noted = (): { sha?: string; version?: number } => { try { return JSON.parse(window.localStorage.getItem(pinKey) || "{}"); } catch { return {}; } };
export async function runCeremony(pks: Pk[], version: number, ctx: Ctx, say: (t: string) => void): Promise<Ctx> {
  const two = pks.filter((p) => p.prf).slice(0, 2); if (two.length < 2) throw new VaultWord("needs_two_credentials");
  if (!ctx.fingerprint) { say("Making the key in this browser (a few seconds)…"); const m = (await seeded({ op: "make", user_id: USER_ID })) as { fingerprint: string; cert_b64: string; cert_sha256: string }; ctx.fingerprint = m.fingerprint; ctx.certB64 = m.cert_b64; ctx.certSha = m.cert_sha256; }
  if (!ctx.published) {   // FV9 (copy of the Desk step): the PUBLIC certificate goes into the key log behind the first touch; a retry never publishes twice, and a key already published for this address is refused with its own word
    say("Touch the first key.");
    const t = await tap(two[0].cred); ctx.a = { cred: two[0].cred, prf: t.prf };
    say("Publishing the public certificate…");
    try { await door("publish", { touch: t.touch, local: LOCAL, fingerprint: ctx.fingerprint, cert: ctx.certB64 }); } catch (e) { if (!(e instanceof VaultWord) || e.word !== "already_published") throw e; throw new VaultWord("already_published"); }
    ctx.published = true;
  }
  if (!ctx.body) {
    say("Touch the second key.");
    const t = await tap(two[1].cred); const a = ctx.a;
    const creds = [{ cred: a.cred, prf: a.prf, salt: await saltFor(a.cred) }, { cred: two[1].cred, prf: t.prf, salt: await saltFor(two[1].cred) }];
    const sealed = await seeded({ op: "seal", label: LOCAL, version, cert_sha256: ctx.certSha, creds });
    ctx.body = { touch: t.touch, ...sealed };
  }
  say("Saving the sealed vault…");
  await door("put", ctx.body);
  note({ sha: ctx.certSha, version });
  await kern({ op: "wipe" });
  return ctx;
}
/** The sealed ciphertext as a file the owner can keep offline (it opens only with his keys). */
export function backupText(ctx: Ctx): string { const b = { ...(ctx.body ?? {}) } as Record<string, unknown>; delete b.touch; return JSON.stringify({ kind: "anexomail-founder-security-vault", fingerprint: ctx.fingerprint, ...b }); }

/** Open the vault with ONE key: one fresh touch + its PRF; the kernel builds the AAD itself, refuses a rollback and a certificate other than the one this browser made. */
export async function unlock(credHex: string): Promise<string> {
  const t = await tap(credHex);
  const v = await door("open", { touch: t.touch, label: LOCAL });
  const n = noted();
  const r = await kern({ op: "open", label: LOCAL, vault: v, cred: credHex, prf: t.prf, min_version: n.version ?? 0, ...(n.sha ? { pin_cert_sha256: n.sha } : {}) });
  return String(r.fingerprint);
}
export async function proveHeld(): Promise<string> { return String((await kern({ op: "prove" })).fingerprint ?? ""); }
export async function wipeKernel(): Promise<void> { try { await kern({ op: "wipe" }); } catch { /* nothing held */ } }
export async function publicCert(): Promise<{ fingerprint: string; sha: string; cert: string } | null> { try { const j = await door("cert", { label: LOCAL }); return { fingerprint: String(j.fingerprint), sha: String(j.cert_sha256), cert: String(j.cert) }; } catch { return null; } }
