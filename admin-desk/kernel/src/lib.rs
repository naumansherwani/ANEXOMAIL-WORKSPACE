// ANEXOMAIL ADMIN DESK KERNEL lib.rs (R3d): the browser side of Rule 52 for the Desk. Pure Rust in wire.rs; the WASM exports below are thin.
// The page NEVER trusts a Desk answer by itself: verify_answer() must return the body, or the call is refused.
pub mod wire;
pub mod keylog;
pub mod keycopy;
pub mod vault;
pub mod vault_lock;
use wasm_bindgen::prelude::*;

/// Build the three request headers (nonce, ts, mac). nonce_hex = 16 random bytes from crypto.getRandomValues (JS), ts = unix seconds.
#[wasm_bindgen]
pub fn request_headers(token: &str, method: &str, path: &str, nonce_hex: &str, ts: f64, body: &str) -> Result<String, JsError> {
    wire::request_headers(token, method, path, nonce_hex, ts as i64, body.as_bytes()).map_err(|e| JsError::new(e))
}

/// B13 T4f: the literal RFC 9421 headers (Content-Digest, Signature-Input, Signature) as JSON for one request; the old MAC headers stay (request_headers above).
#[wasm_bindgen]
pub fn signature_headers(token: &str, method: &str, path: &str, content_type: &str, nonce_hex: &str, created: f64, body: &str) -> Result<String, JsError> {
    wire::signature_headers(token, method, path, content_type, nonce_hex, created as i64, body.as_bytes()).map_err(|e| JsError::new(e))
}

/// Verify a Desk answer envelope against the pinned public key. Returns the BODY string only when the signature, path, method, nonce and clock all match.
#[wasm_bindgen]
pub fn verify_answer(pinned_pub_hex: &str, method: &str, path: &str, nonce_hex: &str, now: f64, envelope: &str) -> Result<String, JsError> {
    wire::verify_answer(pinned_pub_hex, method, path, nonce_hex, now as i64, envelope).map_err(|e| JsError::new(e))
}

/// Phase C2: the hello line of the live stream (nonce_hex = 16 random bytes from crypto.getRandomValues, ts = unix seconds).
#[wasm_bindgen]
pub fn stream_hello(token: &str, nonce_hex: &str, ts: f64) -> Result<String, JsError> { wire::stream_hello(token, nonce_hex, ts as i64).map_err(|e| JsError::new(e)) }

/// Phase C2: verify ONE stream line. Returns the frame JSON {"seq","track","data"} only when signature, track, clock and seq (== last_seq + 1) all pass.
#[wasm_bindgen]
pub fn verify_frame(pinned_pub_hex: &str, now: f64, last_seq: f64, line: &str) -> Result<String, JsError> { wire::verify_frame(pinned_pub_hex, now as i64, last_seq as u64, line).map_err(|e| JsError::new(e)) }
#[wasm_bindgen]
pub fn verify_photo_frame(pinned_pub_hex: &str, now: f64, last_seq: f64, line: &str) -> Result<String, JsError> { wire::verify_photo_frame(pinned_pub_hex, now as i64, last_seq as u64, line).map_err(|e| JsError::new(e)) }

/// Phase C2: true when a track's last verified frame is older than 12 s.
#[wasm_bindgen]
pub fn frame_is_stale(last_frame_ts: f64, now: f64) -> bool { wire::is_stale(last_frame_ts as i64, now as i64) }

/// D5a-5 (phase 1i): the ONLY door from a lookup answer to a screen. Returns JSON {"state":"data","body":"..."} | {"state":"refused"} | {"state":"unavailable"}.
/// status = HTTP status the browser saw (0 for a network error); every doubt, stale, replayed, other-request or malformed answer is "unavailable".
#[wasm_bindgen]
pub fn lookup_view(pinned_pub_hex: &str, nonce_hex: &str, now: f64, request_id: &str, company: &str, status: f64, envelope: &str) -> String {
    match wire::lookup_view(pinned_pub_hex, nonce_hex, now as i64, request_id, company, status as u16, envelope) {
        wire::LookupView::Data(b) => serde_json::json!({"state": "data", "body": b}).to_string(),
        wire::LookupView::Refused => "{\"state\":\"refused\"}".to_string(),
        wire::LookupView::Unavailable => "{\"state\":\"unavailable\"}".to_string(),
    }
}

/// B12 part 3 (Key Transparency): the ONLY door from the company key log answers to a screen. Inputs are Desk answers already verified by verify_answer:
/// `signed` = the signed head object, `inclusions` = JSON array of inclusion answers, `prev` = the head this browser saw last ("" if none), `cons` = consistency answer ("" if not needed).
/// RFC 9162 inclusion + consistency proofs and the Ed25519 AND ML-DSA-65 signed C2SP head body are checked here, in the browser (pinned_pq_pub_hex "" = the Desk has no post-quantum key yet; once pinned, a head without a valid post-quantum half is refused). Returns JSON {"state":"verified"|"refused"|"unavailable"|"empty",...}.
#[wasm_bindgen]
pub fn key_log_view(pinned_pub_hex: &str, pinned_pq_pub_hex: &str, signed: &str, inclusions: &str, prev: &str, cons: &str) -> String { keylog::key_log_view(pinned_pub_hex, pinned_pq_pub_hex, signed, inclusions, prev, cons) }

