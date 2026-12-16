// S2 and S3 (13 Dec 2026, P7-AUTH AW-SIGNIN; his word: T1 to T6 in one go): every account door goes to the Rust engine first.
//
//   BEFORE sign-in (sign-up, review request, forgot and reset password, sign-in link, passkey and recovery-code sign-in): the answer is signed with
//     Ed25519 AND ML-DSA-65 over this call's nonce and checked by the Rust WASM kernel. Only when the Rust road is NOT ready (older engine, no kernel,
//     engine restarting, door not installed) does the old road answer. A refused, forged or changed answer is never handed to the old road.
//   AFTER sign-in (me.*: password change, profile, onboarding, recovery inbox, address claim): WebTransport first with the signed HTTP/3 call as the
//     fallback, four proofs (both signatures, HMAC-SHA256, the SHA-256 + SHA-512 seal). An engine that does not have the doors yet is not asked;
//     the old road answers then, except on Business Max, which has no old road and says "Not available yet".
import { ApiError, api, storeRefresh } from "@/lib/api";
import { engineHasAccountDoors, rpcPublicVerified, SignInRoadNotReady } from "@/lib/answer-verify";
import { MAX_NOT_AVAILABLE_YET, MAX_NO_FALLBACK_CODE, isMaxMode, mayFallBack } from "@/lib/max-mode";
import { rpc } from "@/lib/rpc";
import { companyAddress } from "@/lib/anexomail-address";
import { COMPANY_NAME_NOT_READY } from "@/lib/signin";

export type OldCall = { path: string; method?: string; body?: unknown };

export type PublicRoads = {
  rust: (proc: string, input: unknown) => Promise<unknown>;
  old: (call: OldCall) => Promise<unknown>;
};

const publicRoads: PublicRoads = {
  rust: (proc, input) => rpcPublicVerified(proc, input),
  old: (c) => api(c.path, { method: c.method ?? "POST", ...(c.body !== undefined ? { body: JSON.stringify(c.body) } : {}), auth: false }),
};

/** One door before sign-in: the signed Rust door, the old road ONLY when the Rust road is not ready. */
export async function publicDoorWith<T>(r: PublicRoads, proc: string, input: unknown, old: OldCall): Promise<T> {
  try {
    return (await r.rust(proc, input)) as T;
  } catch (e) {
    if (!(e instanceof SignInRoadNotReady)) throw e;
  }
  return (await r.old(old)) as T;
}

export function publicDoor<T>(proc: string, input: unknown, old: OldCall): Promise<T> {
  return publicDoorWith<T>(publicRoads, proc, input, old);
}

export type MeRoads = {
  has: () => Promise<boolean>;
  rust: (proc: string, input: unknown) => Promise<unknown>;
  old: (call: OldCall) => Promise<unknown>;
  max: () => boolean;
};

const meRoads: MeRoads = {
  has: () => engineHasAccountDoors(),
  rust: (proc, input) => rpc(proc, input),
  old: (c) => api(c.path, { method: c.method ?? "POST", ...(c.body !== undefined ? { body: JSON.stringify(c.body) } : {}) }),
  max: () => isMaxMode(),
};

/** One account door after sign-in (me.*). */
export async function meDoorWith<T>(r: MeRoads, proc: string, input: unknown, old: OldCall): Promise<T> {
  if (await r.has()) {
    try {
      return (await r.rust(proc, input)) as T;
    } catch (e) {
      const status = (e as { status?: number }).status ?? -1;
      // a door that answered (also with a refusal) or an answer that failed its check is final; only "the engine is not there" may use the old road
      if (!mayFallBack(status)) throw e;
    }
  }
  if (r.max()) throw new ApiError(MAX_NOT_AVAILABLE_YET, 501, MAX_NO_FALLBACK_CODE);
  return (await r.old(old)) as T;
}

export function meDoor<T>(proc: string, input: unknown, old: OldCall): Promise<T> {
  return meDoorWith<T>(meRoads, proc, input, old);
}

// ---- the doors, by name -------------------------------------------------------------------------------------------------------------------------------------

export type SignUpAnswer = { token?: string; refresh_token?: string | null; expires_at?: number | null; confirmation_required?: boolean; pending_approval?: boolean; family?: boolean; needs_passkey?: boolean };

