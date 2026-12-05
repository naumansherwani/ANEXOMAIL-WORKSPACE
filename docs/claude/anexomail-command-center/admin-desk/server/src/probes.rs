// ANEXOMAIL ADMIN DESK probes.rs (R4-1b step 2, 22 Nov 2026): the Desk Bridge heartbeat. HIS RULE (22 Nov 03:52 + 03:57): 100% HONEST TELEMETRY.
// Four real probes every 4 seconds (database, signer, HTTP/3 edge, TLS handshake) and two every 60 seconds (ledger chain, ClamAV). The database (AD3 fadm_service_state)
// shows a service UNKNOWN once its last probe is older than 3 intervals (12 s for the 4 s probes): never a cached green.
// A service with no probe in this file (dns, storage_box) stays UNKNOWN on purpose until its own probe exists. ClamAV, mail_in and mail_out are probed on the loopback ports his own ss paste proved (3310, 25, 587) (audit fix 29 Nov 2026 22:2x).
// Talks to PostgreSQL ONLY as desk_app, only through desk.fadm_probe_record (AD3). Tech: Rust, Tokio, QUIC self-handshake (h3::selfcheck), Ed25519 sign+verify round trip.
use crate::{door, h3, signed};
use std::time::{Duration, Instant};

pub const FAST: Duration = Duration::from_secs(4);
pub const SLOW: Duration = Duration::from_secs(60);

/// One call of the database door. Service names are constants below, never user input; detail goes through `lit`.
pub fn probe_sql(service: &str, ok: bool, ms: Option<u128>, detail: &str) -> String {
    let ms = ms.map(|m| m.min(600_000).to_string()).unwrap_or_else(|| "NULL".into());
    let d = serde_json::json!({ "note": detail.chars().take(200).collect::<String>() }).to_string();
    format!("select desk.fadm_probe_record({}, {}, {}, {}::jsonb)::text", door::lit(service), ok, ms, door::lit(&d))
}

/// FLAP GUARD (his 24 Nov 05:14 PKT: "bug bar bar aata hai phir chala jata hai"): the state comes from the LAST probe only, and the database probe sits near its limit (about 270 ms against 300 ms), so ONE slow
/// sample turned the whole Systems page red for 4 seconds. The latency a probe REPORTS is now the median of its last three passes (a single spike cannot cross the limit; real slowness still shows after two of
/// three). A FAILED probe is never smoothed (an outage stays an outage), and the raw time of this sample goes into the detail note.
pub fn smooth(buf: &mut Vec<u128>, sample: u128) -> u128 { buf.push(sample); if buf.len() > 3 { buf.remove(0); } let mut s = buf.clone(); s.sort_unstable(); s[s.len() / 2] }
static RECENT: std::sync::OnceLock<std::sync::Mutex<std::collections::HashMap<String, Vec<u128>>>> = std::sync::OnceLock::new();
fn smoothed(service: &str, sample: u128) -> u128 {
    let m = RECENT.get_or_init(Default::default);
    match m.lock() { Ok(mut g) => smooth(g.entry(service.to_string()).or_default(), sample), Err(_) => sample }
}

async fn record(service: &str, ok: bool, ms: Option<u128>, detail: &str) {
    let (ms, detail) = match (ok, ms) { (true, Some(raw)) => { let sm = smoothed(service, raw); (Some(sm), format!("{detail} (this pass {raw} ms, reported = median of the last 3)")) } _ => (ms, detail.to_string()) };
    let detail = detail.as_str();
    let Ok(c) = door::connect().await else { return };   // no database = nothing can be recorded; the state turns UNKNOWN by itself
    if let Err(e) = door::rows(&c, &probe_sql(service, ok, ms, detail)).await { eprintln!("desk probe {service}: record failed: {e}"); }
}

