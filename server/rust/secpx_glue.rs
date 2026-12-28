// ============================================================================
// secpx_glue.rs — wave B2 (13 Dec 2026): Security ownership proof, Rust PRIMARY (Bun /api/security/proof + /proof/run were the Lovable code).
//   security.proof     -> security_proof_list235 (the person's own proofs and the proofs of the company's domains)
//   security.runProof  -> security_proof_begin235 (ownership: only a VERIFIED domain of the caller's company or the platform's own; the brake)
//                         -> live DNS (the server's own resolver: /etc/resolv.conf, no outside DNS service) + STARTTLS to the domain's OWN mail server
//                         -> security_proof_record235 (proof + checks + both ledger lines in ONE transaction, SHA-256 AND SHA-512)
// Every answer travels the footer road (security. is a signed area: WebTransport first, signed HTTP/3, four proofs). Pure rules: secpx_core.rs.
// Child module of the crate root: uses `auth_user`, `sb_rpc`, `ok`, `err`; dnsauth_core (wire format) and security_core (SMTP helpers).
// Crates: tokio, serde_json, rustls + webpki-roots (already installed for the Security module).
// ============================================================================

use crate::dnsauth_core as dc;
use crate::secpx_core as c;
use crate::security_core as sc;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::net::{SocketAddr, TcpStream, ToSocketAddrs};
use std::sync::{Arc, OnceLock};
use std::time::Duration;
use tokio::net::UdpSocket;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn refused(v: &Value) -> Resp {
    let code = v.get("error").and_then(|e| e.as_str()).unwrap_or("refused").to_string();
    fail(StatusCode::from_u16(c::door_status(&code)).unwrap_or(StatusCode::UNPROCESSABLE_ENTITY), &code, c::door_words(&code))
}

fn door_fail(func: &str, e: &str) -> Resp {
    eprintln!("[secpx] door {func} failed: {}", e.chars().take(300).collect::<String>());
    fail(StatusCode::INTERNAL_SERVER_ERROR, "proof_failed", "The check could not be done right now. Please try again.")
}

async fn door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) if v.get("ok").and_then(|b| b.as_bool()) == Some(false) => Err(refused(&v)),
        Ok(v) => Ok(v),
        Err(e) => Err(door_fail(func, &e)),
    }
}

// ── DNS through the server's own resolver (Hetzner / systemd-resolved), never an outside DNS company ──────────────

const STEP: Duration = Duration::from_secs(4);

fn resolvers() -> Vec<SocketAddr> {
    let env = std::env::var("SECPX_RESOLVERS").unwrap_or_default();
    let list: Vec<SocketAddr> = env.split(',').filter_map(|s| s.trim().parse().ok()).collect();
    if !list.is_empty() {
        return list;
    }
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

async fn ask(name: &str, qtype: u16) -> Option<dc::Reply> {
    for server in resolvers() {
        let id = qid();
        let pkt = dc::build_query(id, name, qtype, true);
        let fut = async {
            let sock = UdpSocket::bind(if server.is_ipv4() { "0.0.0.0:0" } else { "[::]:0" }).await.ok()?;
            sock.send_to(&pkt, server).await.ok()?;
            let mut buf = vec![0u8; 4096];
            loop {
                let (n, from) = sock.recv_from(&mut buf).await.ok()?;
                if from.ip() != server.ip() {
                    continue;
                }
                if let Some(r) = dc::parse_reply(&buf[..n]) {
                    if r.id == id {
                        return Some(r);
                    }
                }
            }
        };
        if let Ok(Some(r)) = tokio::time::timeout(STEP, fut).await {
            if r.rcode == 0 || r.rcode == 3 {
                return Some(r);
            }
        }
    }
    None
}

/// Every TXT string of the answer (a CNAME on the way, as _dmarc often has, still counts).
pub(crate) async fn txt(name: &str) -> Vec<String> {
    ask(name, dc::T_TXT).await.map(|r| r.answers.iter().filter_map(|x| match &x.data { dc::Data::Txt(t) => Some(t.clone()), _ => None }).collect()).unwrap_or_default()
}

pub(crate) async fn mx(name: &str) -> Vec<(u16, String)> {
    ask(name, dc::T_MX).await.map(|r| dc::mxs(&r)).unwrap_or_default()
}

// ── STARTTLS to the domain's own mail server, port 25, certificate checked for that host ─────────────────────────

fn tls_config() -> Result<Arc<rustls::ClientConfig>, String> {
    static CFG: OnceLock<Result<Arc<rustls::ClientConfig>, String>> = OnceLock::new();
    CFG.get_or_init(|| {
        let mut roots = rustls::RootCertStore::empty();
        roots.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());
        let provider = Arc::new(rustls::crypto::ring::default_provider());
        let cfg = rustls::ClientConfig::builder_with_provider(provider)
            .with_safe_default_protocol_versions()
            .map_err(|e| e.to_string())?
            .with_root_certificates(roots)
            .with_no_client_auth();
        Ok(Arc::new(cfg))
    })
    .clone()
}

