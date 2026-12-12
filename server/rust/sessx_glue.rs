// ============================================================================
// sessx_glue.rs — the I/O half of the sign-in session doors (P7-AUTH AW-SIGNIN, sub-phase S1, 13 Dec 2026). Rust ONLY: these two doors have no Bun fallback on any package.
//
//   session.list  { ua? }  -> [ { id, device, browser, ip, location, last_seen_at, created_at, current, known } ]
//        the devices that are REALLY signed in (the truth is the sign-in session table of the auth service, SQL door session_list233); when the browser
//        sends its own name (ua) the current session gets its device name first (session_touch233; one row per sign-in session, never one per token refresh).
//   session.end   { id }   -> { ok, was_current }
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
fn forget_session(sid: &str) {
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

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, _email) = match crate::auth_user(token).await {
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
                Ok(v) => crate::ok(v.get("sessions").cloned().unwrap_or_else(|| json!([]))).into_response(),
                Err(r) => r,
            }
        }
        "session.end" => {
            let id = input.get("id").and_then(|x| x.as_str()).unwrap_or("").to_ascii_lowercase();
            if !sc::is_uuid(&id) {
                return fail(StatusCode::BAD_REQUEST, "bad_request");
            }
            match door("session_end233", json!({ "p_user": uid, "p_target": id, "p_actor_sid": sid })).await {
                Ok(v) => {
                    forget_session(&id);
                    crate::ok(json!({ "ok": true, "was_current": v.get("was_current").and_then(|x| x.as_bool()).unwrap_or(false) })).into_response()
                }
                Err(r) => r,
            }
        }
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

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
