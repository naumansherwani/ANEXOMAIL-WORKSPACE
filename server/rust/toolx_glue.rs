// toolx_glue — the company tools (SQL E292, AW-COMPANY-TOOLS, his 29 Dec 2026 10:18 and 10:40 words). Rust PRIMARY, Tokio.
// Road: WebTransport primary, HTTP/3 fallback; answers signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel in the browser.
//   network_block   office networks: before every door of a signed-in person (the installer puts it right after the sign-in is read)
//   sealed fields   AES-256-GCM under a key made from the server's vault key; the seal belongs to one company, one person and one field
//   API keys        shown once, kept as SHA-256; GET /rpc/org.api.read?what=deals reads the company's own rows
//   event_loop      signed calls (HMAC-SHA-512 over time, id and body) to the company's own address; public addresses only, no redirect. ENT_EVENTS=off stops it
//   clock_loop      once a minute ent_tick292, the mail server beat, once an hour the keeping time. ENT_CLOCK=off stops it
use crate::toolx_core as c;
use crate::salesx_glue::{ask, braked, call, fail, net, st};
use axum::{extract::Request, http::{HeaderMap, Method, StatusCode}, middleware::Next, response::IntoResponse};
use base64::{engine::general_purpose::STANDARD as B64, Engine};
use ring::{aead, hkdf, hmac, rand::{SecureRandom, SystemRandom}};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::{collections::HashMap, sync::{Mutex, OnceLock}, time::{Duration, Instant}};

type Resp = axum::response::Response;

pub fn owns(p: &str) -> bool { c::owns_name(p) }
pub fn public_owns(p: &str) -> bool { c::PUBLIC.contains(&p) }
fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
fn ip_of(h: &HeaderMap) -> String { crate::signx_core::client_ip_from_xff(h.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or("")) }
fn random(n: usize) -> Option<Vec<u8>> { let mut b = vec![0u8; n]; SystemRandom::new().fill(&mut b).ok()?; Some(b) }