export async function signUp(body: Record<string, unknown>): Promise<SignUpAnswer> {
  const a = await publicDoor<SignUpAnswer>("auth.signup", body, { path: "/api/auth/signup", body });
  if (a?.token && a.refresh_token) storeRefresh(a.refresh_token, a.expires_at);
  return a;
}

export function signUpAppeal(body: Record<string, unknown>): Promise<{ ok: boolean }> {
  return publicDoor("auth.signup.appeal", body, { path: "/api/auth/signup-appeal", body });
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
  return publicDoor("auth.forgot", { email }, { path: "/api/auth/forgot-password", body: { email } });
}

export function resetPassword(body: { access_token?: string | null; recovery?: string | null; password: string }): Promise<{ ok: boolean }> {
  return publicDoor("auth.reset", body, { path: "/api/auth/reset-password", body });
}

/** The sign-in link. The Rust door always sends people back to this site's own callback; the old road still takes the address. */
export function sendSignInLink(email: string, redirectTo: string): Promise<{ ok: boolean }> {
  if (companyAddress(email)) return companyOnlyDoorWith(publicRoads, "auth.link.send", { email });
  return publicDoor("auth.link.send", { email }, { path: "/api/auth/magic-link", body: { email, redirect_to: redirectTo } });
}

export async function verifySignInLink<T extends { token: string; refresh_token?: string | null; expires_at?: number | null }>(token: string): Promise<T> {
  const a = await publicDoor<T>("auth.link.verify", { token }, { path: "/api/auth/magic-link/verify", body: { token } });
  if (a?.token && a.refresh_token) storeRefresh(a.refresh_token, a.expires_at);
  return a;
}

/**
 * The social / PKCE sign-in callback (his 16 Dec 2026 05:45 word: /api/auth/oauth/callback goes to Rule 52). The Rust door auth.oauth.callback turns the
 * code into a session only with the browser's own PKCE verifier (RFC 7636), kept by the page that started the sign-in under PKCE_VERIFIER_KEY; the old
 * road only when the Rust road is not ready. No screen of the site starts a social sign-in today, so without a verifier the answer stays the old one.
 */
export const PKCE_VERIFIER_KEY = "anexo.pkce.verifier";
export async function exchangeSignInCode<T extends { token: string; refresh_token?: string | null; expires_at?: number | null }>(code: string, extra: Record<string, unknown> = {}): Promise<T> {
  let verifier = "";
  try { verifier = sessionStorage.getItem(PKCE_VERIFIER_KEY) || ""; sessionStorage.removeItem(PKCE_VERIFIER_KEY); } catch { verifier = ""; }
  const a = await publicDoor<T>("auth.oauth.callback", { code, code_verifier: verifier }, { path: "/api/auth/oauth/callback", body: { ...extra, code } });
  if (a?.token && a.refresh_token) storeRefresh(a.refresh_token, a.expires_at);
  return a;
}

export function changePassword(current: string, next: string): Promise<{ ok: boolean }> {
  return meDoor("me.password.change", { current_password: current, new_password: next }, { path: "/api/auth/change-password", body: { current_password: current, new_password: next } });
}

export function updateProfile(patch: { display_name?: string; avatar_url?: string | null }): Promise<{ ok: boolean }> {
  return meDoor("me.profile.update", patch, { path: "/api/auth/profile", method: "PATCH", body: patch });
}

export function completeOnboarding(): Promise<{ ok: boolean }> {
  return meDoor("me.onboarding.complete", {}, { path: "/api/auth/onboarding/complete" });
}

export type RecoveryState = { set: boolean; kind: string | null; hint: string | null; sms_note: string };

export function recoveryState(): Promise<RecoveryState> {
  return meDoor("me.recovery.get", {}, { path: "/api/auth/recovery", method: "GET" });
}

export function saveRecoveryInbox(kind: string, email: string): Promise<{ ok: boolean; hint?: string }> {
  return meDoor("me.recovery.set", { kind, email }, { path: "/api/auth/recovery", body: { kind, email } });
}

export function claimAddress(username: string): Promise<{ address: string; token?: string }> {
  return meDoor("me.address.claim", { username }, { path: "/api/auth/identity/claim", body: { username } });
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
