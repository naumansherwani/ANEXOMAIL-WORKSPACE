//! K11.3.C C-3 (28 Dec 2026, his 07:23 word "FOUNDER KE BHI BUN SE KHATHAM KER KE FOOTER WALI TECNOLOGY PE LEY JAO"): the founder deck on the founder Rust engine.
//! The 30 founder doors that ran on the old Bun server (server/routes admin, ai-credits, billing-support, crm, founder, glitch, movein, org, perf, revenue, storage) are answered here.
//! Technology: Rust + Tokio + Axum inside the founder binary; WebTransport primary (the founder kernel's /wt/rpc carries every /founder/v1 call), HTTP/3 fallback; every answer is signed
//! Ed25519 AND ML-DSA-65 by `crate::signed`; the database work is the closed list of SQL E288 (founder_deck_read288 / founder_deck_write288).
//! Rules (pure, tested): (1) a closed table of doors, nothing else is ever forwarded; (2) reads need a founder session, writes need a founder device token and the signed-write check (x-fo-sig);
//! (3) the uid and device come from the token, never from the body; (4) a write carries a request id that never runs twice; the nine dangerous writes need a fresh passkey grant bound to the change;
//! (5) bodies are at most 60 KB, a query has at most 8 short values; (6) a database refusal is shown in plain words, never as a raw error.
use axum::extract::{Path, RawQuery, State};
use axum::http::{HeaderMap, StatusCode};
use axum::response::Response;
use serde_json::{json, Map, Value};

use crate::passkey::{body_json, ctx, is_uuid, refuse, sbx, sql_err};

/// The closed list, the same 30 rows as public.founder_deck_doors288 (the gate reads this table against docs/claude/state/K11-3-C-LIST.json).
pub const DOORS: &[(&str, &str)] = &[
    ("GET", "admin/overview"), ("GET", "ai/credits/overview"), ("GET", "support/replies"), ("GET", "crm/state"), ("GET", "overview"), ("GET", "mailboxes"),
    ("GET", "ai-agents"), ("GET", "ai-mail"), ("GET", "glitch/health"), ("GET", "org/state"), ("GET", "org/list"), ("GET", "perf/overview"),
    ("GET", "revenue/overview"), ("GET", "storage/volumes"),
    ("POST", "support/replies/:id/replied"), ("POST", "movein/transition"), ("POST", "movein/schedule"), ("POST", "movein/mailbox"), ("POST", "movein/dns"),
    ("POST", "movein/runbook"), ("POST", "movein/exception"),
    ("POST", "crm/toggle"), ("POST", "org/kill-switch"), ("POST", "org/impersonate"), ("POST", "mailboxes/provision"),
    ("POST", "ai-mail/approve"), ("POST", "storage/volume"), ("POST", "movein/arm"), ("POST", "movein/rollback"), ("POST", "movein/invoice"),
];
const MAX_BODY: usize = 60_000;

/// Which door a path is, and the id a path may carry (support/replies/<uuid>/replied). None = not in the list.
pub fn door_of(method: &str, path: &str) -> Option<(&'static str, Option<String>)> {
    let path = path.trim_matches('/');
    if path.len() > 80 || !path.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'/' || b == b'-') { return None; }
    if method == "POST" {
        let p: Vec<&str> = path.split('/').collect();
        if p.len() == 4 && p[0] == "support" && p[1] == "replies" && p[3] == "replied" && is_uuid(p[2]) { return Some(("support/replies/:id/replied", Some(p[2].to_string()))); }
    }
    DOORS.iter().find(|(m, d)| *m == method && *d == path && !d.contains(':')).map(|(_, d)| (*d, None))
}

/// A query string as a small object of short plain values (the read doors take at most one: ai-mail state).
pub fn query_args(q: Option<&str>) -> Result<Value, &'static str> {
    let mut o = Map::new();
    for kv in q.unwrap_or("").split('&').filter(|s| !s.is_empty()) {
        let (k, v) = kv.split_once('=').unwrap_or((kv, ""));
        if o.len() >= 8 || k.is_empty() || k.len() > 24 || v.len() > 40 || !k.bytes().all(|b| b.is_ascii_lowercase() || b == b'_') || !v.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-') {
            return Err("the question has the wrong shape");
        }
        o.insert(k.to_string(), json!(v));
    }
    Ok(Value::Object(o))
}

/// The SQL arguments of one write, built from the browser's JSON: only args, request, grant, nonce and dry; uid and device are the token's.
pub fn write_args(b: &Value, uid: &str, did: &str, door: &str, id: Option<String>) -> Result<Value, &'static str> {
    let mut args = match b.get("args") { None => Map::new(), Some(Value::Object(m)) => m.clone(), _ => return Err("args must be an object") };
    if let Some(id) = id { args.insert("id".into(), json!(id)); }
    let request = b.get("request").and_then(|v| v.as_str()).filter(|s| is_uuid(s)).ok_or("a request id is required")?;
    let grant = match b.get("grant") { None | Some(Value::Null) => Value::Null, Some(Value::String(s)) if is_uuid(s) => json!(s), _ => return Err("the passkey grant has the wrong shape") };
    let nonce = match b.get("nonce") { None | Some(Value::Null) => Value::Null, Some(Value::String(s)) if (16..=64).contains(&s.len()) && s.bytes().all(|c| c.is_ascii_alphanumeric() || c == b'-' || c == b'_') => json!(s), _ => return Err("the nonce has the wrong shape") };
    let dry = b.get("dry").map(|v| v.as_bool() == Some(true)).unwrap_or(false);
    Ok(json!({"p_uid": uid, "p_device": did, "p_door": door, "p_args": Value::Object(args), "p_request": request, "p_grant": grant, "p_nonce": nonce, "p_dry": dry}))
}

