// trustx_glue: the E284 writer (K11.2, his 28 Dec 2026 02:54 word "3b.2 E284 Rust writer ... ONE GO MAIN DONO GREEN KERO"). SIDE: AWAM, only Business Pro,
// Business Premium and Business Max (the database rule trust_entitled284 decides, never this file). Road: WebTransport primary, HTTP/3 fallback; this module is
// part of the Rust + Tokio + Axum engine and has no browser door.
//
// Three jobs, one Tokio loop (TRUST_WRITER=off stops all three and the hook):
//   TRW-1..4 receipts: ansign_glue offers every signed answer of a signed-in caller (both roads); a bounded queue (8192) feeds one worker that finds the
//            company (60 s cache), asks the database rule once per company (10 minutes), makes a one-member RFC 9421 Signature-Input over "@status"
//            and "content-digest" for the same bytes (RFC 9530 sha-256 and sha-512), signs that base with Ed25519 AND ML-DSA-65 and writes trust_receipt_add284.
//   TRW-5    heads: every 5 minutes trust_heads_due284; the head text is rebuilt here and must equal the database text; signed Ed25519 AND ML-DSA-65
//            (sign_statement); trust_head_store284 recomputes the RFC 9162 root and refuses a smaller head.
//   TRW-6    domains: every 30 minutes trust_due284; per domain the CAA through /etc/resolv.conf only (with the DNSSEC AD bit), the key and the lifetime
//            of the mta-sts.<domain> certificate this server serves, and whether Let's Encrypt offers a Merkle Tree Certificate profile in production;
//            written through trust_domain_note284 (append only when something changed).
// Nothing secret is logged; a token is never logged and is kept only as a SHA-256 key of the company cache.

use crate::trustx_core as c;
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::collections::HashMap;
use std::net::SocketAddr;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};
use tokio::net::UdpSocket;
use tokio::sync::mpsc;

static TX: OnceLock<mpsc::Sender<crate::ansign_glue::ReceiptOffer>> = OnceLock::new();
pub static DROPPED: AtomicU64 = AtomicU64::new(0);
pub static WRITTEN: AtomicU64 = AtomicU64::new(0);
pub static REFUSED: AtomicU64 = AtomicU64::new(0);

pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> axum::response::Response {
    use axum::response::IntoResponse;
    crate::err(axum::http::StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

fn on() -> bool {
    !std::env::var("TRUST_WRITER").map(|v| v.eq_ignore_ascii_case("off")).unwrap_or(false)
}

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

/// TRW-1 + TRW-4: the hook ansign_glue calls. One try; a full queue is counted, never waited on.
fn offer(o: crate::ansign_glue::ReceiptOffer) {
    if let Some(tx) = TX.get() {
        if tx.try_send(o).is_err() {
            DROPPED.fetch_add(1, Ordering::Relaxed);
        }
    }
}

fn sv<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(Value::as_str).unwrap_or("")
}

// ── TRW-2: the company of the caller and the package rule of the database ────────────────────────────────────────────────

fn org_cache() -> &'static Mutex<HashMap<String, (Instant, String)>> {
    static C: OnceLock<Mutex<HashMap<String, (Instant, String)>>> = OnceLock::new();
    C.get_or_init(|| Mutex::new(HashMap::new()))
}

fn plan_cache() -> &'static Mutex<HashMap<String, (Instant, bool)>> {
    static C: OnceLock<Mutex<HashMap<String, (Instant, bool)>>> = OnceLock::new();
    C.get_or_init(|| Mutex::new(HashMap::new()))
}

async fn org_of(token: &str) -> Option<String> {
    let key = hex(&Sha256::digest(token.as_bytes()));
    if let Ok(m) = org_cache().lock() {
        if let Some((at, o)) = m.get(&key) {
            if at.elapsed() < Duration::from_secs(c::ORG_CACHE_S) {
                return Some(o.clone());
            }
        }
    }
    let org = crate::mail_identity(token, "").await.ok()?.org_id;
    if !c::uuid_ok(&org) {
        return None;
    }
    if let Ok(mut m) = org_cache().lock() {
        if m.len() > 4096 {
            m.clear();
        }
        m.insert(key, (Instant::now(), org.clone()));
    }
    Some(org)
}

