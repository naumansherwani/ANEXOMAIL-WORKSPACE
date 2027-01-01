//! K11.2 K2-24 + K2-17 (his 27 Dec 2026 01:24 and 11:29 words): the technology watch loop on the engine (Rust + Tokio).
//! Every 6 hours it reads the Let's Encrypt production directory, the CAA of anexomail.com through this server's own resolver,
//! the IETF state of draft-ietf-plants-merkle-tree-certs and the served certificate chains; it keeps the facts as one canonical
//! text with SHA-256 AND SHA-512 in a root only state file, and mails security@anexomail.com a notice signed with Ed25519 AND
//! ML-DSA-65 the moment a condition first appears. No browser door; TECHWATCH=off stops it. Nothing secret is ever logged or mailed.

use crate::techwatch_core as c;
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::io::Write as _;
use std::net::{IpAddr, SocketAddr, TcpStream};
use std::sync::{Arc, OnceLock};
use std::time::Duration;
use tokio::net::UdpSocket;

type Resp = axum::response::Response;

/// No browser door: the installer still joins every module to the procedure dispatcher, so this module answers "not here" for every name.
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    use axum::response::IntoResponse;
    crate::err(axum::http::StatusCode::NOT_FOUND, "procedure_not_in_rust", "Unknown procedure").into_response()
}

const ROUND: i64 = 6 * 3600;
const IO: Duration = Duration::from_secs(6);

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn state_path() -> String {
    let v = crate::env_var("TECHWATCH_STATE");
    if v.starts_with('/') { v } else { "/etc/anexomail/techwatch-state.json".to_string() }
}

// ── TW-1: the Let's Encrypt production directory ────────────────────────────────────────────────────────────────────────────────────────────

pub(crate) fn http() -> Option<reqwest::Client> {
    reqwest::Client::builder()
        .timeout(Duration::from_secs(20))
        .https_only(true)
        .redirect(reqwest::redirect::Policy::limited(3))
        .user_agent("Anexomail-technology-watch/1 (+mailto:security@anexomail.com)")
        .build()
        .ok()
}

/// acme-v02.api.letsencrypt.org/directory (c::LE_DIRECTORY): the production ACME directory of RFC 8555.
pub(crate) async fn le_profiles(h: &reqwest::Client) -> Result<Vec<String>, String> {
    let r = h.get(c::LE_DIRECTORY).send().await.map_err(|_| "the directory did not answer".to_string())?;
    if !r.status().is_success() {
        return Err(format!("the directory answered {}", r.status().as_u16()));
    }
    let v: Value = r.json().await.map_err(|_| "the directory answer is not JSON".to_string())?;
    // RFC 8555 7.1.1 directory "meta", profiles of draft-ietf-acme-profiles: { "name": "description", ... }
    let names = v.get("meta").and_then(|m| m.get("profiles")).and_then(|p| p.as_object()).map(|o| o.keys().cloned().collect::<Vec<_>>()).unwrap_or_default();
    Ok(c::profiles(names))
}

// ── TW-4: the IETF state of the Merkle Tree Certificates draft ───────────────────────────────────────────────────────────────────────────────

async fn ietf_draft(h: &reqwest::Client, name: &str) -> Result<c::Draft, String> {
    let r = h.get(format!("https://datatracker.ietf.org/doc/{name}/doc.json")).send().await.map_err(|_| "the IETF tracker did not answer".to_string())?;
    if !r.status().is_success() {
        return Err(format!("the IETF tracker answered {}", r.status().as_u16()));
    }
    let v: Value = r.json().await.map_err(|_| "the IETF tracker answer is not JSON".to_string())?;
    let s = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    c::draft_of(&s("rev"), &s("state"), &s("iesg_state")).ok_or_else(|| "the IETF tracker answer has no revision".to_string())
}

// ── TW-2: the CAA through this server's own resolver ────────────────────────────────────────────────────────────────────────────────────────

fn resolvers() -> Vec<SocketAddr> {
    let txt = std::fs::read_to_string("/etc/resolv.conf").unwrap_or_default();
    let mut v: Vec<SocketAddr> = txt
        .lines()
        .filter_map(|l| l.trim().strip_prefix("nameserver"))
        .filter_map(|a| a.trim().split('%').next().and_then(|x| x.parse::<IpAddr>().ok()))
        .map(|ip| SocketAddr::new(ip, 53))
        .take(3)
        .collect();
    if v.is_empty() {
        v.push(SocketAddr::new(IpAddr::from([127, 0, 0, 53]), 53));
    }
    v
}

