// startx_glue: the doors of AW-SIGNUP-FLOW over SQL E295 (signup_plans295, signup_open295, signup_state295, signup_checkout295, signup_join295).
//   PUBLIC signup.plans {}  signup.open {key, plan, cycle, person, company, email, country, zone}  signup.state {key}  signup.checkout {key}
//   signup.open also carries onboard {way: own | later, domain, people} (SQL E303). It never stops the payment: a domain with a fault comes back with a plain word and the visit stands.
//   AUTH   signup.first {done}: his answers and his open steps.  signup.join {key}: the paid checkout becomes the plan of the account that is signed in; the person comes from the sign-in, never from the call.
// Every answer is signed Ed25519 AND ML-DSA-65. The checkout is opened by the payment engine for one intent (billx_glue::engine_checkout); no payment code changes.
// The loop sends the welcome mails that wait and forgets visitors who never paid. SIGNUP_LOOP=off stops it.

use crate::{billx_core as bx, signx_core as sc, startx_core as c};
use axum::{http::{HeaderMap, StatusCode}, response::IntoResponse};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::{collections::HashMap, sync::{Mutex, OnceLock}, time::Duration};

type Resp = axum::response::Response;

pub fn public_owns(proc: &str) -> bool { c::PUBLIC.contains(&proc) }
pub fn owns(proc: &str) -> bool { proc == c::JOIN || proc == c::FIRST }

fn fail(st: u16, code: &str, msg: &str) -> Resp {
    crate::err(StatusCode::from_u16(st).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR), code, msg).into_response()
}
fn now_ms() -> u64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as u64).unwrap_or(0) }
fn st<'a>(v: &'a Value, k: &str) -> &'a str { v.get(k).and_then(|x| x.as_str()).unwrap_or("") }

fn braked(key: &str, max: usize) -> bool {
    static W: OnceLock<Mutex<sc::Window>> = OnceLock::new();
    W.get_or_init(|| Mutex::new(sc::Window::default())).lock().unwrap_or_else(|p| p.into_inner()).too_many(key, now_ms(), c::WINDOW_MS, max)
}
fn slow() -> Resp { fail(429, "too_many_requests", "Please wait a few minutes and try again.") }

/// The two hashes of the visitor's key. None = this is no key of ours.
fn hashes(input: &Value) -> Option<(String, String)> {
    let k = st(input, "key");
    c::key_ok(k).then(|| (bx::hex(&Sha256::digest(k.as_bytes())), bx::hex(&Sha512::digest(k.as_bytes()))))
}

/// The database's answer: its own words for a refusal, never raw text of a fault.
async fn ask(door: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(door, body).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => Ok(v),
        Ok(v) => { let code = st(&v, "error"); let (s, w) = c::words(code); Err(fail(s, if s == 500 { "not_ready" } else { code }, w)) }
        Err(e) => {
            if crate::signx_glue::closed_word(&e) { let (s, w) = c::words("not_available_in_this_country"); return Err(fail(s, "not_available_in_this_country", w)); }
            eprintln!("[startx] {door}: {}", e.chars().take(160).collect::<String>());
            let (s, w) = c::words("");
            Err(fail(s, "not_ready", w))
        }
    }
}

#[derive(Clone)]
struct Kept { product: String, email: String, intent: String, token: String, at: u64 }
/// The checkout a visitor has already opened, so a second press gives the same one and he can never pay two of them.
fn shelf() -> &'static Mutex<HashMap<String, Kept>> {
    static S: OnceLock<Mutex<HashMap<String, Kept>>> = OnceLock::new();
    S.get_or_init(|| Mutex::new(HashMap::new()))
}
fn kept(k: &str, product: &str, email: &str) -> Option<Kept> {
    let now = now_ms();
    let mut s = shelf().lock().unwrap_or_else(|p| p.into_inner());
    s.retain(|_, x| now.saturating_sub(x.at) < c::KEEP_MS);
    s.get(k).filter(|x| x.product == product && x.email == email).cloned()
}

