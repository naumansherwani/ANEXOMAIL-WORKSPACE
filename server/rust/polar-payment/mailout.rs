// ANEXOMAIL POLAR ENGINE mailout.rs (21 Dec 2026, his word 07:52: "HELLO@ANEXOMAIL.COM KI TARF SE WELCOME EMAIL JAYE GI YEH REPO MAIN
// LIKHWAYA HUWA HAI ... YEHI TAREEKA SQL AUR CODES MAIN HO"). Rust + Tokio, own task, no new crate.
//
// THE GAP IT CLOSES (read in the repo): SQL phase50 polar_inbox_apply() writes a 'welcome' row into public.polar_mail_outbox when Polar
// says a subscription is active (one row per address, unique kind + address + subject), and its header says "sender Postfix worker";
// but NO code in the repo ever read that table, so no welcome mail was ever sent. This task is that sender.
//
// WHAT IT DOES: every 60 seconds it takes at most 20 'welcome' rows that are not sent, younger than 3 days, tried fewer than 8 times,
// with FOR UPDATE SKIP LOCKED (two engines never send one row twice), sends each from hello@anexomail.com through the server's own
// Postfix (/usr/sbin/sendmail -t -oi, no outside mail company), and marks sent_at ONLY after Postfix accepted it; a failure raises
// attempts and keeps the short reason. The address is checked first (one @, no space, no line break, plain ASCII, at most 254), so a
// row can never add a header. Plain words only: the plan he paid for, where to sign in, where to write; no refund word, no technology word.
// NOT DONE HERE ON PURPOSE: 'receipt' rows (Polar sends its own receipt; the signed receipt lives on the Billing page) and
// 'grace_warning' rows (a policy line that needs his word). Rows older than 3 days are never sent (no surprise mail about an old event).
// SWITCH: ANEXO_WELCOME_MAIL=off stops it. GET /ready/mailout answers numbers only.
use crate::AppState;
use axum::{extract::State, response::IntoResponse, Json};
use serde_json::json;
use std::sync::atomic::{AtomicI64, AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;

pub const FROM: &str = "hello@anexomail.com";
pub const SUPPORT: &str = "resolved@anexomail.com";
const MAX_TRIES: i32 = 8;

static SENT: AtomicU64 = AtomicU64::new(0);
static FAILED: AtomicU64 = AtomicU64::new(0);
static REFUSED_ADDRESS: AtomicU64 = AtomicU64::new(0);
static LAST_PASS_MS: AtomicI64 = AtomicI64::new(0);

fn now_ms() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0) }
fn on() -> bool { !matches!(std::env::var("ANEXO_WELCOME_MAIL").ok().as_deref(), Some("off") | Some("0") | Some("false")) }

/// An address that can go into a To: line and nothing else.
pub fn address_ok(a: &str) -> bool {
    if a.is_empty() || a.len() > 254 || !a.is_ascii() { return false; }
    if a.bytes().any(|b| b <= b' ' || b == 0x7f || b == b'<' || b == b'>' || b == b',' || b == b';' || b == b'"' || b == b'\\') { return false; }
    let mut parts = a.split('@');
    let (Some(local), Some(domain), None) = (parts.next(), parts.next(), parts.next()) else { return false };
    !local.is_empty() && local.len() <= 64 && domain.contains('.') && !domain.starts_with('.') && !domain.ends_with('.') && !domain.contains("..")
}

/// The plan's name for the words of the mail, from the product key the SQL stored (never guessed: unknown = no plan name).
pub fn plan_name(product_key: &str) -> Option<&'static str> {
    let k = product_key.to_ascii_lowercase();
    if k.contains("business_max") { Some("Business Max") }
    else if k.contains("business_premium") { Some("Business Premium") }
    else if k.contains("business_pro") { Some("Business Pro") }
    else if k.contains("business") { Some("Business") }
    else if k.contains("pro") { Some("Pro") }
    else if k.contains("basic") { Some("Basic") }
    else { None }
}

/// The whole message (headers + body) handed to Postfix. Fixed subject, plain text, UTF-8, no tracking, no link other than the site.
pub fn welcome_message(to: &str, product_key: &str, message_id: &str) -> String {
    let plan = plan_name(product_key).map(|p| format!("Your {p} plan is active.")).unwrap_or_else(|| "Your plan is active.".to_string());
    format!(
        "From: ANEXOMAIL Workspace <{FROM}>\r\nTo: <{to}>\r\nSubject: Welcome to ANEXOMAIL Workspace\r\nMessage-ID: <{message_id}@anexomail.com>\r\n\
MIME-Version: 1.0\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Transfer-Encoding: 8bit\r\nAuto-Submitted: auto-generated\r\n\r\n\
Welcome to ANEXOMAIL Workspace.\r\n\r\n{plan} Your workspace is ready and empty, ready for your company.\r\n\r\n\
Sign in at https://anexomail.com/auth and finish setting up: add your company domain, your people and your mailboxes.\r\n\r\n\
Questions? Write to {SUPPORT} and a person will reply.\r\n\r\nANEXOMAIL Workspace\r\n"
    )
}

