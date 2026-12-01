// ANEXOMAIL COMMAND CENTER OS wkd.rs (phase Key Transparency B12, part 2, 30 Nov 2026). Rust + Tokio + Axum over HTTP/3. List: D6-B12-KEY-TRANSPARENCY-RESEARCH-LIST-30NOV.md. SQL: AD45 (key log) + AD46 (signed head read).
// WHAT IT DOES:
//  1) PUBLIC Web Key Directory (draft-koch-openpgp-webkey-service-22): GET / HEAD /.well-known/openpgpkey/hu/<32 z-base-32 chars> (direct method) and the same under /<mail domain>/ (advanced method),
//     plus the REQUIRED `policy` file (zero length). The key is served BINARY (application/octet-stream), only the one User ID the database holds, no index, no redirect. Answers 404 for anything else.
//     Public and unsigned because the draft says so (any mail client must be able to fetch it); the integrity comes from the key log, not from the transport.
//  2) SIGNED READ DOORS for the screen (Rule 52, session + kernel MAC): /desk/v1/keys/state, /desk/v1/keys/inclusion, /desk/v1/keys/consistency (RFC 9162 proofs from AD45).
//  3) Two root-only commands (a private key never enters this system; the certificate is PUBLIC):  `anexomail-desk key-add <local> <publish|rotate|revoke> <algo> <fingerprint> <cert file>`  and  `anexomail-desk key-head`
//     (signs the C2SP head of the key log with the Desk's own Ed25519 key and stores it; the database proves root = real tree and consistency with the head before).
use crate::bridge::owner;
use crate::door::{lit, rows};
use axum::{body::Bytes, extract::Request, http::{header, HeaderMap, Method, StatusCode}, response::{IntoResponse, Response}};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::sync::{Arc, Mutex, OnceLock};
use std::time::{Duration, Instant};
use tokio::sync::Semaphore;
use base64::{engine::general_purpose::STANDARD, Engine};
use sha2::{Digest, Sha256};

pub const ORIGIN: &str = "admindesk.anexomail.com/keylog";
const ZB32: &str = "ybndrfg8ejkmcpqxot1uwisza345h769";
const PREFIX: &str = "/.well-known/openpgpkey/";

pub fn mail_domain() -> String { std::env::var("DESK_MAIL_DOMAIN").unwrap_or_else(|_| "anexomail.com".into()).to_ascii_lowercase() }
pub fn hash_ok(h: &str) -> bool { h.len() == 32 && h.chars().all(|c| ZB32.contains(c)) }

#[derive(Debug, PartialEq, Eq)]
pub enum Target { Policy, Key(String), Nothing }
/// Direct method `/.well-known/openpgpkey/<x>` and advanced method `/.well-known/openpgpkey/<mail domain>/<x>`; x = `policy` or `hu/<hash>`. Another domain, a query-less path with extras, or a bad hash = Nothing.
pub fn parse(path: &str, domain: &str) -> Target {
    let Some(rest) = path.strip_prefix(PREFIX) else { return Target::Nothing };
    let rest = rest.strip_prefix(&format!("{domain}/")).unwrap_or(rest);
    if rest == "policy" { return Target::Policy; }
    match rest.strip_prefix("hu/") { Some(h) if hash_ok(h) => Target::Key(h.to_string()), _ => Target::Nothing }
}
/// The Desk host gate lets ONLY the key-directory path through for the company mail domain and its `openpgpkey.` name; every other path on those hosts stays a 404.
pub fn host_ok(host: &str, path: &str, domain: &str) -> bool {
    let h = host.split(':').next().unwrap_or("").to_ascii_lowercase();
    path.starts_with(PREFIX) && (h == domain || h == format!("openpgpkey.{domain}"))
}
/// The exact C2SP body of a key log head (the same text desk.key_head_body() makes).
pub fn head_body(size: i64, root_b64: &str) -> String { format!("{ORIGIN}\n{size}\n{root_b64}\n") }

