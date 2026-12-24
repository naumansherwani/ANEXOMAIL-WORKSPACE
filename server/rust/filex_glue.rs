// filex_glue — P7.1 (P7 wave D): the ten file engine doors, Rust PRIMARY, owned BEFORE the old arms in main.rs.
// His word (25 Dec 2026 00:27 PKT): "P7.1 SHURU KERO CODES ... ONE GO MAIN P7.1 KO GREEN KERO. LOOPHOLE AUTO FIX KERO."
// Spec: lovable-gold/awam/server/routes/files.ts (frozen). Same SQL doors as before (phase13_15, phase16_18, phase31c), so the answers keep
// their shape; what changes is what may reach the database and what a refusal says:
//   * every id must be a canonical UUID before SQL is asked (an empty id used to give HTTP 500 with the raw PostgreSQL text);
//   * a name, a media type, a size, a hash and a chunk size are checked or bounded here (chunk_size had no upper bound);
//   * file.evidence from a browser may only write the two steps a person makes ("selected", "uploading"); before, a client could walk
//     its own file through "scanning", "verified" and "available", a safety chain no scanner ever wrote;
//   * a database fault never reaches the screen: one plain sentence and a code; the log keeps the code only;
//   * the plan gate is chat_access (E226, every package with ANEXOChat files) and its refusal names no plan.
// The answers travel the signed road (the /rpc/file. area is a signed area in ansign_core.rs; the browser kernel checks both signatures).
// The byte roads POST /file/chunk and GET /file/download stay in main.rs (they already verify every chunk by SHA-256 against the database).

use crate::filex_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str) -> Resp {
    crate::err(s, code, c::words(code)).into_response()
}

fn s<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn n(v: &Value, k: &str) -> Option<i64> {
    v.get(k).and_then(|x| x.as_i64().or_else(|| x.as_f64().filter(|f| f.is_finite() && f.fract() == 0.0).map(|f| f as i64)))
}

struct Me {
    id: String,
    workspace: String,
}

/// Who is asking: the signed-in person, allowed by chat_access (E226), with the chat workspace the old arms used.
async fn me(token: &str) -> Result<Me, Resp> {
    let (id, email) = crate::auth_user(token).await.ok_or_else(|| fail(StatusCode::UNAUTHORIZED, "unauthorized"))?;
    match crate::sb_rpc("chat_access", json!({ "_user_id": id })).await {
        Ok(Value::Bool(true)) => {}
        Ok(_) => return Err(fail(StatusCode::FORBIDDEN, "not_in_plan")),
        Err(e) => return Err(db_fail("chat_access", &e)),
    }
    let domain = email.split('@').nth(1).filter(|d| !d.is_empty()).unwrap_or("Workspace").to_string();
    let ws = crate::sb_rpc("chat_ensure_workspace", json!({ "_user": id, "_name": domain }))
        .await
        .map_err(|e| db_fail("chat_ensure_workspace", &e))?;
    let workspace = ws.as_str().unwrap_or_default().to_string();
    if !c::uuid_ok(&workspace) {
        return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready"));
    }
    Ok(Me { id, workspace })
}

/// A database fault: the code goes to the log, one plain sentence goes to the screen (never the PostgreSQL text).
fn db_fail(door: &str, e: &str) -> Resp {
    let code = e.split("\"code\":\"").nth(1).and_then(|r| r.split('"').next()).unwrap_or("?");
    eprintln!("filex: door {door} failed: code {code}");
    if code == "PGRST202" || code == "42883" {
        fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready")
    } else {
        fail(StatusCode::BAD_GATEWAY, "unreachable")
    }
}

async fn door(name: &str, body: Value) -> Resp {
    match crate::sb_rpc(name, body).await {
        Ok(v) => crate::ok(v).into_response(),
        Err(e) => db_fail(name, &e),
    }
}

/// The steps a person (the browser) may write into the evidence chain. Everything after "uploading" is written only by the engine.
pub const CLIENT_EVIDENCE: [&str; 2] = ["selected", "uploading"];

