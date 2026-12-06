// BL-R3A0-MIGRATE MIG-4d part 3: NEW VAULT ON THE NEW ADDRESS, browser part. Three signed doors (renew/status, renew/history, renew) plus the existing put door.
// Every call goes through deskCall (kernel RFC 9421 HMAC-SHA-512 under /desk/v1/vault/, answers verified Ed25519 AND ML-DSA-65 in the kernel). No raw fetch here.
// The new key is made INSIDE the Rust kernel and stays there between the two touches; a retry in the same tab never makes a second key.
import { deskCall, vaultKernel } from "./desk_kernel";
import { LOCAL, USER_ID, saltFor, type Pk } from "./desk_vault_pure";
import { tap, VaultWord } from "./desk_vault";
import { parseHistory, parseRenewStatus, type RenewHistory, type RenewStatus } from "./desk_vault_renew_pure";

async function door(path: string, body: unknown): Promise<Record<string, unknown>> {
  const a = await deskCall("POST", "/desk/v1/vault/" + path, body);
  const j = (a.json ?? {}) as Record<string, unknown>;
  if (a.status >= 400) throw new VaultWord(String(j.outcome ?? j.error ?? "refused"));
  return j;
}
export async function loadRenewStatus(): Promise<RenewStatus | null> { try { return parseRenewStatus(await door("renew/status", { local: LOCAL })); } catch { return null; } }
export async function loadRenewHistory(): Promise<RenewHistory | null> { try { return parseHistory(await door("renew/history", { local: LOCAL })); } catch { return null; } }

export type RenewCtx = { fingerprint?: string; certB64?: string; certSha?: string; a?: { cred: string; prf: string }; renewed?: boolean; proved?: boolean; body?: Record<string, unknown> };

/** The renewal as a resumable machine: make (kernel) -> touch 1 = renew door (rotate in the key log) -> touch 2 = seal (kernel) -> put -> VERIFY (status must say openable). */
export async function runRenew(pks: Pk[], version: number, ctx: RenewCtx, onStep: (c: RenewCtx) => void): Promise<RenewCtx> {
  const k = await vaultKernel();
  // BL-R3A0-MIGRATE: the stored PRF flag of a key added by the key transfer can read false although the key answers PRF at a touch (the browser did not report it at creation), so the keys of this address are all counted and the REAL answer is asked by a touch BEFORE the old key is retired (nothing is left half-done if a key cannot do PRF).
  const two = pks.slice(0, 2); if (two.length < 2) throw new VaultWord("needs_two_keys");
  if (!ctx.fingerprint) { const m = JSON.parse(k.vault_make(USER_ID)) as { fingerprint: string; cert_b64: string; cert_sha256: string }; ctx.fingerprint = m.fingerprint; ctx.certB64 = m.cert_b64; ctx.certSha = m.cert_sha256; }
  if (!ctx.renewed && !ctx.proved) { onStep(ctx); await tap(two[1].cred); ctx.proved = true; }   // preflight: the second key must really answer PRF (a touch, nothing written)
  if (!ctx.renewed) {
    onStep(ctx);
    const t = await tap(two[0].cred); ctx.a = { cred: two[0].cred, prf: t.prf };
    await door("renew", { touch: t.touch, local: LOCAL, fingerprint: ctx.fingerprint, cert: ctx.certB64 });
    ctx.renewed = true;
  }
  if (!ctx.body) {
    onStep(ctx);
    const t = await tap(two[1].cred);
    const a = ctx.a!; const creds = [{ cred: a.cred, prf: a.prf, salt: await saltFor(a.cred) }, { cred: two[1].cred, prf: t.prf, salt: await saltFor(two[1].cred) }];
    ctx.body = { touch: t.touch, ...JSON.parse(k.vault_seal(LOCAL, version, ctx.certSha!, JSON.stringify(creds))) };
  }
  onStep(ctx);
  await door("put", ctx.body);
  const s = await loadRenewStatus();                                  // verify after the rotation: the keys of THIS address must open the new vault
  if (!s || s.state !== "openable" || s.wrappedHere < 2) throw new VaultWord("not_verified");
  k.vault_wipe();
  return ctx;
}
