// mtasts_glue — awam mail trust (SQL E273): MTA-STS for every package, DANE for Business Pro and above (his 24 Dec 2026 07:39 and 07:45 words). Rust PRIMARY.
//   GET /.well-known/mta-sts.txt      (Host: mta-sts.<domain>)  -> the policy the database holds for that domain (mail_trust_policy_for273), served ONLY when
//                                                                  the strict RFC 8461 reader of mtasts_core accepts it; everything else 404
//   mail.trust.packages  AUTH {}                       -> what the company's package includes (mail_trust_entitlement273) + its verified domains
//   mail.trust.state     AUTH {domain}                 -> the records to publish (CNAME, TXT, TXT, and for DANE packages DNSSEC + TLSA) + the TLS report summary
//   mail.trust.set       AUTH {domain, mode, max_age, request_id, apply}  -> a new policy version (dry run unless apply is true); owner or admin only
//   mail.trust.receipt   AUTH {domain, version}        -> the RFC 9162 inclusion receipt of a version under a head signed with Ed25519 AND ML-DSA-65
// Background (Tokio): the head signer (every 60 s), the mail server key reader (every 6 hours: SPKI SHA-256 of the certificate -> TLSA "3 1 1"), and the DANE
// look (every 6 hours: is each DANE customer domain signed (DNSSEC AD flag) and does the mail server's TLSA answer carry the key). The server's OWN resolver only
// (/etc/resolv.conf), never an outside DNS company. Switches: MAIL_TRUST_HEADS=off, MAIL_TRUST_WATCH=off. Every answer travels the signed mail. area.

use crate::mtasts_core as c;
use axum::http::{header, HeaderMap, HeaderValue, StatusCode, Uri};
use axum::response::IntoResponse;
use serde_json::{json, Value};
use std::net::SocketAddr;
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};
use tokio::net::UdpSocket;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(why: &str) -> Resp {
    crate::err(StatusCode::from_u16(c::door_status(why)).unwrap_or(StatusCode::UNPROCESSABLE_ENTITY), why, c::door_words(why)).into_response()
}

fn sv<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

/// A database answer that names a refusal ({why:..} or {ok:false, why:..}) becomes plain words; a database that does not answer is a 503, never a guess.
async fn door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) => match v.get("why").and_then(|x| x.as_str()) {
            Some(w) if v.get("ok").and_then(|x| x.as_bool()) != Some(true) => Err(fail(w)),
            _ => Ok(v),
        },
        Err(e) => {
            eprintln!("[mtasts] door {func} failed: {}", e.chars().take(200).collect::<String>());
            Err(crate::err(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This is not available right now. Please try again later.").into_response())
        }
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let requested = sv(input, "org_id").to_string();
    let me = match crate::mail_identity(token, &requested).await {
        Ok(me) => me,
        Err((status, code, detail)) => return crate::err(status, code, &detail).into_response(),
    };
    match proc {
        "mail.trust.packages" => {
            let ent = match door("mail_trust_entitlement273", json!({ "p_org": me.org_id })).await { Ok(v) => v, Err(r) => return r };
            let doms = crate::sb_select(&format!("org_domains?select=domain,status&org_id=eq.{}&status=eq.verified&order=domain", me.org_id)).await.unwrap_or(Value::Array(vec![]));
            crate::ok(json!({ "entitlement": ent, "domains": doms })).into_response()
        }
        "mail.trust.state" => {
            let Some(d) = c::domain_norm(sv(input, "domain")) else { return fail("bad_input") };
            let recs = match door("mail_trust_records273", json!({ "p_org": me.org_id, "p_actor": me.id, "p_domain": d })).await { Ok(v) => v, Err(r) => return r };
            let reports = crate::sb_rpc("mail_trust_report_summary273", json!({ "p_org": me.org_id, "p_actor": me.id, "p_domain": d })).await.unwrap_or(Value::Null);
            crate::ok(json!({ "state": recs, "reports": reports })).into_response()
        }
        "mail.trust.set" => {
            let Some(d) = c::domain_norm(sv(input, "domain")) else { return fail("bad_input") };
            let mode = sv(input, "mode");
            let max_age = input.get("max_age").and_then(|x| x.as_i64()).unwrap_or(86_400);
            let rid = sv(input, "request_id");
            if !c::mode_ok(mode) || !c::max_age_ok(max_age) || !c::request_id_ok(rid) {
                return fail("bad_input");
            }
            let apply = input.get("apply").and_then(|x| x.as_bool()).unwrap_or(false);
            match door("mail_trust_set273", json!({ "p_org": me.org_id, "p_actor": me.id, "p_domain": d, "p_mode": mode, "p_max_age": max_age, "p_request_id": rid, "p_apply": apply })).await {
                Ok(v) => crate::ok(v).into_response(),
                Err(r) => r,
            }
        }
        "mail.trust.receipt" => {
            let Some(d) = c::domain_norm(sv(input, "domain")) else { return fail("bad_input") };
            let Some(ver) = input.get("version").and_then(|x| x.as_i64()).filter(|n| *n >= 1) else { return fail("bad_input") };
            match door("mail_trust_receipt273", json!({ "p_org": me.org_id, "p_actor": me.id, "p_domain": d, "p_version": ver })).await {
                Ok(v) => crate::ok(v).into_response(),
                Err(r) => r,
            }
        }
        _ => crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response(),
    }
}

// ── The public policy file ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────

fn brake() -> &'static Mutex<std::collections::HashMap<String, (Instant, u32)>> {
    static B: OnceLock<Mutex<std::collections::HashMap<String, (Instant, u32)>>> = OnceLock::new();
    B.get_or_init(|| Mutex::new(std::collections::HashMap::new()))
}