/// Validate the input of one door before any database call. Ok = the SQL body (without the caller's ids), Err = a refusal code.
pub fn checked(proc: &str, input: &Value) -> Result<Value, &'static str> {
    let id = |k: &str, code: &'static str| -> Result<String, &'static str> {
        let v = s(input, k);
        if c::uuid_ok(v) { Ok(v.to_string()) } else { Err(code) }
    };
    match proc {
        "file.state" | "file.safety.state" => Ok(json!({})),
        "file.begin" => {
            let name = s(input, "name");
            if !c::name_ok(name) {
                return Err("name_bad");
            }
            let bytes = c::bytes_ok(n(input, "bytes")).ok_or("bytes_bad")?;
            let sha = match input.get("file_sha256") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(h)) if c::sha256_ok(h) => json!(h),
                _ => return Err("sha256_bad"),
            };
            let conv = match input.get("conversation_id") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(v)) if c::uuid_ok(v) => json!(v),
                _ => return Err("conversation_id_bad"),
            };
            Ok(json!({
                "_conv": conv,
                "_name": name.trim(),
                "_content_type": c::content_type(s(input, "content_type")),
                "_bytes": bytes,
                "_file_sha256": sha,
                "_chunk_size": c::chunk_size(n(input, "chunk_size")),
                "_device": c::word(s(input, "device"), "browser"),
            }))
        }
        "file.transfer.state" => Ok(json!({ "_transfer": id("transfer_id", "transfer_id_required")? })),
        "file.transfer.mark" => {
            let t = id("transfer_id", "transfer_id_required")?;
            let st = s(input, "state");
            if !c::mark_state_ok(st) {
                return Err("state_bad");
            }
            Ok(json!({
                "_transfer": t,
                "_state": st,
                "_transport": c::word(s(input, "transport"), "webtransport"),
                "_error": c::error_text(input.get("error").and_then(|x| x.as_str())),
            }))
        }
        "file.commit" => {
            let t = id("transfer_id", "transfer_id_required")?;
            let sha = match input.get("file_sha256") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(h)) if c::sha256_ok(h) => json!(h),
                _ => return Err("sha256_bad"),
            };
            Ok(json!({ "_transfer": t, "_file_sha256": sha }))
        }
        "file.versions" => Ok(json!({ "_file": id("file_id", "file_id_required")? })),
        "file.truth" => Ok(json!({ "_version": id("version_id", "version_id_required")? })),
        "file.evidence" => {
            let t = id("transfer_id", "transfer_id_required")?;
            let st = s(input, "state");
            if !CLIENT_EVIDENCE.contains(&st) {
                return Err("state_bad");
            }
            let detail = match input.get("detail") {
                None | Some(Value::Null) => json!({}),
                Some(d @ Value::Object(_)) if d.to_string().len() <= 4096 => d.clone(),
                Some(Value::Object(_)) => return Err("detail_too_large"),
                _ => json!({}),
            };
            Ok(json!({ "_transfer": t, "_state": st, "_actor": "browser", "_detail": detail }))
        }
        "file.download.ack" => {
            let v = id("version_id", "version_id_required")?;
            let bytes = c::bytes_ok(n(input, "bytes")).ok_or("bytes_bad")?;
            Ok(json!({ "_version": v, "_bytes": bytes, "_device": c::word(s(input, "device"), "browser") }))
        }
        _ => Err("unreachable"),
    }
}

fn sql_door(proc: &str) -> &'static str {
    match proc {
        "file.state" => "file_engine_state",
        "file.begin" => "file_transfer_begin",
        "file.transfer.state" => "file_transfer_state",
        "file.transfer.mark" => "file_transfer_mark",
        "file.commit" => "file_commit",
        "file.versions" => "file_versions",
        "file.truth" => "file_truth",
        "file.evidence" => "file_evidence_for_transfer",
        "file.safety.state" => "file_safety_state",
        _ => "file_download_ack",
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) {
        return fail(StatusCode::NOT_FOUND, "unreachable");
    }
    // Sign-in first (a stranger learns nothing about the shape rules), then the input, then the database.
    let me = match me(token).await {
        Ok(m) => m,
        Err(r) => return r,
    };
    let mut body = match checked(proc, input) {
        Ok(b) => b,
        Err(code) => return fail(StatusCode::BAD_REQUEST, code),
    };
    if let Some(o) = body.as_object_mut() {
        o.insert("_user".into(), json!(me.id));
        if matches!(proc, "file.state" | "file.begin") {
            o.insert("_workspace".into(), json!(me.workspace));
        }
    }
    door(sql_door(proc), body).await
}

