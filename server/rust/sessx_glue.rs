// ============================================================================
// sessx_glue.rs — the I/O half of the sign-in session doors (P7-AUTH AW-SIGNIN, sub-phase S1, 13 Dec 2026). Rust ONLY: these two doors have no Bun fallback on any package.
//
//   session.list  { ua? }  -> [ { id, device, browser, ip, location, last_seen_at, created_at, current, known } ]
//        the devices that are REALLY signed in (the truth is the sign-in session table of the auth service, SQL door session_list233); when the browser
//        sends its own name (ua) the current session gets its device name first (session_touch233; one row per sign-in session, never one per token refresh).
//   session.end   { id }   -> { ok, was_current }
//   session.signout {}     -> { ok }   (S1b, 13 Dec 2026: this device signs out for real; the same SQL door on the caller's own session)
//        ends one device: SQL door session_end233 deletes the real sign-in session, stamps the row and writes the ledger line in ONE transaction; then this
//        engine forgets that session at once (the 5 second "session alive" answer and the 20 second token cache), so the device is out without a wait.
//
// The old code (Lovable, Bun) only stamped a row keyed by the token hash; the other device stayed signed in. Rules live in sessx_core.rs (unit-tested).
// Answers of these doors are signed like every verified door (area "/rpc/session." in ansign_core.rs): Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal.
// Child module of the crate root (main.rs): uses crate::auth_user, crate::sb_rpc, crate::ok, crate::err and the two caches AUTH_CACHE and SESS_ALIVE.
// ============================================================================

use crate::sessx_core as sc;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    sc::owns_name(proc)
}

fn fail(status: StatusCode, code: &str) -> Resp {
    crate::err(status, code, code).into_response()
}

/// The short reason of a failed SQL door for the engine log: code and message of the database answer, never the details, never the request.
fn door_reason(raw: &str) -> String {
    match serde_json::from_str::<Value>(raw) {
        Ok(v) => {
            let code = v.get("code").and_then(|x| x.as_str()).unwrap_or("-");
            let msg: String = v.get("message").and_then(|x| x.as_str()).unwrap_or("-").chars().filter(|c| !c.is_control()).take(160).collect();
            format!("code {code} message {msg}")
        }
        Err(_) => "no database answer (transport)".to_string(),
    }
}

async fn door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Err(why) => {
            eprintln!("sessx: door {func} failed: {}", door_reason(&why));
            Err(fail(StatusCode::INTERNAL_SERVER_ERROR, "session_failed"))
        }
        Ok(v) => {
            if v.get("ok").and_then(|x| x.as_bool()) == Some(true) {
                Ok(v)
            } else {
                let code = v.get("error").and_then(|x| x.as_str()).unwrap_or("session_failed").to_string();
                let s = StatusCode::from_u16(sc::error_status(&code)).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR);
                Err(fail(s, if s == StatusCode::INTERNAL_SERVER_ERROR { "session_failed" } else { &code }))
            }
        }
    }
}

/// After a session is ended: this engine must not answer for it from memory. The "alive" answer becomes false now, and every cached token of that session is dropped.
pub(crate) fn forget_session(sid: &str) {
    if let Some(cache) = crate::SESS_ALIVE.get() {
        if let Ok(mut m) = cache.lock() {
            m.insert(sid.to_string(), (std::time::Instant::now(), false));
        }
    }
    if let Some(cache) = crate::AUTH_CACHE.get() {
        if let Ok(mut m) = cache.lock() {
            m.retain(|tok, _| sc::token_sid(tok).as_deref() != Some(sid));
        }
    }
}

/// S1b: a session that has no device name yet is named from the auth service's own user agent (sessions that began before E233 or on the old road);
/// the raw agent text never leaves the engine.
fn name_rows(mut rows: Value) -> Value {
    if let Some(a) = rows.as_array_mut() {
        // the page promises "Server checks are not listed": a session that a server program opened (our own install checks sign in from the server)
        // and that never got a device name is left out, unless it is the caller's own session
        a.retain(|r| {
            let named = !r.get("device").map(|d| d.is_null()).unwrap_or(true) || !r.get("browser").map(|b| b.is_null()).unwrap_or(true);
            let current = r.get("current").and_then(|c| c.as_bool()) == Some(true);
            let ua = r.get("ua").and_then(|u| u.as_str()).map(sc::clean_ua);
            !(matches!(ua.as_deref(), Some(u) if !u.is_empty() && sc::is_server_ua(u)) && !named && !current)
        });
        for r in a.iter_mut() {
            let Some(o) = r.as_object_mut() else { continue };
            let ua = o.remove("ua");
            let has_name = o.get("device").map(|d| !d.is_null()).unwrap_or(false) || o.get("browser").map(|b| !b.is_null()).unwrap_or(false);
            if let Some((browser, device)) = sc::name_from_ua(has_name, ua.as_ref().and_then(|u| u.as_str())) {
                o.insert("browser".into(), json!(browser));
                o.insert("device".into(), json!(device));
            }
        }
    }
    rows
}