/// One visitor at a time: many presses in the same moment stand in a line and all get the one payment page. 256 lines, so strangers hardly ever share one.
fn line(k: &str) -> &'static tokio::sync::Mutex<()> {
    static L: OnceLock<Vec<tokio::sync::Mutex<()>>> = OnceLock::new();
    let all = L.get_or_init(|| (0..256).map(|_| tokio::sync::Mutex::new(())).collect());
    &all[usize::from_str_radix(k.get(..2).unwrap_or("0"), 16).unwrap_or(0) % all.len()]
}

async fn checkout(k: &str, net: &str) -> Result<Resp, Resp> {
    let _turn = line(k).lock().await;
    let f = ask("signup_state295", json!({ "k256": k })).await?;
    let step = st(&f, "step");
    // nobody pays before he has said yes to the terms and the privacy page of today (SQL E297); the same fault of the database is no yes
    let yes = crate::sb_rpc("agree_visit_ok297", json!({ "k256": k })).await.map_err(|e| { eprintln!("[startx] agree_visit_ok297: {}", e.chars().take(120).collect::<String>()); let (s, w) = c::words(""); fail(s, "not_ready", w) })?;
    if yes != json!(true) { let (s, w) = c::words("please_agree"); return Err(fail(s, "please_agree", w)); }
    if step != "details" && step != "checkout" { let (s, w) = c::words("this_step_is_over"); return Err(fail(s, "this_step_is_over", w)); }
    let (key, email) = (st(&f, "product_key").to_string(), st(&f, "email").to_string());
    let Some(p) = bx::product(&key) else { let (s, w) = c::words("this_plan_cannot_be_chosen"); return Err(fail(s, "this_plan_cannot_be_chosen", w)); };
    let have = kept(k, &key, &email);
    let (intent, token) = match have {
        Some(x) => (x.intent, x.token),
        None => {
            if braked(&format!("pay:{net}"), c::CHECKOUT_NET) || braked("pay:all", c::CHECKOUT_ALL) { return Err(slow()); }
            let v = crate::sb_rpc("billing_guest_intent_open", json!({ "p_kind": p.kind, "p_plan": p.plan, "p_band": p.band, "p_product_key": p.key, "p_product_id": p.product_id,
                "p_seats": 1, "p_amount": p.amount_gbp, "p_currency": "GBP", "p_email": email })).await.map_err(|e| {
                eprintln!("[startx] checkout: {}", e.chars().take(160).collect::<String>());
                if crate::signx_glue::closed_word(&e) { let (s, w) = c::words("not_available_in_this_country"); return fail(s, "not_available_in_this_country", w); }
                let (s, w) = c::words(if e.contains("price_book_mismatch") { "this_plan_cannot_be_chosen" } else { "" }); fail(s, "checkout_unavailable", w) })?;
            let row = v.as_array().and_then(|a| a.first()).cloned().unwrap_or(v);
            let (i, t) = (st(&row, "intent_id").to_string(), st(&row, "guest_token").to_string());
            if !crate::billx_glue::is_uuid(&i) || bx::guest_token_ok(&t).is_none() { let (s, w) = c::words(""); return Err(fail(s, "checkout_unavailable", w)); }
            // tied to this visitor BEFORE a page to pay exists: a payment never arrives that nobody can find
            ask("signup_checkout295", json!({ "k256": k, "p_intent": i })).await?;
            shelf().lock().unwrap_or_else(|p| p.into_inner()).insert(k.to_string(), Kept { product: key.clone(), email: email.clone(), intent: i.clone(), token: t.clone(), at: now_ms() });
            (i, t)
        }
    };
    let v = crate::billx_glue::engine_checkout(&intent, Some("/signup"), Some(&email)).await.map_err(|(s, code, msg)| {
        shelf().lock().unwrap_or_else(|p| p.into_inner()).remove(k); // a checkout the payment engine will not give is not offered again
        fail(bx::never_fallback(s), code, msg) })?;
    WAKE.notify_one();
    Ok(crate::ok(json!({ "url": st(&v, "url"), "checkout_id": st(&v, "checkout_id"), "token": token })).into_response())
}

