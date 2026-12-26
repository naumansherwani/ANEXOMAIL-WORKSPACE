/* tslint:disable */
/* eslint-disable */

/**
 * Phase C2: true when a track's last verified frame is older than 12 s.
 */
export function frame_is_stale(last_frame_ts: number, now: number): boolean;

/**
 * Both fingerprints of a text, worked out in this browser: {"sha256","sha512"}.
 */
export function key_copy_fingerprints(text: string): string;

/**
 * The security@anexomail.com folder of the key copy notices (SQL E283): both signatures, both fingerprints, only this mailbox and folder.
 */
export function key_copy_mailbox(pinned_pub_hex: string, pinned_pq_pub_hex: string, now: number, signed: string): string;

/**
 * The ONLY door from the key copy answer to the screen: Ed25519 AND ML-DSA-65 over the same bytes, the question asked, a fresh time, SHA-256 AND SHA-512 of the exact database text, and a record that may only grow. {"state":"verified",...} | {"state":"refused","why"}.
 */
export function key_copy_view(pinned_pub_hex: string, pinned_pq_pub_hex: string, now: number, want_days: number, signed: string, prev: string): string;

/**
 * B12 part 3 (Key Transparency): the ONLY door from the company key log answers to a screen. Inputs are Desk answers already verified by verify_answer:
 * `signed` = the signed head object, `inclusions` = JSON array of inclusion answers, `prev` = the head this browser saw last ("" if none), `cons` = consistency answer ("" if not needed).
 * RFC 9162 inclusion + consistency proofs and the Ed25519 AND ML-DSA-65 signed C2SP head body are checked here, in the browser (pinned_pq_pub_hex "" = the Desk has no post-quantum key yet; once pinned, a head without a valid post-quantum half is refused). Returns JSON {"state":"verified"|"refused"|"unavailable"|"empty",...}.
 */
export function key_log_view(pinned_pub_hex: string, pinned_pq_pub_hex: string, signed: string, inclusions: string, prev: string, cons: string): string;

/**
 * D5a-5 (phase 1i): the ONLY door from a lookup answer to a screen. Returns JSON {"state":"data","body":"..."} | {"state":"refused"} | {"state":"unavailable"}.
 * status = HTTP status the browser saw (0 for a network error); every doubt, stale, replayed, other-request or malformed answer is "unavailable".
 */
export function lookup_view(pinned_pub_hex: string, nonce_hex: string, now: number, request_id: string, company: string, status: number, envelope: string): string;

/**
 * Build the three request headers (nonce, ts, mac). nonce_hex = 16 random bytes from crypto.getRandomValues (JS), ts = unix seconds.
 */
export function request_headers(token: string, method: string, path: string, nonce_hex: string, ts: number, body: string): string;

/**
 * B13 T4f: the literal RFC 9421 headers (Content-Digest, Signature-Input, Signature) as JSON for one request; the old MAC headers stay (request_headers above).
 */
export function signature_headers(token: string, method: string, path: string, content_type: string, nonce_hex: string, created: number, body: string): string;

/**
 * Phase C2: the hello line of the live stream (nonce_hex = 16 random bytes from crypto.getRandomValues, ts = unix seconds).
 */
export function stream_hello(token: string, nonce_hex: string, ts: number): string;

/**
 * Make the security key in this tab. Returns {fingerprint, cert_b64, cert_sha256} (PUBLIC data only); the secret stays inside the kernel until vault_seal.
 */
export function vault_make(user_id: string): string;

/**
 * Open the vault with ONE passkey's PRF output (b64, 32 bytes). vault_json = the /vault/open answer; wrap = the entry of that passkey. Returns the fingerprint after the key was proven live; the secret stays in the kernel.
 */
export function vault_open(vault_json: string, cred_hex: string, prf_b64: string): string;

/**
 * The ML-DSA-65 PUBLIC key (hex, 1952 bytes) derived from this passkey's PRF output (b64, 32 bytes) and its salt (hex, 32 bytes). The private key is never returned or stored.
 */
export function vault_pq_public(prf_b64: string, salt_hex: string): string;

/**
 * Proof of possession (hex) for the key registration: signs the touch id, context anexo-desk-vault-pop-v1.
 */
export function vault_pq_sign_pop(prf_b64: string, salt_hex: string, touch: number): string;

/**
 * Unlock signature (hex) over the one-time WebAuthn challenge (hex), FIPS 204 context anexo-desk-vault-unlock-v1.
 */
export function vault_pq_sign_unlock(prf_b64: string, salt_hex: string, challenge_hex: string): string;

/**
 * Is a key unlocked in this tab, and prove again that it works (encrypt + decrypt + sign + verify). Empty string = locked.
 */
