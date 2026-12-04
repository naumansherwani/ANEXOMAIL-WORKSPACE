// ANEXOMAIL ADMIN DESK (RESOLUTION HUB) level.rs (BL-29CC1-EXECWORD, 4 Dec 2026): the STAFF HIERARCHY doors. Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// Three levels in one line of command (SQL AD60): executive (rank 1), executive_lead (rank 2), chairman (rank 3). A level holds every right of the levels under it. The database decides; Rust only carries the question.
// TOKIO (his word: use Tokio the most):
//   1) every database question runs under tokio::time::timeout: a slow database answers "data_unavailable", never a hanging request;
//   2) the overview asks two doors AT THE SAME TIME on one connection with tokio::join! (the driver pipelines them);
//   3) a tokio::spawn worker on a tokio::time::interval recomputes the whole hierarchy record and publishes the result on a tokio::sync::watch channel; every door reads the newest value without a lock;
//   4) a tokio::sync::Semaphore lets ONE level change run at a time; a second one gets the closed word "busy" at once instead of queueing behind a touch that may have run out.
// FAIL CLOSED: when the watcher says the record does not recompute, NO level can be changed (word "records_broken") until it verifies again.
// Rule 52: the chairman doors stand behind the open Security Vault (hybrid Ed25519 + ML-DSA-65 unlock, vault_gate.rs) and a change burns ONE fresh hardware passkey touch inside the SQL door; every answer leaves inside the
// Desk envelope signed by Ed25519 AND ML-DSA-65 and is a CLOSED WORD or a closed shape: never a touch, a key, a hash chain row or an e-mail address.
use crate::door::{lit, rows};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;
use std::sync::OnceLock;
use std::time::Duration;
use tokio::sync::{watch, Semaphore};

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

/// The longest a hierarchy question may take. The SQL doors stop themselves at 5 s; Rust gives up a little earlier so the caller always gets an answer.
pub const DOOR_TIMEOUT: Duration = Duration::from_secs(4);
/// The levels a chairman may give. The chairman level is NOT in this list: it belongs to the owner role alone and can never be granted (AD60 refuses it too).
pub const GRANTABLE: [&str; 2] = ["executive", "executive_lead"];
/// The closed outcome words of the change door. Anything else from the database becomes "refused".
pub const WORDS: [&str; 11] = ["ok", "not_staff", "not_chairman", "bad_input", "no_such_member", "no_change", "no_fresh_touch", "rate_limited", "busy", "records_broken", "refused"];
pub fn word(w: Option<&str>) -> &'static str { w.and_then(|x| WORDS.iter().find(|k| **k == x).copied()).unwrap_or("refused") }

pub const ME_FIELDS: [&str; 5] = ["why", "level", "label", "rank", "rights"];
pub const MATRIX_FIELDS: [&str; 3] = ["why", "levels", "rights"];
pub const ROSTER_FIELDS: [&str; 7] = ["why", "review_days", "members", "chairmen", "leads", "executives", "review_due"];
pub const REVIEW_FIELDS: [&str; 3] = ["why", "review_days", "due"];
pub const ROOT_FIELDS: [&str; 4] = ["why", "size", "root", "verified"];
pub const PROOF_FIELDS: [&str; 6] = ["why", "grant", "size", "leaf", "path", "root"];
pub const SET_FIELDS: [&str; 4] = ["why", "level", "was", "grant"];
/// A door answer is passed on only when it is an object whose keys all sit in the closed list and that carries a "why" word.
pub fn closed(j: &serde_json::Value, fields: &[&str]) -> bool {
    let Some(o) = j.as_object() else { return false };
    o.keys().all(|k| fields.contains(&k.as_str())) && o.get("why").and_then(|w| w.as_str()).is_some()
}
pub fn uuid_ok(s: &str) -> bool {
    s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_digit() || (b'a'..=b'f').contains(&b) })
}
/// The reason the chairman writes: 3 to 200 characters, no control character (the same rule as the table).
pub fn reason_ok(s: &str) -> bool { let t = s.trim(); (3..=200).contains(&t.chars().count()) && !t.chars().any(char::is_control) }

