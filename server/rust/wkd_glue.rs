// wkd_glue (AW-PQC N5, his 23 Dec 2026 08:35 and 08:51 words): the public key directory for Business Max and the witness doors of the key log.
// ============================================================================
// GET/HEAD /.well-known/openpgpkey/{*rest}  (Web Key Directory, draft-koch-openpgp-webkey-service-22, direct and advanced form; Host header names the domain)
//   hu/<hu>?l=<local>          the binary key (application/octet-stream), ONLY what SQL E266 wkd_lookup266 answers: Business Max, active mailbox, domain
//                              verified with all five ticks (or anexomail.com), company and mailbox not hidden, the key E260/E261 hands out right now.
//                              Every refusal is the SAME 404 with no body words (nobody learns if an address exists). Cache-Control max-age 30 (a revoked Max key
//                              stops within 30 s, his 22 Dec word). Access-Control-Allow-Origin * (the draft lets other mail programs fetch it).
//   hu/<hu>/receipt?l=<local>  Anexomail's own addition: the RFC 9162 inclusion proof of that key in the company's directory tree and the newest head signed by
//                              this engine with Ed25519 AND ML-DSA-65 (wkd_receipt266), so a device can check the key was published, not slipped in.
//   policy                     "mailbox-only / protocol-version: 22" only where a directory exists (wkd_policy266), else 404.
//   /wkd/tls-ask (local only): Caddy's on-demand certificate question for openpgpkey.<domain>; yes only for a domain with a Max directory.
//   A brake per network address (120 answers a minute); every served key counts one in wkd_served266 (numbers only, never who asked).
// SIGNER: every 60 s the companies whose directory changed (wkd_heads_due266) get a new head: the engine rebuilds the text itself, refuses a text that differs from the
//   database's, signs it (ansign sign_statement: Ed25519 AND ML-DSA-65) and stores it through wkd_head_store266 (which recomputes size and root). WKD_HEAD_SIGNING=off stops it.
// WITNESS DOORS (public procs, login = the E225 witness name + token through orghead_glue::witness_login, C2SP tlog-witness rules):
//   wkd.witness.feed    the newest key-log head, the size this witness held and the RFC 9162 consistency proof between them (wkd_witness_feed266)
//   wkd.witness.cosign  the witness's cosignature; THIS engine verifies Ed25519 AND ML-DSA-65 with the keys the witness registered (org_witness_keys225) before the
//                       database is asked; the database then refuses a size going back (409 with the size it holds), a root that differs or an inconsistent history
//                       (422, kept as split-view evidence), a stale time (422) and an unknown witness (404). Only our own server and the Storage Box can be witnesses (E224).
// ============================================================================

use crate::wkd_core as wc;
use axum::{
    http::{header, HeaderMap, HeaderValue, StatusCode, Uri},
    response::IntoResponse,
};
use base64::Engine;
use serde_json::{json, Value};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

type Resp = axum::response::Response;

/// The rpc hook of the installer: wkd has no procedure for a signed-in person.
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

pub fn public_owns(proc: &str) -> bool {
    matches!(proc, "wkd.witness.feed" | "wkd.witness.cosign")
}

const COSIG_CTX: &[u8] = b"anexo-awam-wkdcosig-v1";

static BRAKE: OnceLock<Mutex<std::collections::HashMap<String, (Instant, u32)>>> = OnceLock::new();

fn client_key(h: &HeaderMap) -> String {
    h.get("x-forwarded-for").and_then(|v| v.to_str().ok()).and_then(|v| v.split(',').next()).map(|s| s.trim().chars().take(64).collect::<String>()).filter(|s| !s.is_empty()).unwrap_or_else(|| "local".to_string())
}

/// true = this address asked too often in the last minute. The table is emptied when it grows (a flood of addresses cannot eat memory).
fn braked(who: &str) -> bool {
    let Ok(mut g) = BRAKE.get_or_init(|| Mutex::new(Default::default())).lock() else { return false };
    if g.len() > 4096 {
        g.clear();
    }
    let e = g.entry(who.to_string()).or_insert((Instant::now(), 0));
    if e.0.elapsed() > Duration::from_secs(60) {
        *e = (Instant::now(), 0);
    }
    e.1 = e.1.saturating_add(1);
    e.1 > wc::BRAKE_PER_MIN
}

