// ============================================================================
// P8 AW-BILL (20 Dec 2026): WAL GUARD. A NEW FILE, no existing line changed.
//
// WHY: the existing inbound handler answers 200 to Polar even when the payment
// message could NOT be written to wal/pending (it only logs). With an unwritable
// folder (wrong owner, full disk) a paid message would be acknowledged and lost.
//
// WHAT THIS DOES (a layer in front of the handler, added by ONE line in main.rs):
//   1. Before the handler runs for Polar's signed payment message, it proves the
//      WAL can take a durable write (real file, fsync, removed again).
//   2. Writable            -> the request goes on untouched (old behaviour, same bytes).
//   3. NOT writable        -> the raw message (headers + body) is saved to the first
//      spare folder that takes it (SPOOL), and Polar gets 503, so Polar keeps the
//      message and delivers it again. Nothing is acknowledged that is not on disk.
//   4. A small task replays the spare copies into the same local door as soon as
//      the WAL is writable again (the handler checks the signature as always; a copy
//      older than the handler's time window is kept as evidence, Polar's own retry
//      brings that message).
//   5. /ready/wal answers 200 only while the WAL is writable (numbers only).
// No secret is logged or stored beyond the message Polar itself sent.
// ============================================================================
use axum::{
    body::to_bytes,
    extract::Request,
    http::{HeaderMap, Method, StatusCode},
    middleware::Next,
    response::{IntoResponse, Response},
    Json,
};
use serde_json::{json, Value};
use std::io::Write;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicI64, AtomicU64, Ordering};
use std::time::Duration;

/// The engine's own signed internal doors (PCP). Every OTHER POST is an inbound message door
/// (today exactly one: Polar's signed payment message), so a door added later is guarded too.
const INTERNAL_POSTS: [&str; 4] = ["/api/v1/replay", "/api/v1/reconcile", "/api/v1/checkout", "/api/v1/portal"];
const MAX_BODY: usize = 2 * 1024 * 1024;
/// Only the headers the signature check needs are kept with a spare copy: the message id,
/// its time, its signature (by their name endings) and the content type. Never a cookie or token.
const KEEP_ENDINGS: [&str; 3] = ["-id", "-timestamp", "-signature"];

/// PURE: is this request an inbound message that must be on disk before it is acknowledged?
pub fn is_inbound(method: &Method, path: &str) -> bool {
    method == Method::POST && !INTERNAL_POSTS.iter().any(|p| path == *p || path.starts_with(&format!("{p}/")))
}

/// PURE: may this header be kept with a spare copy?
pub fn keep_header(name: &str) -> bool {
    let n = name.to_ascii_lowercase();
    n == "content-type" || (KEEP_ENDINGS.iter().any(|e| n.ends_with(e)) && !n.contains("auth") && !n.contains("cookie") && !n.contains("session"))
}

static REFUSED: AtomicU64 = AtomicU64::new(0);
static SPOOLED: AtomicU64 = AtomicU64::new(0);
static UNSPOOLED: AtomicU64 = AtomicU64::new(0);
static REPLAYED: AtomicU64 = AtomicU64::new(0);
static EXPIRED: AtomicU64 = AtomicU64::new(0);
static LAST_REFUSED_MS: AtomicI64 = AtomicI64::new(0);

fn now_ms() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0)
}

fn wal_root() -> PathBuf {
    PathBuf::from(std::env::var("WAL_DIR").unwrap_or_else(|_| "/opt/polar-rust-payment/wal".into()))
}

/// Spare folders, in order. The first one that takes a durable write wins.
fn spool_dirs() -> Vec<PathBuf> {
    let mut v = Vec::new();
    if let Ok(d) = std::env::var("POLAR_SPOOL_DIR") {
        if !d.trim().is_empty() {
            v.push(PathBuf::from(d));
        }
    }
    v.push(wal_root().join("spool"));
    v.push(PathBuf::from("/var/tmp/polar-rust-payment-spool"));
    v.push(PathBuf::from("/dev/shm/polar-rust-payment-spool"));
    v
}

/// PURE-ish: a real durable write in `dir` (file, fsync, remove). True only if all worked.
pub fn dir_takes_write(dir: &Path) -> bool {
    let probe = dir.join(format!(".guard.{}.{}", std::process::id(), now_ms()));
    let ok = (|| -> std::io::Result<()> {
        let mut f = std::fs::File::create(&probe)?;
        f.write_all(b"ok")?;
        f.sync_all()
    })()
    .is_ok();
    let _ = std::fs::remove_file(&probe);
    ok
}

pub fn wal_writable() -> bool {
    dir_takes_write(&wal_root().join("pending"))
}

