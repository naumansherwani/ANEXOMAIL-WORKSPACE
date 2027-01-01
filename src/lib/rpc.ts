/**
 * ANEXOMAIL — Coexistence RPC client (Phase 11+).
 *
 * Phase 1–10 ka Express/Bun API (REST, /api/*) zinda rehta hai — kuch rewrite nahi.
 * Phase 11+ ka Rust service tRPC-style JSON pe baat karta hai (/rpc/*).
 *
 * Rule: pehle Rust try karo, agar woh route abhi Rust mein nahi hai (404/501/502/503)
 * to wahi kaam legacy REST endpoint se ho jaye. Isse dono side-by-side chalte hain
 * aur migration bina downtime hoti hai.
 *
 * Config: sirf VITE_API_URL (same Caddy gateway origin). Koi secret frontend mein nahi.
 */

import { ApiError, plainServerMessage, api, sessionToken } from "./api";
import { kernelRpc, noteFetch } from "./kernel/boot";
import { SignInRoadNotReady, engineHasAccountDoors, engineSignsK2, engineSignsK3, engineSignsMovein, engineSignsPrice, isAfterVerified, isK2PublicVerified, isK2Verified, isK3PublicVerified, isK3Verified, isMoveinVerified, isPriceVerified, isVerifiedProcedure, rpcPublicVerified, rpcVerified, verificationNotTried } from "./answer-verify";
import { MAX_NOT_AVAILABLE_YET, MAX_NO_FALLBACK_CODE, FALLBACKABLE_STATUSES, isMaxMode, mayFallBack } from "./max-mode";

const BASE = (import.meta.env["VITE_API_URL"] as string | undefined)?.replace(/\/$/, "") ?? "";

/** Rust service ka tRPC-compatible endpoint: POST {BASE}/rpc/{procedure} */
/** Doors a person waits on with a spinner: asked over the direct HTTP/3 call, never after a kernel wait. */
// HIS 20 Dec 2026 22:47 WORD: the checkout doors travel WebTransport, so none skip the kernel now (the plan button wakes it early).

export const DIRECT_PROCS: ReadonlySet<string> = new Set<string>([]);