fn refused(code: &str) -> Resp { let (s, w) = c::words(code); if s == 500 { let (s, w) = c::words("passkey_refused"); fail(s, "passkey_refused", w) } else { fail(s, code, w) } }
fn hex256(t: &str) -> String { Sha256::digest(t.as_bytes()).iter().map(|b| format!("{b:02x}")).collect() }
/// The passkey before the payment, question and answer (SQL E298). Only the hash of the question is kept; it is used up before the answer is looked at.
async fn key_question(k: &str, h: &HeaderMap) -> Result<Resp, Resp> {
    let (rp, origin) = crate::passkey_glue::visitor_site(h).map_err(refused)?;
    let f = ask("first_visit298", json!({ "k256": k })).await?;
    let (who, mail) = (st(&f, "person"), st(&f, "email"));
    let (q, challenge) = crate::passkey_glue::visitor_question(h, st(&f, "flow"), mail, if who.is_empty() { mail } else { who }).map_err(refused)?;
    ask("first_ask298", json!({ "k256": k, "p_challenge256": hex256(&challenge), "p_rp": rp, "p_origin": origin })).await?;
    Ok(crate::ok(q).into_response())
}
async fn key_answer(k: &str, input: &Value) -> Result<Resp, Resp> {
    let challenge = crate::passkey_glue::answered_challenge(input).map_err(refused)?;
    let a = ask("first_take298", json!({ "k256": k, "p_challenge256": hex256(&challenge) })).await?;
    let n = crate::passkey_glue::visitor_key(input, st(&a, "rp_id"), st(&a, "origin"), &challenge).map_err(refused)?;
    let way: Vec<&str> = input["response"]["transports"].as_array().map(|t| t.iter().filter_map(|x| x.as_str()).filter(|x| x.len() <= 20).take(8).collect()).unwrap_or_default();
    let at = Some(st(input, "authenticatorAttachment")).filter(|x| matches!(*x, "platform" | "cross-platform"));
    let name = crate::passkey_core::clean_label(st(input, "label"));
    let v = ask("first_keep298", json!({ "k256": k, "p_cred": n.id, "p_key": n.key, "p_count": n.count, "p_device": name,
        "p_facts": { "checked": true, "attachment": at, "transports": way, "synced": n.synced } })).await?; // visitor_key refuses a key without a checked finger, so "checked" is a fact here
    Ok(crate::ok(json!({ "kept": true, "reader": v["reader"] })).into_response())
}