fn qid() -> u16 {
    let mut b = [0u8; 2];
    if getrandom_fill(&mut b) { u16::from_be_bytes(b) } else { (now_s() as u16) ^ 0x5a5a }
}

fn getrandom_fill(b: &mut [u8]) -> bool {
    std::fs::File::open("/dev/urandom").and_then(|mut f| std::io::Read::read_exact(&mut f, b)).is_ok()
}

async fn caa() -> Result<c::CaaAnswer, String> {
    for server in resolvers() {
        let id = qid();
        let Some(pkt) = c::dns_query(id, c::APEX, c::T_CAA) else { return Err("bad question".into()) };
        let fut = async {
            let sock = UdpSocket::bind(if server.is_ipv4() { "0.0.0.0:0" } else { "[::]:0" }).await.ok()?;
            sock.send_to(&pkt, server).await.ok()?;
            let mut buf = vec![0u8; 4096];
            loop {
                let (n, from) = sock.recv_from(&mut buf).await.ok()?;
                if from.ip() != server.ip() {
                    continue;
                }
                if let Some(a) = c::caa_read(&buf[..n]) {
                    if a.id == id {
                        return Some(a);
                    }
                }
            }
        };
        if let Ok(Some(a)) = tokio::time::timeout(Duration::from_secs(4), fut).await {
            if a.rcode == 0 {
                return Ok(a);
            }
        }
    }
    Err("the resolver of this server did not answer".into())
}

// ── TW-5: the served chains (TLS to this machine, the public name checked against the web roots) ─────────────────────────────────────────────

fn tls_config() -> Result<Arc<rustls::ClientConfig>, String> {
    static CFG: OnceLock<Result<Arc<rustls::ClientConfig>, String>> = OnceLock::new();
    CFG.get_or_init(|| {
        let mut roots = rustls::RootCertStore::empty();
        roots.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());
        // the footer road: TLS 1.3 only, AES-256-GCM first, X25519MLKEM768 first (rustls-post-quantum, the same groups as the database road)
        let mut p = rustls::crypto::ring::default_provider();
        p.cipher_suites = vec![rustls::crypto::ring::cipher_suite::TLS13_AES_256_GCM_SHA384, rustls::crypto::ring::cipher_suite::TLS13_CHACHA20_POLY1305_SHA256];
        p.kx_groups = vec![rustls_post_quantum::X25519MLKEM768, rustls::crypto::ring::kx_group::X25519, rustls::crypto::ring::kx_group::SECP384R1,
                           rustls::crypto::ring::kx_group::SECP256R1];
        let provider = Arc::new(p);
        let cfg = rustls::ClientConfig::builder_with_provider(provider)
            .with_protocol_versions(&[&rustls::version::TLS13])
            .map_err(|e| e.to_string())?
            .with_root_certificates(roots)
            .with_no_client_auth();
        Ok(Arc::new(cfg))
    })
    .clone()
}

pub(crate) fn served_chain(name: &str) -> Result<Vec<Vec<u8>>, String> {
    let addr: SocketAddr = ([127, 0, 0, 1], 443).into();
    let tcp = TcpStream::connect_timeout(&addr, IO).map_err(|_| "no answer on 443".to_string())?;
    let _ = tcp.set_read_timeout(Some(IO));
    let _ = tcp.set_write_timeout(Some(IO));
    let sn = rustls::pki_types::ServerName::try_from(name.to_string()).map_err(|_| "bad name".to_string())?;
    let conn = rustls::ClientConnection::new(tls_config()?, sn).map_err(|_| "tls setup".to_string())?;
    let mut tls = rustls::StreamOwned::new(conn, tcp);
    while tls.conn.is_handshaking() {
        tls.conn.complete_io(&mut tls.sock).map_err(|e| {
            if e.to_string().to_ascii_lowercase().contains("certificate") { "the certificate does not verify".to_string() } else { "the handshake did not finish".to_string() }
        })?;
    }
    let chain: Vec<Vec<u8>> = tls.conn.peer_certificates().map(|cs| cs.iter().map(|c| c.as_ref().to_vec()).collect()).unwrap_or_default();
    let _ = tls.conn.send_close_notify();
    let _ = tls.flush();
    if chain.is_empty() { Err("no certificate".into()) } else { Ok(chain) }
}

