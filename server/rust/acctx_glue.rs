// ============================================================================
// acctx_glue.rs — the Rust ACCOUNT doors (P7-AUTH AW-SIGNIN, sub-phases S2 and S3, 13 Dec 2026). Rules and door list: acctx_core.rs.
//
// Public doors (before sign-in) are answered by `public` and signed with Ed25519 AND ML-DSA-65 over the browser's nonce (exact paths in ansign_core.rs).
// The me.* doors need a session; their answers carry the four proofs (area /rpc/me. in ansign_core.rs) and travel WebTransport first.
// The auth service is asked over the engine's own HTTPS client. A password goes to it and nowhere else: never logged, never stored, never in an answer.
// Every account event is a line on the sign-in ledger of SQL E233 (SHA-256 AND SHA-512); a password change or reset ends the other sign-in sessions for real.
// Child module of the crate root: uses crate::sb, crate::http, crate::sb_rpc, crate::sb_select, crate::sb_patch, crate::sb_insert, crate::sb_upsert, crate::ok,
// crate::err, crate::auth_user, crate::env_var, crate::loginx_glue (the common end of a sign-in), crate::sessx_glue (forget a session), crate::vault_core (identity HMACs).
// ============================================================================

use crate::acctx_core as ac;
use crate::loginx_core as lc;
use crate::loginx_glue as lg;
use crate::sessx_core as sc;
use crate::vault_core as vc;
use axum::{
    http::{HeaderMap, StatusCode},
    response::IntoResponse,
};
use base64::Engine;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

type Resp = axum::response::Response;

pub fn public_owns(proc: &str) -> bool {
    ac::public_name(proc)
}

pub fn owns(proc: &str) -> bool {
    ac::owns_name(proc)
}

fn fail(status: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(status, code, msg).into_response()
}

fn busy() -> Resp {
    fail(StatusCode::SERVICE_UNAVAILABLE, "auth_temporarily_unavailable", ac::BUSY_MESSAGE)
}

fn hdr<'a>(h: &'a HeaderMap, k: &str) -> Option<&'a str> {
    h.get(k).and_then(|v| v.to_str().ok())
}

fn now() -> i64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn s<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn app_url() -> String {
    let v = crate::env_var("ANEXOMAIL_APP_URL");
    if v.starts_with("https://") { v.trim_end_matches('/').to_string() } else { "https://anexomail.com".to_string() }
}

fn caller_ip(h: &HeaderMap) -> Option<String> {
    lc::client_ip(hdr(h, "x-forwarded-for"), hdr(h, "x-real-ip"))
}

/// A small in-memory brake per key (an address or an account). True = this call may run.
pub(crate) fn allow(bucket: &str, key: &str, max: u32, window_secs: u64) -> bool {
    static L: OnceLock<Mutex<HashMap<String, (Instant, u32)>>> = OnceLock::new();
    let m = L.get_or_init(|| Mutex::new(HashMap::new()));
    let mut g = m.lock().unwrap_or_else(|p| p.into_inner()); // a broken lock never opens the brake: the book is taken as it is (before, it let everyone through)
    if g.len() > 5000 {
        g.retain(|_, (t, _)| t.elapsed().as_secs() < window_secs);
    }
    let e = g.entry(format!("{bucket}|{}", crate::signx_core::net_key(key))).or_insert((Instant::now(), 0));
    if e.0.elapsed().as_secs() >= window_secs {
        *e = (Instant::now(), 0);
    }
    e.1 += 1;
    e.1 <= max
}

/// 32 bytes of the system random source, as 64 hex characters. (The old code built its reset token from Math.random.)
pub(crate) fn random_hex32() -> Option<String> {
    use std::io::Read;
    let mut b = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    Some(ac::hex(&b))
}

pub(crate) fn sha256_hex(text: &str) -> String {
    ac::hex(&Sha256::digest(text.as_bytes()))
}

/// The pepper of the identity vault: the same rule as the old code (DEVICE_VAULT_KEY, else derived from the service key).
fn vault_key() -> String {
    let k = crate::env_var("DEVICE_VAULT_KEY");
    if !k.is_empty() {
        return k;
    }
    match crate::sb() {
        Some((_, service)) if !service.is_empty() => {
            let tail: String = service.chars().rev().take(32).collect::<Vec<_>>().into_iter().rev().collect();
            format!("anexomail-vault:{tail}")
        }
        _ => "anexomail-vault-unconfigured".to_string(),
    }
}

/// (code, message) of a failed database call, read from the PostgREST error text. Never shown to a person.
fn db_error(raw: &str) -> (String, String) {
    match serde_json::from_str::<Value>(raw) {
        Ok(v) => (s(&v, "code").to_string(), s(&v, "message").chars().filter(|c| !c.is_control()).take(160).collect()),
        Err(_) => (String::new(), "no database answer".to_string()),
    }
}

fn log_db(what: &str, raw: &str) {
    let (code, _) = db_error(raw);
    eprintln!("acctx: {what} failed: code {}", if code.is_empty() { "-" } else { &code });
}

// ---- the auth service ---------------------------------------------------------------------------------------------------------------------------------------

/// One call to the auth service. `service` = with the service key as bearer (admin doors); otherwise the public key only, or the given user token.
async fn gotrue(method: reqwest::Method, path_and_query: &str, bearer: Option<&str>, service: bool, body: Option<Value>) -> Result<(u16, Value), ()> {
    let Some((url, service_key)) = crate::sb() else { return Err(()) };
    let api = lg::apikey().map(|(_, k)| k).unwrap_or_else(|| service_key.clone());
    let mut req = crate::http().request(method, format!("{url}/auth/v1/{path_and_query}")).header("content-type", "application/json");
    req = if service {
        req.header("apikey", &service_key).header("authorization", format!("Bearer {service_key}"))
    } else {
        let r = req.header("apikey", &api);
        match bearer {
            Some(t) => r.header("authorization", format!("Bearer {t}")),
            None => r,
        }
    };
    if let Some(b) = body {
        req = req.json(&b);
    }
    let res = req.send().await.map_err(|_| ())?;
    let status = res.status().as_u16();
    let j: Value = res.json().await.unwrap_or(Value::Null);
    Ok((status, j))
}

fn gotrue_error(j: &Value) -> (String, String) {
    let code = ["error_code", "code", "error"].iter().find_map(|k| j.get(*k).and_then(|x| x.as_str())).unwrap_or("").to_string();
    let msg = ["msg", "message", "error_description"].iter().find_map(|k| j.get(*k).and_then(|x| x.as_str())).unwrap_or("").to_string();
    (code, msg)
}

/// Sets a new password with the admin door of the auth service. True when it was saved.
async fn set_password(uid: &str, password: &str) -> Result<(), u16> {
    match gotrue(reqwest::Method::PUT, &format!("admin/users/{uid}"), None, true, Some(json!({ "password": password }))).await {
        Ok((st, _)) if (200..300).contains(&st) => Ok(()),
        Ok((st, _)) => Err(st),
        Err(()) => Err(0),
    }
}

// ---- the sign-in ledger of SQL E233 ---------------------------------------------------------------------------------------------------------------------------

/// One account event on the sign-in ledger (SHA-256 AND SHA-512). Best effort: a failed line is logged by its code, it never undoes what the person did.
async fn ledger(uid: &str, kind: &str, sid: Option<&str>, detail: Value) {
    match crate::sb_rpc("account_event233", json!({ "p_user": uid, "p_kind": kind, "p_sid": sid, "p_detail": detail })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {}
        Ok(v) => eprintln!("acctx: ledger line {kind} refused: {}", s(&v, "error")),
        Err(raw) => log_db(&format!("ledger line {kind}"), &raw),
    }
}

/// A password change or reset ends the other sign-in sessions FOR REAL (SQL E233 session_end_others233) and this engine forgets them at once.
/// Returns how many ended, or None when the door could not be asked.
async fn end_other_sessions(uid: &str, keep: Option<&str>, kind: &str) -> Option<i64> {
    match crate::sb_rpc("session_end_others233", json!({ "p_user": uid, "p_keep": keep, "p_kind": kind })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {
            if let Some(a) = v.get("sids").and_then(|x| x.as_array()) {
                for sid in a.iter().filter_map(|x| x.as_str()) {
                    crate::sessx_glue::forget_session(sid);
                }
            }
            Some(v.get("ended").and_then(|x| x.as_i64()).unwrap_or(0))
        }
        Ok(v) => {
            eprintln!("acctx: session_end_others233 refused: {}", s(&v, "error"));
            None
        }
        Err(raw) => {
            log_db("session_end_others233", &raw);
            None
        }
    }
}

// ---- local Postfix (127.0.0.1:25): the same path every other system mail of the engine takes (DKIM signing and delivery by Postfix) ---------------------------

