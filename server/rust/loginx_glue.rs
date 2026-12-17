// ============================================================================
// loginx_glue.rs — the Rust sign-in doors (P7-AUTH AW-SIGNIN, sub-phase S1b, 13 Dec 2026). Public doors: they run BEFORE a session exists.
//
//   auth.login   { email, password }  -> the same answer as auth.session (authx_glue::session_body) + token, refresh_token, expires_at
//   auth.refresh { refresh_token }    -> { token, refresh_token, expires_at }
//
// What is different from the old sign-in code (Lovable, Bun, server/routes/auth.ts), on purpose:
//   * no founder branch at all (finding A4): a founder address is sent to the founder portal, the env password bootstrap does not exist here;
//   * no second step (his 10 Nov law; his look of 13 Dec: 0 accounts have one): an account that still has a verified factor is signed out again and told plainly;
//   * every sign-in names its device on the ONE row of its sign-in session (SQL E233 session_touch233), and a NEW session is a line on the sign-in ledger
//     (SHA-256 AND SHA-512); a token refresh never makes a new row (finding A2);
//   * the answers are signed with Ed25519 AND ML-DSA-65 over the browser's nonce (exact doors in ansign_core.rs) and checked by the Rust WASM kernel.
// The auth service is asked over the engine's own HTTPS client; the password goes to it and nowhere else (never logged, never stored, never in an answer).
// Child module of the crate root: uses crate::sb, crate::http, crate::sb_rpc, crate::sb_select, crate::ok, crate::err, crate::authx_glue, crate::sessx_core.
// ============================================================================

use crate::loginx_core as lc;
use crate::sessx_core as sc;
use axum::{
    http::{HeaderMap, StatusCode},
    response::IntoResponse,
};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn public_owns(proc: &str) -> bool {
    lc::public_name(proc)
}

/// The sign-in doors need no session, so they are answered by `public` before the token check; the signed-in road owns nothing here.
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc")
}

fn fail(status: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(status, code, msg).into_response()
}

fn hdr<'a>(h: &'a HeaderMap, k: &str) -> Option<&'a str> {
    h.get(k).and_then(|v| v.to_str().ok())
}

pub(crate) fn enc(v: &str) -> String {
    v.bytes()
        .map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') { (b as char).to_string() } else { format!("%{:02X}", b) })
        .collect()
}

/// The key the auth service wants in its apikey header: the public (anon) key when the engine has one, else the service key.
pub(crate) fn apikey() -> Option<(String, String)> {
    let (url, service) = crate::sb()?;
    let anon = std::env::var("SUPABASE4_ANON_KEY").ok().filter(|s| !s.is_empty());
    Some((url, anon.unwrap_or(service)))
}

/// One call to the auth service token door. Ok(json) on success; Err(status, error_code, message) otherwise (status 0 = no answer).
pub(crate) async fn token_grant(grant: &str, body: Value) -> Result<Value, (u16, String, String)> {
    let Some((url, key)) = apikey() else { return Err((0, String::new(), "not configured".into())) };
    let sent = crate::http()
        .post(format!("{url}/auth/v1/token?grant_type={grant}"))
        .header("apikey", &key)
        .header("content-type", "application/json")
        .json(&body)
        .send()
        .await;
    let res = match sent {
        Ok(r) => r,
        Err(_) => return Err((0, String::new(), "transport".into())),
    };
    let status = res.status().as_u16();
    let j: Value = res.json().await.unwrap_or(Value::Null);
    if (200..300).contains(&status) {
        return Ok(j);
    }
    let code = ["error_code", "code", "error"].iter().find_map(|k| j.get(*k).and_then(|x| x.as_str())).unwrap_or("").to_string();
    let msg = ["msg", "message", "error_description"].iter().find_map(|k| j.get(*k).and_then(|x| x.as_str())).unwrap_or("").to_string();
    Err((status, code, msg))
}

/// Ends the session of a token at the auth service (used when an account that still has a second step tries the Rust door).
pub(crate) async fn auth_logout(token: &str) {
    if let Some((url, key)) = apikey() {
        let _ = crate::http()
            .post(format!("{url}/auth/v1/logout?scope=local"))
            .header("apikey", &key)
            .header("authorization", format!("Bearer {token}"))
            .send()
            .await;
    }
}

/// Names the device on the ONE row of this sign-in session (E233). A failure never stops a sign-in; the list reads the real sessions anyway.
pub(crate) async fn touch(uid: &str, token: &str, h: &HeaderMap) {
    let Some(sid) = sc::token_sid(token) else { return };
    let ua = sc::clean_ua(hdr(h, "user-agent").unwrap_or(""));
    let (device, browser) = if sc::is_server_ua(&ua) {
        (Value::Null, Value::Null)
    } else {
        let (b, d) = sc::describe_ua(&ua);
        (json!(d), json!(b))
    };
    let ip = lc::client_ip(hdr(h, "x-forwarded-for"), hdr(h, "x-real-ip"));
    if let Err(why) = crate::sb_rpc("session_touch233", json!({ "p_user": uid, "p_sid": sid, "p_device": device, "p_browser": browser, "p_ip": ip })).await {
        let code = serde_json::from_str::<Value>(&why).ok().and_then(|v| v.get("code").and_then(|c| c.as_str()).map(str::to_string)).unwrap_or_else(|| "-".into());
        eprintln!("loginx: session_touch233 failed: code {code}");
    }
}