export function vault_prove_held(): string;

/**
 * Seal the made key for the passkeys. creds_json = [{"cred": hex, "prf": b64 (32 bytes), "salt": hex (32 bytes)}, ...], at least two. Returns the exact body of /desk/v1/vault/put (without touch).
 */
export function vault_seal(local: string, version: number, cert_sha256_hex: string, creds_json: string): string;

/**
 * Drop every secret this tab holds (made or opened). Called on lock, hide, close and after 5 minutes.
 */
export function vault_wipe(): void;

/**
 * Verify a Desk answer envelope against the pinned public key. Returns the BODY string only when the signature, path, method, nonce and clock all match.
 */
export function verify_answer(pinned_pub_hex: string, method: string, path: string, nonce_hex: string, now: number, envelope: string): string;

/**
 * Phase C2: verify ONE stream line. Returns the frame JSON {"seq","track","data"} only when signature, track, clock and seq (== last_seq + 1) all pass.
 */
export function verify_frame(pinned_pub_hex: string, now: number, last_seq: number, line: string): string;

export function verify_photo_frame(pinned_pub_hex: string, now: number, last_seq: number, line: string): string;

export type InitInput = RequestInfo | URL | Response | BufferSource | WebAssembly.Module;

export interface InitOutput {
    readonly memory: WebAssembly.Memory;
    readonly frame_is_stale: (a: number, b: number) => number;
    readonly key_copy_fingerprints: (a: number, b: number, c: number) => void;
    readonly key_copy_mailbox: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number) => void;
    readonly key_copy_view: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number, j: number, k: number) => void;
    readonly key_log_view: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number, j: number, k: number, l: number, m: number) => void;
    readonly lookup_view: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number, j: number, k: number, l: number, m: number) => void;
    readonly request_headers: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number, j: number, k: number, l: number) => void;
    readonly signature_headers: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number, j: number, k: number, l: number, m: number, n: number) => void;
    readonly stream_hello: (a: number, b: number, c: number, d: number, e: number, f: number) => void;
    readonly vault_make: (a: number, b: number, c: number) => void;
    readonly vault_open: (a: number, b: number, c: number, d: number, e: number, f: number, g: number) => void;
    readonly vault_pq_public: (a: number, b: number, c: number, d: number, e: number) => void;
    readonly vault_pq_sign_pop: (a: number, b: number, c: number, d: number, e: number, f: number) => void;
    readonly vault_pq_sign_unlock: (a: number, b: number, c: number, d: number, e: number, f: number, g: number) => void;
    readonly vault_prove_held: (a: number) => void;
    readonly vault_seal: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number) => void;
    readonly vault_wipe: () => void;
    readonly verify_answer: (a: number, b: number, c: number, d: number, e: number, f: number, g: number, h: number, i: number, j: number, k: number, l: number) => void;
    readonly verify_frame: (a: number, b: number, c: number, d: number, e: number, f: number, g: number) => void;
    readonly verify_photo_frame: (a: number, b: number, c: number, d: number, e: number, f: number, g: number) => void;
    readonly __wbindgen_export: (a: number) => void;
    readonly __wbindgen_export2: () => number;
    readonly __wbindgen_externrefs: WebAssembly.Table;
    readonly __wbindgen_add_to_stack_pointer: (a: number) => number;
    readonly __wbindgen_export3: (a: number, b: number) => number;
    readonly __wbindgen_export4: (a: number, b: number, c: number, d: number) => number;
    readonly __wbindgen_export5: (a: number, b: number, c: number) => void;
    readonly __wbindgen_export6: (a: number) => void;
    readonly __wbindgen_start: () => void;
}

export type SyncInitInput = BufferSource | WebAssembly.Module;

/**
 * Instantiates the given `module`, which can either be bytes or
 * a precompiled `WebAssembly.Module`.
 *
 * @param {{ module: SyncInitInput }} module - Passing `SyncInitInput` directly is deprecated.
 *
 * @returns {InitOutput}
 */
export function initSync(module: { module: SyncInitInput } | SyncInitInput): InitOutput;

/**
 * If `module_or_path` is {RequestInfo} or {URL}, makes a request and
 * for everything else, calls `WebAssembly.instantiate` directly.
 *
 * @param {{ module_or_path: InitInput | Promise<InitInput> }} module_or_path - Passing `InitInput` directly is deprecated.
 *
 * @returns {Promise<InitOutput>}
 */
export default function __wbg_init (module_or_path?: { module_or_path: InitInput | Promise<InitInput> } | InitInput | Promise<InitInput>): Promise<InitOutput>;