async fn smtp_reply(sock: &mut tokio::net::TcpStream) -> Result<(u16, String), String> {
    use tokio::io::AsyncReadExt;
    let mut buf = Vec::new();
    let mut chunk = [0u8; 1024];
    loop {
        let n = tokio::time::timeout(Duration::from_secs(15), sock.read(&mut chunk)).await.map_err(|_| "smtp read timeout".to_string())?.map_err(|e| e.to_string())?;
        if n == 0 {
            return Err("smtp closed".into());
        }
        buf.extend_from_slice(&chunk[..n]);
        let text = String::from_utf8_lossy(&buf).to_string();
        if let Some(last) = text.trim_end().lines().last() {
            if text.ends_with('\n') && last.len() >= 4 && last.as_bytes()[3] == b' ' {
                let code: u16 = last[..3].parse().unwrap_or(0);
                return Ok((code, last.chars().filter(|c| !c.is_control()).take(160).collect()));
            }
        }
        if buf.len() > 16_384 {
            return Err("smtp answer too long".into());
        }
    }
}

async fn smtp_cmd(sock: &mut tokio::net::TcpStream, line: &str, want: &[u16]) -> Result<(), String> {
    use tokio::io::AsyncWriteExt;
    sock.write_all(format!("{line}\r\n").as_bytes()).await.map_err(|e| e.to_string())?;
    let (code, text) = smtp_reply(sock).await?;
    if want.contains(&code) { Ok(()) } else { Err(format!("{} -> {}", line.split(' ').next().unwrap_or(""), text)) }
}

async fn smtp_send(from: &str, rcpt: &str, raw: &str) -> Result<String, String> {
    use tokio::io::AsyncWriteExt;
    let host = {
        let h = crate::env_var("MAIL_SMTP_HOST");
        if h.is_empty() { "127.0.0.1".to_string() } else { h }
    };
    let port: u16 = crate::env_var("MAIL_SMTP_PORT").parse().unwrap_or(25);
    let mut sock = tokio::time::timeout(Duration::from_secs(8), tokio::net::TcpStream::connect((host.as_str(), port)))
        .await
        .map_err(|_| "smtp connect timeout".to_string())?
        .map_err(|e| format!("smtp connect: {e}"))?;
    let (code, greeting) = smtp_reply(&mut sock).await?;
    if code != 220 {
        return Err(format!("greeting -> {greeting}"));
    }
    smtp_cmd(&mut sock, "EHLO anexomail.com", &[250]).await?;
    smtp_cmd(&mut sock, &format!("MAIL FROM:<{from}>"), &[250]).await?;
    smtp_cmd(&mut sock, &format!("RCPT TO:<{rcpt}>"), &[250, 251]).await?;
    smtp_cmd(&mut sock, "DATA", &[354]).await?;
    sock.write_all(format!("{}.\r\n", ac::dot_stuff(raw)).as_bytes()).await.map_err(|e| e.to_string())?;
    let (code, text) = smtp_reply(&mut sock).await?;
    if code >= 400 {
        return Err(format!("message refused -> {text}"));
    }
    let _ = smtp_cmd(&mut sock, "QUIT", &[221, 250]).await;
    Ok(text)
}

/// Sends one system mail and records the outcome in the outbox log (the same record the old mail path writes). True when Postfix took it.
pub(crate) async fn system_mail(to: &str, subject: &str, text: &str) -> bool {
    if !ac::email_ok(to) {
        return false;
    }
    let stamp = now();
    let mid = format!("acct.{}.{}@anexomail.com", random_hex32().map(|h| h[..16].to_string()).unwrap_or_else(|| "0".into()), stamp);
    let raw = ac::build_mail(ac::MAIL_FROM, "ANEXOMAIL", to, subject, text, &mid, stamp);
    let sent = smtp_send(ac::MAIL_FROM, to, &raw).await;
    let ok = sent.is_ok();
    let _ = crate::sb_rpc(
        "mail_outbox_record",
        json!({ "payload": { "from_address": ac::MAIL_FROM, "to": [to], "subject": subject, "message_id": mid,
            "smtp_response": sent.as_ref().ok(), "ok": ok, "error": sent.as_ref().err() } }),
    )
    .await;
    if !ok {
        eprintln!("acctx: system mail not sent (local mail server refused or unreachable)");
    }
    ok
}

// ---- the identity vault (one person, one account): only one-way HMACs ever leave this process ------------------------------------------------------------------

struct Identity {
    signals: Vec<Value>,
    recovery_domain: Option<String>,
}

/// The same signals, in the same order and with the same bytes, as signalsRaw in the old code and identity_signals_full_raw in SQL (E70).
fn identity_signals(email: &str, recovery: &str, device_key: Option<&str>, shape: Option<&str>, network: Option<&str>, fp: &Value, key: &str) -> Vec<Value> {
    let lower = |v: Option<&str>| v.map(|x| x.trim().to_lowercase()).filter(|x| !x.is_empty());
    let mut rows: Vec<(&str, Option<String>)> = vec![
        ("email", vc::canon_email(email)),
        ("recovery", vc::canon_email(recovery)),
        ("device_key", lower(device_key)),
        ("device_shape", lower(shape)),
        ("network", lower(network)),
    ];
    for (kind, group) in [("fp_hw", "hw"), ("fp_gpu", "gpu"), ("fp_font", "font"), ("fp_gfx", "gfx"), ("fp_env", "env")] {
        rows.push((kind, fp.get(group).and_then(|x| x.as_str()).and_then(ac::fp_canon)));
    }
    rows.into_iter().filter_map(|(k, c)| c.and_then(|c| vc::hmac_hex(k, &c, key)).map(|h| json!({ "kind": k, "hmac": h }))).collect()
}

/// The browser's device key proof: fresh, well formed, and really signed by the private half (ECDSA P-256, SHA-256). Returns the key's RFC 7638 thumbprint.
/// Anything else is None: the sign-up goes on without this signal.
fn device_key_of(proof: &Value, email: &str, now_s: i64) -> Option<String> {
    let jwk = proof.get("jwk")?;
    let (x, y) = (s(jwk, "x"), s(jwk, "y"));
    if s(jwk, "kty") != "EC" || s(jwk, "crv") != "P-256" || !ac::b64url_field_ok(x) || !ac::b64url_field_ok(y) {
        return None;
    }
    let ts = proof.get("ts").and_then(|t| t.as_i64().or_else(|| t.as_f64().map(|f| f as i64)))?;
    if (now_s - ts).abs() > ac::PROOF_MAX_AGE_S {
        return None;
    }
    let sig_text = s(proof, "sig");
    if !ac::b64url_field_ok(sig_text) {
        return None;
    }
    let (xb, yb, sig) = (ac::b64url_decode(x)?, ac::b64url_decode(y)?, ac::b64url_decode(sig_text)?);
    if xb.len() != 32 || yb.len() != 32 || sig.len() != 64 {
        return None;
    }
    let mut point = Vec::with_capacity(65);
    point.push(4u8);
    point.extend_from_slice(&xb);
    point.extend_from_slice(&yb);
    ring::signature::UnparsedPublicKey::new(&ring::signature::ECDSA_P256_SHA256_FIXED, point).verify(ac::device_message(email, ts).as_bytes(), &sig).ok()?;
    Some(base64::engine::general_purpose::URL_SAFE_NO_PAD.encode(Sha256::digest(ac::jwk_canon(x, y).as_bytes())))
}

fn shape_of(signals: &Value) -> Option<String> {
    let f = |k: &str| match signals.get(k) {
        Some(Value::String(t)) => t.clone(),
        Some(Value::Null) | None => String::new(),
        Some(other) => other.to_string(),
    };
    ac::shape_from(&f("ua"), &f("tz_offset_minutes"), &f("screen_bucket"), &f("language"))
}

/// Asks the vault whether this identity may sign up (E70 identity_signup_decide; the older identity_signup_check when only E66 to E69 are installed).
async fn identity_gate(id: &Identity) -> ac::Gate {
    if id.signals.is_empty() {
        return ac::Gate::Allow;
    }
    let read = |v: &Value| -> ac::Gate {
        ac::gate(Some((s(v, "decision"), v.get("reason").and_then(|x| x.as_str()), v.get("appealable").and_then(|x| x.as_bool()) != Some(false))), false)
    };
    match crate::sb_rpc("identity_signup_decide", json!({ "p_signals": id.signals, "p_domain": id.recovery_domain })).await {
        Ok(v) => read(&v),
        Err(raw) => {
            let (code, msg) = db_error(&raw);
            if !ac::not_installed(&code, &msg) {
                log_db("identity_signup_decide", &raw);
                return ac::gate(None, false);
            }
            match crate::sb_rpc("identity_signup_check", json!({ "p_signals": id.signals })).await {
                Ok(v) => read(&v),
                Err(raw2) => {
                    let (c2, m2) = db_error(&raw2);
                    ac::gate(None, ac::not_installed(&c2, &m2))
                }
            }
        }
    }
}

fn outbox_path() -> String {
    let p = crate::env_var("IDENTITY_OUTBOX_RUST");
    if p.is_empty() { "/var/lib/anexomail/identity-outbox-rust.jsonl".to_string() } else { p }
}

/// Hashes only, never raw values: a registration that could not be written is kept (mode 600) and written at the next sign-up.
fn outbox_add(account: &str, signals: &[Value]) {
    use std::io::Write;
    let path = outbox_path();
    if let Some(dir) = std::path::Path::new(&path).parent() {
        let _ = std::fs::create_dir_all(dir);
    }
    let mut opt = std::fs::OpenOptions::new();
    opt.create(true).append(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::OpenOptionsExt;
        opt.mode(0o600);
    }
    match opt.open(&path) {
        Ok(mut f) => {
            let _ = writeln!(f, "{}", json!({ "account": account, "signals": signals, "at": now() }));
        }
        Err(_) => eprintln!("acctx: the identity outbox could not be written"),
    }
}

