// CONTROL PLANE deck.rs (awam P7 K11.3.C, 28 Dec 2026, his 08:29 law: a customer matter is the Resolution Hub's): the 24 customer doors that ran on the old Bun server. Own audience "desk-deck", signed path /control/v1/deck, two closed methods:
//   "read"  = one of 9 read doors (cp.hub_deck_read, AD87), one input: door;
//   "write" = one of 15 change doors (cp.hub_deck_write, AD87), inputs: door, args (at most 8000 characters), change (the request id that never runs twice), dry.
// The database keeps its own closed list and its own SHA-256 AND SHA-512 record of every change; a door this list does not know never reaches it. No money field exists on any answer (AD87 removes them).
// A dangerous change was already bound to ONE fresh hardware touch by the Hub (AD88) before it was signed.
use crate::verify::{signed_body, valid_id, Seen, EXPIRY, SKEW};
use serde_json::Value;

pub const AUD_DECK: &str = "desk-deck";
pub const SIGNED_PATH: &str = "/control/v1/deck";
pub const MAX_ARGS: usize = 8000;
pub const READS: [&str; 9] = ["admin/overview", "support/replies", "crm/state", "mailboxes", "glitch/health", "org/state", "org/list", "perf/overview", "storage/volumes"];
pub const WRITES: [&str; 15] = ["support/replies/:id/replied", "movein/transition", "movein/schedule", "movein/mailbox", "movein/dns", "movein/runbook", "movein/exception", "movein/invoice", "movein/arm", "movein/rollback",
    "crm/toggle", "org/kill-switch", "org/impersonate", "mailboxes/provision", "storage/volume"];

#[derive(Debug, PartialEq, Clone)]
pub enum Call { Read { door: String }, Write { door: String, args: String, change: String, dry: bool, employee: String } }
impl Call {
    pub fn method(&self) -> &'static str { match self { Call::Read { .. } => "read", Call::Write { .. } => "write" } }
    pub fn door(&self) -> &str { match self { Call::Read { door } | Call::Write { door, .. } => door } }
}
#[derive(Debug, PartialEq)]
pub struct DeckReq { pub request_id: String, pub call: Call }

fn only(b: &Value, keys: &[&str]) -> bool { b.as_object().map(|m| m.len() == keys.len() && keys.iter().all(|k| m.contains_key(*k))).unwrap_or(false) }
fn uuid_ok(s: &str) -> bool { s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_digit() || (b'a'..=b'f').contains(&b) }) }

pub fn verify_deck(env: &str, desk_pub_hex: &str, seen: &Seen, now: i64) -> Result<DeckReq, &'static str> {
    let b = signed_body(env, desk_pub_hex)?;
    if b["aud"].as_str() != Some(AUD_DECK) { return Err("audience"); }
    let who = b["employee_id"].as_str().filter(|s| !s.is_empty() && s.len() <= 64).ok_or("employee")?.to_string();
    let door = b["door"].as_str().unwrap_or("").to_string();
    let call = match b["method"].as_str() {
        Some("read") => {
            if !only(&b, &["aud", "method", "request_id", "employee_id", "issued_at", "expires_at", "path", "door"]) { return Err("field"); }
            if !READS.contains(&door.as_str()) { return Err("door"); }
            Call::Read { door }
        }
        Some("write") => {
            if !only(&b, &["aud", "method", "request_id", "employee_id", "issued_at", "expires_at", "path", "door", "args", "change", "dry"]) { return Err("field"); }
            if !WRITES.contains(&door.as_str()) { return Err("door"); }
            let args = b["args"].as_object().map(|_| b["args"].to_string()).filter(|a| a.len() <= MAX_ARGS).ok_or("args")?;
            let change = b["change"].as_str().filter(|s| uuid_ok(s)).ok_or("change")?.to_string();
            Call::Write { door, args, change, dry: b["dry"].as_bool().ok_or("dry")?, employee: who }
        }
        _ => return Err("audience"),
    };
    if b["path"].as_str() != Some(SIGNED_PATH) { return Err("path"); }
    let (iat, exp) = (b["issued_at"].as_i64().ok_or("time")?, b["expires_at"].as_i64().ok_or("time")?);
    if iat < seen.boot() { return Err("before_boot"); }
    if exp - iat > EXPIRY || exp <= iat || iat > now + SKEW || exp < now { return Err("expired"); }
    let rid = b["request_id"].as_str().filter(|s| valid_id(s)).ok_or("request_id")?.to_string();
    if !seen.take(&rid, exp, now) { return Err("replay"); }
    Ok(DeckReq { request_id: rid, call })
}