async fn entitled(org: &str) -> bool {
    if let Ok(m) = plan_cache().lock() {
        if let Some((at, yes)) = m.get(org) {
            if at.elapsed() < Duration::from_secs(c::PLAN_CACHE_S) {
                return *yes;
            }
        }
    }
    let yes = match crate::sb_rpc("trust_entitled284", json!({ "p_org": org })).await {
        Ok(v) => v.get("receipts").and_then(Value::as_bool).unwrap_or(false),
        Err(_) => return false, // not remembered: the next answer asks again
    };
    remember(org, yes);
    yes
}

fn remember(org: &str, yes: bool) {
    if let Ok(mut m) = plan_cache().lock() {
        if m.len() > 4096 {
            m.clear();
        }
        m.insert(org.to_string(), (Instant::now(), yes));
    }
}

// ── TRW-3: one receipt ───────────────────────────────────────────────────────────────────────────────────────────────

async fn write_one(o: crate::ansign_glue::ReceiptOffer) {
    let Some(org) = org_of(&o.token).await else { return };
    if !entitled(&org).await {
        return;
    }
    let (d256, d512) = (Sha256::digest(&o.body), Sha512::digest(&o.body));
    let (b256, b512) = (hex(&d256), hex(&d512));
    let Some(digest) = crate::ansign_core::h9421_content_digest(&d256, &d512) else { return };
    let Some(kid) = crate::ansign_glue::answer_kid() else { return };
    let Some(params) = c::receipt_params(o.ts, &o.nonce, &kid) else { return };
    let Some(base) = c::receipt_base(o.status, &digest, &params) else { return };
    // Ed25519 AND ML-DSA-65 over the receipt's own RFC 9421 base (the same answer keys, the statement context of ansign)
    let Some(sig) = crate::ansign_glue::sign_statement(c::RECEIPT_PATH, &o.nonce, base.as_bytes()) else { return };
    let rid = hex(&Sha256::digest(c::request_seed(&o.path, &o.nonce, o.ts, &b512).as_bytes()))[..40].to_string();
    if !c::request_id_ok(&rid) {
        return;
    }
    let body = json!({ "p_org": org, "p_request_id": rid, "p_status": o.status, "p_sig_input": c::receipt_input(&params), "p_digest": digest,
                       "p_body256": b256, "p_body512": b512, "p_sig": sig });
    match crate::sb_rpc("trust_receipt_add284", body).await {
        Ok(v) if v.get("ok").and_then(Value::as_bool) == Some(true) => {
            WRITTEN.fetch_add(1, Ordering::Relaxed);
        }
        Ok(v) => {
            REFUSED.fetch_add(1, Ordering::Relaxed);
            let why = sv(&v, "why");
            if why == "not_in_plan" {
                remember(&org, false);
            }
            static LAST: AtomicU64 = AtomicU64::new(0);
            let now = now_s() as u64;
            if now.saturating_sub(LAST.swap(now, Ordering::Relaxed)) >= 60 {
                eprintln!("[trustx] a receipt was refused: {}", why.chars().filter(|c| c.is_ascii_alphanumeric() || *c == '_').take(40).collect::<String>());
            }
        }
        Err(_) => {
            REFUSED.fetch_add(1, Ordering::Relaxed);
        }
    }
}

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

// ── TRW-5: signed heads ─────────────────────────────────────────────────────────────────────────────────────────────