/// The two questions, cut to a known shape. None = the page did not ask them.
fn asked(input: &Value) -> Option<Value> {
    let o = input.get("onboard")?;
    let way = Some(st(o, "way")).filter(|w| matches!(*w, "own" | "later"))?;
    let mut p = json!({ "way": way });
    if way == "own" { p["domain"] = json!(st(o, "domain").chars().take(300).collect::<String>()); }
    if let Some(n) = o.get("people").and_then(|x| x.as_u64()).filter(|n| *n > 0 && *n < 1_000_000_000) { p["people"] = json!(n); }
    Some(p)
}
/// A door of E303. None = the database has no such door yet or rests; the sign-up goes on without the two questions.
async fn soft(door: &str, body: Value) -> Option<Value> {
    match crate::sb_rpc(door, body).await {
        Ok(v) if v.is_object() => Some(v),
        Ok(_) => None,
        Err(e) => { if !e.contains("PGRST202") { eprintln!("[startx] {door}: {}", e.chars().take(120).collect::<String>()); } None }
    }
}
fn bare(mut v: Value) -> Value { if let Some(o) = v.as_object_mut() { o.remove("ok"); } v }
async fn keep_answers(k: &str, p: Value) -> Value {
    match soft("onboard_keep303", json!({ "k256": k, "p": p })).await {
        Some(v) if v["ok"] == true => bare(v),
        Some(v) => { let code = st(&v, "error"); let (s, w) = c::words(code); if s == 422 { json!({ "problem": code, "words": w }) } else { json!({}) } }
        None => json!({}),
    }
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    let net = sc::net_key(&sc::client_ip_from_xff(headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or("")));
    let max = if proc == "signup.open" { c::OPEN_NET } else { c::READ_NET };
    if braked(&format!("{}:{net}", if proc == "signup.open" { "open" } else { "read" }), max) { return slow(); }
    if proc == "signup.plans" {
        // the closed countries ride inside the same signed answer (Ed25519 AND ML-DSA-65, checked by the kernel of the browser): the engine's own list and the one of the database, whichever is longer
        let (plans, wall, people) = tokio::join!(ask("signup_plans295", json!({})), crate::sb_rpc("closed_state296", json!({})), crate::sb_rpc("onboard_bands303", json!({})));
        let w = wall.unwrap_or(Value::Null);
        let mut shut: Vec<String> = crate::signx_core::BLOCKED_COUNTRIES.iter().map(|c| c.to_string()).collect();
        for c in w["countries"].as_array().into_iter().flatten().filter_map(|c| c["iso2"].as_str().or(c.as_str())) { if c.len() == 2 && !shut.iter().any(|x| x == c) { shut.push(c.to_string()); } }
        shut.sort();
        return match plans { Ok(v) => crate::ok(json!({ "plans": v["plans"], "people": people.ok().filter(|p| p.is_array()).unwrap_or_else(|| json!([])), "closed": { "countries": shut, "sha256": w["head256"], "sha512": w["head512"] } })).into_response(), Err(r) => r };
    }
    let Some((k, k5)) = hashes(input) else { let (s, w) = c::words("bad_key"); return fail(s, "bad_key", w); };
    match proc {
        "signup.open" => {
            let p: serde_json::Map<String, Value> = ["plan", "cycle", "person", "company", "email", "country", "zone"].iter()
                .filter_map(|n| input.get(*n).and_then(|x| x.as_str()).map(|x| (n.to_string(), json!(x.chars().take(300).collect::<String>())))).collect();
            // the same countries as the sign up door: nobody pays first and is refused after it
            if let Err(e) = c::country_ok(p.get("country").and_then(|x| x.as_str()).unwrap_or(""), &sc::BLOCKED_COUNTRIES) {
                if let Some(b) = sc::closed_visitor(p.get("country").and_then(|x| x.as_str()).unwrap_or(""), "", "") { crate::signx_glue::closed_note("open", b); }
                let (s, w) = c::words(e); return fail(s, e, w); }
            let of = |n: &str| p.get(n).and_then(|x| x.as_str()).unwrap_or("");
            if let Some(b) = sc::closed_visitor(of("country"), of("zone"), of("email")) { crate::signx_glue::closed_note("open", b); let (s, w) = c::words("not_available_in_this_country"); return fail(s, "not_available_in_this_country", w); }
            let agree = input.get("agree").filter(|x| x.is_object() && x.to_string().len() <= 1000).cloned().unwrap_or_else(|| json!({}));
            if agree == json!({}) { let (s, w) = c::words("please_agree"); return fail(s, "please_agree", w); }
            // he learns it before he pays and not after it: this device already carries an account
            if input.get("device_proof").map(|d| d.is_object() && d.to_string().len() <= 2000).unwrap_or(false)
                && crate::acctx_glue::device_has_account(&input["device_proof"], of("email").trim().to_lowercase().as_str()).await {
                let (s, w) = c::words("this_device_has_an_account"); return fail(s, "this_device_has_an_account", w);
            }
            match ask("signup_open295", json!({ "k256": k, "k512": k5, "p": p })).await {
                // the stamp of his yes stands on this visit; without it the checkout stays shut
                Ok(v) => match ask("agree_visit297", json!({ "k256": k, "p_docs": agree })).await {
                    Ok(_) => {
                        let on = match asked(input) { Some(p) => keep_answers(&k, p).await, None => json!({}) };
                        crate::ok(json!({ "step": v["step"], "plan": v["plan"], "cycle": v["cycle"], "onboard": on })).into_response()
                    }
                    Err(r) => r,
                },
                Err(r) => r,
            }
        }
        "signup.state" => match ask("signup_state295", json!({ "k256": k })).await {
            Ok(mut v) => { if let Some(o) = v.as_object_mut() { o.remove("ok"); o.remove("product_key"); }
                // the sign of his package, and whether his passkey stands ready (E298; without it the page says nothing about a key)
                if let Ok(b) = crate::sb_rpc("first_badge298", json!({ "k256": k })).await { if b["ok"] == true { v["passkey"] = json!({ "ready": b["has_key"], "reader": b["reader"] }); v["activated"] = b["activated"].clone(); } }
                if let Some(a) = soft("onboard_read303", json!({ "k256": k })).await { if a["ok"] == true { v["onboard"] = bare(a); } }
                crate::ok(v).into_response() }
            Err(r) => r,
        },
        "signup.passkey.options" | "signup.passkey.verify" => {
            if braked(&format!("key:{net}"), c::KEY_NET) { return slow(); }
            if proc == "signup.passkey.options" { key_question(&k, headers).await } else { key_answer(&k, input).await }.unwrap_or_else(|r| r)
        }
        // he changed his mind before he paid: what he made here becomes a dummy at once
        "signup.forget" => match ask("first_forget298", json!({ "k256": k })).await { Ok(v) => crate::ok(json!({ "forgotten": true, "keys": v["keys"] })).into_response(), Err(r) => r },
        "signup.checkout" => checkout(&k, &net).await.unwrap_or_else(|r| r),
        _ => fail(404, "unknown_proc", "unknown proc"),
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) { return fail(404, "unknown_proc", "unknown proc"); }
    let Some((uid, _)) = crate::auth_user(token).await else { return fail(401, "unauthorized", "unauthorized"); };
    if proc == c::FIRST {
        // his answers are his alone: the person comes from the sign-in, never from the call
        if input.get("done") == Some(&json!(true)) { soft("onboard_used303", json!({ "p_user": uid })).await; }
        let (a, s) = tokio::join!(soft("onboard_next303", json!({ "p_user": uid })), soft("onboard_steps303", json!({ "p_user": uid })));
        return crate::ok(json!({ "answers": a.map(bare).unwrap_or_else(|| json!({})), "steps": s.map(bare).unwrap_or_else(|| json!({})) })).into_response();
    }
    let Some((k, _)) = hashes(input) else { let (s, w) = c::words("bad_key"); return fail(s, "bad_key", w); };
    match ask("signup_join295", json!({ "p_user": uid, "k256": k })).await {
        Ok(mut v) => {
            if let Some(o) = v.as_object_mut() { o.remove("ok"); }
            // the plan stands on his account, now the passkey he made before the payment becomes the key of the account
            let key = crate::sb_rpc("first_move298", json!({ "p_user": uid, "k256": k })).await.unwrap_or(Value::Null);
            v["passkey_ready"] = json!(key["ok"] == true && key["ready"] == true);
            if let Some(a) = soft("onboard_move303", json!({ "p_user": uid, "k256": k })).await { if a["ok"] == true { v["onboard"] = bare(a); } }
            crate::ok(v).into_response()
        }
        Err(r) => r,
    }
}

