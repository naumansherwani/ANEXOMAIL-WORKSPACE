// CONTROL PLANE keycopy.rs (awam P7 K11.1 LV-13, 26 Dec 2026): Rule 52 on the ATTACHMENT KEY COPY door of the Resolution Hub (Security Vault). Own audience "desk-keycopy", signed path /control/v1/keycopy, two closed methods:
//   "card"  = the whole card (cp.key_copy_card, AD85), one input: seen = the size of the ledger this browser saw last (0 = never), so the database can prove that the record only grew;
//   "as_of" = what the card would have shown N whole days ago (cp.key_copy_past), one input: days_back 1..=399;
//   "mailbox" (his 26 Dec 2026 06:29 word: "MAILBOX BANYE GA USE MAIN JAYE GI security@anexomail.com ... SECUITY VAULT MAIN ... FOLDER EK BANYE GA ... SIRF IS KI MAILS HOGI")
//             = the security@anexomail.com folder of the key copy notices (SQL E283 attach_vault_security_box283, granted to cp_lookup), no input.
// The database functions are STABLE and read only (AD85 over AD84 v2 and E281): this door can only ASK. Counts and states only: never a key, a secret, an address, a file name or a company.
// The answer text is passed on byte for byte (never parsed and written again), so the browser kernel can work out both hashes of exactly what the database hashed.
use crate::verify::{signed_body, valid_id, Seen, EXPIRY, SKEW};
use serde_json::Value;

pub const AUD_KEYCOPY: &str = "desk-keycopy";
pub const SIGNED_PATH: &str = "/control/v1/keycopy";
/// AD84 gives a look back of at most 400 days; one day less keeps the edge inside its rule whatever the clocks say.
pub const MAX_DAYS_BACK: i64 = 399;
pub const MAX_SEEN: i64 = 1_000_000_000;

#[derive(Debug, PartialEq, Clone)]
pub enum Call { Card { seen: i64 }, AsOf { days_back: i32 }, Mailbox }
impl Call { pub fn method(&self) -> &'static str { match self { Call::Card { .. } => "card", Call::AsOf { .. } => "as_of", Call::Mailbox => "mailbox" } } }
#[derive(Debug, PartialEq)]
pub struct KeyCopyReq { pub request_id: String, pub call: Call }

fn only(b: &Value, keys: &[&str]) -> bool { b.as_object().map(|m| m.len() == keys.len() && keys.iter().all(|k| m.contains_key(*k))).unwrap_or(false) }

pub fn verify_keycopy(env: &str, desk_pub_hex: &str, seen: &Seen, now: i64) -> Result<KeyCopyReq, &'static str> {
    let b = signed_body(env, desk_pub_hex)?;
    if b["aud"].as_str() != Some(AUD_KEYCOPY) { return Err("audience"); }
    let call = match b["method"].as_str() {
        Some("card") => { if !only(&b, &["aud", "method", "request_id", "employee_id", "issued_at", "expires_at", "path", "seen"]) { return Err("field"); } Call::Card { seen: b["seen"].as_i64().filter(|n| (0..=MAX_SEEN).contains(n)).ok_or("seen")? } }
        Some("as_of") => {
            if !only(&b, &["aud", "method", "request_id", "employee_id", "issued_at", "expires_at", "path", "days_back"]) { return Err("field"); }
            Call::AsOf { days_back: b["days_back"].as_i64().filter(|d| (1..=MAX_DAYS_BACK).contains(d)).ok_or("days_back")? as i32 }
        }
        Some("mailbox") => { if !only(&b, &["aud", "method", "request_id", "employee_id", "issued_at", "expires_at", "path"]) { return Err("field"); } Call::Mailbox }
        _ => return Err("audience"),
    };
    if b["path"].as_str() != Some(SIGNED_PATH) { return Err("path"); }
    let (iat, exp) = (b["issued_at"].as_i64().ok_or("time")?, b["expires_at"].as_i64().ok_or("time")?);
    if iat < seen.boot() { return Err("before_boot"); }
    if exp - iat > EXPIRY || exp <= iat || iat > now + SKEW || exp < now { return Err("expired"); }
    let rid = b["request_id"].as_str().filter(|s| valid_id(s)).ok_or("request_id")?.to_string();
    b["employee_id"].as_str().filter(|s| !s.is_empty() && s.len() <= 64).ok_or("employee")?;
    if !seen.take(&rid, exp, now) { return Err("replay"); }
    Ok(KeyCopyReq { request_id: rid, call })
}

