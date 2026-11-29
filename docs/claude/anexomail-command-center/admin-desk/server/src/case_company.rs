// ANEXOMAIL ADMIN DESK case_company.rs (BL-46 B13 step T3d, 29 Nov 2026): the READ door of the case card: "which company does this case belong to?" Rust + Axum + Tokio, Rule 52 (sealed router: RFC 9421 signature + MAC + live Desk session + DBSC).
// SQL: AD38 (desk.case_company_states, a read-only SECURITY DEFINER reader over the AD30 binding, AD32 latest resolve attempt, AD34 open proposal, AD37 effective company). ONE closed answer per case: confirmed (how) | waiting (kind, seconds) | not_confirmed (why).
// t3d_actor_is_session: the actor is ALWAYS the signed-in staff person from the session, never a body field (deny_unknown_fields). The database answers only for an ACTIVE staff person; nobody else gets a row.
// The company NAME is asked of the Control Plane (signed, tenant_cp.rs, never cached): one question per distinct company, at most 20; no answer = name_state "unavailable", never a stale name.
// RULE 52 COMBO: S = one closed JSON shape on the sealed router, kernel-verified in the browser; M = no mail path; L = a read writes no ledger line and this file logs no case reference, no company id and no name.
use crate::bind_exception::valid_case;
use crate::bridge::owner;
use crate::door::{lit, rows};
use crate::registry::uuid_ok;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

/// The closed words of AD38; a row with any other word fails the whole answer (fail closed).
pub const STATES: [&str; 3] = ["confirmed", "waiting", "not_confirmed"];
pub const HOWS: [&str; 4] = ["verified_domain", "verified_member", "manual_exception", "corrected"];
pub const KINDS: [&str; 1] = ["binding"];
pub const WHYS: [&str; 7] = ["not_asked", "shared", "unknown", "ambiguous", "multi_member", "unaligned", "unavailable"];
pub const MAX_REFS: usize = 50;

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct In { case_refs: Vec<String> }
fn in_ok(b: &In) -> bool { (1..=MAX_REFS).contains(&b.case_refs.len()) && b.case_refs.iter().all(|c| valid_case(c)) }

fn word_in(v: &serde_json::Value, list: &[&str]) -> bool { v.as_str().map(|s| list.contains(&s)).unwrap_or(false) }
/// Is one row exactly the AD38 shape? confirmed = how + company, nothing else; waiting = kind + seconds, no company; not_confirmed = why, no company.
pub fn row_ok(r: &serde_json::Value) -> bool {
    let Some(o) = r.as_object() else { return false };
    if o.len() != 8 || !o.get("case_ref").and_then(|x| x.as_str()).map(valid_case).unwrap_or(false) || !word_in(&o["state"], &STATES) || !o["correction_waiting"].is_boolean() { return false; }
    let null = |k: &str| o[k].is_null();
    match o["state"].as_str().unwrap_or("") {
        "confirmed" => word_in(&o["how"], &HOWS) && o["tenant_id"].as_str().map(uuid_ok).unwrap_or(false) && null("waiting_kind") && null("why") && null("seconds_left"),
        "waiting" => null("how") && word_in(&o["waiting_kind"], &KINDS) && null("why") && null("tenant_id") && o["seconds_left"].as_i64().map(|n| (0..=86_400).contains(&n)).unwrap_or(false) && o["correction_waiting"] == false,
        _ => null("how") && null("waiting_kind") && word_in(&o["why"], &WHYS) && null("tenant_id") && null("seconds_left") && o["correction_waiting"] == false,
    }
}