pub(crate) fn token_fields(j: &Value) -> Option<(String, String, Value)> {
    let token = j.get("access_token").and_then(|x| x.as_str()).filter(|s| !s.is_empty())?.to_string();
    let refresh = j.get("refresh_token").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let expires = j.get("expires_at").filter(|x| x.is_number()).cloned().unwrap_or(Value::Null);
    Some((token, refresh, expires))
}

pub(crate) fn has_verified_factor(user: &Value) -> bool {
    user.get("factors").and_then(|f| f.as_array()).map(|a| a.iter().any(|f| f.get("status").and_then(|s| s.as_str()) == Some("verified"))).unwrap_or(false)
}

pub(crate) async fn is_founder_address(email: &str) -> bool {
    if std::env::var("FOUNDER_EMAIL").ok().map(|f| f.trim().eq_ignore_ascii_case(email)).unwrap_or(false) {
        return true;
    }
    match crate::sb_select(&format!("founder_accounts?select=user_id&email=eq.{}&limit=1", enc(email))).await {
        Ok(Value::Array(a)) => !a.is_empty(),
        Ok(_) => false,
        // the founder table could not be read: fail closed, the old road (or a second try) decides
        Err(_) => true,
    }
}

/// S5 TWO-ID (SQL E242): the typed name becomes the account's own address. A company address is asked from sign_in_name_resolve242 (it re-checks every
/// condition live and never says why it refuses); a bare name or an @anexomail.com address keeps the old rule. When E242 is not installed yet the old rule
/// answers for everything, so nothing changes before the SQL line ran. The typed text is never logged.
pub(crate) async fn sign_in_identity(raw: &str) -> lc::Identity {
    let Some(addr) = lc::company_address(raw) else { return lc::plain_identity(raw) };
    match crate::sb_rpc("sign_in_name_resolve242", json!({ "p_typed": addr })).await {
        Ok(v) => lc::resolved_identity(v.as_str()),
        Err(why) => {
            let code = serde_json::from_str::<Value>(&why).ok().and_then(|v| v.get("code").and_then(|c| c.as_str()).map(str::to_string)).unwrap_or_else(|| "-".into());
            // PGRST202 / 42883 = the door does not exist yet (E242 not installed): the old rule; any other fault refuses (fail closed, nothing is guessed)
            if code == "PGRST202" || code == "42883" {
                lc::plain_identity(raw)
            } else {
                eprintln!("loginx: sign_in_name_resolve242 failed: code {code}");
                lc::Identity::NoSuchName
            }
        }
    }
}

async fn login(input: &Value, h: &HeaderMap) -> Resp {
    let password = input.get("password").and_then(|x| x.as_str()).unwrap_or("");
    let email = match sign_in_identity(input.get("email").and_then(|x| x.as_str()).unwrap_or("")).await {
        lc::Identity::Email(e) if lc::password_ok(password) => e,
        lc::Identity::NoSuchName if lc::password_ok(password) => return fail(StatusCode::UNAUTHORIZED, "invalid_credentials", lc::CREDENTIALS_MESSAGE),
        _ => return fail(StatusCode::BAD_REQUEST, "bad_request", "Email and password are required."),
    };
    if is_founder_address(&email).await {
        return fail(StatusCode::FORBIDDEN, "founder_portal_only", lc::FOUNDER_MESSAGE);
    }
    let j = match token_grant("password", json!({ "email": email, "password": password })).await {
        Ok(j) => j,
        Err((st, code, msg)) => {
            return match lc::classify(st, &code, &msg) {
                lc::AuthFail::Credentials => fail(StatusCode::UNAUTHORIZED, "invalid_credentials", lc::CREDENTIALS_MESSAGE),
                lc::AuthFail::Pending => fail(StatusCode::FORBIDDEN, "account_pending", lc::PENDING_MESSAGE),
                lc::AuthFail::Unavailable => fail(StatusCode::SERVICE_UNAVAILABLE, "auth_temporarily_unavailable", "Sign-in is busy. Try again in a moment."),
            };
        }
    };
    finish(&j, &email, h).await
}

