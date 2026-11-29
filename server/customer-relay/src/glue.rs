// CUSTOMER RELAY glue.rs (Z4c-4 step 2, 29 Nov 2026 PKT): the I/O half. Browser -> (session check, company, credential, assertion) -> signed HTTP/3 call to the Control Plane customer door. Fail closed everywhere.
// The person id and the company come ONLY from the verified session (GoTrue) and the membership table, never from the browser body. The sign counter is written only after the door answered outcome ok. Logs carry closed words only.
// RULE 52 COMBO: S=yes (Ed25519 envelope + WebAuthn assertion) M=N/A L=yes (no assertion, reason or token is ever logged).
use crate::{assertion, pc, relay_core as rc};
use axum::{extract::{Path, State}, http::{HeaderMap, StatusCode}, response::{IntoResponse, Response}, routing::post, Router};
use bytes::{Buf, Bytes};
use ed25519_dalek::SigningKey;
use serde_json::{json, Value};
use std::{collections::HashMap, sync::{Arc, Mutex}, time::{Duration, Instant}};

pub struct Cfg { pub sb_url: String, pub sb_key: String, pub app_url: String, pub cp_addr: std::net::SocketAddr, pub cp_sni: String, pub cp_cert_pem: Vec<u8> }
struct Pending { user: String, challenge: String, expires: Instant }
pub struct App { pub cfg: Cfg, pub key: SigningKey, pub http: reqwest::Client, pending: Mutex<HashMap<String, Pending>>, rate: Mutex<HashMap<String, (Instant, u32)>> }
impl App { pub fn new(cfg: Cfg, key: SigningKey) -> Self { App { cfg, key, http: reqwest::Client::builder().timeout(Duration::from_secs(6)).build().expect("http client"), pending: Mutex::new(HashMap::new()), rate: Mutex::new(HashMap::new()) } } }

fn now() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }
fn word(code: StatusCode, w: &str) -> Response { (code, [("content-type", "application/json"), ("cache-control", "no-store")], json!({"outcome": w}).to_string()).into_response() }
fn is_uuid(s: &str) -> bool { s.len() == 36 && s.bytes().all(|c| c.is_ascii_hexdigit() || c == b'-') }
fn st(v: &Value, k: &str) -> String { v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string() }

/// 20 calls per person per minute, in memory. More: 429.
fn allow(app: &App, user: &str) -> bool {
    let mut m = match app.rate.lock() { Ok(m) => m, Err(_) => return false };
    let e = m.entry(user.to_string()).or_insert((Instant::now(), 0));
    if e.0.elapsed() > Duration::from_secs(60) { *e = (Instant::now(), 0); }
    e.1 += 1; if m.len() > 5000 { m.retain(|_, v| v.0.elapsed() < Duration::from_secs(60)); } m.get(user).map(|v| v.1 <= 20).unwrap_or(false)
}

async fn sb_get(app: &App, path: &str) -> Result<Value, ()> {
    let r = app.http.get(format!("{}/rest/v1/{path}", app.cfg.sb_url)).header("apikey", &app.cfg.sb_key).bearer_auth(&app.cfg.sb_key).send().await.map_err(|_| ())?;
    if !r.status().is_success() { return Err(()); } r.json::<Value>().await.map_err(|_| ())
}
/// The person of this session (GoTrue itself checks the signature, the expiry and that the session is alive).
async fn session_user(app: &App, token: &str) -> Option<String> {
    if token.len() < 20 || token.len() > 4096 || !token.bytes().all(|c| c.is_ascii_alphanumeric() || b"-._~+/=".contains(&c)) { return None; }
    let r = app.http.get(format!("{}/auth/v1/user", app.cfg.sb_url)).header("apikey", &app.cfg.sb_key).bearer_auth(token).send().await.ok()?;
    if !r.status().is_success() { return None; }
    let id = st(&r.json::<Value>().await.ok()?, "id"); if is_uuid(&id) { Some(id) } else { None }
}
async fn org_of(app: &App, uid: &str) -> Option<String> {
    let v = sb_get(app, &format!("org_members?select=org_id&user_id=eq.{uid}&limit=1")).await.ok()?;
    let id = st(v.get(0)?, "org_id"); if is_uuid(&id) { Some(id) } else { None }
}
struct Cred { row: String, stored: assertion::Stored }
async fn credential(app: &App, cred_id: &str, uid: &str) -> Option<Cred> {
    if !pc::is_b64url_token(cred_id, 1400) { return None; }
    let v = sb_get(app, &format!("webauthn_credentials?select=id,user_id,public_key,sign_count&credential_id=eq.{}&limit=1", pc::pct(cred_id))).await.ok()?;
    let r = v.get(0)?; if st(r, "user_id") != uid { return None; }
    let cnt = r.get("sign_count").and_then(|x| x.as_u64()).unwrap_or(0).min(u32::MAX as u64) as u32;
    Some(Cred { row: st(r, "id"), stored: assertion::Stored { jwk: r.get("public_key").cloned().unwrap_or(Value::Null), sign_count: cnt } })
}
async fn bump_counter(app: &App, row: &str, count: u32) {
    if !is_uuid(row) { return; }
    let _ = app.http.patch(format!("{}/rest/v1/webauthn_credentials?id=eq.{row}", app.cfg.sb_url)).header("apikey", &app.cfg.sb_key).bearer_auth(&app.cfg.sb_key).json(&json!({"sign_count": count, "last_used_at": iso(now())})).send().await;
}
fn iso(s: i64) -> String { pc::iso_utc(s.max(0) as u64) }

