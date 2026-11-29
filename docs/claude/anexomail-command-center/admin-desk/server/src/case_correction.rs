// ANEXOMAIL ADMIN DESK case_correction.rs (BL-46 B13 step T5, 29 Nov 2026): the STAFF doors of the dual-approved CORRECTION of a wrong case-to-company binding. Rust + Axum + Tokio, Rule 52 (sealed router: RFC 9421 signature + MAC + live Desk session + DBSC).
// SQL: AD37 (desk.case_correction_* SECURITY DEFINER doors; the app role has NO table right and NO right to the consent clean-up). The DATABASE decides: case.assign on both people, proposer <> decider (table CHECK, NIST AC-5),
// the confirmation is bound to the payload hash the checker's screen showed, one approval = one execution, the old company must still be the effective company (`moved`), and the consents of the wrong company are closed in the SAME transaction.
// Technology idea (Fowler, Bitemporal History): the original binding is never edited; the later knowledge is appended; the old belief stays queryable (history door).
// t5_actor_is_session: the actor is ALWAYS the signed-in staff person from the session, never a body field (deny_unknown_fields); that is what puts the SECOND person in his OWN session.
// RULE 52 COMBO: S = every answer is one closed JSON shape on the sealed router and is kernel-verified in the browser; M = no mail path; L = the database writes one casecorr.* line per step (ids, closed words, a 12-character hash, counts, NEVER the reason text); this file logs no reason.
// The new company must exist: the UUID is asked of the Control Plane (signed, tenant_cp.rs) BEFORE a proposal is made. Unknown = "no_tenant", no answer = 503 (nothing is proposed on a guess).
use crate::bind_exception::valid_case;
use crate::bridge::owner;
use crate::door::{lit, rows};
use crate::registry::{nil_uuid, uuid_ok, word};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn unavailable() -> Response { err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }

/// The closed words of each AD37 door; anything else becomes "refused" (fail closed).
pub const PROPOSE_WORDS: [&str; 13] = ["proposed", "not_active_staff", "no_right", "bad_tenant", "bad_reason", "no_case", "not_bound", "same_tenant", "already_open", "too_many_open", "no_tenant", "refused", "bad_call"];
pub const DECIDE_WORDS: [&str; 12] = ["confirmed", "denied", "expired", "no_proposal", "already_decided", "same_person", "no_right", "not_active_staff", "payload_changed", "moved", "bad_call", "refused"];
pub const WITHDRAW_WORDS: [&str; 6] = ["withdrawn", "not_active_staff", "no_proposal", "not_proposer", "already_decided", "refused"];