/// O-71 (his 17 Dec 2026 word): the plan's trusted-device number for this account (resolve_plan, the same door every Rust area asks).
/// A failed lookup gives no limit: nobody is ever made untrusted on a guess.
pub(crate) async fn trusted_limit(uid: &str, email: &str) -> Option<usize> {
    let plan = crate::sb_rpc("resolve_plan", json!({ "_user_id": uid, "_email": email })).await.ok()?;
    sc::trusted_device_limit(plan.as_str()?)
}

/// O-71: every listed device gets trusted = true or false (the oldest devices up to the plan number are trusted). Returns how many are trusted.
fn mark_trust(rows: Value, limit: Option<usize>) -> (Value, usize) {
    let now_ms = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0);
    mark_trust_at(rows, limit, now_ms)
}

fn mark_trust_at(mut rows: Value, limit: Option<usize>, now_ms: i64) -> (Value, usize) {
    let ids: Vec<(String, Option<i64>)> = rows
        .as_array()
        .map(|a| {
            a.iter()
                .filter_map(|r| {
                    // a device not seen for 30 days holds no trusted place (the current device is never stale: it is being seen now)
                    let current = r.get("current").and_then(|c| c.as_bool()) == Some(true);
                    let seen = r.get("last_seen_at").and_then(|x| x.as_str()).and_then(sc::parse_iso_ms);
                    if !current && sc::is_stale(seen, now_ms) {
                        return None;
                    }
                    let id = r.get("id").and_then(|x| x.as_str())?.to_string();
                    let t = r.get("created_at").and_then(|x| x.as_str()).and_then(sc::parse_iso_ms);
                    Some((id, t))
                })
                .collect()
        })
        .unwrap_or_default();
    let trusted = sc::trusted_ids(&ids, limit);
    if let Some(a) = rows.as_array_mut() {
        for r in a.iter_mut() {
            let is = r.get("id").and_then(|x| x.as_str()).map(|id| trusted.iter().any(|t| t == id)).unwrap_or(false);
            if let Some(o) = r.as_object_mut() {
                o.insert("trusted".into(), json!(is));
            }
        }
    }
    (rows, trusted.len())
}

/// O-71: is THIS sign-in session trusted, and when did it begin. None = not known (the list could not be read): the caller then does nothing.
pub(crate) async fn session_trust(uid: &str, email: &str, sid: &str) -> Option<(bool, Option<i64>)> {
    let limit = trusted_limit(uid, email).await;
    let v = crate::sb_rpc("session_list233", json!({ "p_user": uid, "p_sid": sid })).await.ok()?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return None;
    }
    let (rows, _) = mark_trust(name_rows(v.get("sessions").cloned().unwrap_or_else(|| json!([]))), limit);
    let row = rows.as_array()?.iter().find(|r| r.get("id").and_then(|x| x.as_str()).map(|i| i.eq_ignore_ascii_case(sid)) == Some(true))?.clone();
    let trusted = row.get("trusted").and_then(|x| x.as_bool()).unwrap_or(true);
    let created = row.get("created_at").and_then(|x| x.as_str()).and_then(sc::parse_iso_ms);
    Some((trusted, created))
}

/// Review fix O-71: the trust of the caller and of a target device in one read. None = not known.
async fn pair_trust(uid: &str, email: &str, own: &str, target: &str) -> Option<(bool, bool)> {
    let limit = trusted_limit(uid, email).await;
    let v = crate::sb_rpc("session_list233", json!({ "p_user": uid, "p_sid": own })).await.ok()?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return None;
    }
    let (rows, _) = mark_trust(name_rows(v.get("sessions").cloned().unwrap_or_else(|| json!([]))), limit);
    let t = |id: &str| -> Option<bool> {
        rows.as_array()?.iter().find(|r| r.get("id").and_then(|x| x.as_str()).map(|i| i.eq_ignore_ascii_case(id)) == Some(true))?.get("trusted")?.as_bool()
    };
    Some((t(own)?, t(target).unwrap_or(false)))
}

