// ANEXOMAIL ADMIN DESK KERNEL lib.rs (R3d): the browser side of Rule 52 for the Desk. Pure Rust in wire.rs; the WASM exports below are thin.
// The page NEVER trusts a Desk answer by itself: verify_answer() must return the body, or the call is refused.
pub mod wire;
pub mod keylog;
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
