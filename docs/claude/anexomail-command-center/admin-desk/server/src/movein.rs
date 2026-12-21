// ANEXOMAIL RESOLUTION HUB movein.rs (Hub phase BL-HUB-MOVEIN = M5 Managed Move-In card, R4-11 / B7, 21 Dec 2026). Rust + Axum + Tokio + HTTP/3 client. List: M5-BL-HUB-MOVEIN-FEATURE-CHECKLIST-21DEC.md (M5-13, M5-14).
// ONE door over the sealed router (Rule 52) and a live Desk session, built exactly like the deliverability door. Order is fixed: 1) PostgreSQL AD83 fadm_movein_begin checks the right (customer.lookup on the Desk department) and writes ONE ledger line per ten minutes,
// 2) a signed read-only request goes to the Control Plane (own audience desk-movein, no input, 60 s expiry, HTTP/3), 3) the signed answer is verified (its own key, same request id, fresh, not older than the request, kind movein) and its SHAPE and
// INTERNAL SUMS are checked here too (the same rule as AD83 fadm_movein_valid and the screen parser: three layers, one rule), 4) AD83 fadm_movein_record writes this hour once and returns the 24-hour line.
// Counts only: never a company, an address, a domain, a reference, a deal id or an amount.
// FAIL CLOSED: no address, no key, bad signature, stale, wrong id, wrong shape, wrong sums, database down = "data_unavailable" (503); a number is never made up and zero is data. Desk-only: no founder or awam code.
use crate::bridge::owner;
use crate::customers::{series_shape_ok, Reject};
use crate::door::{lit, rows};
use crate::lookup::{cp_pub, plane, uuid4, Breaker, Plane, ANS_DOMAIN, DEADLINE_SECS, EXPIRY, FRESH, REQ_DOMAIN};
use crate::sign::{unhex, Signer};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde_json::{json, Value};

pub const AUD_MOVEIN: &str = "desk-movein";
pub const MOVEIN_PATH: &str = "/control/v1/movein";
const TOP: [&str; 11] = ["generated_at", "open_moves", "stuck_ours_24h", "waiting_customer", "due_this_month", "slots_left_month", "waitlist", "handed_over", "steps", "slots", "look"];
const LOOK: [&str; 5] = ["open_problems", "dns_failing", "copy_failed", "step_without_receipt", "paid_without_move"];

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, json!({"error": e}).to_string()) }
fn unavailable() -> Response { err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }

/// The signed read-only request: {"kid","body","sig"}. It carries NO input field at all.
pub fn build_request(s: &Signer, request_id: &str, employee: &str, now: i64) -> String {
    let body = json!({"aud": AUD_MOVEIN, "method": "read", "request_id": request_id, "employee_id": employee, "reason": "managed move-in board opened", "issued_at": now, "expires_at": now + EXPIRY}).to_string();
    let sig = s.sign_raw(format!("{REQ_DOMAIN}\n{body}").as_bytes());
    json!({"kid": s.kid(), "body": body, "sig": sig}).to_string()
}

/// Verify the Control Plane answer; anything wrong = Unavailable (fail closed). `issued` = the request's own issued_at (2 s clock skew allowed).
pub fn accept(env: &str, cp_pub_hex: &str, request_id: &str, issued: i64, now: i64) -> Result<Value, Reject> {
    use ed25519_dalek::{Signature, Verifier, VerifyingKey};
    let e: Value = serde_json::from_str(env).map_err(|_| Reject::Unavailable)?;
    let body = e["body"].as_str().ok_or(Reject::Unavailable)?;
    let sig = unhex(e["sig"].as_str().ok_or(Reject::Unavailable)?).ok_or(Reject::Unavailable)?;
    let vk = unhex(cp_pub_hex).and_then(|b| <[u8; 32]>::try_from(b).ok()).and_then(|b| VerifyingKey::from_bytes(&b).ok()).ok_or(Reject::Unavailable)?;
    let sig = Signature::from_slice(&sig).map_err(|_| Reject::Unavailable)?;
    vk.verify(format!("{ANS_DOMAIN}\n{body}").as_bytes(), &sig).map_err(|_| Reject::Unavailable)?;
    let b: Value = serde_json::from_str(body).map_err(|_| Reject::Unavailable)?;
    if b["kind"].as_str() != Some("movein") || b["request_id"].as_str() != Some(request_id) { return Err(Reject::Unavailable); }
    let at = b["answered_at"].as_i64().ok_or(Reject::Unavailable)?;
    if at > now + 5 || now - at > FRESH || at < issued - 2 { return Err(Reject::Unavailable); }
    if b["refused"].as_bool() == Some(true) { return Err(Reject::Refused); }
    let d = b.get("movein").cloned().ok_or(Reject::Unavailable)?;
    if shape_ok(&d) { Ok(d) } else { Err(Reject::Unavailable) }
}