fn plain(status: StatusCode, ctype: &'static str, body: Vec<u8>) -> Resp {
    let mut r = (status, body).into_response();
    let h = r.headers_mut();
    h.insert(header::CONTENT_TYPE, HeaderValue::from_static(ctype));
    h.insert(header::ACCESS_CONTROL_ALLOW_ORIGIN, HeaderValue::from_static("*"));
    h.insert(header::X_CONTENT_TYPE_OPTIONS, HeaderValue::from_static("nosniff"));
    if let Ok(v) = HeaderValue::from_str(&format!("public, max-age={}", wc::MAX_AGE_S)) {
        h.insert(header::CACHE_CONTROL, v);
    }
    r
}

fn not_found() -> Resp {
    let mut r = plain(StatusCode::NOT_FOUND, "text/plain; charset=utf-8", Vec::new());
    r.headers_mut().insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    r
}

/// GET and HEAD of /.well-known/openpgpkey/{*rest} (axum answers HEAD from the GET handler without the body).
pub async fn serve(headers: HeaderMap, uri: Uri) -> Resp {
    if braked(&client_key(&headers)) {
        let mut r = plain(StatusCode::TOO_MANY_REQUESTS, "text/plain; charset=utf-8", Vec::new());
        r.headers_mut().insert(header::RETRY_AFTER, HeaderValue::from_static("60"));
        return r;
    }
    let host = headers.get(header::HOST).and_then(|v| v.to_str().ok()).unwrap_or("");
    let Some(rest) = uri.path().strip_prefix("/.well-known/openpgpkey/") else { return not_found() };
    let Some(ask) = wc::parse(host, rest) else { return not_found() };
    let local = match wc::local_from_query(uri.query()) {
        Ok(l) => l,
        Err(()) => return not_found(),
    };
    match ask {
        wc::Ask::Policy { domain } => match crate::sb_rpc("wkd_policy266", json!({ "p_domain": domain })).await {
            Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) && v.get("text").and_then(|x| x.as_str()) == Some(wc::POLICY_TEXT) => {
                plain(StatusCode::OK, "text/plain; charset=utf-8", wc::POLICY_TEXT.as_bytes().to_vec())
            }
            _ => not_found(),
        },
        wc::Ask::Key { domain, hu } => {
            if let Some(l) = &local {
                if wc::hu_of(l).as_deref() != Some(hu.as_str()) {
                    return not_found();
                }
            }
            let v = match crate::sb_rpc("wkd_lookup266", json!({ "p_domain": domain, "p_hu": hu, "p_local": local })).await {
                Ok(v) => v,
                Err(_) => {
                    let mut r = plain(StatusCode::SERVICE_UNAVAILABLE, "text/plain; charset=utf-8", Vec::new());
                    r.headers_mut().insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
                    return r;
                }
            };
            if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
                return not_found();
            }
            let Some(bytes) = v.get("key").and_then(|x| x.as_str()).and_then(|b| base64::engine::general_purpose::STANDARD.decode(b.replace(['\n', '\r'], "")).ok()) else {
                return not_found();
            };
            // the bytes must be the bytes the database hashed (key512 of E260); a difference is never served
            use sha2::{Digest, Sha512};
            let got512: String = Sha512::digest(&bytes).iter().map(|b| format!("{b:02x}")).collect();
            if bytes.is_empty() || v.get("key512").and_then(|x| x.as_str()) != Some(got512.as_str()) {
                eprintln!("wkd: key bytes differ from their SHA-512 in the database; not served");
                return not_found();
            }
            if let Some(org) = v.get("org_id").and_then(|x| x.as_str()) {
                let org = org.to_string();
                tokio::spawn(async move {
                    let _ = crate::sb_rpc("wkd_served_add266", json!({ "p_org": org })).await;
                });
            }
            plain(StatusCode::OK, "application/octet-stream", bytes)
        }
        wc::Ask::Receipt { domain, hu } => {
            let Some(l) = local.filter(|l| wc::hu_of(l).as_deref() == Some(hu.as_str())) else { return not_found() };
            match crate::sb_rpc("wkd_receipt266", json!({ "p_domain": domain, "p_hu": hu, "p_local": l })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {
                    let body = serde_json::to_vec(&json!({ "receipt": v, "path": wc::HEAD_PATH, "alg": ["ed25519", "ml-dsa-65"] })).unwrap_or_default();
                    plain(StatusCode::OK, "application/json", body)
                }
                _ => not_found(),
            }
        }
    }
}