/// PURE: the spare-copy file name: time first (replay in arrival order), then a safe id.
pub fn spool_name(ms: i64, id: &str) -> String {
    let safe: String = id.chars().filter(|c| c.is_ascii_alphanumeric() || *c == '-' || *c == '_').take(80).collect();
    format!("{ms:016}-{}.json", if safe.is_empty() { "noid" } else { &safe })
}

/// PURE: the spare copy itself (headers the signature needs + the exact body bytes as hex).
pub fn spool_record(ms: i64, path: &str, headers: &[(String, String)], body: &[u8]) -> Value {
    json!({ "v": 1, "received_ms": ms, "path": path, "headers": headers, "body_hex": hex(body) })
}

fn hex(b: &[u8]) -> String {
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push_str(&format!("{x:02x}"));
    }
    s
}

pub fn unhex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 {
        return None;
    }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(s.get(i..i + 2)?, 16).ok()).collect()
}

fn kept_headers(h: &HeaderMap) -> Vec<(String, String)> {
    h.iter()
        .filter(|(k, _)| keep_header(k.as_str()))
        .filter_map(|(k, v)| v.to_str().ok().map(|v| (k.as_str().to_string(), v.to_string())))
        .collect()
}

/// Durable write of one spare copy into `dir` (tmp, fsync, rename, mode 600).
pub fn spool_write(dir: &Path, name: &str, rec: &Value) -> std::io::Result<PathBuf> {
    use std::os::unix::fs::PermissionsExt;
    std::fs::create_dir_all(dir)?;
    let _ = std::fs::set_permissions(dir, std::fs::Permissions::from_mode(0o700));
    let tmp = dir.join(format!(".{name}.tmp"));
    let dst = dir.join(name);
    {
        let mut f = std::fs::File::create(&tmp)?;
        let _ = f.set_permissions(std::fs::Permissions::from_mode(0o600));
        f.write_all(rec.to_string().as_bytes())?;
        f.sync_all()?;
    }
    std::fs::rename(&tmp, &dst)?;
    if let Ok(d) = std::fs::File::open(dir) {
        let _ = d.sync_all();
    }
    Ok(dst)
}

/// THE LAYER. Only Polar's signed payment message door is guarded; every other path passes.
pub async fn guard(req: Request, next: Next) -> Response {
    if !is_inbound(req.method(), req.uri().path()) {
        return next.run(req).await;
    }
    if wal_writable() {
        return next.run(req).await;
    }
    // NOT writable: never acknowledge. Keep a spare copy if any folder takes it, answer 503.
    REFUSED.fetch_add(1, Ordering::Relaxed);
    LAST_REFUSED_MS.store(now_ms(), Ordering::Relaxed);
    let (parts, body) = req.into_parts();
    let bytes = to_bytes(body, MAX_BODY).await.unwrap_or_default();
    let headers = kept_headers(&parts.headers);
    let id = headers.iter().find(|(k, _)| k.ends_with("-id")).map(|(_, v)| v.clone()).unwrap_or_default();
    let ms = now_ms();
    let rec = spool_record(ms, parts.uri.path(), &headers, &bytes);
    let name = spool_name(ms, &id);
    let mut kept = false;
    if !bytes.is_empty() {
        for d in spool_dirs() {
            if spool_write(&d, &name, &rec).is_ok() {
                kept = true;
                break;
            }
        }
    }
    if kept {
        SPOOLED.fetch_add(1, Ordering::Relaxed);
    } else {
        UNSPOOLED.fetch_add(1, Ordering::Relaxed);
    }
    tracing::error!(
        "walguard: the payment journal folder is NOT writable; message refused with 503 so Polar delivers it again (spare copy kept: {kept})"
    );
    (StatusCode::SERVICE_UNAVAILABLE, [("retry-after", "60")], "Not stored yet, please deliver again").into_response()
}

fn spool_files() -> Vec<PathBuf> {
    let mut v: Vec<PathBuf> = Vec::new();
    for d in spool_dirs() {
        if let Ok(rd) = std::fs::read_dir(&d) {
            for e in rd.flatten() {
                let p = e.path();
                let n = p.file_name().and_then(|n| n.to_str()).unwrap_or("");
                if p.is_file() && n.ends_with(".json") && !n.starts_with('.') {
                    v.push(p);
                }
            }
        }
    }
    v.sort_by(|a, b| a.file_name().cmp(&b.file_name()));
    v
}

fn move_to(p: &Path, sub: &str) {
    if let (Some(dir), Some(name)) = (p.parent(), p.file_name()) {
        let to = dir.join(sub);
        let _ = std::fs::create_dir_all(&to);
        if std::fs::rename(p, to.join(name)).is_err() {
            let _ = std::fs::remove_file(p);
        }
    }
}