/// The mail server chain: the PEM file postfix serves (smtpd_tls_cert_file), every certificate in it.
pub(crate) async fn mail_chain() -> Result<Vec<Vec<u8>>, String> {
    use base64::Engine as _;
    let out = tokio::process::Command::new("postconf").args(["-h", "smtpd_tls_cert_file"]).kill_on_drop(true).output().await.map_err(|_| "postconf did not run".to_string())?;
    let path = String::from_utf8_lossy(&out.stdout).trim().to_string();
    if !path.starts_with('/') {
        return Err("no mail certificate file".into());
    }
    let pem = tokio::fs::read_to_string(&path).await.map_err(|_| "the mail certificate file could not be read".to_string())?;
    let mut v = Vec::new();
    for part in pem.split("-----BEGIN CERTIFICATE-----").skip(1).take(8) {
        let Some(b) = part.split("-----END CERTIFICATE-----").next() else { continue };
        let b64: String = b.chars().filter(|ch| !ch.is_whitespace()).collect();
        if let Ok(d) = base64::engine::general_purpose::STANDARD.decode(b64) {
            v.push(d);
        }
    }
    if v.is_empty() { Err("no certificate in the mail file".into()) } else { Ok(v) }
}

async fn chains() -> Vec<(String, Result<c::Chain, String>)> {
    let mut v = Vec::new();
    for n in c::CHAIN_NAMES {
        let name = n.to_string();
        let r = tokio::task::spawn_blocking(move || served_chain(&name)).await.unwrap_or_else(|_| Err("the check stopped".into()));
        v.push((n.to_string(), r.and_then(|ders| c::chain_of(n, &ders).ok_or_else(|| "no certificate".into()))));
    }
    let m = mail_chain().await.and_then(|ders| c::chain_of("mail.anexomail.com", &ders).ok_or_else(|| "no certificate".into()));
    v.push(("mail.anexomail.com".into(), m));
    v
}

// ── TW-7: the state file (root only, 0600, written by rename) ─────────────────────────────────────────────────────────────────────────────────

fn load_state() -> Value {
    c::read_private(&state_path()).and_then(|t| serde_json::from_str::<Value>(&t).ok()).filter(|v| v.is_object()).unwrap_or_else(|| json!({}))
}

fn save_state(v: &Value) -> bool {
    serde_json::to_vec_pretty(v).map(|b| c::write_private(&state_path(), &b)).unwrap_or(false)
}

fn strs(v: &Value, k: &str) -> Vec<String> {
    v.get(k).and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|x| x.as_str().map(str::to_string)).collect()).unwrap_or_default()
}

// ── TW-8: the signed notice to security@anexomail.com ─────────────────────────────────────────────────────────────────────────────────────────

async fn mail(n: u64, level: &str, key: &str, words: &str, facts256: &str) -> Result<String, String> {
    let cond = c::Cond { key: key.to_string(), level: if c::level_ok(level) { match level { "critical" => "critical", "high" => "high", _ => "info" } } else { return Err("level".into()) }, words: words.to_string(), base: false };
    let text = c::alert_text(&cond, n, facts256, &c::utc(now_s())).ok_or("text shape")?;
    let t256 = c::hex(&Sha256::digest(text.as_bytes()));
    let nonce: String = t256.chars().take(32).collect();
    let sig = crate::ansign_glue::sign_statement("/hub/techwatch-alert", &nonce, text.as_bytes()).ok_or("not signed")?;
    let kid = sig.split('.').nth(1).unwrap_or("-").to_string();
    let body = c::alert_body(&text, &kid, &t256, &sig).ok_or("body shape")?;
    let subject = c::alert_subject(cond.level, n).ok_or("subject shape")?;
    let to = vec![c::SECURITY_MAILBOX.to_string()];
    let message_id = format!("techwatch.{nonce}@{}", crate::mail_core::DOMAIN);
    let date = crate::mail_core::rfc_date(now_s());
    let boundary = format!("ax_{nonce}");
    let msg = crate::mail_core::Msg { from: c::SECURITY_MAILBOX, from_name: Some("Anexomail Security"), to: &to, cc: &[], reply_to: None,
                                      subject: &subject, text: &body, html: None, message_id: &message_id, date: &date, boundary: &boundary };
    let data = crate::mail_core::build_message(&msg);
    let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
    let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
    match tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&host, port, c::SECURITY_MAILBOX, &to, &data)).await {
        Ok(Ok(_)) => Ok(t256),
        Ok(Err(e)) => Err(format!("the mail server said: {}", e.chars().take(120).collect::<String>())),
        Err(_) => Err("the send stopped".into()),
    }
}