fn smtp_port() -> u16 {
    std::env::var("SECPX_SMTP_PORT").ok().and_then(|p| p.parse().ok()).unwrap_or(25)
}

pub(crate) fn starttls(host: &str) -> Result<(String, String), String> {
    let addr = (host, smtp_port()).to_socket_addrs().map_err(|_| "the name of the mail server does not resolve".to_string())?.next().ok_or("the name of the mail server does not resolve")?;
    let tcp = TcpStream::connect_timeout(&addr, Duration::from_secs(6)).map_err(|_| "the mail server did not answer on port 25".to_string())?;
    let _ = tcp.set_read_timeout(Some(Duration::from_secs(6)));
    let _ = tcp.set_write_timeout(Some(Duration::from_secs(6)));
    let mut rd = BufReader::new(tcp.try_clone().map_err(|e| e.to_string())?);
    let mut w = tcp.try_clone().map_err(|e| e.to_string())?;
    let read_reply = |rd: &mut BufReader<TcpStream>| -> Result<(u16, String), String> {
        let mut all = String::new();
        for _ in 0..40 {
            let mut line = String::new();
            if rd.read_line(&mut line).map_err(|_| "the mail server stopped answering".to_string())? == 0 {
                return Err("the mail server closed the connection".into());
            }
            all.push_str(&line);
            let l = line.trim_end();
            if sc::smtp_last(l) {
                return Ok((sc::smtp_code(l).unwrap_or(0), all));
            }
        }
        Err("the mail server answer was too long".into())
    };
    let (code, _) = read_reply(&mut rd)?;
    if code != 220 {
        return Err(format!("greeting {code}"));
    }
    w.write_all(b"EHLO security-check.anexomail.com\r\n").map_err(|e| e.to_string())?;
    let (code, ehlo) = read_reply(&mut rd)?;
    if code != 250 || !sc::ehlo_has_starttls(&ehlo) {
        return Err("STARTTLS is not offered".into());
    }
    w.write_all(b"STARTTLS\r\n").map_err(|e| e.to_string())?;
    let (code, _) = read_reply(&mut rd)?;
    if code != 220 {
        return Err(format!("STARTTLS refused ({code})"));
    }
    if !rd.buffer().is_empty() {
        return Err("unexpected bytes before TLS".into());
    }
    drop(rd);
    let sn = rustls::pki_types::ServerName::try_from(host.to_string()).map_err(|_| "bad host name".to_string())?;
    let conn = rustls::ClientConnection::new(tls_config()?, sn).map_err(|e| e.to_string())?;
    let mut tls = rustls::StreamOwned::new(conn, tcp);
    while tls.conn.is_handshaking() {
        tls.conn.complete_io(&mut tls.sock).map_err(|e| {
            let t = e.to_string();
            if t.to_ascii_lowercase().contains("certificate") { format!("certificate not valid for {host}") } else { "the TLS handshake failed".to_string() }
        })?;
    }
    let ver = tls.conn.protocol_version().map(|v| format!("{v:?}")).unwrap_or_default();
    let suite = tls.conn.negotiated_cipher_suite().map(|s| format!("{:?}", s.suite())).unwrap_or_default();
    let _ = tls.conn.send_close_notify();
    let _ = tls.flush();
    Ok((ver, suite))
}