async fn probe_db() {
    let t = Instant::now();
    let ok = match door::connect().await { Ok(c) => door::rows(&c, "select 1").await.is_ok(), Err(_) => false };
    record("db", ok, Some(t.elapsed().as_millis()), if ok { "select 1" } else { "database not answering" }).await;
}
async fn probe_signer() {
    let t = Instant::now();
    let ok = signed::selftest();
    record("signer", ok, Some(t.elapsed().as_millis()), if ok { "sign + verify round trip" } else { "signing key missing or broken" }).await;
}
// The edge and the handshake are measured by one real QUIC connection to our own UDP listener (TLS 1.3, AES-256-GCM, X25519MLKEM768 only: the client offers nothing else).
async fn probe_edge() {
    let (Ok(addr), Ok(certf)) = (std::env::var("DESK_H3_ADDR"), std::env::var("DESK_H3_CERT")) else { return };   // HTTP/3 off = no probe = UNKNOWN
    let Ok(sa) = addr.parse::<std::net::SocketAddr>() else { return };
    let target = std::net::SocketAddr::new(std::net::IpAddr::from([127, 0, 0, 1]), sa.port());
    let Ok(cert) = std::fs::read(&certf) else { return };
    let t = Instant::now();
    let r = tokio::time::timeout(Duration::from_secs(3), h3::selfcheck(target, crate::hostcfg::host(), &cert)).await;
    let ms = t.elapsed().as_millis();
    let (ok, note) = match r { Ok(Ok(_)) => (true, "h3 handshake ok".to_string()), Ok(Err(e)) => (false, e), Err(_) => (false, "timeout 3 s".to_string()) };
    record("h3_edge", ok, Some(ms), &note).await;
    record("tls", ok, Some(ms), if ok { "TLS 1.3 AES-256-GCM X25519MLKEM768" } else { "handshake failed" }).await;
}
async fn probe_ledger() {
    let t = Instant::now();
    let (ok, note) = match door::connect().await {
        Ok(c) => match door::rows(&c, "select desk.fadm_ledger_verify_fast()::text").await { Ok(v) => (v.first().and_then(|r| r.get(0)) == Some("true"), "chain verify (incremental, full walk daily)".to_string()), Err(e) => (false, e.to_string()) },
        Err(e) => (false, e),
    };
    record("ledger", ok, Some(t.elapsed().as_millis()), if ok { "SHA-256 chain verifies" } else { &note }).await;
}
/// clamd answers PONG to PING. His own `ss -tlnp` paste (29 Nov 2026 21:2x PKT) proved clamd listens on TCP 127.0.0.1:3310, so with no DESK_CLAMD_SOCK the probe asks that loopback port (audit fix 29 Nov 22:2x: Systems showed no reading for virus scanning although clamd was running). A socket path in DESK_CLAMD_SOCK still wins.
pub fn is_pong(b: &[u8]) -> bool { b.starts_with(b"PONG") }
async fn clamd_ping<S: tokio::io::AsyncRead + tokio::io::AsyncWrite + Unpin>(mut s: S) -> Result<bool, String> {
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    s.write_all(b"zPING\0").await.map_err(|e| e.to_string())?;
    let mut b = [0u8; 16]; let n = s.read(&mut b).await.map_err(|e| e.to_string())?; Ok(is_pong(&b[..n]))
}
async fn probe_clamav() {
    let t = Instant::now();
    let r = tokio::time::timeout(Duration::from_secs(3), async {
        match std::env::var("DESK_CLAMD_SOCK") {
            Ok(sock) => clamd_ping(tokio::net::UnixStream::connect(&sock).await.map_err(|e| e.to_string())?).await,
            Err(_) => clamd_ping(tokio::net::TcpStream::connect("127.0.0.1:3310").await.map_err(|e| e.to_string())?).await,
        }
    }).await;
    let (ok, note) = match r { Ok(Ok(true)) => (true, "PONG".to_string()), Ok(Ok(false)) => (false, "unexpected answer".to_string()), Ok(Err(e)) => (false, e), Err(_) => (false, "timeout 3 s".to_string()) };
    record("clamav", ok, Some(t.elapsed().as_millis()), &note).await;
}

/// A real mail server greets with "220 " the moment the connection opens (RFC 5321 section 4.2). Mail in = the receiving port (25) and mail out = the submission port (587), both proven by his `ss -tlnp` paste (Postfix master). The probe only reads the greeting and says QUIT; it sends no mail and touches no data (audit fix 29 Nov 22:2x: Systems showed no reading for mail).
pub fn is_smtp_greeting(b: &[u8]) -> bool { b.starts_with(b"220 ") || b.starts_with(b"220-") }
async fn smtp_greeting(addr: &str) -> Result<bool, String> {
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    let mut s = tokio::net::TcpStream::connect(addr).await.map_err(|e| e.to_string())?;
    let mut b = [0u8; 64]; let n = s.read(&mut b).await.map_err(|e| e.to_string())?; let _ = s.write_all(b"QUIT\r\n").await; Ok(is_smtp_greeting(&b[..n]))
}
async fn probe_mail(service: &'static str, addr: &'static str) {
    let t = Instant::now();
    let r = tokio::time::timeout(Duration::from_secs(5), smtp_greeting(addr)).await;
    let (ok, note) = match r { Ok(Ok(true)) => (true, format!("greeting 220 on {addr}")), Ok(Ok(false)) => (false, "no 220 greeting".to_string()), Ok(Err(e)) => (false, e), Err(_) => (false, "timeout 5 s".to_string()) };
    record(service, ok, Some(t.elapsed().as_millis()), &note).await;
}
async fn probe_mail_in() { probe_mail("mail_in", "127.0.0.1:25").await }
async fn probe_mail_out() { probe_mail("mail_out", "127.0.0.1:587").await }