export async function rpc<T>(procedure: string, input?: unknown): Promise<T> {
  if (!BASE && typeof window === "undefined") {
    throw new ApiError("API base URL is not configured (VITE_API_URL).", 0, "no_api_url");
  }

  // P4 AW-R52-A: a verified door (dashboard.*) is called with a one-call nonce and shown only when the kernel confirms BOTH signatures (Ed25519 AND ML-DSA-65).
  // A verified door needs a signed-in session (its HMAC uses the session key). Without one (a public page such as an RSVP or an invitation link) the call goes the normal way.
  if (isVerifiedProcedure(procedure) && sessionToken.get()) return rpcVerified<T>(procedure, input);

  // S2 and S3 (13 Dec 2026): the passkey doors after sign-in carry the four proofs too, when the engine has the account doors. If the check can not even be
  // tried (no kernel, no ticket, no key page) the plain road below answers; an answer that arrived and failed its check is shown as Data unavailable.
  if (isAfterVerified(procedure) && sessionToken.get() && (await engineHasAccountDoors())) {
    try {
      return await rpcVerified<T>(procedure, input);
    } catch (e) {
      if (!verificationNotTried(e)) throw e;
    }
  }

  // F6 "Verified price only" (his 17 Dec 2026 word): the plan and price answer carries the four proofs when the engine signs it. An answer that
  // arrived and failed its check is Data unavailable, so no unverified price is ever shown; if the check can not even be tried the plain road answers.
  if (isPriceVerified(procedure) && sessionToken.get() && (await engineSignsPrice())) {
    try {
      return await rpcVerified<T>(procedure, input);
    } catch (e) {
      if (!verificationNotTried(e)) throw e;
    }
  }

  // M3 (21 Dec 2026): the customer's own Move-In doors (deal, answers, plan reply) carry the four proofs when the engine signs them. An answer that
  // arrived and failed its check is Data unavailable and a write is never repeated on another road; if the check can not even be tried the plain road answers.
  if (isMoveinVerified(procedure) && sessionToken.get() && (await engineSignsMovein())) {
    try {
      return await rpcVerified<T>(procedure, input);
    } catch (e) {
      if (!verificationNotTried(e)) throw e;
    }
  }

  // K11.2 (his 26 Dec 2026 words: every awam answer is checked by the kernel, the session read and the billing answers included). A door of the session
  // list with a session carries the four proofs; the same door before any session, and every public door, carries both signatures over the nonce.
  // An answer that arrived and failed its check is Data unavailable and a write is never repeated on another road; only when the check can not even be
  // tried (no kernel, no ticket, no key page, an older engine, the engine restarting) does the plain road below answer.
  // K11.3.D: the K3 doors (the last ones that left the old Bun server) take the same two roads, gated by the key page "k3":1.
  const k3s = isK3Verified(procedure), k3p = isK3PublicVerified(procedure);
  if ((k3s || k3p) && (await engineSignsK3(procedure))) {
    if (k3s && sessionToken.get()) {
      try {
        return await rpcVerified<T>(procedure, input);
      } catch (e) {
        if (!verificationNotTried(e)) throw e;
      }
    } else {
      try {
        return await rpcPublicVerified<T>(procedure, input);
      } catch (e) {
        if (!(e instanceof SignInRoadNotReady)) throw e;
      }
    }
  }
  if (isK2Verified(procedure) && sessionToken.get() && (await engineSignsK2())) {
    try {
      return await rpcVerified<T>(procedure, input);
    } catch (e) {
      if (!verificationNotTried(e)) throw e;
    }
  } else if ((isK2PublicVerified(procedure) || isK2Verified(procedure)) && (await engineSignsK2())) {
    try {
      return await rpcPublicVerified<T>(procedure, input);
    } catch (e) {
      if (!(e instanceof SignInRoadNotReady)) throw e;
    }
  }

  // GOLI SPEED (20 Dec 2026, his word): opening a checkout never waits for the kernel to wake (up to EARLY_WAIT_MS plus the wasm load on a
  // public plan page). These doors go straight to the same Rust engine over the HTTP/3 call; nothing else changes.
  // WASM kernel (Rule 52): ek QUIC connection, wahi server dispatcher. Kernel tayyar na ho / session na ho => neeche purana fetch.
  const viaKernel = DIRECT_PROCS.has(procedure) ? null : await kernelRpc(procedure.replace(/^\//, ""), input);
  if (viaKernel) {
    const kj = viaKernel.body;
    if (viaKernel.status >= 200 && viaKernel.status < 300) {
      const shaped = kj as { result?: { data?: T } } | null;
      return (shaped?.result?.data ?? (kj as T)) as T;
    }
    if (![404, 501, 502, 503].includes(viaKernel.status)) {
      const e = (kj as { error?: { code?: string; message?: string } } | null)?.error;
      throw new ApiError(plainServerMessage(e?.code, e?.message), viaKernel.status, e?.code);
    }
  }

  noteFetch(viaKernel === null ? "kernel_not_used" : `kernel_status_${viaKernel.status}`, procedure.replace(/^\//, ""));
  const headers = new Headers({ "content-type": "application/json" });
  const token = sessionToken.get();
  if (token) headers.set("authorization", `Bearer ${token}`);

  let res: Response;
  try {
    res = await fetch(`${BASE}/rpc/${procedure.replace(/^\//, "")}`, {
      method: "POST",
      headers,
      body: JSON.stringify({ input: input ?? null }),
    });
  } catch {
    throw new ApiError("This part is not reachable right now. Please try again in a moment.", 503, "rust_unreachable");
  }

  const text = await res.text();
  const json = text ? safeParse(text) : null;

  if (!res.ok) {
    const code = (json as { error?: { code?: string } } | null)?.error?.code;
    const message = plainServerMessage(code, (json as { error?: { message?: string } } | null)?.error?.message);
    throw new ApiError(message, res.status, code);
  }

  // tRPC shape { result: { data } } aur plain shape dono support.
  const shaped = json as { result?: { data?: T } } | null;
  return (shaped?.result?.data ?? (json as T)) as T;
}

/**
 * K11.3.E (his 29 Dec 2026 02:18 word): the old road is closed for the customer site. Only the separate AI product and the founder's own pages may still
 * name an old address; any other address is refused here, so a customer screen can never go back to the old server by mistake.
 */
export const OLD_ROAD_KEPT = /^\/api\/(?:ai|leo|founder|knowledge|integrations\/leo-actions)(?:[/?]|$)/;

/** The engine first; the old address only for the sides named in OLD_ROAD_KEPT. */
export async function rpcOrRest<T>(
  procedure: string,
  rest: { path: string; method?: string; body?: unknown },
  input?: unknown,
): Promise<T> {
  try {
    return await rpc<T>(procedure, input);
  } catch (e) {
    const err = e as ApiError;
    // Business Max: no Bun fallback. A missing Rust answer is said plainly, never run on Bun.
    if (isMaxMode() && FALLBACKABLE_STATUSES.includes(err.status)) {
      throw new ApiError(MAX_NOT_AVAILABLE_YET, 501, MAX_NO_FALLBACK_CODE);
    }
    if (!mayFallBack(err.status) || !OLD_ROAD_KEPT.test(rest.path)) throw err;
    return api<T>(rest.path, {
      method: rest.method ?? (rest.body ? "POST" : "GET"),
      ...(rest.body ? { body: JSON.stringify(rest.body) } : {}),
    });
  }
}


function safeParse(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}