fn check_json(x: &c::serde_like::Check) -> Value {
    json!({ "check": x.check, "result": x.result, "observed": x.observed, "expected": x.expected, "fix": x.fix })
}

async fn run(uid: &str, input: &Value) -> Resp {
    let typed = input.get("domain").and_then(|d| d.as_str()).unwrap_or("").trim().to_string();
    let domain = if typed.is_empty() { c::DEFAULT_DOMAIN.to_string() } else { typed };
    if c::domain_norm(&domain).is_none() {
        return fail(StatusCode::BAD_REQUEST, "bad_domain", c::door_words("bad_domain"));
    }
    let own = match door("security_proof_begin235", json!({ "p_user": uid, "p_domain": domain })).await {
        Ok(v) => v,
        Err(r) => return r,
    };
    let d = own.get("domain").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let sel = own.get("dkim_selector").and_then(|x| x.as_str()).filter(|s| !s.is_empty() && s.len() <= 63 && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-')).unwrap_or("anexo1").to_string();
    let (n_dkim, n_dmarc, n_sts, n_rpt) = (format!("{sel}._domainkey.{d}"), format!("_dmarc.{d}"), format!("_mta-sts.{d}"), format!("_smtp._tls.{d}"));
    let (spf, dkim, dmarc, mxv, sts, rpt) = tokio::join!(txt(&d), txt(&n_dkim), txt(&n_dmarc), mx(&d), txt(&n_sts), txt(&n_rpt));
    let tls = match c::best_mx(&mxv) {
        None => c::Tls::NoMx,
        Some(host) => {
            let h = host.clone();
            match tokio::task::spawn_blocking(move || starttls(&h)).await {
                Ok(Ok((version, suite))) => c::Tls::Ok { host, version, suite },
                Ok(Err(why)) => c::Tls::Failed { host, why },
                Err(_) => c::Tls::Failed { host, why: "the check stopped".into() },
            }
        }
    };
    let probed = match &tls { c::Tls::Ok { host, .. } | c::Tls::Failed { host, .. } => Some(host.clone()), c::Tls::NoMx => None };
    let list = c::checks(&c::Inputs { domain: &d, selector: &sel, spf_txt: &spf, dkim_txt: &dkim, dmarc_txt: &dmarc, mx: &mxv, mta_sts_txt: &sts, tls_rpt_txt: &rpt, tls: &tls });
    let checks: Vec<Value> = list.iter().map(check_json).collect();
    match door("security_proof_record235", json!({ "p_user": uid, "p_domain": d, "p_checks": checks, "p_probed_host": probed })).await {
        Ok(v) => crate::ok(json!({ "proof": v.get("proof").cloned().unwrap_or(Value::Null) })).into_response(),
        Err(r) => r,
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, _email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    match proc {
        "security.proof" => match door("security_proof_list235", json!({ "p_user": uid })).await {
            Ok(v) => crate::ok(json!({ "proofs": v.get("proofs").cloned().unwrap_or_else(|| json!([])) })).into_response(),
            Err(r) => r,
        },
        "security.runProof" => run(&uid, input).await,
        _ => fail(StatusCode::NOT_FOUND, "not_found", "not found"),
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn resolver_never_names_an_outside_dns_company() {
        let src = include_str!("secpx_glue.rs");
        let body = &src[..src.find("#[cfg(test)]").unwrap()];
        assert!(body.contains("/etc/resolv.conf"));
        assert!(!body.contains("dns-query") && !body.contains("8.8.8.8") && !body.contains("1.1.1.1") && !body.contains("9.9.9.9"));
    }
}