/// GET /wkd/tls-ask?domain=openpgpkey.<domain>: the question Caddy asks before it fetches a certificate on demand for the advanced WKD host.
/// 200 ONLY when <domain> has a Business Max directory (wkd_domain_ok266); everything else 404, so nobody can make the server request certificates for random names.
/// Only from this machine (no x-forwarded-for); a call through the public front is refused.
pub async fn tls_ask(headers: HeaderMap, uri: Uri) -> Resp {
    if headers.contains_key("x-forwarded-for") {
        return not_found();
    }
    let host = headers.get(header::HOST).and_then(|v| v.to_str().ok()).unwrap_or("");
    if !(host.starts_with("127.0.0.1") || host.starts_with("localhost") || host.starts_with("[::1]")) {
        return not_found();
    }
    let q = uri.query().unwrap_or("");
    let name = q.split('&').find_map(|p| p.strip_prefix("domain=")).unwrap_or("");
    // SQL E273 (his 24 Dec 2026 word: MTA-STS for every package): the ONE ask address Caddy has also answers for mta-sts.<domain>, and only for a verified
    // company domain whose package includes it (mail_trust_domain_ok273). Same local-only rule, same brake, its own cache key.
    if let Some(mbase) = crate::mtasts_core::ask_domain(name) {
        let key = format!("mta-sts:{mbase}");
        if let Some(yes) = ask_cache_get(&key) {
            return if yes { plain(StatusCode::OK, "text/plain; charset=utf-8", Vec::new()) } else { not_found() };
        }
        if braked("tls-ask") {
            return not_found();
        }
        let yes = crate::mtasts_glue::tls_ask_ok(&mbase).await;
        ask_cache_put(&key, yes);
        return if yes { plain(StatusCode::OK, "text/plain; charset=utf-8", Vec::new()) } else { not_found() };
    }
    let Some(base) = wc::domain_norm(name).and_then(|d| d.strip_prefix("openpgpkey.").map(str::to_string)).and_then(|d| wc::domain_norm(&d)) else { return not_found() };
    if let Some(yes) = ask_cache_get(&base) {
        return if yes { plain(StatusCode::OK, "text/plain; charset=utf-8", Vec::new()) } else { not_found() };
    }
    if braked("tls-ask") {
        return not_found();
    }
    let yes = matches!(crate::sb_rpc("wkd_domain_ok266", json!({ "p_domain": base })).await, Ok(Value::Bool(true)));
    ask_cache_put(&base, yes);
    if yes { plain(StatusCode::OK, "text/plain; charset=utf-8", Vec::new()) } else { not_found() }
}

fn ask_cache() -> &'static Mutex<std::collections::HashMap<String, (bool, Instant)>> {
    static C: OnceLock<Mutex<std::collections::HashMap<String, (bool, Instant)>>> = OnceLock::new();
    C.get_or_init(|| Mutex::new(std::collections::HashMap::new()))
}
fn ask_cache_get(d: &str) -> Option<bool> {
    let m = ask_cache().lock().ok()?;
    m.get(d).filter(|(_, at)| at.elapsed() < Duration::from_secs(60)).map(|(v, _)| *v)
}
fn ask_cache_put(d: &str, v: bool) {
    if let Ok(mut m) = ask_cache().lock() {
        if m.len() > 5000 { m.retain(|_, (_, at)| at.elapsed() < Duration::from_secs(60)); }
        m.insert(d.to_string(), (v, Instant::now()));
    }
}

fn sha256_hex(s: &str) -> String {
    use sha2::{Digest, Sha256};
    Sha256::digest(s.as_bytes()).iter().map(|b| format!("{b:02x}")).collect()
}