fn braked(who: &str) -> bool {
    let Ok(mut m) = brake().lock() else { return true };
    if m.len() > 20_000 {
        m.retain(|_, (t, _)| t.elapsed() < Duration::from_secs(60));
    }
    let e = m.entry(who.to_string()).or_insert((Instant::now(), 0));
    if e.0.elapsed() >= Duration::from_secs(60) {
        *e = (Instant::now(), 0);
    }
    e.1 += 1;
    e.1 > 240
}

fn not_found() -> Resp {
    let mut r = (StatusCode::NOT_FOUND, "").into_response();
    r.headers_mut().insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    r
}

/// GET /.well-known/mta-sts.txt. RFC 8461 3.3: a sending server fetches it over HTTPS from mta-sts.<domain>, follows no redirect and reads text/plain.
pub async fn serve(headers: HeaderMap, uri: Uri) -> Resp {
    if uri.path() != c::POLICY_PATH || uri.query().is_some() {
        return not_found();
    }
    let host = headers.get(header::HOST).and_then(|v| v.to_str().ok()).unwrap_or("");
    let Some(domain) = c::policy_host_domain(host) else { return not_found() };
    let who = headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()).and_then(|v| v.rsplit(',').next()).map(|s| s.trim().to_string()).unwrap_or_default();
    if braked(&who) {
        return (StatusCode::TOO_MANY_REQUESTS, "").into_response();
    }
    let v = match crate::sb_rpc("mail_trust_policy_for273", json!({ "p_domain": domain })).await {
        Ok(v) => v,
        Err(e) => {
            eprintln!("[mtasts] policy of {domain}: the database door did not answer ({})", e.chars().take(160).collect::<String>());
            return not_found();
        }
    };
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        eprintln!("[mtasts] policy of {domain}: refused ({})", sv(&v, "why"));
        return not_found();
    }
    let text = sv(&v, "text").to_string();
    if c::policy_read(&text).is_none() {
        eprintln!("[mtasts] the policy text of {domain} does not pass the reader; nothing is served");
        return not_found();
    }
    let mut r = (StatusCode::OK, text).into_response();
    let h = r.headers_mut();
    h.insert(header::CONTENT_TYPE, HeaderValue::from_static("text/plain; charset=utf-8"));
    h.insert(header::CACHE_CONTROL, HeaderValue::from_static("max-age=300"));
    h.insert("x-content-type-options", HeaderValue::from_static("nosniff"));
    r
}

/// Caddy's certificate question for mta-sts.<domain> (called from wkd_glue::tls_ask, the ONE ask address Caddy has): yes only for a verified company domain
/// on a plan whose package includes MTA-STS, or anexomail.com itself.
pub async fn tls_ask_ok(base: &str) -> bool {
    matches!(crate::sb_rpc("mail_trust_domain_ok273", json!({ "p_domain": base })).await, Ok(Value::Bool(true)))
}