/// Postfix's own sendmail: the message on stdin, the envelope sender fixed, recipients read from To: only.
fn postfix_send(msg: &str) -> Result<(), String> {
    use std::io::Write;
    let bin = std::env::var("SENDMAIL_BIN").unwrap_or_else(|_| "/usr/sbin/sendmail".into());
    let mut child = std::process::Command::new(bin).args(["-t", "-oi", "-f", FROM]).stdin(std::process::Stdio::piped())
        .stdout(std::process::Stdio::null()).stderr(std::process::Stdio::piped()).spawn().map_err(|e| format!("sendmail: {e}"))?;
    child.stdin.take().ok_or("sendmail: no stdin")?.write_all(msg.as_bytes()).map_err(|e| format!("sendmail: {e}"))?;
    let out = child.wait_with_output().map_err(|e| format!("sendmail: {e}"))?;
    if out.status.success() { Ok(()) } else { Err(format!("sendmail exit {:?}: {}", out.status.code(), String::from_utf8_lossy(&out.stderr).chars().take(160).collect::<String>())) }
}

pub async fn run(s: Arc<AppState>) {
    tokio::time::sleep(Duration::from_secs(45)).await;
    loop {
        if on() { pass(&s).await; }
        tokio::time::sleep(Duration::from_secs(60)).await;
    }
}

async fn pass(s: &AppState) {
    LAST_PASS_MS.store(now_ms(), Ordering::Relaxed);
    let Ok(mut tx) = s.db.begin().await else { return };
    let rows: Vec<(String, String, Option<String>)> = match sqlx::query_as(
        r#"select id::text, to_email, data->>'product_key' from public.polar_mail_outbox
            where kind = 'welcome' and sent_at is null and attempts < $1 and created_at > now() - interval '3 days'
            order by created_at limit 20 for update skip locked"#,
    ).bind(MAX_TRIES).fetch_all(&mut *tx).await { Ok(r) => r, Err(_) => return };
    for (id, to, pkey) in rows {
        let to = to.trim().to_ascii_lowercase();
        let result = if address_ok(&to) {
            let msg = welcome_message(&to, pkey.as_deref().unwrap_or(""), &id.replace('-', ""));
            tokio::task::spawn_blocking(move || postfix_send(&msg)).await.unwrap_or_else(|e| Err(e.to_string()))
        } else {
            REFUSED_ADDRESS.fetch_add(1, Ordering::Relaxed);
            Err("address refused".to_string())
        };
        let q = match &result {
            Ok(()) => { SENT.fetch_add(1, Ordering::Relaxed); sqlx::query("update public.polar_mail_outbox set sent_at = now(), attempts = attempts + 1, last_error = null where id = $1::uuid").bind(id) }
            Err(e) => {
                FAILED.fetch_add(1, Ordering::Relaxed);
                if address_ok(&to) {
                    sqlx::query("update public.polar_mail_outbox set attempts = attempts + 1, last_error = left($2, 200) where id = $1::uuid").bind(id).bind(e.chars().take(200).collect::<String>())
                } else {
                    // a refused address never becomes good: closed at once (attempts = the limit), never retried
                    sqlx::query("update public.polar_mail_outbox set attempts = $2, last_error = 'address refused' where id = $1::uuid").bind(id).bind(MAX_TRIES)
                }
            }
        };
        let _ = q.execute(&mut *tx).await;
    }
    let _ = tx.commit().await;
}

pub async fn ready(State(_s): State<Arc<AppState>>) -> impl IntoResponse {
    Json(json!({
        "welcome_mail": if on() { "on" } else { "off" },
        "from": FROM,
        "sent": SENT.load(Ordering::Relaxed),
        "failed": FAILED.load(Ordering::Relaxed),
        "address_refused": REFUSED_ADDRESS.load(Ordering::Relaxed),
        "last_pass_ms": LAST_PASS_MS.load(Ordering::Relaxed),
    }))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn only_a_plain_address_goes_into_the_to_line() {
        assert!(address_ok("anna@company.com"));
        assert!(address_ok("anna.k+x@sub.company.co.uk"));
        for bad in ["", "anna", "anna@", "@company.com", "anna@company", "a b@c.com", "anna@company.com\r\nBcc: x@y.com", "anna@company.com>", "a@b@c.com", "anna@.com", "anna@company..com", "ánna@company.com", "a,b@c.com"] {
            assert!(!address_ok(bad), "{bad:?} must be refused");
        }
    }
    #[test]
    fn the_plan_name_comes_from_the_stored_product_key_only() {
        assert_eq!(plan_name("plan_business_max_monthly"), Some("Business Max"));
        assert_eq!(plan_name("plan_business_premium_monthly"), Some("Business Premium"));
        assert_eq!(plan_name("plan_business_pro_yearly"), Some("Business Pro"));
        assert_eq!(plan_name("plan_business_monthly"), Some("Business"));
        assert_eq!(plan_name("plan_pro_monthly"), Some("Pro"));
        assert_eq!(plan_name("plan_basic_monthly"), Some("Basic"));
        assert_eq!(plan_name("movein_band_2"), None);
        assert_eq!(plan_name(""), None);
    }
    #[test]
    fn the_welcome_mail_is_from_hello_plain_and_has_no_refund_or_technology_word() {
        let m = welcome_message("anna@company.com", "plan_business_pro_monthly", "abc");
        assert!(m.starts_with("From: ANEXOMAIL Workspace <hello@anexomail.com>\r\nTo: <anna@company.com>\r\nSubject: Welcome to ANEXOMAIL Workspace\r\n"));
        assert!(m.contains("Your Business Pro plan is active."));
        assert!(m.contains("resolved@anexomail.com"));
        let low = m.to_ascii_lowercase();
        for w in ["refund", "polar", "rust", "kernel", "unsubscribe"] { assert!(!low.contains(w), "{w}"); }
        let head = m.split("\r\n\r\n").next().unwrap();
        assert_eq!(head.matches("\r\nTo:").count(), 1, "exactly one To line");
    }
}