fn pub_headers(status: StatusCode, ctype: &'static str, cache: &'static str, body: Vec<u8>) -> Response {
    (status, [(header::CONTENT_TYPE, ctype), (header::CACHE_CONTROL, cache), (header::X_CONTENT_TYPE_OPTIONS, "nosniff"), (header::ACCESS_CONTROL_ALLOW_ORIGIN, "*")], body).into_response()
}
/// RFC 9530 Content-Digest of the served bytes: `sha-256=:<base64>:`. It equals the cert_sha256 inside the key-log leaf (AD45), so a client can match the key it fetched to the signed log without trusting the transport (Rule 52, S).
pub fn content_digest(b: &[u8]) -> String { format!("sha-256=:{}:", STANDARD.encode(Sha256::digest(b))) }
fn nothing() -> Response { pub_headers(StatusCode::NOT_FOUND, "text/plain; charset=utf-8", "no-store", vec![]) }

/// The certificate (binary) the directory serves for a WKD name, or None.
pub async fn lookup(c: &tokio_postgres::Client, hash: &str) -> Result<Option<Vec<u8>>, String> {
    if !hash_ok(hash) { return Ok(None); }
    let r = rows(c, &format!("select encode(desk.wkd_lookup({}), 'hex')", lit(hash))).await.map_err(|e| e.to_string())?;
    match r.first().and_then(|x| x.get(0)) { None => Ok(None), Some(h) => crate::sign::unhex(h).map(Some).ok_or_else(|| "bad hex from database".to_string()) }
}


// ---------- abuse guard for the PUBLIC directory (B12 step F auto-fix, 30 Nov 2026) ----------
// The directory is public and unsigned, and every lookup goes through the ONE shared database connection (the same one the sign-in and the signed doors use). Without a limit a flood of well-formed
// hashes would queue ahead of the sign-in. So: (1) a hash the database already said "no key" for is answered from memory for 30 s (bounded, 4096 entries), (2) at most 20 database lookups per second
// in total, (3) at most 4 lookups in flight. Over the limit = 429 + Retry-After (a mail client simply tries again); sign-in is never starved.
pub const MAX_PER_SEC: u32 = 20; pub const MAX_INFLIGHT: usize = 4; const MISS_TTL: Duration = Duration::from_secs(30); const MISS_MAX: usize = 4096;
#[derive(Debug, PartialEq, Eq)] pub enum Admit { Cached, Busy, Go }
pub struct Gate { sec: Instant, n: u32, miss: HashMap<String, Instant> }
impl Gate {
    pub fn new(now: Instant) -> Self { Gate { sec: now, n: 0, miss: HashMap::new() } }
    pub fn admit(&mut self, hash: &str, now: Instant) -> Admit {
        if let Some(t) = self.miss.get(hash) { if now.duration_since(*t) < MISS_TTL { return Admit::Cached; } self.miss.remove(hash); }
        if now.duration_since(self.sec) >= Duration::from_secs(1) { self.sec = now; self.n = 0; }
        if self.n >= MAX_PER_SEC { return Admit::Busy; }
        self.n += 1; Admit::Go
    }
    pub fn note_miss(&mut self, hash: &str, now: Instant) {
        if self.miss.len() >= MISS_MAX { self.miss.retain(|_, t| now.duration_since(*t) < MISS_TTL); if self.miss.len() >= MISS_MAX { return; } }
        self.miss.insert(hash.to_string(), now);
    }
}
static GATE: OnceLock<Mutex<Gate>> = OnceLock::new();
static SLOTS: OnceLock<Arc<Semaphore>> = OnceLock::new();
fn gate() -> &'static Mutex<Gate> { GATE.get_or_init(|| Mutex::new(Gate::new(Instant::now()))) }
fn slots() -> Arc<Semaphore> { SLOTS.get_or_init(|| Arc::new(Semaphore::new(MAX_INFLIGHT))).clone() }
fn busy() -> Response { let mut r = pub_headers(StatusCode::TOO_MANY_REQUESTS, "text/plain; charset=utf-8", "no-store", vec![]); r.headers_mut().insert(header::RETRY_AFTER, header::HeaderValue::from_static("2")); r }