/// Sends every queued notice; a sent one becomes a line of the SHA-256 AND SHA-512 chain of the state file, a failed one stays queued.
async fn send_queue(st: &mut Value) {
    let queue = st.get("queue").and_then(|x| x.as_array()).cloned().unwrap_or_default();
    let mut keep = Vec::new();
    for q in queue {
        let n = q.get("n").and_then(|x| x.as_u64()).unwrap_or(0);
        let s = |k: &str| q.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
        match mail(n, &s("level"), &s("key"), &s("words"), &s("facts256")).await {
            Ok(t256) => {
                let prev = st.get("chain_head512").and_then(|x| x.as_str()).unwrap_or("").to_string();
                let line = format!("{n}|{}|{}|{t256}|{prev}", s("level"), s("key"));
                let h256 = c::hex(&Sha256::digest(line.as_bytes()));
                let h512 = c::hex(&Sha512::digest(line.as_bytes()));
                let mut log = st.get("sent").and_then(|x| x.as_array()).cloned().unwrap_or_default();
                log.push(json!({ "n": n, "level": s("level"), "key": s("key"), "text256": t256, "at": c::utc(now_s()), "line256": h256, "line512": h512 }));
                let cut = log.len().saturating_sub(200);
                st["sent"] = Value::Array(log.split_off(cut));
                st["chain_head512"] = json!(h512);
                eprintln!("[techwatch] notice {n} ({}) mailed to security@anexomail.com", s("level"));
            }
            Err(e) => {
                eprintln!("[techwatch] notice {n} waits: {e}");
                keep.push(q);
            }
        }
    }
    keep.truncate(100);
    st["queue"] = Value::Array(keep);
}

// ── One round ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────

/// E302: one question to the watch of the database doors. Words are cut and cleaned, they end in a mail.
async fn doors_ask() -> Result<(Vec<String>, u64), String> {
    let v = crate::sb_rpc("iron_watch302", json!({})).await?;
    let a = v.get("soft").and_then(|x| x.as_array()).ok_or("the answer has no list")?;
    let n = v.get("doors").and_then(|x| x.as_u64()).filter(|n| *n > 0).ok_or("the answer names no sealed door")?;
    Ok((a.iter().filter_map(|x| x.as_str()).map(|w| w.chars().filter(|c| !c.is_control()).take(200).collect()).take(40).collect(), n))
}

/// The doors as the watch sees them now. A soft door is asked a second time; a watch that stays silent for three passes is itself a finding.
async fn iron(st: &mut Value) -> Result<Vec<String>, String> {
    let mut r = doors_ask().await;
    if let Ok((one, _)) = &r {
        if !one.is_empty() {
            let one = one.clone();
            tokio::time::sleep(Duration::from_secs(90)).await;
            r = doors_ask().await.map(|(two, n)| (c::soft_twice(&one, &two), n));
        }
    }
    match r {
        Ok((soft, n)) => {
            st["doors_missed"] = json!(0);
            st["doors_last"] = json!(now_s());
            st["doors_sealed"] = json!(n);
            st["doors_soft"] = json!(soft.len());
            eprintln!("[techwatch] doors of the database: {n} sealed, {} soft", soft.len());
            Ok(soft)
        }
        Err(e) => {
            let missed = st.get("doors_missed").and_then(|x| x.as_u64()).unwrap_or(0) + 1;
            st["doors_missed"] = json!(missed);
            if c::doors_silent(missed) {
                Ok(vec![c::DOORS_SILENT.to_string()])
            } else {
                Err(e)
            }
        }
    }
}

/// What is new goes into the queue of notices; the open keys follow.
fn take_news(st: &mut Value, facts: &c::Facts, f256: &str, now: i64) -> (usize, usize) {
    let conds = c::conditions(facts, now);
    let first = st.get("open").is_none();
    let open = strs(st, "open");
    let news = c::to_alert(&conds, &open, first);
    let mut n = st.get("next_n").and_then(|x| x.as_u64()).unwrap_or(1);
    let mut queue = st.get("queue").and_then(|x| x.as_array()).cloned().unwrap_or_default();
    for cnd in &news {
        queue.push(json!({ "n": n, "level": cnd.level, "key": cnd.key, "words": cnd.words, "facts256": f256 }));
        n += 1;
    }
    st["queue"] = Value::Array(queue);
    st["next_n"] = json!(n);
    st["open"] = json!(c::next_open(&open, &conds, facts));
    (conds.len(), news.len())
}

/// Every hour between two full rounds: only the doors of the database.
async fn doors_pass(st: &mut Value) {
    match iron(st).await {
        Ok(soft) => {
            let facts = c::Facts { iron: Some(soft), ..Default::default() };
            let f256 = c::hex(&Sha256::digest(c::facts_text(&facts).as_bytes()));
            take_news(st, &facts, &f256, now_s());
        }
        Err(e) => eprintln!("[techwatch] database doors not read this pass: {e}"),
    }
}