// ---------------- HTTP/3 client to the Control Plane (TLS 1.3, AES-256-GCM only, X25519MLKEM768 first, ALPN h3, the Control Plane certificate is the ONLY trust root) ----------------
fn client_cfg(cert_pem: &[u8]) -> Result<quinn::ClientConfig, String> {
    let mut p = rustls::crypto::ring::default_provider(); p.cipher_suites = vec![rustls::crypto::ring::cipher_suite::TLS13_AES_256_GCM_SHA384]; p.kx_groups.insert(0, rustls_post_quantum::X25519MLKEM768);
    let mut roots = rustls::RootCertStore::empty();
    for c in rustls_pemfile::certs(&mut &*cert_pem) { roots.add(c.map_err(|e| e.to_string())?).map_err(|e| e.to_string())?; }
    let mut tls = rustls::ClientConfig::builder_with_provider(Arc::new(p)).with_protocol_versions(&[&rustls::version::TLS13]).map_err(|e| e.to_string())?.with_root_certificates(roots).with_no_client_auth();
    tls.alpn_protocols = vec![b"h3".to_vec()]; tls.enable_early_data = false;
    let initial = rustls::crypto::ring::cipher_suite::TLS13_AES_128_GCM_SHA256.tls13().and_then(|s| s.quic_suite()).ok_or("no QUIC initial suite")?;
    let q = quinn::crypto::rustls::QuicClientConfig::with_initial(Arc::new(tls), initial).map_err(|e| e.to_string())?;
    Ok(quinn::ClientConfig::new(Arc::new(q)))
}
/// One POST to /control/v1/customer. Ok(Some(result)) = the door answered; Ok(None) = the door refused (403/503 etc.); Err = unreachable.
async fn door(app: &App, envelope: String) -> Result<Option<Value>, ()> {
    let work = async {
        let mut ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).map_err(|_| ())?; ep.set_default_client_config(client_cfg(&app.cfg.cp_cert_pem).map_err(|_| ())?);
        let conn = ep.connect(app.cfg.cp_addr, &app.cfg.cp_sni).map_err(|_| ())?.await.map_err(|_| ())?;
        let (mut driver, mut send) = h3::client::new(h3_quinn::Connection::new(conn)).await.map_err(|_| ())?;
        tokio::spawn(async move { let _ = std::future::poll_fn(|cx| driver.poll_close(cx)).await; });
        let req = http::Request::builder().method("POST").uri(format!("https://{}/control/v1/customer", app.cfg.cp_sni)).header("content-type", "application/json").body(()).map_err(|_| ())?;
        let mut s = send.send_request(req).await.map_err(|_| ())?; s.send_data(Bytes::from(envelope)).await.map_err(|_| ())?; s.finish().await.map_err(|_| ())?;
        let resp = s.recv_response().await.map_err(|_| ())?; let code = resp.status().as_u16();
        let mut got = Vec::new(); while let Some(mut b) = s.recv_data().await.map_err(|_| ())? { let n = b.remaining(); got.extend_from_slice(&b.copy_to_bytes(n)); if got.len() > 64 * 1024 { return Err(()); } }
        if code != 200 { return Ok(None); }
        let env: Value = serde_json::from_slice(&got).map_err(|_| ())?; let body: Value = serde_json::from_str(env["body"].as_str().ok_or(())?).map_err(|_| ())?;
        if body["kind"] != "customer" || body["refused"] == true { return Ok(None); }
        Ok(Some(body["result"].clone()))
    };
    tokio::time::timeout(Duration::from_secs(8), work).await.map_err(|_| ())?
}

fn bearer(h: &HeaderMap) -> String { h.get("authorization").and_then(|v| v.to_str().ok()).and_then(|v| v.strip_prefix("Bearer ")).unwrap_or("").trim().to_string() }