/// GET / HEAD /.well-known/openpgpkey/...   (axum drops the body for HEAD)
pub async fn serve(req: Request) -> Response {
    if req.method() != Method::GET && req.method() != Method::HEAD { return pub_headers(StatusCode::METHOD_NOT_ALLOWED, "text/plain; charset=utf-8", "no-store", vec![]); }
    match parse(req.uri().path(), &mail_domain()) {
        Target::Policy => pub_headers(StatusCode::OK, "text/plain; charset=utf-8", "public, max-age=3600", vec![]),
        Target::Key(h) => {
            match gate().lock().unwrap().admit(&h, Instant::now()) { Admit::Cached => return nothing(), Admit::Busy => return busy(), Admit::Go => {} }
            let Ok(_permit) = slots().try_acquire_owned() else { return busy() };
            let Ok(Ok(c)) = tokio::time::timeout(Duration::from_secs(3), crate::door::connect()).await else { return pub_headers(StatusCode::SERVICE_UNAVAILABLE, "text/plain; charset=utf-8", "no-store", vec![]) };
            match tokio::time::timeout(Duration::from_secs(3), lookup(&c, &h)).await {
                Ok(Ok(Some(cert))) => { let d = content_digest(&cert); let mut r = pub_headers(StatusCode::OK, "application/octet-stream", "no-cache", cert); if let Ok(v) = header::HeaderValue::from_str(&d) { r.headers_mut().insert(header::HeaderName::from_static("content-digest"), v); } r }
                Ok(Ok(None)) => { gate().lock().unwrap().note_miss(&h, Instant::now()); nothing() }
                _ => pub_headers(StatusCode::SERVICE_UNAVAILABLE, "text/plain; charset=utf-8", "no-store", vec![]),
            }
        }
        Target::Nothing => nothing(),
    }
}

