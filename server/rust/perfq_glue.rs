// perfq_glue: the query lab on the Rust engine (K11.2 K2-13, his 26 Dec 2026 11:17 word). Before, perf.runQuery had no engine door: the screen got a refusal
// and fell to the old server, whose search asked mail_threads for a user_id.
//   perf.runQuery  AUTH FOUNDER ONLY {query} -> {trace, matched_messages}
// The Speed screens are not in any customer package (src/lib/plan-surface.ts), so a customer's sign-in is refused here too, not only hidden on the screen.
// Every number is a measured time of a real search in the caller's own company; nothing is made up. The answer is signed (SIGNED_EXACT_K2).

use crate::perfq_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::time::Instant;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn log(step: &str, e: &str) {
    eprintln!("[perfq] {step}: {}", e.chars().take(200).collect::<String>());
}

fn ms(t: Instant) -> u64 {
    t.elapsed().as_millis().min(3_600_000) as u64
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) {
        return fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc");
    }
    let me = match crate::mail_identity(token, "").await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, e)) => {
            log("identity", &e);
            return fail(s, code, "No company is linked to this account yet.");
        }
    };
    if !crate::is_founder(&me.id, &me.email).await {
        return fail(StatusCode::FORBIDDEN, "not_available", "This is not part of your workspace.");
    }
    perf_run_query(&me.id, &me.org_id, input).await
}

pub async fn perf_run_query(uid: &str, org: &str, input: &Value) -> Resp {
    let whole = Instant::now();
    let t = Instant::now();
    let Some(query) = c::clean_query(input.get("query").and_then(|x| x.as_str()).unwrap_or("")) else {
        return fail(StatusCode::BAD_REQUEST, "query_required", "Please type something to search for.");
    };
    let Some(path) = c::search_path(org, &c::terms(&query)) else {
        return fail(StatusCode::BAD_REQUEST, "query_required", "Please type a word or a number to search for.");
    };
    let mut stages: Vec<(&'static str, u64)> = vec![("parse", ms(t))];

    let t = Instant::now();
    let threads = match crate::sb_select(&path).await {
        Ok(Value::Array(a)) => a,
        Ok(_) => vec![],
        Err(e) => {
            log("search", &e);
            return fail(StatusCode::BAD_GATEWAY, "search_failed", "The search could not be run right now. Please try again.");
        }
    };
    stages.push(("index scan", ms(t)));

    let t = Instant::now();
    let ids: Vec<&str> = threads.iter().filter_map(|r| r.get("id")?.as_str()).filter(|i| c::uuid_ok(i)).take(c::MAX_BODIES_FROM).collect();
    let bodies = if ids.is_empty() {
        0
    } else {
        match crate::sb_count(&format!("mail_messages?select=id&thread_id=in.({})", ids.join(","))).await {
            Ok(n) => n,
            Err(e) => {
                log("fetch", &e);
                return fail(StatusCode::BAD_GATEWAY, "search_failed", "The search could not be finished right now. Please try again.");
            }
        }
    };
    stages.push(("fetch", ms(t)));
    let total = ms(whole);

    let stages_json: Vec<Value> = stages.iter().map(|(n, m)| json!({ "stage": n, "ms": m })).collect();
    // The trace row first; the screen shows only a trace that is really kept.
    let saved = match crate::sb_insert(
        "perf_search_traces",
        json!({ "user_id": uid, "query": query, "total_ms": total, "rows_returned": threads.len(), "cached": false, "stages": stages_json }),
    )
    .await
    {
        Ok(v) => v.as_array().and_then(|a| a.first().cloned()).unwrap_or(v),
        Err(e) => {
            log("trace", &e);
            return fail(StatusCode::BAD_GATEWAY, "trace_failed", "The result could not be kept. Please try again.");
        }
    };
    if let Err(e) = crate::sb_insert("perf_samples", json!({ "user_id": uid, "action": "search.global", "surface": "query-lab", "duration_ms": total, "cold": false })).await {
        log("sample", &e);
    }
    crate::ok(json!({
        "trace": { "id": saved.get("id"), "query": saved.get("query"), "at": saved.get("at"), "total_ms": total, "rows": threads.len(), "cached": false,
                   "stages": stages_json, "slowest_stage": c::slowest(&stages) },
        "matched_messages": bodies
    }))
    .into_response()
}
