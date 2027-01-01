// S2 and S3 (13 Dec 2026, P7-AUTH AW-SIGNIN; his word: T1 to T6 in one go): every account door goes to the Rust engine first.
//
//   BEFORE sign-in (sign-up, review request, forgot and reset password, sign-in link, passkey and recovery-code sign-in): the answer is signed with
//     Ed25519 AND ML-DSA-65 over this call's nonce and checked by the Rust WASM kernel. Only when the Rust road is NOT ready (older engine, no kernel,
//     engine restarting, door not installed) does the old road answer. A refused, forged or changed answer is never handed to the old road.
//   AFTER sign-in (me.*: password change, profile, onboarding, recovery inbox, address claim): WebTransport first with the signed HTTP/3 call as the
//     fallback, four proofs (both signatures, HMAC-SHA256, the SHA-256 + SHA-512 seal). An engine that does not have the doors yet is not asked;
//     the old road answers then, except on Business Max, which has no old road and says "Not available yet".
import { ApiError, storeRefresh } from "@/lib/api";
import { engineHasAccountDoors, rpcPublicVerified, SignInRoadNotReady } from "@/lib/answer-verify";
import { MAX_NOT_AVAILABLE_YET, MAX_NO_FALLBACK_CODE } from "@/lib/max-mode";
import { rpc } from "@/lib/rpc";
import { companyAddress } from "@/lib/anexomail-address";
import { COMPANY_NAME_NOT_READY, SIGN_IN_NOT_READY } from "@/lib/signin";

// K11.3.C (28 Dec 2026, his words "LOVABLE KE FEATURES DEPOLY HOGAY LEKIN WEB SEARCH SE USE KO BETTER KIYA JAYE GA"):
// every Lovable account feature below is kept (sign-up, review request, forgot and reset password, sign-in link, social sign-in callback, password change,
// profile, onboarding, recovery inbox, address claim). The old Bun way back is gone: each door is answered only by the Rust engine. A Rust road that is
// not ready says so plainly and is never run on Bun (the old road skipped the signed answer, the kernel check and the passkey-only rule of E269).
export type PublicRoads = {
  rust: (proc: string, input: unknown) => Promise<unknown>;
};

const publicRoads: PublicRoads = {
  rust: (proc, input) => rpcPublicVerified(proc, input),
};

/** One door before sign-in: the signed Rust door only (Ed25519 AND ML-DSA-65 over this call's nonce, checked by the Rust WASM kernel). */
export async function publicDoorWith<T>(r: PublicRoads, proc: string, input: unknown): Promise<T> {
  try {
    return (await r.rust(proc, input)) as T;
  } catch (e) {
    if (e instanceof SignInRoadNotReady) throw new Error(SIGN_IN_NOT_READY);
    throw e;
  }
}

export function publicDoor<T>(proc: string, input: unknown): Promise<T> {
  return publicDoorWith<T>(publicRoads, proc, input);
}

export type MeRoads = {
  has: () => Promise<boolean>;
  rust: (proc: string, input: unknown) => Promise<unknown>;
};

const meRoads: MeRoads = {
  has: () => engineHasAccountDoors(),
  rust: (proc, input) => rpc(proc, input),
};

/** One account door after sign-in (me.*): WebTransport first, the signed HTTP/3 call as fallback, four proofs; never the old road. */
export async function meDoorWith<T>(r: MeRoads, proc: string, input: unknown): Promise<T> {
  if (!(await r.has())) throw new ApiError(MAX_NOT_AVAILABLE_YET, 501, MAX_NO_FALLBACK_CODE);
  return (await r.rust(proc, input)) as T;
}

export function meDoor<T>(proc: string, input: unknown): Promise<T> {
  return meDoorWith<T>(meRoads, proc, input);
}

// ---- the doors, by name -------------------------------------------------------------------------------------------------------------------------------------

export type SignUpAnswer = { token?: string; refresh_token?: string | null; expires_at?: number | null; confirmation_required?: boolean; pending_approval?: boolean; family?: boolean; needs_passkey?: boolean };

export async function signUp(body: Record<string, unknown>): Promise<SignUpAnswer> {
  const a = await publicDoor<SignUpAnswer>("auth.signup", body);
  if (a?.token && a.refresh_token) storeRefresh(a.refresh_token, a.expires_at);
  return a;
}

export function signUpAppeal(body: Record<string, unknown>): Promise<{ ok: boolean }> {
  return publicDoor("auth.signup.appeal", body);
}

/** S5 TWO-ID: a door before sign-in that is asked with a COMPANY address goes to the Rust engine only. The old road knows only name@anexomail.com
 *  and would treat the company address as another account's name (a reset mail to the wrong person), so it is never asked. */
export async function companyOnlyDoorWith<T>(r: Pick<PublicRoads, "rust">, proc: string, input: unknown): Promise<T> {
  try {
    return (await r.rust(proc, input)) as T;
  } catch (e) {
    if (e instanceof SignInRoadNotReady) throw new Error(COMPANY_NAME_NOT_READY);
    throw e;
  }
}

