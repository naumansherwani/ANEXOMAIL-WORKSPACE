// ============================================================================
// calrec_glue.rs — the meeting record (C4) and the company meeting cost report (C5). Rust PRIMARY. SQL: docs/cursor-work/sql/E249_meeting_record_and_cost.sql
// ONLY Business Premium and Business Max (his 17 Dec 2026 01:33 and 02:34 words; strict tier isolation, his 00:38 word). The plan is checked HERE and again in SQL.
//
//   calendar.record.list        {event_id}        -> {lines:[{seq,kind,fields,at,text,prev256,h256,prev512,h512}], head:{tree_size,root,last512,text,sig,nonce,path}, gaps}
//   calendar.record.receipt     {seq}             -> {seq, leaf, index, tree_size, root, path:[...], head:{...}}   (the RFC 9162 inclusion proof of one line)
//   calendar.record.consistency {first}           -> {first_size, second_size, first_root, second_root, path, head}  (what this device saw is a prefix of today)
//   calendar.record.verify      {}                -> {ok, lines, gaps}                                (owner or admin: the whole company chain walked)
//   calendar.cost.report        {from, to}        -> {totals, departments, truncated}                (owner or admin: whole company, repeats expanded)
//
// RULE 52: every answer travels the signed calendar. area (Ed25519 AND ML-DSA-65 over the answer, the HMAC with the session key, the SHA-256 + SHA-512 seal),
// checked by the Rust WASM kernel before the screen shows anything. On top of that the HEAD of the company's record (size, RFC 9162 root, last SHA-512) is
// signed as a STATEMENT with Ed25519 AND ML-DSA-65 (ansign_glue::sign_statement) and stored once per size (E249 calendar_record_head_store249: the database
// recomputes size, root and SHA-512 before it keeps it). The browser checks the line's SHA-256 and SHA-512, the inclusion proof up to the root, and both
// signatures of the head with the kernel (answer@1, method STATEMENT): the four ticks. One failed check = no tick at all.
// ============================================================================

use crate::cal_core::{self as cal, recur};
use crate::calrec_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail_code(code: &str) -> Resp {
    let (s, m) = c::error_text(code);
    (StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_REQUEST), axum::Json(json!({ "error": { "code": code, "message": m } }))).into_response()
}

fn sv<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn missing_sql(e: &str) -> bool {
    e.contains("PGRST202") || e.contains("Could not find the function") || e.contains("42883") || (e.contains("calendar_record") && e.contains("does not exist"))
}

/// SQL answer: {"ok":false,"error":"..."} becomes the plain refusal; a missing E249 = record_not_ready; anything else = a plain failure (never the raw text).
async fn door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) => match v.get("error").and_then(|x| x.as_str()) {
            Some(code) => Err(fail_code(code)),
            None => Ok(v),
        },
        Err(e) if missing_sql(&e) => Err(fail_code("record_not_ready")),
        Err(e) => {
            eprintln!("calrec: {} failed: {}", func, e.chars().take(200).collect::<String>());
            Err(fail_code("server_error"))
        }
    }
}

/// The signed head of the company's record: what SQL says must be signed now; signed by the engine (Ed25519 AND ML-DSA-65) and stored ONCE per size.
/// Null when the record is still empty. A head the engine can not sign (signing off) comes back without a signature, and the browser then shows no tick.
async fn signed_head(org: &str) -> Value {
    let now = match crate::sb_rpc("calendar_record_head_now249", json!({ "p_org": org })).await {
        Ok(v) => v,
        Err(_) => return Value::Null,
    };
    let size = now.get("tree_size").and_then(|x| x.as_i64()).unwrap_or(0);
    if size <= 0 {
        return Value::Null;
    }
    let root = sv(&now, "root").to_string();
    let last512 = sv(&now, "last512").to_string();
    let text = c::head_text(org, size, &root, &last512);
    // the text must be exactly the database's own text (the browser checks the root and size inside it)
    if sv(&now, "text") != text || !c::is_hex(&root, 64) || !c::is_hex(&last512, 128) {
        eprintln!("calrec: head text of the database differs from the engine's; no head is signed");
        return Value::Null;
    }
    let Some(nonce) = c::head_nonce(&root) else { return Value::Null };
    let mut sig = sv(&now, "sig").to_string();
    if !c::sig_shape_ok(&sig) {
        sig = match crate::ansign_glue::sign_statement(c::HEAD_PATH, &nonce, text.as_bytes()) {
            Some(s) if c::sig_shape_ok(&s) => s,
            _ => String::new(),
        };
        if !sig.is_empty() {
            let stored = crate::sb_rpc("calendar_record_head_store249", json!({ "p_org": org, "p_size": size, "p_root": root, "p_last512": last512, "p_sig": sig })).await;
            if let Ok(v) = &stored {
                if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
                    eprintln!("calrec: head not stored: {}", sv(v, "error"));
                }
            }
        }
    }
    json!({ "tree_size": size, "root": root, "last512": last512, "text": text, "sig": if sig.is_empty() { Value::Null } else { json!(sig) }, "nonce": nonce, "path": c::HEAD_PATH })
}

