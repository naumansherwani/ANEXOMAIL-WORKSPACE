//! B11-M (30 Nov 2026): THE DESK INBOUND MAIL DOOR. An LMTP server (RFC 2033) on a UNIX SOCKET, never a TCP port. Postfix (the port-25 front, his decision) hands over one message per call;
//! the Desk answers 250 ONLY AFTER the database committed (desk.mail_ingest, AD43: route + case + guard verdict + inbound row + ledger line, one transaction) and any doubt is 451 (Postfix retries).
//! Rule 52 HYBRID: S = SO_PEERCRED (only the Postfix uid may connect) + an Ed25519-signed receipt per message (the Desk's own signer); M = the border MTA's Authentication-Results (RFC 8601) AND our own
//! DKIM verification (mail-auth); a clash = reason auth_disagree and at least caution; L = closed words, ids and counts only (never an address, subject or body in a log or the ledger).
use std::sync::Arc;
use sha2::{Digest, Sha256};
use tokio::io::{AsyncBufReadExt, AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt, BufReader};
#[cfg(test)] use tokio::io::AsyncWriteExt as _;
use crate::{door::{lit, rows}, mailguard, sign};

pub const MAX_MSG: usize = 26_214_400;   // 25 MiB, the same bound as AD43 and clamd's default StreamMaxLength
const MAX_RCPT: usize = 50;
const LINE_MAX: usize = 4096;

// ---------- 1) the pure pieces ----------
#[derive(Debug, Clone, PartialEq)]
pub enum Cmd { Lhlo, Helo, Mail, Rcpt(String), Data, Rset, Noop, Quit, Vrfy, Unknown }
/// One command line -> a closed command. A recipient is reduced to its local part (lowercase, [a-z0-9._-], 1..60) or the whole command is Unknown.
pub fn parse_cmd(line: &str) -> Cmd {
    let l = line.trim_end_matches(['\r', '\n']); let up = l.to_ascii_uppercase();
    let w = up.split_whitespace().next().unwrap_or("");
    match w {
        "LHLO" => Cmd::Lhlo, "EHLO" | "HELO" => Cmd::Helo, "DATA" => Cmd::Data, "RSET" => Cmd::Rset, "NOOP" => Cmd::Noop, "QUIT" => Cmd::Quit, "VRFY" => Cmd::Vrfy,
        "MAIL" => if up.starts_with("MAIL FROM:") { Cmd::Mail } else { Cmd::Unknown },
        "RCPT" => {
            if !up.starts_with("RCPT TO:") { return Cmd::Unknown; }
            let rest = l[8..].trim(); let a = rest.strip_prefix('<').and_then(|r| r.split_once('>')).map(|(a, _)| a).unwrap_or("");
            let local = a.rsplit_once('@').map(|(l, _)| l).unwrap_or("").to_ascii_lowercase();
            if local_ok(&local) { Cmd::Rcpt(local) } else { Cmd::Unknown }
        }
        _ => Cmd::Unknown,
    }
}
pub fn local_ok(l: &str) -> bool { !l.is_empty() && l.len() <= 60 && l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b"._-".contains(&b)) }

/// Reads DATA until the lone dot (RFC 5321 4.5.2: a leading dot is removed from every line). Returns (bytes, too_big). Past MAX_MSG the rest is read and dropped (the reply is 552).
pub async fn read_data<R: AsyncBufReadExt + Unpin>(r: &mut R) -> std::io::Result<(Vec<u8>, bool)> { read_data_lim(r, MAX_MSG).await }
pub async fn read_data_lim<R: AsyncBufReadExt + Unpin>(r: &mut R, max: usize) -> std::io::Result<(Vec<u8>, bool)> {
    let mut out = Vec::new(); let mut big = false; let mut line = Vec::new();
    loop {
        line.clear();
        let n = r.take(LINE_MAX as u64 * 8).read_until(b'\n', &mut line).await?;
        if n == 0 { return Err(std::io::Error::new(std::io::ErrorKind::UnexpectedEof, "closed inside DATA")); }
        if line == b".\r\n" || line == b".\n" { break; }
        let body = if line.starts_with(b"..") { &line[1..] } else { &line[..] };
        if out.len() + body.len() > max { big = true; } else if !big { out.extend_from_slice(body); }
    }
    if big { out.clear(); }
    Ok((out, big))
}

pub fn thread_and_key(msg: &mail_parser::Message, raw: &[u8]) -> (String, String) {
    let own = msg.message_id().map(|s| s.trim().to_string()).filter(|s| !s.is_empty()).unwrap_or_else(|| format!("noid:{}", sign::sha256_hex(raw)));
    let first = |v: &mail_parser::HeaderValue| -> Option<String> { match v { mail_parser::HeaderValue::Text(t) => Some(t.to_string()), mail_parser::HeaderValue::TextList(l) => l.first().map(|s| s.to_string()), _ => None } };
    // the ROOT of the conversation (RFC 5322 3.6.4: References lists the thread from its first message), so a long reply chain stays ONE case and one loop counter
    let parent = first(msg.references()).or_else(|| first(msg.in_reply_to())).map(|s| s.trim().to_string()).filter(|s| !s.is_empty());
    (mailguard::msg_key(&own), sign::sha256_hex(parent.unwrap_or(own).as_bytes()))
}
fn unfold(raw: &[u8]) -> String { String::from_utf8_lossy(raw).replace("\r\n", "").replace('\n', "").trim().to_string() }
/// Every Authentication-Results value, top first (the border MTA writes its own on top; the guard reads only the one with OUR authserv-id).
pub fn auth_headers(msg: &mail_parser::Message) -> Vec<String> {
    msg.headers().iter().filter(|h| h.name.as_str().eq_ignore_ascii_case("authentication-results")).map(|h| unfold(&msg.raw_message()[h.offset_start as usize..h.offset_end as usize])).take(8).collect()
}
/// Hybrid word (Rule 52 M): the two DKIM checks disagree only when BOTH have a firm answer (pass or fail) and the answers differ.
pub fn disagree(border: &str, ours: &str) -> bool { matches!((border, ours), ("pass", "fail") | ("fail", "pass")) }
pub fn dkim_word(r: &[mail_auth::DkimOutput]) -> &'static str {
    use mail_auth::DkimResult as D;
    if r.is_empty() { return "none"; }
    if r.iter().any(|o| matches!(o.result(), D::Pass)) { "pass" } else if r.iter().any(|o| matches!(o.result(), D::Fail(_) | D::PermError(_))) { "fail" } else { "unknown" }
}

