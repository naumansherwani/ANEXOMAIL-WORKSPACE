// attvault_pg.rs — K11.1 LV-14 V14-11 (LV-12 step a), his 26 Dec 2026 06:29 word: "V14-11 ... database se seedha connection".
// The DIRECT PostgreSQL road of the key copy engine: its own login role (attach_vault_engine), TLS 1.3 only (rustls), the server certificate checked
// against the ONE trust anchor saved on this server by attvault-db-login.sh (no public root store, sslmode verify-full in spirit: chain AND host name),
// every door called in named notation from the signature table of vaultmove_core (an unknown door or parameter is never sent).
// Settings (root-only file /etc/anexomail/attach-vault-db.env, or the process environment): ATTACH_VAULT_DB_URL (postgres://...), ATTACH_VAULT_DB_CA (PEM path).
// Supabase network restrictions cover PostgreSQL connections, not the HTTPS APIs; once the database saw enough good hellos over this road (SQL E283) the
// HTTPS road loses the three lock doors by itself. Nothing here prints the URL, the password or a key.

use crate::vaultmove_core as mc;
use serde_json::Value;
use std::sync::Arc;
use std::time::Duration;
use tokio::sync::Mutex;

static CLIENT: std::sync::OnceLock<Mutex<Option<tokio_postgres::Client>>> = std::sync::OnceLock::new();

fn setting(key: &str) -> String {
    let v = crate::env_var(key);
    if !v.is_empty() {
        return v;
    }
    let path = { let p = crate::env_var("ATTACH_VAULT_DB_ENV"); if p.starts_with('/') { p } else { "/etc/anexomail/attach-vault-db.env".to_string() } };
    std::fs::read_to_string(path).ok().and_then(|t| t.lines().find_map(|l| l.strip_prefix(&format!("{key}=")).map(|v| v.trim().trim_matches('"').to_string()))).unwrap_or_default()
}

/// true when the direct road is set up on this server (the login script wrote its file)
pub fn configured() -> bool {
    setting("ATTACH_VAULT_DB_URL").starts_with("postgres") && setting("ATTACH_VAULT_DB_CA").starts_with('/')
}

fn tls() -> Result<tokio_postgres_rustls::MakeRustlsConnect, String> {
    let pem = std::fs::read(setting("ATTACH_VAULT_DB_CA")).map_err(|_| "trust anchor missing".to_string())?;
    let mut roots = rustls::RootCertStore::empty();
    for c in rustls_pemfile::certs(&mut pem.as_slice()) {
        roots.add(c.map_err(|_| "trust anchor unreadable".to_string())?).map_err(|_| "trust anchor refused".to_string())?;
    }
    if roots.is_empty() {
        return Err("no trust anchor".into());
    }
    // ring for the ciphers (AES-256-GCM and ChaCha20-Poly1305 only, the TLS 1.3 suites SQL E283 accepts), X25519MLKEM768 first for the key exchange,
    // X25519, then P-256 and P-384, only when the database side has no post-quantum group: PostgreSQL up to 17 offers ONE group by default
    // (ssl_ecdh_curve = prime256v1), so without P-256 the handshake fails with "no suitable key share" (found in the live test of this road)
    #[allow(deprecated)]
    let mut p = rustls::crypto::ring::default_provider();
    p.cipher_suites = vec![rustls::crypto::ring::cipher_suite::TLS13_AES_256_GCM_SHA384, rustls::crypto::ring::cipher_suite::TLS13_CHACHA20_POLY1305_SHA256];
    p.kx_groups = vec![rustls_post_quantum::X25519MLKEM768, rustls::crypto::ring::kx_group::X25519, rustls::crypto::ring::kx_group::SECP256R1,
                       rustls::crypto::ring::kx_group::SECP384R1];
    let provider = Arc::new(p);
    let cfg = rustls::ClientConfig::builder_with_provider(provider)
        .with_protocol_versions(&[&rustls::version::TLS13])
        .map_err(|_| "TLS 1.3 not available".to_string())?
        .with_root_certificates(roots)
        .with_no_client_auth();
    Ok(tokio_postgres_rustls::MakeRustlsConnect::new(cfg))
}

/// A password the database refused is never sent again until the root file changes (or six hours pass). The managed database shuts out a server
/// address for 30 minutes after two wrong passwords in a row ("Connection refused"), so an engine that kept knocking with an old password kept
/// its own door closed for ever (found on 30 Dec 2026 on the live server). A road that is only down for a moment is tried again as before.
static REFUSED: std::sync::Mutex<Option<([u8; 32], u64)>> = std::sync::Mutex::new(None);
const REFUSED_REST_SECS: u64 = 6 * 3600;

fn login_refused(sqlstate: &str) -> bool {
    matches!(sqlstate, "28P01" | "28000")
}
fn may_knock(refused: Option<([u8; 32], u64)>, mark: &[u8; 32], now: u64) -> bool {
    match refused {
        Some((m, at)) => &m != mark || now.saturating_sub(at) >= REFUSED_REST_SECS,
        None => true,
    }
}
fn mark_of(url: &str) -> [u8; 32] {
    let d = ring::digest::digest(&ring::digest::SHA256, url.as_bytes());
    let mut m = [0u8; 32];
    m.copy_from_slice(d.as_ref());
    m
}
fn now_secs() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)
}