// ---- B12 G3v SEALED VAULT (Rule 52): the secret key lives ONLY in this thread-local while the tab is unlocked; JS never receives it.
use std::cell::RefCell;
thread_local! { static HELD: RefCell<Option<Vec<u8>>> = const { RefCell::new(None) }; static MADE: RefCell<Option<Vec<u8>>> = const { RefCell::new(None) }; }
fn wipe(c: &RefCell<Option<Vec<u8>>>) { if let Some(v) = c.borrow_mut().as_mut() { for b in v.iter_mut() { *b = 0; } } *c.borrow_mut() = None; }
// The doors take base64url without padding; the database hands the ciphertext back as standard base64 (with line breaks), the PRF output comes from JS as base64url: unb64 reads all of them.
fn b64(b: &[u8]) -> String { use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine}; URL_SAFE_NO_PAD.encode(b) }
fn unb64(s: &str) -> Result<Vec<u8>, JsError> {
    use base64::{engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD}, Engine};
    let t: String = s.chars().filter(|c| !c.is_whitespace()).collect();
    STANDARD.decode(&t).or_else(|_| URL_SAFE_NO_PAD.decode(t.trim_end_matches('='))).map_err(|_| JsError::new("vault_bad_base64"))
}

/// Make the security key in this tab. Returns {fingerprint, cert_b64, cert_sha256} (PUBLIC data only); the secret stays inside the kernel until vault_seal.
#[wasm_bindgen]
pub fn vault_make(user_id: &str) -> Result<String, JsError> {
    let m = vault::make_key(user_id).map_err(JsError::new)?;
    MADE.with(|c| { wipe(c); *c.borrow_mut() = Some(vault::pack(&m.secret, &m.revocation_cert)); });
    Ok(serde_json::json!({"fingerprint": m.fingerprint, "cert_b64": b64(&m.cert), "cert_sha256": vault::hex(&m.cert_sha256)}).to_string())
}
/// Seal the made key for the passkeys. creds_json = [{"cred": hex, "prf": b64 (32 bytes), "salt": hex (32 bytes)}, ...], at least two. Returns the exact body of /desk/v1/vault/put (without touch).
#[wasm_bindgen]
pub fn vault_seal(local: &str, version: f64, cert_sha256_hex: &str, creds_json: &str) -> Result<String, JsError> {
    let sha: [u8; 32] = vault::unhex(cert_sha256_hex).map_err(JsError::new)?.try_into().map_err(|_| JsError::new("vault_bad_hash"))?;
    let v: Vec<serde_json::Value> = serde_json::from_str(creds_json).map_err(|_| JsError::new("vault_bad_creds"))?;
    let mut creds = Vec::new();
    for c in &v {
        let salt: [u8; 32] = vault::unhex(c["salt"].as_str().unwrap_or("")).map_err(JsError::new)?.try_into().map_err(|_| JsError::new("vault_bad_prf"))?;
        creds.push((c["cred"].as_str().unwrap_or("").to_string(), unb64(c["prf"].as_str().unwrap_or(""))?, salt));
    }
    let aad = vault::aad(local, version as u32, &sha);
    let payload = MADE.with(|c| c.borrow().clone()).ok_or_else(|| JsError::new("vault_nothing_made"))?;
    let (iv, ct, wraps) = vault::seal_all(&payload, &aad, &creds).map_err(JsError::new)?;
    let w: Vec<_> = wraps.iter().map(|x| serde_json::json!({"cred": x.cred, "salt": vault::hex(&x.salt), "iv": vault::hex(&x.iv), "wrapped": vault::hex(&x.wrapped)})).collect();
    Ok(serde_json::json!({"local": local, "cert_sha256": cert_sha256_hex, "secret_iv": vault::hex(&iv), "secret_ct": b64(&ct), "wraps": w}).to_string())
}
/// Open the vault with ONE passkey's PRF output (b64, 32 bytes). vault_json = the /vault/open answer; wrap = the entry of that passkey. Returns the fingerprint after the key was proven live; the secret stays in the kernel.
#[wasm_bindgen]
pub fn vault_open(vault_json: &str, cred_hex: &str, prf_b64: &str) -> Result<String, JsError> {
    let v: serde_json::Value = serde_json::from_str(vault_json).map_err(|_| JsError::new("vault_bad_json"))?;
    let w = v["wraps"].as_array().and_then(|a| a.iter().find(|x| x["cred"] == cred_hex)).ok_or_else(|| JsError::new("vault_no_wrap_for_passkey"))?;
    let h = |x: &serde_json::Value| vault::unhex(x.as_str().unwrap_or("")).map_err(JsError::new);
    let aad: [u8; 32] = h(&v["aad"])?.try_into().map_err(|_| JsError::new("vault_bad_aad"))?;
    let ct = unb64(v["secret_ct"].as_str().unwrap_or(""))?;
    let payload = vault::open_with(&h(&v["secret_iv"])?, &ct, &aad, &unb64(prf_b64)?, &h(&w["salt"])?, &h(&w["iv"])?, &h(&w["wrapped"])?).map_err(JsError::new)?;
    let (secret, _rev) = vault::unpack(&payload).map_err(JsError::new)?;
    let fp = vault::prove(secret).map_err(JsError::new)?;
    HELD.with(|c| { wipe(c); *c.borrow_mut() = Some(secret.to_vec()); });
    Ok(fp)
}
/// Is a key unlocked in this tab, and prove again that it works (encrypt + decrypt + sign + verify). Empty string = locked.
#[wasm_bindgen]
pub fn vault_prove_held() -> Result<String, JsError> { match HELD.with(|c| c.borrow().clone()) { Some(s) => vault::prove(&s).map_err(JsError::new), None => Ok(String::new()) } }
/// Drop every secret this tab holds (made or opened). Called on lock, hide, close and after 5 minutes.
#[wasm_bindgen]
pub fn vault_wipe() { HELD.with(wipe); MADE.with(wipe); }