#[cfg(test)]
mod t {
    use super::*; use crate::{answer::Signer as Cp, core::{Core, Source}, verify::{hex, REQ_DOMAIN}}; use ed25519_dalek::{Signer, SigningKey}; use serde_json::json;
    fn key() -> (SigningKey, String) { let k = SigningKey::from_bytes(&[3u8; 32]); let p = hex(k.verifying_key().as_bytes()); (k, p) }
    fn rid(n: u8) -> String { format!("{:08x}-2222-4333-8444-555555555555", n) }
    fn env(k: &SigningKey, n: u8, extra: Value) -> String {
        let as_of = extra["method"] == "as_of" || extra["method"] == "mailbox"; let mut b = json!({"aud": AUD_KEYCOPY, "method": "card", "request_id": rid(n), "employee_id": "emp-1", "issued_at": 1000, "expires_at": 1060, "path": SIGNED_PATH}); if !as_of { b["seen"] = json!(0); }
        for (a, v) in extra.as_object().unwrap() { b[a] = v.clone(); }
        let body = b.to_string(); json!({"kid": "x", "body": body, "sig": hex(&k.sign(format!("{REQ_DOMAIN}\n{body}").as_bytes()).to_bytes())}).to_string()
    }
    #[test] fn good_requests_pass_once() {
        let (k, p) = key(); let s = Seen::new(0);
        assert_eq!(verify_keycopy(&env(&k, 1, json!({})), &p, &s, 1010).unwrap().call, Call::Card { seen: 0 });
        assert_eq!(verify_keycopy(&env(&k, 40, json!({"seen": 7})), &p, &s, 1010).unwrap().call, Call::Card { seen: 7 });
        assert_eq!(verify_keycopy(&env(&k, 1, json!({})), &p, &s, 1011), Err("replay"));
        assert_eq!(verify_keycopy(&env(&k, 2, json!({"method": "as_of", "days_back": 7})), &p, &s, 1010).unwrap().call, Call::AsOf { days_back: 7 });
        assert_eq!(verify_keycopy(&env(&k, 3, json!({"method": "mailbox"})), &p, &s, 1010).unwrap().call, Call::Mailbox);
    }
    #[test] fn the_mailbox_takes_no_input() {
        let (k, p) = key(); let s = Seen::new(0);
        assert_eq!(verify_keycopy(&env(&k, 60, json!({"method": "mailbox", "seen": 0})), &p, &s, 1010), Err("field"));
        assert_eq!(verify_keycopy(&env(&k, 61, json!({"method": "mailbox", "days_back": 2})), &p, &s, 1010), Err("field"));
        assert_eq!(verify_keycopy(&env(&k, 62, json!({"method": "mailbox", "limit": 999})), &p, &s, 1010), Err("field"));
    }
    #[test] fn every_bad_request_fails_closed() {
        let (k, p) = key(); let s = Seen::new(0); let other = SigningKey::from_bytes(&[4u8; 32]);
        assert_eq!(verify_keycopy(&env(&other, 1, json!({})), &p, &s, 1010), Err("signature"));
        let bad = |n: u8, e: Value| verify_keycopy(&env(&k, n, e), &p, &s, 1010);
        assert_eq!(bad(2, json!({"aud": "desk-movein"})), Err("audience")); assert_eq!(bad(3, json!({"method": "read"})), Err("audience"), "there is no lock key read here");
        assert_eq!(bad(4, json!({"days_back": 3})), Err("field"), "the card takes no days");
        for (n, d) in [(41u8, json!(-1)), (42, json!("7")), (43, json!(1.5)), (44, json!(null)), (45, json!(MAX_SEEN + 1))] { assert_eq!(bad(n, json!({"seen": d})), Err("seen")); } assert_eq!(bad(5, json!({"method": "as_of"})), Err("field"));
        for (n, d) in [(6u8, json!(0)), (7, json!(400)), (8, json!(-1)), (9, json!("7")), (10, json!(1.5)), (11, json!(null))] { assert_eq!(bad(n, json!({"method": "as_of", "days_back": d})), Err("days_back")); }
        assert_eq!(bad(12, json!({"path": "/control/v1/movein"})), Err("path")); assert_eq!(bad(13, json!({"expires_at": 5000})), Err("expired")); assert_eq!(bad(14, json!({"issued_at": 1100, "expires_at": 1150})), Err("expired"));
        assert_eq!(verify_keycopy("not json", &p, &s, 1010), Err("envelope")); assert_eq!(verify_keycopy(&env(&k, 15, json!({})), &p, &Seen::new(1005), 1010), Err("before_boot"));
    }
    #[test] fn no_other_door_accepts_this_request() {
        let (k, p) = key(); let s = Seen::new(0); let e = env(&k, 30, json!({}));
        assert!(crate::census::verify_movein(&e, &p, &s, 1010).is_err()); assert!(crate::census::verify_census(&e, &p, &s, 1010).is_err()); assert!(crate::tenant::verify_tenant(&e, &p, &s, 1010).is_err()); assert!(crate::verify::verify(&e, &p, &s, 1010).is_err());
    }
    #[tokio::test] async fn the_flow_answers_signed_refused_down_and_too_many() {
        let core = |src| Core::new(key().1, Cp::from_seed_hex(&"07".repeat(32)).unwrap(), src, 0); let (k, _) = key();
        let body = |a: &str| -> Value { serde_json::from_str(serde_json::from_str::<Value>(a).unwrap()["body"].as_str().unwrap()).unwrap() };
        let c = core(Source::Fixed(Some(json!({"text": "{\"b\": 1, \"a\": 2}"}))));
        let (s, a) = c.handle_keycopy(&env(&k, 1, json!({})), 1010).await; assert_eq!(s, 200); let b = body(&a);
        assert_eq!((b["kind"].as_str(), b["method"].as_str(), b["refused"].as_bool()), (Some("keycopy"), Some("card"), Some(false))); assert_eq!(b["result"]["text"], "{\"b\": 1, \"a\": 2}", "the text the database hashed is passed on byte for byte");
        assert_eq!(c.handle_keycopy(&env(&k, 1, json!({})), 1010).await.0, 403, "replay"); assert_eq!(c.handle_movein(&env(&k, 2, json!({})), 1010).await.0, 403);
        let (s, a) = c.handle_keycopy(&env(&k, 3, json!({"method": "as_of", "days_back": 2})), 1010).await; assert_eq!(s, 200); assert_eq!(body(&a)["method"], "as_of");
        assert_eq!(body(&core(Source::Fixed(None)).handle_keycopy(&env(&k, 4, json!({})), 1010).await.1)["refused"], true);
        assert_eq!(core(Source::Down).handle_keycopy(&env(&k, 5, json!({})), 1010).await.0, 503, "database down: no state is guessed");
        let c4 = core(Source::Down); let mut last = 0; for _ in 0..60 { last = c4.handle_keycopy("x", 1010).await.0; } assert_eq!(last, 429);
    }
}