#[cfg(test)]
mod t {
    use super::*; use crate::{answer::Signer as Cp, core::{Core, Source}, verify::{hex, REQ_DOMAIN}}; use ed25519_dalek::{Signer, SigningKey}; use serde_json::json;
    const C: &str = "0b6c1c9e-1111-4222-8333-444455556666";
    fn key() -> (SigningKey, String) { let k = SigningKey::from_bytes(&[3u8; 32]); let p = hex(k.verifying_key().as_bytes()); (k, p) }
    fn env(k: &SigningKey, n: u8, extra: Value) -> String {
        let mut b = json!({"aud": AUD_DECK, "method": "read", "request_id": format!("{n:08x}-2222-4333-8444-555555555555"), "employee_id": "emp-1", "issued_at": 1000, "expires_at": 1060, "path": SIGNED_PATH, "door": "org/list"});
        if extra["method"] == "write" { b["door"] = json!("crm/toggle"); b["args"] = json!({"crm_writes_enabled": false}); b["change"] = json!(C); b["dry"] = json!(false); }
        for (a, v) in extra.as_object().unwrap() { b[a] = v.clone(); }
        let body = b.to_string(); json!({"kid": "x", "body": body, "sig": hex(&k.sign(format!("{REQ_DOMAIN}\n{body}").as_bytes()).to_bytes())}).to_string()
    }
    #[test] fn good_requests_pass_once() {
        let (k, p) = key(); let s = Seen::new(0);
        assert_eq!(verify_deck(&env(&k, 1, json!({})), &p, &s, 1010).unwrap().call, Call::Read { door: "org/list".into() });
        assert_eq!(verify_deck(&env(&k, 1, json!({})), &p, &s, 1010), Err("replay"));
        let w = verify_deck(&env(&k, 2, json!({"method": "write"})), &p, &s, 1010).unwrap().call;
        assert_eq!(w, Call::Write { door: "crm/toggle".into(), args: "{\"crm_writes_enabled\":false}".into(), change: C.into(), dry: false, employee: "emp-1".into() });
    }
    #[test] fn every_bad_request_fails_closed() {
        let (k, p) = key(); let s = Seen::new(0); let other = SigningKey::from_bytes(&[4u8; 32]);
        assert_eq!(verify_deck(&env(&other, 1, json!({})), &p, &s, 1010), Err("signature"));
        let bad = |n: u8, e: Value| verify_deck(&env(&k, n, e), &p, &s, 1010);
        assert_eq!(bad(2, json!({"aud": "desk-keycopy"})), Err("audience")); assert_eq!(bad(3, json!({"method": "drop"})), Err("audience"));
        for (n, d) in [(4u8, "crm/toggle"), (5, "overview"), (6, "revenue/overview"), (7, "ORG/LIST"), (8, "")] { assert_eq!(bad(n, json!({"door": d})), Err("door"), "{d}"); }
        for (n, d) in [(9u8, "org/list"), (10, "revenue/overview"), (11, "ai-mail/approve")] { assert_eq!(bad(n, json!({"method": "write", "door": d})), Err("door"), "{d}"); }
        assert_eq!(bad(12, json!({"args": {}})), Err("field"), "a read takes no args"); assert_eq!(bad(13, json!({"method": "write", "sql": "x"})), Err("field"));
        assert_eq!(bad(14, json!({"method": "write", "args": []})), Err("args")); assert_eq!(bad(15, json!({"method": "write", "args": {"a": "x".repeat(MAX_ARGS)}})), Err("args"));
        assert_eq!(bad(16, json!({"method": "write", "change": "x"})), Err("change")); assert_eq!(bad(17, json!({"method": "write", "dry": "no"})), Err("dry"));
        assert_eq!(bad(18, json!({"path": "/control/v1/movein"})), Err("path")); assert_eq!(bad(19, json!({"expires_at": 5000})), Err("expired")); assert_eq!(bad(20, json!({"employee_id": ""})), Err("employee"));
        assert_eq!(verify_deck(&env(&k, 21, json!({})), &p, &Seen::new(1005), 1010), Err("before_boot"));
    }
    #[test] fn no_other_door_accepts_this_request() {
        let (k, p) = key(); let s = Seen::new(0); let e = env(&k, 30, json!({}));
        assert!(crate::census::verify_movein(&e, &p, &s, 1010).is_err()); assert!(crate::keycopy::verify_keycopy(&e, &p, &s, 1010).is_err()); assert!(crate::verify::verify(&e, &p, &s, 1010).is_err());
    }
    #[tokio::test] async fn the_flow_answers_signed_refused_and_down() {
        let core = |src| Core::new(key().1, Cp::from_seed_hex(&"07".repeat(32)).unwrap(), src, 0); let (k, _) = key();
        let body = |a: &str| -> Value { serde_json::from_str(serde_json::from_str::<Value>(a).unwrap()["body"].as_str().unwrap()).unwrap() };
        let c = core(Source::Fixed(Some(json!({"door": "org/list", "connected": true}))));
        let (s, a) = c.handle_deck(&env(&k, 1, json!({})), 1010).await; assert_eq!(s, 200); let b = body(&a);
        assert_eq!((b["kind"].as_str(), b["method"].as_str(), b["door"].as_str(), b["refused"].as_bool()), (Some("deck"), Some("read"), Some("org/list"), Some(false)));
        assert_eq!(c.handle_deck(&env(&k, 1, json!({})), 1010).await.0, 403, "replay");
        assert_eq!(body(&core(Source::Fixed(None)).handle_deck(&env(&k, 4, json!({"method": "write"})), 1010).await.1)["refused"], true);
        assert_eq!(core(Source::Down).handle_deck(&env(&k, 5, json!({})), 1010).await.0, 503, "database down: nothing is guessed");
    }
}