// ---- SV-3 Security Vault lock: ML-DSA-65 half of the touch (see vault_lock.rs) ----
/// The ML-DSA-65 PUBLIC key (hex, 1952 bytes) derived from this passkey's PRF output (b64, 32 bytes) and its salt (hex, 32 bytes). The private key is never returned or stored.
#[wasm_bindgen]
pub fn vault_pq_public(prf_b64: &str, salt_hex: &str) -> Result<String, JsError> {
    let salt = vault::unhex(salt_hex).map_err(JsError::new)?;
    Ok(vault::hex(&vault_lock::public(&unb64(prf_b64)?, &salt).map_err(JsError::new)?))
}
/// Unlock signature (hex) over the one-time WebAuthn challenge (hex), FIPS 204 context anexo-desk-vault-unlock-v1.
#[wasm_bindgen]
pub fn vault_pq_sign_unlock(prf_b64: &str, salt_hex: &str, challenge_hex: &str) -> Result<String, JsError> {
    let salt = vault::unhex(salt_hex).map_err(JsError::new)?; let ch = vault::unhex(challenge_hex).map_err(JsError::new)?;
    Ok(vault::hex(&vault_lock::sign(&unb64(prf_b64)?, &salt, &vault_lock::unlock_msg(&ch), vault_lock::CTX_UNLOCK).map_err(JsError::new)?))
}
/// Proof of possession (hex) for the key registration: signs the touch id, context anexo-desk-vault-pop-v1.
#[wasm_bindgen]
pub fn vault_pq_sign_pop(prf_b64: &str, salt_hex: &str, touch: f64) -> Result<String, JsError> {
    let salt = vault::unhex(salt_hex).map_err(JsError::new)?;
    Ok(vault::hex(&vault_lock::sign(&unb64(prf_b64)?, &salt, &vault_lock::pop_msg(touch as i64), vault_lock::CTX_POP).map_err(JsError::new)?))
}

// ---- awam K11.1 LV-13: the attachment key copy card (see keycopy.rs) ----
/// The ONLY door from the key copy answer to the screen: Ed25519 AND ML-DSA-65 over the same bytes, the question asked, a fresh time, SHA-256 AND SHA-512 of the exact database text, and a record that may only grow. {"state":"verified",...} | {"state":"refused","why"}.
#[wasm_bindgen]
pub fn key_copy_view(pinned_pub_hex: &str, pinned_pq_pub_hex: &str, now: f64, want_days: f64, signed: &str, prev: &str) -> String { keycopy::view(pinned_pub_hex, pinned_pq_pub_hex, now as i64, want_days as i64, signed, prev) }
/// Both fingerprints of a text, worked out in this browser: {"sha256","sha512"}.
#[wasm_bindgen]
pub fn key_copy_fingerprints(text: &str) -> String { let (a, b) = keycopy::fingerprints(text); serde_json::json!({"sha256": a, "sha512": b}).to_string() }
/// The security@anexomail.com folder of the key copy notices (SQL E283): both signatures, both fingerprints, only this mailbox and folder.
#[wasm_bindgen]
pub fn key_copy_mailbox(pinned_pub_hex: &str, pinned_pq_pub_hex: &str, now: f64, signed: &str) -> String { keycopy::mailbox(pinned_pub_hex, pinned_pq_pub_hex, now as i64, signed) }
