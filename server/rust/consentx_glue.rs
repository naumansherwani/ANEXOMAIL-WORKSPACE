// consentx_glue (K11.3.E, his 29 Dec 2026 02:18 word): the consent page on the Rust engine. Before, its three calls left the browser on the old /api road, so their
// answers were not signed and not checked by the browser kernel. Now consent.inbox / issue / decide / revoke travel WebTransport primary, HTTP/3 fallback, and every
// answer carries Ed25519 AND ML-DSA-65 (SIGNED_EXACT_K3).
// The decision itself is unchanged: the customer relay on this machine (127.0.0.1:4420) checks the session, the company and the passkey, the database decides. This file
// uses no code of the Hub: it is one loopback call with the person's own sign-in. It never repeats a call, never follows a redirect and never logs a token, a reason or a passkey answer.

use crate::consentx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Map, Value};
use std::{sync::OnceLock, time::Duration};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool { c::owns_name(proc) }
fn fail(s: u16, code: &str, msg: &str) -> Resp { crate::err(StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_GATEWAY), code, msg).into_response() }
fn bad() -> Resp { fail(400, "bad_shape", "Nothing was decided. Please try again.") }
fn txt<'a>(v: &'a Value, k: &str) -> &'a str { v.get(k).and_then(|x| x.as_str()).unwrap_or("") }

fn relay() -> String {
    let v = crate::env_var("CONSENT_RELAY_URL");
    // this machine only: a wrong setting can never send a person's sign-in to another computer
    if v.strip_prefix("http://127.0.0.1:").is_some_and(|p| p.parse::<u16>().is_ok()) { v } else { "http://127.0.0.1:4420".into() }
}
fn client() -> Option<&'static reqwest::Client> {
    static C: OnceLock<Option<reqwest::Client>> = OnceLock::new();
    C.get_or_init(|| reqwest::Client::builder().no_proxy().redirect(reqwest::redirect::Policy::none()).connect_timeout(Duration::from_secs(2)).timeout(Duration::from_secs(20)).build().ok()).as_ref()
}

/// Only the named fields go on, rebuilt one by one. Returns the body and, for a decision, the page the passkey answer was made on.
fn body_of(method: &str, input: &Value) -> Option<(Value, Option<String>)> {
    match method {
        "inbox" => Some((json!({}), None)),
        "issue" => {
            let (id, p, n) = (txt(input, "consent"), txt(input, "purpose"), txt(input, "nonce"));
            (c::uuid_ok(id) && c::purpose_ok(p) && c::hex_ok(n, 32, 128)).then(|| (json!({ "consent": id, "purpose": p, "nonce": n }), None))
        }
        _ => {
            let (s, d) = (txt(input, "stepup"), txt(input, "decision"));
            let a = input.get("assertion").filter(|a| a.is_object())?;
            if !c::uuid_ok(s) || !c::decision_ok(method, d) || a.to_string().len() > c::MAX_ASSERTION { return None; }
            let raw = crate::ansign_core::b64url_decode(a.get("response").map(|r| txt(r, "clientDataJSON")).unwrap_or(""))?;
            let seen: Value = serde_json::from_slice(&raw).ok()?;
            let origin = txt(&seen, "origin").to_string();
            if txt(&seen, "type") != "webauthn.get" || !c::origin_ok(&origin) || seen.get("crossOrigin").and_then(|x| x.as_bool()) == Some(true) { return None; }
            Some((json!({ "stepup": s, "decision": d, "assertion": a }), Some(origin)))
        }
    }
}