// ---------- 2) the scan (clamd INSTREAM over loopback) ----------
#[derive(Debug, PartialEq)] pub enum Scan { Clean, Infected }
pub async fn clamd_scan(addr: &str, raw: &[u8]) -> Result<Scan, String> {
    let work = async {
        let mut s = tokio::net::TcpStream::connect(addr).await.map_err(|e| format!("clamd connect: {e}"))?;
        s.write_all(b"zINSTREAM\0").await.map_err(|e| e.to_string())?;
        for ch in raw.chunks(64 * 1024) { s.write_all(&(ch.len() as u32).to_be_bytes()).await.map_err(|e| e.to_string())?; s.write_all(ch).await.map_err(|e| e.to_string())?; }
        s.write_all(&0u32.to_be_bytes()).await.map_err(|e| e.to_string())?;
        let mut buf = Vec::new(); s.take(4096).read_to_end(&mut buf).await.map_err(|e| e.to_string())?;
        let t = String::from_utf8_lossy(&buf).trim_matches('\0').trim().to_string();
        if t.ends_with("FOUND") { Ok(Scan::Infected) } else if t == "stream: OK" { Ok(Scan::Clean) } else { Err("clamd answer".to_string()) }
    };
    tokio::time::timeout(std::time::Duration::from_secs(60), work).await.map_err(|_| "clamd timeout".to_string())?
}

// ---------- 3) the store (the real one = AD43 doors; tests may use another) ----------
#[derive(Debug, Clone, PartialEq)]
pub struct Ingested { pub outcome: String, pub case_ref: Option<String>, pub verdict: Option<String> }
pub trait Store: Send + Sync {
    fn route_ok(&self, local: &str) -> impl std::future::Future<Output = Result<bool, String>> + Send;
    fn ingest(&self, local: &str, msg: &str, thread: &str, subject: &str, size: usize, scan: &str, facts: Option<&serde_json::Value>) -> impl std::future::Future<Output = Result<Ingested, String>> + Send;
    fn payload(&self, local: &str, msg: &str) -> impl std::future::Future<Output = Result<Option<String>, String>> + Send;
    fn receipt(&self, local: &str, msg: &str, sig: &str, kid: &str) -> impl std::future::Future<Output = Result<String, String>> + Send;
    fn sender_note(&self, local: &str, msg: &str, domain: &str) -> impl std::future::Future<Output = Result<String, String>> + Send;
}
/// The store asks for the living database connection at EVERY question. Before 30 Dec 2026 it kept the one connection of the start: when that broke, every mail got 451 until the
/// service was restarted (nine notices to security@ waited). `fixed` is only for the tests.
pub struct PgStore { pub fixed: Option<Arc<tokio_postgres::Client>> }
/// True when the refusal is about the connection (none, closed, shut down by the server or the pooler), so a fresh connection may answer; a refusal of the question itself is never asked twice.
pub fn is_conn_fault(code: Option<&str>) -> bool { match code { None => true, Some(c) => c.starts_with("08") || c.starts_with("57P") || c.starts_with("53") || c == "XX000" } }
impl PgStore {
    /// One question, asked again ONCE on a fresh connection. Safe to repeat: mail_ingest answers `duplicate` for a message it already holds.
    async fn ask(&self, q: &str) -> Result<Vec<tokio_postgres::SimpleQueryRow>, String> {
        let mut why = String::new();
        for _ in 0..2 {
            let c = match &self.fixed { Some(c) => c.clone(), None => match crate::door::connect().await { Ok(c) => c, Err(_) => { why = "no connection".into(); continue } } };
            match tokio::time::timeout(std::time::Duration::from_secs(20), rows(&c, q)).await {
                Ok(Ok(r)) => return Ok(r),
                Ok(Err(e)) => { let code = e.code().map(|x| x.code().to_string()); why = format!("db {}", code.as_deref().unwrap_or("connection lost")); if !is_conn_fault(code.as_deref()) { break; } }
                Err(_) => why = "db silent for 20 s".into(),
            }
            crate::door::forget(&c).await;
        }
        eprintln!("desk: LMTP door: the database did not answer ({why}); the mail waits in Postfix and comes again"); Err(why)
    }
}
const OUTCOMES: [&str; 8] = ["ingested", "duplicate", "quarantined", "suppressed", "no_such_address", "rate_limited", "bad_shape", "tempfail"];
impl Store for PgStore {
    // only the granted door (the Desk login has no table right); a system address passes here and mail_ingest (AD44) answers no_such_address for it, per recipient after DATA
    async fn route_ok(&self, local: &str) -> Result<bool, String> {
        let r = self.ask(&format!("select count(*) from desk.fadm_route_inbound({0})", lit(local))).await?;
        Ok(r.first().and_then(|x| x.get(0)).unwrap_or("0") != "0")
    }
    async fn ingest(&self, local: &str, msg: &str, thread: &str, subject: &str, size: usize, scan: &str, facts: Option<&serde_json::Value>) -> Result<Ingested, String> {
        let f = facts.map(|v| format!("{}::jsonb", lit(&v.to_string()))).unwrap_or_else(|| "null::jsonb".into());
        let q = format!("select outcome, case_ref, verdict from desk.mail_ingest({}, {}, {}, {}, {size}, {}, {f})", lit(local), lit(msg), lit(thread), lit(subject), lit(scan));
        let r = self.ask(&q).await?;
        let x = r.first().ok_or("no row")?; let o = x.get(0).unwrap_or("").to_string();
        if !OUTCOMES.contains(&o.as_str()) { return Err("bad_outcome".into()); }
        Ok(Ingested { outcome: o, case_ref: x.get(1).map(|s| s.to_string()), verdict: x.get(2).map(|s| s.to_string()) })
    }
    async fn payload(&self, local: &str, msg: &str) -> Result<Option<String>, String> {
        let r = self.ask(&format!("select desk.mail_receipt_payload({}, {})", lit(local), lit(msg))).await?;
        Ok(r.first().and_then(|x| x.get(0)).map(|s| s.to_string()))
    }
    async fn receipt(&self, local: &str, msg: &str, sig: &str, kid: &str) -> Result<String, String> {
        let r = self.ask(&format!("select desk.mail_receipt_store({}, {}, {}, {})", lit(local), lit(msg), lit(sig), lit(kid))).await?;
        Ok(r.first().and_then(|x| x.get(0)).unwrap_or("").to_string())
    }
    async fn sender_note(&self, local: &str, msg: &str, domain: &str) -> Result<String, String> {
        let r = self.ask(&format!("select desk.mail_sender_note({}, {}, {})", lit(local), lit(msg), lit(domain))).await?;
        Ok(r.first().and_then(|x| x.get(0)).unwrap_or("").to_string())
    }
}

