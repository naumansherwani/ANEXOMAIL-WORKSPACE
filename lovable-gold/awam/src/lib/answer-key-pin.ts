/**
 * P4-6 (24 Dec 2026, his order: P4 next): the awam answer keys are PINNED in the page code.
 *
 * Before: the browser took the two public keys (Ed25519 and ML-DSA-65) from GET /rpc/answer-keys on first use and trusted
 * whatever came back over TLS. Now the browser hashes the two keys it received (SHA-256 over ed25519 || ml_dsa_65, the same
 * bytes whose first 8 bytes are the key id) and accepts them ONLY when the hash is in this list. A key page that was swapped
 * on the road or behind the front server is refused, and every verified screen says "Data unavailable" (fail closed).
 *
 * The pin is the SHA-256 of the live keys of his server, read from the live key page on 24 Dec 2026 (key id 2fea2f25ccc4c27c).
 * KEY ROLLOVER (the only safe order): 1 add the NEW key's pin here and install the WEB line, 2 change the keys on the server,
 * 3 after one week remove the old pin. Never remove the live pin first.
 * Test keys (their seeds are in the repo) are NEVER added here.
 */
export const PINNED_ANSWER_KEYS: readonly string[] = Object.freeze([
  "2fea2f25ccc4c27cb1da6e82d0a9e495f24f2e4b90b010ce3361894a50dc1c1a",
]);

/**
 * Second fingerprint, SHA-512 over the same bytes (24 Dec 2026, his "20 websites" research): ETSI TS 119 312 recommends SHA-384 or SHA-512
 * for hybrid signatures and long-lived trust, because SHA-256 may fall short of the 192-bit level that ML-DSA-65 gives. The built site
 * demands BOTH fingerprints, so a key pair has to match SHA-256 AND SHA-512 (the same AND rule as the two signatures). Read from the
 * live key page in my own Chrome tab on 24 Dec 2026, key id 2fea2f25ccc4c27c. A key rollover adds a line to BOTH lists.
 */
export const PINNED_ANSWER_KEYS_SHA512: readonly string[] = Object.freeze([
  "b3b3437421cf14b0a34ffd47116d8f54aa364496533b64cc8d1f959b6302164a1ffb0c81339aecd1df48cecfda05f0e9eccbd2e7f96f28520f8540ff3017a573",
]);

/** The pin is enforced in the built site (Vite production). The unit tests that use the repo's test keys run without it, and test the pin itself by passing their own list. */
// REVIEW FIX (24 Dec 2026): written as the plain text import.meta.env.PROD so Vite replaces it at build time for sure (a cast or optional
// chaining could leave the check undecided in the bundle); Bun has import.meta.env too, where PROD is not set, so the tests stay unpinned.
export const PIN_ENFORCED: boolean = import.meta.env.PROD === true;

function hex(b: ArrayBuffer): string {
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
}

/** SHA-256 over ed25519 || ml_dsa_65 as lower-case hex. */
export async function answerKeyFingerprint(edPub: Uint8Array, pqPub: Uint8Array): Promise<string> {
  const all = new Uint8Array(edPub.length + pqPub.length);
  all.set(edPub);
  all.set(pqPub, edPub.length);
  return hex(await crypto.subtle.digest("SHA-256", all));
}

/** SHA-512 over ed25519 || ml_dsa_65 as lower-case hex. */
export async function answerKeyFingerprint512(edPub: Uint8Array, pqPub: Uint8Array): Promise<string> {
  const all = new Uint8Array(edPub.length + pqPub.length);
  all.set(edPub);
  all.set(pqPub, edPub.length);
  return hex(await crypto.subtle.digest("SHA-512", all));
}

/** true = the keys are one of the pins and the published key id is the first 8 bytes of the same hash. Exact sizes only (32 and 1952 bytes).
 *  pins512 given = the SHA-512 fingerprint must ALSO be in it (the built site always passes both lists). */
export async function answerKeysPinned(kid: string, edPub: Uint8Array, pqPub: Uint8Array, pins: readonly string[] = PINNED_ANSWER_KEYS, pins512?: readonly string[]): Promise<boolean> {
  // Chrome's WebCrypto signature guide: the verifier's own trust store decides, never what the message claims (sizes are exact, no guessing).
  if (typeof kid !== "string" || !/^[0-9a-f]{16}$/i.test(kid)) return false;
  if (edPub.length !== 32 || pqPub.length !== 1952) return false;
  const fp = await answerKeyFingerprint(edPub, pqPub);
  if (!pins.includes(fp)) return false;
  if (kid.toLowerCase() !== fp.slice(0, 16)) return false;
  if (pins512 && !pins512.includes(await answerKeyFingerprint512(edPub, pqPub))) return false;
  return true;
}