/// One round of the signer: every company whose directory changed gets ONE new signed head. Returns how many were stored.
async fn sign_round() -> usize {
    let Ok(due) = crate::sb_rpc("wkd_heads_due266", json!({ "p_limit": 50 })).await else { return 0 };
    let mut stored = 0;
    for d in due.as_array().cloned().unwrap_or_default() {
        let Some(org) = d.get("org_id").and_then(|x| x.as_str()).map(str::to_string) else { continue };
        let Ok(next) = crate::sb_rpc("wkd_head_next266", json!({ "p_org": org })).await else { continue };
        if next.get("ok").and_then(|x| x.as_bool()) != Some(true) {
            continue;
        }
        let size = next.get("size").and_then(|x| x.as_i64()).unwrap_or(0);
        let root = next.get("root").and_then(|x| x.as_str()).unwrap_or("").to_string();
        let ts = next.get("ts").and_then(|x| x.as_i64()).unwrap_or(0);
        let text = wc::head_text(&sha256_hex(&org), size, &root, ts);
        if size <= 0 || next.get("text").and_then(|x| x.as_str()) != Some(text.as_str()) {
            eprintln!("wkd: the head text of the database differs from the engine's; no head is signed");
            continue;
        }
        let Some(nonce) = wc::head_nonce(&root) else { continue };
        let Some(sig) = crate::ansign_glue::sign_statement(wc::HEAD_PATH, &nonce, text.as_bytes()) else {
            eprintln!("wkd: answer keys are off; no head is signed");
            return stored;
        };
        match crate::sb_rpc("wkd_head_store266", json!({ "p_org": org, "p_size": size, "p_root": root, "p_ts": ts, "p_sig": sig })).await {
            Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => stored += 1,
            Ok(v) => eprintln!("wkd: head refused: {}", v.get("reason").and_then(|x| x.as_str()).unwrap_or("?")),
            Err(_) => eprintln!("wkd: head store not reachable"),
        }
    }
    stored
}

// ── Company domains (his 23 Dec 2026 21:14 word: the advance line after the fresh ss) ────────────────────────────────────────────
// Every 10 minutes: for each verified domain of a Business Max company the engine looks whether openpgpkey.<domain> points at this server
// (the server's own resolver), asks Caddy on its loopback https port once (Caddy asks /wkd/tls-ask, then fetches the certificate on demand),
// and then checks the PUBLIC answer end to end (founder front -> AES-256 awam edge -> Caddy -> engine). The Key directory screen shows it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum DomainState { NoDns, Waiting, Ready }

fn domain_map() -> &'static Mutex<std::collections::HashMap<String, (DomainState, i64)>> {
    static M: OnceLock<Mutex<std::collections::HashMap<String, (DomainState, i64)>>> = OnceLock::new();
    M.get_or_init(|| Mutex::new(std::collections::HashMap::new()))
}

/// The last known state of openpgpkey.<domain> (None = not looked at yet).
pub fn domain_state(domain: &str) -> Option<(DomainState, i64)> {
    domain_map().lock().ok()?.get(&domain.to_ascii_lowercase()).copied()
}

/// A plain host name only (pure, tested): the name goes to curl as one argument, never through a shell.
pub fn plain_host(h: &str) -> bool {
    !h.is_empty() && h.len() <= 253 && h.contains('.') && !h.starts_with(['.', '-']) && !h.ends_with(['.', '-']) && h.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'.' || b == b'-')
}

pub(crate) async fn resolves_here(name: &str) -> Option<bool> {
    let ours: std::collections::HashSet<std::net::IpAddr> = tokio::net::lookup_host(("anexomail.com", 443)).await.ok()?.map(|x| x.ip()).collect();
    if ours.is_empty() { return None; }
    Some(match tokio::net::lookup_host((name, 443)).await { Ok(a) => a.map(|x| x.ip()).any(|ip| ours.contains(&ip)), Err(_) => false })
}

pub(crate) async fn curl_code(args: &[&str]) -> String {
    let out = tokio::time::timeout(Duration::from_secs(40), tokio::process::Command::new("curl").args(args).kill_on_drop(true).output()).await;
    match out { Ok(Ok(o)) => String::from_utf8_lossy(&o.stdout).trim().to_string(), _ => "000".into() }
}

/// The advanced-form policy URL of one company domain (pure, tested): https://openpgpkey.<d>/.well-known/openpgpkey/<d>/policy
pub fn policy_url(d: &str, port: Option<u16>) -> String {
    match port { Some(p) => format!("https://openpgpkey.{d}:{p}/.well-known/openpgpkey/{d}/policy"), None => format!("https://openpgpkey.{d}/.well-known/openpgpkey/{d}/policy") }
}