// ---------- signed read doors (Rule 52) ----------
fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, json!({"error": e}).to_string()) }
async fn json_of(c: &tokio_postgres::Client, sql: &str) -> Option<Value> {
    rows(c, sql).await.ok()?.first().and_then(|r| r.get(0)).and_then(|j| serde_json::from_str(j).ok())
}
/// POST /desk/v1/keys/state (empty body): the head now, the audit, the newest signed head.
pub async fn state(h: HeaderMap, body: Bytes) -> Response {
    if body.len() > 64 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let (c, _who) = match tokio::time::timeout(Duration::from_secs(6), crate::vault_gate::require_open(&h)).await { Err(_) => return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"), Ok(Err(r)) => return r, Ok(Ok(x)) => x };
    let (hd, au, sg) = (json_of(&c, "select desk.keylog_head()::text").await, json_of(&c, "select desk.keylog_audit()::text").await, json_of(&c, "select desk.keylog_signed_head_hybrid()::text").await);
    let sg = match sg { Some(v) => Some(v), None => json_of(&c, "select desk.keylog_signed_head()::text").await }; // before AD47 is installed the head is classical only; the kernel then says so
    match (hd, au, sg) { (Some(a), Some(b), Some(s)) => out(StatusCode::OK, json!({"head": a, "audit": b, "signed": s}).to_string()), _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
}
fn two_ints(body: &Bytes, a: &str, b: &str) -> Option<(i64, i64)> {
    if body.len() > 128 { return None; }
    let v: Value = serde_json::from_slice(body).ok()?; let o = v.as_object()?; if o.len() != 2 { return None; }
    let (x, y) = (o.get(a)?.as_i64()?, o.get(b)?.as_i64()?);
    if (1..=20000).contains(&x) && (1..=20000).contains(&y) { Some((x, y)) } else { None }
}
/// POST /desk/v1/keys/inclusion {"leaf_no":n,"size":m}
pub async fn inclusion(h: HeaderMap, body: Bytes) -> Response {
    let Some((n, m)) = two_ints(&body, "leaf_no", "size") else { return err(StatusCode::BAD_REQUEST, "bad_request") };
    let (c, _w) = match tokio::time::timeout(Duration::from_secs(6), crate::vault_gate::require_open(&h)).await { Err(_) => return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"), Ok(Err(r)) => return r, Ok(Ok(x)) => x };
    match json_of(&c, &format!("select desk.keylog_inclusion({n}, {m})::text")).await { Some(v) => out(StatusCode::OK, v.to_string()), None => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
}
/// POST /desk/v1/keys/consistency {"old":n,"new":m}
pub async fn consistency(h: HeaderMap, body: Bytes) -> Response {
    let Some((n, m)) = two_ints(&body, "old", "new") else { return err(StatusCode::BAD_REQUEST, "bad_request") };
    let (c, _w) = match tokio::time::timeout(Duration::from_secs(6), crate::vault_gate::require_open(&h)).await { Err(_) => return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"), Ok(Err(r)) => return r, Ok(Ok(x)) => x };
    match json_of(&c, &format!("select desk.keylog_consistency({n}, {m})::text")).await { Some(v) => out(StatusCode::OK, v.to_string()), None => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
}

// ---------- root-only commands ----------
fn word_ok(s: &str, max: usize) -> bool { !s.is_empty() && s.len() <= max && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-' || b == b'.') }
pub async fn add_with(c: &tokio_postgres::Client, local: &str, kind: &str, algo: &str, fp: &str, cert: &[u8]) -> Result<String, String> {
    if !word_ok(local, 64) || !["publish", "rotate", "revoke"].contains(&kind) || !word_ok(algo, 16) || !word_ok(fp, 64) || cert.is_empty() || cert.len() > 262144 { return Err("bad_input".into()); }
    let r = rows(c, &format!("select desk.key_event_add({}, {}, {}, {}, '\\x{}'::bytea)", lit(local), lit(kind), lit(algo), lit(fp), crate::sign::hex(cert))).await.map_err(|e| e.to_string())?;
    r.first().and_then(|x| x.get(0)).map(str::to_string).ok_or_else(|| "no answer".to_string())
}
/// Sign the head of the key log with the Desk key and store it. Ok(word) = what desk.key_head_put answered (recorded | already | ...), Err = could not do it.
pub async fn head_with(c: &tokio_postgres::Client, s: &crate::sign::Signer) -> Result<String, String> {
    let h = json_of(c, "select desk.keylog_head()::text").await.ok_or("no head")?;
    if h["state"] != "ok" { return Err(format!("the key log is {}", h["state"].as_str().unwrap_or("not ready"))); }
    let (size, root) = (h["tree_size"].as_i64().ok_or("no size")?, h["root_b64"].as_str().ok_or("no root")?.to_string());
    let sig = s.sign_raw(head_body(size, &root).as_bytes());
    let r = rows(c, &format!("select desk.key_head_put({size}, {}, '\\x{sig}'::bytea)", lit(&s.kid()))).await.map_err(|e| e.to_string())?;
    r.first().and_then(|x| x.get(0)).map(str::to_string).ok_or_else(|| "no answer".to_string())
}
/// B12 step E: the post-quantum half of the newest head: register the ML-DSA-65 public key (append-only list), sign the SAME C2SP body with the key-log context, store it. Ok(word) = what key_head_pq_put answered.
pub async fn pq_with(c: &tokio_postgres::Client, s: &crate::sign::Signer, q: &crate::pq::PqSigner) -> Result<String, String> {
    let h = json_of(c, "select desk.keylog_head()::text").await.ok_or("no head")?;
    if h["state"] != "ok" { return Err(format!("the key log is {}", h["state"].as_str().unwrap_or("not ready"))); }
    let (size, root) = (h["tree_size"].as_i64().ok_or("no size")?, h["root_b64"].as_str().ok_or("no root")?.to_string());
    let reg = rows(c, &format!("select desk.key_pq_signer_register('\\x{}'::bytea)", crate::sign::hex(q.public_bytes()))).await.map_err(|e| e.to_string())?;
    let w = reg.first().and_then(|x| x.get(0)).ok_or("no answer from register")?; if w != "recorded" && w != "already" { return Err(format!("register refused: {w}")); }
    let body = head_body(size, &root); let sig = q.sign(body.as_bytes())?;
    if !crate::pq::verify(q.public_bytes(), body.as_bytes(), &sig) { return Err("self-check of the post-quantum signature failed".into()); }
    let r = rows(c, &format!("select desk.key_head_pq_put({size}, {}, {}, '\\x{}'::bytea)", lit(&s.kid()), lit(&q.kid()), crate::sign::hex(&sig))).await.map_err(|e| e.to_string())?;
    r.first().and_then(|x| x.get(0)).map(str::to_string).ok_or_else(|| "no answer".to_string())
}
/// `anexomail-desk key-add <local> <kind> <algo> <fingerprint> <cert file>`: exit 0 ok, 3 refused, 4 error.
pub async fn cmd_add(a: &[String]) -> i32 {
    let Ok(cert) = std::fs::read(&a[4]) else { println!("KEY-ADD FAIL: cannot read the certificate file"); return 4 };
    let c = match crate::door::connect().await { Ok(c) => c, Err(e) => { println!("KEY-ADD FAIL: database: {e}"); return 4 } };
    match add_with(&c, &a[0], &a[1], &a[2], &a[3], &cert).await { Ok(w) if w == "ok" => {
        println!("KEY-ADD OK: {} {} for {}", a[1], a[3], a[0]);
        crate::signed::init(); crate::pq::init();
        match crate::signed::signer() { Some(s) => { let (line, code) = head_both(&c, s).await; println!("KEY-HEAD {line}"); code } None => { println!("KEY-HEAD FAIL: signing key missing"); 4 } }
    } Ok(w) => { println!("KEY-ADD REFUSED: {w}"); 3 } Err(e) => { println!("KEY-ADD FAIL: {e}"); 4 } }
}
/// Sign the head with the classical key and, when a post-quantum key is configured, with ML-DSA-65 too. Returns the line to print and the exit code (0 ok, 3 refused, 4 error).
pub(crate) async fn head_both(c: &tokio_postgres::Client, s: &crate::sign::Signer) -> (String, i32) {
    let w = match head_with(c, s).await { Ok(w) if w == "recorded" || w == "already" => w, Ok(w) => return (format!("REFUSED: {w}"), 3), Err(e) => return (format!("FAIL: {e}"), 4) };
    match crate::pq::signer() {
        None => (format!("OK: {w} (kid {}), classical only: no post-quantum key is configured", s.kid()), 0),
        Some(q) => match pq_with(c, s, q).await {
            Ok(p) if p == "recorded" || p == "already" => (format!("OK: {w} (kid {}) + post-quantum {p} (kid {})", s.kid(), q.kid()), 0),
            Ok(p) => (format!("REFUSED: post-quantum half {p}"), 3), Err(e) => (format!("FAIL: post-quantum half: {e}"), 4),
        },
    }
}
/// `anexomail-desk key-head`: exit 0 recorded or already, 3 refused, 4 error.
pub async fn cmd_head() -> i32 {
    crate::signed::init(); crate::pq::init();
    let Some(s) = crate::signed::signer() else { println!("KEY-HEAD FAIL: signing key missing"); return 4 };
    let c = match crate::door::connect().await { Ok(c) => c, Err(e) => { println!("KEY-HEAD FAIL: database: {e}"); return 4 } };
    let (line, code) = head_both(&c, s).await; println!("KEY-HEAD {line}"); code
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn abuse_guard_limits_and_caches() {
        let t0 = Instant::now(); let mut g = Gate::new(t0);
        for i in 0..MAX_PER_SEC { assert_eq!(g.admit(&format!("h{i}"), t0), Admit::Go); }
        assert_eq!(g.admit("another", t0), Admit::Busy, "the 21st lookup in one second is refused");
        assert_eq!(g.admit("another", t0 + Duration::from_millis(1100)), Admit::Go, "a new second opens a new budget");
        g.note_miss("gone", t0); assert_eq!(g.admit("gone", t0 + Duration::from_secs(5)), Admit::Cached, "a known miss never reaches the database");
        assert_eq!(g.admit("gone", t0 + Duration::from_secs(31)), Admit::Go, "the miss is forgotten after 30 s");
        let mut f = Gate::new(t0); for i in 0..(MISS_MAX + 50) { f.note_miss(&format!("k{i}"), t0); } assert!(f.miss.len() <= MISS_MAX, "memory stays bounded");
        let sl = Arc::new(Semaphore::new(MAX_INFLIGHT)); let held: Vec<_> = (0..MAX_INFLIGHT).map(|_| sl.clone().try_acquire_owned().unwrap()).collect();
        assert!(sl.clone().try_acquire_owned().is_err(), "the 5th lookup in flight is refused"); drop(held); assert!(sl.try_acquire_owned().is_ok());
    }
    const D: &str = "anexomail.com";
    #[test] fn paths_direct_and_advanced() {
        let h = "iy9q119eutrkn8s1mk4r39qejnbu3n5q";
        assert_eq!(parse(&format!("/.well-known/openpgpkey/hu/{h}"), D), Target::Key(h.into()));
        assert_eq!(parse(&format!("/.well-known/openpgpkey/{D}/hu/{h}"), D), Target::Key(h.into()));
        assert_eq!(parse("/.well-known/openpgpkey/policy", D), Target::Policy);
        assert_eq!(parse(&format!("/.well-known/openpgpkey/{D}/policy"), D), Target::Policy);
    }
    #[test] fn bad_paths_are_nothing() {
        for p in ["/.well-known/openpgpkey/hu/short", "/.well-known/openpgpkey/hu/iy9q119eutrkn8s1mk4r39qejnbu3n5q/x", "/.well-known/openpgpkey/other.com/policy", "/.well-known/openpgpkey/hu/IY9Q119EUTRKN8S1MK4R39QEJNBU3N5Q",
                  "/.well-known/openpgpkey/hu/iy9q119eutrkn8s1mk4r39qejnbu3n5l", "/.well-known/openpgpkey/", "/.well-known/openpgpkey/../etc/passwd", "/desk/v1/health", "/.well-known/openpgpkey/hu/"] {
            assert_eq!(parse(p, D), Target::Nothing, "{p}");
        }
    }
    #[test] fn only_the_directory_path_passes_the_host_gate_for_the_mail_domain() {
        assert!(host_ok("anexomail.com", "/.well-known/openpgpkey/policy", D)); assert!(host_ok("OPENPGPKEY.anexomail.com:443", "/.well-known/openpgpkey/hu/x", D));
        assert!(!host_ok("anexomail.com", "/desk/v1/health", D)); assert!(!host_ok("anexomail.com", "/", D)); assert!(!host_ok("evil.com", "/.well-known/openpgpkey/policy", D));
        assert!(!host_ok("anexomail.com.evil.com", "/.well-known/openpgpkey/policy", D)); assert!(!host_ok("", "/.well-known/openpgpkey/policy", D));
    }
    #[test] fn body_is_the_c2sp_body_and_the_signature_verifies() {
        use ed25519_dalek::{Signature, Verifier, VerifyingKey};
        assert_eq!(head_body(7, "AAAA"), "admindesk.anexomail.com/keylog\n7\nAAAA\n");
        let s = crate::sign::Signer::from_seed_hex(&"05".repeat(32)).unwrap(); let b = head_body(3, "Zm9v");
        let sig: [u8; 64] = crate::sign::unhex(&s.sign_raw(b.as_bytes())).unwrap().try_into().unwrap();
        let vk = VerifyingKey::from_bytes(&<[u8; 32]>::try_from(crate::sign::unhex(&s.public_hex()).unwrap()).unwrap()).unwrap();
        assert!(vk.verify(b.as_bytes(), &Signature::from_bytes(&sig)).is_ok()); assert!(vk.verify(head_body(4, "Zm9v").as_bytes(), &Signature::from_bytes(&sig)).is_err());
    }
    #[test] fn content_digest_is_rfc9530_sha256() { assert_eq!(content_digest(b"abc"), "sha-256=:ungWv48Bz+pBQUDeXa4iI7ADYaOWF3qctBD/YfIAFa0=:"); assert!(content_digest(b"").starts_with("sha-256=:") && content_digest(b"").ends_with(":")); }
    #[test] fn input_words_are_closed() { assert!(word_ok("hello", 64)); assert!(!word_ok("a b", 64)); assert!(!word_ok("a'b", 64)); assert!(!word_ok("", 64)); assert!(!word_ok(&"a".repeat(65), 64)); }
    #[test] fn two_ints_shape() {
        let b = |s: &str| Bytes::from(s.to_string());
        assert_eq!(two_ints(&b(r#"{"leaf_no":2,"size":9}"#), "leaf_no", "size"), Some((2, 9))); assert!(two_ints(&b(r#"{"leaf_no":0,"size":9}"#), "leaf_no", "size").is_none());
        assert!(two_ints(&b(r#"{"leaf_no":2,"size":9,"x":1}"#), "leaf_no", "size").is_none()); assert!(two_ints(&b(r#"{"leaf_no":2,"size":99999}"#), "leaf_no", "size").is_none()); assert!(two_ints(&b("nope"), "leaf_no", "size").is_none());
    }
    /// WIRED (scratch PG16 with AD01..AD46): DESK_TEST_DB_URL = desk_app login. A real certificate goes in through key_event_add, the directory lookup returns the same bytes, the head is signed and stored.
    #[tokio::test] #[ignore]
    async fn wkd_wired() {
        let url = std::env::var("DESK_TEST_DB_URL").expect("DESK_TEST_DB_URL"); let admin = std::env::var("DESK_TEST_ADMIN_URL").expect("DESK_TEST_ADMIN_URL");
        let (c, conn) = tokio_postgres::connect(&url, tokio_postgres::NoTls).await.unwrap(); tokio::spawn(conn);
        let (a, conn2) = tokio_postgres::connect(&admin, tokio_postgres::NoTls).await.unwrap(); tokio::spawn(conn2);
        let loc = rows(&a, "select local_part from desk.fadm_address where kind = 'mailbox' and visibility <> 'private' order by local_part desc limit 1").await.unwrap()[0].get(0).unwrap().to_string();
        let cert: Vec<u8> = (0..200u32).map(|i| (i * 7 % 251) as u8).collect(); let fp = "ab".repeat(20);
        let w = add_with(&c, &loc, "publish", "v6_pqc", &fp, &cert).await.unwrap(); assert!(w == "ok" || w == "already_published", "{w}");
        let hash = rows(&a, &format!("select desk.wkd_hash({})", lit(&loc))).await.unwrap()[0].get(0).unwrap().to_string(); assert!(hash_ok(&hash));
        let got = lookup(&c, &hash).await.unwrap(); assert!(got.is_some(), "the directory serves a key after publish");
        assert_eq!(lookup(&c, "yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy").await.unwrap(), None);
        let s = crate::sign::Signer::from_seed_hex(&"0b".repeat(32)).unwrap();
        let r = head_with(&c, &s).await.unwrap(); assert!(r == "recorded" || r == "already", "{r}");
        let q = crate::pq::PqSigner::from_seed_hex(&"0c".repeat(32)).unwrap();
        let pr = pq_with(&c, &s, &q).await.unwrap(); assert!(pr == "recorded" || pr == "already", "post-quantum half: {pr}");
        assert_eq!(pq_with(&c, &s, &q).await.unwrap(), "already", "the same half twice is already");
        let hy: Value = serde_json::from_str(rows(&a, "select desk.keylog_signed_head_hybrid()::text").await.unwrap()[0].get(0).unwrap()).unwrap(); assert_eq!(hy["pq"]["key_id"], q.kid());
        // KERNEL VECTORS (B12 part 3): with DESK_KEYLOG_DUMP=<file> the REAL doors' answers are written for the kernel's wired test (kernel/src/keylog.rs keylog_wired): the head after the first event (what a browser saw
        // earlier), then more events, a new signed head, every inclusion answer and the consistency answer, exactly the JSON the three signed doors return.
        if let Ok(path) = std::env::var("DESK_KEYLOG_DUMP") {
            let one = |sql: String| { let a = &a; async move { serde_json::from_str::<Value>(rows(a, &sql).await.unwrap()[0].get(0).unwrap()).unwrap() } };
            let prev = one("select desk.keylog_signed_head()::text".into()).await; assert_eq!(prev["state"], "ok");
            let more = rows(&a, &format!("select local_part from desk.fadm_address where kind = 'mailbox' and visibility <> 'private' and local_part <> {} order by local_part limit 3", lit(&loc))).await.unwrap();
            for (i, r) in more.iter().enumerate() { let l = r.get(0).unwrap().to_string(); let c2: Vec<u8> = (0..180u32).map(|x| ((x + i as u32 * 13) * 5 % 253) as u8).collect(); let w = add_with(&c, &l, "publish", "v6_pqc", &format!("{:02x}", i + 1).repeat(20), &c2).await.unwrap(); assert!(w == "ok" || w == "already_published", "{w}"); }
            let w = add_with(&c, &loc, "rotate", "v6_pqc", &"cd".repeat(20), &cert.iter().map(|b| b ^ 0x5a).collect::<Vec<u8>>()).await.unwrap(); assert!(w == "ok" || w == "already_published" || w == "refused", "{w}");
            let r = head_with(&c, &s).await.unwrap(); assert!(r == "recorded" || r == "already", "{r}");
            let pr = pq_with(&c, &s, &q).await.unwrap(); assert!(pr == "recorded" || pr == "already", "{pr}");
            let sg = one("select desk.keylog_signed_head_hybrid()::text".into()).await; let size = sg["tree_size"].as_i64().unwrap(); let ps = prev["tree_size"].as_i64().unwrap();
            let mut incs = vec![]; for n in 1..=size { incs.push(one(format!("select desk.keylog_inclusion({n}, {size})::text")).await); }
            let cons = if ps < size { one(format!("select desk.keylog_consistency({ps}, {size})::text")).await } else { Value::Null };
            std::fs::write(path, json!({"pub": s.public_hex(), "pq_pub": q.public_hex(), "prev_signed": prev, "signed": sg, "inclusions": incs, "cons": cons}).to_string()).unwrap();
        }
        let au: Value = serde_json::from_str(rows(&a, "select desk.keylog_audit()::text").await.unwrap()[0].get(0).unwrap()).unwrap();
        for k in ["wkd_hash_or_cert_mismatch", "leaf_mismatch", "key_on_wrong_address", "addresses_with_two_active_keys", "heads_not_matching_tree", "heads_not_consistent"] { assert_eq!(au[k], 0, "{k}"); }
    }
}
