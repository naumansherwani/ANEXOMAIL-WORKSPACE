// ANEXOMAIL ADMIN DESK signed.rs (R3d stage B, 22 Nov 2026): Rule 52 on the wire. Every /desk/v1/* answer behind this layer is SIGNED with the
// Desk's OWN Ed25519 key (sign.rs) and bound to the caller's nonce + method + path; every call after sign-in must carry the HKDF/HMAC request MAC.
// The Desk kernel in the browser (admin-desk/kernel) refuses any answer that is not signed this way. Key file: DESK_SIGN_SEED_FILE (default
// /etc/anexomail-desk/sign.seed, 64 hex, written once by desk-install, owner anexomail-desk, mode 400). No key = 503, never an unsigned answer.
use crate::http_sig;
use crate::{door, sign};
use axum::{body::{to_bytes, Body}, extract::Request, http::{header, HeaderValue, StatusCode}, middleware::Next, response::{IntoResponse, Response}};
use std::sync::{Mutex, OnceLock};

const SEED_FILE: &str = "/etc/anexomail-desk/sign.seed";
const MAX_REQ: usize = 64 * 1024;
const MAX_RES: usize = 4 * 1024 * 1024;
static SIGNER: OnceLock<Option<sign::Signer>> = OnceLock::new();
static NONCES: Mutex<Option<sign::NonceCache>> = Mutex::new(None);

/// Phase C: the same replay cache the doors use (one nonce, once, per session token) for the WebTransport hello.
pub fn nonce_fresh(token: &str, nonce: &str) -> bool {
    let who = sign::sha256_hex(token.as_bytes());
    NONCES.lock().map(|mut g| g.get_or_insert_with(Default::default).fresh(&who, nonce, now())).unwrap_or(false)
}
/// Phase C: a stream frame sealed with the Desk key exactly like a door answer (method "WT", path "/wt/bridge/<track>"), so the kernel's one verify path accepts it.
pub fn seal_frame(path: &str, nonce: &str, body: &str) -> Option<String> { signer().map(|s| s.envelope("WT", path, nonce, now(), body)) }
pub fn now_secs() -> i64 { now() }
#[cfg(test)] pub fn public_hex() -> Option<String> { signer().map(|s| s.public_hex()) }

pub fn init() {
    let path = std::env::var("DESK_SIGN_SEED_FILE").unwrap_or_else(|_| SEED_FILE.to_string());
    let s = match std::fs::read_to_string(&path) {
        Ok(t) => match sign::Signer::from_seed_hex(&t) { Ok(s) => { eprintln!("desk: Rule 52 signing key ready (ed25519, kid {})", s.kid()); Some(s) } Err(e) => { eprintln!("desk: signing key REFUSED ({path}): {e}"); None } },
        Err(e) => { eprintln!("desk: signing key missing ({path}): {e}; signed doors answer 503"); None }
    };
    let _ = SIGNER.set(s);
}
/// Bridge probe: a real sign + verify round trip with the Desk key. False when the key is missing or broken (never a cached answer).
pub fn selftest() -> bool {
    use ed25519_dalek::{Signature, Verifier, VerifyingKey};
    let Some(s) = signer() else { return false };
    let env = s.envelope("GET", "/desk/v1/probe", "00112233445566778899aabbccddeeff", now(), "{}");
    let Ok(e) = serde_json::from_str::<serde_json::Value>(&env) else { return false };
    let (Some(pubk), Some(sig), Some(body), Some(ts)) = (sign::unhex(&s.public_hex()), e["sig"].as_str().and_then(sign::unhex), e["body"].as_str(), e["ts"].as_i64()) else { return false };
    let Ok(arr) = <[u8; 32]>::try_from(pubk) else { return false };
    let (Ok(vk), Ok(sg)) = (VerifyingKey::from_bytes(&arr), Signature::from_slice(&sig)) else { return false };
    vk.verify(&sign::message("GET", "/desk/v1/probe", "00112233445566778899aabbccddeeff", ts, body.as_bytes()), &sg).is_ok()
}
pub(crate) fn signer() -> Option<&'static sign::Signer> { SIGNER.get().and_then(|s| s.as_ref()) }
fn now() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }
fn plain(status: StatusCode, err: &str) -> Response { (status, [(header::CONTENT_TYPE, "application/json")], serde_json::json!({"error": err}).to_string()).into_response() }
fn hdr<'a>(r: &'a Request, k: &str) -> Option<&'a str> { r.headers().get(k).and_then(|v| v.to_str().ok()) }