enum Registered {
    Done { pending: bool },
    NotInstalled,
    Gone,
    Failed,
}

async fn identity_register_once(account: &str, signals: &[Value]) -> Registered {
    match crate::sb_rpc("identity_register_signals", json!({ "p_account": account, "p_signals": signals })).await {
        Ok(v) => Registered::Done { pending: v.get("pending").and_then(|x| x.as_bool()) == Some(true) },
        Err(raw) => {
            let (code, msg) = db_error(&raw);
            if ac::not_installed(&code, &msg) {
                Registered::NotInstalled
            } else if code == "23503" || msg.to_lowercase().contains("foreign key") {
                Registered::Gone
            } else {
                Registered::Failed
            }
        }
    }
}

/// Writes what the outbox holds (at most 20 lines per call). Lines that still fail stay; a vanished account is dropped.
async fn outbox_drain() {
    let path = outbox_path();
    let Ok(text) = std::fs::read_to_string(&path) else { return };
    let lines: Vec<&str> = text.lines().filter(|l| !l.trim().is_empty()).collect();
    if lines.is_empty() {
        return;
    }
    let mut left: Vec<String> = Vec::new();
    for (i, line) in lines.iter().enumerate() {
        if i >= 20 {
            left.push((*line).to_string());
            continue;
        }
        let Ok(v) = serde_json::from_str::<Value>(line) else { continue };
        let account = s(&v, "account").to_string();
        let signals = v.get("signals").and_then(|x| x.as_array()).cloned().unwrap_or_default();
        if !sc::is_uuid(&account) || signals.is_empty() {
            continue;
        }
        if let Registered::Failed | Registered::NotInstalled = identity_register_once(&account, &signals).await {
            left.push((*line).to_string());
        }
    }
    let tmp = format!("{path}.tmp");
    let body = if left.is_empty() { String::new() } else { format!("{}\n", left.join("\n")) };
    if std::fs::write(&tmp, body).is_ok() {
        #[cfg(unix)]
        {
            use std::os::unix::fs::PermissionsExt;
            let _ = std::fs::set_permissions(&tmp, std::fs::Permissions::from_mode(0o600));
        }
        let _ = std::fs::rename(&tmp, &path);
    }
}

// ---- the recovery inbox -------------------------------------------------------------------------------------------------------------------------------------

/// The same three writes as the old code: the recovery row, the account row, the security step. Only the hint is ever read back to a screen.
/// Err(true) = the database's wall (SQL E297): this address belongs to another account.
async fn save_recovery(uid: &str, kind: &str, email: &str) -> Result<(), bool> {
    let hint = ac::recovery_hint(email);
    let stamp = ac::iso_utc(now());
    let saved = crate::sb_upsert("account_recovery", "user_id", json!({ "user_id": uid, "kind": kind, "email": email, "hint": hint, "updated_at": stamp })).await;
    if let Err(raw) = &saved {
        if raw.contains("recovery_in_use") { return Err(true); }
        log_db("recovery save", raw);
        return Err(false);
    }
    let _ = crate::sb_patch(
        &format!("trial_accounts?user_id=eq.{uid}"),
        json!({ "recovery_set": true, "recovery_kind": kind, "recovery_hint": hint, "recovery_email": email, "updated_at": stamp }),
    )
    .await;
    let _ = crate::sb_rpc("trial_set_security", json!({ "_user_id": uid, "_passkey": false, "_recovery_kind": kind, "_recovery_hint": hint })).await;
    Ok(())
}

// ---- one person, one account, and his yes to the terms (SQL E297) ---------------------------------------------------------------------------------------------

/// Six digits from the random source of the server, every number equally likely.
fn six_digits() -> Option<String> {
    for _ in 0..16 {
        let n = u32::from_str_radix(random_hex32()?.get(..8)?, 16).ok()?;
        if n < 4_294_000_000 { return Some(format!("{:06}", n % 1_000_000)); }
    }
    None
}
/// The code leaves this process only inside the mail; the database keeps a keyed hash that also carries the address, so a code of one address is no code of another.
fn code_hash(addr_hmac: &str, code: &str) -> String {
    vc::hmac_hex("recovery_code", &format!("{addr_hmac}:{code}"), &vault_key()).unwrap_or_default()
}
fn code_mail(code: &str) -> String {
    format!("Your ANEXOMAIL code is {code}\r\n\r\nWrite it on the page that asked for it. It works for 15 minutes and only once.\r\n\r\nThis address was given as the recovery inbox of an ANEXOMAIL account. If that was not you, you can ignore this mail: without the code nothing happens. Nobody from ANEXOMAIL will ever ask you for it.\r\n")
}
fn one_words(code: &str) -> (StatusCode, &'static str) {
    match code {
        "please_agree" => (StatusCode::BAD_REQUEST, "Please read the terms and the privacy page and tick the box."),
        "policy_changed" => (StatusCode::CONFLICT, "Our terms have a newer version. Load the page again, then tick the box."),
        "device_in_use" => (StatusCode::CONFLICT, "This device already has an ANEXOMAIL account. Sign in with it. If you share this device with somebody else, write to resolved@anexomail.com and a person helps you."),
        "recovery_in_use" => (StatusCode::CONFLICT, "This recovery inbox already belongs to an ANEXOMAIL account. Sign in with that account, or use another inbox of your own."),
        "another_signup_is_running" => (StatusCode::CONFLICT, "A sign-up from this device is still running. Wait a few minutes and try again."),
        "wrong_code" => (StatusCode::BAD_REQUEST, "That code is not right. Look at the newest mail in your recovery inbox."),
        "code_is_over" => (StatusCode::BAD_REQUEST, "This code no longer works. Ask for a new one."),
        "too_many_codes" => (StatusCode::TOO_MANY_REQUESTS, "We have sent four codes to this inbox. Look in its spam folder, or try again in an hour."),
        _ => (StatusCode::SERVICE_UNAVAILABLE, "Sign-up is being prepared. Please try again in a few minutes."),
    }
}
fn one_fail(code: &str) -> Resp {
    let (st, words) = one_words(code);
    fail(st, if st == StatusCode::SERVICE_UNAVAILABLE { "signup_not_ready" } else { code }, words)
}
/// Before an account is made: his yes, one account for each person, and a recovery inbox he can really read. Ok = the number of this sign-up.
/// No answer of the database is no yes: then nobody signs up, and he reads that he should come back in a few minutes.
async fn one_ask(input: &Value, email: &str, recovery: &str, signals: &[Value], net: &str) -> Result<String, Resp> {
    let addr = signals.iter().find(|x| s(x, "kind") == "recovery").map(|x| s(x, "hmac").to_string()).unwrap_or_default();
    let code = code_of(input);
    let ask = json!({ "p": { "mail": email, "recovery": recovery, "signals": signals, "docs": input.get("agree").filter(|x| x.is_object() && x.to_string().len() <= 1000),
        "invite": s(input, "invite").chars().take(40).collect::<String>(), "code_h": if code.is_empty() { String::new() } else { code_hash(&addr, &code) } } });
    let v = crate::sb_rpc("one_ask297", ask).await.map_err(|raw| { log_db("one_ask297", &raw); one_fail("") })?;
    if v["ok"] == true { return Ok(s(&v, "claim").to_string()); }
    let why = s(&v, "error");
    if why != "code_needed" { return Err(one_fail(why)); }
    Err(send_code(&addr, recovery, net).await)
}
/// A new code goes to a recovery inbox; the answer is always a "not yet".
async fn send_code(addr: &str, recovery: &str, net: &str) -> Resp {
    match send_code_or(addr, recovery, net).await { Ok(()) => fail(StatusCode::CONFLICT, "code_needed", "We have sent a code of six digits to your recovery inbox. Write it here. Look in the spam folder too."), Err(r) => r }
}
async fn send_code_or(addr: &str, recovery: &str, net: &str) -> Result<(), Resp> {
    if !allow("recovery-code", net, 12, 3600) { return Err(fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many codes were asked for. Try again in an hour.")); }
    let Some(new) = six_digits() else { return Err(one_fail("")) };
    let kept = crate::sb_rpc("one_code_new297", json!({ "p_addr": addr, "p_code_h": code_hash(addr, &new) })).await.map_err(|raw| { log_db("one_code_new297", &raw); one_fail("") })?;
    if kept["ok"] != true { return Err(one_fail(s(&kept, "error"))); }
    if !system_mail(recovery, "Your ANEXOMAIL code", &code_mail(&new)).await {
        return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "code_not_sent", "We could not send the code to this inbox. Check the address and try again."));
    }
    Ok(())
}
fn code_of(input: &Value) -> String {
    if input.get("new_code").and_then(|x| x.as_bool()) == Some(true) { return String::new(); }
    s(input, "recovery_code").chars().filter(|c| c.is_ascii_digit()).take(7).collect()
}
/// The account exists: his agreement is stamped and the sign-up is closed. A lost answer is asked again, and the next sign-in finishes what is left.
async fn one_done(claim: &str, uid: &str) {
    for w in [0u64, 300, 1500] {
        tokio::time::sleep(std::time::Duration::from_millis(w)).await;
        match crate::sb_rpc("one_done297", json!({ "p_claim": claim, "p_user": uid })).await {
            Ok(_) => return,
            Err(raw) => log_db("one_done297", &raw),
        }
    }
}
async fn one_free(claim: &str) { let _ = crate::sb_rpc("one_free297", json!({ "p_claim": claim })).await; }