/// The common end of every sign-in (password, sign-in link): the token pair of the auth service becomes the session answer.
/// No second step (an account that still has one is signed out again), the device is named on its ONE session row, the answer equals auth.session + the tokens.
pub(crate) async fn finish(j: &Value, email_hint: &str, h: &HeaderMap) -> Resp {
    let Some((token, refresh, expires)) = token_fields(j) else {
        return fail(StatusCode::SERVICE_UNAVAILABLE, "auth_temporarily_unavailable", "Sign-in is busy. Try again in a moment.");
    };
    let user = j.get("user").cloned().unwrap_or(Value::Null);
    let uid = user.get("id").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let uemail = user.get("email").and_then(|x| x.as_str()).unwrap_or(email_hint).to_string();
    if !sc::is_uuid(&uid) {
        auth_logout(&token).await;
        return fail(StatusCode::SERVICE_UNAVAILABLE, "auth_temporarily_unavailable", "Sign-in is busy. Try again in a moment.");
    }
    if has_verified_factor(&user) {
        auth_logout(&token).await;
        return fail(StatusCode::FORBIDDEN, "two_step_retired", lc::TWO_STEP_MESSAGE);
    }
    touch(&uid, &token, h).await;
    let mut body = crate::authx_glue::session_body(&uid, &uemail).await;
    if let Some(o) = body.as_object_mut() {
        o.insert("token".into(), json!(token));
        if !refresh.is_empty() {
            o.insert("refresh_token".into(), json!(refresh));
            o.insert("expires_at".into(), expires);
        }
    }
    crate::dbscx_glue::offer(crate::ok(body).into_response(), &token)
}

async fn refresh(input: &Value, h: &HeaderMap) -> Resp {
    let rt = input.get("refresh_token").and_then(|x| x.as_str()).unwrap_or("");
    if !lc::refresh_token_ok(rt) {
        return fail(StatusCode::BAD_REQUEST, "refresh_token_required", "refresh_token_required");
    }
    let j = match token_grant("refresh_token", json!({ "refresh_token": rt })).await {
        Ok(j) => j,
        Err((st, code, msg)) => {
            return match lc::classify(st, &code, &msg) {
                lc::AuthFail::Unavailable => fail(StatusCode::SERVICE_UNAVAILABLE, "auth_temporarily_unavailable", "auth_temporarily_unavailable"),
                _ => fail(StatusCode::UNAUTHORIZED, "refresh_invalid", "refresh_invalid"),
            };
        }
    };
    let Some((token, refresh, expires)) = token_fields(&j) else {
        return fail(StatusCode::SERVICE_UNAVAILABLE, "auth_temporarily_unavailable", "auth_temporarily_unavailable");
    };
    if let Some(uid) = j.get("user").and_then(|u| u.get("id")).and_then(|x| x.as_str()).filter(|u| sc::is_uuid(u)) {
        touch(uid, &token, h).await;
        // O-71 (his 17 Dec 2026 word): a device that is not one of the trusted devices of the plan stays signed in for at most 12 hours.
        // Sign-in itself is never refused; only an old untrusted session ends here (the real sign-in session is deleted, one ledger line).
        // Anything unknown (list unreadable, start time unknown, plan unknown) changes nothing.
        let email = j.get("user").and_then(|u| u.get("email")).and_then(|x| x.as_str()).unwrap_or("");
        if let Some(sid) = sc::token_sid(&token) {
            if let Some((false, created)) = crate::sessx_glue::session_trust(uid, email, &sid).await {
                let now_ms = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0);
                if sc::untrusted_session_over(created, now_ms) {
                    let _ = crate::sb_rpc("session_end233", json!({ "p_user": uid, "p_target": sid, "p_actor_sid": sid })).await;
                    crate::sessx_glue::forget_session(&sid);
                    return fail(StatusCode::UNAUTHORIZED, "device_not_trusted", sc::NOT_TRUSTED_MESSAGE);
                }
            }
        }
    }
    crate::ok(json!({ "token": token, "refresh_token": if refresh.is_empty() { Value::Null } else { json!(refresh) }, "expires_at": expires })).into_response()
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    match proc {
        "auth.login" => login(input, headers).await,
        "auth.refresh" => refresh(input, headers).await,
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn factor_detection() {
        assert!(!has_verified_factor(&json!({})));
        assert!(!has_verified_factor(&json!({"factors": [{"status": "unverified"}]})));
        assert!(has_verified_factor(&json!({"factors": [{"status": "unverified"}, {"status": "verified"}]})));
    }

    #[test]
    fn token_fields_need_a_token() {
        assert!(token_fields(&json!({})).is_none());
        assert!(token_fields(&json!({"access_token": ""})).is_none());
        let (t, r, e) = token_fields(&json!({"access_token": "a.b.c", "refresh_token": "r1", "expires_at": 1800000000})).unwrap();
        assert_eq!((t.as_str(), r.as_str(), e), ("a.b.c", "r1", json!(1800000000)));
        let (_, r, e) = token_fields(&json!({"access_token": "a.b.c", "expires_at": "x"})).unwrap();
        assert_eq!((r.as_str(), e), ("", Value::Null));
    }
}
