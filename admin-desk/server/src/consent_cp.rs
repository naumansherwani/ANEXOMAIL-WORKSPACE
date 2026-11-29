// ANEXOMAIL ADMIN DESK consent_cp.rs (BL-46 B13 step Z4b-2, 24 Nov 2026): the Desk's CLIENT of the Control Plane consent door (audience desk-consent, HTTP/3, Rule 52). PURE building blocks, no door wired yet (Z4b-3 wires them).
// Three signed requests go out: push (a staff request goes DOWN to the customer's company), cancel (staff withdraw), poll (what did the customer answer). The answer must be signed by the Control Plane's own key, kind "consent", the same method,
// the same request id, fresh (15 s) and not older than the request; the shape is closed; a decision is read ONLY from a verified poll answer. Anything wrong = Reject::Unavailable (fail closed): a request then stays "requested", never approved.
// There is NO decide request here: the Desk cannot approve. It can only APPLY a verified customer decision (the Control Plane's decision_ref = the hash of its ledger line).
use crate::lookup::{ANS_DOMAIN, EXPIRY, FRESH, REQ_DOMAIN};
use crate::sign::{unhex, Signer};
use serde_json::{json, Value};

pub const AUD_CONSENT: &str = "desk-consent";
pub const CONSENT_PATH: &str = "/control/v1/consent";
pub const SCOPES: [&str; 3] = ["metadata", "headers", "content"];
pub const STATUSES: [&str; 6] = ["requested", "approved", "denied", "cancelled", "revoked", "expired"];

#[derive(Debug, PartialEq)]
pub enum Reject { Unavailable, Refused }

fn envelope(s: &Signer, body: Value) -> String {
    let body = body.to_string(); let sig = s.sign_raw(format!("{REQ_DOMAIN}\n{body}").as_bytes());
    json!({"kid": s.kid(), "body": body, "sig": sig}).to_string()
}
pub fn build_push(s: &Signer, rid: &str, employee: &str, consent: &str, company: &str, case_ref: &str, scope: &str, reason: &str, now: i64) -> String {
    envelope(s, json!({"aud": AUD_CONSENT, "method": "push", "request_id": rid, "employee_id": employee, "consent": consent, "company_ref": company, "case_ref": case_ref, "scope": scope, "reason": reason.trim(), "issued_at": now, "expires_at": now + EXPIRY}))
}
pub fn build_cancel(s: &Signer, rid: &str, employee: &str, consent: &str, now: i64) -> String {
    envelope(s, json!({"aud": AUD_CONSENT, "method": "cancel", "request_id": rid, "employee_id": employee, "consent": consent, "issued_at": now, "expires_at": now + EXPIRY}))
}
pub fn build_poll(s: &Signer, rid: &str, employee: &str, consents: &[String], now: i64) -> String {
    envelope(s, json!({"aud": AUD_CONSENT, "method": "poll", "request_id": rid, "employee_id": employee, "consents": consents, "issued_at": now, "expires_at": now + EXPIRY}))
}

/// Verify the Control Plane answer to ONE request; returns its `result`. Refused (the database said no) is its own outcome; every other fault is Unavailable.
pub fn accept(env: &str, cp_pub_hex: &str, request_id: &str, method: &str, issued: i64, now: i64) -> Result<Value, Reject> {
    use ed25519_dalek::{Signature, Verifier, VerifyingKey};
    let e: Value = serde_json::from_str(env).map_err(|_| Reject::Unavailable)?;
    let body = e["body"].as_str().ok_or(Reject::Unavailable)?;
    let sig = unhex(e["sig"].as_str().ok_or(Reject::Unavailable)?).ok_or(Reject::Unavailable)?;
    let vk = unhex(cp_pub_hex).and_then(|b| <[u8; 32]>::try_from(b).ok()).and_then(|b| VerifyingKey::from_bytes(&b).ok()).ok_or(Reject::Unavailable)?;
    let sig = Signature::from_slice(&sig).map_err(|_| Reject::Unavailable)?;
    vk.verify(format!("{ANS_DOMAIN}\n{body}").as_bytes(), &sig).map_err(|_| Reject::Unavailable)?;
    let b: Value = serde_json::from_str(body).map_err(|_| Reject::Unavailable)?;
    if b["kind"].as_str() != Some("consent") || b["method"].as_str() != Some(method) || b["request_id"].as_str() != Some(request_id) { return Err(Reject::Unavailable); }
    let at = b["answered_at"].as_i64().ok_or(Reject::Unavailable)?;
    if at > now + 5 || now - at > FRESH || at < issued - 2 { return Err(Reject::Unavailable); }
    match b["refused"].as_bool() { Some(true) => return Err(Reject::Refused), Some(false) => {}, None => return Err(Reject::Unavailable) }
    let r = b["result"].clone(); if r.is_null() { return Err(Reject::Unavailable); }
    Ok(r)
}

