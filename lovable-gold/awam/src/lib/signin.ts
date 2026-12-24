// S1b (13 Dec 2026, P7-AUTH AW-SIGNIN): sign in, refresh and sign out through the Rust doors, with the old road kept as the safety net.
//
//   * Sign in: the Rust door auth.login answers, signed with Ed25519 AND ML-DSA-65 over this call's nonce and checked by the Rust WASM kernel.
//     Only when the Rust road is NOT ready (older engine, keys page or kernel missing, engine restarting, door not installed) does the old
//     sign-in answer. A refused, forged or changed answer is never handed to the old road: it is shown as an error.
//   * The founder page (/founderlogin) always uses the old road: the founder portal is founder code and is never mixed with awam doors.
//   * Refresh and sign out follow the same rule (sign out always finishes: the token is dropped in this browser whatever the server says).
import { api, sessionToken, storeRefresh } from "@/lib/api";
import { rpcPublicVerified, SignInRoadNotReady } from "@/lib/answer-verify";
import { companyAddress } from "@/lib/anexomail-address";

/** Shown when a company address was typed while the new sign-in road is not reachable (the old road is never asked with a company address). */
export const COMPANY_NAME_NOT_READY = "Sign-in with a company address is not available right now. Use your @anexomail.com name, or try again in a minute.";

export type SignInAnswer = { token: string; refresh_token?: string; expires_at?: number | null } & Record<string, unknown>;

export type SignInRoads = {
  rust: (proc: string, input: unknown) => Promise<unknown>;
  old: (path: string, body: unknown) => Promise<unknown>;
  keep: (refresh: unknown, expiresAt: unknown) => void;
};

const roads: SignInRoads = {
  rust: (proc, input) => rpcPublicVerified(proc, input),
  old: (path, body) => api(path, { method: "POST", body: JSON.stringify(body), auth: false }),
  keep: (r, e) => storeRefresh(r, e),
};

/** Sign in with the Anexomail address and password. `founder` = the founder page: old road only. */
export async function signInWith<T>(r: SignInRoads, email: string, password: string, founder: boolean): Promise<T> {
  if (!founder) {
    try {
      const a = (await r.rust("auth.login", { email, password })) as SignInAnswer;
      if (a && typeof a.token === "string" && a.token) {
        r.keep(a.refresh_token, a.expires_at);
        return a as unknown as T;
      }
      throw new SignInRoadNotReady("empty_answer");
    } catch (e) {
      if (!(e instanceof SignInRoadNotReady)) throw e;
      // S5 TWO-ID: the old road knows only name@anexomail.com and would read a company address as ANOTHER account's name, so it is never asked with one
      if (companyAddress(email)) throw new Error(COMPANY_NAME_NOT_READY);
      // LOOPHOLE CLOSED (24 Dec 2026, his word: the whole site on the kernel road, finish the two screen files): the old road knows nothing
      // of E269 passkey-only, of DBSC or of trusted devices, so a password could open a passkey-only account while the engine restarts.
      // The awam page never asks it; the visitor gets a plain line and tries again in a minute.
      throw new Error(SIGN_IN_NOT_READY);
    }
  }
  // the founder page only (founder code is never mixed); the old road stores the refresh token itself (api())
  return (await r.old("/api/auth/login", { email, password })) as T;
}

export function signIn<T>(email: string, password: string, founder: boolean): Promise<T> {
  return signInWith<T>(roads, email, password, founder);
}

/** The awam sign-in road is restarting (a minute at most); the old road is never asked for the awam page. */
export const SIGN_IN_NOT_READY = "Sign-in is starting up. Please try again in a minute.";

/** E269: the line shown under the sign-in button (his 24 Dec 2026 word: one professional line on the sign-in page). */
export const PASSKEY_ONLY_NOTE = "After your first sign-in, you sign in with your passkey. Your password is kept only to recover your account.";
/** The message after a recovery (plain words, no backend word). */
export const RECOVERED_NOTE = "Account recovered. Other devices were signed out and your old passkeys removed. Add a new passkey now. Company settings and keys are paused for 24 hours.";
export const RECOVERY_NOT_READY = "Account recovery is not available right now. Please try again in a minute.";

/** E269 "Lost device / Account recovery": the password opens the account ONLY through this door. Rust road only (never the old road). */
export async function recoverWith<T>(r: SignInRoads, email: string, password: string): Promise<T> {
  try {
    const a = (await r.rust("auth.recovery.password", { email, password })) as SignInAnswer;
    if (a && typeof a.token === "string" && a.token) {
      r.keep(a.refresh_token, a.expires_at);
      return a as unknown as T;
    }
  } catch (e) {
    if (!(e instanceof SignInRoadNotReady)) throw e;
  }
  throw new Error(RECOVERY_NOT_READY);
}

export function recoverAccount<T>(email: string, password: string): Promise<T> {
  return recoverWith<T>(roads, email, password);
}

/** The Rust refresh. "not_ready" = the caller uses the old refresh; otherwise the new token pair, or "invalid" (refresh token refused), or "later" (busy). */
export async function refreshViaRust(rt: string, r: Pick<SignInRoads, "rust"> = roads): Promise<{ token: string; refresh_token?: string; expires_at?: number | null } | "invalid" | "later" | "not_ready"> {
  try {
    const a = (await r.rust("auth.refresh", { refresh_token: rt })) as SignInAnswer;
    return a && typeof a.token === "string" && a.token ? a : "later";
  } catch (e) {
    if (e instanceof SignInRoadNotReady) return "not_ready";
    const status = (e as { status?: number }).status;
    return status === 401 || status === 400 ? "invalid" : "later";
  }
}

/** Sign out this device for real: Rust session.signout ends the sign-in session (WebTransport first, signed HTTP/3 fallback inside rpc).
 *  24 Dec 2026: the old Bun sign-out is gone; one more try after a short wait, then the token is dropped in this browser regardless. */
export async function signOutServer(rpcCall: (proc: string) => Promise<unknown>, wait: (ms: number) => Promise<void> = (ms) => new Promise((r) => setTimeout(r, ms))): Promise<void> {
  if (!sessionToken.get()) return;
  for (let i = 0; i < 2; i++) {
    try {
      await rpcCall("session.signout");
      return;
    } catch {
      if (i === 0) await wait(800);
    }
  }
}