/// minutes of one occurrence and how many times it happens inside [from, to)
fn occurrences_in(ev: &Value, from: i64, to: i64) -> Option<(i64, i64, bool)> {
    let s = cal::parse_ts(sv(ev, "starts_at"))?;
    let e = cal::parse_ts(sv(ev, "ends_at"))?;
    if e <= s {
        return None;
    }
    let minutes = (e - s) / 60;
    let rule = sv(ev, "rrule");
    if rule.is_empty() {
        return Some((minutes, if s < to && e > from { 1 } else { 0 }, false));
    }
    let r = recur::parse(rule).ok()?;
    let off = (ev.get("tz_offset_min").and_then(|x| x.as_i64()).unwrap_or(0).clamp(-840, 840) * 60) as i32;
    let tz = recur::load_tz(sv(ev, "tz"), off);
    let ex: Vec<i64> = ev.get("exdates").and_then(|v| v.as_array()).map(|a| a.iter().filter_map(|x| x.as_str().and_then(cal::parse_ts)).collect()).unwrap_or_default();
    let n = recur::expand(&r, s, (e - s).max(60), &tz, &ex, from, to).len() as i64;
    Some((minutes, n, true))
}

fn rate(v: &Value) -> Option<f64> {
    v.as_f64().or_else(|| v.as_str().and_then(|t| t.trim().parse::<f64>().ok()))
}