// ---------- 4) one message ----------
pub struct Cfg { pub authserv: String, pub known: Vec<String>, pub clamd: String, pub sign: Arc<dyn Fn(&[u8]) -> (String, String) + Send + Sync>, pub dkim: Option<Arc<mail_auth::MessageAuthenticator>>, pub allowed_uid: Option<u32>, pub sock_gid: Option<u32> }

/// What one message becomes: Err = temporary (451 to every recipient), Ok = the per-recipient results in RCPT order.
pub async fn handle_message<S: Store>(st: &S, cfg: &Cfg, rcpts: &[String], raw: &[u8]) -> Result<Vec<(String, Ingested)>, String> {
    let scan = clamd_scan(&cfg.clamd, raw).await?;
    let parsed = mail_parser::MessageParser::default().parse(raw);
    let (key, thread, subject, facts, sender_domain) = match &parsed {
        Some(m) => {
            let (key, thread) = thread_and_key(m, raw);
            let subject = m.subject().unwrap_or("(no subject)").to_string();
            let from_domain = m.from().and_then(|a| a.first()).and_then(|a| a.address()).and_then(|a| a.rsplit_once('@')).map(|(_, d)| d.to_ascii_lowercase()).unwrap_or_default();
            let html = m.body_html(0).map(|c| c.to_string()).unwrap_or_default();
            let auth = mailguard::parse_auth_results(&auth_headers(m), &cfg.authserv);
            let mut facts = mailguard::facts_for(&auth, &from_domain, &html, &cfg.known);
            let mut dis = false;
            if auth.trusted && matches!(auth.dkim, "pass" | "fail") {
                if let (Some(d), Some(am)) = (&cfg.dkim, mail_auth::AuthenticatedMessage::parse(raw)) { dis = disagree(auth.dkim, dkim_word(&d.verify_dkim(&am).await)); }
            }
            facts["auth_disagree"] = serde_json::Value::Bool(dis);
            (key, thread, subject, facts, from_domain)
        }
        None => {   // unreadable mail is still kept (no mail is lost): a case with the fallback key and no claims
            let k = mailguard::msg_key(&format!("noid:{}", sign::sha256_hex(raw)));
            let facts = mailguard::facts_for(&mailguard::parse_auth_results(&[], ""), "", "", &cfg.known);
            (k.clone(), k, "(unreadable message)".to_string(), facts, String::new())
        }
    };
    let mut out = Vec::new();
    for r in rcpts {
        let i = st.ingest(r, &key, &thread, &subject, raw.len(), if scan == Scan::Infected { "infected" } else { "clean" }, if scan == Scan::Infected { None } else { Some(&facts) }).await?;
        if matches!(i.outcome.as_str(), "ingested" | "quarantined" | "duplicate") {
            // the signed receipt (Rule 52 S): the text is built by the database from the stored rows, signed here, stored back; a failure here never undoes the commit (the audit counts a missing receipt)
            if let Ok(Some(p)) = st.payload(r, &key).await { let (sig, kid) = (cfg.sign)(p.as_bytes()); let _ = st.receipt(r, &key, &sig, &kid).await; }
        }
        if i.outcome == "ingested" && !sender_domain.is_empty() { let _ = st.sender_note(r, &key, &sender_domain).await; }   // the sender history (AD44); a failure never undoes the commit, the audit shows it
        out.push((r.clone(), i));
    }
    Ok(out)
}
pub fn reply_for(i: &Ingested) -> &'static str {
    match i.outcome.as_str() {
        "ingested" | "duplicate" | "quarantined" | "suppressed" => "250 2.0.0 Ok: delivered",   // suppressed = a mail loop dropped by the database (AD44): nothing to retry   // a quarantined message is accepted and dropped silently (no backscatter to a forged sender)
        "no_such_address" => "550 5.1.1 No such address",
        _ => "451 4.3.0 Try again later",   // rate_limited, bad_shape, tempfail: any doubt is a retry
    }
}

// ---------- 5) the session ----------
pub async fn serve_conn<S: Store, R: AsyncRead + Unpin, W: AsyncWrite + Unpin>(st: &S, cfg: &Cfg, rd: R, mut wr: W) -> std::io::Result<()> {
    let mut r = BufReader::new(rd); let idle = std::time::Duration::from_secs(120);
    wr.write_all(b"220 anexomail-desk LMTP ready\r\n").await?;
    let (mut lhlo, mut mail, mut rcpts): (bool, bool, Vec<String>) = (false, false, Vec::new());
    let mut line = String::new();
    loop {
        line.clear();
        let n = tokio::time::timeout(idle, (&mut r).take(LINE_MAX as u64).read_line(&mut line)).await.map_err(|_| std::io::Error::new(std::io::ErrorKind::TimedOut, "idle"))??;
        if n == 0 { return Ok(()); }
        match parse_cmd(&line) {
            Cmd::Lhlo => { lhlo = true; mail = false; rcpts.clear(); wr.write_all(b"250-anexomail-desk\r\n250-PIPELINING\r\n250-ENHANCEDSTATUSCODES\r\n250-8BITMIME\r\n250 SIZE 26214400\r\n").await?; }
            Cmd::Helo => wr.write_all(b"500 5.5.1 LHLO required (this is LMTP)\r\n").await?,
            Cmd::Mail => if !lhlo { wr.write_all(b"503 5.5.1 LHLO first\r\n").await? } else { mail = true; rcpts.clear(); wr.write_all(b"250 2.1.0 Ok\r\n").await? },
            Cmd::Rcpt(l) => {
                if !mail { wr.write_all(b"503 5.5.1 MAIL first\r\n").await?; }
                else if rcpts.len() >= MAX_RCPT { wr.write_all(b"452 4.5.3 Too many recipients\r\n").await?; }
                else { match st.route_ok(&l).await { Ok(true) => { rcpts.push(l); wr.write_all(b"250 2.1.5 Ok\r\n").await?; } Ok(false) => wr.write_all(b"550 5.1.1 No such address\r\n").await?, Err(_) => wr.write_all(b"451 4.3.0 Try again later\r\n").await? } }
            }
            Cmd::Data => {
                if rcpts.is_empty() { wr.write_all(b"554 5.5.1 No valid recipients\r\n").await?; continue; }
                wr.write_all(b"354 End data with <CR><LF>.<CR><LF>\r\n").await?;
                let (raw, big) = tokio::time::timeout(std::time::Duration::from_secs(300), read_data(&mut r)).await.map_err(|_| std::io::Error::new(std::io::ErrorKind::TimedOut, "data"))??;
                let rc = std::mem::take(&mut rcpts); mail = false;
                if big { for _ in &rc { wr.write_all(b"552 5.3.4 Message too big\r\n").await?; } continue; }
                match handle_message(st, cfg, &rc, &raw).await {
                    Ok(res) => for (_, i) in &res { wr.write_all(format!("{}\r\n", reply_for(i)).as_bytes()).await?; },
                    Err(_) => for _ in &rc { wr.write_all(b"451 4.3.0 Try again later\r\n").await?; },
                }
            }
            Cmd::Rset => { mail = false; rcpts.clear(); wr.write_all(b"250 2.0.0 Ok\r\n").await? }
            Cmd::Noop => wr.write_all(b"250 2.0.0 Ok\r\n").await?,
            Cmd::Vrfy => wr.write_all(b"252 2.5.2 Cannot verify\r\n").await?,
            Cmd::Quit => { wr.write_all(b"221 2.0.0 Bye\r\n").await?; return Ok(()); }
            Cmd::Unknown => wr.write_all(b"500 5.5.2 Command not recognized\r\n").await?,
        }
    }
}