/// Started once from main. Each probe runs in its own task so one slow probe never delays another.
pub fn spawn_all() {
    macro_rules! every { ($d:expr, $f:ident) => { tokio::spawn(async move { let mut i = tokio::time::interval($d); i.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip); loop { i.tick().await; $f().await; } }); }; }
    every!(FAST, probe_db); every!(FAST, probe_signer); every!(FAST, probe_edge); every!(SLOW, probe_ledger); every!(SLOW, probe_clamav); every!(SLOW, probe_mail_in); every!(SLOW, probe_mail_out);
    eprintln!("desk: Bridge probes running (db, signer, h3_edge, tls every 4 s; ledger, clamav, mail_in, mail_out every 60 s)");
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn probe_sql_shape_and_quoting() {
        let q = probe_sql("db", true, Some(3), "it's fine");
        assert_eq!(q, "select desk.fadm_probe_record('db', true, 3, '{\"note\":\"it''s fine\"}'::jsonb)::text");
        assert!(probe_sql("db", false, None, "x").contains(", false, NULL, "));
    }
    #[test] fn one_slow_pass_cannot_cross_the_limit_but_sustained_slowness_does() {
        let mut b = Vec::new();
        assert_eq!(smooth(&mut b, 270), 270); assert_eq!(smooth(&mut b, 275), 275); assert_eq!(smooth(&mut b, 268), 270);
        assert_eq!(smooth(&mut b, 900), 275, "a single spike of 900 ms stays under the 300 ms limit");
        assert_eq!(smooth(&mut b, 910), 900, "two slow passes out of three are real slowness");
        assert_eq!(smooth(&mut b, 5), 900); assert_eq!(smooth(&mut b, 5), 5);
    }
    #[test] fn latency_is_capped_to_the_column_limit() { assert!(probe_sql("db", true, Some(9_999_999), "").contains(", true, 600000, ")); }
    #[test] fn detail_is_cut_to_200_chars() { let q = probe_sql("db", true, Some(1), &"a".repeat(500)); assert!(q.len() < 330); }
    #[test] fn smtp_greeting_and_pong_words_are_exact() {
        assert!(is_smtp_greeting(b"220 mail.example ESMTP Postfix")); assert!(is_smtp_greeting(b"220-first line")); assert!(!is_smtp_greeting(b"421 busy")); assert!(!is_smtp_greeting(b"SSH-2.0-OpenSSH"));
        assert!(is_pong(b"PONG\0")); assert!(!is_pong(b"ERROR")); assert!(!is_pong(b""));
    }
    #[tokio::test] async fn a_local_fake_mail_server_is_read_and_a_dead_port_fails() {
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let a = l.local_addr().unwrap().to_string();
        tokio::spawn(async move { use tokio::io::AsyncWriteExt; let (mut c, _) = l.accept().await.unwrap(); let _ = c.write_all(b"220 test ESMTP\r\n").await; });
        assert_eq!(smtp_greeting(&a).await, Ok(true));
        let l2 = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let dead = l2.local_addr().unwrap().to_string(); drop(l2);
        assert!(smtp_greeting(&dead).await.is_err());
    }
    #[tokio::test] async fn a_local_fake_clamd_answers_pong() {
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let a = l.local_addr().unwrap();
        tokio::spawn(async move { use tokio::io::{AsyncReadExt, AsyncWriteExt}; let (mut c, _) = l.accept().await.unwrap(); let mut b = [0u8; 8]; let _ = c.read(&mut b).await; let _ = c.write_all(b"PONG\0").await; });
        assert_eq!(clamd_ping(tokio::net::TcpStream::connect(a).await.unwrap()).await, Ok(true));
    }
    #[test] fn probe_intervals_match_his_12_second_rule() { assert_eq!(FAST.as_secs() * 3, 12); }
}
