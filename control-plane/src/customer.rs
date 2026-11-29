// CONTROL PLANE customer.rs (phase 1m, card B13 step Z4c-2, 29 Nov 2026 PKT): Rule 52 on the CUSTOMER decision door. Own audience "customer-consent", own signing key (the customer-side backend, never the Desk key).
// Four closed methods: inbox (list my company's requests), issue (one-time step-up challenge, AD41), decide (approve | deny with the challenge), revoke (end a live window). The Control Plane only CARRIES them to the AD41 doors
// as role cp_consent_customer; the database decides (active owner or admin of that company, challenge hash recomputed, one use, 120 s). This file only checks SHAPE and SIGNATURE. Pure: the clock is passed in. Fail closed.
// HONEST LIMIT: "digest" is the SHA-256 of a WebAuthn assertion that the customer-side backend already verified; this crate never sees a credential and never verifies a signature of the person itself.
use crate::verify::{signed_body, valid_id, Seen, EXPIRY, SKEW};
use serde_json::Value;

pub const AUD_CUSTOMER: &str = "customer-consent";

#[derive(Debug, PartialEq)]
pub enum Call {
    Inbox { org: String, user: String },
    Issue { consent: String, user: String, purpose: String, nonce: String },
    Decide { stepup: String, user: String, decision: String, digest: String },
    Revoke { stepup: String, user: String, digest: String },
}
#[derive(Debug, PartialEq)]
pub struct CustomerReq { pub request_id: String, pub method: &'static str, pub call: Call }

fn only(b: &Value, keys: &[&str]) -> bool { b.as_object().map(|m| m.keys().all(|k| keys.contains(&k.as_str()))).unwrap_or(false) }
fn id(b: &Value, k: &'static str) -> Result<String, &'static str> { b[k].as_str().filter(|s| crate::consent::uuid_ok(s)).map(str::to_string).ok_or(k) }
fn hexs(s: &str, min: usize, max: usize) -> bool { (min..=max).contains(&s.len()) && s.len() % 2 == 0 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }

pub fn verify_customer(env: &str, customer_pub_hex: &str, seen: &Seen, now: i64) -> Result<CustomerReq, &'static str> {
    let b = signed_body(env, customer_pub_hex)?;
    if b["aud"].as_str() != Some(AUD_CUSTOMER) { return Err("audience"); }
    let m = b["method"].as_str().ok_or("audience")?;
    let (iat, exp) = (b["issued_at"].as_i64().ok_or("time")?, b["expires_at"].as_i64().ok_or("time")?);
    if iat < seen.boot() { return Err("before_boot"); }
    if exp - iat > EXPIRY || exp <= iat || iat > now + SKEW || exp < now { return Err("expired"); }
    let rid = b["request_id"].as_str().filter(|s| valid_id(s)).ok_or("request_id")?.to_string();
    let base = ["aud", "method", "request_id", "issued_at", "expires_at"];
    let (method, call) = match m {
        "inbox" => { if !only(&b, &[&base[..], &["org", "user"]].concat()) { return Err("field"); } ("inbox", Call::Inbox { org: id(&b, "org")?, user: id(&b, "user")? }) }
        "issue" => {
            if !only(&b, &[&base[..], &["consent", "user", "purpose", "nonce"]].concat()) { return Err("field"); }
            let purpose = b["purpose"].as_str().filter(|p| ["approve", "deny", "revoke"].contains(p)).ok_or("purpose")?.to_string();
            let nonce = b["nonce"].as_str().filter(|n| hexs(n, 32, 128)).ok_or("nonce")?.to_string();
            ("issue", Call::Issue { consent: id(&b, "consent")?, user: id(&b, "user")?, purpose, nonce })
        }
        "decide" => {
            if !only(&b, &[&base[..], &["stepup", "user", "decision", "digest"]].concat()) { return Err("field"); }
            let decision = b["decision"].as_str().filter(|p| ["approve", "deny"].contains(p)).ok_or("decision")?.to_string();
            let digest = b["digest"].as_str().filter(|n| hexs(n, 32, 128)).ok_or("digest")?.to_string();
            ("decide", Call::Decide { stepup: id(&b, "stepup")?, user: id(&b, "user")?, decision, digest })
        }
        "revoke" => {
            if !only(&b, &[&base[..], &["stepup", "user", "digest"]].concat()) { return Err("field"); }
            let digest = b["digest"].as_str().filter(|n| hexs(n, 32, 128)).ok_or("digest")?.to_string();
            ("revoke", Call::Revoke { stepup: id(&b, "stepup")?, user: id(&b, "user")?, digest })
        }
        _ => return Err("audience"),
    };
    if !seen.take(&rid, exp, now) { return Err("replay"); }
    Ok(CustomerReq { request_id: rid, method, call })
}

#[cfg(test)]
mod t {
    use super::*; use crate::verify::{hex, REQ_DOMAIN}; use ed25519_dalek::{Signer, SigningKey}; use serde_json::json;
    const U: &str = "aaaaaaaa-0000-4000-8000-000000000001"; const O: &str = "bbbbbbbb-0000-4000-8000-000000000002"; const S: &str = "cccccccc-0000-4000-8000-000000000003";
    fn key() -> (SigningKey, String) { let k = SigningKey::from_bytes(&[5u8; 32]); let p = hex(k.verifying_key().as_bytes()); (k, p) }
    fn env(k: &SigningKey, mut b: Value, domain: &str) -> String {
        for (key, v) in [("aud", json!(AUD_CUSTOMER)), ("issued_at", json!(1000)), ("expires_at", json!(1060))] { if b.get(key).is_none() { b[key] = v; } }
        let body = b.to_string(); json!({"kid": "x", "body": body, "sig": hex(&k.sign(format!("{domain}\n{body}").as_bytes()).to_bytes())}).to_string()
    }
    fn rid(n: u32) -> String { format!("{:08x}-2222-4333-8444-555555555555", n) }
    #[test] fn the_four_closed_methods_pass_once() {
        let (k, p) = key(); let s = Seen::new(0); let dg = "ab".repeat(32);
        let r = verify_customer(&env(&k, json!({"method": "inbox", "org": O, "user": U, "request_id": rid(1)}), REQ_DOMAIN), &p, &s, 1010).unwrap();
        assert_eq!(r.call, Call::Inbox { org: O.into(), user: U.into() });
        let r = verify_customer(&env(&k, json!({"method": "issue", "consent": S, "user": U, "purpose": "approve", "nonce": "0a".repeat(16), "request_id": rid(2)}), REQ_DOMAIN), &p, &s, 1010).unwrap();
        assert_eq!(r.method, "issue");
        let r = verify_customer(&env(&k, json!({"method": "decide", "stepup": S, "user": U, "decision": "deny", "digest": dg, "request_id": rid(3)}), REQ_DOMAIN), &p, &s, 1010).unwrap();
        assert_eq!(r.call, Call::Decide { stepup: S.into(), user: U.into(), decision: "deny".into(), digest: dg.clone() });
        let e = env(&k, json!({"method": "revoke", "stepup": S, "user": U, "digest": dg, "request_id": rid(4)}), REQ_DOMAIN);
        assert_eq!(verify_customer(&e, &p, &s, 1010).unwrap().method, "revoke");
        assert_eq!(verify_customer(&e, &p, &s, 1011), Err("replay"), "the same request id never passes twice");
    }
    #[test] fn a_desk_key_a_desk_audience_or_another_method_is_refused() {
        let (k, p) = key(); let s = Seen::new(0); let desk = SigningKey::from_bytes(&[3u8; 32]);
        let base = |n: u32, extra: Value| { let mut b = json!({"method": "inbox", "org": O, "user": U, "request_id": rid(n)}); for (a, v) in extra.as_object().unwrap() { b[a] = v.clone(); } b };
        assert_eq!(verify_customer(&env(&desk, base(10, json!({})), REQ_DOMAIN), &p, &s, 1010), Err("signature"), "the Desk key can never speak as the customer");
        assert_eq!(verify_customer(&env(&k, base(11, json!({})), "anexo-desk-v1"), &p, &s, 1010), Err("signature"));
        assert_eq!(verify_customer(&env(&k, base(12, json!({"aud": "desk-consent"})), REQ_DOMAIN), &p, &s, 1010), Err("audience"), "a Desk consent request is not a customer request");
        for (i, m) in ["push", "cancel", "poll", "consent_decide", "read"].iter().enumerate() { assert_eq!(verify_customer(&env(&k, base(20 + i as u32, json!({"method": m})), REQ_DOMAIN), &p, &s, 1010), Err("audience"), "method {m}"); }
    }
    #[test] fn every_bad_shape_fails_closed() {
        let (k, p) = key(); let s = Seen::new(0); let dg = "ab".repeat(32);
        let t = |n: u32, b: Value| { let mut b = b; b["request_id"] = json!(rid(n)); verify_customer(&env(&k, b, REQ_DOMAIN), &p, &s, 1010) };
        assert_eq!(t(30, json!({"method": "inbox", "org": "nope", "user": U})), Err("org"));
        assert_eq!(t(31, json!({"method": "inbox", "org": O, "user": U, "company": O})), Err("field"), "unknown field");
        assert_eq!(t(32, json!({"method": "issue", "consent": S, "user": U, "purpose": "everything", "nonce": "0a".repeat(16)})), Err("purpose"));
        assert_eq!(t(33, json!({"method": "issue", "consent": S, "user": U, "purpose": "approve", "nonce": "0a"})), Err("nonce"), "short nonce");
        assert_eq!(t(34, json!({"method": "issue", "consent": S, "user": U, "purpose": "approve", "nonce": "ZZ".repeat(16)})), Err("nonce"), "not hex");
        assert_eq!(t(35, json!({"method": "decide", "stepup": S, "user": U, "decision": "revoke", "digest": dg})), Err("decision"), "revoke is its own method");
        assert_eq!(t(36, json!({"method": "decide", "stepup": S, "user": U, "decision": "approve", "digest": "abc"})), Err("digest"));
        assert_eq!(t(37, json!({"method": "decide", "stepup": S, "user": U, "decision": "approve", "digest": dg, "org": O})), Err("field"), "the company is never taken from the caller");
        assert_eq!(t(38, json!({"method": "revoke", "stepup": "x", "user": U, "digest": dg})), Err("stepup"));
        assert_eq!(t(39, json!({"method": "revoke", "stepup": S, "user": U, "digest": dg, "issued_at": 1100, "expires_at": 1150})), Err("expired"), "from the future");
        assert_eq!(t(40, json!({"method": "revoke", "stepup": S, "user": U, "digest": dg, "expires_at": 2000})), Err("expired"), "longer than 60 s");
        assert_eq!(verify_customer("not json", &p, &s, 1010), Err("envelope"));
        let s2 = Seen::new(1005); assert_eq!(verify_customer(&env(&k, json!({"method": "inbox", "org": O, "user": U, "request_id": rid(41)}), REQ_DOMAIN), &p, &s2, 1010), Err("before_boot"));
    }
}