/// The answer in our own closed shape: a field nobody named here is dropped, a word nobody knows becomes "unknown".
fn shape(method: &str, v: &Value) -> Option<Value> {
    if method == "inbox" {
        // The database door (AD25 cp.consent_inbox_for) answers a bare list for an owner or admin, and nothing for anybody else (the relay then says "refused").
        // 29 Dec 2026 03:1x live look: this file had asked for {"requests": [...]}, so even an empty list was thrown away and the page said "Not available yet".
        if txt(v, "outcome") == "refused" { return Some(json!({ "requests": [], "allowed": false })); }
        let rows = v.as_array()?;
        let out: Vec<Value> = rows.iter().take(200).filter_map(|r| {
            let (id, scope, st) = (txt(r, "consent"), txt(r, "scope"), txt(r, "status"));
            if !c::uuid_ok(id) || !c::SCOPES.contains(&scope) || !c::STATES.contains(&st) { return None; }
            let mut m = Map::new();
            for (k, x) in [("consent", id.to_string()), ("scope", scope.to_string()), ("status", st.to_string()), ("case_ref", c::plain(txt(r, "case_ref"), 60)), ("reason", c::plain(txt(r, "reason"), 500))] { m.insert(k.into(), json!(x)); }
            for k in ["minutes", "asked_at"] { m.insert(k.into(), json!(r.get(k).and_then(|x| x.as_i64()).unwrap_or(0))); }
            m.insert("window_end".into(), json!(r.get("window_end").and_then(|x| x.as_i64())));
            Some(Value::Object(m))
        }).collect();
        return Some(json!({ "requests": out, "allowed": true }));
    }
    if method == "issue" && v.get("stepup").is_some() {
        let (s, ch, p, e) = (txt(v, "stepup"), txt(v, "challenge"), txt(v, "purpose"), v.get("expires_at").and_then(|x| x.as_i64())?);
        return (c::uuid_ok(s) && c::hex_ok(ch, 64, 64) && (p.is_empty() || c::purpose_ok(p))).then(|| json!({ "stepup": s, "challenge": ch, "expires_at": e, "purpose": p }));
    }
    Some(json!({ "outcome": c::outcome(txt(v, "outcome")) }))
}