/* ---- seals */
struct Len32; impl hkdf::KeyType for Len32 { fn len(&self) -> usize { 32 } }
fn seal_key(kind: &str) -> Option<aead::LessSafeKey> {
    let v = crate::attroad_glue::vault_key()?;
    let mut k = [0u8; 32];
    hkdf::Salt::new(hkdf::HKDF_SHA512, b"anexomail company tools 292").extract(&v).expand(&[b"seal v1 ", kind.as_bytes()], Len32).ok()?.fill(&mut k).ok()?;
    aead::UnboundKey::new(&aead::AES_256_GCM, &k).ok().map(aead::LessSafeKey::new)
}
fn seal(kind: &str, place: &str, text: &str) -> Option<String> { seal_with(&seal_key(kind)?, place, text) }
fn open(kind: &str, place: &str, sealed: &str) -> Option<String> { open_with(&seal_key(kind)?, place, sealed) }
fn seal_with(k: &aead::LessSafeKey, place: &str, text: &str) -> Option<String> {
    let n: [u8; 12] = random(12)?.try_into().ok()?;
    let mut b = text.as_bytes().to_vec();
    k.seal_in_place_append_tag(aead::Nonce::assume_unique_for_key(n), aead::Aad::from(place.as_bytes()), &mut b).ok()?;
    Some(B64.encode([&n[..], &b[..]].concat()))
}
fn open_with(k: &aead::LessSafeKey, place: &str, sealed: &str) -> Option<String> {
    let mut b = B64.decode(sealed).ok()?; if b.len() < 28 { return None; }
    let mut t = b.split_off(12); let n: [u8; 12] = b.try_into().ok()?;
    let p = k.open_in_place(aead::Nonce::assume_unique_for_key(n), aead::Aad::from(place.as_bytes()), &mut t).ok()?;
    String::from_utf8(p.to_vec()).ok()
}
fn no_key() -> Resp { fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This part is not ready yet. Please try again in a few minutes.") }

/* ---- office networks */
type Seen = HashMap<[u8; 32], (bool, Instant)>;
fn seen() -> &'static Mutex<Seen> { static S: OnceLock<Mutex<Seen>> = OnceLock::new(); S.get_or_init(Default::default) }
/// Some(answer) = this person's company allows its offices only and this address is not one of them. The answer is remembered for 30 seconds.
pub async fn network_block(proc: &str, token: &str, headers: &HeaderMap) -> Option<Resp> {
    if c::network_free(proc) { return None; }
    let sub = crate::export_core::jwt_sub(token)?; // an unread sign-in opens nothing: every door checks it itself
    let ip = ip_of(headers);
    let key: [u8; 32] = Sha256::digest(format!("{sub}|{ip}").as_bytes()).into();
    let known = seen().lock().unwrap_or_else(|e| e.into_inner()).get(&key).filter(|x| x.1.elapsed() < Duration::from_secs(30)).map(|x| x.0);
    let ok = match known {
        Some(k) => k,
        None => {
            let k = match crate::sb_rpc("ent_net_ok292", json!({ "p_user": sub, "p_ip": ip })).await {
                Ok(v) => v.as_bool() == Some(true),
                Err(e) if e.contains("PGRST202") || e.contains("Could not find the function") || e.contains("22P02") => true, // not installed, or no such person: the door itself refuses
                Err(_) => return Some(fail(StatusCode::SERVICE_UNAVAILABLE, "not_answered", "This could not be done right now. Please try again.")),
            };
            {
                let mut m = seen().lock().unwrap_or_else(|e| e.into_inner());
                if m.len() > 20_000 { m.clear(); }
                m.insert(key, (k, Instant::now()));
            }
            // a refused address stands in the company's own audit record; a fault there never opens the door
            if !k { if let Err(e) = crate::sb_rpc("ent_net_refused292", json!({ "p_user": sub, "p_ip": ip })).await { eprintln!("[toolx] a refused address was not written down: {}", e.chars().take(160).collect::<String>()); } }
            k
        }
    };
    if ok { None } else { Some(fail(StatusCode::FORBIDDEN, "network_not_allowed", "Your company allows sign-in from its own offices only.")) }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value, headers: &HeaderMap) -> Resp {
    let me = match crate::mail_identity(token, st(input, "org_id")).await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, _)) => return fail(s, code, "No company is linked to this account yet."),
    };
    let text = input.to_string();
    if text.len() > 300_000 { return fail(StatusCode::PAYLOAD_TOO_LARGE, "too_long", "This is too long."); }
    if text.contains("\\u0000") { return fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form."); }
    if let Some(d) = c::door(proc) {
        let Some(mut b) = call(d, &me.id, input) else { return fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form.") };
        if proc == "org.brand.get" { b["p"] = json!({}); }
        // amounts this person may not see leave the answer, and a filter or an order by amount would give them away (SQL E292, E294)
        let r = if matches!(proc, "crm.views" | "crm.center" | "crm.search" | "crm.digest" | "crm.reminders") { match crate::crmx_glue::rights(&me.id).await { Ok(r) => Some(r), Err(e) => return e } } else { None };
        let hidden = r.as_ref().is_some_and(|r| r.value_hidden());
        if hidden && proc == "crm.views" && (st(input, "sort") == "value" || input["tests"].as_array().is_some_and(|t| t.iter().any(|x| x["field"] == json!("value")))) { return fail(StatusCode::FORBIDDEN, "field_is_hidden", crate::salesx_core::refusal("field_is_hidden").1); }
        return match ask(d.sql, b).await {
            Ok(mut v) => {
                if let Some(r) = r.filter(|_| hidden) { if proc == "crm.views" { crate::crmx_glue::hide(&mut v["deals"], &r); } else { crate::crmx_glue::hide(&mut v, &r); } }
                crate::ok(v).into_response()
            }
            Err(r) => r,
        };
    }
    match own(proc, &me.id, input, headers).await { Ok(v) => crate::ok(v).into_response(), Err(r) => r }
}

async fn own(proc: &str, uid: &str, input: &Value, headers: &HeaderMap) -> Result<Value, Resp> {
    let bad = || fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form.");
    match proc {
        "org.networks.list" => ask("ent_networks292", json!({ "p_user": uid, "p": {}, "p_ip": ip_of(headers) })).await,
        "org.networks.save" => {
            let Some(n) = input.get("networks").filter(|x| x.is_array()) else { return Err(bad()) };
            let v = ask("ent_networks292", json!({ "p_user": uid, "p": { "networks": n }, "p_ip": ip_of(headers) })).await?;
            seen().lock().unwrap_or_else(|e| e.into_inner()).clear();
            Ok(v)
        }
        "org.api.keys" => ask("ent_api_keys292", json!({ "p_user": uid, "p": {} })).await,
        "org.api.keyStop" => { let id = st(input, "id"); if !crate::salesx_core::uuid_ok(id) { return Err(bad()); } ask("ent_api_keys292", json!({ "p_user": uid, "p": { "stop": id } })).await }
        "org.api.keyMake" => {
            let Some(r) = random(24) else { return Err(no_key()) };
            let k = format!("axk_{}", hex(&r));
            let mut v = ask("ent_api_keys292", json!({ "p_user": uid, "p": { "name": crate::salesx_core::clean(st(input, "name"), 80), "days": input.get("days").and_then(|x| x.as_i64()).unwrap_or(90).to_string(), "key256": hex(&Sha256::digest(k.as_bytes())), "tail": &k[48..] } })).await?;
            v["key"] = json!(k); // shown this one time only
            Ok(v)
        }
        "org.events.list" => ask("ent_events292", json!({ "p_user": uid, "p": {} })).await,
        "org.events.save" => {
            if input.get("delete").is_some() { let id = st(input, "delete"); if !crate::salesx_core::uuid_ok(id) { return Err(bad()); } return ask("ent_events292", json!({ "p_user": uid, "p": { "delete": id } })).await; }
            let url = st(input, "url");
            let Some(h) = c::host_of(url) else { return Err(fail(StatusCode::BAD_REQUEST, "address_not_understood", crate::salesx_core::refusal("address_not_understood").1)) };
            if crate::ics_glue::resolve_public(h).await.is_err() { return Err(fail(StatusCode::BAD_REQUEST, "address_not_reached", "That address is not reachable on the public internet.")); }
            let old = st(input, "id");
            if !old.is_empty() && !crate::salesx_core::uuid_ok(old) { return Err(bad()); }
            let mut p = json!({ "url": url, "kinds": input.get("kinds") });
            if let Some(b) = input.get("is_on").and_then(|x| x.as_bool()) { p["is_on"] = json!(b); }
            if !old.is_empty() { p["id"] = json!(old); return ask("ent_events292", json!({ "p_user": uid, "p": p })).await; }
            let Some(r) = random(32) else { return Err(no_key()) };
            let secret = format!("axs_{}", hex(&r));
            let Some(s) = seal("event", &c::seal_place("event", url, "", ""), &secret) else { return Err(no_key()) };
            p["sealed"] = json!(s);
            let mut v = ask("ent_events292", json!({ "p_user": uid, "p": p })).await?;
            v["secret"] = json!(secret); // shown this one time only
            Ok(v)
        }
        "crm.sealed.set" => {
            let (e, f, t) = (st(input, "email"), st(input, "field"), st(input, "value"));
            if t.len() > 4000 { return Err(fail(StatusCode::PAYLOAD_TOO_LARGE, "too_long", "This is too long.")); }
            let w = ask("ent_sealed_set292", json!({ "p_user": uid, "p_email": e, "p_field": f, "p_sealed": null })).await?;
            let s = if t.is_empty() { String::new() } else { match seal("field", &c::seal_place("field", st(&w, "org_id"), st(&w, "email"), st(&w, "field")), t) { Some(s) => s, None => return Err(no_key()) } };
            ask("ent_sealed_set292", json!({ "p_user": uid, "p_email": st(&w, "email"), "p_field": st(&w, "field"), "p_sealed": s })).await
        }
        "crm.sealed.get" => {
            let v = ask("ent_sealed_get292", json!({ "p_user": uid, "p_email": st(input, "email") })).await?;
            let Some(k) = seal_key("field") else { return Err(no_key()) };
            let (o, e) = (st(&v, "org_id").to_string(), st(&v, "email").to_string());
            let f: Vec<Value> = v["fields"].as_array().cloned().unwrap_or_default().iter().map(|x| {
                let t = open_with(&k, &c::seal_place("field", &o, &e, st(x, "field")), st(x, "sealed"));
                json!({ "field": x["field"], "value": t, "opened": t.is_some(), "by": x["by"], "at": x["at"] })
            }).collect();
            Ok(json!({ "ok": true, "email": e, "fields": f }))
        }
        "crm.export" => {
            let what = st(input, "what").to_string();
            if braked(&format!("exp:{uid}"), 400, 3600) { return Err(fail(StatusCode::TOO_MANY_REQUESTS, "please_wait", "Please wait a little and try again.")); }
            let after = input.get("after").and_then(|x| x.as_str()).filter(|s| crate::salesx_core::uuid_ok(s));
            let v = ask("ent_export292", json!({ "p_user": uid, "p_what": what, "p_after": after })).await?;
            let mut v = v;
            if what == "deals" { let r = crate::crmx_glue::rights(uid).await?; if r.value_hidden() { crate::crmx_glue::hide(&mut v["rows"], &r); } }
            let rows = v["rows"].as_array().cloned().unwrap_or_default();
            let mut cols: Vec<String> = match what.as_str() { "contacts" => vec!["id", "name", "email", "title", "company", "tags", "last_contact_at", "created_at"], "deals" => vec!["id", "title", "company", "email", "stage", "value", "currency", "probability", "owner", "next_step", "next_step_due", "custom", "pipeline_id", "created_at", "updated_at"], "leads" => vec!["id", "email", "name", "company", "source", "score", "owner", "state", "custom", "created_at"], _ => vec!["id", "kind", "who", "subject", "email", "deal_id", "at"] }.into_iter().map(String::from).collect();
            if let Some(o) = rows.first().and_then(|r| r.as_object()) { cols.retain(|k| o.contains_key(k)); } // a hidden field leaves the heading too
            let cell = |x: &Value| match x { Value::Null => String::new(), Value::String(s) => c::csv_cell(s), Value::Array(a) => c::csv_cell(&a.iter().filter_map(|y| y.as_str()).collect::<Vec<_>>().join("; ")), o => c::csv_cell(&o.to_string()) };
            let mut t = if after.is_none() { format!("{}\r\n", cols.join(",")) } else { String::new() };
            for r in &rows { t += &cols.iter().map(|k| cell(&r[k.as_str()])).collect::<Vec<_>>().join(","); t += "\r\n"; }
            Ok(json!({ "ok": true, "csv": t, "rows": rows.len(), "next": v["next"] }))
        }
        _ => Err(fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc")),
    }
}

/// The logo and colour on the customer's own page: only the long secret of the link.
pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    if braked(&format!("pub:{}", net(headers)), 120, 600) { return fail(StatusCode::TOO_MANY_REQUESTS, "please_wait", "Please wait a little and try again."); }
    let t = st(input, "token");
    if proc != "crm.portal.brand" || !crate::salesx_core::token_ok(t) { return fail(StatusCode::GONE, "link_ended", crate::salesx_core::refusal("link_ended").1); }
    match crate::sb_rpc("ent_brand_of292", json!({ "p_token": t })).await { Ok(v) => crate::ok(json!({ "ok": true, "brand": v })).into_response(), Err(_) => crate::ok(json!({ "ok": true, "brand": null })).into_response() }
}

/// GET /rpc/org.api.read?what=deals&after=<id>&limit=100 with "Authorization: Bearer axk_...". Reading only.
pub async fn mw(req: Request, next: Next) -> Resp {
    if req.uri().path() != "/rpc/org.api.read" { return next.run(req).await; }
    if req.method() != Method::GET { return fail(StatusCode::METHOD_NOT_ALLOWED, "only_reading", "This address can only be read."); }
    let h = req.headers();
    if braked(&format!("api:{}", net(h)), 600, 300) { return fail(StatusCode::TOO_MANY_REQUESTS, "please_wait", "Please wait a little and try again."); }
    let k = h.get("authorization").and_then(|v| v.to_str().ok()).and_then(|v| v.strip_prefix("Bearer ")).unwrap_or("");
    if !c::key_ok(k) { return fail(StatusCode::UNAUTHORIZED, "key_not_known", "This key is not known."); }
    let q = crate::salesx_core::form_values(req.uri().query().unwrap_or(""));
    let of = |n: &str| q.iter().find(|x| x.0 == n).map(|x| x.1.clone()).unwrap_or_default();
    let after = Some(of("after")).filter(|s| crate::salesx_core::uuid_ok(s));
    match ask("ent_api_read292", json!({ "p_key256": hex(&Sha256::digest(k.as_bytes())), "p_ip": ip_of(h), "p_what": crate::salesx_core::clean(&of("what"), 20), "p_after": after, "p_limit": of("limit").parse::<i64>().unwrap_or(100).clamp(1, 500) })).await {
        Ok(v) => ([("cache-control", "no-store"), ("x-content-type-options", "nosniff")], axum::Json(v)).into_response(),
        Err(r) => r,
    }
}

/* ---- the clocks */
fn off(k: &str) -> bool { std::env::var(k).map(|v| v == "off").unwrap_or(false) }
fn now() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }
pub async fn clock_loop() {
    if off("ENT_CLOCK") { eprintln!("[toolx] the clock is OFF by ENT_CLOCK"); return; }
    let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
    let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
    let mut t = tokio::time::interval(Duration::from_secs(60));
    t.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let (mut told, mut n) = (false, 0u64);
    loop {
        t.tick().await;
        // the mail server is alive when it opens its door and says 220
        let alive = tokio::time::timeout(Duration::from_secs(5), async { use tokio::io::AsyncReadExt; let mut s = tokio::net::TcpStream::connect((host.as_str(), port)).await.ok()?; let mut b = [0u8; 3]; s.read_exact(&mut b).await.ok()?; Some(&b == b"220") }).await.ok().flatten() == Some(true);
        if alive { let _ = crate::sb_rpc("ent_beat292", json!({ "p_parts": ["mail"] })).await; }
        match crate::sb_rpc("ent_tick292", json!({})).await {
            Ok(v) => { told = false; if v["skipped"].as_i64().unwrap_or(0) > 0 { eprintln!("[toolx] clock: {v}"); } }
            Err(e) => if !told { eprintln!("[toolx] the clock round failed (SQL E292 installed?): {}", e.chars().take(160).collect::<String>()); told = true; }
        }
        n += 1;
        if n % 60 == 10 { if let Ok(v) = crate::sb_rpc("ent_keep_sweep292", json!({ "p_org": null, "p_apply": true })).await { if v["moved"].as_i64().unwrap_or(0) > 0 { eprintln!("[toolx] keeping time: {v}"); } } }
    }
}
pub async fn event_loop() {
    if off("ENT_EVENTS") { eprintln!("[toolx] event calls are OFF by ENT_EVENTS"); return; }
    loop {
        let got = crate::sb_rpc("ent_event_take292", json!({ "p_limit": 20 })).await.ok().and_then(|v| v.as_array().cloned()).unwrap_or_default();
        if got.is_empty() { tokio::time::sleep(Duration::from_secs(10)).await; continue; }
        // one slow address never holds up another company
        let mut set = tokio::task::JoinSet::new();
        for x in got { set.spawn(async move {
            let r = send_event(&x).await;
            let b = json!({ "p_id": st(&x, "id"), "p_ok": r.is_ok(), "p_error": r.err() });
            for w in [0u64, 2, 10] { tokio::time::sleep(Duration::from_secs(w)).await; if crate::sb_rpc("ent_event_done292", b.clone()).await.is_ok() { break; } }
        }); }
        while set.join_next().await.is_some() {}
    }
}
fn signature(secret: &str, unix: i64, id: &str, body: &str) -> String { hex(hmac::sign(&hmac::Key::new(hmac::HMAC_SHA512, secret.as_bytes()), c::signed_text(unix, id, body).as_bytes()).as_ref()) }
async fn send_event(x: &Value) -> Result<(), String> {
    let url = st(x, "url");
    let host = c::host_of(url).ok_or("the address has the wrong form")?;
    let secret = open("event", &c::seal_place("event", url, "", ""), st(x, "sealed")).ok_or("the secret could not be opened, please save the address again")?;
    let addr = crate::ics_glue::resolve_public(host).await.map_err(|_| "the address is not on the public internet")?; // asked again at every call and pinned
    let (id, unix) = (st(x, "id"), now());
    let body = json!({ "id": id, "kind": x["kind"], "at": x["at"], "data": x["body"] }).to_string();
    let cl = reqwest::Client::builder().no_proxy().redirect(reqwest::redirect::Policy::none()).timeout(Duration::from_secs(10)).user_agent("ANEXOMAIL-Events/1").resolve(host, addr).build().map_err(|_| "no connection")?;
    let r = cl.post(url).header("content-type", "application/json").header("x-anexomail-id", id).header("x-anexomail-time", unix.to_string()).header("x-anexomail-signature", format!("sha512={}", signature(&secret, unix, id, &body))).body(body).send().await.map_err(|e| if e.is_timeout() { "no answer in 10 seconds" } else { "no connection" })?;
    if r.status().is_success() { Ok(()) } else { Err(format!("the address answered {}", r.status().as_u16())) }
}