fn meeting_of(ev: &Value, from: i64, to: i64) -> Option<c::Meeting> {
    let (minutes, occurrences, recurring) = occurrences_in(ev, from, to)?;
    let people = ev
        .get("people")
        .and_then(|v| v.as_array())
        .map(|a| {
            a.iter()
                .map(|p| c::Person {
                    rate: p.get("rate").and_then(rate),
                    source: sv(p, "source").to_string(),
                    dept: p.get("dept").and_then(|d| d.as_str()).map(|d| d.to_string()),
                    owner: p.get("owner").and_then(|b| b.as_bool()).unwrap_or(false),
                })
                .collect()
        })
        .unwrap_or_default();
    Some(c::Meeting {
        minutes,
        occurrences,
        recurring,
        people,
        guest_rate: ev.get("guest_rate").and_then(rate),
        owner_rate: ev.get("owner_rate").and_then(rate),
        owner_dept: ev.get("owner_dept").and_then(|d| d.as_str()).map(|d| d.to_string()),
    })
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, email) = match crate::auth_user(token).await {
        Some(x) => x,
        None => return crate::err(StatusCode::UNAUTHORIZED, "unauthorized", "").into_response(),
    };
    // Plan gate ON THE SERVER: only Business Premium and Business Max. resolve_plan missing or silent = basic (never opens more than the plan gives).
    let plan = crate::sb_rpc("resolve_plan", json!({ "_user_id": uid, "_email": email }))
        .await
        .ok()
        .and_then(|v| v.as_str().map(|s| s.to_string()))
        .unwrap_or_else(|| "basic".to_string());
    if !c::plan_allows_record(&plan) {
        return fail_code("not_in_plan");
    }
    let hint = input.get("org_id").and_then(|v| v.as_str()).filter(|s| c::valid_uuid(s));
    let ctx = match crate::sb_rpc("mail_attach_ctx", json!({ "_user": uid, "_org": hint })).await {
        Ok(v) => v,
        Err(_) => return fail_code("no_workspace"),
    };
    let org = sv(&ctx, "org_id").to_string();
    if ctx.get("ok").and_then(|x| x.as_bool()) != Some(true) || !c::valid_uuid(&org) {
        return fail_code("no_workspace");
    }
    match proc {
        "calendar.record.list" => {
            let ev = sv(input, "event_id");
            // a repeating meeting's occurrence id is "<master>~<start>": its record is the record of the series
            let ev = ev.split('~').next().unwrap_or("");
            if !c::valid_uuid(ev) {
                return fail_code("bad_input");
            }
            let v = match door("calendar_record_list249", json!({ "p_org": org, "p_viewer": uid, "p_event": ev, "p_limit": 200 })).await {
                Ok(v) => v,
                Err(r) => return r,
            };
            let head = signed_head(&org).await;
            crate::ok(json!({ "event": ev, "lines": v.get("lines").cloned().unwrap_or(json!([])), "gaps": v.get("gaps").cloned().unwrap_or(json!(0)), "head": head })).into_response()
        }
        "calendar.record.receipt" => {
            let seq = input.get("seq").and_then(|x| x.as_i64()).unwrap_or(0);
            if seq < 1 {
                return fail_code("bad_input");
            }
            let head = signed_head(&org).await;
            let v = match door("calendar_record_proof249", json!({ "p_org": org, "p_viewer": uid, "p_seq": seq })).await {
                Ok(v) => v,
                Err(r) => return r,
            };
            // the proof is against the tree of the CURRENT head: both come from the same moment; a line written in between makes the sizes differ and
            // the browser then shows no tick (it never guesses)
            crate::ok(json!({ "seq": seq, "leaf": v.get("leaf"), "index": v.get("index"), "tree_size": v.get("tree_size"), "root": v.get("root"), "path": v.get("path"),
                              "proof_ok": v.get("ok"), "head": head })).into_response()
        }
        "calendar.record.consistency" => {
            let first = input.get("first").and_then(|x| x.as_i64()).unwrap_or(0);
            if first < 1 {
                return fail_code("bad_input");
            }
            let head = signed_head(&org).await;
            match door("calendar_record_consistency249", json!({ "p_org": org, "p_viewer": uid, "p_first": first, "p_second": Value::Null })).await {
                Ok(mut v) => {
                    v["head"] = head;
                    crate::ok(v).into_response()
                }
                Err(r) => r,
            }
        }
        "calendar.record.verify" => match door("calendar_record_verify249", json!({ "p_org": org, "p_viewer": uid })).await {
            Ok(v) => crate::ok(json!({ "ok": v.get("ok"), "lines": v.get("lines"), "gaps": v.get("gaps"), "error": v.get("error") })).into_response(),
            Err(r) => r,
        },
        "calendar.cost.report" => {
            let (Some(from), Some(to)) = (cal::parse_ts(sv(input, "from")), cal::parse_ts(sv(input, "to"))) else {
                return fail_code("bad_range");
            };
            if let Err(code) = c::range_ok(from, to) {
                return fail_code(code);
            }
            let v = match door("calendar_cost_rows249", json!({ "p_org": org, "p_viewer": uid, "p_from": cal::fmt_rfc3339(from), "p_to": cal::fmt_rfc3339(to) })).await {
                Ok(v) => v,
                Err(r) => return r,
            };
            let meetings: Vec<c::Meeting> = v.get("events").and_then(|e| e.as_array()).map(|a| a.iter().filter_map(|ev| meeting_of(ev, from, to)).collect()).unwrap_or_default();
            let r = c::report(&meetings);
            let depts: Vec<Value> = r.departments.iter().map(|d| json!({ "name": d.name, "hours": d.hours, "cost": d.cost, "unpriced_hours": d.unpriced_hours })).collect();
            crate::ok(json!({
                "from": cal::fmt_rfc3339(from), "to": cal::fmt_rfc3339(to), "currency": "GBP",
                "meetings": r.meetings, "hours": r.hours, "cost": r.cost, "unpriced_hours": r.unpriced_hours,
                "recurring_series": r.recurring_series, "recurring_meetings": r.recurring_meetings, "recurring_hours": r.recurring_hours, "recurring_cost": r.recurring_cost,
                "departments": depts, "truncated": v.get("truncated").cloned().unwrap_or(json!(false)),
            }))
            .into_response()
        }
        _ => fail_code("bad_input"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_single_meeting_counts_once_inside_the_range_and_not_outside() {
        let ev = json!({ "starts_at": "2026-12-10T12:00:00Z", "ends_at": "2026-12-10T13:30:00Z" });
        let from = cal::parse_ts("2026-12-01T00:00:00Z").unwrap();
        let to = cal::parse_ts("2027-01-01T00:00:00Z").unwrap();
        assert_eq!(occurrences_in(&ev, from, to), Some((90, 1, false)));
        let later = cal::parse_ts("2027-02-01T00:00:00Z").unwrap();
        assert_eq!(occurrences_in(&ev, to, later), Some((90, 0, false)));
        assert_eq!(occurrences_in(&json!({ "starts_at": "x", "ends_at": "y" }), from, to), None);
        assert_eq!(occurrences_in(&json!({ "starts_at": "2026-12-10T13:00:00Z", "ends_at": "2026-12-10T12:00:00Z" }), from, to), None);
    }

    #[test]
    fn a_weekly_meeting_is_counted_every_week_of_the_range_minus_its_exceptions() {
        let from = cal::parse_ts("2026-12-01T00:00:00Z").unwrap();
        let to = cal::parse_ts("2027-01-01T00:00:00Z").unwrap();
        let ev = json!({ "starts_at": "2026-12-01T09:00:00Z", "ends_at": "2026-12-01T09:30:00Z", "rrule": "FREQ=WEEKLY", "exdates": [] });
        assert_eq!(occurrences_in(&ev, from, to), Some((30, 5, true)), "1, 8, 15, 22, 29 December");
        let ex = json!({ "starts_at": "2026-12-01T09:00:00Z", "ends_at": "2026-12-01T09:30:00Z", "rrule": "FREQ=WEEKLY", "exdates": ["2026-12-15T09:00:00Z"] });
        assert_eq!(occurrences_in(&ex, from, to), Some((30, 4, true)));
        let bad = json!({ "starts_at": "2026-12-01T09:00:00Z", "ends_at": "2026-12-01T09:30:00Z", "rrule": "NOT A RULE" });
        assert_eq!(occurrences_in(&bad, from, to), None, "an unreadable rule is never given made-up occurrences");
    }

    /// C4 cross vector (17 Dec 2026): a REAL head and a REAL line of E249 (scratch database, made-up company), the head signed by the engine code with the fixed
    /// test keys of ansign_glue (the same public keys as web-wasm/src/answer_vector.txt); written to web-wasm/src/calrec_vector.txt and checked by the browser kernel in src/lib/meeting-record.test.ts.
    #[test]
    fn print_head_vector_for_the_kernel() {
        let k = crate::ansign_glue::keys_from_seeds(&[7u8; 32], &[9u8; 32]);
        let org = "e2490000-0000-4000-8000-0000000000a1";
        let root = "ee1a5e7f4378bfc4c15e35c559a08123c6a7fe124ee836ac6bb93a361bd36a5b";
        let last512 = "bf07c6dba3f834fb3947be5c67dde5771a2d8a7c8c6e32570f969e0ca6670a65dc2977fedda95a7e4b1a6cb9325245154d3dcb323c94c5d4269db72aa1fa71d5";
        let text = c::head_text(org, 5, root, last512);
        let nonce = c::head_nonce(root).unwrap();
        let sig = crate::ansign_glue::sign_header(&k, "STATEMENT", c::HEAD_PATH, &nonce, 1_797_000_000, text.as_bytes(), Some([8u8; 32])).unwrap();
        assert!(c::sig_shape_ok(&sig));
        println!("CAL_HEAD_TEXT_B64={}", crate::ansign_core::b64url_encode(text.as_bytes()));
        println!("CAL_HEAD_NONCE={nonce}");
        println!("CAL_HEAD_SIG={sig}");
    }

    #[test]
    fn the_sql_rows_become_meetings() {
        let from = cal::parse_ts("2026-12-01T00:00:00Z").unwrap();
        let to = cal::parse_ts("2027-01-01T00:00:00Z").unwrap();
        let ev = json!({ "starts_at": "2026-12-10T12:00:00Z", "ends_at": "2026-12-10T13:30:00Z", "guest_rate": 40.0, "owner_rate": "120.00", "owner_dept": null,
                         "people": [{ "rate": null, "source": "guest", "dept": null, "owner": false }, { "rate": 80.0, "source": "person", "dept": "Sales", "owner": false }] });
        let m = meeting_of(&ev, from, to).unwrap();
        assert_eq!(m.owner_rate, Some(120.0));
        let r = c::report(&[m]);
        assert_eq!(r.hours, 4.5);
        assert_eq!(r.cost, c::round2(1.5 * (40.0 + 80.0 + 120.0)));
    }
}