// The public half, unsigned by nature (it is what the kernel pins on first sight; a later change of kid is refused by the kernel).
pub async fn key() -> Response {
    match signer() {
        Some(s) => (StatusCode::OK, [(header::CONTENT_TYPE, "application/json")], { let mut j = serde_json::json!({"v":1,"alg":"ed25519","kid":s.kid(),"pub":s.public_hex(),"aud":"desk"}); if let Some(q) = crate::pq::signer() { j["pq"] = serde_json::json!({"alg":"ml-dsa-65","kid":q.kid(),"pub":q.public_hex(),"ctx":String::from_utf8_lossy(crate::pq::CTX)}); } j.to_string() }).into_response(),
        None => plain(StatusCode::SERVICE_UNAVAILABLE, "signing_not_configured"),
    }
}
pub async fn ping() -> Response { (StatusCode::OK, [(header::CONTENT_TYPE, "application/json")], serde_json::json!({"pong": now()}).to_string()).into_response() }

// Paths that need no session (the sign-in itself): the answer is still signed, only the request MAC is not possible yet.
fn pre_session(path: &str) -> bool { path == "/desk/v1/auth/login" }

pub async fn guard(req: Request, next: Next) -> Response {
    let Some(s) = signer() else { return plain(StatusCode::SERVICE_UNAVAILABLE, "signing_not_configured") };
    let method = req.method().as_str().to_string();
    let path = req.uri().path().to_string();
    if req.uri().query().is_some() { return plain(StatusCode::BAD_REQUEST, "query_not_allowed"); }
    let Some(nonce) = hdr(&req, "x-desk-nonce").filter(|n| sign::nonce_ok(n)).map(str::to_string) else { return plain(StatusCode::BAD_REQUEST, "unsigned_request") };
    let sealed = |status: StatusCode, body: String| -> Response {
        let mut r = (status, s.envelope(&method, &path, &nonce, now(), &body)).into_response();
        r.headers_mut().insert(header::CONTENT_TYPE, HeaderValue::from_static("application/json")); r
    };
    let mac = hdr(&req, "x-desk-mac").map(str::to_string);
    let ts = hdr(&req, "x-desk-ts").and_then(|t| t.parse::<i64>().ok());
    let token = door::token_of(req.headers());
    // B13 T4f: literal RFC 9421 headers (built by the kernel); verified IN ADDITION to the old MAC whenever present
    let (sig_in, sig_val) = (hdr(&req, "signature-input").map(str::to_string), hdr(&req, "signature").map(str::to_string));
    let (dig, ctype) = (hdr(&req, "content-digest").map(str::to_string), hdr(&req, "content-type").map(str::to_string));
    let (parts, body) = req.into_parts();
    let Ok(bytes) = to_bytes(body, MAX_REQ).await else { return sealed(StatusCode::PAYLOAD_TOO_LARGE, serde_json::json!({"error":"too_large"}).to_string()) };
    if !pre_session(&path) {
        let (Some(t), Some(m), Some(ts)) = (token.as_deref(), mac.as_deref(), ts) else { return sealed(StatusCode::UNAUTHORIZED, serde_json::json!({"error":"unsigned_request"}).to_string()) };
        if let Err(e) = sign::verify_req(t, &method, &path, &nonce, ts, &bytes, m, now()) { return sealed(StatusCode::UNAUTHORIZED, serde_json::json!({"error": e}).to_string()); }
        // t4f_replay_bound: when a signature is present its nonce must equal x-desk-nonce (checked in http_sig::verify) and that nonce is accepted ONCE by the per-session replay cache below
        // vault_sig_required: a request under the vault prefix without the literal RFC 9421 signature is refused (the old MAC alone is never enough there)
        if path.starts_with(http_sig::VAULT_PREFIX) && (sig_in.is_none() || sig_val.is_none()) { eprintln!("desk http-sig refused: sig_required"); return sealed(StatusCode::UNAUTHORIZED, serde_json::json!({"error":"sig_required"}).to_string()); }
        if sig_in.is_some() || sig_val.is_some() {
            let (Some(si), Some(sv)) = (sig_in.as_deref(), sig_val.as_deref()) else { eprintln!("desk http-sig refused: sig_bad_input"); return sealed(StatusCode::UNAUTHORIZED, serde_json::json!({"error":"sig_bad_input"}).to_string()) };
            if let Err(w) = http_sig::verify(t, &method, &path, ctype.as_deref(), dig.as_deref(), &bytes, &nonce, si, sv, now()) { eprintln!("desk http-sig refused: {w}"); return sealed(StatusCode::UNAUTHORIZED, serde_json::json!({"error": w}).to_string()); }
        }
        let who = sign::sha256_hex(t.as_bytes());
        let fresh = NONCES.lock().map(|mut g| g.get_or_insert_with(Default::default).fresh(&who, &nonce, now())).unwrap_or(false);
        if !fresh { return sealed(StatusCode::UNAUTHORIZED, serde_json::json!({"error":"replayed_request"}).to_string()); }
    }
    let res = next.run(Request::from_parts(parts, Body::from(bytes))).await;
    let (mut rp, rb) = res.into_parts();
    let Ok(out) = to_bytes(rb, MAX_RES).await else { return sealed(StatusCode::INTERNAL_SERVER_ERROR, serde_json::json!({"error":"answer_too_large"}).to_string()) };
    let body = String::from_utf8_lossy(&out).into_owned();
    rp.headers.insert(header::CONTENT_TYPE, HeaderValue::from_static("application/json"));
    rp.headers.remove(header::CONTENT_LENGTH);
    Response::from_parts(rp, Body::from(s.envelope(&method, &path, &nonce, now(), &body)))
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::{routing::get, Router, middleware};
    use tower::ServiceExt;
    const NONCE: &str = "00112233445566778899aabbccddeeff";
    fn app() -> Router {
        let f = std::env::temp_dir().join("desk-sign-test.seed");
        std::fs::write(&f, "0202020202020202020202020202020202020202020202020202020202020202").unwrap();
        unsafe { std::env::set_var("DESK_SIGN_SEED_FILE", &f); }
        init();
        Router::new().route("/desk/v1/sig/ping", get(ping)).layer(middleware::from_fn(guard))
    }
    async fn call(a: Router, nonce: Option<&str>, tok: Option<&str>, mac: Option<String>, ts: i64) -> (StatusCode, String) {
        let mut b = Request::builder().uri("/desk/v1/sig/ping");
        if let Some(n) = nonce { b = b.header("x-desk-nonce", n); }
        if let Some(t) = tok { b = b.header("authorization", format!("Bearer {t}")); }
        if let Some(m) = mac { b = b.header("x-desk-mac", m).header("x-desk-ts", ts.to_string()); }
        let r = a.oneshot(b.body(Body::empty()).unwrap()).await.unwrap();
        let st = r.status(); (st, String::from_utf8(to_bytes(r.into_body(), 1 << 20).await.unwrap().to_vec()).unwrap())
    }
    fn verify(env: &str, nonce: &str) -> Option<String> {
        use ed25519_dalek::{Signature, Verifier, VerifyingKey};
        let e: serde_json::Value = serde_json::from_str(env).ok()?; let s = signer()?;
        let vk = VerifyingKey::from_bytes(&sign::unhex(&s.public_hex())?.try_into().ok()?).ok()?;
        let sig = Signature::from_slice(&sign::unhex(e["sig"].as_str()?)?).ok()?;
        let body = e["body"].as_str()?;
        vk.verify(&sign::message("GET", "/desk/v1/sig/ping", nonce, e["ts"].as_i64()?, body.as_bytes()), &sig).ok()?; Some(body.to_string())
    }
    #[tokio::test] async fn bridge_signer_probe_is_a_real_round_trip() { let _ = app(); assert!(selftest()); }
    #[tokio::test] async fn sealed_door_signs_good_calls_and_refuses_bad_ones() {
        let a = app(); let t = "ef".repeat(32); let ts = now();
        let (st, _) = call(a.clone(), None, Some(&t), None, ts).await; assert_eq!(st, StatusCode::BAD_REQUEST);
        let (st, body) = call(a.clone(), Some(NONCE), None, None, ts).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, NONCE).unwrap().contains("unsigned_request"));
        let mac = sign::req_mac(&t, "GET", "/desk/v1/sig/ping", NONCE, ts, b"");
        let (st, body) = call(a.clone(), Some(NONCE), Some(&t), Some(mac.clone()), ts).await; assert_eq!(st, StatusCode::OK);
        assert!(verify(&body, NONCE).unwrap().contains("pong"), "signed answer must verify");
        assert!(verify(&body.replace("pong", "pang"), NONCE).is_none(), "tampered answer must fail");
        let (st, body) = call(a.clone(), Some(NONCE), Some(&t), Some(mac), ts).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, NONCE).unwrap().contains("replayed_request"));
        let n2 = "ffeeddccbbaa99887766554433221100"; let bad = sign::req_mac(&"aa".repeat(32), "GET", "/desk/v1/sig/ping", n2, ts, b"");
        let (st, body) = call(a, Some(n2), Some(&t), Some(bad), ts).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, n2).unwrap().contains("bad_mac"));
    }
    async fn call_sig(a: Router, nonce: &str, tok: &str, mac: String, ts: i64, sig_in: Option<String>, sig: Option<String>) -> (StatusCode, String) {
        let mut b = Request::builder().uri("/desk/v1/sig/ping").header("x-desk-nonce", nonce).header("authorization", format!("Bearer {tok}")).header("x-desk-mac", mac).header("x-desk-ts", ts.to_string());
        if let Some(i) = sig_in { b = b.header("signature-input", i); }
        if let Some(s) = sig { b = b.header("signature", s); }
        let r = a.oneshot(b.body(Body::empty()).unwrap()).await.unwrap();
        let st = r.status(); (st, String::from_utf8(to_bytes(r.into_body(), 1 << 20).await.unwrap().to_vec()).unwrap())
    }
    // B13 T4f: the guard verifies the literal RFC 9421 signature IN ADDITION to the old MAC: good passes, bad is refused with a closed word, and a signed nonce is still accepted once
    #[tokio::test] async fn rfc9421_signature_is_verified_by_the_guard_and_bad_ones_are_refused() {
        let a = app(); let t = "12".repeat(32); let ts = now(); let p = "/desk/v1/sig/ping";
        let mk = |n: &str| (sign::req_mac(&t, "GET", p, n, ts, b""), http_sig::test_headers_no_body(&t, "GET", p, n, ts));
        let (m, (i, s)) = mk(NONCE);
        let (st, body) = call_sig(a.clone(), NONCE, &t, m.clone(), ts, Some(i.clone()), Some(s.clone())).await; assert_eq!(st, StatusCode::OK); assert!(verify(&body, NONCE).unwrap().contains("pong"));
        let (st, body) = call_sig(a.clone(), NONCE, &t, m, ts, Some(i), Some(s)).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, NONCE).unwrap().contains("replayed_request"), "the same signed call twice is a replay");
        let n2 = "ffeeddccbbaa99887766554433221100"; let (m2, (i2, s2)) = mk(n2);
        let (st, body) = call_sig(a.clone(), n2, &t, m2.clone(), ts, Some(i2.clone()), Some(s2.replace("desk=:", "desk=:A"))).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, n2).unwrap().contains("sig_bad_signature_header"));
        let n3 = "0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f"; let (m3, (i3, s3)) = mk(n3); let (_, (_, other)) = mk("1e1e1e1e1e1e1e1e1e1e1e1e1e1e1e1e");
        let (st, body) = call_sig(a.clone(), n3, &t, m3.clone(), ts, Some(i3.clone()), Some(other)).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, n3).unwrap().contains("sig_mismatch"));
        let (st, body) = call_sig(a.clone(), n3, &t, m3.clone(), ts, Some(i3.clone()), None).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, n3).unwrap().contains("sig_bad_input"), "Signature-Input without Signature is refused");
        let n4 = "abababababababababababababababab"; let (m4, (i4, s4)) = mk(n4);
        let (st, body) = call_sig(a, n3, &t, m3, ts, Some(i4), Some(s4)).await; assert_eq!(st, StatusCode::UNAUTHORIZED); assert!(verify(&body, n3).unwrap().contains("sig_nonce_mismatch"), "signed nonce must equal x-desk-nonce"); let _ = (n4, m4, s3);
    }
}