// ---- BEFORE sign-in -----------------------------------------------------------------------------------------------------------------------------------------

/// His 1 Jan 2027 05:23 word: no account without a payment, not even a trial one. A paid visit or an invitation of a company opens this door (SQL E298);
/// no answer of the database is no yes. A database without E298 knows no such rule.
async fn plan_first(input: &Value, email: &str) -> Result<(), Resp> {
    let key = s(input, "start_key");
    let k = if crate::startx_core::key_ok(key) { sha256_hex(key) } else { String::new() };
    let invite: String = s(input, "invite").chars().take(40).collect();
    match crate::sb_rpc("first_may298", json!({ "k256": k, "p_mail": email, "p_invite": invite })).await {
        Ok(v) if v["ok"] == true => Ok(()),
        Ok(v) => Err(match s(&v, "error") {
            "payment_being_checked" => fail(StatusCode::CONFLICT, "payment_being_checked", "Your payment is being checked. It is safe. Please try again in a minute."),
            "plan_has_an_account" => fail(StatusCode::CONFLICT, "plan_has_an_account", "This plan already has its account. Please sign in with your passkey."),
            _ => fail(StatusCode::CONFLICT, "plan_first", "Please choose your plan first. Your account is made after the payment."),
        }),
        Err(raw) if raw.contains("PGRST202") || raw.contains("42883") => Ok(()),
        Err(raw) => { log_db("first_may298", &raw); Err(one_fail("")) }
    }
}
/// Before he pays: does this device already carry an account? (SQL E298 first_known298 over the keyed device hash of the vault.) No answer = not known; the sign-up asks again.
pub(crate) async fn device_has_account(proof: &Value, email: &str) -> bool {
    let Some(d) = device_key_of(proof, email, now()) else { return false };
    let sig = identity_signals("", "", Some(&d), None, None, &Value::Null, &vault_key());
    matches!(crate::sb_rpc("first_known298", json!({ "p_signals": sig })).await, Ok(Value::Bool(true)))
}

async fn signup(input: &Value, h: &HeaderMap) -> Resp {
    let ip = caller_ip(h);
    if !allow("signup", ip.as_deref().unwrap_or("local"), 10, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many sign-up attempts. Try again in a few minutes.");
    }
    let email = lc::anexomail_identity(s(input, "email"));
    let password = s(input, "password");
    let legal = ac::clean_name(if s(input, "legal_name").is_empty() { s(input, "name") } else { s(input, "legal_name") });
    let display = ac::clean_name(s(input, "display_name")).or_else(|| legal.clone());
    if email.is_empty() {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Enter a valid email address.");
    }
    if lg::is_founder_address(&email).await {
        return fail(StatusCode::FORBIDDEN, "founder_portal_only", lc::FOUNDER_MESSAGE);
    }
    let (Some(legal), Some(display)) = (legal, display) else {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Name and display name are required.");
    };
    if !ac::new_password_ok(password) {
        return fail(StatusCode::BAD_REQUEST, "bad_request", ac::PASSWORD_RULE);
    }
    // the country is a part of the account from its first second (1 Jan 2027): before, it was only sent after the first sign-in, so a made-up browser had none
    let (country, zone) = (s(input, "country_iso2").trim().to_ascii_uppercase(), s(input, "zone"));
    if let Some(b) = crate::signx_core::closed_visitor(&country, zone, &email).or_else(|| crate::signx_core::closed_visitor("", "", s(input, "recovery_email"))) {
        crate::signx_glue::closed_note("signup", b);
        return fail(StatusCode::FORBIDDEN, "country_not_available", "ANEXOMAIL is not available in your country.");
    }
    if !crate::signx_core::country_shape_ok(&country) {
        return fail(StatusCode::BAD_REQUEST, "bad_country", "Choose your country from the list.");
    }
    let avatar = match input.get("avatar_url").and_then(|x| x.as_str()).map(str::trim).filter(|v| !v.is_empty()) {
        Some(v) if ac::avatar_ok(v) => Some(v.to_string()),
        Some(_) => return fail(StatusCode::BAD_REQUEST, "bad_request", "Use a https photo link or a small jpg/png (under 130 KB)."),
        None => None,
    };
    let work_role = ac::clean_name(s(input, "work_role"));
    let preferences = input.get("preferences").filter(|p| p.is_object() && p.to_string().len() <= 4000).cloned().unwrap_or_else(|| json!({}));
    let signals_in = input.get("signals").filter(|p| p.is_object() && p.to_string().len() <= 4000).cloned().unwrap_or_else(|| json!({}));

    let family = matches!(crate::sb_select(&format!("family_accounts?select=email&email=eq.{}&limit=1", lg::enc(&email))).await, Ok(Value::Array(a)) if !a.is_empty());
    let recovery_kind = s(input, "recovery_kind").trim().to_lowercase();
    let recovery_email = s(input, "recovery_email").trim().to_lowercase();
    if recovery_kind == "phone" {
        return fail(StatusCode::BAD_REQUEST, "bad_request", ac::RECOVERY_SMS);
    }
    let mut identity: Option<Identity> = None;
    let mut hold = false;
    if !family {
        if !ac::recovery_kind_ok(&recovery_kind) || !ac::email_ok(&recovery_email) {
            return fail(StatusCode::BAD_REQUEST, "bad_request", ac::RECOVERY_NEEDED);
        }
        if recovery_email == email {
            return fail(StatusCode::BAD_REQUEST, "bad_request", ac::RECOVERY_SAME);
        }
        let key = vault_key();
        match crate::sb_rpc("signup_device_gate", json!({ "_signals": signals_in, "_key": key })).await {
            Ok(g) if g.get("ok").and_then(|x| x.as_bool()) == Some(false) => {
                return fail(StatusCode::FORBIDDEN, "device_blocked", "This device cannot create an account.");
            }
            Ok(_) => {}
            Err(raw) => {
                log_db("signup_device_gate", &raw);
                return busy();
            }
        }
        outbox_drain().await;
        let device_key = device_key_of(input.get("device_proof").unwrap_or(&Value::Null), &email, now());
        let shape = shape_of(&signals_in);
        let id = Identity {
            signals: identity_signals(&email, &recovery_email, device_key.as_deref(), shape.as_deref(), ip.as_deref(), input.get("fingerprint").unwrap_or(&Value::Null), &key),
            recovery_domain: recovery_email.split('@').nth(1).map(|d| d.trim().to_lowercase()).filter(|d| !d.is_empty()),
        };
        match identity_gate(&id).await {
            ac::Gate::Disposable => return fail(StatusCode::BAD_REQUEST, "disposable_email", ac::DISPOSABLE_MESSAGE),
            ac::Gate::Deny { appealable } => {
                return (StatusCode::FORBIDDEN, axum::Json(json!({ "error": { "code": "identity_blocked", "message": ac::IDENTITY_BLOCKED, "appealable": appealable } }))).into_response();
            }
            ac::Gate::Closed => return fail(StatusCode::SERVICE_UNAVAILABLE, "identity_unavailable", ac::IDENTITY_UNAVAILABLE),
            ac::Gate::Hold => hold = true,
            ac::Gate::Allow => {}
        }
        identity = Some(id);
    }
    if let Err(no) = plan_first(input, &email).await { return no; }
    let net = crate::signx_core::net_key(ip.as_deref().unwrap_or("local"));
    let claim = match one_ask(input, &email, &recovery_email, identity.as_ref().map(|i| i.signals.as_slice()).unwrap_or(&[]), &net).await {
        Ok(c) => c,
        Err(resp) => return resp,
    };

    let redirect = lg::enc(&format!("{}/auth/callback", app_url()));
    let made = gotrue(
        reqwest::Method::POST,
        &format!("signup?redirect_to={redirect}"),
        None,
        false,
        Some(json!({ "email": email, "password": password, "data": { "name": legal, "display_name": display, "work_role": work_role } })),
    )
    .await;
    let j = match made {
        Ok((st, j)) if (200..300).contains(&st) => j,
        Ok((st, j)) => {
            one_free(&claim).await;
            let (code, msg) = gotrue_error(&j);
            return match ac::classify_signup(st, &code, &msg) {
                ac::SignupFail::Taken => fail(StatusCode::CONFLICT, "address_taken", ac::TAKEN_MESSAGE),
                ac::SignupFail::WeakPassword => fail(StatusCode::BAD_REQUEST, "bad_request", ac::PASSWORD_RULE),
                ac::SignupFail::Pending => fail(StatusCode::FORBIDDEN, "account_pending", lc::PENDING_MESSAGE),
                ac::SignupFail::Busy => busy(),
                ac::SignupFail::Refused => fail(StatusCode::BAD_REQUEST, "signup_refused", ac::REFUSED_MESSAGE),
            };
        }
        Err(()) => return busy(),
    };
    // with a session the auth service answers { access_token, ..., user }, without one (confirmation needed) it answers the user itself
    let token = s(&j, "access_token").to_string();
    let user = if token.is_empty() { &j } else { j.get("user").unwrap_or(&Value::Null) };
    let uid = s(user, "id").to_string();
    if !sc::is_uuid(&uid) {
        return busy();
    }
    // an address that already exists and waits for confirmation comes back with no identity: nothing is written for it
    if token.is_empty() && user.get("identities").and_then(|x| x.as_array()).map(|a| a.is_empty()).unwrap_or(false) {
        one_free(&claim).await;
        return fail(StatusCode::CONFLICT, "address_taken", ac::TAKEN_MESSAGE);
    }

    let profile = crate::sb_upsert(
        "account_profiles",
        "user_id",
        json!({ "user_id": uid, "email": email, "legal_name": legal, "display_name": display, "avatar_url": avatar, "work_role": work_role, "preferences": preferences, "country_iso2": country }),
    )
    .await;
    if let Err(raw) = profile {
        if crate::signx_glue::closed_word(&raw) { return fail(StatusCode::FORBIDDEN, "country_not_available", "ANEXOMAIL is not available in your country."); }
        log_db("profile save", &raw);
        return fail(StatusCode::INTERNAL_SERVER_ERROR, "profile_save_failed", "We could not save your profile. Try again.");
    }
    let _ = crate::sb_upsert("user_roles", "user_id,role", json!({ "user_id": uid, "role": "user" })).await;
    // the plumbing row of the account, state pending_plan: no countdown and no plan label until a real plan exists
    if let Err(raw) = crate::sb_rpc("ensure_trial_account_row", json!({ "_user_id": uid, "_social_email": email, "_provider": "email" })).await {
        log_db("ensure_trial_account_row", &raw);
    }
    if !family {
        let _ = save_recovery(&uid, &recovery_kind, &recovery_email).await;
        if let Err(raw) = crate::sb_rpc("device_vault_register", json!({ "_user": uid, "_signals": signals_in, "_key": vault_key() })).await {
            log_db("device_vault_register", &raw);
        }
        if let Some(id) = &identity {
            let (pending, deferred) = match identity_register_once(&uid, &id.signals).await {
                Registered::Done { pending } => (pending, false),
                Registered::NotInstalled | Registered::Gone => (false, false),
                Registered::Failed => {
                    outbox_add(&uid, &id.signals);
                    (false, true)
                }
            };
            one_done(&claim, &uid).await;
            // HOLD: the account exists but a person decides. No token, no session row, nothing that says why.
            if pending || (hold && deferred) {
                if !token.is_empty() {
                    lg::auth_logout(&token).await;
                }
                return crate::ok(json!({ "pending_approval": true, "code": "account_pending", "message": ac::PENDING_MESSAGE })).into_response();
            }
        }
    } else {
        one_done(&claim, &uid).await;
    }
    let sid = sc::token_sid(&token);
    ledger(&uid, "signup", sid.as_deref(), json!({ "family": family })).await;
    if token.is_empty() {
        return crate::ok(json!({ "confirmation_required": true })).into_response();
    }
    lg::touch(&uid, &token, h).await;
    let refresh = s(&j, "refresh_token");
    let answer = crate::ok(json!({
        "token": token,
        "refresh_token": if refresh.is_empty() { Value::Null } else { json!(refresh) },
        "expires_at": j.get("expires_at").filter(|x| x.is_number()).cloned().unwrap_or(Value::Null),
        "confirmation_required": false, "family": family, "needs_passkey": !family, "needs_recovery": !family
    }))
    .into_response();
    crate::dbscx_glue::offer(answer, &token)
}