/// POST /desk/v1/case/company {case_refs:[..1..50]}: 200 {items:[{case_ref, state, how, waiting_kind, why, tenant_id, seconds_left, correction_waiting, tenant_name, name_state}]}. 404 {error:"no_case"} when the database knows none of the references.
pub async fn company(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 4096 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<In>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !in_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let arr = b.case_refs.iter().map(|r| lit(r)).collect::<Vec<_>>().join(", ");
    let q = format!("select coalesce(json_agg(t), '[]'::json)::text from (select case_ref, state, how, waiting_kind, why, tenant_id, seconds_left, correction_waiting from desk.case_company_states('{o}'::uuid, array[{arr}]::text[])) t");
    match rows(&c, &q).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)) {
            Some(j) => match serde_json::from_str::<Vec<serde_json::Value>>(j) {
                Ok(items) if items.iter().all(row_ok) && items.len() <= MAX_REFS => {
                    if items.is_empty() { return err(StatusCode::NOT_FOUND, "no_case"); }   // no row: no such case (or not active staff, which the sealed router already refuses): the card has nothing to show
                    out(StatusCode::OK, with_names(&o, items).await)
                }
                _ => { eprintln!("desk case company: the database answered a shape that is not allowed"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
            },
            None => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
        },
        Err(e) => { eprintln!("desk case company: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    }
}

/// Adds the company NAME to every confirmed item (one signed question per distinct company, at most 20, never cached). name_state = ok | missing | unavailable | none (nothing to name).
async fn with_names(owner: &str, mut items: Vec<serde_json::Value>) -> String {
    let mut seen: Vec<(String, (&'static str, Option<String>))> = Vec::new();
    for it in items.iter_mut() {
        let t = it["tenant_id"].as_str().map(|s| s.to_string());
        let got = match t { None => ("none", None), Some(t) => match seen.iter().find(|(k, _)| *k == t) { Some((_, v)) => v.clone(), None => {
            let v = if seen.len() >= 20 { ("unavailable", None) } else { match crate::tenant_cp::ask(owner, &t).await { Ok(crate::tenant_cp::Tenant::Exists(n)) => ("ok", Some(n)), Ok(crate::tenant_cp::Tenant::Missing) => ("missing", None), Err(_) => ("unavailable", None) } };
            seen.push((t.clone(), v.clone())); v } } };
        it["name_state"] = serde_json::json!(got.0); it["tenant_name"] = match got.1 { Some(n) => serde_json::json!(n), None => serde_json::Value::Null };
    }
    serde_json::json!({"items": items}).to_string()
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;
    const T: &str = "123e4567-e89b-12d3-a456-426614174000";
    fn conf() -> serde_json::Value { json!({"case_ref":"C-000123","state":"confirmed","how":"verified_domain","waiting_kind":null,"why":null,"tenant_id":T,"seconds_left":null,"correction_waiting":false}) }
    #[test] fn input_is_bounded_and_strict() {
        assert!(in_ok(&In { case_refs: vec!["C-000123".into()] }));
        assert!(!in_ok(&In { case_refs: vec![] })); assert!(!in_ok(&In { case_refs: (0..51).map(|i| format!("C-{i:06}")).collect() })); assert!((in_ok(&In { case_refs: (0..50).map(|i| format!("C-{i:06}")).collect() })));
        assert!(!in_ok(&In { case_refs: vec!["a'; drop table x;--".into()] })); assert!(!in_ok(&In { case_refs: vec!["ab".into()] }));
        assert!(serde_json::from_str::<In>(r#"{"case_refs":["C-000123"],"actor":"x"}"#).is_err(), "the actor is the session, never a body field");
        assert!(serde_json::from_str::<In>(r#"{"case_refs":"C-000123"}"#).is_err());
    }
    #[test] fn a_row_is_exactly_the_ad38_shape() {
        assert!(row_ok(&conf()));
        let mut c = conf(); c["how"] = json!("corrected"); c["correction_waiting"] = json!(true); assert!(row_ok(&c), "a confirmed case may have a correction waiting");
        assert!(row_ok(&json!({"case_ref":"C-000123","state":"waiting","how":null,"waiting_kind":"binding","why":null,"tenant_id":null,"seconds_left":3600,"correction_waiting":false})));
        assert!(row_ok(&json!({"case_ref":"C-000123","state":"not_confirmed","how":null,"waiting_kind":null,"why":"shared","tenant_id":null,"seconds_left":null,"correction_waiting":false})));
    }
    #[test] fn any_odd_row_fails_closed() {
        for f in [|c: &mut serde_json::Value| c["state"] = json!("maybe"), |c: &mut serde_json::Value| c["how"] = json!("guess"), |c: &mut serde_json::Value| c["how"] = json!(null), |c: &mut serde_json::Value| c["tenant_id"] = json!(null),
            |c: &mut serde_json::Value| c["tenant_id"] = json!("not-a-uuid"), |c: &mut serde_json::Value| c["why"] = json!("shared"), |c: &mut serde_json::Value| c["seconds_left"] = json!(5), |c: &mut serde_json::Value| c["correction_waiting"] = json!("no"),
            |c: &mut serde_json::Value| c["case_ref"] = json!("x"), |c: &mut serde_json::Value| { c["extra"] = json!("a person id"); }] { let mut c = conf(); f(&mut c); assert!(!row_ok(&c)); }
        assert!(!row_ok(&json!("text"))); assert!(!row_ok(&json!(null)));
        assert!(!row_ok(&json!({"case_ref":"C-000123","state":"waiting","how":null,"waiting_kind":"binding","why":null,"tenant_id":T,"seconds_left":10,"correction_waiting":false})), "a waiting case shows no company");
        assert!(!row_ok(&json!({"case_ref":"C-000123","state":"waiting","how":null,"waiting_kind":"binding","why":null,"tenant_id":null,"seconds_left":86401,"correction_waiting":false})));
        assert!(!row_ok(&json!({"case_ref":"C-000123","state":"not_confirmed","how":null,"waiting_kind":null,"why":"resolved","tenant_id":null,"seconds_left":null,"correction_waiting":false})), "resolved is never a reason word: the SQL turns it into unknown");
        assert!(!row_ok(&json!({"case_ref":"C-000123","state":"not_confirmed","how":null,"waiting_kind":null,"why":"shared","tenant_id":T,"seconds_left":null,"correction_waiting":false})), "a not-confirmed case never carries a company");
    }
    #[test] fn the_words_match_the_sql_reader() {
        let sql = include_str!("../../sql/AD38.sql");
        for w in STATES.iter().chain(HOWS.iter()).chain(KINDS.iter()).chain(WHYS.iter()).filter(|w| !matches!(**w, "unavailable")) { assert!(sql.contains(&format!("'{w}'")) || sql.contains(w), "the SQL never says '{w}': the Rust word list drifted from AD38"); }
        assert!(sql.contains("'unavailable'"));
    }
    #[test] fn the_actor_is_never_read_from_a_body_and_nothing_is_logged_about_a_case() {
        let src = include_str!("case_company.rs");
        let code: String = src.lines().filter(|l| !l.trim_start().starts_with("//")).collect::<Vec<_>>().join("\n");
        let cut = code.split("#[cfg(test)]").next().unwrap();
        assert!(!cut.contains("b.actor") && cut.matches("owner(&h)").count() == 1);
        for l in cut.lines().filter(|l| l.contains("eprintln!")) { assert!(!l.contains("b.") && !l.contains("case_ref") && !l.contains("tenant"), "a log line must carry no case, company or name: {l}"); }
    }
}