async fn head_round() -> usize {
    let Ok(due) = crate::sb_rpc("trust_heads_due284", json!({ "p_limit": 50 })).await else { return 0 };
    let mut n = 0;
    for d in due.as_array().cloned().unwrap_or_default() {
        let (org, root, last) = (sv(&d, "org"), sv(&d, "root"), sv(&d, "last512"));
        let size = d.get("size").and_then(Value::as_i64).unwrap_or(0);
        let Some(text) = c::head_text(org, size, root, last) else { continue };
        if sv(&d, "text") != text {
            eprintln!("[trustx] the head text of the database differs from the engine's; no head is signed");
            continue;
        }
        let Some(nonce) = c::head_nonce(root) else { continue };
        let Some(sig) = crate::ansign_glue::sign_statement(c::HEAD_PATH, &nonce, text.as_bytes()) else {
            eprintln!("[trustx] answer keys are off; no head is signed");
            return n;
        };
        match crate::sb_rpc("trust_head_store284", json!({ "p_org": org, "p_size": size, "p_root": root, "p_sig": sig })).await {
            Ok(v) if v.get("ok").and_then(Value::as_bool) == Some(true) => n += 1,
            Ok(v) => eprintln!("[trustx] a head was refused: {}", sv(&v, "why").chars().filter(|c| c.is_ascii_alphanumeric() || *c == '_').take(40).collect::<String>()),
            Err(_) => {}
        }
    }
    n
}

// ── TRW-6: the domain watch ────────────────────────────────────────────────────────────────────────────────────────

fn resolvers() -> Vec<SocketAddr> {
    std::fs::read_to_string("/etc/resolv.conf")
        .unwrap_or_default()
        .lines()
        .filter_map(|l| l.trim().strip_prefix("nameserver").map(|x| x.trim().to_string()))
        .filter_map(|ip| ip.parse::<std::net::IpAddr>().ok().map(|a| SocketAddr::new(a, 53)))
        .collect()
}

fn qid() -> u16 {
    let mut b = [0u8; 2];
    if std::fs::File::open("/dev/urandom").and_then(|mut f| std::io::Read::read_exact(&mut f, &mut b)).is_ok() {
        return u16::from_be_bytes(b);
    }
    let n = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(7);
    (n ^ (n >> 16)) as u16
}

/// The CAA of one name through the server's own resolver (RFC 8659), with the AD bit. Err = the resolver did not answer (the domain is read next round).
async fn caa_of(name: &str) -> Result<crate::techwatch_core::CaaAnswer, ()> {
    for server in resolvers() {
        let id = qid();
        let Some(pkt) = crate::techwatch_core::dns_query(id, name, crate::techwatch_core::T_CAA) else { return Err(()) };
        let fut = async {
            let sock = UdpSocket::bind(if server.is_ipv4() { "0.0.0.0:0" } else { "[::]:0" }).await.ok()?;
            sock.send_to(&pkt, server).await.ok()?;
            let mut buf = vec![0u8; 4096];
            loop {
                let (n, from) = sock.recv_from(&mut buf).await.ok()?;
                if from.ip() != server.ip() {
                    continue;
                }
                if let Some(a) = crate::techwatch_core::caa_read(&buf[..n]) {
                    if a.id == id {
                        return Some(a);
                    }
                }
            }
        };
        if let Ok(Some(a)) = tokio::time::timeout(Duration::from_secs(4), fut).await {
            if a.rcode == 0 || a.rcode == 3 {
                return Ok(a);
            }
        }
    }
    Err(())
}

/// Key name and profile of the certificate this server serves for mta-sts.<domain>. (None, None) when there is none yet (Caddy asks for it on demand).
async fn cert_facts(domain: &str) -> (Option<&'static str>, Option<&'static str>) {
    let Some(name) = c::mta_sts_name(domain) else { return (None, None) };
    let chain = tokio::task::spawn_blocking(move || crate::techwatch_glue::served_chain(&name)).await.ok().and_then(Result::ok);
    let Some(leaf) = chain.as_ref().and_then(|ch| ch.first()) else { return (None, None) };
    let key = c::key_alg(crate::techwatch_core::key_kind(leaf));
    let profile = c::validity(leaf).and_then(|(nb, na)| c::profile_of(na - nb));
    (key, profile)
}

async fn mtc_offered() -> bool {
    let Some(h) = crate::techwatch_glue::http() else { return false };
    crate::techwatch_glue::le_profiles(&h).await.map(|ps| ps.iter().any(|p| crate::techwatch_core::is_mtc_profile(p))).unwrap_or(false)
}