async fn domain_one(d: String) -> Option<bool> {
    if !matches!(crate::sb_rpc("wkd_domain_ok266", json!({ "p_domain": d })).await, Ok(Value::Bool(true))) { return None; }
    let name = format!("openpgpkey.{d}");
    if !plain_host(&name) { return None; }
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|x| x.as_secs() as i64).unwrap_or(0);
    let state = match resolves_here(&name).await? {
        false => DomainState::NoDns,
        true => {
            let url = policy_url(&d, None);
            let mut code = curl_code(&["-s", "-m", "15", "-o", "/dev/null", "-w", "%{http_code}", &url]).await;
            if code != "200" {
                // ask Caddy on its own loopback port; Caddy asks /wkd/tls-ask and fetches the certificate on demand
                let local = policy_url(&d, Some(18443));
                let pin = format!("{name}:18443:127.0.0.1");
                let _ = curl_code(&["-sk", "-m", "35", "-o", "/dev/null", "-w", "%{http_code}", "--resolve", &pin, &local]).await;
                code = curl_code(&["-s", "-m", "15", "-o", "/dev/null", "-w", "%{http_code}", &url]).await;
            }
            if code == "200" { DomainState::Ready } else { DomainState::Waiting }
        }
    };
    if let Ok(mut m) = domain_map().lock() { m.insert(d, (state, now)); }
    Some(state == DomainState::Ready)
}

async fn domain_round() -> usize {
    let gate = std::sync::Arc::new(tokio::sync::Semaphore::new(8));
    let mut set = tokio::task::JoinSet::new();
    for page in 0..40usize {
        let q = format!("org_domains?select=domain&status=eq.verified&order=domain.asc&limit=500&offset={}", page * 500);
        let Ok(Value::Array(rows)) = crate::sb_select(&q).await else { break };
        let n = rows.len();
        for r in rows {
            let Some(d) = r.get("domain").and_then(|x| x.as_str()).and_then(wc::domain_norm) else { continue };
            let g = gate.clone();
            set.spawn(async move { let _p = g.acquire_owned().await; domain_one(d).await });
        }
        if n < 500 { break; }
    }
    let mut ready = 0;
    while let Some(r) = set.join_next().await { if matches!(r, Ok(Some(true))) { ready += 1; } }
    ready
}

async fn domain_loop() {
    tokio::time::sleep(Duration::from_secs(40)).await;
    loop {
        let n = domain_round().await;
        if n > 0 { eprintln!("wkd: {n} company key directory name(s) answer end to end"); }
        tokio::time::sleep(Duration::from_secs(600)).await;
    }
}

pub async fn signer_loop() {
    tokio::spawn(domain_loop());
    if std::env::var("WKD_HEAD_SIGNING").map(|v| v.eq_ignore_ascii_case("off")).unwrap_or(false) {
        eprintln!("wkd: directory head signing is OFF (WKD_HEAD_SIGNING=off)");
        return;
    }
    tokio::time::sleep(Duration::from_secs(25)).await;
    loop {
        let n = sign_round().await;
        if n > 0 {
            eprintln!("wkd: {n} directory head(s) signed");
        }
        tokio::time::sleep(Duration::from_secs(60)).await;
    }
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

fn hex_len(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase())
}

