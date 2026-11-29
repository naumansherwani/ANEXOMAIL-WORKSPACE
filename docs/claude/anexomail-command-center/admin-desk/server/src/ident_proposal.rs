// ANEXOMAIL ADMIN DESK ident_proposal.rs (BL-46 B13 step T4I-5, 29 Nov 2026): the STAFF doors of the company registry number WRITE flow = PROPOSAL + CONFIRM. Rust + Axum + Tokio, Rule 52 (sealed router: RFC 9421 signature + MAC + live Desk session + DBSC).
// SQL: AD36 (desk.company_identifier_* SECURITY DEFINER doors; the app role has NO table right and NO direct execute on company_identifier_set / _end any more). The DATABASE decides: case.assign on both people, proposer <> decider (table CHECK, NIST AC-5),
// the confirmation is bound to the payload hash the checker's screen showed, one approval = one execution, approval only through the ONE writer (AD35). FIVE doors: propose, end, decide, withdraw, pending.
// t4i5_actor_is_session: the actor is ALWAYS the signed-in staff person from the session, never a body field (deny_unknown_fields); that is what puts the SECOND person in his OWN session.
// RULE 52 COMBO: S = every answer is one closed JSON shape on the sealed router and is kernel-verified in the browser; M = no mail path; L = the database writes one identp.* line per step (ids, kind word, a 12-character hash, closed words, NEVER the number); this file logs no number.
// The company must exist: the UUID is asked of the Control Plane (signed, tenant_cp.rs) BEFORE a proposal is made. Unknown = "no_tenant", no answer = 503 (nothing is proposed on a guess).
use crate::bridge::owner;
use crate::door::{lit, rows};
use crate::registry::{nil_uuid, number_ok, registry_ok, uuid_ok, word};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn unavailable() -> Response { err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }

/// The closed words of each AD36 door; anything else becomes "refused" (fail closed).
pub const PROPOSE_WORDS: [&str; 13] = ["proposed", "not_active_staff", "no_right", "bad_tenant", "no_register", "bad_number", "wrong_shape", "already", "taken", "already_open", "too_many_open", "no_tenant", "refused"];
pub const END_WORDS: [&str; 9] = ["proposed", "not_active_staff", "no_right", "no_identifier", "bad_reason", "already", "already_open", "too_many_open", "refused"];
pub const DECIDE_WORDS: [&str; 12] = ["confirmed", "denied", "expired", "no_proposal", "already_decided", "same_person", "no_right", "not_active_staff", "payload_changed", "writer_refused", "bad_call", "refused"];
pub const WITHDRAW_WORDS: [&str; 6] = ["withdrawn", "not_active_staff", "no_proposal", "not_proposer", "already_decided", "refused"];
pub const END_REASONS: [&str; 2] = ["withdrawn", "wrong"];