// ── Certificate warm-up: the AES-256 edge only serves a name whose certificate Caddy already holds. Caddy fetches it on demand when it is asked
// on its own loopback port 18443 (it asks /wkd/tls-ask, which says yes only through mail_trust_domain_ok273), then the edge copy (every 10 minutes)
// picks it up. Same way as wkd_glue::domain_one. anexomail.com first, then every verified company domain the database allows. ─────────────

/// The policy URL of one domain (pure, tested): https://mta-sts.<d>[:port]/.well-known/mta-sts.txt
pub fn mtasts_url(d: &str, port: Option<u16>) -> String {
    match port { Some(p) => format!("https://mta-sts.{d}:{p}{}", c::POLICY_PATH), None => format!("https://mta-sts.{d}{}", c::POLICY_PATH) }
}

async fn warm_one(d: String) -> bool {
    let name = format!("mta-sts.{d}");
    if !crate::wkd_glue::plain_host(&name) || !tls_ask_ok(&d).await { return false; }
    let url = mtasts_url(&d, None);
    let mut code = crate::wkd_glue::curl_code(&["-s", "-m", "15", "-o", "/dev/null", "-w", "%{http_code}", "--max-redirs", "0", &url]).await;
    if code == "200" { return true; }
    if crate::wkd_glue::resolves_here(&name).await != Some(true) { return false; }
    let local = mtasts_url(&d, Some(18443));
    let pin = format!("{name}:18443:127.0.0.1");
    let lc = crate::wkd_glue::curl_code(&["-sk", "-m", "35", "-o", "/dev/null", "-w", "%{http_code}", "--resolve", &pin, &local]).await;
    code = crate::wkd_glue::curl_code(&["-s", "-m", "15", "-o", "/dev/null", "-w", "%{http_code}", "--max-redirs", "0", &url]).await;
    if code != "200" {
        eprintln!("[mtasts] warm-up {name}: Caddy loopback answered {lc}, public answer {code} (the edge copies new certificates every 10 minutes)");
    }
    code == "200"
}

async fn warm_round() -> usize {
    let mut doms: Vec<String> = vec!["anexomail.com".to_string()];
    if let Ok(Value::Array(rows)) = crate::sb_select("org_domains?select=domain&status=eq.verified&order=domain.asc&limit=500").await {
        for r in rows {
            if let Some(d) = r.get("domain").and_then(|x| x.as_str()).and_then(c::domain_norm) {
                if !doms.contains(&d) { doms.push(d); }
            }
        }
    }
    let gate = std::sync::Arc::new(tokio::sync::Semaphore::new(8));
    let mut set = tokio::task::JoinSet::new();
    for d in doms {
        let g = gate.clone();
        set.spawn(async move { let _p = g.acquire_owned().await; warm_one(d).await });
    }
    let mut ready = 0;
    while let Some(r) = set.join_next().await { if matches!(r, Ok(true)) { ready += 1; } }
    ready
}

// ── Head signer: every new policy version gets a head signed with Ed25519 AND ML-DSA-65 (the same keys that sign the answers) ──────────────────

async fn sign_round() -> bool {
    let Ok(due) = crate::sb_rpc("mail_trust_head_due273", json!({})).await else { return false };
    if due.get("due").and_then(|x| x.as_bool()) != Some(true) {
        return false;
    }
    let size = due.get("size").and_then(|x| x.as_i64()).unwrap_or(0);
    let root = sv(&due, "root").to_string();
    let last = sv(&due, "last_sha512").to_string();
    let Some(text) = c::head_text(size, &root, &last) else { return false };
    if sv(&due, "text") != text {
        eprintln!("[mtasts] the head text of the database differs from the engine's; no head is signed");
        return false;
    }
    let Some(nonce) = c::head_nonce(&root) else { return false };
    let Some(sig) = crate::ansign_glue::sign_statement(c::HEAD_PATH, &nonce, text.as_bytes()) else {
        eprintln!("[mtasts] answer keys are off; no head is signed");
        return false;
    };
    match crate::sb_rpc("mail_trust_head_store273", json!({ "p_size": size, "p_root": root, "p_sig": sig })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => true,
        Ok(v) => {
            eprintln!("[mtasts] head refused: {}", sv(&v, "why"));
            false
        }
        Err(_) => false,
    }
}

// ── The server's own resolver, DNSSEC bits on ────────────────────────────────────────────────────────────────────────────────────────────────────