/// A whole number 0..=999_999_999 written as a JSON integer (never a string, a fraction or a negative number).
fn nat(v: &Value) -> Option<i64> { if v.is_i64() || v.is_u64() { v.as_i64().filter(|x| (0..=999_999_999).contains(x)) } else { None } }
fn month_ok(s: &str) -> bool { let b = s.as_bytes(); b.len() == 7 && &b[..2] == b"20" && b[2].is_ascii_digit() && b[3].is_ascii_digit() && b[4] == b'-' && matches!(&s[5..], "01" | "02" | "03" | "04" | "05" | "06" | "07" | "08" | "09" | "10" | "11" | "12") }
/// The shape the card relies on: closed key lists, whole numbers only, steps 0..10 add up to the open moves, theirs adds up to the waiting count, stuck never above ours, step 11 = handed over,
/// slots left = total minus booked (never below zero), due this month never above booked, failing moves never above the open moves. No personal field is allowed anywhere.
pub fn shape_ok(v: &Value) -> bool {
    let Some(o) = v.as_object() else { return false };
    if o.len() != TOP.len() || TOP.iter().any(|k| !o.contains_key(*k)) { return false; }
    if !v["generated_at"].as_str().map(|s| !s.is_empty() && s.len() <= 40).unwrap_or(false) { return false; }
    let Some(top) = TOP[1..8].iter().map(|k| nat(&v[*k])).collect::<Option<Vec<i64>>>() else { return false };
    let (open, stuck, waiting, due, left, handed) = (top[0], top[1], top[2], top[3], top[4], top[6]);
    let Some(steps) = v["steps"].as_array().filter(|a| a.len() == 12) else { return false };
    let (mut s_cnt, mut s_ours, mut s_theirs) = (0i64, 0i64, 0i64);
    for (i, e) in steps.iter().enumerate() {
        let Some(m) = e.as_object().filter(|m| m.len() == 4) else { return false };
        if m.get("step").and_then(|x| x.as_i64()) != Some(i as i64) { return false; }
        let (Some(c), Some(ours), Some(theirs)) = (m.get("count").and_then(nat), m.get("ours").and_then(nat), m.get("theirs").and_then(nat)) else { return false };
        if ours + theirs > c { return false; }
        if i <= 10 { s_cnt += c; s_ours += ours; s_theirs += theirs; } else if c != handed || ours != 0 || theirs != 0 { return false; }
    }
    if s_cnt != open || s_theirs != waiting || stuck > s_ours { return false; }
    let Some(slots) = v["slots"].as_array().filter(|a| a.len() == 6) else { return false };
    for (i, e) in slots.iter().enumerate() {
        let Some(m) = e.as_object().filter(|m| m.len() == 3) else { return false };
        if !m.get("month").and_then(|x| x.as_str()).map(month_ok).unwrap_or(false) { return false; }
        let (Some(booked), Some(total)) = (m.get("booked").and_then(nat), m.get("total").and_then(nat)) else { return false };
        if i == 0 && (left != (total - booked).max(0) || due > booked) { return false; }
    }
    let Some(look) = v["look"].as_object().filter(|m| m.len() == LOOK.len()) else { return false };
    let Some(l) = LOOK.iter().map(|k| look.get(*k).and_then(nat)).collect::<Option<Vec<i64>>>() else { return false };
    l[1] <= open && l[2] <= open
}

static BREAKER: std::sync::OnceLock<Breaker> = std::sync::OnceLock::new();
fn breaker() -> &'static Breaker { BREAKER.get_or_init(Breaker::default) }
async fn ask_bounded(p: &Plane, env: &str, secs: u64) -> Option<String> { tokio::time::timeout(std::time::Duration::from_secs(secs), p.ask_path(MOVEIN_PATH, env)).await.ok().flatten() }

/// POST /desk/v1/movein/board  (empty body)
pub async fn board(h: HeaderMap, body: Bytes) -> Response {
    if body.len() > 64 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    run(&h, &plane(), &cp_pub(), crate::signed::now_secs(), breaker()).await
}