#[cfg(test)]
mod toolx_tests {
    use super::*;
    #[test]
    fn a_seal_opens_only_in_its_own_place() {
        let k = aead::LessSafeKey::new(aead::UnboundKey::new(&aead::AES_256_GCM, &[7u8; 32]).unwrap());
        let p = c::seal_place("field", "org", "a@b.co", "passport");
        let s = seal_with(&k, &p, "AB 123 é").unwrap();
        assert_eq!(open_with(&k, &p, &s).as_deref(), Some("AB 123 é"));
        assert!(!s.contains("123") && s != seal_with(&k, &p, "AB 123 é").unwrap());
        for q in [c::seal_place("field", "org2", "a@b.co", "passport"), c::seal_place("field", "org", "a@b.co", "tax"), c::seal_place("event", "org", "a@b.co", "passport")] { assert!(open_with(&k, &q, &s).is_none()); }
        assert!(open_with(&k, &p, "").is_none() && open_with(&k, &p, "AAAA").is_none());
    }
    #[test]
    fn a_changed_call_has_another_signature() {
        let a = signature("s", 1, "i", "{}");
        assert_eq!(a.len(), 128);
        assert!(a != signature("s", 2, "i", "{}") && a != signature("s", 1, "j", "{}") && a != signature("s", 1, "i", "{ }") && a != signature("t", 1, "i", "{}"));
    }
    #[test]
    fn a_hidden_field_leaves_every_answer() {
        let r = crate::crmx_glue::Rights { pipes: vec!["p2".into()], deal: vec!["value".into(), "custom.margin".into()], lead: vec!["custom.tax".into()], of_pipes: json!({ "f1": ["p9"] }) };
        let mut v = json!({ "pipeline": { "id": "p1", "is_default": true }, "pipelines": [{ "id": "p1", "is_default": true }, { "id": "p2", "is_default": false }], "fields": [{ "id": "f1", "key": "a" }, { "id": "f2", "key": "margin" }, { "id": "f3", "key": "b" }],
            "deals": [{ "stage": "new", "value": 5, "pipeline_value": 7, "pipeline_id": "p1", "custom": { "margin": 1, "b": 2 } }, { "stage": "new", "pipeline_id": "p2", "title": "other team" }], "leads": [{ "state": "new", "score": 4, "custom": { "tax": 1, "margin": 3 } }], "open": { "weighted": 9, "open_value": 3, "count": 1 } });
        crate::crmx_glue::hide(&mut v, &r);
        assert_eq!(v, json!({ "pipeline": { "id": "p1", "is_default": true }, "pipelines": [{ "id": "p1", "is_default": true }], "fields": [{ "id": "f3", "key": "b" }], "deals": [{ "stage": "new", "pipeline_id": "p1", "custom": { "b": 2 } }], "leads": [{ "state": "new", "score": 4, "custom": { "margin": 3 } }], "open": { "count": 1 } }));
    }
}