/// The Unix socket door. Only the allowed uid (Postfix) may talk; anyone else is dropped before a byte is read (SO_PEERCRED). Off unless DESK_LMTP_SOCK is set.
pub async fn serve_unix(path: &str, cfg: Arc<Cfg>, st: Arc<PgStore>) -> Result<(), String> {
    let _ = std::fs::remove_file(path);
    let l = tokio::net::UnixListener::bind(path).map_err(|e| format!("lmtp bind {path}: {e}"))?;
    { use std::os::unix::fs::PermissionsExt; std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o660)).map_err(|e| e.to_string())?; }
    if let Some(g) = cfg.sock_gid { std::os::unix::fs::chown(path, None, Some(g)).map_err(|e| format!("lmtp chgrp {path}: {e}"))?; }
    // his first real run (30 Nov): the directory kept the service's own group (mode 0750) so Postfix got Permission denied; the directory gets the same group, the service is a member of it (SupplementaryGroups), so no root is needed
    if let (Some(g), Some(dir)) = (cfg.sock_gid, std::path::Path::new(path).parent()) { std::os::unix::fs::chown(dir, None, Some(g)).map_err(|e| format!("lmtp chgrp dir {}: {e}", dir.display()))?; }   // the group of the Postfix user may write, nobody else (and the uid check still runs)
    let gate = Arc::new(tokio::sync::Semaphore::new(16));
    eprintln!("desk: LMTP door listening on {path} (unix socket, peer uid {:?})", cfg.allowed_uid);
    loop {
        let (s, _) = l.accept().await.map_err(|e| e.to_string())?;
        let ok = match (s.peer_cred(), cfg.allowed_uid) { (Ok(c), Some(u)) => c.uid() == u, _ => false };
        if !ok { eprintln!("desk: LMTP connection refused (peer uid not allowed)"); continue; }
        let Ok(p) = gate.clone().try_acquire_owned() else { continue };
        let (cfg, st) = (cfg.clone(), st.clone());
        tokio::spawn(async move { let (r, w) = s.into_split(); let _ = serve_conn(&*st, &cfg, r, w).await; drop(p); });
    }
}