/// The payload hash the checker's screen shows: exactly 12 lowercase hex characters (the SQL door compares it again).
pub fn hash_ok(s: &str) -> bool { s.len() == 12 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
pub fn identifier_ok(id: i64) -> bool { id > 0 }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ProposeIn { tenant_id: String, registry_id: i64, number: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct EndIn { identifier_id: i64, why: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct DecideIn { proposal_id: String, confirm: bool, #[serde(default)] seen: Option<String> }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct WithdrawIn { proposal_id: String }

fn propose_ok(b: &ProposeIn) -> bool { uuid_ok(&b.tenant_id) && !nil_uuid(&b.tenant_id) && registry_ok(b.registry_id) && number_ok(&b.number) }
fn end_ok(b: &EndIn) -> bool { identifier_ok(b.identifier_id) && END_REASONS.contains(&b.why.as_str()) }
/// A confirmation must carry the hash the checker saw; a denial needs none.
fn decide_ok(b: &DecideIn) -> bool { uuid_ok(&b.proposal_id) && match (&b.seen, b.confirm) { (Some(h), _) => hash_ok(h), (None, false) => true, (None, true) => false } }
fn status_of(w: &str) -> StatusCode { if matches!(w, "proposed" | "confirmed" | "denied" | "withdrawn") { StatusCode::OK } else if w == "refused" { StatusCode::FORBIDDEN } else { StatusCode::CONFLICT } }

/// Reads "outcome|proposal_id|payload_hash" of a propose door into a closed answer.
fn propose_answer(raw: &str, list: &[&'static str]) -> Response {
    let mut it = raw.splitn(3, '|');
    let w = word(it.next(), list); let id = it.next().unwrap_or(""); let h = it.next().unwrap_or("");
    if w == "proposed" {
        if uuid_ok(id) && hash_ok(h) { out(StatusCode::OK, serde_json::json!({"outcome": w, "proposal_id": id, "payload_hash": h}).to_string()) } else { out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": "refused"}).to_string()) }
    } else { out(status_of(w), serde_json::json!({"outcome": w}).to_string()) }
}

/// POST /desk/v1/identifier/propose {tenant_id, registry_id, number}: 200 {outcome:"proposed", proposal_id, payload_hash}; 409 {outcome: closed word}.
pub async fn propose(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<ProposeIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !propose_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    // T4e: is this company real? asked of the Control Plane first (signed, never cached). Unknown = no_tenant; no answer = nothing is proposed.
    match crate::tenant_cp::ask(&o, &b.tenant_id).await {
        Ok(crate::tenant_cp::Tenant::Exists(_)) => {}
        Ok(crate::tenant_cp::Tenant::Missing) => return out(StatusCode::CONFLICT, serde_json::json!({"outcome": "no_tenant"}).to_string()),
        Err(crate::tenant_cp::Reject::Refused) => return err(StatusCode::FORBIDDEN, "refused"),
        Err(crate::tenant_cp::Reject::Unavailable) => { eprintln!("desk identifier: the Control Plane could not confirm the company"); return unavailable(); }
    }
    let q = format!("select outcome || '|' || coalesce(proposal_id::text, '') || '|' || coalesce(payload_hash, '') from desk.company_identifier_propose_set('{o}'::uuid, '{}'::uuid, {}::bigint, {})", b.tenant_id, b.registry_id, lit(b.number.trim()));
    match rows(&c, &q).await {
        Ok(v) => propose_answer(v.first().and_then(|r| r.get(0)).unwrap_or(""), &PROPOSE_WORDS),
        Err(e) => { eprintln!("desk identifier: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/identifier/end {identifier_id, why}: propose to end a live number as withdrawn or wrong. 200 {outcome:"proposed", proposal_id, payload_hash}; 409 {outcome: closed word}.
pub async fn end(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<EndIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !end_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select outcome || '|' || coalesce(proposal_id::text, '') || '|' || coalesce(payload_hash, '') from desk.company_identifier_propose_end('{o}'::uuid, {}::bigint, {})", b.identifier_id, lit(&b.why));
    match rows(&c, &q).await {
        Ok(v) => propose_answer(v.first().and_then(|r| r.get(0)).unwrap_or(""), &END_WORDS),
        Err(e) => { eprintln!("desk identifier: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/identifier/decide {proposal_id, confirm, seen?}: a DIFFERENT person confirms (with the payload hash his screen showed) or denies. 200 {outcome:"confirmed"|"denied"}; 409 {outcome: closed word}.
pub async fn decide(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<DecideIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !decide_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let seen = match &b.seen { Some(s) => lit(s), None => "NULL".to_string() };
    let q = format!("select desk.company_identifier_decide('{o}'::uuid, '{}'::uuid, {}, {})", b.proposal_id, if b.confirm { "true" } else { "false" }, seen);
    match rows(&c, &q).await {
        Ok(v) => { let w = word(v.first().and_then(|r| r.get(0)), &DECIDE_WORDS); out(status_of(w), serde_json::json!({"outcome": w}).to_string()) }
        Err(e) => { eprintln!("desk identifier: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/identifier/withdraw {proposal_id}: only the proposer. 200 {outcome:"withdrawn"}; 409 {outcome: closed word}.
pub async fn withdraw(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<WithdrawIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !uuid_ok(&b.proposal_id) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    match rows(&c, &format!("select desk.company_identifier_withdraw('{o}'::uuid, '{}'::uuid)", b.proposal_id)).await {
        Ok(v) => { let w = word(v.first().and_then(|r| r.get(0)), &WITHDRAW_WORDS); out(status_of(w), serde_json::json!({"outcome": w}).to_string()) }
        Err(e) => { eprintln!("desk identifier: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/identifier/pending {}: the open proposals a person with case.assign may see: the exact register, number and company, the payload hash to send back, seconds left, mine. The company NAME comes from the Control Plane.
pub async fn pending(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 64 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let q = format!("select coalesce(json_agg(t), '[]'::json)::text from (select proposal_id, kind, tenant_id, registry_id, register_name, country_code, number_norm, identifier_id, end_why, payload_hash, proposer_role, seconds_left, mine from desk.company_identifier_pending('{o}'::uuid)) t");
    match rows(&c, &q).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)) {
            Some(j) if j.starts_with('[') => out(StatusCode::OK, with_names(&o, j).await),
            _ => err(StatusCode::FORBIDDEN, "not_allowed"),   // the database answered NULL or nothing: the person has no case.assign
        },
        Err(e) => { eprintln!("desk identifier: db: {e}"); unavailable() }
    }
}

/// Adds the company NAME to every pending item, asked of the Control Plane (one signed question per distinct company, at most 20, never cached). name_state = ok | missing | unavailable.
async fn with_names(owner: &str, j: &str) -> String {
    let Ok(mut items) = serde_json::from_str::<Vec<serde_json::Value>>(j) else { return format!("{{\"items\":{j}}}") };
    let mut seen: Vec<(String, (&'static str, Option<String>))> = Vec::new();
    for it in items.iter_mut().take(20) {
        let t = it["tenant_id"].as_str().unwrap_or("").to_string();
        let got = match seen.iter().find(|(k, _)| *k == t) { Some((_, v)) => v.clone(), None => {
            let v = if uuid_ok(&t) { match crate::tenant_cp::ask(owner, &t).await { Ok(crate::tenant_cp::Tenant::Exists(n)) => ("ok", Some(n)), Ok(crate::tenant_cp::Tenant::Missing) => ("missing", None), Err(_) => ("unavailable", None) } } else { ("missing", None) };
            seen.push((t.clone(), v.clone())); v } };
        it["name_state"] = serde_json::json!(got.0); it["tenant_name"] = match got.1 { Some(n) => serde_json::json!(n), None => serde_json::Value::Null };
    }
    serde_json::json!({"items": items}).to_string()
}

#[cfg(test)]
mod tests {
    use super::*;
    fn good() -> ProposeIn { ProposeIn { tenant_id: "123e4567-e89b-12d3-a456-426614174000".into(), registry_id: 7, number: "0123456".into() } }
    #[test] fn propose_shape_blocks_odd_input() {
        assert!(propose_ok(&good()));
        for f in [|c: &mut ProposeIn| c.tenant_id = "not-a-uuid".into(), |c: &mut ProposeIn| c.tenant_id = "00000000-0000-0000-0000-000000000000".into(), |c: &mut ProposeIn| c.registry_id = 0,
            |c: &mut ProposeIn| c.registry_id = -3, |c: &mut ProposeIn| c.number = "".into(), |c: &mut ProposeIn| c.number = "12\n34".into(), |c: &mut ProposeIn| c.number = "x".repeat(81),
            |c: &mut ProposeIn| c.number = "a'; drop table x;--\u{0}".into()] { let mut c = good(); f(&mut c); assert!(!propose_ok(&c)); }
    }
    #[test] fn end_shape_blocks_odd_input() {
        assert!(end_ok(&EndIn { identifier_id: 5, why: "wrong".into() })); assert!(end_ok(&EndIn { identifier_id: 5, why: "withdrawn".into() }));
        assert!(!end_ok(&EndIn { identifier_id: 0, why: "wrong".into() })); assert!(!end_ok(&EndIn { identifier_id: 5, why: "because".into() })); assert!(!end_ok(&EndIn { identifier_id: 5, why: "".into() }));
    }
    #[test] fn a_confirmation_needs_the_hash_the_checker_saw() {
        let id = "123e4567-e89b-12d3-a456-426614174000".to_string();
        assert!(decide_ok(&DecideIn { proposal_id: id.clone(), confirm: true, seen: Some("0123456789ab".into()) }));
        assert!(!decide_ok(&DecideIn { proposal_id: id.clone(), confirm: true, seen: None }), "no hash, no confirmation");
        assert!(decide_ok(&DecideIn { proposal_id: id.clone(), confirm: false, seen: None }), "a denial needs no hash");
        for bad in ["0123456789AB", "0123456789a", "0123456789abc", "0123456789a'", "          ab"] { assert!(!decide_ok(&DecideIn { proposal_id: id.clone(), confirm: true, seen: Some(bad.into()) }), "{bad}"); }
        assert!(!decide_ok(&DecideIn { proposal_id: "x".into(), confirm: false, seen: None }));
    }
    #[test] fn bodies_reject_unknown_fields_and_a_forged_actor() {
        assert!(serde_json::from_str::<ProposeIn>(r#"{"tenant_id":"123e4567-e89b-12d3-a456-426614174000","registry_id":7,"number":"1"}"#).is_ok());
        assert!(serde_json::from_str::<ProposeIn>(r#"{"tenant_id":"123e4567-e89b-12d3-a456-426614174000","registry_id":7,"number":"1","actor":"x"}"#).is_err(), "the actor is the session, never a body field");
        assert!(serde_json::from_str::<ProposeIn>(r#"{"tenant_id":"123e4567-e89b-12d3-a456-426614174000","registry_id":7,"number":"1","second":"x"}"#).is_err(), "the second person is never named by the caller");
        assert!(serde_json::from_str::<DecideIn>(r#"{"proposal_id":"123e4567-e89b-12d3-a456-426614174000","confirm":true,"seen":"0123456789ab","decided_by":"x"}"#).is_err());
        assert!(serde_json::from_str::<DecideIn>(r#"{"proposal_id":"123e4567-e89b-12d3-a456-426614174000","confirm":"yes"}"#).is_err());
        assert!(serde_json::from_str::<EndIn>(r#"{"identifier_id":"5","why":"wrong"}"#).is_err());
        assert!(serde_json::from_str::<WithdrawIn>(r#"{"proposal_id":5}"#).is_err());
    }
    #[test] fn an_unknown_database_word_fails_closed() {
        assert_eq!(word(Some("confirmed"), &DECIDE_WORDS), "confirmed");
        assert_eq!(word(Some("hacked"), &DECIDE_WORDS), "refused"); assert_eq!(word(None, &DECIDE_WORDS), "refused");
        assert_eq!(word(Some("proposed"), &DECIDE_WORDS), "refused", "a word of another door is not accepted");
        assert_eq!(word(Some("withdrawn"), &WITHDRAW_WORDS), "withdrawn"); assert_eq!(word(Some("taken"), &END_WORDS), "refused"); assert_eq!(word(Some("taken"), &PROPOSE_WORDS), "taken");
        assert_eq!(word(Some("payload_changed"), &DECIDE_WORDS), "payload_changed");
    }
    #[test] fn http_status_follows_the_word() {
        for w in ["proposed", "confirmed", "denied", "withdrawn"] { assert_eq!(status_of(w), StatusCode::OK); }
        assert_eq!(status_of("refused"), StatusCode::FORBIDDEN);
        for w in ["same_person", "no_right", "already_decided", "expired", "already_open", "too_many_open", "payload_changed", "writer_refused", "taken", "already"] { assert_eq!(status_of(w), StatusCode::CONFLICT); }
    }
    #[test] fn a_propose_answer_is_shaped_or_refused() {
        let r = propose_answer("proposed|123e4567-e89b-12d3-a456-426614174000|0123456789ab", &PROPOSE_WORDS); assert_eq!(r.status(), StatusCode::OK);
        assert_eq!(propose_answer("proposed||", &PROPOSE_WORDS).status(), StatusCode::FORBIDDEN, "a proposal without id and hash is never shown as proposed");
        assert_eq!(propose_answer("proposed|123e4567-e89b-12d3-a456-426614174000|ZZ", &PROPOSE_WORDS).status(), StatusCode::FORBIDDEN);
        assert_eq!(propose_answer("taken||", &PROPOSE_WORDS).status(), StatusCode::CONFLICT);
        assert_eq!(propose_answer("surprise||", &PROPOSE_WORDS).status(), StatusCode::FORBIDDEN);
        assert_eq!(propose_answer("", &PROPOSE_WORDS).status(), StatusCode::FORBIDDEN);
    }
    #[test] fn the_words_match_the_sql_doors() {
        let sql = include_str!("../../sql/AD36.sql");
        for w in PROPOSE_WORDS.iter().chain(END_WORDS.iter()).chain(DECIDE_WORDS.iter()).chain(WITHDRAW_WORDS.iter()).filter(|w| !matches!(**w, "refused" | "no_tenant")) {
            assert!(sql.contains(&format!("'{w}'")), "the SQL never says '{w}': the Rust word list drifted from AD36");
        }
    }
    #[test] fn the_actor_is_never_read_from_a_body() {
        let src = include_str!("ident_proposal.rs");
        let code: String = src.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        let cut = code.split("#[cfg(test)]").next().unwrap();
        assert!(!cut.contains("b.actor") && !cut.contains("b.second") && !cut.contains("b.decided_by"), "no body field may name a person");
        assert!(cut.matches("owner(&h)").count() == 5, "all five doors take the actor from the session");
    }
}
