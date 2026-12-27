// meterx_glue — the monthly transfer meter door (SQL E245 transfer_state245), Rust PRIMARY, read only. Every package (the pool size comes from his table, E201).
//   dashboard.transfer   AUTH {}  -> the caller's company, this month (see meterx_core). At 100 percent the answer says slowed and names the slower large downloads (K11.6 S5). Before E245 is installed the door answers 503 meter_not_ready (never a made-up number).

use crate::meterx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn i(v: &Value, k: &str) -> i64 {
    v.get(k).and_then(|x| x.as_i64()).unwrap_or(0)
}

pub async fn dispatch(proc: &str, token: &str, _input: &Value) -> Resp {
    let (uid, _email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    match proc {
        "dashboard.transfer" => {
            let r = match crate::sb_rpc("transfer_state245", json!({ "_user": uid })).await {
                Ok(v) => v,
                Err(e) => {
                    let missing = e.contains("PGRST202") || e.contains("transfer_state245");
                    return if missing {
                        fail(StatusCode::SERVICE_UNAVAILABLE, "meter_not_ready", "The monthly transfer meter is not ready yet.")
                    } else {
                        fail(StatusCode::BAD_GATEWAY, "meter_failed", "The monthly transfer could not be read.")
                    };
                }
            };
            if r.get("ok").and_then(|x| x.as_bool()) != Some(true) {
                let code = r.get("error").and_then(|x| x.as_str()).unwrap_or("meter_failed");
                return fail(StatusCode::NOT_FOUND, code, "No company is linked to this account yet.");
            }
            let level = c::level_ok(r.get("level").and_then(|x| x.as_str()).unwrap_or(""));
            let used = i(&r, "used_bytes");
            let pool = i(&r, "pool_bytes");
            let body = json!({
                "month": r.get("month").cloned().unwrap_or(Value::Null),
                "resets_on": r.get("resets_on").cloned().unwrap_or(Value::Null),
                "used_bytes": used,
                "mail_out_bytes": i(&r, "mail_out_bytes"),
                "download_bytes": i(&r, "download_bytes"),
                "pool_bytes": pool,
                "pool_gb": i(&r, "pool_gb"),
                "percent": r.get("percent").cloned().unwrap_or(Value::Null),
                "level": level,
                "plan": r.get("plan").cloned().unwrap_or(Value::Null),
                // K11.6 S5: at 100 percent large downloads (25 MB and more) go through the company shaper (pace_core); never refused, never billed
                "slowed": level == "100",
                "billed": false,
                "words": if level == "100" {
                    format!("{} {}", c::words(level, used, pool), crate::pace_core::slow_words(r.get("resets_on").and_then(|x| x.as_str()).unwrap_or("")))
                } else {
                    c::words(level, used, pool)
                },
            });
            crate::ok(body).into_response()
        }
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}