/// One waiting mail of billing@ as bytes; None = a wrong address, it never leaves.
pub(crate) fn billing_bytes(from: &str, x: &Value, unix: i64) -> Option<(String, String)> {
    let (to, id) = (st(x, "to"), st(x, "id"));
    let clean = |a: &str| crate::mail_core::valid_addr(a) && !a.chars().any(|z| z.is_control() || z.is_whitespace() || matches!(z, '<' | '>' | ',' | ';' | '"'));
    if !clean(from) || !clean(to) || !crate::billx_glue::is_uuid(id) { return None; }
    let (subject, text) = c::billing_mail(st(x, "kind"), st(x, "person"), st(x, "company"), st(x, "plan"), st(x, "mail"));
    let (rc, date) = (vec![to.to_string()], crate::mail_core::rfc_date(unix));
    let mid = format!("billing-{}@anexomail.com", id.replace('-', "")); // the same on every try: sent twice is seen as one
    let m = crate::mail_core::Msg { from, from_name: Some("ANEXOMAIL Billing"), to: &rc, cc: &[], reply_to: None, subject: &subject, text: &text, html: None, message_id: &mid, date: &date, boundary: "ax_billing" };
    Some((to.to_string(), crate::mail_core::build_message(&m)))
}
/// The mails of billing@ (SQL E298). While a payment page is used the database is asked every second, otherwise every fifteen; each mail stands there once and is never sent for a second reason.
/// The loop of the mails sleeps while nobody pays; the moment a payment page opens it wakes, so the mail is there about a second after the payment.
static WAKE: tokio::sync::Notify = tokio::sync::Notify::const_new();

