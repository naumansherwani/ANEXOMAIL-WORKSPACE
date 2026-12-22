/**
 * AW-HTTPSIG (22 Dec 2026, his word: every advanced technology goes to the Business packages; Basic and Pro are outside it).
 *
 * When this is on, every verified call ASKS the engine for the literal RFC 9421 response signature (Accept-Signature) and REFUSES an
 * answer whose Content-Digest, Signature-Input or Signature is missing or does not verify in the Rust WASM kernel (Data unavailable).
 * It is on for Business, Business Pro, Business Premium and Business Max; Basic and Pro keep the four older proofs untouched.
 *
 * Pure module: no imports, no network, no storage. AppShell sets the flag from the billed plan (the same place as max-mode).
 */

let on = false;

export function setMessageSignatures(v: boolean): void {
  on = v === true;
}

export function wantsMessageSignatures(): boolean {
  return on;
}

/** The plans that get the RFC 9421 layer. One list, checked by a test against plan-surface.ts hasBusinessPlan. */
export const MESSAGE_SIGNATURE_PLANS: readonly string[] = ["business", "business_pro", "business_premium", "business_max"];
