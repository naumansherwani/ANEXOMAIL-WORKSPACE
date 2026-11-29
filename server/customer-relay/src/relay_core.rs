// CUSTOMER RELAY relay_core.rs (phase 1m, card B13 step Z4c-4, 29 Nov 2026 PKT): the PURE half. No network, no database, no clock of its own. Fail closed.
// RULES THIS FILE ENFORCES (each has a test below): the user id comes ONLY from the verified session, never from the body; the company is never in the body at all; closed methods inbox | issue | decide | revoke;
// strict shapes, unknown fields refused; the assertion's challenge must equal the challenge the Control Plane door issued for THIS step-up (byte for byte); the door envelope is Ed25519 with audience customer-consent.
// RULE 52 COMBO: S=yes (envelope signed, user bound to session) M=N/A L=yes (outcome words only; the assertion and the reason are never put in a log line).
use ed25519_dalek::{Signer, SigningKey};
use serde_json::{json, Value};

pub const REQ_DOMAIN: &str = "anexo-desk-lookup-v1";   // the Control Plane verifies every envelope under this one domain string (control-plane/src/verify.rs)
pub const AUD_CUSTOMER: &str = "customer-consent";
pub const EXPIRY: i64 = 60;

#[derive(Debug, PartialEq)]
pub enum Browser {
    Inbox,
    Issue { consent: String, purpose: String, nonce: String },
    Decide { stepup: String, decision: String, assertion: Value },
    Revoke { stepup: String, assertion: Value },
}