/// GET /founder/v1/deck/{*door}
pub async fn read_ep(State(st): State<crate::S>, Path(rest): Path<String>, RawQuery(q): RawQuery, h: HeaderMap) -> Response {
    let c = match crate::authed(&st, &h).await { Ok(c) => c, Err(code) => return refuse(code, "please sign in again") };
    let Some((door, _)) = door_of("GET", &rest) else { return refuse(StatusCode::NOT_FOUND, "unknown door") };
    let args = match query_args(q.as_deref()) { Ok(a) => a, Err(e) => return refuse(StatusCode::BAD_REQUEST, e) };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    match sb.rpc_msg("founder_deck_read288", json!({"p_uid": c.sub, "p_door": door, "p_args": args})).await {
        Ok(v) => crate::signed(&st, v),
        Err((404, _)) => refuse(StatusCode::SERVICE_UNAVAILABLE, "This part is being set up. Please try again in a few minutes."),
        Err(e) => sql_err(e),
    }
}

/// POST /founder/v1/deck/{*door}
pub async fn write_ep(State(st): State<crate::S>, Path(rest): Path<String>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    if body.len() > MAX_BODY { return refuse(StatusCode::PAYLOAD_TOO_LARGE, "the request is too large"); }
    let path = format!("/founder/v1/deck/{}", rest.trim_matches('/'));
    let (uid, _email, did) = match ctx(&st, &h, &path, &body, true).await { Ok(x) => x, Err(r) => return r };
    let Some((door, id)) = door_of("POST", &rest) else { return refuse(StatusCode::NOT_FOUND, "unknown door") };
    let b = match body_json(&body) { Ok(b) => b, Err(r) => return r };
    let args = match write_args(&b, &uid, &did, door, id) { Ok(a) => a, Err(e) => return refuse(StatusCode::BAD_REQUEST, e) };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    match sb.rpc_msg("founder_deck_write288", args).await {
        Ok(v) => crate::signed(&st, json!({"ok": true, "door": door, "result": v})),
        Err((404, _)) => refuse(StatusCode::SERVICE_UNAVAILABLE, "This part is being set up. Please try again in a few minutes."),
        Err(e) => sql_err(e),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const U: &str = "2fc0579f-8113-47ea-b116-bb5a8db9202a";
    #[test]
    fn the_list_is_closed_and_thirty_long() {
        assert_eq!(DOORS.len(), 30);
        assert_eq!(DOORS.iter().filter(|(m, _)| *m == "GET").count(), 14);
        assert_eq!(door_of("GET", "overview").unwrap().0, "overview");
        assert_eq!(door_of("GET", "/org/list/").unwrap().0, "org/list");
        assert!(door_of("POST", "overview").is_none(), "a read door is never written");
        assert!(door_of("GET", "crm/toggle").is_none(), "a write door is never read");
        assert!(door_of("GET", "../founder_accounts").is_none());
        assert!(door_of("GET", "Overview").is_none());
        assert!(door_of("POST", "support/replies/:id/replied").is_none(), "the pattern itself is not a path");
        let (d, id) = door_of("POST", &format!("support/replies/{U}/replied")).unwrap();
        assert_eq!((d, id.as_deref()), ("support/replies/:id/replied", Some(U)));
        assert!(door_of("POST", "support/replies/not-a-uuid/replied").is_none());
    }
    #[test]
    fn query_and_body_keep_their_shape() {
        assert_eq!(query_args(Some("state=draft")).unwrap(), json!({"state": "draft"}));
        assert!(query_args(Some("state=a%27b")).is_err());
        assert!(query_args(Some("a=1&b=1&c=1&d=1&e=1&f=1&g=1&h=1&i=1")).is_err(), "at most 8 values");
        assert!(query_args(Some("State=x")).is_err(), "plain lower keys only");
        let a = write_args(&json!({"args": {"deal_id": U}, "request": U, "p_uid": "attacker", "p_device": "x"}), "me", "dev", "movein/arm", None).unwrap();
        assert_eq!(a["p_uid"], "me");
        assert_eq!(a["p_device"], "dev");
        assert_eq!(a["p_door"], "movein/arm");
        assert_eq!(a["p_grant"], Value::Null);
        assert!(write_args(&json!({"args": {}}), "me", "dev", "crm/toggle", None).is_err(), "no request id");
        assert!(write_args(&json!({"args": [], "request": U}), "me", "dev", "crm/toggle", None).is_err());
        assert!(write_args(&json!({"args": {}, "request": U, "grant": "nope"}), "me", "dev", "crm/toggle", None).is_err());
        assert!(write_args(&json!({"args": {}, "request": U, "nonce": "short"}), "me", "dev", "crm/toggle", None).is_err());
        let b = write_args(&json!({"args": {"id": "attacker"}, "request": U}), "me", "dev", "support/replies/:id/replied", Some(U.into())).unwrap();
        assert_eq!(b["p_args"]["id"], U, "the id comes from the path, never from the body");
    }
}