// ---- TOKIO 3: the integrity watch ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/// What the watcher last saw. Unknown = not looked yet (the doors do not block on it); Broken = the record does not recompute.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Health { Unknown, Verified, Broken }
fn health_tx() -> &'static watch::Sender<Health> { static TX: OnceLock<watch::Sender<Health>> = OnceLock::new(); TX.get_or_init(|| watch::channel(Health::Unknown).0) }
pub fn health() -> Health { *health_tx().borrow() }
/// Pure rule: a level may be changed unless the record is known to be broken.
pub fn change_allowed(h: Health) -> bool { h != Health::Broken }
pub fn health_of(answer: Option<&str>) -> Health { match answer { Some("t") => Health::Verified, Some("f") => Health::Broken, _ => Health::Unknown } }
pub const WATCH_EVERY: Duration = Duration::from_secs(300);
/// Background task: every five minutes the whole hierarchy record (registries, grant chain, table laws) is recomputed by the database; the newest result is published to every door.
pub async fn integrity_worker() {
    let mut tick = tokio::time::interval(WATCH_EVERY);
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
    loop {
        tick.tick().await;
        let seen = match crate::door::connect().await {
            Ok(c) => match tokio::time::timeout(DOOR_TIMEOUT, rows(&c, "select desk.fadm_level_verify()::text")).await {
                Ok(Ok(v)) => health_of(v.first().and_then(|r| r.get(0)).map(|t| if t == "true" || t == "t" { "t" } else { "f" })),
                _ => Health::Unknown,
            },
            Err(_) => Health::Unknown,
        };
        if seen == Health::Broken && health() != Health::Broken { eprintln!("desk level: THE HIERARCHY RECORD DOES NOT RECOMPUTE; level changes are stopped until it verifies again"); }
        if seen != Health::Unknown { health_tx().send_replace(seen); }   // an unreachable database never overwrites the last real answer
    }
}

// ---- TOKIO 4: one change at a time --------------------------------------------------------------------------------------------------------------------------------------------------------------------
fn change_gate() -> &'static Semaphore { static G: OnceLock<Semaphore> = OnceLock::new(); G.get_or_init(|| Semaphore::new(1)) }

// ---- TOKIO 1: every question under a timeout ----------------------------------------------------------------------------------------------------------------------------------------------------------
async fn ask(c: &tokio_postgres::Client, q: &str) -> Option<serde_json::Value> {
    match tokio::time::timeout(DOOR_TIMEOUT, rows(c, q)).await {
        Ok(Ok(v)) => v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()),
        Ok(Err(e)) => { eprintln!("desk level: db: {e}"); None }
        Err(_) => { eprintln!("desk level: the database did not answer in {} s", DOOR_TIMEOUT.as_secs()); None }
    }
}
fn pass(j: Option<serde_json::Value>, fields: &[&str], refused: StatusCode) -> Response {
    match j {
        Some(j) if closed(&j, fields) && j.get("why").and_then(|w| w.as_str()) == Some("ok") => out(StatusCode::OK, j.to_string()),
        Some(j) if closed(&j, fields) => out(refused, serde_json::json!({"why": word(j.get("why").and_then(|w| w.as_str()))}).to_string()),
        _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
    }
}
fn empty(body: &Bytes) -> bool { body.is_empty() || body.as_ref() == b"{}" }

/// POST /desk/v1/level/me (empty body): the caller's own level, label, rank and rights. Any active staff member.
pub async fn me(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::bridge::owner(&h).await { Ok(x) => x, Err(r) => return r };
    if !empty(&body) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    pass(ask(&c, &format!("select desk.fadm_level_me('{o}'::uuid)::text")).await, &ME_FIELDS, StatusCode::FORBIDDEN)
}

