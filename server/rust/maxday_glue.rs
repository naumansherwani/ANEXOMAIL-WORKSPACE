// maxday_glue — the door of the Business Max dashboard top (SQL E267), Rust PRIMARY, read only.
//   dashboard.max.day   AUTH {tz, org_id?}  -> the company name and domain, and the person's own day: meetings, mail waiting for an answer, work due.
// Repeating meetings come from the database as rules and are expanded here with cal_core, the same code that draws the calendar, so the line and the calendar always agree.
// Before E267 is installed the door answers 503 day_not_ready; nothing is ever made up.

use crate::cal_core::{self as cal, recur};
use crate::maxday_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn sv<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn flag(v: &Value, k: &str) -> bool {
    v.get(k).and_then(|x| x.as_bool()).unwrap_or(false)
}

/// One repeating meeting -> its marks of the day; None = its rule could not be read (counted, never guessed).
fn expand(ev: &Value, from: i64, to: i64) -> Option<Vec<c::Mark>> {
    let s = cal::parse_ts(sv(ev, "starts_at"))?;
    let e = cal::parse_ts(sv(ev, "ends_at"))?;
    let dur = (e - s).max(60);
    let rule = recur::parse(sv(ev, "rrule")).ok()?;
    let off = (ev.get("tz_offset_min").and_then(|x| x.as_i64()).unwrap_or(0).clamp(-840, 840) * 60) as i32;
    let tz = recur::load_tz(sv(ev, "tz"), off);
    let ex: Vec<i64> = ev.get("exdates").and_then(|v| v.as_array()).map(|a| a.iter().filter_map(|x| x.as_str().and_then(cal::parse_ts)).collect()).unwrap_or_default();
    let starts = recur::expand(&rule, s, dur, &tz, &ex, from, to);
    Some(c::marks_of(sv(ev, "id"), sv(ev, "title"), flag(ev, "all_day"), &starts, dur, from, to))
}

/// The meetings block of E267 with its rules expanded: {total, items, unreadable}.
pub fn meetings(block: &Value, from: i64, to: i64, cap: usize) -> Value {
    let list = |k: &str| block.get(k).and_then(|v| v.as_array()).cloned().unwrap_or_default();
    let mut total = block.get("total").and_then(|x| x.as_i64()).unwrap_or(0);
    let mut unreadable = 0;
    let mut marks: Vec<c::Mark> = list("items")
        .iter()
        .filter_map(|m| Some(c::Mark { id: sv(m, "id").into(), title: sv(m, "title").into(), from: cal::parse_ts(sv(m, "from"))?, to: cal::parse_ts(sv(m, "to"))?, all_day: flag(m, "all_day"), repeats: false }))
        .collect();
    for s in list("series") {
        match expand(&s, from, to) {
            Some(m) => {
                total += m.len() as i64;
                marks.extend(m);
            }
            None => unreadable += 1,
        }
    }
    let items: Vec<Value> = c::order_and_cap(marks, cap)
        .into_iter()
        .map(|m| json!({ "id": m.id, "title": m.title, "from": cal::fmt_rfc3339(m.from), "to": cal::fmt_rfc3339(m.to), "all_day": m.all_day, "repeats": m.repeats }))
        .collect();
    json!({ "total": total, "items": items, "unreadable": unreadable })
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if proc != "dashboard.max.day" {
        return fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc");
    }
    let me = match crate::mail_identity(token, sv(input, "org_id")).await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, _)) => return fail(s, code, "No company is linked to this account yet."),
    };
    let tz = sv(input, "tz");
    if !c::tz_shape_ok(tz) {
        let (s, code, w) = c::refusal("bad_time_zone");
        return fail(StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_REQUEST), code, w);
    }
    let mut r = match crate::sb_rpc("maxday_state267", json!({ "p_org": me.org_id, "p_user": me.id, "p_tz": tz })).await {
        Ok(v) => v,
        Err(e) if e.contains("PGRST202") => return fail(StatusCode::SERVICE_UNAVAILABLE, "day_not_ready", "Your day is not ready yet."),
        Err(_) => return fail(StatusCode::BAD_GATEWAY, "day_failed", "Your day could not be read."),
    };
    if !flag(&r, "ok") {
        let (s, code, w) = c::refusal(sv(&r, "reason"));
        return fail(StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_GATEWAY), code, w);
    }
    let (from, to) = match (cal::parse_ts(sv(&r["day"], "from")), cal::parse_ts(sv(&r["day"], "to"))) {
        (Some(a), Some(b)) if b > a => (a, b),
        _ => return fail(StatusCode::BAD_GATEWAY, "day_failed", "Your day could not be read."),
    };
    let cap = r["day"].get("mark_cap").and_then(|x| x.as_u64()).unwrap_or(60) as usize;
    r["meetings"] = meetings(&r["meetings"], from, to, cap);
    crate::ok(r).into_response()
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn repeats_are_expanded_and_counted_once() {
        let from = cal::parse_ts("2026-12-23T19:00:00Z").unwrap(); // 24 Dec in Karachi
        let to = from + 86_400;
        let b = json!({ "total": 1, "items": [{ "id": "a", "title": "One", "from": "2026-12-24T08:00:00+00:00", "to": "2026-12-24T09:00:00+00:00", "all_day": false }],
          "series": [
            { "id": "d", "title": "Daily", "starts_at": "2026-12-01T04:00:00+00:00", "ends_at": "2026-12-01T04:30:00+00:00", "rrule": "FREQ=DAILY", "exdates": [], "tz": "Asia/Karachi", "tz_offset_min": 300 },
            { "id": "x", "title": "Left out today", "starts_at": "2026-12-01T05:00:00+00:00", "ends_at": "2026-12-01T05:30:00+00:00", "rrule": "FREQ=DAILY", "exdates": ["2026-12-24T05:00:00+00:00"], "tz": "Asia/Karachi" },
            { "id": "e", "title": "Ended", "starts_at": "2026-12-01T04:00:00+00:00", "ends_at": "2026-12-01T04:30:00+00:00", "rrule": "FREQ=DAILY;COUNT=2", "exdates": [], "tz": "Asia/Karachi" },
            { "id": "z", "title": "Broken", "starts_at": "2026-12-01T04:00:00+00:00", "ends_at": "2026-12-01T04:30:00+00:00", "rrule": "NOT A RULE", "exdates": [] }] });
        let m = meetings(&b, from, to, 60);
        assert_eq!(m["total"], 2);
        assert_eq!(m["unreadable"], 1);
        let ids: Vec<&str> = m["items"].as_array().unwrap().iter().map(|x| x["id"].as_str().unwrap()).collect();
        assert_eq!(ids, vec!["d", "a"]);
        assert_eq!(m["items"][0]["repeats"], true);
        assert_eq!(cal::parse_ts(m["items"][0]["from"].as_str().unwrap()), cal::parse_ts("2026-12-24T04:00:00Z"));
        assert_eq!(meetings(&b, from, to, 1)["total"], 2);
    }
    #[test]
    fn an_empty_day_stays_empty() {
        let m = meetings(&json!({ "total": 0, "items": [], "series": [] }), 0, 86_400, 60);
        assert_eq!(m, json!({ "total": 0, "items": [], "unreadable": 0 }));
        assert_eq!(meetings(&Value::Null, 0, 86_400, 60)["total"], 0);
    }
}