fn resolvers() -> Vec<SocketAddr> {
    std::fs::read_to_string("/etc/resolv.conf")
        .unwrap_or_default()
        .lines()
        .filter_map(|l| l.trim().strip_prefix("nameserver").map(|x| x.trim().to_string()))
        .filter_map(|ip| ip.parse::<std::net::IpAddr>().ok().map(|a| SocketAddr::new(a, 53)))
        .collect()
}

fn qid() -> u16 {
    let n = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(7);
    (n ^ (n >> 16)) as u16
}

async fn ask(name: &str, qtype: u16) -> Option<c::DnsAnswer> {
    for server in resolvers() {
        let id = qid();
        let pkt = c::dns_query(id, name, qtype)?;
        let fut = async {
            let sock = UdpSocket::bind(if server.is_ipv4() { "0.0.0.0:0" } else { "[::]:0" }).await.ok()?;
            sock.send_to(&pkt, server).await.ok()?;
            let mut buf = vec![0u8; 4096];
            loop {
                let (n, from) = sock.recv_from(&mut buf).await.ok()?;
                if from.ip() != server.ip() {
                    continue;
                }
                if let Some(a) = c::dns_read(&buf[..n]) {
                    if a.id == id {
                        return Some(a);
                    }
                }
            }
        };
        if let Ok(Some(a)) = tokio::time::timeout(Duration::from_secs(4), fut).await {
            if a.rcode == 0 || a.rcode == 3 {
                return Some(a);
            }
        }
    }
    None
}

// ── The mail server key (TLSA 3 1 1) and the DANE look ───────────────────────────────────────────────────────────────────────────────────────────

const MAIL_HOST: &str = "mail.anexomail.com";

async fn cert_path() -> Option<String> {
    if let Ok(p) = std::env::var("MTASTS_MAIL_CERT") {
        if !p.is_empty() {
            return Some(p);
        }
    }
    let out = tokio::process::Command::new("postconf").args(["-h", "smtpd_tls_cert_file"]).output().await.ok()?;
    let p = String::from_utf8_lossy(&out.stdout).trim().to_string();
    (!p.is_empty() && p.starts_with('/')).then_some(p)
}

/// The SPKI SHA-256 of the FIRST certificate of a PEM file (the server's own certificate; the rest of the chain is not hashed).
pub fn spki_sha256_of_pem(pem: &str) -> Option<String> {
    use base64::Engine;
    use sha2::{Digest, Sha256};
    let start = pem.find("-----BEGIN CERTIFICATE-----")? + "-----BEGIN CERTIFICATE-----".len();
    let end = start + pem[start..].find("-----END CERTIFICATE-----")?;
    let b64: String = pem[start..end].chars().filter(|ch| !ch.is_whitespace()).collect();
    let der = base64::engine::general_purpose::STANDARD.decode(b64).ok()?;
    let spki = c::spki_der(&der)?;
    Some(c::hex(&Sha256::digest(spki)))
}

async fn key_round() {
    let Some(path) = cert_path().await else { return };
    let Ok(pem) = tokio::fs::read_to_string(&path).await else { return };
    let Some(spki) = spki_sha256_of_pem(&pem) else {
        eprintln!("[mtasts] the mail server certificate could not be read");
        return;
    };
    let _ = crate::sb_rpc("mail_trust_tlsa_note273", json!({ "p_mx": MAIL_HOST, "p_spki": spki })).await;
}

async fn dane_round() -> usize {
    let Ok(due) = crate::sb_rpc("mail_trust_dane_due273", json!({ "p_limit": 200 })).await else { return 0 };
    let tlsa = ask(&format!("_25._tcp.{MAIL_HOST}"), c::T_TLSA).await.map(|a| c::tlsa_311(&a)).unwrap_or_default();
    let mut n = 0;
    for d in due.as_array().cloned().unwrap_or_default() {
        let Some(domain) = d.get("domain").and_then(|x| x.as_str()).and_then(c::domain_norm) else { continue };
        let Some(mx) = ask(&domain, c::T_MX).await else { continue };
        let signed = mx.ad && mx.rcode == 0 && mx.mx > 0;
        if crate::sb_rpc("mail_trust_dane_note273", json!({ "p_domain": domain, "p_dnssec": signed, "p_tlsa": tlsa })).await.is_ok() {
            n += 1;
        }
        tokio::time::sleep(Duration::from_millis(200)).await;
    }
    n
}