fn uuid_ok(s: &str) -> bool { s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_digit() || (b'a'..=b'f').contains(&b) }) }
fn keys_are(v: &Value, want: &[&str]) -> bool { v.as_object().map(|m| m.len() == want.len() && want.iter().all(|k| m.contains_key(*k))).unwrap_or(false) }

/// A push / cancel result: exactly {consent, status}; the consent id must be the one asked about.
pub fn check_status(r: &Value, consent: &str) -> Result<String, Reject> {
    if !keys_are(r, &["consent", "status"]) || r["consent"].as_str() != Some(consent) { return Err(Reject::Unavailable); }
    r["status"].as_str().filter(|s| STATUSES.contains(s)).map(str::to_string).ok_or(Reject::Unavailable)
}

/// What the Desk may DO with one verified poll row. Decide carries the Control Plane's decision_ref (64 hex) which the Desk stores as the consent reference.
#[derive(Debug, PartialEq, Clone)]
pub enum Act { Wait, Approve { window_end: i64, decision_ref: String }, Deny { decision_ref: String }, Revoke { window_end: i64 }, Expire, Cancelled }

/// The poll result: an array of rows, each with exactly {consent, status, window_start, window_end, decision_ref}, only for the ids asked, no repeats, closed statuses, and a window only where a window can exist.
pub fn check_poll(r: &Value, asked: &[String]) -> Result<Vec<(String, Act)>, Reject> {
    let a = r.as_array().ok_or(Reject::Unavailable)?; let mut out: Vec<(String, Act)> = Vec::new();
    for row in a {
        if !keys_are(row, &["consent", "status", "window_start", "window_end", "decision_ref"]) { return Err(Reject::Unavailable); }
        let id = row["consent"].as_str().filter(|s| uuid_ok(s) && asked.iter().any(|x| x == s)).ok_or(Reject::Unavailable)?.to_string();
        if out.iter().any(|(i, _)| *i == id) { return Err(Reject::Unavailable); }
        let st = row["status"].as_str().filter(|s| STATUSES.contains(s)).ok_or(Reject::Unavailable)?;
        let (ws, we) = (row["window_start"].as_i64(), row["window_end"].as_i64());
        let dref = row["decision_ref"].as_str().filter(|d| d.len() == 64 && d.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))).map(str::to_string);
        let has_window = matches!(st, "approved" | "revoked" | "expired");
        if has_window != (ws.is_some() && we.is_some()) || (!has_window && (row["window_start"].as_i64().is_some() || row["window_end"].as_i64().is_some())) { return Err(Reject::Unavailable); }
        if let (Some(s), Some(e)) = (ws, we) { if e < s || e - s > 3600 { return Err(Reject::Unavailable); } }
        let act = match st {
            "requested" => Act::Wait,
            "approved" => Act::Approve { window_end: we.ok_or(Reject::Unavailable)?, decision_ref: dref.ok_or(Reject::Unavailable)? },
            "denied" => Act::Deny { decision_ref: dref.ok_or(Reject::Unavailable)? },
            "revoked" => Act::Revoke { window_end: we.ok_or(Reject::Unavailable)? },
            "expired" => Act::Expire,
            _ => Act::Cancelled,
        };
        out.push((id, act));
    }
    Ok(out)
}