async fn billing_loop(host: String, port: u16) {
    let mut told = false;
    loop {
        let v = match crate::sb_rpc("first_mail_due298", json!({ "p_limit": 10 })).await {
            Ok(v) => { told = false; v }
            Err(e) => { if !told { eprintln!("[startx] the mails of billing@ rest: {}", e.chars().take(100).collect::<String>()); told = true; } tokio::time::sleep(Duration::from_secs(60)).await; continue; }
        };
        let from = st(&v, "from").to_string();
        for x in v["due"].as_array().cloned().unwrap_or_default() {
            let r = match billing_bytes(&from, &x, (now_ms() / 1000) as i64) {
                None => Err("the address has a wrong form".to_string()),
                Some((to, data)) => {
                    let (h, f) = (host.clone(), from.clone());
                    match tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&h, port, &f, &[to], &data)).await { Ok(Ok(_)) => Ok(()), Ok(Err(e)) => Err(e.chars().take(200).collect::<String>()), Err(_) => Err("the send stopped".into()) }
                }
            };
            let b = json!({ "p_id": st(&x, "id"), "p_ok": r.is_ok(), "p_note": r.err() });
            for w in [0u64, 2, 10] { tokio::time::sleep(Duration::from_secs(w)).await; if crate::sb_rpc("first_mail_mark298", b.clone()).await.is_ok() { break; } }
        }
        let _ = tokio::time::timeout(Duration::from_secs(if v["busy"] == true { 1 } else { 15 }), WAKE.notified()).await;
    }
}

/// One waiting welcome as the bytes the local mail server gets. None = an address with a wrong form, it never leaves.
pub(crate) fn welcome_bytes(from: &str, x: &Value, unix: i64) -> Option<(String, String)> {
    let (to, id) = (st(x, "to"), st(x, "user_id"));
    let clean = |a: &str| crate::mail_core::valid_addr(a) && !a.chars().any(|z| z.is_control() || z.is_whitespace() || matches!(z, '<' | '>' | ',' | ';' | '"'));
    if !clean(from) || !clean(to) || !crate::billx_glue::is_uuid(id) { return None; }
    let (subject, text) = c::welcome(st(x, "person"), st(x, "company"), st(x, "label"));
    let (rc, date) = (vec![to.to_string()], crate::mail_core::rfc_date(unix));
    let mid = format!("welcome-{}@anexomail.com", id.replace('-', "")); // the same on every try: sent twice is seen as one
    let m = crate::mail_core::Msg { from, from_name: Some("ANEXOMAIL"), to: &rc, cc: &[], reply_to: None, subject: &subject, text: &text, html: None, message_id: &mid, date: &date, boundary: "ax_welcome" };
    Some((to.to_string(), crate::mail_core::build_message(&m)))
}