/// Started by main only when DESK_LMTP_SOCK is set. DESK_LMTP_UID (the Postfix uid, numeric) is REQUIRED: without it nobody may connect. Needs the Desk signing key (Rule 52 receipts) and the database door.
pub async fn start_from_env() {
    let Ok(path) = std::env::var("DESK_LMTP_SOCK") else { eprintln!("desk: LMTP door is OFF (DESK_LMTP_SOCK not set)"); return };
    let Some(uid) = std::env::var("DESK_LMTP_UID").ok().and_then(|v| v.trim().parse::<u32>().ok()) else { eprintln!("desk: LMTP door NOT started (DESK_LMTP_UID missing: nobody may connect)"); return };
    let Some(sg) = crate::signed::signer() else { eprintln!("desk: LMTP door NOT started (no Desk signing key for receipts)"); return };
    let (pubhex, kid) = (sg.public_hex(), sg.kid()); let _ = pubhex;
    let seedless: Arc<dyn Fn(&[u8]) -> (String, String) + Send + Sync> = Arc::new(move |m: &[u8]| match crate::signed::signer() { Some(s) => (s.sign_raw(m), kid.clone()), None => (String::new(), String::new()) });
    let known = std::env::var("DESK_KNOWN_DOMAINS").unwrap_or_default().split(',').map(|d| d.trim().to_ascii_lowercase()).filter(|d| !d.is_empty()).collect();
    let dkim = mail_auth::MessageAuthenticator::new_system_conf().ok().map(Arc::new);
    if dkim.is_none() { eprintln!("desk: LMTP door: own DKIM check unavailable (system resolver config), border word only"); }
    let cfg = Arc::new(Cfg { authserv: std::env::var("DESK_AUTHSERV").unwrap_or_default(), known, clamd: std::env::var("DESK_CLAMD").unwrap_or_else(|_| "127.0.0.1:3310".into()), sign: seedless, dkim, allowed_uid: Some(uid), sock_gid: std::env::var("DESK_LMTP_GID").ok().and_then(|v| v.trim().parse().ok()) });
    tokio::spawn(async move {
        loop {
            if let Err(e) = serve_unix(&path, cfg.clone(), Arc::new(PgStore { fixed: None })).await { eprintln!("desk: LMTP door stopped: {e}"); }
            tokio::time::sleep(std::time::Duration::from_secs(5)).await;
        }
    });
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::Mutex;
    #[test] fn only_a_connection_fault_is_asked_again() {
        for c in [None, Some("08006"), Some("57P01"), Some("53300"), Some("XX000")] { assert!(is_conn_fault(c), "{c:?}"); }
        for c in ["42501", "42883", "23505", "22P02", "P0001"] { assert!(!is_conn_fault(Some(c)), "{c}"); }
    }
    /// Real database (TEST_DESK_DB = a scratch postgres url with ssl off): the connection is killed by the server and the next question still gets its answer.
    #[tokio::test] async fn a_killed_connection_heals_by_itself() {
        let Ok(url) = std::env::var("TEST_DESK_DB") else { return };
        unsafe { std::env::set_var("DESK_APP_URL", &url) };   // only this test reads it
        let st = PgStore { fixed: None };
        let pid = st.ask("select pg_backend_pid()").await.unwrap()[0].get(0).unwrap().to_string();
        for round in 0..3 {
            let (k, conn) = tokio_postgres::connect(&url, tokio_postgres::NoTls).await.unwrap(); tokio::spawn(conn);
            k.simple_query("select pg_terminate_backend(pid) from pg_stat_activity where usename = current_user and pid <> pg_backend_pid()").await.unwrap();
            let now = st.ask("select pg_backend_pid()").await.expect("the door must heal"); assert_ne!(now[0].get(0).unwrap(), pid, "round {round}");
        }
        assert_eq!(st.ask("select no_such_column").await.unwrap_err(), "db 42703");
        // attack: the database is gone (nobody listens), then a listener that takes the line and never speaks; both end with a refusal, and the door heals when the database is back
        let drop_shared = || async { if let Ok(c) = crate::door::connect().await { crate::door::forget(&c).await } };
        drop_shared().await;
        unsafe { std::env::set_var("DESK_APP_URL", "postgres://x:y@127.0.0.1:1/x?sslmode=disable") };
        assert_eq!(st.ask("select 1").await.unwrap_err(), "no connection");
        let mute = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let port = mute.local_addr().unwrap().port();
        let held = tokio::spawn(async move { let mut v = vec![]; while let Ok(s) = mute.accept().await { v.push(s) } });
        unsafe { std::env::set_var("DESK_APP_URL", format!("postgres://x:y@127.0.0.1:{port}/x?sslmode=disable")) };
        let t = std::time::Instant::now();
        assert_eq!(st.ask("select 1").await.unwrap_err(), "no connection"); assert!(t.elapsed().as_secs() < 35); held.abort();
        unsafe { std::env::set_var("DESK_APP_URL", &url) };
        assert_eq!(st.ask("select 7").await.unwrap()[0].get(0), Some("7"));
    }
    #[test] fn commands_are_closed() {
        assert_eq!(parse_cmd("LHLO x\r\n"), Cmd::Lhlo); assert_eq!(parse_cmd("ehlo x"), Cmd::Helo);
        assert_eq!(parse_cmd("RCPT TO:<Support@anexomail.com>\r\n"), Cmd::Rcpt("support".into()));
        assert_eq!(parse_cmd("RCPT TO:<a b@x>"), Cmd::Unknown); assert_eq!(parse_cmd("RCPT TO:<@x>"), Cmd::Unknown); assert_eq!(parse_cmd("RCPT TO:support"), Cmd::Unknown);
        assert_eq!(parse_cmd("RCPT TO:<a;b@x>"), Cmd::Unknown); assert_eq!(parse_cmd("MAIL FROM:<>"), Cmd::Mail); assert_eq!(parse_cmd("MAIL x"), Cmd::Unknown); assert_eq!(parse_cmd("WHAT"), Cmd::Unknown);
    }
    #[tokio::test] async fn data_unstuffs_and_caps() {
        let mut r = BufReader::new(&b"a\r\n..b\r\n.\r\nREST"[..]); let (d, big) = read_data(&mut r).await.unwrap(); assert_eq!(d, b"a\r\n.b\r\n"); assert!(!big);
        let mut r = BufReader::new(&b"a\r\n"[..]); assert!(read_data(&mut r).await.is_err());
    }
    #[test] fn hybrid_word() { assert!(disagree("pass", "fail") && disagree("fail", "pass")); assert!(!disagree("pass", "pass") && !disagree("pass", "unknown") && !disagree("none", "pass") && !disagree("unknown", "fail")); }
    #[test] fn key_thread_and_headers() {
        let raw = b"Authentication-Results: mx.anexomail.com;\r\n dkim=pass; spf=pass\r\nAuthentication-Results: evil.example; dkim=pass\r\nMessage-ID: <a@x>\r\nIn-Reply-To: <p@x>\r\nFrom: A <a@x.com>\r\nSubject: hi\r\n\r\nbody\r\n";
        let m = mail_parser::MessageParser::default().parse(&raw[..]).unwrap();
        let (k, t) = thread_and_key(&m, raw); assert_eq!(k, mailguard::msg_key("a@x")); assert_eq!(t, sign::sha256_hex(b"p@x")); let raw3 = b"Message-ID: <c@x>\r\nReferences: <root@x> <b@x>\r\nIn-Reply-To: <b@x>\r\nFrom: a@x\r\n\r\nx\r\n"; let m3 = mail_parser::MessageParser::default().parse(&raw3[..]).unwrap(); assert_eq!(thread_and_key(&m3, raw3).1, sign::sha256_hex(b"root@x"));   /* mail-parser removes the angle brackets */ assert_ne!(k, t);
        let h = auth_headers(&m); assert_eq!(h.len(), 2); assert!(h[0].starts_with("mx.anexomail.com;")); assert!(h[0].contains("dkim=pass"));
        assert!(mailguard::parse_auth_results(&h, "mx.anexomail.com").trusted); assert!(!mailguard::parse_auth_results(&h, "other").trusted);
        let raw2 = b"From: a@x\r\n\r\nno id\r\n"; let m2 = mail_parser::MessageParser::default().parse(&raw2[..]).unwrap(); let (k2, t2) = thread_and_key(&m2, raw2); assert_eq!(k2, mailguard::msg_key(&format!("noid:{}", sign::sha256_hex(raw2)))); assert_ne!(k2, k); assert_eq!(k2, t2);   /* a root message starts its own thread */
    }
    #[test] fn replies_are_closed() {
        let i = |o: &str| Ingested { outcome: o.into(), case_ref: None, verdict: None };
        assert!(reply_for(&i("suppressed")).starts_with("250") && reply_for(&i("ingested")).starts_with("250") && reply_for(&i("duplicate")).starts_with("250") && reply_for(&i("quarantined")).starts_with("250"));
        assert!(reply_for(&i("no_such_address")).starts_with("550")); for o in ["rate_limited", "bad_shape", "tempfail", "weird"] { assert!(reply_for(&i(o)).starts_with("451"), "{o}"); }
    }
    // a fake clamd on loopback: replies OK, or FOUND when the stream contains EICAR
    async fn fake_clamd() -> String {
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap(); let a = l.local_addr().unwrap().to_string();
        tokio::spawn(async move { loop { let Ok((mut s, _)) = l.accept().await else { return };
            tokio::spawn(async move { let mut b = [0u8; 10]; if s.read_exact(&mut b).await.is_err() || &b != b"zINSTREAM\0" { return; } let mut all = Vec::new();
                loop { let mut n = [0u8; 4]; if s.read_exact(&mut n).await.is_err() { return; } let n = u32::from_be_bytes(n) as usize; if n == 0 { break; } let mut c = vec![0u8; n]; if s.read_exact(&mut c).await.is_err() { return; } all.extend_from_slice(&c); }
                let bad = String::from_utf8_lossy(&all).contains("EICAR-STANDARD-ANTIVIRUS-TEST-FILE"); let _ = s.write_all(if bad { b"stream: Eicar-Test-Signature FOUND\0" as &[u8] } else { b"stream: OK\0" }).await; }); } });
        a
    }
    #[tokio::test] async fn clamd_protocol() {
        let a = fake_clamd().await; assert_eq!(clamd_scan(&a, b"hello").await.unwrap(), Scan::Clean);
        assert_eq!(clamd_scan(&a, b"x EICAR-STANDARD-ANTIVIRUS-TEST-FILE y").await.unwrap(), Scan::Infected);
        assert_eq!(clamd_scan(&a, &vec![b'a'; 200_000]).await.unwrap(), Scan::Clean);   // several 64 KiB chunks
        assert!(clamd_scan("127.0.0.1:1", b"x").await.is_err());
    }
    #[derive(Default)] struct Mem { notes: Mutex<Vec<String>>, seen: Mutex<Vec<(String, String)>>, calls: Mutex<Vec<(String, String, String, bool)>> }
    impl Store for Mem {
        async fn route_ok(&self, l: &str) -> Result<bool, String> { Ok(l == "support" || l == "sales") }
        async fn ingest(&self, l: &str, m: &str, _t: &str, s: &str, _n: usize, scan: &str, f: Option<&serde_json::Value>) -> Result<Ingested, String> {
            self.calls.lock().unwrap().push((l.into(), s.into(), scan.into(), f.is_some()));
            let k = (l.to_string(), m.to_string()); let mut g = self.seen.lock().unwrap();
            if g.contains(&k) { return Ok(Ingested { outcome: "duplicate".into(), case_ref: Some("C-1".into()), verdict: Some("clean".into()) }); }
            g.push(k); if scan == "infected" { Ok(Ingested { outcome: "quarantined".into(), case_ref: None, verdict: None }) } else { Ok(Ingested { outcome: "ingested".into(), case_ref: Some("C-1".into()), verdict: Some("clean".into()) }) }
        }
        async fn payload(&self, _l: &str, _m: &str) -> Result<Option<String>, String> { Ok(None) }
        async fn receipt(&self, _l: &str, _m: &str, _s: &str, _k: &str) -> Result<String, String> { Ok("ok".into()) }
        async fn sender_note(&self, _l: &str, _m: &str, d: &str) -> Result<String, String> { self.notes.lock().unwrap().push(d.to_string()); Ok("first_seen".into()) }
    }
    fn cfg(clamd: String) -> Cfg { Cfg { authserv: "mx.anexomail.com".into(), known: vec![], clamd, sign: { let sg = sign::Signer::from_seed_hex(&"09".repeat(32)).unwrap(); Arc::new(move |m: &[u8]| (sg.sign_raw(m), sg.kid())) }, dkim: None, allowed_uid: None, sock_gid: None } }
    async fn run(st: &Mem, c: &Cfg, script: &str) -> String {
        let (mut ci, si) = tokio::io::duplex(1 << 20); let (so, mut co) = tokio::io::duplex(1 << 20);
        ci.write_all(script.as_bytes()).await.unwrap(); drop(ci);
        serve_conn(st, c, si, so).await.unwrap();
        let mut out = String::new(); co.read_to_string(&mut out).await.unwrap(); out
    }
    #[tokio::test] async fn session_per_recipient_replies() {
        let c = cfg(fake_clamd().await); let st = Mem::default();
        let msg = "Message-ID: <m1@x>\r\nFrom: a@b.c\r\nSubject: Hello\r\n\r\n..dot\r\n.\r\n";
        let script = format!("LHLO x\r\nMAIL FROM:<a@b.c>\r\nRCPT TO:<support@anexomail.com>\r\nRCPT TO:<nobody@anexomail.com>\r\nRCPT TO:<sales@anexomail.com>\r\nDATA\r\n{msg}\
MAIL FROM:<a@b.c>\r\nRCPT TO:<support@anexomail.com>\r\nDATA\r\n{msg}\
MAIL FROM:<a@b.c>\r\nRCPT TO:<support@anexomail.com>\r\nDATA\r\nMessage-ID: <v@x>\r\nSubject: v\r\n\r\nEICAR-STANDARD-ANTIVIRUS-TEST-FILE\r\n.\r\nEHLO x\r\nDATA\r\nQUIT\r\n");
        let o = run(&st, &c, &script).await; let l: Vec<&str> = o.lines().collect();
        assert!(l[0].starts_with("220") && l[1].starts_with("250-") && l[5].starts_with("250 SIZE"), "{o}");
        // MAIL, RCPT ok, RCPT refused at RCPT (550), RCPT ok, 354, then ONE reply per accepted recipient
        assert_eq!(&l[6..12], ["250 2.1.0 Ok", "250 2.1.5 Ok", "550 5.1.1 No such address", "250 2.1.5 Ok", "354 End data with <CR><LF>.<CR><LF>", "250 2.0.0 Ok: delivered"], "{o}");
        assert_eq!(l[12], "250 2.0.0 Ok: delivered");   // sales
        // the same message again: duplicate, still 250, and the store saw the same key twice (idempotent)
        assert_eq!(&l[13..16], ["250 2.1.0 Ok", "250 2.1.5 Ok", "354 End data with <CR><LF>.<CR><LF>"], "{o}"); assert_eq!(l[16], "250 2.0.0 Ok: delivered");
        // infected: accepted (no backscatter) and stored as quarantined with NO facts
        assert_eq!(l[20], "250 2.0.0 Ok: delivered", "{o}");
        let calls = st.calls.lock().unwrap().clone();
        assert!(calls.iter().any(|c| c.2 == "infected" && !c.3), "{calls:?}"); assert!(calls.iter().filter(|c| c.2 == "clean" && c.3).count() >= 3);
        assert!(o.contains("500 5.5.1 LHLO required") && o.contains("554 5.5.1 No valid recipients") && o.trim_end().ends_with("221 2.0.0 Bye"), "{o}");
        assert!(calls.iter().any(|c| c.1 == "Hello")); let notes = st.notes.lock().unwrap().clone(); assert!(notes.iter().all(|d| d == "b.c") && !notes.is_empty(), "{notes:?}");   // the sender domain goes to the history for ingested mail only
    }
    #[tokio::test] async fn scanner_down_is_451_never_250() {
        let c = cfg("127.0.0.1:1".into()); let st = Mem::default();
        let o = run(&st, &c, "LHLO x\r\nMAIL FROM:<a@b.c>\r\nRCPT TO:<support@anexomail.com>\r\nDATA\r\nMessage-ID: <z@x>\r\n\r\nx\r\n.\r\nQUIT\r\n").await;
        assert!(o.contains("451 4.3.0 Try again later") && !o.contains("250 2.0.0 Ok: delivered"), "{o}"); assert!(st.calls.lock().unwrap().is_empty(), "nothing may be stored when the scan did not answer");
    }
    #[tokio::test] async fn oversize_is_cut_and_the_rest_is_drained() {
        let mut r = BufReader::new(&b"aaaaaaaaaa\r\nbbbbbbbbbb\r\n.\r\nNEXT"[..]); let (d, big) = read_data_lim(&mut r, 15).await.unwrap(); assert!(big && d.is_empty());
        let mut rest = String::new(); r.read_to_string(&mut rest).await.unwrap(); assert_eq!(rest, "NEXT");   // the dot ended it, the next command is untouched
        let mut r = BufReader::new(&b"aaaaaaaaaa\r\n.\r\n"[..]); let (d, big) = read_data_lim(&mut r, 15).await.unwrap(); assert!(!big && d.len() == 12);
        assert_eq!(MAX_MSG, 26_214_400);
    }
    #[tokio::test] async fn unreadable_mail_is_kept() {
        let c = cfg(fake_clamd().await); let st = Mem::default();
        let o = run(&st, &c, "LHLO x\r\nMAIL FROM:<a@b.c>\r\nRCPT TO:<support@anexomail.com>\r\nDATA\r\n\x01\x02 not a mail\r\n.\r\nQUIT\r\n").await;
        assert!(o.contains("250 2.0.0 Ok: delivered"), "{o}"); assert!(!st.calls.lock().unwrap().is_empty());
    }

    /// THE WIRED TEST (Rule 75): a real LMTP client on a real Unix socket (peer uid checked) -> lmtp.rs -> fake clamd on loopback -> REAL PG16 with AD01..AD43 (AD43 doors) -> rows, verdicts, receipts, ledger.
    /// run: DESK_TEST_ADMIN_URL=postgresql://wtest:wtest-local-only@127.0.0.1/ad35t DESK_TEST_DB_URL=postgresql://desk_app:deskapp-local-only@127.0.0.1/ad35t cargo test lmtp_wired -- --ignored
    #[tokio::test] #[ignore] async fn lmtp_wired_socket_to_sql_to_receipt() {
        use std::os::unix::fs::MetadataExt;
        let url = std::env::var("DESK_TEST_DB_URL").expect("set DESK_TEST_DB_URL to a scratch PG16 with AD01..AD44, logged in as the REAL desk_app role (no table rights), never a superuser: his first real run on 30 Nov failed because the old test ran as superuser");
        let (db, conn) = tokio_postgres::connect(&url, tokio_postgres::NoTls).await.expect("connect"); tokio::spawn(conn); let db = Arc::new(db);
        let aurl = std::env::var("DESK_TEST_ADMIN_URL").unwrap_or_else(|_| url.clone());
        let (adb, aconn) = tokio_postgres::connect(&aurl, tokio_postgres::NoTls).await.expect("admin connect"); tokio::spawn(aconn); let adb = Arc::new(adb);
        // the door under test uses `db` (the real desk_app login); only the assertions read tables, through the admin login
        let q = |sql: String| { let db = adb.clone(); async move { rows(&db, &sql).await.unwrap() } };
        let adr = q("select v.l from (values ('hello'),('resolved'),('billing'),('moveyourbusiness')) v(l), lateral desk.fadm_route_inbound(v.l) r order by 1 limit 1".into()).await[0].get(0).unwrap().to_string();
        let tag = format!("{}{}", std::process::id(), std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos());
        let uid = std::fs::metadata("/proc/self").unwrap().uid();
        let sg = sign::Signer::from_seed_hex(&"0a".repeat(32)).unwrap(); let pubhex = sg.public_hex();
        let cfg = Arc::new(Cfg { authserv: "mx.test".into(), known: vec!["paypal.com".into()], clamd: fake_clamd().await,
            sign: { let k = sg; Arc::new(move |m: &[u8]| (k.sign_raw(m), k.kid())) }, dkim: None, allowed_uid: Some(uid), sock_gid: None });
        let path = format!("/tmp/lmtp-wired-{tag}.sock");
        let (p2, c2) = (path.clone(), cfg.clone()); let st = Arc::new(PgStore { fixed: Some(db.clone()) });
        tokio::spawn(async move { let _ = serve_unix(&p2, c2, st).await; });
        for _ in 0..50 { if std::path::Path::new(&path).exists() { break; } tokio::time::sleep(std::time::Duration::from_millis(50)).await; }
        let mail = |id: &str, from: &str, auth: &str, subj: &str, body: &str| format!("{auth}Message-ID: <{id}-{tag}@t.example>\r\nFrom: <{from}>\r\nSubject: {subj}\r\nContent-Type: text/html\r\n\r\n{body}\r\n");
        let good = mail("g", "alice@good.example", "Authentication-Results: mx.test; dkim=pass; spf=pass; dmarc=pass\r\n", "Genuine hello", "<p>Hi <a href=\"https://good.example/x\">x</a></p>");
        let spoof = mail("s", "billing@paypa1.com", "", "Your account", "<a href=\"https://www.paypal.com@evil.example/login\">login</a>");
        let virus = mail("v", "x@bad.example", "", "Free", "EICAR-STANDARD-ANTIVIRUS-TEST-FILE");
        let mut script = String::from("LHLO test\r\n");
        for m in [&good, &spoof, &virus, &good] { script.push_str(&format!("MAIL FROM:<a@b.c>\r\nRCPT TO:<{adr}@anexomail.com>\r\nDATA\r\n{m}.\r\n")); }
        script.push_str("MAIL FROM:<a@b.c>\r\nRCPT TO:<no-such-address-zz@anexomail.com>\r\nQUIT\r\n");
        let mut s = tokio::net::UnixStream::connect(&path).await.expect("connect socket");
        s.write_all(script.as_bytes()).await.unwrap(); let mut out = String::new(); s.read_to_string(&mut out).await.unwrap();
        let ok = out.matches("250 2.0.0 Ok: delivered").count();
        assert_eq!(ok, 4, "four deliveries (genuine, spoof, infected quarantine, duplicate) must be 250: {out}"); assert!(out.contains("550 5.1.1 No such address"), "{out}");
        let key = |id: &str| mailguard::msg_key(&format!("{id}-{tag}@t.example"));
        let verdict = |id: String| { let q = q.clone(); async move { q(format!("select verdict from desk.fadm_mailguard_verdict where msg_ref = '{}'", id)).await.first().and_then(|r| r.get(0).map(|s| s.to_string())) } };
        assert_eq!(verdict(key("g")).await.as_deref(), Some("clean")); assert_eq!(verdict(key("s")).await.as_deref(), Some("spoof"));
        let n = |m: String| { let q = q.clone(); async move { q(m).await[0].get(0).unwrap().parse::<i64>().unwrap() } };
        assert_eq!(n(format!("select count(*) from desk.fadm_inbound_message where msg_ref in ('{}','{}','{}')", key("g"), key("s"), key("v"))).await, 3, "the duplicate stored nothing");
        assert_eq!(n(format!("select count(*) from desk.fadm_inbound_message where msg_ref = '{}' and outcome = 'quarantined' and case_id is null", key("v"))).await, 1);
        assert_eq!(n(format!("select count(*) from desk.fadm_inbound_receipt r join desk.fadm_inbound_message m on m.id = r.inbound_id where m.msg_ref in ('{}','{}','{}')", key("g"), key("s"), key("v"))).await, 3, "one signed receipt per message");
        assert_eq!(n(format!("select count(*) from desk.fadm_ledger where kind in ('mail.ingested','mail.quarantined') and detail->>'msg' in ('{}','{}','{}')", key("g"), key("s"), key("v"))).await, 3);
        // AD44: the sender history got one event per ingested message (never for the quarantined one), under a salted hash, and the stronger audit is clean
        assert_eq!(n(format!("select count(*) from desk.fadm_inbound_sender_event e join desk.fadm_inbound_message m on m.id = e.inbound_id where m.msg_ref in ('{}','{}')", key("g"), key("s"))).await, 2, "one sender event per ingested message");
        assert_eq!(n(format!("select count(*) from desk.fadm_inbound_sender_event e join desk.fadm_inbound_message m on m.id = e.inbound_id where m.msg_ref = '{}'", key("v"))).await, 0, "the infected message teaches the history nothing");
        assert_eq!(n("select count(*) from desk.fadm_ledger where kind = 'mail.sender' and detail::text ilike '%paypa1%'".into()).await, 0, "the sender domain never reaches the ledger");
        let a2: serde_json::Value = serde_json::from_str(q("select desk.mail_inbound_audit2()::text".into()).await[0].get(0).unwrap()).unwrap();
        for k in ["system_address_with_row", "suppressed_with_case", "sender_event_without_verdict", "sender_event_no_ledger_line", "standing_disagrees_with_history"] { assert_eq!(a2[k], 0, "audit2 {k}: {a2}"); }
        let hl: serde_json::Value = serde_json::from_str(q("select desk.mail_inbound_health(24)::text".into()).await[0].get(0).unwrap()).unwrap(); assert!(hl["standing"]["first_seen"].as_i64().unwrap() >= 0 && hl["hours"] == 24, "{hl}");
        // the receipt signature verifies with the Desk's public key over the text the database builds
        use ed25519_dalek::{Signature, Verifier, VerifyingKey};
        let r = q(format!("select r.signature, desk.mail_receipt_payload(m.local_part, m.msg_ref) from desk.fadm_inbound_receipt r join desk.fadm_inbound_message m on m.id = r.inbound_id where m.msg_ref = '{}'", key("g"))).await;
        let (sig, payload) = (r[0].get(0).unwrap().to_string(), r[0].get(1).unwrap().to_string());
        let vk = VerifyingKey::from_bytes(&sign::unhex(&pubhex).unwrap().try_into().unwrap()).unwrap(); let sb: [u8; 64] = sign::unhex(&sig).unwrap().try_into().unwrap();
        assert!(vk.verify(payload.as_bytes(), &Signature::from_bytes(&sb)).is_ok(), "the stored receipt must verify"); assert!(payload.starts_with("ANXMAIL1|") && payload.ends_with("|clean"), "{payload}");
        assert!(vk.verify(b"another text", &Signature::from_bytes(&sb)).is_err());
        let au = q("select desk.mail_inbound_audit()::text".into()).await[0].get(0).unwrap().to_string(); let aj: serde_json::Value = serde_json::from_str(&au).unwrap();
        for k in ["ingested_without_verdict", "no_ledger_line", "receipt_payload_mismatch", "receipt_without_ledger_line"] { assert_eq!(aj[k], 0, "audit {k}: {au}"); }
        assert_eq!(q("select desk.fadm_ledger_verify()::text".into()).await[0].get(0), Some("true"));
        // a peer with another uid is refused before a byte is read
        let cfg2 = Arc::new(Cfg { authserv: String::new(), known: vec![], clamd: String::new(), sign: Arc::new(|_| (String::new(), String::new())), dkim: None, allowed_uid: Some(uid + 1), sock_gid: None });
        let path2 = format!("/tmp/lmtp-wired2-{tag}.sock"); let (p3, st2) = (path2.clone(), Arc::new(PgStore { fixed: Some(db.clone()) }));
        tokio::spawn(async move { let _ = serve_unix(&p3, cfg2, st2).await; });
        for _ in 0..50 { if std::path::Path::new(&path2).exists() { break; } tokio::time::sleep(std::time::Duration::from_millis(50)).await; }
        let mut s2 = tokio::net::UnixStream::connect(&path2).await.unwrap(); let mut o2 = String::new(); let _ = s2.write_all(b"LHLO x\r\n").await; let _ = s2.read_to_string(&mut o2).await; assert!(!o2.contains("220"), "a wrong uid must get no greeting: {o2}");
        let _ = std::fs::remove_file(&path); let _ = std::fs::remove_file(&path2);
    }
}