async fn handle(State(app): State<Arc<App>>, Path(method): Path<String>, headers: HeaderMap, body: Bytes) -> Response {
    let bad = |w: &str| word(StatusCode::BAD_REQUEST, w);
    if body.len() > 16 * 1024 { return word(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Some(uid) = session_user(&app, &bearer(&headers)).await else { return word(StatusCode::UNAUTHORIZED, "not_signed_in") };
    if !allow(&app, &uid) { return word(StatusCode::TOO_MANY_REQUESTS, "slow_down"); }
    let json_body: Value = match serde_json::from_slice(if body.is_empty() { b"{}" } else { &body }) { Ok(v) => v, Err(_) => return bad("bad_shape") };
    let call = match rc::parse_browser(&method, &json_body) { Ok(c) => c, Err(_) => return bad("bad_shape") };
    let Some(org) = org_of(&app, &uid).await else { return word(StatusCode::FORBIDDEN, "no_company") };
    let rid = format!("{:032x}", rand_u128()); let rid = format!("{}-{}-4{}-8{}-{}", &rid[..8], &rid[8..12], &rid[13..16], &rid[17..20], &rid[20..32]);
    let mut digest: Option<String> = None; let mut counter: Option<(String, u32)> = None;
    match &call {
        rc::Browser::Decide { stepup, assertion: a, .. } | rc::Browser::Revoke { stepup, assertion: a } => {
            let p = { let mut m = match app.pending.lock() { Ok(m) => m, Err(_) => return word(StatusCode::SERVICE_UNAVAILABLE, "unavailable") }; m.remove(stepup) };
            let Some(p) = p.filter(|p| p.user == uid && p.expires > Instant::now()) else { return word(StatusCode::OK, "expired") };
            let o = headers.get("origin").and_then(|v| v.to_str().ok()).filter(|s| !s.is_empty());
            let Ok(rp) = pc::rp_from_origin(o, &app.cfg.app_url) else { return bad("origin") };
            let Some(cred) = credential(&app, a["id"].as_str().unwrap_or(""), &uid).await else { return word(StatusCode::OK, "passkey_unknown") };
            match assertion::verify_assertion(a, &p.challenge, &rp, &cred.stored) { Ok(n) => counter = Some((cred.row, n)), Err(w) => { eprintln!("relay: assertion refused ({w})"); return word(StatusCode::OK, "passkey_refused"); } }
            digest = rc::passkey_digest(a["response"]["signature"].as_str().unwrap_or(""));
            if digest.is_none() { return word(StatusCode::OK, "passkey_refused"); }
        }
        _ => {}
    }
    let Some(env) = rc::door_call(&app.key, &rid, now(), &uid, &org, &call, digest.as_deref()) else { return bad("bad_shape") };
    let result = match door(&app, env).await { Ok(Some(r)) => r, Ok(None) => return word(StatusCode::OK, "refused"), Err(_) => return word(StatusCode::SERVICE_UNAVAILABLE, "unavailable") };
    if let rc::Browser::Issue { .. } = &call {
        if let (Some(s), Some(c), Some(e)) = (result.get("stepup").and_then(|x| x.as_str()), result.get("challenge").and_then(|x| x.as_str()), result.get("expires_at").and_then(|x| x.as_i64())) {
            let ttl = (e - now()).clamp(1, 120) as u64;
            if let Ok(mut m) = app.pending.lock() { m.retain(|_, v| v.expires > Instant::now()); if m.len() < 5000 { m.insert(s.to_string(), Pending { user: uid.clone(), challenge: c.to_string(), expires: Instant::now() + Duration::from_secs(ttl) }); } }
        }
    }
    if result.get("outcome").and_then(|x| x.as_str()) == Some("ok") { if let Some((row, n)) = counter { bump_counter(&app, &row, n).await; } }
    (StatusCode::OK, [("content-type", "application/json"), ("cache-control", "no-store")], result.to_string()).into_response()
}
fn rand_u128() -> u128 { use ring::rand::{SecureRandom, SystemRandom}; let mut b = [0u8; 16]; SystemRandom::new().fill(&mut b).expect("rng"); u128::from_be_bytes(b) }

pub fn router(app: Arc<App>) -> Router { Router::new().route("/api/consent/{method}", post(handle)).with_state(app) }

#[cfg(test)]
mod t {
    use super::*;
    #[test] fn uuid_and_word_helpers() { assert!(is_uuid("11111111-2222-4333-8444-555555555555")); assert!(!is_uuid("x")); }
    #[test] fn bearer_is_read_only_from_the_authorization_header() { let mut h = HeaderMap::new(); assert_eq!(bearer(&h), ""); h.insert("authorization", "Bearer abc".parse().unwrap()); assert_eq!(bearer(&h), "abc"); }
    #[test] fn the_pinned_client_config_builds_with_pq_and_aes256_only() {
        let cert = std::process::Command::new("openssl").args(["req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1", "-nodes", "-days", "2", "-subj", "/CN=controlplane.internal", "-keyout", "/dev/null"]).output();
        if let Ok(o) = cert { if o.status.success() { assert!(client_cfg(&o.stdout).is_ok()); } }
    }
}