/// The payload hash the checker's screen shows: exactly 12 lowercase hex characters (the SQL door compares it again).
pub fn hash_ok(s: &str) -> bool { s.len() == 12 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
/// Same bound as the SQL CHECK: 20..300 characters after trimming, no control characters (a line break would break the checker's sentence).
pub fn reason_ok(s: &str) -> bool { let t = s.trim(); let n = t.chars().count(); (20..=300).contains(&n) && !t.chars().any(|c| c.is_control()) }

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ProposeIn { case_ref: String, to_tenant: String, reason: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct DecideIn { proposal_id: String, confirm: bool, #[serde(default)] seen: Option<String> }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct WithdrawIn { proposal_id: String }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct HistoryIn { case_ref: String }

fn propose_ok(b: &ProposeIn) -> bool { valid_case(&b.case_ref) && uuid_ok(&b.to_tenant) && !nil_uuid(&b.to_tenant) && reason_ok(&b.reason) }
/// A confirmation must carry the hash the checker saw; a denial needs none.
fn decide_ok(b: &DecideIn) -> bool { uuid_ok(&b.proposal_id) && match (&b.seen, b.confirm) { (Some(h), _) => hash_ok(h), (None, false) => true, (None, true) => false } }
fn status_of(w: &str) -> StatusCode { if matches!(w, "proposed" | "confirmed" | "denied" | "withdrawn") { StatusCode::OK } else if w == "refused" { StatusCode::FORBIDDEN } else { StatusCode::CONFLICT } }
fn count_ok(s: &str) -> Option<i64> { s.parse::<i64>().ok().filter(|n| (0..=100_000).contains(n)) }

/// Reads "outcome|proposal_id|payload_hash" of the propose door into a closed answer.
fn propose_answer(raw: &str) -> Response {
    let mut it = raw.splitn(3, '|');
    let w = word(it.next(), &PROPOSE_WORDS); let id = it.next().unwrap_or(""); let h = it.next().unwrap_or("");
    if w == "proposed" {
        if uuid_ok(id) && hash_ok(h) { out(StatusCode::OK, serde_json::json!({"outcome": w, "proposal_id": id, "payload_hash": h}).to_string()) } else { out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": "refused"}).to_string()) }
    } else { out(status_of(w), serde_json::json!({"outcome": w}).to_string()) }
}
/// Reads "outcome|from_tenant|cancelled|revoked" of the decide door. A confirmation carries the OLD company and the two counts (the notice step needs them); every other word carries nothing.
fn decide_answer(raw: &str, from_name: Option<String>) -> Response {
    let mut it = raw.splitn(4, '|');
    let w = word(it.next(), &DECIDE_WORDS); let from = it.next().unwrap_or(""); let c = it.next().unwrap_or(""); let r = it.next().unwrap_or("");
    if w == "confirmed" {
        match (uuid_ok(from), count_ok(c), count_ok(r)) {
            (true, Some(c), Some(r)) => out(StatusCode::OK, serde_json::json!({"outcome": w, "from_tenant": from, "from_name": from_name, "consents_cancelled": c, "consents_revoked": r}).to_string()),
            _ => out(StatusCode::FORBIDDEN, serde_json::json!({"outcome": "refused"}).to_string()),
        }
    } else { out(status_of(w), serde_json::json!({"outcome": w}).to_string()) }
}

/// POST /desk/v1/case/correction/propose {case_ref, to_tenant, reason}: 200 {outcome:"proposed", proposal_id, payload_hash}; 409 {outcome: closed word}.
pub async fn propose(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<ProposeIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !propose_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    // T4e: is the NEW company real? asked of the Control Plane first (signed, never cached). Unknown = no_tenant; no answer = nothing is proposed.
    match crate::tenant_cp::ask(&o, &b.to_tenant).await {
        Ok(crate::tenant_cp::Tenant::Exists(_)) => {}
        Ok(crate::tenant_cp::Tenant::Missing) => return out(StatusCode::CONFLICT, serde_json::json!({"outcome": "no_tenant"}).to_string()),
        Err(crate::tenant_cp::Reject::Refused) => return err(StatusCode::FORBIDDEN, "refused"),
        Err(crate::tenant_cp::Reject::Unavailable) => { eprintln!("desk case correction: the Control Plane could not confirm the company"); return unavailable(); }
    }
    let q = format!("select outcome || '|' || coalesce(proposal_id::text, '') || '|' || coalesce(payload_hash, '') from desk.case_correction_propose('{o}'::uuid, {}, '{}'::uuid, {})", lit(&b.case_ref), b.to_tenant, lit(b.reason.trim()));
    match rows(&c, &q).await {
        Ok(v) => propose_answer(v.first().and_then(|r| r.get(0)).unwrap_or("")),
        Err(e) => { eprintln!("desk case correction: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/case/correction/decide {proposal_id, confirm, seen?}: a DIFFERENT person confirms (with the payload hash his screen showed) or denies.
/// 200 {outcome:"confirmed", from_tenant, from_name, consents_cancelled, consents_revoked} | {outcome:"denied"}; 409 {outcome: closed word}.
pub async fn decide(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<DecideIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !decide_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let seen = match &b.seen { Some(s) => lit(s), None => "NULL".to_string() };
    let q = format!("select outcome || '|' || coalesce(from_tenant::text, '') || '|' || coalesce(consents_cancelled::text, '') || '|' || coalesce(consents_revoked::text, '') from desk.case_correction_decide('{o}'::uuid, '{}'::uuid, {}, {})", b.proposal_id, if b.confirm { "true" } else { "false" }, seen);
    match rows(&c, &q).await {
        Ok(v) => {
            let raw = v.first().and_then(|r| r.get(0)).unwrap_or("").to_string();
            // best effort: the old company's NAME for the notice step (a missing name never changes the outcome)
            let from = raw.split('|').nth(1).unwrap_or("");
            let name = if raw.starts_with("confirmed|") && uuid_ok(from) { match crate::tenant_cp::ask(&o, from).await { Ok(crate::tenant_cp::Tenant::Exists(n)) => Some(n), _ => None } } else { None };
            decide_answer(&raw, name)
        }
        Err(e) => { eprintln!("desk case correction: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/case/correction/withdraw {proposal_id}: only the proposer. 200 {outcome:"withdrawn"}; 409 {outcome: closed word}.
pub async fn withdraw(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<WithdrawIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !uuid_ok(&b.proposal_id) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    match rows(&c, &format!("select desk.case_correction_withdraw('{o}'::uuid, '{}'::uuid)", b.proposal_id)).await {
        Ok(v) => { let w = word(v.first().and_then(|r| r.get(0)), &WITHDRAW_WORDS); out(status_of(w), serde_json::json!({"outcome": w}).to_string()) }
        Err(e) => { eprintln!("desk case correction: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/case/correction/pending {}: the open corrections a person with case.assign may see: the exact case, the company it leaves and the one it joins (names from the Control Plane), the reason the checker must read, the hash to send back, seconds left, mine.
pub async fn pending(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 64 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let q = format!("select coalesce(json_agg(t), '[]'::json)::text from (select proposal_id, case_ref, from_tenant, to_tenant, reason, payload_hash, proposer_role, seconds_left, mine from desk.case_correction_pending('{o}'::uuid)) t");
    match rows(&c, &q).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)) {
            Some(j) if j.starts_with('[') => out(StatusCode::OK, with_names(&o, j).await),
            _ => err(StatusCode::FORBIDDEN, "not_allowed"),   // the database answered NULL or nothing: the person has no case.assign
        },
        Err(e) => { eprintln!("desk case correction: db: {e}"); unavailable() }
    }
}
/// POST /desk/v1/case/correction/history {case_ref}: the original binding first, then every confirmed correction (the old belief stays queryable). Needs case.assign.
pub async fn history(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 256 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<HistoryIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !valid_case(&b.case_ref) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select coalesce(json_agg(t order by step), '[]'::json)::text from (select step, what, tenant_id, at, source from desk.case_binding_history('{o}'::uuid, {})) t", lit(&b.case_ref));
    match rows(&c, &q).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)) {
            Some(j) if j.starts_with('[') && j != "[]" => out(StatusCode::OK, with_names(&o, j).await),
            Some(_) => err(StatusCode::NOT_FOUND, "no_history"),
            None => err(StatusCode::FORBIDDEN, "not_allowed"),
        },
        Err(e) => { eprintln!("desk case correction: db: {e}"); unavailable() }
    }
}

/// Adds the company NAME of every company field (from_tenant, to_tenant, tenant_id) of every item, asked of the Control Plane (one signed question per distinct company, at most 20, never cached). <field>_name_state = ok | missing | unavailable.
async fn with_names(owner: &str, j: &str) -> String {
    let Ok(mut items) = serde_json::from_str::<Vec<serde_json::Value>>(j) else { return format!("{{\"items\":{j}}}") };
    let mut seen: Vec<(String, (&'static str, Option<String>))> = Vec::new();
    for it in items.iter_mut().take(20) {
        for f in ["from_tenant", "to_tenant", "tenant_id"] {
            let Some(t) = it[f].as_str().map(|s| s.to_string()) else { continue };
            let got = match seen.iter().find(|(k, _)| *k == t) { Some((_, v)) => v.clone(), None => {
                let v = if uuid_ok(&t) { match crate::tenant_cp::ask(owner, &t).await { Ok(crate::tenant_cp::Tenant::Exists(n)) => ("ok", Some(n)), Ok(crate::tenant_cp::Tenant::Missing) => ("missing", None), Err(_) => ("unavailable", None) } } else { ("missing", None) };
                seen.push((t.clone(), v.clone())); v } };
            it[format!("{f}_state")] = serde_json::json!(got.0); it[format!("{f}_name")] = match got.1 { Some(n) => serde_json::json!(n), None => serde_json::Value::Null };
        }
    }
    serde_json::json!({"items": items}).to_string()
}

#[cfg(test)]
mod tests {
    use super::*;
    fn good() -> ProposeIn { ProposeIn { case_ref: "C-000123".into(), to_tenant: "123e4567-e89b-12d3-a456-426614174000".into(), reason: "The sender domain belongs to another company.".into() } }
    #[test] fn propose_shape_blocks_odd_input() {
        assert!(propose_ok(&good()));
        for f in [|c: &mut ProposeIn| c.case_ref = "a'; drop table x;--".into(), |c: &mut ProposeIn| c.case_ref = "ab".into(), |c: &mut ProposeIn| c.to_tenant = "not-a-uuid".into(),
            |c: &mut ProposeIn| c.to_tenant = "00000000-0000-0000-0000-000000000000".into(), |c: &mut ProposeIn| c.reason = "too short".into(), |c: &mut ProposeIn| c.reason = "x".repeat(301),
            |c: &mut ProposeIn| c.reason = "a reason that is long enough\nbut has a line break".into(), |c: &mut ProposeIn| c.reason = format!("{}\u{0}", "y".repeat(30))] { let mut c = good(); f(&mut c); assert!(!propose_ok(&c)); }
    }
    #[test] fn the_reason_limits_match_the_sql() {
        assert!(!reason_ok(&"a".repeat(19))); assert!(reason_ok(&"a".repeat(20))); assert!(reason_ok(&"a".repeat(300))); assert!(!reason_ok(&"a".repeat(301)));
        assert!(!reason_ok(&format!("   {}   ", "a".repeat(10))), "length is counted after trimming, as the SQL door does");
        assert!(reason_ok("  Der Absender gehört zu einer anderen Firma.  "), "non-ASCII letters count as characters");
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
        assert!(serde_json::from_str::<ProposeIn>(r#"{"case_ref":"C-000123","to_tenant":"123e4567-e89b-12d3-a456-426614174000","reason":"x"}"#).is_ok());
        assert!(serde_json::from_str::<ProposeIn>(r#"{"case_ref":"C-000123","to_tenant":"123e4567-e89b-12d3-a456-426614174000","reason":"x","actor":"y"}"#).is_err(), "the actor is the session, never a body field");
        assert!(serde_json::from_str::<ProposeIn>(r#"{"case_ref":"C-000123","to_tenant":"123e4567-e89b-12d3-a456-426614174000","reason":"x","from_tenant":"y"}"#).is_err(), "the company to leave is read by the database, never named by the caller");
        assert!(serde_json::from_str::<DecideIn>(r#"{"proposal_id":"123e4567-e89b-12d3-a456-426614174000","confirm":true,"seen":"0123456789ab","decided_by":"x"}"#).is_err());
        assert!(serde_json::from_str::<DecideIn>(r#"{"proposal_id":"123e4567-e89b-12d3-a456-426614174000","confirm":"yes"}"#).is_err());
        assert!(serde_json::from_str::<WithdrawIn>(r#"{"proposal_id":5}"#).is_err());
        assert!(serde_json::from_str::<HistoryIn>(r#"{"case_ref":"C-000123","actor":"x"}"#).is_err());
    }
    #[test] fn an_unknown_database_word_fails_closed() {
        assert_eq!(word(Some("confirmed"), &DECIDE_WORDS), "confirmed");
        assert_eq!(word(Some("hacked"), &DECIDE_WORDS), "refused"); assert_eq!(word(None, &DECIDE_WORDS), "refused");
        assert_eq!(word(Some("proposed"), &DECIDE_WORDS), "refused", "a word of another door is not accepted");
        assert_eq!(word(Some("moved"), &DECIDE_WORDS), "moved"); assert_eq!(word(Some("moved"), &PROPOSE_WORDS), "refused");
        assert_eq!(word(Some("withdrawn"), &WITHDRAW_WORDS), "withdrawn"); assert_eq!(word(Some("same_tenant"), &PROPOSE_WORDS), "same_tenant");
    }
    #[test] fn http_status_follows_the_word() {
        for w in ["proposed", "confirmed", "denied", "withdrawn"] { assert_eq!(status_of(w), StatusCode::OK); }
        assert_eq!(status_of("refused"), StatusCode::FORBIDDEN);
        for w in ["same_person", "no_right", "already_decided", "expired", "already_open", "too_many_open", "payload_changed", "moved", "same_tenant", "not_bound"] { assert_eq!(status_of(w), StatusCode::CONFLICT); }
    }
    #[test] fn a_propose_answer_is_shaped_or_refused() {
        assert_eq!(propose_answer("proposed|123e4567-e89b-12d3-a456-426614174000|0123456789ab").status(), StatusCode::OK);
        assert_eq!(propose_answer("proposed||").status(), StatusCode::FORBIDDEN, "a proposal without id and hash is never shown as proposed");
        assert_eq!(propose_answer("proposed|123e4567-e89b-12d3-a456-426614174000|ZZ").status(), StatusCode::FORBIDDEN);
        assert_eq!(propose_answer("same_tenant||").status(), StatusCode::CONFLICT);
        assert_eq!(propose_answer("surprise||").status(), StatusCode::FORBIDDEN);
        assert_eq!(propose_answer("").status(), StatusCode::FORBIDDEN);
    }
    #[test] fn a_confirmation_answer_carries_the_old_company_and_the_counts_or_is_refused() {
        let ok = decide_answer("confirmed|123e4567-e89b-12d3-a456-426614174000|1|2", Some("Acme Ltd".into())); assert_eq!(ok.status(), StatusCode::OK);
        assert_eq!(decide_answer("confirmed||1|2", None).status(), StatusCode::FORBIDDEN, "no old company, no confirmation shown");
        assert_eq!(decide_answer("confirmed|123e4567-e89b-12d3-a456-426614174000|x|2", None).status(), StatusCode::FORBIDDEN);
        assert_eq!(decide_answer("confirmed|123e4567-e89b-12d3-a456-426614174000|1|-2", None).status(), StatusCode::FORBIDDEN);
        assert_eq!(decide_answer("denied|||", None).status(), StatusCode::OK);
        assert_eq!(decide_answer("moved|||", None).status(), StatusCode::CONFLICT);
        assert_eq!(decide_answer("surprise|||", None).status(), StatusCode::FORBIDDEN);
        assert!(count_ok("0").is_some() && count_ok("100000").is_some() && count_ok("100001").is_none() && count_ok("").is_none());
    }
    #[test] fn the_words_match_the_sql_doors() {
        let sql = include_str!("../../sql/AD37.sql");
        for w in PROPOSE_WORDS.iter().chain(DECIDE_WORDS.iter()).chain(WITHDRAW_WORDS.iter()).filter(|w| !matches!(**w, "refused" | "no_tenant" | "bad_call")) {
            assert!(sql.contains(&format!("'{w}'")), "the SQL never says '{w}': the Rust word list drifted from AD37");
        }
        assert!(sql.contains("'bad_call'"));
    }
    #[test] fn the_actor_is_never_read_from_a_body() {
        let src = include_str!("case_correction.rs");
        let code: String = src.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        let cut = code.split("#[cfg(test)]").next().unwrap();
        assert!(!cut.contains("b.actor") && !cut.contains("b.second") && !cut.contains("b.decided_by"), "no body field may name a person");
        assert!(cut.matches("owner(&h)").count() == 5, "all five doors take the actor from the session");
    }
    #[test] fn the_reason_text_is_never_logged() {
        let src = include_str!("case_correction.rs");
        let code: String = src.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        let cut = code.split("#[cfg(test)]").next().unwrap();
        for l in cut.lines().filter(|l| l.contains("eprintln!")) { assert!(!l.contains("reason") && !l.contains("b."), "a log line must never carry the reason or a body field: {l}"); }
    }
}