async fn round(st: &mut Value) {
    // our own doors first: a slow page somewhere outside never delays the look at them; what was seen is written down at once
    let iron = iron(st).await;
    save_state(st);
    let h = http();
    let (profiles, draft, wimse) = match &h {
        Some(h) => (le_profiles(h).await, ietf_draft(h, c::MTC_DRAFT).await, ietf_draft(h, c::WIMSE_DRAFT).await),
        None => (Err("no web client".into()), Err("no web client".into()), Err("no web client".into())),
    };
    let caa = caa().await;
    let facts = c::Facts {
        iron: iron.as_ref().ok().cloned(),
        profiles: profiles.as_ref().ok().cloned(),
        caa_dnssec: caa.as_ref().map(|a| a.ad).unwrap_or(false),
        caa: caa.as_ref().ok().map(|a| a.records.clone()),
        draft: draft.as_ref().ok().cloned(),
        wimse: wimse.as_ref().ok().cloned(),
        chains: chains().await,
    };
    for (what, r) in [("directory", profiles.err()), ("CAA", caa.err()), ("MTC draft", draft.err()), ("WIMSE draft", wimse.err()), ("database doors", iron.err())] {
        if let Some(e) = r {
            eprintln!("[techwatch] {what} not read this round: {e}");
        }
    }
    let text = c::facts_text(&facts);
    let f256 = c::hex(&Sha256::digest(text.as_bytes()));
    let f512 = c::hex(&Sha512::digest(text.as_bytes()));
    let now = now_s();
    let (seen, news) = take_news(st, &facts, &f256, now);
    let mut n = st.get("next_n").and_then(|x| x.as_u64()).unwrap_or(1);
    let mut queue = st.get("queue").and_then(|x| x.as_array()).cloned().unwrap_or_default();
    // TW-11: one reminder for each third of the month, until every coming technology is applied. A late reminder replaces an older one still waiting.
    let slot = c::remind_slot(now);
    if st.get("remind_slot").and_then(|x| x.as_str()) != Some(slot.as_str()) {
        queue.retain(|q| !q.get("key").and_then(|k| k.as_str()).unwrap_or("").starts_with("remind:"));
        if let Some(r) = c::reminder(&facts, now) {
            queue.push(json!({ "n": n, "level": r.level, "key": r.key, "words": r.words, "facts256": f256 }));
            n += 1;
        }
        st["remind_slot"] = json!(slot);
    }
    st["queue"] = Value::Array(queue);
    st["next_n"] = json!(n);
    st["facts_text"] = json!(text);
    st["facts256"] = json!(f256);
    st["facts512"] = json!(f512);
    st["last_round"] = json!(now);
    eprintln!("[techwatch] round done: {} condition(s), {} new, facts {}", seen, news, &f256[..16]);
}

/// The loop: a full round 3 minutes after EVERY start and then every 6 hours; the doors of the database and the queued notices every hour.
/// (Until 1 Jan 2027 a restart kept the clock of the old round, so a new engine could wait up to six hours before its first look.)
pub async fn watch_loop() {
    if crate::env_var("TECHWATCH").eq_ignore_ascii_case("off") {
        eprintln!("[techwatch] the technology watch is OFF (TECHWATCH=off)");
        return;
    }
    tokio::time::sleep(Duration::from_secs(180)).await;
    // the state lives in memory for the life of the loop and is saved after every pass, so a state file that cannot be written
    // never makes the same news look new again (no repeated mail); it is read from disk only once, at start
    let mut st = load_state();
    let mut fresh = true;
    loop {
        let last = st.get("last_round").and_then(|x| x.as_i64()).unwrap_or(0);
        if fresh || now_s() - last >= ROUND {
            fresh = false;
            round(&mut st).await;
        } else {
            doors_pass(&mut st).await;
        }
        send_queue(&mut st).await;
        if !save_state(&st) {
            eprintln!("[techwatch] the state file could not be written");
        }
        tokio::time::sleep(Duration::from_secs(3600)).await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn no_outside_dns_company_and_no_secret_in_the_code() {
        let src = include_str!("techwatch_glue.rs");
        let body = &src[..src.find("#[cfg(test)]").unwrap()];
        assert!(body.contains("/etc/resolv.conf"));
        assert!(!body.contains("8.8.8.8") && !body.contains("1.1.1.1") && !body.contains("dns-query"));
        assert!(!body.contains("SUPABASE_SERVICE") && !body.contains("eprintln!(\"{sig}") && !body.contains("Bearer"));
    }
}