async fn connect() -> Result<tokio_postgres::Client, String> {
    let url = setting("ATTACH_VAULT_DB_URL");
    let mark = mark_of(&url);
    // a broken lock keeps the brake: the value inside is still read
    if !may_knock(*REFUSED.lock().unwrap_or_else(|p| p.into_inner()), &mark, now_secs()) {
        return Err("the database refused this login; waiting for a new one, no further try".into());
    }
    let mut cfg: tokio_postgres::Config = url.parse().map_err(|_| "the direct road address is not readable".to_string())?;
    cfg.ssl_mode(tokio_postgres::config::SslMode::Require);
    cfg.connect_timeout(Duration::from_secs(10));
    cfg.application_name("anexomail-attvault");
    let (client, conn) = cfg.connect(tls()?).await.map_err(|e| {
        if e.code().map(|c| login_refused(c.code())).unwrap_or(false) {
            *REFUSED.lock().unwrap_or_else(|p| p.into_inner()) = Some((mark, now_secs()));
        }
        format!("the direct road did not open ({})", cause(&e))
    })?;
    *REFUSED.lock().unwrap_or_else(|p| p.into_inner()) = None;
    tokio::spawn(async move {
        if conn.await.is_err() {
            eprintln!("[attvault] the direct database road closed; it opens again on the next call");
        }
    });
    Ok(client)
}

/// the whole cause chain of an error in one short line (the TLS reason sits two levels down); never carries the address or the password
fn cause(e: &(dyn std::error::Error + 'static)) -> String {
    let mut out = e.to_string();
    let mut cur = e.source();
    while let Some(c) = cur {
        out.push_str(": ");
        out.push_str(&c.to_string());
        cur = c.source();
    }
    out.chars().take(200).collect()
}

fn text_of(v: &Value) -> Option<String> {
    match v {
        Value::Null => None,
        Value::String(s) => Some(s.clone()),
        other => Some(other.to_string()),
    }
}

/// One door over the direct road. Err = the road is not set up or failed (the caller decides whether the HTTPS road may be tried; the database itself
/// refuses the lock doors there once the switch closed it).
pub async fn call(door: &str, args: &Value) -> Result<Value, String> {
    if !configured() {
        return Err("not_configured".into());
    }
    let obj = args.as_object().cloned().unwrap_or_default();
    let present: Vec<&str> = obj.keys().map(String::as_str).collect();
    let (sql, order) = mc::door_sql(door, &present).ok_or_else(|| format!("{door} is not a door of the direct road"))?;
    let values: Vec<Option<String>> = order.iter().map(|k| obj.get(*k).and_then(text_of)).collect();
    let params: Vec<&(dyn tokio_postgres::types::ToSql + Sync)> = values.iter().map(|v| v as &(dyn tokio_postgres::types::ToSql + Sync)).collect();
    let lock = CLIENT.get_or_init(|| Mutex::new(None));
    let mut g = lock.lock().await;
    for attempt in 0..2 {
        if g.as_ref().map(|c| c.is_closed()).unwrap_or(true) {
            *g = Some(connect().await?);
        }
        let c = g.as_ref().expect("connected above");
        match tokio::time::timeout(Duration::from_secs(20), c.query_opt(sql.as_str(), &params)).await {
            Ok(Ok(row)) => {
                let t: Option<String> = row.and_then(|r| r.get(0));
                return Ok(t.and_then(|t| serde_json::from_str(&t).ok()).unwrap_or(Value::Null));
            }
            Ok(Err(e)) if attempt == 0 && c.is_closed() => {
                let _ = e;
                *g = None;
            }
            Ok(Err(e)) => return Err(format!("{door} answered an error ({})", e.as_db_error().map(|d| d.code().code().to_string()).unwrap_or_else(|| "road".into()))),
            Err(_) => {
                *g = None;
                return Err(format!("{door} did not answer in time"));
            }
        }
    }
    Err("the direct road failed twice".into())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_refused_password_is_never_sent_twice_but_a_new_one_goes_at_once() {
        let (old, new) = (mark_of("postgres://a:old@h/db"), mark_of("postgres://a:new@h/db"));
        assert!(may_knock(None, &old, 100));
        assert!(!may_knock(Some((old, 100)), &old, 101));
        assert!(!may_knock(Some((old, 100)), &old, 100 + REFUSED_REST_SECS - 1));
        assert!(may_knock(Some((old, 100)), &old, 100 + REFUSED_REST_SECS));
        assert!(may_knock(Some((old, 100)), &new, 101));
        assert!(login_refused("28P01") && login_refused("28000") && !login_refused("57P03") && !login_refused("53300"));
    }

    #[test]
    fn values_are_sent_as_text_and_null_stays_null() {
        assert_eq!(text_of(&Value::Null), None);
        assert_eq!(text_of(&serde_json::json!("abc")).as_deref(), Some("abc"));
        assert_eq!(text_of(&serde_json::json!(5)).as_deref(), Some("5"));
        assert_eq!(text_of(&serde_json::json!(true)).as_deref(), Some("true"));
        assert_eq!(text_of(&serde_json::json!([{"a": 1}])).as_deref(), Some("[{\"a\":1}]"));
    }
}