async fn signup_appeal(input: &Value, h: &HeaderMap) -> Resp {
    let ip = caller_ip(h);
    if !allow("appeal", ip.as_deref().unwrap_or("local"), 5, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many requests. Try again in a few minutes.");
    }
    let email = lc::anexomail_identity(s(input, "email"));
    let recovery = s(input, "recovery_email").trim().to_lowercase();
    let contact = {
        let c = s(input, "contact").trim().to_lowercase();
        if c.is_empty() { recovery.clone() } else { c }
    };
    let statement = s(input, "statement").trim().to_string();
    if !ac::email_ok(&contact) {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Add an email where we can reach you.");
    }
    let n = statement.chars().count();
    if n < 20 {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Tell us in at least 20 characters what happened.");
    }
    if n > 20_000 {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "A review request can be up to 20,000 characters.");
    }
    let signals_in = input.get("signals").filter(|p| p.is_object() && p.to_string().len() <= 4000).cloned().unwrap_or_else(|| json!({}));
    let device_key = device_key_of(input.get("device_proof").unwrap_or(&Value::Null), &email, now());
    let opened = crate::sb_rpc(
        "identity_signup_appeal_open",
        json!({ "p_contact": contact, "p_statement": statement, "p_email": email, "p_recovery": if recovery.is_empty() { Value::Null } else { json!(recovery) },
            "p_device_key": device_key, "p_shape": shape_of(&signals_in), "p_network": ip, "p_key": vault_key() }),
    )
    .await;
    match opened {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(json!({ "ok": true })).into_response(),
        Ok(v) => {
            let code = s(&v, "error").to_string();
            let msg = match code.as_str() {
                "appeal_already_open" => "Your review request is already with us.",
                "not_appealable" => "This decision cannot be reviewed.",
                "nothing_to_appeal" => "We found nothing to review with these details. For an account on hold, write the recovery address of that account.",
                _ => "We could not open the request.",
            };
            fail(StatusCode::CONFLICT, if code.is_empty() { "appeal_refused" } else { &code }, msg)
        }
        Err(raw) => {
            log_db("identity_signup_appeal_open", &raw);
            fail(StatusCode::INTERNAL_SERVER_ERROR, "appeal_unavailable", "We could not open the request.")
        }
    }
}

/// The work behind "forgot password". It runs AFTER the answer has gone out, so the answer and its timing say nothing about any account.
async fn forgot_work(email: String) {
    let uid = match crate::sb_rpc("auth_user_id_by_email", json!({ "_email": email })).await {
        Ok(Value::String(u)) if sc::is_uuid(&u) => u,
        _ => return,
    };
    let mut target = email.clone();
    let mut sent_to = "account";
    if let Ok(Value::Array(a)) = crate::sb_select(&format!("account_recovery?select=email&user_id=eq.{uid}&limit=1")).await {
        if let Some(rec) = a.first().and_then(|r| r.get("email")).and_then(|x| x.as_str()).filter(|e| ac::email_ok(e)) {
            target = rec.to_string();
            sent_to = "recovery";
        }
    }
    if let Ok(rate) = crate::sb_rpc("password_reset_rate_ok", json!({ "_user_id": uid })).await {
        if rate.get("ok").and_then(|x| x.as_bool()) == Some(false) {
            return;
        }
    }
    let Some(token) = random_hex32() else { return };
    let stored = crate::sb_insert("account_recovery_tokens", json!({ "token_hash": sha256_hex(&token), "user_id": uid, "expires_at": ac::iso_utc(now() + 15 * 60) })).await;
    if let Err(raw) = stored {
        log_db("reset token save", &raw);
        return;
    }
    let link = format!("{}/auth?mode=reset&recovery={}", app_url(), token);
    let mailed = system_mail(&target, ac::RESET_SUBJECT, &ac::reset_mail_text(&link)).await;
    ledger(&uid, "reset.asked", None, json!({ "sent_to": sent_to, "mailed": mailed })).await;
}

async fn forgot(input: &Value, h: &HeaderMap) -> Resp {
    // S5 TWO-ID: a company sign-in name resolves to its account (SQL E242); a company address that is no sign-in name gets the SAME answer and no mail
    let email = match lg::sign_in_identity(s(input, "email")).await {
        lc::Identity::Email(e) => e,
        lc::Identity::NoSuchName => return crate::ok(json!({ "ok": true, "sent_to": "recovery" })).into_response(),
        lc::Identity::Empty => return fail(StatusCode::BAD_REQUEST, "bad_request", "Enter a valid email address."),
    };
    let ip = caller_ip(h).unwrap_or_else(|| "local".into());
    if allow("forgot", &ip, 5, 600) && allow("forgot-name", &email, 3, 600) {
        tokio::spawn(forgot_work(email));
    }
    // always the same words: whether the account exists, has a recovery inbox or asked too often is never told
    crate::ok(json!({ "ok": true, "sent_to": "recovery" })).into_response()
}