pub async fn watch_loop() {
    let heads_on = !std::env::var("MAIL_TRUST_HEADS").map(|v| v.eq_ignore_ascii_case("off")).unwrap_or(false);
    let watch_on = !std::env::var("MAIL_TRUST_WATCH").map(|v| v.eq_ignore_ascii_case("off")).unwrap_or(false);
    if !heads_on {
        eprintln!("[mtasts] head signing is OFF (MAIL_TRUST_HEADS=off)");
    }
    if !watch_on {
        eprintln!("[mtasts] the mail server key and DANE look are OFF (MAIL_TRUST_WATCH=off)");
    }
    tokio::time::sleep(Duration::from_secs(40)).await;
    let mut tick: u64 = 0;
    loop {
        if heads_on && sign_round().await {
            eprintln!("[mtasts] a mail trust head was signed");
        }
        if tick % 10 == 0 {
            let n = warm_round().await;
            if tick % 360 == 0 {
                eprintln!("[mtasts] policy file answers 200 publicly for {n} domain(s)");
            }
        }
        if watch_on && tick % 360 == 0 {
            key_round().await;
            // DANE is parked by his 24 Dec 2026 09:30 word (never part of Anexomail until his own Swiss server); the look runs only with MAIL_TRUST_DANE=on
            let n = if std::env::var("MAIL_TRUST_DANE").map(|v| v.eq_ignore_ascii_case("on")).unwrap_or(false) { dane_round().await } else { 0 };
            if n > 0 {
                eprintln!("[mtasts] DANE look: {n} domain(s) read");
            }
        }
        tick += 1;
        tokio::time::sleep(Duration::from_secs(60)).await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mtasts_url_shape() {
        assert_eq!(mtasts_url("anexomail.com", None), "https://mta-sts.anexomail.com/.well-known/mta-sts.txt");
        assert_eq!(mtasts_url("x.com", Some(18443)), "https://mta-sts.x.com:18443/.well-known/mta-sts.txt");
    }

    #[test]
    fn names_and_words() {
        assert!(owns("mail.trust.state") && !owns("mail.wkd.state"));
        let src = include_str!("mtasts_glue.rs");
        let body = &src[..src.find("#[cfg(test)]").unwrap()];
        assert!(body.contains("/etc/resolv.conf"));
        assert!(!body.contains("8.8.8.8") && !body.contains("1.1.1.1") && !body.contains("dns-query"), "never an outside DNS company");
    }

    #[test]
    fn the_key_of_a_real_pem() {
        // a real P-256 certificate made with openssl for this test; the expected value is what
        // `openssl x509 -pubkey -noout | openssl pkey -pubin -outform der | sha256sum` printed for it (the TLSA "3 1 1" value of RFC 7671 5.1)
        let pem = "-----BEGIN CERTIFICATE-----\nMIIBjzCCATWgAwIBAgIUfrK94YI1BWrsDfQG+ydvKJjGBwswCgYIKoZIzj0EAwIw\nHTEbMBkGA1UEAwwSbWFpbC5hbmV4b21haWwuY29tMB4XDTI2MTIyNDAzMTA1OFoX\nDTI3MDEyMzAzMTA1OFowHTEbMBkGA1UEAwwSbWFpbC5hbmV4b21haWwuY29tMFkw\nEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEDNmNjCihkV3VUpUYSNlja3zOQjpW1r68\ntq8AAtvewYXZovnOwc70QiQq2i4v2eacv4g8mEKKIpR7MmCf8A1sPKNTMFEwHQYD\nVR0OBBYEFDTeX3AYJ7HLxLbj/nkJDYijc3mXMB8GA1UdIwQYMBaAFDTeX3AYJ7HL\nxLbj/nkJDYijc3mXMA8GA1UdEwEB/wQFMAMBAf8wCgYIKoZIzj0EAwIDSAAwRQIh\nANBfQsuovDxjxi90I+Yq5QdeOX6boeZ79yRMlWm6TSUqAiB0HfsdY922BS6kz64L\nc9DGaoCsfj8MWFlq5mbzvT7zNA==\n-----END CERTIFICATE-----\n";
        assert_eq!(spki_sha256_of_pem(pem).as_deref(), Some("07eef3e604c0485bc5f1355e303e9d9ff5f7f7a8a63d3e6318c44511e0f8a2ef"));
        assert!(spki_sha256_of_pem("no certificate here").is_none());
        assert!(spki_sha256_of_pem("-----BEGIN CERTIFICATE-----\n!!!\n-----END CERTIFICATE-----").is_none());
    }
}