fn uuid_ok(s: &str) -> bool {
    let p: Vec<&str> = s.split('-').collect();
    p.len() == 5 && [8, 4, 4, 4, 12].iter().zip(&p).all(|(n, x)| x.len() == *n) && s.bytes().all(|b| b == b'-' || b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}
fn hex_ok(s: &str, min: usize, max: usize) -> bool { (min..=max).contains(&s.len()) && s.len() % 2 == 0 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
fn only(b: &Value, keys: &[&str]) -> bool { b.as_object().map(|m| m.keys().all(|k| keys.contains(&k.as_str()))).unwrap_or(false) }
fn assertion_ok(a: &Value) -> bool {
    only(a, &["id", "rawId", "type", "response"]) && a["type"].as_str() == Some("public-key") && a["id"].as_str().map(|s| (16..=1024).contains(&s.len())).unwrap_or(false)
        && only(&a["response"], &["clientDataJSON", "authenticatorData", "signature", "userHandle"])
        && ["clientDataJSON", "authenticatorData", "signature"].iter().all(|k| a["response"][*k].as_str().map(|s| (4..=8192).contains(&s.len())).unwrap_or(false))
}

/// The browser body of one relay route. The path decides the method; the body carries only what the person chose.
pub fn parse_browser(method: &str, body: &Value) -> Result<Browser, &'static str> {
    match method {
        "inbox" => if only(body, &[]) { Ok(Browser::Inbox) } else { Err("field") },
        "issue" => {
            if !only(body, &["consent", "purpose", "nonce"]) { return Err("field"); }
            let consent = body["consent"].as_str().filter(|s| uuid_ok(s)).ok_or("consent")?.to_string();
            let purpose = body["purpose"].as_str().filter(|p| ["approve", "deny", "revoke"].contains(p)).ok_or("purpose")?.to_string();
            let nonce = body["nonce"].as_str().filter(|n| hex_ok(n, 32, 128)).ok_or("nonce")?.to_string();
            Ok(Browser::Issue { consent, purpose, nonce })
        }
        "decide" => {
            if !only(body, &["stepup", "decision", "assertion"]) { return Err("field"); }
            let stepup = body["stepup"].as_str().filter(|s| uuid_ok(s)).ok_or("stepup")?.to_string();
            let decision = body["decision"].as_str().filter(|p| ["approve", "deny"].contains(p)).ok_or("decision")?.to_string();
            if !assertion_ok(&body["assertion"]) { return Err("assertion"); }
            Ok(Browser::Decide { stepup, decision, assertion: body["assertion"].clone() })
        }
        "revoke" => {
            if !only(body, &["stepup", "decision", "assertion"]) { return Err("field"); }
            if body.get("decision").is_some() && body["decision"].as_str() != Some("revoke") { return Err("decision"); }
            let stepup = body["stepup"].as_str().filter(|s| uuid_ok(s)).ok_or("stepup")?.to_string();
            if !assertion_ok(&body["assertion"]) { return Err("assertion"); }
            Ok(Browser::Revoke { stepup, assertion: body["assertion"].clone() })
        }
        _ => Err("method"),
    }
}

/// The step-up challenge the Control Plane door issued is lowercase hex of 32 bytes; the browser signed those bytes. Equal means: this assertion answers THIS request.
pub fn challenge_matches(issued_hex: &str, client_data_challenge_b64url: &str) -> bool {
    if !hex_ok(issued_hex, 64, 64) { return false; }
    let want: Vec<u8> = (0..64).step_by(2).filter_map(|i| u8::from_str_radix(&issued_hex[i..i + 2], 16).ok()).collect();
    b64url_decode(client_data_challenge_b64url).map(|got| got == want).unwrap_or(false)
}
pub fn b64url_decode(s: &str) -> Option<Vec<u8>> {
    let mut out = Vec::new(); let (mut acc, mut bits) = (0u32, 0u32);
    for c in s.bytes() {
        let v = match c { b'A'..=b'Z' => c - b'A', b'a'..=b'z' => c - b'a' + 26, b'0'..=b'9' => c - b'0' + 52, b'-' => 62, b'_' => 63, _ => return None } as u32;
        acc = (acc << 6) | v; bits += 6;
        if bits >= 8 { bits -= 8; out.push(((acc >> bits) & 0xff) as u8); }
    }
    Some(out)
}
/// SHA-256 of the assertion signature bytes, lowercase hex: the "passkey digest" the database stores (AD25: 32..128 hex). Only an assertion the relay VERIFIED is ever digested.
pub fn passkey_digest(signature_b64url: &str) -> Option<String> {
    use sha2::{Digest, Sha256}; let sig = b64url_decode(signature_b64url)?; if sig.is_empty() { return None; }
    Some(Sha256::digest(&sig).iter().map(|b| format!("{b:02x}")).collect())
}

/// The ONE function that builds a Control Plane customer-door envelope. `user` and `org` come from the verified session / membership, never from a browser body.
pub fn door_envelope(key: &SigningKey, request_id: &str, now: i64, method: &str, fields: Value) -> String {
    let mut b = json!({"aud": AUD_CUSTOMER, "method": method, "request_id": request_id, "issued_at": now, "expires_at": now + EXPIRY});
    if let Some(m) = fields.as_object() { for (k, v) in m { b[k] = v.clone(); } }
    let body = b.to_string(); let sig = key.sign(format!("{REQ_DOMAIN}\n{body}").as_bytes());
    json!({"kid": "customer-relay", "body": body, "sig": sig.to_bytes().iter().map(|x| format!("{x:02x}")).collect::<String>()}).to_string()
}
pub fn door_call(key: &SigningKey, request_id: &str, now: i64, session_user: &str, session_org: &str, call: &Browser, stepup_digest: Option<&str>) -> Option<String> {
    let (m, f) = match call {
        Browser::Inbox => ("inbox", json!({"org": session_org, "user": session_user})),
        Browser::Issue { consent, purpose, nonce } => ("issue", json!({"consent": consent, "user": session_user, "purpose": purpose, "nonce": nonce})),
        Browser::Decide { stepup, decision, .. } => ("decide", json!({"stepup": stepup, "user": session_user, "decision": decision, "digest": stepup_digest?})),
        Browser::Revoke { stepup, .. } => ("revoke", json!({"stepup": stepup, "user": session_user, "digest": stepup_digest?})),
    };
    Some(door_envelope(key, request_id, now, m, f))
}

#[cfg(test)]
mod t {
    use super::*; use crate::{customer, verify};
    const U: &str = "aaaaaaaa-0000-4000-8000-000000000001"; const O: &str = "bbbbbbbb-0000-4000-8000-000000000002"; const S: &str = "cccccccc-0000-4000-8000-000000000003";
    fn good_assertion() -> Value { json!({"id": "A".repeat(22), "rawId": "x", "type": "public-key", "response": {"clientDataJSON": "eyJ0eXBlIjoi", "authenticatorData": "AAAA", "signature": "MEUCIQ", "userHandle": null}}) }
    fn key() -> (SigningKey, String) { let k = SigningKey::from_bytes(&[5u8; 32]); let p = k.verifying_key().as_bytes().iter().map(|b| format!("{b:02x}")).collect(); (k, p) }
    #[test] fn the_four_methods_parse_and_anything_else_is_refused() {
        assert_eq!(parse_browser("inbox", &json!({})), Ok(Browser::Inbox));
        assert!(matches!(parse_browser("issue", &json!({"consent": S, "purpose": "approve", "nonce": "0a".repeat(16)})), Ok(Browser::Issue { .. })));
        assert!(matches!(parse_browser("decide", &json!({"stepup": S, "decision": "deny", "assertion": good_assertion()})), Ok(Browser::Decide { .. })));
        assert!(matches!(parse_browser("revoke", &json!({"stepup": S, "assertion": good_assertion()})), Ok(Browser::Revoke { .. })));
        for m in ["push", "cancel", "poll", "approve", "", "INBOX"] { assert_eq!(parse_browser(m, &json!({})), Err("method"), "{m}"); }
    }
    #[test] fn the_company_and_the_user_are_never_taken_from_the_body() {
        assert_eq!(parse_browser("inbox", &json!({"org": O})), Err("field"));
        assert_eq!(parse_browser("inbox", &json!({"user": U})), Err("field"));
        assert_eq!(parse_browser("issue", &json!({"consent": S, "purpose": "approve", "nonce": "0a".repeat(16), "user": U})), Err("field"));
        assert_eq!(parse_browser("decide", &json!({"stepup": S, "decision": "approve", "assertion": good_assertion(), "org": O})), Err("field"));
        assert_eq!(parse_browser("revoke", &json!({"stepup": S, "assertion": good_assertion(), "user": U})), Err("field"));
    }
    #[test] fn bad_shapes_fail_closed() {
        assert_eq!(parse_browser("issue", &json!({"consent": "x", "purpose": "approve", "nonce": "0a".repeat(16)})), Err("consent"));
        assert_eq!(parse_browser("issue", &json!({"consent": S, "purpose": "all", "nonce": "0a".repeat(16)})), Err("purpose"));
        assert_eq!(parse_browser("issue", &json!({"consent": S, "purpose": "approve", "nonce": "zz".repeat(16)})), Err("nonce"));
        assert_eq!(parse_browser("decide", &json!({"stepup": S, "decision": "revoke", "assertion": good_assertion()})), Err("decision"));
        assert_eq!(parse_browser("decide", &json!({"stepup": S, "decision": "approve", "assertion": {"id": "x"}})), Err("assertion"));
        let mut a = good_assertion(); a["type"] = json!("password"); assert_eq!(parse_browser("decide", &json!({"stepup": S, "decision": "approve", "assertion": a})), Err("assertion"));
        let mut a = good_assertion(); a["response"]["extra"] = json!(1); assert_eq!(parse_browser("revoke", &json!({"stepup": S, "assertion": a})), Err("assertion"));
        assert_eq!(parse_browser("revoke", &json!({"stepup": S, "decision": "approve", "assertion": good_assertion()})), Err("decision"));
    }
    #[test] fn the_assertion_must_answer_this_exact_challenge() {
        let hex = "00ff10ab".repeat(8);                              // 32 bytes
        let b64 = "AP8QqwD_EKsA_xCrAP8QqwD_EKsA_xCrAP8QqwD_EKs";       // the same 32 bytes, base64url, no padding
        assert!(challenge_matches(&hex, b64));
        assert!(!challenge_matches(&hex, "AP8QqwD_EKsA_xCrAP8QqwD_EKsA_xCrAP8QqwD_EKo"), "one bit different");
        assert!(!challenge_matches(&"00".repeat(31), b64), "short issued challenge");
        assert!(!challenge_matches(&hex, "not base64!"));
        assert!(!challenge_matches("", ""));
    }
    #[test] fn the_digest_is_sha256_of_the_signature_and_needs_a_signature() {
        let d = passkey_digest("AQID").unwrap(); assert_eq!(d.len(), 64); assert_eq!(d, "039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81");
        assert_eq!(passkey_digest(""), None); assert_eq!(passkey_digest("!!!"), None);
    }
    #[test] fn an_envelope_the_relay_builds_is_accepted_by_the_real_control_plane_verifier_once() {
        let (k, pubhex) = key(); let seen = verify::Seen::new(0);
        let e = door_call(&k, "11111111-2222-4333-8444-555555555555", 1000, U, O, &Browser::Inbox, None).unwrap();
        let r = customer::verify_customer(&e, &pubhex, &seen, 1010).unwrap();
        assert_eq!(r.call, customer::Call::Inbox { org: O.into(), user: U.into() });
        assert_eq!(customer::verify_customer(&e, &pubhex, &seen, 1011), Err("replay"));
        let e = door_call(&k, "22222222-2222-4333-8444-555555555555", 1000, U, O, &Browser::Issue { consent: S.into(), purpose: "approve".into(), nonce: "0a".repeat(16) }, None).unwrap();
        assert!(matches!(customer::verify_customer(&e, &pubhex, &seen, 1010).unwrap().call, customer::Call::Issue { .. }));
        let dg = "ab".repeat(32);
        let e = door_call(&k, "33333333-2222-4333-8444-555555555555", 1000, U, O, &Browser::Decide { stepup: S.into(), decision: "deny".into(), assertion: good_assertion() }, Some(&dg)).unwrap();
        assert!(matches!(customer::verify_customer(&e, &pubhex, &seen, 1010).unwrap().call, customer::Call::Decide { .. }));
        let e = door_call(&k, "44444444-2222-4333-8444-555555555555", 1000, U, O, &Browser::Revoke { stepup: S.into(), assertion: good_assertion() }, Some(&dg)).unwrap();
        assert!(matches!(customer::verify_customer(&e, &pubhex, &seen, 1010).unwrap().call, customer::Call::Revoke { .. }));
    }
    #[test] fn no_digest_means_no_decide_call_and_another_key_is_refused() {
        let (k, pubhex) = key();
        assert_eq!(door_call(&k, "55555555-2222-4333-8444-555555555555", 1000, U, O, &Browser::Decide { stepup: S.into(), decision: "approve".into(), assertion: good_assertion() }, None), None, "an unverified assertion has no digest, so nothing is sent");
        let other = SigningKey::from_bytes(&[9u8; 32]); let seen = verify::Seen::new(0);
        let e = door_call(&other, "66666666-2222-4333-8444-555555555555", 1000, U, O, &Browser::Inbox, None).unwrap();
        assert_eq!(customer::verify_customer(&e, &pubhex, &seen, 1010), Err("signature"));
    }
}