// ---- Z4b-3 (29 Nov 2026): THE WORKERS. SQL AD40 is the outbox; these two loops are its relay. Rust + Tokio + HTTP/3, Rule 52 (every request signed, every answer verified before it is read).
// One tick = claim a few outbox rows (the database re-reads the company, a moved company is never handed out), send each ONE signed request, mark it with a closed word; then poll the Control Plane for the consents that were pushed and apply
// each VERIFIED decision through the database door desk.fadm_consent_apply (which compares the case and the company again). The Control Plane not configured or not answering = nothing happens: requests stay requested, nothing is approved (fail closed).
#[derive(Debug, PartialEq)]
pub struct Claim { pub outbox: i64, pub kind: String, pub consent: String, pub employee: String, pub push: Option<crate::consent::PushArgs> }
/// One database row `outbox_id|kind|consent|employee|case_ref|tenant|scope|reason` (reason last). A push must carry a full strict argument set; a cancel carries none. Anything odd = None = the row is not sent.
pub fn parse_claim(row: &str) -> Option<Claim> {
    let mut it = row.trim_end_matches('\n').splitn(8, '|');
    let (id, kind, consent, employee, case, tenant, scope, reason) = (it.next()?, it.next()?, it.next()?, it.next()?, it.next()?, it.next()?, it.next()?, it.next()?);
    let outbox = id.parse::<i64>().ok().filter(|n| *n > 0)?;
    if !uuid_ok(consent) || !uuid_ok(employee) { return None; }
    match kind {
        "push" => Some(Claim { outbox, kind: kind.into(), consent: consent.into(), employee: employee.into(), push: Some(crate::consent::parse_push_args(&format!("{case}|{tenant}|{scope}|{reason}"))?) }),
        "cancel" if case.is_empty() && tenant.is_empty() && scope.is_empty() && reason.is_empty() => Some(Claim { outbox, kind: kind.into(), consent: consent.into(), employee: employee.into(), push: None }),
        _ => None,
    }
}
/// What the database door needs for one verified customer decision: (act word, decision ref or empty, window end in seconds or 0). Wait and Cancelled are not applied at all.
pub fn apply_args(a: &Act) -> Option<(&'static str, String, i64)> {
    match a {
        Act::Wait | Act::Cancelled => None,
        Act::Approve { window_end, decision_ref } => Some(("approve", decision_ref.clone(), *window_end)),
        Act::Deny { decision_ref } => Some(("deny", decision_ref.clone(), 0)),
        Act::Revoke { window_end } => Some(("revoke", String::new(), *window_end)),
        Act::Expire => Some(("expire", String::new(), 0)),
    }
}
/// The closed word the outbox is marked with after ONE signed request: sent, refused (the Control Plane database said no: never retried) or unavailable (retried with a backoff).
pub fn outbox_word(r: Result<String, Reject>) -> &'static str { match r { Ok(_) => "sent", Err(Reject::Refused) => "refused", Err(Reject::Unavailable) => "unavailable" } }

async fn send_one(p: &crate::lookup::Plane, s: &Signer, cp_pub: &str, c: &Claim, now: i64) -> &'static str {
    let rid = crate::lookup::uuid4();
    let (env, method) = match &c.push {
        Some(a) => (build_push(s, &rid, &c.employee, &c.consent, &a.tenant, &a.case_ref, &a.scope, &a.reason, now), "push"),
        None => (build_cancel(s, &rid, &c.employee, &c.consent, now), "cancel"),
    };
    let Some(ans) = p.ask_path(CONSENT_PATH, &env).await else { return "unavailable" };
    outbox_word(accept(&ans, cp_pub, &rid, method, now, crate::signed::now_secs()).and_then(|r| check_status(&r, &c.consent)))
}