/// THE REPLAY TASK (one spawn line in main.rs). Runs for ever, never stops the engine.
pub async fn run() {
    let port: u16 = std::env::var("PORT").ok().and_then(|p| p.parse().ok()).unwrap_or(3400);
    let http = reqwest::Client::builder().timeout(Duration::from_secs(15)).build().unwrap_or_default();
    let mut warned = 0i64;
    loop {
        tokio::time::sleep(Duration::from_secs(20)).await;
        if !wal_writable() {
            if now_ms() - warned > 300_000 {
                warned = now_ms();
                tracing::error!("walguard: the payment journal folder is still NOT writable (owner or disk); payment messages are refused with 503 until it is");
            }
            continue;
        }
        for p in spool_files() {
            let Some(rec) = std::fs::read_to_string(&p).ok().and_then(|t| serde_json::from_str::<Value>(&t).ok()) else {
                move_to(&p, "unreadable");
                continue;
            };
            let Some(body) = rec["body_hex"].as_str().and_then(unhex) else {
                move_to(&p, "unreadable");
                continue;
            };
            // the copy goes back to the very door it came for (never an internal door)
            let path = rec["path"].as_str().unwrap_or("");
            if !path.starts_with('/') || !is_inbound(&Method::POST, path) {
                move_to(&p, "unreadable");
                continue;
            }
            let mut rq = http.post(format!("http://127.0.0.1:{port}{path}")).body(body);
            if let Some(hs) = rec["headers"].as_array() {
                for h in hs {
                    if let (Some(k), Some(v)) = (h[0].as_str(), h[1].as_str()) {
                        rq = rq.header(k, v);
                    }
                }
            }
            match rq.send().await {
                Ok(r) if r.status().is_success() => {
                    let text = r.text().await.unwrap_or_default();
                    if text.contains("Accepted") {
                        REPLAYED.fetch_add(1, Ordering::Relaxed);
                        move_to(&p, "replayed");
                    } else {
                        // the handler did not store it (not written): keep the copy, try later
                        break;
                    }
                }
                Ok(r) if r.status() == StatusCode::SERVICE_UNAVAILABLE => break,
                Ok(_) => {
                    // refused by the signature check (outside its time window): evidence only,
                    // Polar's own retry delivers this message.
                    EXPIRED.fetch_add(1, Ordering::Relaxed);
                    move_to(&p, "expired");
                }
                Err(_) => break,
            }
        }
    }
}