#[cfg(test)]
mod tests {
    use super::*;
    const U: &str = "11111111-2222-4333-8444-555555555555";

    #[test]
    fn every_door_refuses_a_bad_id_before_sql() {
        for (p, k) in [
            ("file.transfer.state", "transfer_id"),
            ("file.transfer.mark", "transfer_id"),
            ("file.commit", "transfer_id"),
            ("file.versions", "file_id"),
            ("file.truth", "version_id"),
            ("file.evidence", "transfer_id"),
            ("file.download.ack", "version_id"),
        ] {
            assert!(checked(p, &json!({})).is_err(), "{p}: empty id");
            assert!(checked(p, &json!({ k: "' or 1=1 --" })).is_err(), "{p}: injection text");
        }
        assert_eq!(checked("file.versions", &json!({"file_id": U})).unwrap()["_file"], U);
    }

    #[test]
    fn evidence_from_a_browser_is_only_the_human_steps() {
        for st in ["scanning", "verified", "available", "downloaded", "blocked", "uploaded"] {
            assert_eq!(checked("file.evidence", &json!({"transfer_id": U, "state": st})), Err("state_bad"), "{st} is engine-only");
        }
        let ok = checked("file.evidence", &json!({"transfer_id": U, "state": "selected"})).unwrap();
        assert_eq!(ok["_actor"], "browser");
        let big = json!({"transfer_id": U, "state": "selected", "detail": {"x": "y".repeat(5000)}});
        assert_eq!(checked("file.evidence", &big), Err("detail_too_large"));
    }

    #[test]
    fn begin_is_bounded() {
        let good = json!({"name": "a.pdf", "bytes": 10, "chunk_size": 99_999_999_999i64, "content_type": "application/pdf"});
        let b = checked("file.begin", &good).unwrap();
        assert_eq!(b["_chunk_size"], c::CHUNK_MAX);
        assert_eq!(b["_device"], "browser");
        assert!(b.get("_user").is_none() && b.get("_workspace").is_none(), "ids come from the token, never from the input");
        assert_eq!(checked("file.begin", &json!({"name": "../x", "bytes": 1})), Err("name_bad"));
        assert_eq!(checked("file.begin", &json!({"name": "x", "bytes": -5})), Err("bytes_bad"));
        assert_eq!(checked("file.begin", &json!({"name": "x", "bytes": 1, "file_sha256": "zz"})), Err("sha256_bad"));
        assert_eq!(checked("file.begin", &json!({"name": "x", "bytes": 1, "conversation_id": "abc"})), Err("conversation_id_bad"));
        let input_user = json!({"name": "x", "bytes": 1, "_user": U});
        assert!(checked("file.begin", &input_user).unwrap().get("_user").is_none(), "a _user in the input is never passed on");
    }

    #[test]
    fn mark_and_doors() {
        assert_eq!(checked("file.transfer.mark", &json!({"transfer_id": U, "state": "ready"})), Err("state_bad"));
        let m = checked("file.transfer.mark", &json!({"transfer_id": U, "state": "failed", "error": "net\ndown"})).unwrap();
        assert_eq!(m["_error"], "netdown");
        assert_eq!(m["_transport"], "webtransport");
        for p in c::PROCS {
            assert!(sql_door(p).starts_with("file_"), "{p}");
        }
        assert_eq!(sql_door("file.state"), "file_engine_state");
        assert_eq!(sql_door("file.download.ack"), "file_download_ack");
    }
}