/// SA-5 and SA-6 (his 29 Dec 2026 09:22 word): every line of support access gets the two signatures of this server, and the owners and admins get a mail at once.
/// CONSENT_LOOP=off stops it. A mail that did not leave is tried again in the next round; it is stamped only after the mail server took it.
pub async fn support_loop() {
    if std::env::var("CONSENT_LOOP").map(|v| v == "off").unwrap_or(false) { eprintln!("[consentx] the support access loop is OFF by CONSENT_LOOP"); return; }
    let mut t = tokio::time::interval(Duration::from_secs(20));
    t.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let mut told = false;
    loop {
        t.tick().await;
        let list = match crate::sb_rpc("support_unsigned290", json!({ "p_limit": 50 })).await {
            Ok(v) => { told = false; v.as_array().cloned().unwrap_or_default() }
            Err(e) => { if !told { eprintln!("[consentx] the support access round failed (SQL E290 installed?): {}", e.chars().take(160).collect::<String>()); told = true; } continue; }
        };
        for r in &list {
            let (org, line, text) = (txt(r, "org"), r.get("line").and_then(|x| x.as_i64()).unwrap_or(0), txt(r, "text"));
            if let Some(sig) = sign_line(org, line, text) { let _ = crate::sb_rpc("support_stamp290", json!({ "p_org": org, "p_seq": line, "p_sig": sig, "p_mailed": false })).await; }
        }
        for r in crate::sb_rpc("support_due290", json!({ "p_limit": 20 })).await.ok().and_then(|v| v.as_array().cloned()).unwrap_or_default() {
            let (org, line) = (txt(&r, "org").to_string(), r.get("line").and_then(|x| x.as_i64()).unwrap_or(0));
            let to: Vec<String> = r.get("to").and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|v| v.as_str()).filter(|a| crate::mail_core::valid_addr(a)).take(20).map(String::from).collect()).unwrap_or_default();
            let (subject, text) = c::asked_mail(txt(&r, "case_ref"), txt(&r, "words"));
            let mut sent = 0;
            for one in &to { if notice(one, &subject, &text, &org, line).await { sent += 1; } }
            if sent > 0 { let _ = crate::sb_rpc("support_stamp290", json!({ "p_org": org, "p_seq": line, "p_sig": null, "p_mailed": true })).await; }
        }
    }
}
fn line_nonce(org: &str, line: i64) -> String { use sha2::Digest; sha2::Sha256::digest(c::line_place(org, line).as_bytes()).iter().take(16).map(|b| format!("{b:02x}")).collect() }
fn sign_line(org: &str, line: i64, text: &str) -> Option<String> { if !c::uuid_ok(org) || line < 1 || text.is_empty() { None } else { crate::ansign_glue::sign_statement("/support/access-line", &line_nonce(org, line), text.as_bytes()) } }
async fn notice(to: &str, subject: &str, text: &str, org: &str, line: i64) -> bool {
    let unix = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let (one, mid, date) = (vec![to.to_string()], format!("support-{}@{}", line_nonce(&format!("{org}|{to}"), line), crate::mail_core::DOMAIN), crate::mail_core::rfc_date(unix));
    let data = format!("Auto-Submitted: auto-generated\r\n{}", crate::mail_core::build_message(&crate::mail_core::Msg { from: "security@anexomail.com", from_name: Some("Anexomail Security"), to: &one, cc: &[], reply_to: None, subject, text, html: None, message_id: &mid, date: &date, boundary: "ax_support" }));
    let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
    let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
    match tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&host, port, "security@anexomail.com", &one, &data)).await {
        Ok(Ok(_)) => true,
        Ok(Err(e)) => { eprintln!("[consentx] a support access mail waits: {}", e.chars().take(160).collect::<String>()); false }
        Err(_) => false,
    }
}
/// The company's own record of support access: each line with its place in the chain and whether both signatures of this server hold.
async fn receipts(org: &str, uid: &str) -> Resp {
    match crate::sb_rpc("support_receipts_of290", json!({ "p_org": org, "p_user": uid, "p_limit": 100 })).await {
        Ok(v) if v["ok"] == json!(true) => crate::ok(json!({ "allowed": true, "verifies": v["verifies"], "lines": v["lines"] })).into_response(),
        Ok(_) => crate::ok(json!({ "allowed": false, "lines": [] })).into_response(),
        Err(e) => { eprintln!("[consentx] receipts: {}", e.chars().take(160).collect::<String>()); fail(502, "not_reachable", "This is not available right now.") }
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let Some(method) = c::method(proc) else { return fail(404, "unknown_proc", "unknown proc") };
    if !c::token_ok(token) { return fail(401, "unauthorized", "unauthorized"); }
    match crate::mail_identity(token, "").await {
        Ok(me) => {
            // his 29 Dec 2026 04:17 word: Business Pro, Business Premium and Business Max only; a plan that cannot be read is refused
            let plan = crate::sb_rpc("resolve_plan", json!({ "_user_id": me.id, "_email": me.email })).await.ok().and_then(|v| v.as_str().map(|s| s.to_string())).unwrap_or_default();
            if !c::plan_allows(&plan) { return fail(403, "feature_not_available", c::PLAN_REFUSED); }
            if method == "receipts" { return receipts(&me.org_id, &me.id).await; }
        }
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(401, code, "unauthorized"),
        Err((s, code, e)) => {
            eprintln!("[consentx] identity: {}", e.chars().take(200).collect::<String>());
            return fail(s.as_u16(), code, "No company is linked to this account yet.");
        }
    }
    let Some((body, origin)) = body_of(method, input) else { return bad() };
    let down = |step: &str| { eprintln!("[consentx] {method}: {step}"); fail(502, "not_reachable", "This is not available right now. Nothing was decided.") };
    let Some(http) = client() else { return down("client") };
    let mut rq = http.post(format!("{}/api/consent/{method}", relay())).bearer_auth(token).header("content-type", "application/json").body(body.to_string());
    if let Some(o) = origin { rq = rq.header("origin", o); }
    let mut r = match rq.send().await { Ok(r) => r, Err(_) => return down("the relay did not answer") };
    if let Some((s, code, msg)) = c::refusal(r.status().as_u16()) {
        if s == 502 { eprintln!("[consentx] {method}: the relay answered {}", r.status().as_u16()); }
        return fail(s, code, msg);
    }
    let mut got: Vec<u8> = Vec::new();
    loop {
        match r.chunk().await {
            Ok(Some(b)) => { if got.len() + b.len() > c::MAX_ANSWER { return down("the answer is too long"); } got.extend_from_slice(&b); }
            Ok(None) => break,
            Err(_) => return down("the answer was cut"),
        }
    }
    match serde_json::from_slice::<Value>(&got).ok().and_then(|v| shape(method, &v)) { Some(v) => crate::ok(v).into_response(), None => down("the answer has another shape") }
}

#[cfg(test)]
mod tests {
    use super::*;
    const ID: &str = "11111111-2222-4333-8444-555555555555";
    fn assertion(cd: &str) -> Value { json!({ "id": "x", "response": { "clientDataJSON": crate::ansign_core::b64url_encode(cd.as_bytes()), "signature": "AA" } }) }

    #[test]
    fn extra_fields_are_dropped_and_shapes_are_closed() {
        let (b, o) = body_of("issue", &json!({ "consent": ID, "purpose": "approve", "nonce": "ab".repeat(16), "user_id": "someone-else", "org": "x" })).unwrap();
        assert_eq!((b, o), (json!({ "consent": ID, "purpose": "approve", "nonce": "ab".repeat(16) }), None));
        for v in [json!({}), json!([]), json!(null), json!({ "consent": [ID], "purpose": "approve", "nonce": "ab" }), json!({ "consent": ID, "purpose": "own", "nonce": "ab".repeat(16) })] { assert!(body_of("issue", &v).is_none()); }
    }
    #[test]
    fn a_passkey_answer_counts_only_from_our_own_page_and_for_its_own_door() {
        let good = assertion(r#"{"type":"webauthn.get","origin":"https://www.anexomail.com","challenge":"x"}"#);
        assert_eq!(body_of("decide", &json!({ "stepup": ID, "decision": "approve", "assertion": good })).unwrap().1.as_deref(), Some("https://www.anexomail.com"));
        assert!(body_of("revoke", &json!({ "stepup": ID, "decision": "approve", "assertion": good })).is_none());
        for cd in [r#"{"type":"webauthn.get","origin":"https://evil.test"}"#, r#"{"type":"webauthn.create","origin":"https://anexomail.com"}"#, r#"{"type":"webauthn.get","origin":"https://anexomail.com","crossOrigin":true}"#, "not json"] {
            assert!(body_of("decide", &json!({ "stepup": ID, "decision": "deny", "assertion": assertion(cd) })).is_none(), "{cd}");
        }
        assert!(body_of("decide", &json!({ "stepup": ID, "decision": "deny", "assertion": { "response": { "clientDataJSON": "A".repeat(20_000) } } })).is_none());
    }
    #[test]
    fn the_answer_carries_only_named_fields() {
        let v = shape("inbox", &json!([{ "consent": ID, "case_ref": "C-1", "scope": "headers", "reason": "look\u{202e}", "minutes": 30, "status": "requested", "asked_at": 5, "window_end": null, "staff_email": "s@x" }, { "consent": "bad" }])).unwrap();
        assert_eq!(v["requests"].as_array().unwrap().len(), 1);
        // the biggest law: a row that asks for message content never reaches the screen
        let c = shape("inbox", &json!([{ "consent": ID, "case_ref": "C-2", "scope": "content", "reason": "x", "minutes": 15, "status": "requested", "asked_at": 5, "window_end": null }])).unwrap();
        assert_eq!(c["requests"].as_array().unwrap().len(), 0);
        assert!(v["requests"][0].get("staff_email").is_none() && v["requests"][0]["reason"] == "look");
        assert_eq!(v["allowed"], true);
        // the three real answers of the relay: an empty list, a person who may not decide, and anything else (never read as "no requests")
        assert_eq!(shape("inbox", &json!([])).unwrap(), json!({ "requests": [], "allowed": true }));
        assert_eq!(shape("inbox", &json!({ "outcome": "refused" })).unwrap(), json!({ "requests": [], "allowed": false }));
        for v in [json!({ "outcome": "unavailable" }), json!({}), json!(null), json!({ "requests": [] })] { assert!(shape("inbox", &v).is_none(), "{v}"); }
        assert_eq!(shape("decide", &json!({ "outcome": "ok", "secret": 1 })).unwrap(), json!({ "outcome": "ok" }));
        assert_eq!(shape("decide", &json!({ "error": "stack" })).unwrap(), json!({ "outcome": "unknown" }));
        assert!(shape("issue", &json!({ "stepup": ID, "challenge": "zz", "expires_at": 1 })).is_none());
    }
}