pub(crate) async fn run(h: &HeaderMap, p: &Plane, cp_key: &str, now: i64, brk: &Breaker) -> Response {
    let (c, who) = match tokio::time::timeout(std::time::Duration::from_secs(DEADLINE_SECS), owner(h)).await {
        Err(_) => { eprintln!("desk move-in: session check timed out"); return unavailable() }
        Ok(Err(r)) => return r,
        Ok(Ok(x)) => x,
    };
    match rows(&c, &format!("select desk.fadm_movein_begin('{who}'::uuid)::text")).await {
        Ok(v) => if v.first().and_then(|r| r.get(0)).is_none() { return err(StatusCode::FORBIDDEN, "not_allowed") },
        Err(e) => { eprintln!("desk move-in: db: {e}"); return unavailable() }
    }
    let Some(s) = crate::signed::signer() else { return unavailable() };
    let rid = uuid4(); let env = build_request(s, &rid, &who, now);
    let started = std::time::Instant::now(); let go = brk.allow(now);
    let asked = if go { ask_bounded(p, &env, DEADLINE_SECS).await } else { eprintln!("desk move-in: breaker open"); None };
    let Some(ans) = asked else { if go { brk.fail(now); } return unavailable() };
    let now2 = now + started.elapsed().as_secs() as i64;
    match accept(&ans, cp_key, &rid, now, now2) {
        Ok(d) => {
            brk.ok();
            let q = format!("select desk.fadm_movein_record('{who}'::uuid, {}::jsonb)::text", lit(&d.to_string()));
            match rows(&c, &q).await {
                Ok(v) => match v.first().and_then(|r| r.get(0)).and_then(|j| serde_json::from_str::<Value>(j).ok()) {
                    Some(sr) if series_shape_ok(&sr) => out(StatusCode::OK, json!({"movein": d, "series": sr}).to_string()),
                    Some(_) => { eprintln!("desk move-in: wrong series shape"); unavailable() }
                    None => err(StatusCode::FORBIDDEN, "not_allowed") },
                Err(e) => { eprintln!("desk move-in: record: {e}"); unavailable() }
            }
        }
        Err(Reject::Refused) => { brk.ok(); unavailable() }
        Err(Reject::Unavailable) => { brk.fail(now); unavailable() }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use ed25519_dalek::{Signer as _, SigningKey};
    const SEED: &str = "0101010101010101010101010101010101010101010101010101010101010101";
    const RID: &str = "11111111-2222-4333-8444-555555555555";
    fn hexs(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
    fn cp() -> (SigningKey, String) { let k = SigningKey::from_bytes(&[7u8; 32]); let p = hexs(k.verifying_key().as_bytes()); (k, p) }
    fn good() -> Value {
        // 5 open: step 0 one on hold (ours), step 2 two (one ours, one theirs), step 6 two (ours); 3 handed over; this month 2 slots, 2 booked
        let steps: Vec<Value> = (0..12).map(|g| { let (c, o, t) = match g { 0 => (1, 1, 0), 2 => (2, 1, 1), 6 => (2, 2, 0), 11 => (3, 0, 0), _ => (0, 0, 0) }; json!({"step": g, "count": c, "ours": o, "theirs": t}) }).collect();
        let slots: Vec<Value> = ["2026-12", "2027-01", "2027-02", "2027-03", "2027-04", "2027-05"].iter().enumerate().map(|(i, m)| json!({"month": m, "booked": if i == 0 { 2 } else { 0 }, "total": 2})).collect();
        json!({"generated_at": "2026-12-21T05:00:00Z", "open_moves": 5, "stuck_ours_24h": 2, "waiting_customer": 1, "due_this_month": 1, "slots_left_month": 0, "waitlist": 4, "handed_over": 3, "steps": steps, "slots": slots,
               "look": {"open_problems": 7, "dns_failing": 1, "copy_failed": 2, "step_without_receipt": 0, "paid_without_move": 0}})
    }
    fn answer(k: &SigningKey, kind: &str, rid: &str, at: i64, d: Value, refused: bool) -> String {
        let body = json!({"kind": kind, "request_id": rid, "answered_at": at, "movein": d, "refused": refused}).to_string();
        json!({"body": body, "sig": hexs(&k.sign(format!("{ANS_DOMAIN}\n{body}").as_bytes()).to_bytes())}).to_string()
    }
    #[test] fn good_shape_passes_and_zero_is_data() {
        assert!(shape_ok(&good()));
        let steps: Vec<Value> = (0..12).map(|g| json!({"step": g, "count": 0, "ours": 0, "theirs": 0})).collect();
        let mut z = good(); z["steps"] = json!(steps);
        for k in ["open_moves", "stuck_ours_24h", "waiting_customer", "due_this_month", "waitlist", "handed_over"] { z[k] = json!(0); }
        z["slots"][0]["booked"] = json!(0); z["slots_left_month"] = json!(2);
        for k in LOOK { z["look"][k] = json!(0); }
        assert!(shape_ok(&z), "no move yet is a real answer");
    }
    #[test] fn wrong_shapes_and_sums_are_refused() {
        let bad = |f: &dyn Fn(&mut Value)| { let mut v = good(); f(&mut v); assert!(!shape_ok(&v)); };
        bad(&|v| v["open_moves"] = json!(6));
        bad(&|v| v["waiting_customer"] = json!(2));
        bad(&|v| v["stuck_ours_24h"] = json!(5));
        bad(&|v| v["handed_over"] = json!(4));
        bad(&|v| v["slots_left_month"] = json!(1));
        bad(&|v| v["due_this_month"] = json!(3));
        bad(&|v| v["look"]["dns_failing"] = json!(6));
        bad(&|v| v["look"]["copy_failed"] = json!(9));
        bad(&|v| v["waitlist"] = json!(-1));
        bad(&|v| v["waitlist"] = json!("4"));
        bad(&|v| v["waitlist"] = json!(1.5));
        bad(&|v| v["steps"][2]["ours"] = json!(2));
        bad(&|v| v["steps"][3]["step"] = json!(4));
        bad(&|v| v["steps"][3]["title"] = json!("Written plan sent"));
        bad(&|v| { v["steps"].as_array_mut().unwrap().pop(); });
        bad(&|v| { v["slots"].as_array_mut().unwrap().pop(); });
        bad(&|v| v["slots"][0]["month"] = json!("December"));
        bad(&|v| v["slots"][1]["company"] = json!("Acme"));
        bad(&|v| v["look"]["name"] = json!("x"));
        bad(&|v| v["company"] = json!("Acme"));
        bad(&|v| { v.as_object_mut().unwrap().remove("look"); });
        assert!(!shape_ok(&json!(null)) && !shape_ok(&json!({})));
    }
    #[test] fn request_is_signed_audience_bound_has_no_input_and_expires_in_60s() {
        use ed25519_dalek::{Signature, Verifier, VerifyingKey};
        let s = Signer::from_seed_hex(SEED).unwrap();
        let env: Value = serde_json::from_str(&build_request(&s, RID, "emp-1", 1000)).unwrap();
        let body = env["body"].as_str().unwrap(); let b: Value = serde_json::from_str(body).unwrap();
        assert_eq!(b["aud"], "desk-movein"); assert_eq!(b["method"], "read"); assert!(b.get("limits").is_none());
        assert_eq!(b["expires_at"].as_i64().unwrap() - b["issued_at"].as_i64().unwrap(), 60);
        let vk = VerifyingKey::from_bytes(&unhex(&s.public_hex()).unwrap().try_into().unwrap()).unwrap();
        let sig = Signature::from_slice(&unhex(env["sig"].as_str().unwrap()).unwrap()).unwrap();
        assert!(vk.verify(format!("{REQ_DOMAIN}\n{body}").as_bytes(), &sig).is_ok());
    }
    #[test] fn accept_good_and_refuse_every_bad_answer() {
        let (k, p) = cp(); let other = SigningKey::from_bytes(&[9u8; 32]);
        assert_eq!(accept(&answer(&k, "movein", RID, 1000, good(), false), &p, RID, 1000, 1005).unwrap()["open_moves"], 5);
        let un = |a: String, now: i64| assert_eq!(accept(&a, &p, RID, 1000, now), Err(Reject::Unavailable));
        un(answer(&other, "movein", RID, 1000, good(), false), 1005);
        un(answer(&k, "deliverability", RID, 1000, good(), false), 1005);
        un(answer(&k, "movein", "99999999-2222-4333-8444-555555555555", 1000, good(), false), 1005);
        un(answer(&k, "movein", RID, 1000, good(), false), 1100);
        un(answer(&k, "movein", RID, 990, good(), false), 1005);
        un(answer(&k, "movein", RID, 1000, json!({"open_moves": 1}), false), 1005);
        un("garbage".into(), 1005);
        assert_eq!(accept(&answer(&k, "movein", RID, 1000, Value::Null, true), &p, RID, 1000, 1005), Err(Reject::Refused));
    }
    #[tokio::test] async fn double_plane_round_trip_uses_the_movein_path() {
        let (k, p) = cp(); let s = Signer::from_seed_hex(SEED).unwrap();
        let env = build_request(&s, RID, "emp-1", 1000); let ans = answer(&k, "movein", RID, 1000, good(), false);
        let pl = Plane::Double(Box::new(move |_| Some(ans.clone())));
        let got = ask_bounded(&pl, &env, 2).await.unwrap();
        assert!(accept(&got, &p, RID, 1000, 1002).is_ok());
        assert!(ask_bounded(&Plane::Off, &env, 2).await.is_none());
    }
}