/// T7: a session whose device key is bound (SQL E239) carries bound = true; every other row carries bound = false. Nothing else of the binding leaves the engine.
fn mark_bound(mut rows: Value, bound: &[String]) -> Value {
    if let Some(a) = rows.as_array_mut() {
        for r in a.iter_mut() {
            let is = r.get("id").and_then(|x| x.as_str()).map(|id| bound.iter().any(|b| b.eq_ignore_ascii_case(id))).unwrap_or(false);
            if let Some(o) = r.as_object_mut() {
                o.insert("bound".into(), json!(is));
            }
        }
    }
    rows
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized"),
    };
    // the token was verified just above; only then is its payload read
    let sid = sc::token_sid(token);
    match proc {
        "session.list" => {
            if let Some(cur) = sid.as_deref() {
                let ua = input.get("ua").and_then(|x| x.as_str()).map(sc::clean_ua).unwrap_or_default();
                if !sc::is_server_ua(&ua) {
                    let (browser, device) = sc::describe_ua(&ua);
                    // naming the current device is a convenience; the list is still shown if it fails
                    let _ = door("session_touch233", json!({ "p_user": uid, "p_sid": cur, "p_device": device, "p_browser": browser })).await;
                }
            }
            match door("session_list233", json!({ "p_user": uid, "p_sid": sid })).await {
                Ok(v) => {
                    let bound = crate::dbscx_glue::bound_sids(&uid).await;
                    let limit = trusted_limit(&uid, &email).await;
                    let (rows, _) = mark_trust(name_rows(v.get("sessions").cloned().unwrap_or_else(|| json!([]))), limit);
                    crate::ok(mark_bound(rows, &bound)).into_response()
                }
                Err(r) => r,
            }
        }
        "session.end" => {
            let id = input.get("id").and_then(|x| x.as_str()).unwrap_or("").to_ascii_lowercase();
            if !sc::is_uuid(&id) {
                return fail(StatusCode::BAD_REQUEST, "bad_request");
            }
            // Review fix O-71: an untrusted device may not sign out a trusted one (it would make itself trusted). Unknown trust changes nothing.
            if let Some(own) = sid.as_deref() {
                if !own.eq_ignore_ascii_case(&id) {
                    if let Some((caller, target)) = pair_trust(&uid, &email, own, &id).await {
                        if !sc::may_end(caller, target, false) {
                            return crate::err(StatusCode::FORBIDDEN, "device_not_trusted", sc::NOT_TRUSTED_END_MESSAGE).into_response();
                        }
                    }
                }
            }
            match door("session_end233", json!({ "p_user": uid, "p_target": id, "p_actor_sid": sid })).await {
                Ok(v) => {
                    forget_session(&id);
                    crate::ok(json!({ "ok": true, "was_current": v.get("was_current").and_then(|x| x.as_bool()).unwrap_or(false) })).into_response()
                }
                Err(r) => r,
            }
        }
        "session.signout" => {
            // S1b: sign out this device for real. With a session id the SQL door deletes the sign-in session (and writes the sign-out line);
            // a session that is already gone counts as signed out. Without one, the auth service ends the token's session itself.
            match sid.as_deref() {
                Some(own) => match crate::sb_rpc("session_end233", json!({ "p_user": uid, "p_target": own, "p_actor_sid": own })).await {
                    Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) || v.get("error").and_then(|x| x.as_str()) == Some("session_not_found") => {
                        forget_session(own);
                        crate::ok(json!({ "ok": true })).into_response()
                    }
                    Ok(v) => {
                        let code = v.get("error").and_then(|x| x.as_str()).unwrap_or("session_failed").to_string();
                        let s = StatusCode::from_u16(sc::error_status(&code)).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR);
                        fail(s, if s == StatusCode::INTERNAL_SERVER_ERROR { "session_failed" } else { &code })
                    }
                    Err(why) => {
                        eprintln!("sessx: door session_end233 failed: {}", door_reason(&why));
                        fail(StatusCode::INTERNAL_SERVER_ERROR, "session_failed")
                    }
                },
                None => {
                    if let Some((url, key)) = crate::sb() {
                        let _ = crate::http()
                            .post(format!("{url}/auth/v1/logout?scope=local"))
                            .header("apikey", &key)
                            .header("authorization", format!("Bearer {token}"))
                            .send()
                            .await;
                    }
                    crate::ok(json!({ "ok": true })).into_response()
                }
            }
        }
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rows_without_a_name_are_named_and_the_raw_agent_is_dropped() {
        let rows = json!([
            {"id": "1", "device": null, "browser": null, "ua": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"},
            {"id": "2", "device": "Windows", "browser": "Chrome", "ua": "Mozilla/5.0 (Macintosh) Firefox/146.0"},
            {"id": "3", "device": null, "browser": null, "ua": null}
        ]);
        let out = name_rows(rows);
        let srv = name_rows(json!([{"id": "s", "device": null, "browser": null, "ua": "Python-urllib/3.12", "current": false}, {"id": "c", "device": null, "browser": null, "ua": "Python-urllib/3.12", "current": true}]));
        assert_eq!(srv.as_array().unwrap().len(), 1, "a server check session is not listed, the caller's own session always is");
        assert_eq!(srv[0]["id"], "c");
        assert!(out.to_string().find("Mozilla").is_none(), "the raw agent never leaves the engine");
        assert_eq!(out[0]["device"], "iPhone");
        assert_eq!((out[1]["device"].as_str(), out[1]["browser"].as_str()), (Some("Windows"), Some("Chrome")));
        assert!(out[2]["device"].is_null());
    }

    #[test]
    fn the_log_line_never_carries_details_or_the_request() {
        let raw = r#"{"code":"42703","details":"Failing row contains (secret@example.com)","hint":null,"message":"column s.value does not exist"}"#;
        let line = door_reason(raw);
        assert!(line.contains("42703") && line.contains("column s.value does not exist"));
        assert!(!line.contains("secret@example.com") && !line.contains("Failing row"));
        assert_eq!(door_reason("<html>bad gateway</html>"), "no database answer (transport)");
        let long = format!(r#"{{"code":"X","message":"{}"}}"#, "m".repeat(500));
        assert!(door_reason(&long).len() < 200);
    }

    #[test]
    fn the_oldest_devices_up_to_the_plan_number_are_trusted() {
        let rows = json!([
            {"id": "new", "created_at": "2026-12-17T03:00:00+00:00", "current": true},
            {"id": "old1", "created_at": "2026-12-10T03:00:00+00:00"},
            {"id": "old2", "created_at": "2026-12-12T03:00:00.5+00:00"}
        ]);
        let (out, n) = mark_trust(rows.clone(), Some(2));
        assert_eq!(n, 2);
        let t = |id: &str| out.as_array().unwrap().iter().find(|r| r["id"] == id).unwrap()["trusted"].as_bool().unwrap();
        assert!(t("old1") && t("old2") && !t("new"));
        let (all, n_all) = mark_trust(rows, None);
        assert_eq!(n_all, 3);
        assert!(all.as_array().unwrap().iter().all(|r| r["trusted"] == true));
        // review fix: a forgotten device (not seen for 30 days) gives its place to the new device
        let now = sc::parse_iso_ms("2026-12-17T04:00:00+00:00").unwrap();
        let stale = json!([
            {"id": "new", "created_at": "2026-12-17T03:00:00+00:00", "last_seen_at": "2026-12-17T03:00:00+00:00", "current": true},
            {"id": "old1", "created_at": "2026-10-01T03:00:00+00:00", "last_seen_at": "2026-10-02T03:00:00+00:00"},
            {"id": "old2", "created_at": "2026-12-12T03:00:00+00:00", "last_seen_at": "2026-12-16T03:00:00+00:00"}
        ]);
        let (o, k) = mark_trust_at(stale, Some(2), now);
        assert_eq!(k, 2);
        let t2 = |id: &str| o.as_array().unwrap().iter().find(|r| r["id"] == id).unwrap()["trusted"].as_bool().unwrap();
        assert!(t2("new") && t2("old2") && !t2("old1"));
    }

    #[test]
    fn a_ended_session_is_forgotten_at_once() {
        let sid = "0b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3";
        let other = "1b0c1d2e-3f40-4a5b-8c6d-7e8f90a1b2c3";
        // base64url of {"session_id":"<sid>"} built by hand for both tokens
        fn tok(sid: &str) -> String {
            const A: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
            let p = format!("{{\"session_id\":\"{sid}\"}}");
            let mut s = String::new();
            for ch in p.as_bytes().chunks(3) {
                let n = (ch[0] as u32) << 16 | (*ch.get(1).unwrap_or(&0) as u32) << 8 | *ch.get(2).unwrap_or(&0) as u32;
                s.push(A[(n >> 18) as usize & 63] as char);
                s.push(A[(n >> 12) as usize & 63] as char);
                if ch.len() > 1 { s.push(A[(n >> 6) as usize & 63] as char); }
                if ch.len() > 2 { s.push(A[n as usize & 63] as char); }
            }
            format!("h.{s}.sig")
        }
        let (t1, t2) = (tok(sid), tok(other));
        let auth = crate::AUTH_CACHE.get_or_init(|| std::sync::Mutex::new(std::collections::HashMap::new()));
        let alive = crate::SESS_ALIVE.get_or_init(|| std::sync::Mutex::new(std::collections::HashMap::new()));
        auth.lock().unwrap().insert(t1.clone(), (std::time::Instant::now(), ("u1".to_string(), "a@x".to_string())));
        auth.lock().unwrap().insert(t2.clone(), (std::time::Instant::now(), ("u2".to_string(), "b@x".to_string())));
        alive.lock().unwrap().insert(sid.to_string(), (std::time::Instant::now(), true));
        forget_session(sid);
        assert!(!auth.lock().unwrap().contains_key(&t1), "the token of the ended session is dropped");
        assert!(auth.lock().unwrap().contains_key(&t2), "another session keeps its token");
        assert_eq!(alive.lock().unwrap().get(sid).map(|v| v.1), Some(false), "the ended session answers not alive at once");
        auth.lock().unwrap().remove(&t2);
    }
}