/// The relay loop. Every 5 s: send what the outbox hands out, then poll and apply. One failing step never stops the loop.
pub async fn outbox_worker() {
    use crate::door::{connect, lit, rows};
    let mut tick = tokio::time::interval(std::time::Duration::from_secs(5));
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
    loop {
        tick.tick().await;
        let p = crate::lookup::plane(); if matches!(p, crate::lookup::Plane::Off) { continue; }
        let Some(s) = crate::signed::signer() else { continue };
        let cp = crate::lookup::cp_pub();
        let Ok(c) = connect().await else { continue };
        // 1) push and cancel
        let q = "select outbox_id::text || '|' || kind || '|' || consent_id::text || '|' || employee::text || '|' || coalesce(case_ref, '') || '|' || coalesce(tenant_id::text, '') || '|' || coalesce(scope, '') || '|' || coalesce(reason, '') from desk.consent_outbox_claim(5)";
        if let Ok(v) = rows(&c, q).await {
            for r in v {
                let Some(line) = r.get(0) else { continue };
                let Some(cl) = parse_claim(line) else { eprintln!("desk consent outbox: a claimed row had an odd shape and was not sent"); continue };
                let w = send_one(&p, s, &cp, &cl, crate::signed::now_secs()).await;
                if let Err(e) = rows(&c, &format!("select desk.consent_outbox_done({}::bigint, {})", cl.outbox, lit(w))).await { eprintln!("desk consent outbox: marking failed: {e}"); }
            }
        }
        // 2) poll and apply
        let Ok(v) = rows(&c, "select consent_id::text || '|' || employee::text from desk.consent_poll_list()").await else { continue };
        let mut by_emp: std::collections::BTreeMap<String, Vec<String>> = std::collections::BTreeMap::new();
        for r in v { if let Some((cid, emp)) = r.get(0).and_then(|l| l.split_once('|')) { if uuid_ok(cid) && uuid_ok(emp) { by_emp.entry(emp.to_string()).or_default().push(cid.to_string()); } } }
        for (emp, ids) in by_emp {
            let rid = crate::lookup::uuid4(); let now = crate::signed::now_secs();
            let env = build_poll(s, &rid, &emp, &ids, now);
            let Some(ans) = p.ask_path(CONSENT_PATH, &env).await else { continue };
            let Ok(res) = accept(&ans, &cp, &rid, "poll", now, crate::signed::now_secs()) else { continue };
            let Ok(acts) = check_poll(&res, &ids) else { continue };
            for (id, act) in acts {
                let Some((word, dref, we)) = apply_args(&act) else { continue };
                let q = format!("select desk.fadm_consent_apply({}::uuid, {}, nullif({}, ''), to_timestamp(nullif({}, 0)))::text", lit(&id), lit(word), lit(&dref), we);
                match rows(&c, &q).await { Ok(v) => { if let Some(w) = v.first().and_then(|r| r.get(0)) { if w != "noop" { eprintln!("desk consent: applied {word} -> {w}"); } } } Err(e) => eprintln!("desk consent: apply failed: {e}") }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*; use crate::sign::hex; use ed25519_dalek::{Signer as _, SigningKey};
    const U1: &str = "aaaaaaaa-0000-4000-8000-000000000001"; const U2: &str = "bbbbbbbb-0000-4000-8000-000000000002"; const RID: &str = "11111111-2222-4333-8444-555555555555";
    fn cp() -> (SigningKey, String) { let k = SigningKey::from_bytes(&[7u8; 32]); let p = hex(k.verifying_key().as_bytes()); (k, p) }
    fn ans(k: &SigningKey, rid: &str, method: &str, at: i64, result: Value, refused: bool) -> String {
        let body = json!({"kind": "consent", "method": method, "request_id": rid, "answered_at": at, "result": result, "refused": refused}).to_string();
        json!({"body": body, "sig": hex(&k.sign(format!("{ANS_DOMAIN}\n{body}").as_bytes()).to_bytes())}).to_string()
    }
    fn dref() -> String { "ab".repeat(32) }
    #[test] fn the_three_requests_are_signed_bound_to_desk_consent_and_expire_in_60s() {
        let s = Signer::from_seed_hex(&"03".repeat(32)).unwrap();
        for (env, m) in [(build_push(&s, RID, "e1", U1, U2, "CASE-0001", "metadata", " customer says mail is missing since noon ", 1000), "push"), (build_cancel(&s, RID, "e1", U1, 1000), "cancel"), (build_poll(&s, RID, "e1", &[U1.to_string()], 1000), "poll")] {
            let e: Value = serde_json::from_str(&env).unwrap(); let b: Value = serde_json::from_str(e["body"].as_str().unwrap()).unwrap();
            assert_eq!((b["aud"].as_str(), b["method"].as_str(), b["expires_at"].as_i64().unwrap() - b["issued_at"].as_i64().unwrap()), (Some(AUD_CONSENT), Some(m), 60));
            assert!(b.get("decision").is_none() && b.get("approve").is_none(), "the Desk cannot send a decision");
        }
        let e: Value = serde_json::from_str(&build_push(&s, RID, "e1", U1, U2, "CASE-0001", "metadata", " padded reason that is long enough ", 1000)).unwrap(); assert_eq!(serde_json::from_str::<Value>(e["body"].as_str().unwrap()).unwrap()["reason"], "padded reason that is long enough");
    }
    #[test] fn a_good_answer_is_accepted_and_every_fault_fails_closed() {
        let (k, p) = cp(); let r = json!({"consent": U1, "status": "requested"});
        assert_eq!(accept(&ans(&k, RID, "push", 1010, r.clone(), false), &p, RID, "push", 1000, 1012).unwrap(), r);
        let bad = |e: String, m: &str, rid: &str, iss: i64, now: i64| accept(&e, &p, rid, m, iss, now);
        assert_eq!(bad(ans(&SigningKey::from_bytes(&[9u8; 32]), RID, "push", 1010, r.clone(), false), "push", RID, 1000, 1012), Err(Reject::Unavailable), "wrong key");
        assert_eq!(bad(ans(&k, RID, "cancel", 1010, r.clone(), false), "push", RID, 1000, 1012), Err(Reject::Unavailable), "wrong method");
        assert_eq!(bad(ans(&k, "other-id-0000", "push", 1010, r.clone(), false), "push", RID, 1000, 1012), Err(Reject::Unavailable), "wrong request id");
        assert_eq!(bad(ans(&k, RID, "push", 1010, r.clone(), false), "push", RID, 1000, 1030), Err(Reject::Unavailable), "stale (older than 15 s)");
        assert_eq!(bad(ans(&k, RID, "push", 990, r.clone(), false), "push", RID, 1000, 1005), Err(Reject::Unavailable), "older than the request it answers");
        assert_eq!(bad(ans(&k, RID, "push", 1100, r.clone(), false), "push", RID, 1000, 1012), Err(Reject::Unavailable), "from the future");
        assert_eq!(bad(ans(&k, RID, "push", 1010, Value::Null, false), "push", RID, 1000, 1012), Err(Reject::Unavailable), "no result");
        assert_eq!(bad(ans(&k, RID, "push", 1010, Value::Null, true), "push", RID, 1000, 1012), Err(Reject::Refused), "the database refused");
        assert_eq!(bad("not json".into(), "push", RID, 1000, 1012), Err(Reject::Unavailable));
        let census = json!({"body": json!({"kind": "census", "request_id": RID, "answered_at": 1010, "census": {}, "refused": false}).to_string(), "sig": "00"}).to_string(); assert_eq!(bad(census, "push", RID, 1000, 1012), Err(Reject::Unavailable));
    }
    #[test] fn push_and_cancel_results_have_one_closed_shape() {
        assert_eq!(check_status(&json!({"consent": U1, "status": "requested"}), U1).unwrap(), "requested");
        assert_eq!(check_status(&json!({"consent": U1, "status": "approved"}), U1).unwrap(), "approved");
        for v in [json!({"consent": U2, "status": "requested"}), json!({"consent": U1, "status": "maybe"}), json!({"consent": U1, "status": "requested", "x": 1}), json!({"consent": U1}), json!([1])] { assert_eq!(check_status(&v, U1), Err(Reject::Unavailable)); }
    }
    fn row(id: &str, st: &str, ws: Value, we: Value, dr: Value) -> Value { json!({"consent": id, "status": st, "window_start": ws, "window_end": we, "decision_ref": dr}) }
    #[test] fn a_poll_turns_into_exactly_the_acts_the_customer_decided() {
        let ids = vec![U1.to_string(), U2.to_string()];
        let r = json!([row(U1, "approved", json!(1000), json!(2800), json!(dref())), row(U2, "requested", Value::Null, Value::Null, Value::Null)]);
        assert_eq!(check_poll(&r, &ids).unwrap(), vec![(U1.to_string(), Act::Approve { window_end: 2800, decision_ref: dref() }), (U2.to_string(), Act::Wait)]);
        assert_eq!(check_poll(&json!([row(U1, "denied", Value::Null, Value::Null, json!(dref()))]), &ids).unwrap()[0].1, Act::Deny { decision_ref: dref() });
        assert_eq!(check_poll(&json!([row(U1, "revoked", json!(1000), json!(1500), json!(dref()))]), &ids).unwrap()[0].1, Act::Revoke { window_end: 1500 });
        assert_eq!(check_poll(&json!([row(U1, "expired", json!(1000), json!(2800), json!(dref()))]), &ids).unwrap()[0].1, Act::Expire);
        assert_eq!(check_poll(&json!([row(U1, "cancelled", Value::Null, Value::Null, Value::Null)]), &ids).unwrap()[0].1, Act::Cancelled);
        assert_eq!(check_poll(&json!([]), &ids).unwrap(), vec![]);
    }
    #[test] fn a_forged_or_odd_poll_never_approves() {
        let ids = vec![U1.to_string()];
        let no = |v: Value| assert_eq!(check_poll(&v, &ids), Err(Reject::Unavailable), "{v}");
        no(json!([row(U2, "approved", json!(1000), json!(2800), json!(dref()))]));                       // an id nobody asked about
        no(json!([row(U1, "approved", json!(1000), json!(2800), Value::Null)]));                         // approved without a decision reference
        no(json!([row(U1, "approved", json!(1000), json!(2800), json!("short"))]));                      // bad reference
        no(json!([row(U1, "approved", Value::Null, Value::Null, json!(dref()))]));                       // approved without a window
        no(json!([row(U1, "approved", json!(1000), json!(9000), json!(dref()))]));                       // window longer than 60 minutes
        no(json!([row(U1, "approved", json!(2800), json!(1000), json!(dref()))]));                       // window ends before it starts
        no(json!([row(U1, "requested", json!(1000), json!(2800), Value::Null)]));                        // a waiting request cannot carry a window
        no(json!([row(U1, "granted", Value::Null, Value::Null, Value::Null)]));                          // unknown status
        no(json!([row(U1, "requested", Value::Null, Value::Null, Value::Null), row(U1, "requested", Value::Null, Value::Null, Value::Null)])); // repeated id
        no(json!([{"consent": U1, "status": "requested", "window_start": null, "window_end": null, "decision_ref": null, "approve": true}])); // extra field
        no(json!({"consent": U1}));                                                                       // not an array
    }

    #[test] fn a_claim_row_is_read_strictly() {
        let c = "7|push|3f2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e10|4a2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e11|CASE-231123-00001|3f2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e12|metadata|customer asked us to look at the delay";
        let k = parse_claim(c).expect("good push"); assert_eq!(k.outbox, 7); assert_eq!(k.kind, "push"); assert_eq!(k.push.unwrap().scope, "metadata");
        let x = parse_claim("8|cancel|3f2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e10|4a2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e11||||").expect("good cancel"); assert!(x.push.is_none());
        for bad in ["", "0|push|a|b|c|d|e|f", "7|push|3f2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e10|4a2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e11|CASE-1||metadata|customer asked us to look at it",
            "7|dance|3f2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e10|4a2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e11||||", "8|cancel|3f2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e10|4a2b8c1e-5a77-4c0d-9a41-0d6a3c9b7e11|CASE-1|||"] {
            assert!(parse_claim(bad).is_none(), "{bad}");
        }
    }
    #[test] fn a_verified_decision_becomes_exactly_one_door_call() {
        let d = "ab".repeat(32);
        assert_eq!(apply_args(&Act::Approve { window_end: 1700000600, decision_ref: d.clone() }), Some(("approve", d.clone(), 1700000600)));
        assert_eq!(apply_args(&Act::Deny { decision_ref: d.clone() }), Some(("deny", d, 0)));
        assert_eq!(apply_args(&Act::Revoke { window_end: 5 }), Some(("revoke", String::new(), 5)));
        assert_eq!(apply_args(&Act::Expire), Some(("expire", String::new(), 0)));
        assert!(apply_args(&Act::Wait).is_none() && apply_args(&Act::Cancelled).is_none(), "waiting and cancelled are never applied");
    }
    #[test] fn the_outbox_word_is_closed_and_refused_is_never_retried() {
        assert_eq!(outbox_word(Ok("requested".into())), "sent");
        assert_eq!(outbox_word(Err(Reject::Refused)), "refused");
        assert_eq!(outbox_word(Err(Reject::Unavailable)), "unavailable");
    }
    #[test] fn the_workers_use_only_the_database_doors_and_never_decide() {
        let src = include_str!("consent_cp.rs");
        assert!(src.contains("consent_outbox_claim") && src.contains("consent_outbox_done") && src.contains("fadm_consent_apply") && src.contains("consent_poll_list"));
        let needle = ["fadm_consent", "_decide("].concat();      // built in two pieces so this test does not find itself
        assert!(!src.contains(&needle), "the Rust side never calls decide itself: only the apply door does, after it compares the company");
        assert!(include_str!("../../sql/AD40.sql").contains("SKIP LOCKED"));
    }
}