async fn domain_round() -> usize {
    let Ok(due) = crate::sb_rpc("trust_due284", json!({ "p_limit": 100 })).await else { return 0 };
    let list: Vec<String> = due.as_array().cloned().unwrap_or_default().iter().map(|d| sv(d, "domain").to_string()).filter(|d| c::mta_sts_name(d).is_some()).collect();
    if list.is_empty() {
        return 0;
    }
    let mtc = mtc_offered().await;
    let mut n = 0;
    for d in list {
        let Ok(caa) = caa_of(&d).await else { continue };
        let (key, profile) = cert_facts(&d).await;
        let body = json!({ "p_domain": d, "p_caa": crate::techwatch_core::caa_lines(&caa.records), "p_key_alg": key, "p_profile": profile,
                           "p_dnssec": caa.ad && caa.rcode == 0, "p_ca_offers_mtc": mtc, "p_account": Value::Null });
        if let Ok(v) = crate::sb_rpc("trust_domain_note284", body).await {
            if v.get("ok").and_then(Value::as_bool) == Some(true) {
                n += 1;
            }
        }
        tokio::time::sleep(Duration::from_millis(200)).await;
    }
    n
}

// ── TRW-8 + TRW-9: the loop ────────────────────────────────────────────────────────────────────────────────────────

pub async fn writer_loop() {
    if !on() {
        eprintln!("[trustx] TRUST_WRITER=off: no receipts, heads or domain readings");
        return;
    }
    let (tx, mut rx) = mpsc::channel::<crate::ansign_glue::ReceiptOffer>(c::QUEUE);
    if TX.set(tx).is_err() || crate::ansign_glue::RECEIPT_HOOK.set(offer).is_err() {
        eprintln!("[trustx] the writer was started twice; the second start does nothing");
        return;
    }
    tokio::spawn(async move {
        while let Some(o) = rx.recv().await {
            write_one(o).await;
        }
    });
    let (mut last_head, mut last_domain, mut last_drop) = (Instant::now() - Duration::from_secs(c::HEAD_EVERY_S), Instant::now(), 0u64);
    tokio::time::sleep(Duration::from_secs(20)).await;
    loop {
        if last_head.elapsed() >= Duration::from_secs(c::HEAD_EVERY_S) {
            let n = head_round().await;
            if n > 0 {
                eprintln!("[trustx] {n} signed head(s) stored");
            }
            last_head = Instant::now();
        }
        if last_domain.elapsed() >= Duration::from_secs(c::DOMAIN_EVERY_S) {
            let n = domain_round().await;
            eprintln!("[trustx] domain round: {n} domain(s) read; receipts written {}, refused {}", WRITTEN.load(Ordering::Relaxed), REFUSED.load(Ordering::Relaxed));
            last_domain = Instant::now();
        }
        let d = DROPPED.load(Ordering::Relaxed);
        if d > last_drop {
            eprintln!("[trustx] the receipt queue was full; {} offer(s) were not written (counted since start: {d})", d - last_drop);
            last_drop = d;
        }
        tokio::time::sleep(Duration::from_secs(60)).await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hook_without_a_queue_does_nothing_and_counts_nothing() {
        // no TX set: offer must return at once and count no drop
        let before = DROPPED.load(Ordering::Relaxed);
        offer(crate::ansign_glue::ReceiptOffer { token: "t".into(), path: "/rpc/x".into(), nonce: "n".into(), ts: 1, status: 200, body: axum::body::Bytes::from_static(b"{}") });
        assert_eq!(DROPPED.load(Ordering::Relaxed), before);
    }

    #[test]
    fn request_id_is_40_hex_and_depends_on_the_body() {
        let a = hex(&Sha256::digest(c::request_seed("/rpc/x", "n", 7, &"a".repeat(128)).as_bytes()))[..40].to_string();
        let b = hex(&Sha256::digest(c::request_seed("/rpc/x", "n", 7, &"b".repeat(128)).as_bytes()))[..40].to_string();
        assert!(c::request_id_ok(&a) && a != b);
    }
}