fn cosig_status(code: i64) -> StatusCode {
    StatusCode::from_u16(code as u16).ok().filter(|s| [200, 400, 403, 404, 409, 422].contains(&s.as_u16())).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR)
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    match proc {
        "wkd.witness.feed" => {
            let (name, _) = match crate::orghead_glue::witness_login(headers).await {
                Ok(x) => x,
                Err(r) => return r,
            };
            match crate::sb_rpc("wkd_witness_feed266", json!({ "p_witness": name })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
                Ok(v) => crate::err(StatusCode::NOT_FOUND, &st(&v, "reason"), "nothing to cosign").into_response(),
                Err(_) => crate::err(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again").into_response(),
            }
        }
        "wkd.witness.cosign" => {
            let (name, _) = match crate::orghead_glue::witness_login(headers).await {
                Ok(x) => x,
                Err(r) => return r,
            };
            let (old, size, ts) = (input.get("old").and_then(|x| x.as_i64()), input.get("size").and_then(|x| x.as_i64()), input.get("time").and_then(|x| x.as_i64()));
            let (Some(old), Some(size), Some(ts)) = (old, size, ts) else {
                return crate::err(StatusCode::BAD_REQUEST, "bad_input", "old, size and time are needed").into_response();
            };
            let (root, ed, pq) = (st(input, "root"), st(input, "ed_sig"), st(input, "pq_sig"));
            if old < 0 || size < 1 || old > size || !hex_len(&root, 64) {
                return crate::err(StatusCode::BAD_REQUEST, "bad_input", "a value has the wrong shape").into_response();
            }
            if !hex_len(&ed, 128) || !hex_len(&pq, 6618) {
                return crate::err(StatusCode::FORBIDDEN, "bad_signature_shape", "a signature has the wrong size").into_response();
            }
            let msg = cosig_text(size, &root, ts);
            let keys = match crate::sb_rpc("org_witness_keys225", json!({ "p_witness": name })).await {
                Ok(k) if k.is_object() => k,
                Ok(_) => return crate::err(StatusCode::NOT_FOUND, "unknown_witness", "unknown witness").into_response(),
                Err(_) => return crate::err(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again").into_response(),
            };
            if !crate::orghead_sig::verify_pair(&st(&keys, "ed_pub"), &st(&keys, "pq_pub"), &msg, &ed, &pq, COSIG_CTX) {
                return crate::err(StatusCode::FORBIDDEN, "bad_signature", "the cosignature does not verify with the registered keys").into_response();
            }
            match crate::sb_rpc("wkd_witness_cosign266", json!({ "p_witness": name, "p_old": old, "p_size": size, "p_root": root, "p_ts": ts, "p_sig_ed": ed, "p_sig_pq": pq })).await {
                Ok(v) => {
                    let code = v.get("status").and_then(|x| x.as_i64()).unwrap_or(500);
                    (cosig_status(code), axum::Json(v)).into_response()
                }
                Err(_) => crate::err(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again").into_response(),
            }
        }
        _ => crate::err(StatusCode::NOT_FOUND, "not_found", "unknown procedure").into_response(),
    }
}

/// Byte for byte what SQL E266 wkd_cosig_text266 builds (C2SP cosignature/v1 over the key-log checkpoint).
pub fn cosig_text(size: i64, root: &str, ts: i64) -> String {
    format!("cosignature/v1\ntime {ts}\nanexomail.com/key-log\n{size}\n{root}")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn company_policy_url_is_the_advanced_form() {
        assert_eq!(policy_url("x.com", None), "https://openpgpkey.x.com/.well-known/openpgpkey/x.com/policy");
        assert_eq!(policy_url("x.com", Some(18443)), "https://openpgpkey.x.com:18443/.well-known/openpgpkey/x.com/policy");
        // the engine's own reader accepts exactly this path for the advanced host
        assert_eq!(wc::parse("openpgpkey.x.com", "x.com/policy"), Some(wc::Ask::Policy { domain: "x.com".into() }));
        assert_eq!(wc::parse("openpgpkey.x.com", "policy"), None, "the old URL could never answer");
    }
    #[test]
    fn company_names_are_plain() {
        assert!(plain_host("openpgpkey.axonetis.com"));
        for bad in ["", "openpgpkey.a b.com", "openpgpkey.x.com;rm", "-x.com", "x.com.", "UPPER.com", "openpgpkey.x.com\n"] { assert!(!plain_host(bad), "{bad}"); }
    }
    #[test]
    fn doors_and_statuses() {
        assert!(public_owns("wkd.witness.feed") && public_owns("wkd.witness.cosign"));
        assert!(!public_owns("wkd.witness") && !owns("wkd.witness.feed"));
        assert_eq!(cosig_status(409), StatusCode::CONFLICT);
        assert_eq!(cosig_status(422), StatusCode::UNPROCESSABLE_ENTITY);
        assert_eq!(cosig_status(302), StatusCode::INTERNAL_SERVER_ERROR);
        assert_eq!(cosig_text(3, "ab", 9), "cosignature/v1\ntime 9\nanexomail.com/key-log\n3\nab");
        assert_eq!(sha256_hex("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
    }

    #[test]
    fn the_brake_counts_per_address() {
        let who = "198.51.100.77";
        for _ in 0..wc::BRAKE_PER_MIN {
            assert!(!braked(who));
        }
        assert!(braked(who));
        assert!(!braked("198.51.100.78"));
    }
}