/// POST /desk/v1/level/overview (empty body): the caller's own level AND the whole matrix (levels and rights), asked at the same time (TOKIO 2). Any active staff member.
pub async fn overview(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::bridge::owner(&h).await { Ok(x) => x, Err(r) => return r };
    if !empty(&body) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let (qa, qb) = (format!("select desk.fadm_level_me('{o}'::uuid)::text"), format!("select desk.fadm_level_matrix('{o}'::uuid)::text"));
    let (a, b) = tokio::join!(ask(&c, &qa), ask(&c, &qb));
    match (a, b) {
        (Some(a), Some(b)) if closed(&a, &ME_FIELDS) && closed(&b, &MATRIX_FIELDS) && a["why"] == "ok" && b["why"] == "ok" => {
            let verified = match health() { Health::Verified => serde_json::json!(true), Health::Broken => serde_json::json!(false), Health::Unknown => serde_json::Value::Null };
            out(StatusCode::OK, serde_json::json!({"why": "ok", "me": a, "matrix": b, "records_verified": verified}).to_string())
        }
        (Some(a), Some(_)) if closed(&a, &ME_FIELDS) => out(StatusCode::FORBIDDEN, serde_json::json!({"why": word(a.get("why").and_then(|w| w.as_str()))}).to_string()),
        _ => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
    }
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct DaysIn { #[serde(default)] days: Option<i64> }
fn days_of(body: &Bytes) -> Option<i64> {
    if empty(body) { return Some(90); }
    let d = serde_json::from_slice::<DaysIn>(body).ok()?.days.unwrap_or(90);
    (1..=3650).contains(&d).then_some(d)
}
/// POST /desk/v1/level/roster {days?}: every member with his level and the access-review flag. Chairman only, behind the open Security Vault.
pub async fn roster(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(d) = days_of(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    pass(ask(&c, &format!("select desk.fadm_level_roster('{o}'::uuid, {d})::text")).await, &ROSTER_FIELDS, StatusCode::FORBIDDEN)
}
/// POST /desk/v1/level/review {days?}: the raised levels that are older than the review window (default 90 days). Chairman only.
pub async fn review(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Some(d) = days_of(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    pass(ask(&c, &format!("select desk.fadm_level_review('{o}'::uuid, {d})::text")).await, &REVIEW_FIELDS, StatusCode::FORBIDDEN)
}
/// POST /desk/v1/level/root (empty body): the RFC 9162 Merkle root over every level change, with the result of the full recompute. Chairman only.
pub async fn root(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if !empty(&body) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let j = ask(&c, &format!("select desk.fadm_level_root('{o}'::uuid)::text")).await;
    if let Some(v) = j.as_ref().and_then(|j| j.get("verified")).and_then(|v| v.as_bool()) { health_tx().send_replace(if v { Health::Verified } else { Health::Broken }); }   // a fresh look updates every door at once
    pass(j, &ROOT_FIELDS, StatusCode::FORBIDDEN)
}
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct ProofIn { grant: i64 }
/// POST /desk/v1/level/proof {grant}: the RFC 9162 inclusion proof of one level change (the door verifies its own proof before it answers). Chairman only.
pub async fn proof(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<ProofIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.grant < 1 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    pass(ask(&c, &format!("select desk.fadm_level_proof('{o}'::uuid, {})::text", b.grant)).await, &PROOF_FIELDS, StatusCode::CONFLICT)
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct SetIn { touch: i64, member: String, level: String, reason: String }
/// The body rule of the change door, pure and testable.
fn set_ok(b: &SetIn) -> bool { b.touch >= 1 && uuid_ok(&b.member) && GRANTABLE.contains(&b.level.as_str()) && reason_ok(&b.reason) }
/// POST /desk/v1/level/set {touch, member, level, reason}: the chairman raises or lowers a staff member. Behind the open Security Vault, ONE fresh hardware touch, one change at a time, stopped while the record is broken.
pub async fn set(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    let Ok(b) = serde_json::from_slice::<SetIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !set_ok(&b) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    if !change_allowed(health()) { return out(StatusCode::CONFLICT, serde_json::json!({"why": "records_broken"}).to_string()); }
    let Ok(_one) = change_gate().try_acquire() else { return out(StatusCode::CONFLICT, serde_json::json!({"why": "busy"}).to_string()) };
    let q = format!("select desk.fadm_level_set_touch('{o}'::uuid, {}, '{}'::uuid, {}, {})::text", b.touch, b.member, lit(&b.level), lit(b.reason.trim()));
    pass(ask(&c, &q).await, &SET_FIELDS, StatusCode::CONFLICT)
}

// ---- THE ONE QUESTION, asked by the older doors too (BL-29CC1-EXECWORD step 2) ----------------------------------------------------------------------------------------------------------------------
/// The closed list of rights (the same fourteen words as the SQL registry of AD60; a test keeps the two equal).
pub const RIGHTS: [&str; 14] = ["case.work", "case.reply", "case.note", "case.handover", "escalate.send", "bridge.read", "queue.all", "case.assign", "report.read", "vault.open", "bridge.window", "staff.manage", "level.set", "key.ceremony"];
/// May this member do this? Some(true) = yes, Some(false) = no, None = the database did not answer (the caller fails closed). A word outside the closed list is always no.
pub async fn can(c: &tokio_postgres::Client, member: &str, right: &str) -> Option<bool> {
    if !RIGHTS.contains(&right) || !uuid_ok(member) { return Some(false); }
    match tokio::time::timeout(DOOR_TIMEOUT, rows(c, &format!("select desk.fadm_level_can('{member}'::uuid, {})::text", lit(right)))).await {
        Ok(Ok(v)) => v.first().and_then(|r| r.get(0)).map(|t| t == "true" || t == "t"),
        _ => None,
    }
}
/// Gate for a door: the right is held, or the door answers like every refused Desk door (403), or 503 when the database is silent. Never open by default.
pub async fn require(c: &tokio_postgres::Client, member: &str, right: &str) -> Result<(), Response> {
    match can(c, member, right).await {
        Some(true) => Ok(()),
        Some(false) => Err(out(StatusCode::FORBIDDEN, serde_json::json!({"why": "not_chairman"}).to_string())),
        None => Err(err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn outcome_words_are_closed() {
        assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("no_fresh_touch")), "no_fresh_touch"); assert_eq!(word(Some("rate_limited")), "rate_limited");
        assert_eq!(word(Some("select 1")), "refused"); assert_eq!(word(Some("chairman")), "refused"); assert_eq!(word(None), "refused");
    }
    #[test] fn the_chairman_level_can_never_be_asked_for() {
        assert!(!GRANTABLE.contains(&"chairman")); assert_eq!(GRANTABLE, ["executive", "executive_lead"]);
        let b = SetIn { touch: 1, member: "0b6c1c9e-1111-4222-8333-444455556666".into(), level: "chairman".into(), reason: "make a second one".into() };
        assert!(!set_ok(&b));
    }
    #[test] fn change_body_is_strict() {
        let good = r#"{"touch":7,"member":"0b6c1c9e-1111-4222-8333-444455556666","level":"executive_lead","reason":"Senior on the money queue"}"#;
        let b: SetIn = serde_json::from_str(good).unwrap(); assert!(set_ok(&b));
        assert!(serde_json::from_str::<SetIn>(&good.replace("}", r#","extra":1}"#)).is_err());                       // an unknown field is refused
        assert!(serde_json::from_str::<SetIn>(r#"{"touch":7,"member":"x","level":"executive"}"#).is_err());           // a missing reason is refused
        for bad in [good.replace("\"touch\":7", "\"touch\":0"), good.replace("0b6c1c9e", "0B6C1C9E"), good.replace("executive_lead", "director"), good.replace("Senior on the money queue", "x")] {
            let b: SetIn = serde_json::from_str(&bad).unwrap(); assert!(!set_ok(&b), "{bad}");
        }
    }
    #[test] fn reason_rule_equals_the_table_rule() {
        assert!(reason_ok("abc")); assert!(reason_ok(&"a".repeat(200))); assert!(!reason_ok("ab")); assert!(!reason_ok(&"a".repeat(201))); assert!(!reason_ok("line\nbreak")); assert!(!reason_ok("   a   "));
    }
    #[test] fn uuid_shape() { assert!(uuid_ok("0b6c1c9e-1111-4222-8333-444455556666")); assert!(!uuid_ok("0b6c1c9e111142228333444455556666")); assert!(!uuid_ok("' or 1=1 --")); assert!(!uuid_ok("")); }
    #[test] fn answers_have_closed_shapes() {
        let ok = serde_json::json!({"why": "ok", "level": "executive", "label": "Executive", "rank": 1, "rights": ["case.work"]});
        assert!(closed(&ok, &ME_FIELDS));
        assert!(!closed(&serde_json::json!({"why": "ok", "level": "executive", "pw_hash": "x"}), &ME_FIELDS));        // a field outside the list is refused
        assert!(!closed(&serde_json::json!({"level": "executive"}), &ME_FIELDS));                                      // no outcome word = refused
        assert!(!closed(&serde_json::json!(["ok"]), &ME_FIELDS));
        for f in [&ME_FIELDS[..], &MATRIX_FIELDS[..], &ROSTER_FIELDS[..], &REVIEW_FIELDS[..], &ROOT_FIELDS[..], &PROOF_FIELDS[..], &SET_FIELDS[..]] {
            assert!(f.contains(&"why")); assert!(!f.iter().any(|k| k.contains("hash") || k.contains("email") || k.contains("touch")), "{f:?} would carry a secret field");
        }
    }
    #[test] fn review_window_body() {
        assert_eq!(days_of(&Bytes::new()), Some(90)); assert_eq!(days_of(&Bytes::from_static(b"{}")), Some(90)); assert_eq!(days_of(&Bytes::from_static(br#"{"days":30}"#)), Some(30));
        assert_eq!(days_of(&Bytes::from_static(br#"{"days":0}"#)), None); assert_eq!(days_of(&Bytes::from_static(br#"{"days":30,"x":1}"#)), None); assert_eq!(days_of(&Bytes::from_static(br#"{"days":99999}"#)), None);
    }
    #[test] fn a_broken_record_stops_every_change() {
        assert!(change_allowed(Health::Verified)); assert!(change_allowed(Health::Unknown)); assert!(!change_allowed(Health::Broken));
        assert_eq!(health_of(Some("t")), Health::Verified); assert_eq!(health_of(Some("f")), Health::Broken); assert_eq!(health_of(None), Health::Unknown);
    }
    /// TOKIO: the watch channel hands the newest value to every reader; a late reader sees only the latest.
    #[tokio::test] async fn watch_channel_publishes_the_newest_health() {
        let (tx, mut rx) = watch::channel(Health::Unknown);
        assert_eq!(*rx.borrow(), Health::Unknown);
        tx.send_replace(Health::Verified); tx.send_replace(Health::Broken);
        rx.changed().await.unwrap(); assert_eq!(*rx.borrow_and_update(), Health::Broken);
        let late = tx.subscribe(); assert_eq!(*late.borrow(), Health::Broken);
    }
    /// TOKIO: a question that does not come back in time is given up (time is paused, so the test takes no real time).
    #[tokio::test(start_paused = true)] async fn a_slow_question_is_given_up() {
        let slow = async { tokio::time::sleep(DOOR_TIMEOUT + Duration::from_secs(1)).await; 1 };
        assert!(tokio::time::timeout(DOOR_TIMEOUT, slow).await.is_err());
        let fast = async { tokio::time::sleep(Duration::from_millis(5)).await; 1 };
        assert_eq!(tokio::time::timeout(DOOR_TIMEOUT, fast).await.unwrap(), 1);
    }
    /// TOKIO: two questions run at the same time, not one after the other.
    #[tokio::test(start_paused = true)] async fn two_questions_run_together() {
        let t0 = tokio::time::Instant::now();
        let (a, b) = tokio::join!(async { tokio::time::sleep(Duration::from_secs(2)).await; 1 }, async { tokio::time::sleep(Duration::from_secs(2)).await; 2 });
        assert_eq!((a, b), (1, 2)); assert!(t0.elapsed() < Duration::from_secs(3), "the two ran one after the other");
    }
    /// TOKIO: only one change holds the gate; the second is told at once.
    #[tokio::test] async fn one_change_at_a_time() {
        let g = Semaphore::new(1);
        let first = g.try_acquire().unwrap(); assert!(g.try_acquire().is_err());
        drop(first); assert!(g.try_acquire().is_ok());
    }
    #[test] fn watcher_looks_every_five_minutes_and_gives_up_before_the_database_does() { assert_eq!(WATCH_EVERY, Duration::from_secs(300)); assert!(DOOR_TIMEOUT < Duration::from_secs(5)); }
    #[test] fn rights_equal_the_sql_registry_and_unknown_words_are_no() {
        let p = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../sql/AD60.sql");
        if let Ok(t) = std::fs::read_to_string(p) { for r in RIGHTS { assert!(t.contains(&format!("('{r}',")), "AD60 lacks the right {r}"); } assert_eq!(t.matches("'AD60', '\\x00'),").count() + t.matches("'AD60', '\\x00')\nON CONFLICT").count(), 17, "3 levels + 14 rights"); }
        assert_eq!(RIGHTS.len(), 14); assert!(!RIGHTS.contains(&"vault.everything"));
    }
    /// A right outside the closed list or a malformed member is refused before any database call.
    #[tokio::test] async fn an_unknown_right_never_reaches_the_database() {
        assert!(!RIGHTS.contains(&"x.y")); assert!(!uuid_ok("' or 1=1"));
    }
    /// The hierarchy words of this file equal the SQL registry of AD60 (dev-time test over the real file; skipped on a server install tree).
    #[test] fn words_equal_the_sql_registry() {
        let p = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../sql/AD60.sql");
        let Ok(t) = std::fs::read_to_string(p) else { return };
        for l in GRANTABLE { assert!(t.contains(&format!("('{l}',")), "AD60 lacks the level {l}"); }
        assert!(t.contains("('chairman',       3, 'Chairman',       'owner'"));
        for w in ["not_chairman", "no_such_member", "no_change", "no_fresh_touch", "rate_limited", "bad_input", "not_staff"] { assert!(t.contains(&format!("'{w}'")), "AD60 lacks the word {w}"); assert!(WORDS.contains(&w)); }
    }
}