async fn reset(input: &Value, h: &HeaderMap) -> Resp {
    let ip = caller_ip(h).unwrap_or_else(|| "local".into());
    if !allow("reset", &ip, 10, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many attempts. Try again in a few minutes.");
    }
    let password = s(input, "password");
    if !ac::new_password_ok(password) {
        return fail(StatusCode::BAD_REQUEST, "bad_request", ac::PASSWORD_RULE);
    }
    let recovery = {
        let r = s(input, "recovery");
        if r.is_empty() { s(input, "recovery_token") } else { r }
    };
    let access = s(input, "access_token");
    let uid = if !recovery.is_empty() {
        if !ac::reset_token_ok(recovery) {
            return fail(StatusCode::UNAUTHORIZED, "reset_invalid", ac::RESET_INVALID);
        }
        // one statement in the database checks the link and claims it, so two requests with the same link can not both pass
        match crate::sb_rpc("consume_password_reset_token", json!({ "_token_hash": sha256_hex(recovery) })).await {
            Ok(v) if v.get("ok").and_then(|x| x.as_bool()) != Some(false) && sc::is_uuid(s(&v, "user_id")) => s(&v, "user_id").to_string(),
            Ok(_) => return fail(StatusCode::UNAUTHORIZED, "reset_invalid", ac::RESET_INVALID),
            Err(raw) => {
                log_db("consume_password_reset_token", &raw);
                return busy();
            }
        }
    } else if lc::password_ok(access) && access.bytes().all(|b| b.is_ascii_graphic()) && access.len() <= 4096 {
        match gotrue(reqwest::Method::GET, "user", Some(access), false, None).await {
            Ok((st, u)) if (200..300).contains(&st) && sc::is_uuid(s(&u, "id")) => s(&u, "id").to_string(),
            Ok((st, _)) if st == 429 || st >= 500 => return busy(),
            Ok(_) => return fail(StatusCode::UNAUTHORIZED, "reset_invalid", ac::RESET_INVALID),
            Err(()) => return busy(),
        }
    } else {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "A valid reset link and strong password are required.");
    };
    if let Err(st) = set_password(&uid, password).await {
        return if st == 0 || st == 429 || st >= 500 { busy() } else { fail(StatusCode::BAD_REQUEST, "password_refused", ac::PASSWORD_RULE) };
    }
    // a reset means the old password may be known to someone else: every sign-in session of the account ends, and the reset is a ledger line
    let ended = end_other_sessions(&uid, None, "password.reset").await;
    // E269 (L3): for a passkey account a reset by email is a recovery: old passkeys and device keys revoked, signed alert mailed, company audit line,
    // 24-hour cooldown. A refused recovery (too many today) does not undo the new password; it is answered after it.
    let mut recovery = Value::Null;
    if lc::passkey_only(lg::signin_mode(&uid, "").await.as_deref()) {
        match lg::open_recovery(&uid, None, "reset", caller_ip(h)).await {
            Ok(Some(state)) => recovery = state,
            Ok(None) => {}
            Err(resp) => return resp,
        }
    }
    crate::ok(json!({ "ok": true, "signed_out_everywhere": ended.is_some(), "recovery": recovery })).into_response()
}

async fn link_send(input: &Value, h: &HeaderMap) -> Resp {
    // S5 TWO-ID: the sign-in link of a company name goes to the SAME account (its own inbox); an unknown company address gets the same answer and no mail
    let email = match lg::sign_in_identity(s(input, "email")).await {
        lc::Identity::Email(e) => e,
        lc::Identity::NoSuchName => return crate::ok(json!({ "ok": true })).into_response(),
        lc::Identity::Empty => return fail(StatusCode::BAD_REQUEST, "bad_request", "Enter a valid email address."),
    };
    let ip = caller_ip(h).unwrap_or_else(|| "local".into());
    if allow("link", &ip, 5, 600) && allow("link-name", &email, 3, 600) {
        // the return address is always this site's own callback; whatever the request says about it is ignored
        let redirect = lg::enc(&format!("{}/auth/callback", app_url()));
        tokio::spawn(async move {
            // his 1 Jan 2027 word: an account that lives with its passkey is recovered with the password AND the link together, so no link alone goes out for it
            if let Ok(Value::String(u)) = crate::sb_rpc("auth_user_id_by_email", json!({ "_email": email })).await {
                if sc::is_uuid(&u) && lc::passkey_only(lg::signin_mode(&u, &email).await.as_deref()) { return; }
            }
            let _ = gotrue(reqwest::Method::POST, &format!("otp?redirect_to={redirect}"), None, false, Some(json!({ "email": email, "create_user": false }))).await;
        });
    }
    crate::ok(json!({ "ok": true })).into_response()
}

/// Neither a sign-in link nor a social sign-in opens an account that lives with its passkey: the session just made ends, and he is shown the one road.
async fn no_link_alone(j: &Value, email: &str) -> Option<Resp> {
    let uid = j.get("user").map(|u| s(u, "id")).unwrap_or("");
    if !lc::passkey_only(lg::signin_mode(uid, email).await.as_deref()) { return None; }
    lg::auth_logout(s(j, "access_token")).await;
    Some(fail(StatusCode::FORBIDDEN, "passkey_only", lc::PASSKEY_ONLY_MESSAGE))
}

async fn link_verify(input: &Value, h: &HeaderMap) -> Resp {
    let ip = caller_ip(h).unwrap_or_else(|| "local".into());
    if !allow("link-verify", &ip, 20, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many attempts. Try again in a few minutes.");
    }
    let token = s(input, "token").trim();
    if !ac::link_token_ok(token) {
        return fail(StatusCode::BAD_REQUEST, "verification_code_required", "This link is missing its verification token.");
    }
    let mut last: Option<(u16, Value)> = None;
    for kind in ["magiclink", "email"] {
        match gotrue(reqwest::Method::POST, "verify", None, false, Some(json!({ "type": kind, "token_hash": token }))).await {
            Ok((st, j)) if (200..300).contains(&st) && !s(&j, "access_token").is_empty() => {
                let email = j.get("user").map(|u| s(u, "email")).unwrap_or("").to_lowercase();
                if email.is_empty() || lg::is_founder_address(&email).await {
                    lg::auth_logout(s(&j, "access_token")).await;
                    return fail(StatusCode::FORBIDDEN, "founder_portal_only", lc::FOUNDER_MESSAGE);
                }
                if let Some(no) = no_link_alone(&j, &email).await { return no; } // a link of before this rule
                return lg::finish(&j, &email, h).await;
            }
            Ok(other) => last = Some(other),
            Err(()) => return busy(),
        }
    }
    let (st, j) = last.unwrap_or((0, Value::Null));
    let (code, msg) = gotrue_error(&j);
    match lc::classify(st, &code, &msg) {
        lc::AuthFail::Pending => fail(StatusCode::FORBIDDEN, "account_pending", lc::PENDING_MESSAGE),
        lc::AuthFail::Unavailable => busy(),
        lc::AuthFail::Credentials => fail(StatusCode::UNAUTHORIZED, "verification_failed", "This sign-in link is not valid any more. Ask for a new one."),
    }
}