/// GET /ready/wal : 200 only while the WAL takes a durable write. Numbers only.
pub async fn ready() -> impl IntoResponse {
    let ok = wal_writable();
    let body = json!({
        "wal_writable": ok,
        "refused_with_503": REFUSED.load(Ordering::Relaxed),
        "spare_copies_kept": SPOOLED.load(Ordering::Relaxed),
        "spare_copies_failed": UNSPOOLED.load(Ordering::Relaxed),
        "spare_copies_waiting": spool_files().len(),
        "replayed": REPLAYED.load(Ordering::Relaxed),
        "outside_time_window": EXPIRED.load(Ordering::Relaxed),
        "last_refused_ms": LAST_REFUSED_MS.load(Ordering::Relaxed),
    });
    (if ok { StatusCode::OK } else { StatusCode::SERVICE_UNAVAILABLE }, Json(body))
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::{middleware, routing::post, Router};
    use std::os::unix::fs::PermissionsExt;

    fn tmp(tag: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("walguard-{tag}-{}-{}", std::process::id(), now_ms()));
        std::fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn names_and_hex_are_safe() {
        assert_eq!(spool_name(5, "evt_1/../x"), "0000000000000005-evt_1x.json");
        assert_eq!(spool_name(5, ""), "0000000000000005-noid.json");
        let b = vec![0u8, 255, 16, 7];
        assert_eq!(unhex(&hex(&b)).unwrap(), b);
        assert!(unhex("abc").is_none());
        assert!(unhex("zz").is_none());
    }

    #[test]
    fn only_inbound_posts_are_guarded_and_only_signature_headers_are_kept() {
        assert!(is_inbound(&Method::POST, "/api/v1/any-inbound-door"));
        assert!(!is_inbound(&Method::GET, "/api/v1/any-inbound-door"));
        for p in ["/api/v1/replay", "/api/v1/reconcile", "/api/v1/checkout", "/api/v1/portal", "/api/v1/checkout/abc"] {
            assert!(!is_inbound(&Method::POST, p), "{p}");
        }
        assert!(keep_header("X-Msg-Id") && keep_header("x-msg-timestamp") && keep_header("x-msg-signature") && keep_header("Content-Type"));
        assert!(!keep_header("authorization") && !keep_header("cookie") && !keep_header("x-session-id") && !keep_header("x-auth-signature") && !keep_header("user-agent"));
    }

    #[test]
    fn a_folder_that_cannot_take_a_write_says_no() {
        let d = tmp("probe");
        assert!(dir_takes_write(&d));
        assert!(!dir_takes_write(&d.join("missing")));
        assert!(std::fs::read_dir(&d).unwrap().next().is_none(), "the probe leaves nothing behind");
    }

    #[test]
    fn a_spare_copy_is_durable_private_and_reads_back() {
        let d = tmp("spool");
        let rec = spool_record(9, "/in", &[("msg-id".into(), "m1".into())], b"{\"a\":1}");
        let p = spool_write(&d.join("s"), &spool_name(9, "m1"), &rec).unwrap();
        let mode = std::fs::metadata(&p).unwrap().permissions().mode() & 0o777;
        assert_eq!(mode, 0o600);
        let back: Value = serde_json::from_str(&std::fs::read_to_string(&p).unwrap()).unwrap();
        assert_eq!(unhex(back["body_hex"].as_str().unwrap()).unwrap(), b"{\"a\":1}");
        assert_eq!(back["headers"][0][1], "m1");
    }

    // One test owns the process env (WAL_DIR, POLAR_SPOOL_DIR), so no other test sets it.
    #[tokio::test]
    async fn unwritable_wal_gets_503_and_a_spare_copy_writable_wal_passes_untouched() {
        let root = tmp("layer");
        let spool = root.join("spare");
        unsafe { std::env::set_var("WAL_DIR", root.join("wal")) };
        unsafe { std::env::set_var("POLAR_SPOOL_DIR", &spool) };
        let app = Router::new()
            .route("/in", post(|b: String| async move { format!("handler saw {}", b.len()) }))
            .route("/api/v1/portal", post(|| async { "other" }))
            .layer(middleware::from_fn(guard));
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = l.local_addr().unwrap();
        tokio::spawn(async move { axum::serve(l, app).await.unwrap() });
        let c = reqwest::Client::new();
        let url = format!("http://{addr}/in");

        // 1) no wal/pending at all = not writable: 503, handler NOT run, spare copy kept
        let r = c.post(&url).header("x-msg-id", "msg_1").header("x-msg-signature", "v1,x").header("authorization", "Bearer never-kept").body("{\"type\":\"order.paid\"}").send().await.unwrap();
        assert_eq!(r.status(), 503);
        assert_eq!(r.headers().get("retry-after").unwrap(), "60");
        assert!(!r.text().await.unwrap().contains("handler saw"));
        let files = spool_files();
        assert_eq!(files.len(), 1);
        let rec: Value = serde_json::from_str(&std::fs::read_to_string(&files[0]).unwrap()).unwrap();
        assert_eq!(unhex(rec["body_hex"].as_str().unwrap()).unwrap(), b"{\"type\":\"order.paid\"}");
        assert!(rec["headers"].to_string().contains("msg_1"));
        assert!(!rec.to_string().contains("never-kept"), "an authorization header is never stored");
        assert_eq!(rec["path"], "/in");
        assert!(!wal_writable());

        // 2) an internal signed door is never guarded
        let r = c.post(format!("http://{addr}/api/v1/portal")).send().await.unwrap();
        assert_eq!(r.text().await.unwrap(), "other");

        // 3) the folder exists and takes writes: the request reaches the handler with the same bytes
        std::fs::create_dir_all(root.join("wal/pending")).unwrap();
        assert!(wal_writable());
        let r = c.post(&url).body("12345").send().await.unwrap();
        assert_eq!(r.status(), 200);
        assert_eq!(r.text().await.unwrap(), "handler saw 5");
        assert_eq!(spool_files().len(), 1, "a passed message leaves no spare copy");

        // 4) a read-only folder (the live fault: wrong owner) is refused again (skipped for root, who may write anywhere)
        std::fs::set_permissions(root.join("wal/pending"), std::fs::Permissions::from_mode(0o500)).unwrap();
        if !dir_takes_write(&root.join("wal/pending")) {
            let r = c.post(&url).header("x-msg-id", "msg_2").body("x").send().await.unwrap();
            assert_eq!(r.status(), 503);
            assert_eq!(spool_files().len(), 2);
        }
        std::fs::set_permissions(root.join("wal/pending"), std::fs::Permissions::from_mode(0o700)).unwrap();
    }
}