/// One waiting mail about a hold as bytes (SQL E299); None = a wrong address, it never leaves.
pub(crate) fn hold_bytes(x: &Value, unix: i64) -> Option<(String, String, String)> {
    let (to, id) = (st(x, "to"), st(x, "id"));
    if !crate::mail_core::valid_addr(to) || to.chars().any(|z| z.is_control() || z.is_whitespace() || matches!(z, '<' | '>' | ',' | ';' | '"')) || !crate::billx_glue::is_uuid(id) { return None; }
    let n = |k: &str| x[k].as_i64().unwrap_or(0);
    let (from, subject, text) = c::hold_mail(st(x, "kind"), n("step"), n("left"), n("waiting"), st(x, "reason"));
    let (rc, date) = (vec![to.to_string()], crate::mail_core::rfc_date(unix));
    let mid = format!("hold-{}@anexomail.com", id.replace('-', "")); // the same on every try: sent twice is seen as one
    let m = crate::mail_core::Msg { from, from_name: Some("ANEXOMAIL"), to: &rc, cc: &[], reply_to: None, subject: &subject, text: &text, html: None, message_id: &mid, date: &date, boundary: "ax_hold" };
    Some((from.to_string(), to.to_string(), crate::mail_core::build_message(&m)))
}
async fn hold_round(host: &str, port: u16) {
    let v = match crate::sb_rpc("fair_mail_due299", json!({ "p_limit": 10 })).await {
        Ok(v) => v,
        Err(e) => { if !e.contains("PGRST202") { eprintln!("[startx] the mails about a hold rest: {}", e.chars().take(120).collect::<String>()); } return; }
    };
    for x in v["due"].as_array().cloned().unwrap_or_default() {
        let sent = match hold_bytes(&x, (now_ms() / 1000) as i64) {
            None => false,
            Some((from, to, data)) => {
                let h = host.to_string();
                matches!(tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&h, port, &from, &[to], &data)).await, Ok(Ok(_)))
            }
        };
        if let Err(e) = crate::sb_rpc("fair_mail_mark299", json!({ "p_id": st(&x, "id"), "p_ok": sent })).await { eprintln!("[startx] fair_mail_mark299: {}", e.chars().take(120).collect::<String>()); }
    }
}

pub async fn clock_loop() {
    if crate::env_var("SIGNUP_LOOP") == "off" { eprintln!("[startx] the loop is OFF by SIGNUP_LOOP"); return; }
    let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
    let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
    tokio::spawn(billing_loop(host.clone(), port));
    let (mut told, mut round) = (false, 0u32);
    loop {
        tokio::time::sleep(Duration::from_secs(if round == 0 { 60 } else { 300 })).await;
        if round % 288 == 0 { // once a day
            if let Err(e) = crate::sb_rpc("signup_sweep295", json!({ "p_dry": false })).await { if !told { eprintln!("[startx] the daily cleaning did not run (SQL E295 installed?): {}", e.chars().take(120).collect::<String>()); told = true; } }
            // the closed countries: yesterday's refusals become one line of the system record (SQL E296; a database without it is no fault)
            if let Err(e) = crate::sb_rpc("closed_day296", json!({})).await { if !e.contains("PGRST202") { eprintln!("[startx] closed_day296: {}", e.chars().take(120).collect::<String>()); } }
        }
        if round % 288 == 1 { // once a day: the heads of the agreement record and the refusals of "one person, one account" become a line (SQL E297)
            // keys of visitors who never paid become dummies, old questions and links are forgotten (SQL E298)
            if let Err(e) = crate::sb_rpc("first_day298", json!({})).await { if !e.contains("PGRST202") { eprintln!("[startx] first_day298: {}", e.chars().take(120).collect::<String>()); } }
            soft("onboard_day303", json!({ "p_dry": false })).await; // the two answers go when their visit goes (SQL E303)
            if let Err(e) = crate::sb_rpc("one_day297", json!({})).await { if !e.contains("PGRST202") { eprintln!("[startx] one_day297: {}", e.chars().take(120).collect::<String>()); } }
        }
        hold_round(&host, port).await; // nobody is forgotten in a hold (SQL E299)
        round = round.wrapping_add(1);
        let Ok(v) = crate::sb_rpc("signup_welcome_due295", json!({ "p_limit": 20 })).await else { continue };
        let from = st(&v, "from").to_string();
        for x in v.get("due").and_then(|d| d.as_array()).cloned().unwrap_or_default() {
            let r = match welcome_bytes(&from, &x, (now_ms() / 1000) as i64) {
                None => Err("the address has a wrong form".to_string()),
                Some((to, data)) => {
                    let (h, f) = (host.clone(), from.clone());
                    match tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&h, port, &f, &[to], &data)).await { Ok(Ok(_)) => Ok(()), Ok(Err(e)) => Err(e.chars().take(200).collect::<String>()), Err(_) => Err("the send stopped".into()) }
                }
            };
            let b = json!({ "p_user": st(&x, "user_id"), "p_ok": r.is_ok(), "p_note": r.err() });
            for w in [0u64, 2, 10, 30] { tokio::time::sleep(Duration::from_secs(w)).await; if crate::sb_rpc("signup_welcome_mark295", b.clone()).await.is_ok() { break; } }
        }
    }
}