/// auth.oauth.callback (his 16 Dec 2026 05:45 word, the Basic Bun endpoint /api/auth/oauth/callback goes to Rule 52): the PKCE code of /auth/callback?code=...
/// becomes a session ONLY through the auth service's own pkce grant with the browser's own verifier; then the common end of every sign-in (loginx finish:
/// device named on its ONE session row, DBSC offer, the same session body). A founder address is refused (founder portal only). Signed door: the answer
/// carries Ed25519 AND ML-DSA-65 over the browser's nonce (SIGNED_EXACT_S2). Brake: 20 tries per address in ten minutes.
async fn oauth_callback(input: &Value, h: &HeaderMap) -> Resp {
    let ip = caller_ip(h).unwrap_or_else(|| "local".into());
    if !allow("oauth-callback", &ip, 20, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many attempts. Try again in a few minutes.");
    }
    let code = s(input, "code").trim();
    if code.is_empty() {
        return fail(StatusCode::BAD_REQUEST, "verification_code_required", "This link is missing its verification token.");
    }
    let verifier = s(input, "code_verifier").trim();
    if !ac::pkce_code_ok(code) || !ac::pkce_verifier_ok(verifier) {
        return fail(StatusCode::UNAUTHORIZED, "verification_failed", "This sign-in link is not valid any more. Ask for a new one.");
    }
    match gotrue(reqwest::Method::POST, "token?grant_type=pkce", None, false, Some(json!({ "auth_code": code, "code_verifier": verifier }))).await {
        Ok((st, j)) if (200..300).contains(&st) && !s(&j, "access_token").is_empty() => {
            let email = j.get("user").map(|u| s(u, "email")).unwrap_or("").to_lowercase();
            if email.is_empty() || lg::is_founder_address(&email).await {
                lg::auth_logout(s(&j, "access_token")).await;
                return fail(StatusCode::FORBIDDEN, "founder_portal_only", lc::FOUNDER_MESSAGE);
            }
            if let Some(no) = no_link_alone(&j, &email).await { return no; }
            // E269 (L2): for a passkey account a social sign-in is a recovery road, never a quiet daily door
            lg::finish_road(&j, &email, h, lg::Road::Check("oauth")).await
        }
        Ok((st, j)) => {
            let (code, msg) = gotrue_error(&j);
            match lc::classify(st, &code, &msg) {
                lc::AuthFail::Pending => fail(StatusCode::FORBIDDEN, "account_pending", lc::PENDING_MESSAGE),
                lc::AuthFail::Unavailable => busy(),
                lc::AuthFail::Credentials => fail(StatusCode::UNAUTHORIZED, "verification_failed", "This sign-in link is not valid any more. Ask for a new one."),
            }
        }
        Err(()) => busy(),
    }
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    match proc {
        "auth.signup" => signup(input, headers).await,
        "auth.signup.appeal" => signup_appeal(input, headers).await,
        "auth.forgot" => forgot(input, headers).await,
        "auth.reset" => reset(input, headers).await,
        "auth.link.send" => link_send(input, headers).await,
        "auth.link.verify" => link_verify(input, headers).await,
        "auth.oauth.callback" => oauth_callback(input, headers).await,
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}

// ---- AFTER sign-in (me.*) -----------------------------------------------------------------------------------------------------------------------------------

async fn password_change(uid: &str, email: &str, sid: Option<&str>, input: &Value) -> Resp {
    let current = s(input, "current_password");
    let new = s(input, "new_password");
    if !ac::new_password_ok(new) {
        return fail(StatusCode::BAD_REQUEST, "bad_request", ac::PASSWORD_RULE);
    }
    let Some(sid) = sid else {
        return fail(StatusCode::CONFLICT, "sign_in_again", "Sign in again, then change your password.");
    };
    // Review fix O-71 (17 Dec 2026): a change signs every other device out, which would make an untrusted device trusted. Unknown trust changes nothing.
    if let Some((false, _)) = crate::sessx_glue::session_trust(uid, email, sid).await {
        return fail(StatusCode::FORBIDDEN, "device_not_trusted", crate::sessx_core::NOT_TRUSTED_PASSWORD_MESSAGE);
    }
    if !lc::password_ok(current) {
        return fail(StatusCode::UNAUTHORIZED, "current_password_wrong", ac::CURRENT_WRONG);
    }
    if !allow("pw-change", uid, 5, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many attempts. Try again in a few minutes.");
    }
    // the current password is proven at the auth service; the session that proof opens is one of the "other" sessions and ends with them below
    match lg::token_grant("password", json!({ "email": email, "password": current })).await {
        Ok(_) => {}
        Err((st, code, msg)) => {
            return match lc::classify(st, &code, &msg) {
                lc::AuthFail::Unavailable => busy(),
                _ => fail(StatusCode::UNAUTHORIZED, "current_password_wrong", ac::CURRENT_WRONG),
            };
        }
    }
    if let Err(st) = set_password(uid, new).await {
        let _ = end_other_sessions(uid, Some(sid), "password.change").await;
        return if st == 0 || st == 429 || st >= 500 { busy() } else { fail(StatusCode::BAD_REQUEST, "password_refused", ac::PASSWORD_RULE) };
    }
    let ended = end_other_sessions(uid, Some(sid), "password.change").await;
    crate::ok(json!({ "ok": true, "other_devices_signed_out": ended.is_some() })).into_response()
}

async fn profile_update(uid: &str, sid: Option<&str>, input: &Value) -> Resp {
    let mut patch = serde_json::Map::new();
    let mut fields: Vec<&str> = Vec::new();
    let display = s(input, "display_name").trim();
    if !display.is_empty() {
        match ac::clean_name(display) {
            Some(d) if d.chars().count() >= 2 => {
                patch.insert("display_name".into(), json!(d));
                fields.push("display_name");
            }
            _ => return fail(StatusCode::BAD_REQUEST, "bad_request", "Display name is too short."),
        }
    }
    match input.get("avatar_url") {
        Some(Value::Null) => {
            patch.insert("avatar_url".into(), Value::Null);
            fields.push("photo");
        }
        Some(Value::String(v)) if v.trim().is_empty() => {
            patch.insert("avatar_url".into(), Value::Null);
            fields.push("photo");
        }
        Some(Value::String(v)) => {
            if !ac::avatar_ok(v.trim()) {
                return fail(StatusCode::BAD_REQUEST, "bad_request", "Use a https photo link or a small jpg/png (under 130 KB).");
            }
            patch.insert("avatar_url".into(), json!(v.trim()));
            fields.push("photo");
        }
        _ => {}
    }
    patch.insert("updated_at".into(), json!(ac::iso_utc(now())));
    if let Err(raw) = crate::sb_patch(&format!("account_profiles?user_id=eq.{uid}"), Value::Object(patch)).await {
        log_db("profile update", &raw);
        return fail(StatusCode::INTERNAL_SERVER_ERROR, "profile_update_failed", "We could not save your profile. Try again.");
    }
    if !fields.is_empty() {
        ledger(uid, "profile.update", sid, json!({ "fields": fields })).await;
    }
    crate::ok(json!({ "ok": true })).into_response()
}

async fn onboarding_complete(uid: &str) -> Resp {
    match crate::sb_patch(&format!("account_profiles?user_id=eq.{uid}"), json!({ "onboarded": true, "updated_at": ac::iso_utc(now()) })).await {
        Ok(_) => crate::ok(json!({ "ok": true })).into_response(),
        Err(raw) => {
            log_db("onboarding update", &raw);
            fail(StatusCode::INTERNAL_SERVER_ERROR, "onboarding_update_failed", "We could not save this step. Try again.")
        }
    }
}

async fn recovery_get(uid: &str) -> Resp {
    match crate::sb_select(&format!("account_recovery?select=kind,hint,updated_at&user_id=eq.{uid}&limit=1")).await {
        Ok(v) => {
            let row = v.as_array().and_then(|a| a.first());
            crate::ok(json!({
                "set": row.is_some(),
                "kind": row.and_then(|r| r.get("kind")).cloned().unwrap_or(Value::Null),
                "hint": row.and_then(|r| r.get("hint")).cloned().unwrap_or(Value::Null),
                "sms": false,
                "sms_note": "Email recovery is live. SMS recovery is not wired yet."
            }))
            .into_response()
        }
        Err(raw) => {
            log_db("recovery read", &raw);
            fail(StatusCode::INTERNAL_SERVER_ERROR, "recovery_read_failed", "We could not read your recovery settings. Try again.")
        }
    }
}

async fn recovery_set(uid: &str, email: &str, sid: Option<&str>, input: &Value) -> Resp {
    let kind = s(input, "kind").trim().to_lowercase();
    let inbox = s(input, "email").trim().to_lowercase();
    if kind == "phone" {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Email recovery is live. SMS recovery is not — use Gmail, Apple, Outlook or another email.");
    }
    if !ac::recovery_kind_ok(&kind) || !ac::email_ok(&inbox) {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Choose a recovery inbox you can open.");
    }
    if inbox == email.to_lowercase() {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "Recovery must be a different inbox than this login.");
    }
    if !allow("recovery-set", uid, 10, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_attempts", "Too many changes. Try again in a few minutes.");
    }
    // the new inbox is proved with a code before it is written (SQL E297): nobody writes down the address of a stranger
    let addr = vc::canon_email(&inbox).and_then(|c| vc::hmac_hex("recovery", &c, &vault_key())).unwrap_or_default();
    let code = code_of(input);
    let v = match crate::sb_rpc("one_move297", json!({ "p_user": uid, "p_addr": addr, "p_recovery": inbox, "p_code_h": if code.is_empty() { String::new() } else { code_hash(&addr, &code) } })).await {
        Ok(v) => v,
        Err(raw) => { log_db("one_move297", &raw); return fail(StatusCode::SERVICE_UNAVAILABLE, "recovery_save_failed", "We could not save your recovery inbox. Try again in a few minutes."); }
    };
    if v["ok"] != true {
        return match s(&v, "error") { "code_needed" => send_code(&addr, &inbox, uid).await, "recovery_in_use" => fail(StatusCode::CONFLICT, "recovery_in_use", "This recovery inbox cannot be used. Choose another one."), why => one_fail(why) };
    }
    if let Err(in_use) = save_recovery(uid, &kind, &inbox).await {
        if in_use { return fail(StatusCode::CONFLICT, "recovery_in_use", "This recovery inbox cannot be used. Choose another one."); }
        return fail(StatusCode::INTERNAL_SERVER_ERROR, "recovery_save_failed", "We could not save your recovery inbox. Try again.");
    }
    ledger(uid, "recovery.set", sid, json!({ "kind": kind })).await;
    crate::ok(json!({ "ok": true, "hint": ac::recovery_hint(&inbox) })).into_response()
}

async fn address_claim(uid: &str, sid: Option<&str>, input: &Value) -> Resp {
    let handle = s(input, "username").trim().to_lowercase();
    if !ac::handle_ok(&handle) {
        return fail(StatusCode::CONFLICT, "invalid_handle", "That name can not be used. Use 3 to 30 letters, digits, dots or dashes.");
    }
    match crate::sb_rpc("trial_claim_address", json!({ "_user_id": uid, "_handle": handle })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) != Some(false) => {
            let address = v.get("address").and_then(|x| x.as_str()).map(str::to_string).unwrap_or_else(|| format!("{handle}@anexomail.com"));
            ledger(uid, "address.claim", sid, json!({})).await;
            crate::ok(json!({ "address": address })).into_response()
        }
        Ok(v) => {
            let reason = s(&v, "reason");
            fail(StatusCode::CONFLICT, if reason.is_empty() { "address_unavailable" } else { reason }, "That ANEXOMAIL name is not available. Pick another name.")
        }
        Err(raw) => {
            log_db("trial_claim_address", &raw);
            fail(StatusCode::CONFLICT, "address_unavailable", "That ANEXOMAIL name is not available. Pick another name.")
        }
    }
}

