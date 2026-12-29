// pkgx_glue — the package door (SQL E290). Rust PRIMARY, read only, answer signed Ed25519 AND ML-DSA-65 like every workspace. door,
// carried WebTransport primary, HTTP/3 fallback, and checked by the Rust WASM kernel in the browser before a screen draws it.
// Before E290 is installed the door answers 503 package_not_ready; nothing is ever made up.

use crate::pkgx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if proc != "workspace.package" {
        return fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc");
    }
    let org = input.get("org_id").and_then(|x| x.as_str()).unwrap_or("");
    let me = match crate::mail_identity(token, org).await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, _)) => return fail(s, code, "No company is linked to this account yet."),
    };
    let r = match crate::sb_rpc("package_of_company290", json!({ "p_org": me.org_id, "p_user": me.id })).await {
        Ok(v) => v,
        Err(e) if e.contains("PGRST202") => return fail(StatusCode::SERVICE_UNAVAILABLE, "package_not_ready", "Your package is not ready yet."),
        Err(_) => return fail(StatusCode::BAD_GATEWAY, "package_failed", "Your package could not be read."),
    };
    if !r.get("ok").and_then(|x| x.as_bool()).unwrap_or(false) {
        let (s, code, w) = c::refusal(r.get("why").and_then(|x| x.as_str()).unwrap_or(""));
        return fail(StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_GATEWAY), code, w);
    }
    // fail closed: an answer that would show a closed word, or a feature name of another shape, never reaches a screen
    let bad = ["features", "coming"].iter().any(|k| {
        r.get(*k).and_then(|v| v.as_array()).map(|a| a.iter().any(|f| !c::feat_shape_ok(f.get("feat").and_then(|x| x.as_str()).unwrap_or("")))).unwrap_or(true)
    });
    if bad || !c::no_closed_words(&r.to_string()) {
        eprintln!("[pkgx] an answer of another shape was refused");
        return fail(StatusCode::BAD_GATEWAY, "package_failed", "Your package could not be read.");
    }
    crate::ok(r).into_response()
}