#[cfg(test)]
mod startx_tests {
    use super::*;
    const K: &str = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
    #[test]
    fn startx_only_hashes_leave_the_engine() {
        let (a, b) = hashes(&json!({ "key": K })).unwrap();
        assert!(a.len() == 64 && b.len() == 128 && a != K);
        assert!(hashes(&json!({ "key": "x" })).is_none() && hashes(&json!({ "key": 5 })).is_none() && hashes(&json!({})).is_none());
    }
    #[test]
    fn startx_the_two_questions_have_one_shape() {
        assert!(asked(&json!({})).is_none() && asked(&json!({ "onboard": { "way": "trial" } })).is_none() && asked(&json!({ "onboard": "own" })).is_none());
        assert_eq!(asked(&json!({ "onboard": { "way": "later", "domain": "a.com", "people": 20, "plan": "x" } })).unwrap(), json!({ "way": "later", "people": 20 }));
        assert!(asked(&json!({ "onboard": { "way": "own", "domain": "x".repeat(900), "people": -4 } })).unwrap()["domain"].as_str().unwrap().len() == 300);
        for w in ["this_is_not_a_domain", "this_is_a_public_mail_company", "this_is_our_own_name", "this_is_an_example"] { assert!(c::words(w).0 == 422 && c::words(w).1.contains("add it later")); }
    }
    #[test]
    fn startx_a_welcome_goes_to_one_address_only() {
        let x = |to: &str| json!({ "user_id": "3f0d5006-193b-4330-b1b0-d7e710f38c96", "to": to, "person": "Al\r\nBcc: q@y.zz", "company": "C", "label": "Pro" });
        let (to, d) = welcome_bytes("hello@anexomail.com", &x("a@b.co"), 0).unwrap();
        assert!(to == "a@b.co" && !d.split("\r\n\r\n").next().unwrap().contains("Bcc"));
        for bad in ["a@b.co\r\nRCPT TO:<x@y.zz>", "a@b.co,x@y.zz", "", "a b@c.co"] { assert!(welcome_bytes("hello@anexomail.com", &x(bad), 0).is_none(), "{bad}"); }
    }
    #[test]
    fn startx_the_same_checkout_is_given_again_only_for_the_same_plan() {
        shelf().lock().unwrap().insert("k1".into(), Kept { product: "P".into(), email: "e".into(), intent: "i".into(), token: "t".into(), at: now_ms() });
        assert!(kept("k1", "P", "e").is_some() && kept("k1", "Q", "e").is_none() && kept("k1", "P", "f").is_none() && kept("k2", "P", "e").is_none());
    }
}