// ---- S5 TWO-ID: the second sign-in name (SQL E242). Every rule lives in the database doors; this code only carries the answer and its plain words. ----------

fn signin_name_refusal(v: &Value) -> Resp {
    let reason = s(v, "reason");
    let words = s(v, "words");
    let status = StatusCode::from_u16(ac::signin_name_status(reason)).unwrap_or(StatusCode::CONFLICT);
    fail(status, if reason.is_empty() { "signin_name_refused" } else { reason }, if words.is_empty() { "Something went wrong. Try again in a minute." } else { words })
}

async fn signin_names_list(uid: &str) -> Resp {
    match crate::sb_rpc("sign_in_names_list242", json!({ "p_user": uid })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
        Ok(v) => signin_name_refusal(&v),
        Err(raw) => {
            log_db("sign_in_names_list242", &raw);
            fail(StatusCode::SERVICE_UNAVAILABLE, "signin_names_unavailable", "Sign-in names are not available right now. Try again in a minute.")
        }
    }
}

async fn signin_names_add(uid: &str, input: &Value) -> Resp {
    let address = s(input, "address").trim().to_lowercase();
    if lc::company_address(&address).is_none() {
        return fail(StatusCode::BAD_REQUEST, "bad_address", "Choose your company address first.");
    }
    if !allow("signin-name-add", uid, 20, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many", "Too many tries. Wait a few minutes, then try again.");
    }
    match crate::sb_rpc("sign_in_name_add242", json!({ "p_user": uid, "p_address": address })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
        Ok(v) => signin_name_refusal(&v),
        Err(raw) => {
            log_db("sign_in_name_add242", &raw);
            fail(StatusCode::SERVICE_UNAVAILABLE, "signin_names_unavailable", "Sign-in names are not available right now. Try again in a minute.")
        }
    }
}

async fn signin_names_remove(uid: &str, input: &Value) -> Resp {
    let id = s(input, "id").trim().to_lowercase();
    if !ac::signin_name_id_ok(&id) {
        return fail(StatusCode::BAD_REQUEST, "bad_request", "That sign-in name was not found.");
    }
    if !allow("signin-name-remove", uid, 20, 600) {
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many", "Too many tries. Wait a few minutes, then try again.");
    }
    match crate::sb_rpc("sign_in_name_remove242", json!({ "p_user": uid, "p_id": id })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
        Ok(v) => signin_name_refusal(&v),
        Err(raw) => {
            log_db("sign_in_name_remove242", &raw);
            fail(StatusCode::SERVICE_UNAVAILABLE, "signin_names_unavailable", "Sign-in names are not available right now. Try again in a minute.")
        }
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    // the token was verified just above; only then is its payload read
    let sid = sc::token_sid(token);
    match proc {
        "me.password.change" => password_change(&uid, &email, sid.as_deref(), input).await,
        "me.profile.update" => profile_update(&uid, sid.as_deref(), input).await,
        "me.onboarding.complete" => onboarding_complete(&uid).await,
        "me.recovery.get" => recovery_get(&uid).await,
        "me.recovery.set" => recovery_set(&uid, &email, sid.as_deref(), input).await,
        "me.address.claim" => address_claim(&uid, sid.as_deref(), input).await,
        "me.signin_names.list" => signin_names_list(&uid).await,
        "me.signin_names.add" => signin_names_add(&uid, input).await,
        "me.signin_names.remove" => signin_names_remove(&uid, input).await,
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The same input through the old code (server/lib/identity-mirror.ts signalsRaw, run with bun on 13 Dec 2026) gave exactly these eight signals.
    #[test]
    fn identity_signals_equal_the_old_code_byte_for_byte() {
        let fp = json!({ "hw": "a".repeat(64), "gpu": null, "font": "B".repeat(64), "gfx": "zz", "env": "c".repeat(64) });
        let got = identity_signals("Test.User@anexomail.com", "First.Last+x@Gmail.com", Some("ThumbPrint_abc"), Some("UA|-300|1920x1080|en"), Some("203.0.113.9"), &fp, "pepper-1");
        let want = [
            ("email", "05fe0ded01c3f4b44ad97e4ad585f9cddd11bced203fddbc5b81ef67439b8b6b"),
            ("recovery", "127b143c9e274a0354754d5929e78065ef0805f0f9b2675447196e86a91da17a"),
            ("device_key", "409bddaf906897e7cf4fb5cd7ee8260d7422975d6ed988811a1834746367a968"),
            ("device_shape", "acb74a7ac1f72c975b4732db645c25952510fe22be25a22dad94bd8f83a2fa64"),
            ("network", "3f8cbf0c40368633a44ba6589384ee483265693b19ea8cf6e1cede8847c28a5f"),
            ("fp_hw", "3d83ea50f9be752dcb6edd78173d0b636837cfc4faa263a8033422ede17cab10"),
            ("fp_font", "ddaeac22c8d9af8a26b677eeea40b1b8e072177f3d62d969e49cdc6ba017d18a"),
            ("fp_env", "3cbdb0077b0d6542e7ed583ecd416ae85b4f64c6eca897c7639900b57e55bbd6"),
        ];
        assert_eq!(got.len(), want.len());
        for (g, (k, h)) in got.iter().zip(want.iter()) {
            assert_eq!((s(g, "kind"), s(g, "hmac")), (*k, *h));
        }
    }

    #[test]
    fn a_code_is_six_digits_and_belongs_to_one_address() {
        for _ in 0..200 { let c = six_digits().unwrap(); assert!(c.len() == 6 && c.chars().all(|x| x.is_ascii_digit())); }
        let (a, b) = (code_hash("aa", "123456"), code_hash("bb", "123456"));
        assert!(a.len() == 64 && a != b && a == code_hash("aa", "123456") && a != code_hash("aa", "123457"));
        assert!(code_mail("123456").contains("123456"));
        for c in ["please_agree", "policy_changed", "device_in_use", "recovery_in_use", "another_signup_is_running", "wrong_code", "code_is_over", "too_many_codes", ""] {
            let (_, w) = one_words(c);
            assert!(w.ends_with('.') && !w.contains('_') && !w.to_lowercase().contains("database"));
        }
    }
    #[test]
    fn a_device_key_proof_must_be_fresh_and_really_signed() {
        use ring::signature::{EcdsaKeyPair, KeyPair, ECDSA_P256_SHA256_FIXED_SIGNING};
        let rng = ring::rand::SystemRandom::new();
        let pkcs8 = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, &rng).unwrap();
        let kp = EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_FIXED_SIGNING, pkcs8.as_ref(), &rng).unwrap();
        let public = kp.public_key().as_ref();
        let b64 = |b: &[u8]| base64::engine::general_purpose::URL_SAFE_NO_PAD.encode(b);
        let (x, y) = (b64(&public[1..33]), b64(&public[33..65]));
        let ts = 1_800_000_000i64;
        let sig = kp.sign(&rng, ac::device_message("user@anexomail.com", ts).as_bytes()).unwrap();
        let proof = json!({ "jwk": { "kty": "EC", "crv": "P-256", "x": x, "y": y }, "ts": ts, "sig": b64(sig.as_ref()) });
        let thumb = device_key_of(&proof, "user@anexomail.com", ts + 10).expect("a real proof is accepted");
        assert_eq!(thumb, b64(&Sha256::digest(ac::jwk_canon(&x, &y).as_bytes())), "the thumbprint is RFC 7638");
        assert!(device_key_of(&proof, "other@anexomail.com", ts + 10).is_none(), "a proof for another name is refused");
        assert!(device_key_of(&proof, "user@anexomail.com", ts + 301).is_none(), "a stale proof is refused");
        let mut forged = proof.clone();
        forged["sig"] = json!(b64(&[7u8; 64]));
        assert!(device_key_of(&forged, "user@anexomail.com", ts).is_none(), "a made-up signature is refused");
        let mut wrong_curve = proof.clone();
        wrong_curve["jwk"]["crv"] = json!("P-384");
        assert!(device_key_of(&wrong_curve, "user@anexomail.com", ts).is_none());
        assert!(device_key_of(&Value::Null, "user@anexomail.com", ts).is_none() && device_key_of(&json!({}), "user@anexomail.com", ts).is_none());
    }

    #[test]
    fn helpers() {
        assert_eq!(sha256_hex("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        let (a, b) = (random_hex32().unwrap(), random_hex32().unwrap());
        assert!(ac::reset_token_ok(&a) && ac::reset_token_ok(&b) && a != b, "a reset token is 64 hex from the system random source");
        assert_eq!(shape_of(&json!({ "ua": "UA", "tz_offset_minutes": -300, "screen_bucket": "1920x1080", "language": "en" })).as_deref(), Some("UA|-300|1920x1080|en"));
        assert_eq!(shape_of(&json!({})), None);
        assert_eq!(db_error("{\"code\":\"PGRST202\",\"message\":\"Could not find the function\"}").0, "PGRST202");
        assert!(allow("t", "k", 2, 60) && allow("t", "k", 2, 60) && !allow("t", "k", 2, 60), "the brake stops the third call");
    }
}