export function forgotPassword(email: string): Promise<{ ok: boolean; sent_to?: string }> {
  if (companyAddress(email)) return companyOnlyDoorWith(publicRoads, "auth.forgot", { email });
  return publicDoor("auth.forgot", { email });
}

export function resetPassword(body: { access_token?: string | null; recovery?: string | null; password: string }): Promise<{ ok: boolean }> {
  return publicDoor("auth.reset", body);
}

/** The sign-in link. The Rust door always sends people back to this site's own callback (the Lovable redirect address is no longer needed). */
export function sendSignInLink(email: string, _redirectTo?: string): Promise<{ ok: boolean }> {
  if (companyAddress(email)) return companyOnlyDoorWith(publicRoads, "auth.link.send", { email });
  return publicDoor("auth.link.send", { email });
}

export async function verifySignInLink<T extends { token: string; refresh_token?: string | null; expires_at?: number | null }>(token: string): Promise<T> {
  const a = await publicDoor<T>("auth.link.verify", { token });
  if (a?.token && a.refresh_token) storeRefresh(a.refresh_token, a.expires_at);
  return a;
}

/**
 * The social / PKCE sign-in callback (his 16 Dec 2026 05:45 word: /api/auth/oauth/callback goes to Rule 52). The Rust door auth.oauth.callback turns the
 * code into a session only with the browser's own PKCE verifier (RFC 7636), kept by the page that started the sign-in under PKCE_VERIFIER_KEY; no old road.
 */
export const PKCE_VERIFIER_KEY = "anexo.pkce.verifier";
export async function exchangeSignInCode<T extends { token: string; refresh_token?: string | null; expires_at?: number | null }>(code: string, _extra: Record<string, unknown> = {}): Promise<T> {
  let verifier = "";
  try { verifier = sessionStorage.getItem(PKCE_VERIFIER_KEY) || ""; sessionStorage.removeItem(PKCE_VERIFIER_KEY); } catch { verifier = ""; }
  const a = await publicDoor<T>("auth.oauth.callback", { code, code_verifier: verifier });
  if (a?.token && a.refresh_token) storeRefresh(a.refresh_token, a.expires_at);
  return a;
}

export function changePassword(current: string, next: string): Promise<{ ok: boolean }> {
  return meDoor("me.password.change", { current_password: current, new_password: next });
}

export function updateProfile(patch: { display_name?: string; avatar_url?: string | null }): Promise<{ ok: boolean }> {
  return meDoor("me.profile.update", patch);
}

export function completeOnboarding(): Promise<{ ok: boolean }> {
  return meDoor("me.onboarding.complete", {});
}

export type RecoveryState = { set: boolean; kind: string | null; hint: string | null; sms_note: string };

export function recoveryState(): Promise<RecoveryState> {
  return meDoor("me.recovery.get", {});
}

/** Without a code the server sends one to the new inbox and answers code_needed; with it the inbox is written. */
export function saveRecoveryInbox(kind: string, email: string, code = ""): Promise<{ ok: boolean; hint?: string }> {
  return meDoor("me.recovery.set", { kind, email, ...(code ? { recovery_code: code } : { new_code: true }) });
}

export function claimAddress(username: string): Promise<{ address: string; token?: string }> {
  return meDoor("me.address.claim", { username });
}

// ---- S5 TWO-ID (15 Dec 2026, SQL E242): the second sign-in name of an account. Rust doors only (me.signin_names.*): there is no old road for them. --------

export type SignInNameRow = { id: string; address: string; state: "active" | "off" | "removed"; off_reason?: string | null; off_words?: string | null; since: string; changed_at?: string | null };
export type SignInNames = {
  ok: boolean;
  /** the account's own name@anexomail.com: always on */
  primary: string;
  /** the company address that signs in too, when one is active */
  active: string | null;
  names: SignInNameRow[];
  /** the person's own verified company mailboxes that may be added now */
  candidates: string[];
  can_add: boolean;
  /** why nothing can be added, in plain words (or null) */
  add_hint: string | null;
  /** the name a passkey manager should show for this account (the company address when one is active) */
  display_name: string;
};

export function signInNames(call: (proc: string, input: unknown) => Promise<unknown> = rpc): Promise<SignInNames> {
  return call("me.signin_names.list", {}) as Promise<SignInNames>;
}

export function addSignInName(address: string, call: (proc: string, input: unknown) => Promise<unknown> = rpc): Promise<{ ok: boolean; id: string; address: string }> {
  return call("me.signin_names.add", { address }) as Promise<{ ok: boolean; id: string; address: string }>;
}

export function removeSignInName(id: string, call: (proc: string, input: unknown) => Promise<unknown> = rpc): Promise<{ ok: boolean; id: string }> {
  return call("me.signin_names.remove", { id }) as Promise<{ ok: boolean; id: string }>;
}
