// salesx_glue — the sales doors of the CRM (SQL E291, AW-CRM-SALES, his 29 Dec 2026 10:02 and 10:18 words). Rust PRIMARY, Tokio.
// Road: WebTransport primary, HTTP/3 fallback; crm.* answers are signed Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel in the browser.
//   doors of a person   the table in salesx_core (the person comes from the sign-in, the company and the package are decided in SQL)
//   doors of a customer crm.portal.open, crm.portal.ticket, crm.quote.sign, crm.visit, crm.mail.stop (only the long secret of the link; a brake per network)
//   GET/POST /rpc/crm.mail.stop (RFC 8058 one click) and /rpc/crm.form.page (a form a company puts on its own website)
//   clock_loop          once a minute crm_tick291 (rules, waiting too long, repeating invoices, Monday report); CRM_CLOCK=off stops it
//   mail_loop           takes waiting mails under a lease and hands them to the LOCAL mail server; CRM_MAIL=off stops it
use crate::salesx_core::{self as c, K};
use axum::{extract::Request, http::{HeaderMap, Method, StatusCode}, middleware::Next, response::IntoResponse};
use serde_json::{json, Map, Value};
use std::{collections::HashMap, sync::{Mutex, OnceLock}, time::{Duration, Instant}};

type Resp = axum::response::Response;

pub fn owns(p: &str) -> bool { c::owns_name(p) }
pub fn public_owns(p: &str) -> bool { c::PUBLIC.contains(&p) }

pub(crate) fn fail(s: StatusCode, code: &str, msg: &str) -> Resp { crate::err(s, code, msg).into_response() }
pub(crate) fn st<'a>(v: &'a Value, k: &str) -> &'a str { v.get(k).and_then(|x| x.as_str()).unwrap_or("") }

/// One database door. The words of the database never leave the engine; an unknown refusal becomes one plain sentence.
pub(crate) async fn ask(func: &str, body: Value) -> Result<Value, Resp> {
    let v = match crate::sb_rpc(func, body).await {
        Ok(v) => v,
        Err(e) if e.contains("PGRST202") || e.contains("Could not find the function") => return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This part is not ready yet. Please try again in a few minutes.")),
        // a value of the wrong kind (number, date, yes or no) is the caller's matter, not a fault of ours
        Err(e) if ["22P02", "22003", "22007", "22008", "22P05", "22023", "2201", "22000", "23502", "23514"].iter().any(|x| e.contains(&format!("\"code\":\"{x}"))) => return Err(fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form.")),
        Err(e) => {
            eprintln!("[salesx] {func}: {}", e.chars().take(200).collect::<String>());
            return Err(fail(StatusCode::BAD_GATEWAY, "not_answered", "This could not be done right now. Please try again."));
        }
    };
    if v.get("ok").and_then(|x| x.as_bool()) == Some(true) { return Ok(v); }
    let why = st(&v, "error");
    let code: String = why.chars().filter(|x| x.is_ascii_lowercase() || x.is_ascii_digit() || *x == '_').take(60).collect();
    let (s, w) = c::refusal(why);
    Err(fail(StatusCode::from_u16(s).unwrap_or(StatusCode::BAD_REQUEST), if code.is_empty() { "refused" } else { &code }, w))
}

/// One value as the database function wants it. None = the shape is wrong and nothing is asked.
fn value(input: &Value, key: &str, k: K) -> Option<Value> {
    let v = input.get(key).filter(|v| !v.is_null());
    match k {
        K::Body => { let mut o = input.as_object()?.clone(); o.remove("org_id"); Some(Value::Object(o)) }
        K::Yes => { let id = st(input, "id"); if c::uuid_ok(id) { Some(json!({ "id": id, "delete": true })) } else { None } }
        _ if v.is_none() => Some(Value::Null),
        K::Uuid => v?.as_str().filter(|s| c::uuid_ok(s)).map(|s| json!(s)),
        K::Text(n) => v?.as_str().filter(|s| s.chars().count() <= n).map(|s| json!(c::clean(s, n))),
        K::Int => v?.as_i64().filter(|n| (-1_000_000_000..=1_000_000_000).contains(n)).map(|n| json!(n)),
        K::Bool => v?.as_bool().map(|b| json!(b)),
        K::Obj => v.filter(|x| x.is_object()).cloned(),
        K::Arr => v.filter(|x| x.as_array().is_some_and(|a| a.len() <= 500)).cloned(),
        K::Uuids => { let a = v?.as_array()?; if a.len() <= 500 && a.iter().all(|x| x.as_str().is_some_and(c::uuid_ok)) { v.cloned() } else { None } }
        K::Texts => { let a = v?.as_array()?; if a.len() <= 500 { a.iter().map(|x| x.as_str().filter(|s| s.len() <= 254).map(|s| json!(c::clean(s, 254)))).collect::<Option<Vec<_>>>().map(Value::Array) } else { None } }
        K::Time => v?.as_str().filter(|s| c::time_ok(s)).map(|s| json!(s)),
    }
}

pub(crate) fn call(d: &c::Door, uid: &str, input: &Value) -> Option<Value> {
    let mut m = Map::new();
    for (p, key, k) in d.args { m.insert(p.to_string(), value(input, key, *k)?); }
    if d.name == "crm.score.rules" { m.insert("p_rules".into(), Value::Null); }
    if matches!(d.name, "crm.reports.list") { m.insert("p_run".into(), Value::Null); m.insert("p_def".into(), Value::Null); }
    // a missing yes or no is a no
    for (p, _, k) in d.args { if *k == K::Bool && m.get(*p).is_some_and(|x| x.is_null()) && d.name != "crm.consent.set" { m.insert(p.to_string(), json!(false)); } }
    m.insert("p_user".into(), json!(uid));
    Some(Value::Object(m))
}

/// Does a list or a rule look at the amount of a deal?
fn by_amount(v: &Value) -> bool {
    match v { Value::Object(o) => o.get("field") == Some(&json!("value")) || o.values().any(by_amount), Value::Array(a) => a.iter().any(by_amount), _ => false }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let me = match crate::mail_identity(token, st(input, "org_id")).await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, _)) => return fail(s, code, "No company is linked to this account yet."),
    };
    if input.to_string().len() > 300_000 { return fail(StatusCode::PAYLOAD_TOO_LARGE, "too_long", "This is too long."); }
    if input.to_string().contains("\\u0000") { return fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form."); }
    if proc == c::COMPANY { return company(&me.id, input).await; }
    let Some(d) = c::door(proc) else { return fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc") };
    if proc.starts_with("crm.report") || proc == "crm.renewals" {
        match crate::crmx_glue::rights(&me.id).await { Ok(r) if r.value_hidden() => return fail(StatusCode::FORBIDDEN, "field_is_hidden", c::refusal("field_is_hidden").1), Ok(_) => {}, Err(r) => return r }
    }
    // amounts this person may not see: a list or a rule by amount would give them away, and the story of a client tells a deal without its amount (SQL E292, E294)
    let hidden = if matches!(proc, "crm.timeline.all" | "crm.segments.people" | "crm.segments.save" | "crm.rules.save" | "crm.hygiene") { match crate::crmx_glue::rights(&me.id).await { Ok(r) => Some(r).filter(|r| r.value_hidden()), Err(r) => return r } } else { None };
    if hidden.is_some() && proc.ends_with(".save") && by_amount(input) { return fail(StatusCode::FORBIDDEN, "field_is_hidden", c::refusal("field_is_hidden").1); }
    let Some(b) = call(d, &me.id, input) else { return fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form.") };
    match ask(d.sql, b).await {
        Ok(mut v) => {
            if let Some(r) = &hidden {
                crate::crmx_glue::hide(&mut v, r);
                for x in v["timeline"].as_array_mut().into_iter().flatten().filter(|x| x["kind"] == json!("deal")) {
                    for y in x.as_object_mut().into_iter().flat_map(|o| o.values_mut()) { if let Some(s) = y.as_str() { *y = json!(crate::crmset_core::without_amount(s)); } }
                }
            }
            if proc == "crm.form.embed" {
                let (slug, name) = (st(&v, "slug").to_string(), st(&v, "name").to_string());
                if !c::slug_ok(&slug) { return fail(StatusCode::NOT_FOUND, "not_found", "Not found."); }
                v["code"] = json!(c::embed_code(&slug, &name));
            }
            crate::ok(v).into_response()
        }
        Err(r) => r,
    }
}

/* ---- the company's own website: only a company the person already has a contact of, only https, only a public address, small, no second guess */
async fn company(uid: &str, input: &Value) -> Resp {
    let d = c::clean(st(input, "domain"), 253).to_lowercase();
    if c::shared_mail(&d) { return crate::ok(json!({ "ok": true, "domain": d, "personal": true, "details": null })).into_response(); }
    let first = match ask("crm_company_details291", json!({ "p_user": uid, "p_domain": d, "p_found": null })).await { Ok(v) => v, Err(r) => return r };
    if first.get("fresh").and_then(|x| x.as_bool()) == Some(true) && input.get("again").and_then(|x| x.as_bool()) != Some(true) { return crate::ok(first).into_response(); }
    if braked(&format!("site:{uid}"), 20, 3600) { return fail(StatusCode::TOO_MANY_REQUESTS, "please_wait", "Please wait a little and try again."); }
    let Some((url, text)) = read_site(&d).await else { return fail(StatusCode::BAD_GATEWAY, "site_not_read", "The website of this company could not be read.") };
    let g = c::read_page(&text);
    match ask("crm_company_details291", json!({ "p_user": uid, "p_domain": d, "p_found": { "title": g.title, "about": g.about, "phone": g.phone, "place": g.place, "name": g.name, "industry": g.industry, "size": g.size, "url": url } })).await { Ok(v) => crate::ok(v).into_response(), Err(r) => r }
}
async fn read_site(d: &str) -> Option<(String, String)> {
    let mut host = d.to_string();
    for _ in 0..3 {
        // every hop is resolved here, refused when any address is private, and the connection is pinned to that address
        let addr = crate::ics_glue::resolve_public(&host).await.ok()?;
        let url = format!("https://{host}/");
        let cl = reqwest::Client::builder().no_proxy().redirect(reqwest::redirect::Policy::none()).timeout(Duration::from_secs(8)).user_agent("ANEXOMAIL-Contacts/1 (+https://anexomail.com)").resolve(&host, addr).build().ok()?;
        let mut r = cl.get(&url).header("accept", "text/html").send().await.ok()?;
        if r.status().is_redirection() {
            // only the same company (with or without a name in front) and only https; the path is dropped
            let l = r.headers().get("location")?.to_str().ok()?.strip_prefix("https://")?.split(['/', '?', '#']).next()?.to_ascii_lowercase();
            if l == host || l.contains([':', '@']) || !(l == d || l.ends_with(&format!(".{d}"))) { return None; }
            host = l; continue;
        }
        if !r.status().is_success() || !r.headers().get("content-type").and_then(|v| v.to_str().ok()).unwrap_or("").to_ascii_lowercase().starts_with("text/html") { return None; }
        let mut b: Vec<u8> = vec![];
        while let Ok(Some(x)) = r.chunk().await { b.extend_from_slice(&x); if b.len() > 512 * 1024 { b.truncate(512 * 1024); break; } }
        return Some((url, String::from_utf8_lossy(&b).into_owned()));
    }
    None
}

/* ---- the customer side: no sign-in */
/// True when this key already asked `most` times in `secs`. A broken lock keeps counting; a flood of new keys frees nobody who is still held.
pub(crate) fn braked(key: &str, most: u32, secs: u64) -> bool {
    static B: OnceLock<Mutex<HashMap<String, (u32, Instant)>>> = OnceLock::new();
    let mut m = B.get_or_init(Default::default).lock().unwrap_or_else(|e| e.into_inner());
    let now = Instant::now();
    if m.len() > 20_000 { m.retain(|_, v| v.1 > now); if m.len() > 50_000 && !m.contains_key(key) { return true; } }
    let e = m.entry(key.to_string()).or_insert((0, now + Duration::from_secs(secs)));
    if e.1 <= now { *e = (0, now + Duration::from_secs(secs)); }
    e.0 += 1;
    e.0 > most
}
pub(crate) fn net(h: &HeaderMap) -> String { let s = crate::signx_core::client_ip_from_xff(h.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or("")); crate::signx_core::net_key(&s) }

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    if braked(&format!("pub:{}", net(headers)), 120, 600) { return fail(StatusCode::TOO_MANY_REQUESTS, "please_wait", "Please wait a little and try again."); }
    let t = st(input, "token");
    if !c::token_ok(t) { return fail(StatusCode::GONE, "link_ended", c::refusal("link_ended").1); }
    if input.to_string().len() > 20_000 { return fail(StatusCode::PAYLOAD_TOO_LARGE, "too_long", "This is too long."); }
    if input.to_string().contains("\\u0000") { return fail(StatusCode::BAD_REQUEST, "bad_request", "Something in this request has the wrong form."); }
    let id = || { let i = st(input, "id"); if c::uuid_ok(i) { json!(i) } else { Value::Null } };
    let r = match proc {
        "crm.portal.open" => ask("crm_portal_open291", json!({ "p_token": t })).await,
        "crm.portal.ticket" => ask("crm_portal_ticket291", json!({ "p_token": t, "p_id": id(), "p_subject": c::clean(st(input, "subject"), 200), "p_body": st(input, "body") })).await,
        "crm.quote.sign" => match input.get("yes").and_then(|x| x.as_bool()) {
            Some(y) => ask("crm_quote_sign291", json!({ "p_token": t, "p_id": id(), "p_yes": y, "p_name": c::clean(st(input, "name"), 120), "p_text256": st(input, "text256") })).await,
            None => return fail(StatusCode::BAD_REQUEST, "bad_request", "Please say yes or no."), // a missing answer is never a no
        },
        "crm.visit" => ask("crm_visit291", json!({ "p_token": t, "p_page": st(input, "page") })).await.map(|_| json!({ "ok": true })), // what it started is the company's matter
        "crm.mail.stop" => ask("crm_stop291", json!({ "p_token": t })).await,
        _ => return fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    };
    match r { Ok(v) => crate::ok(v).into_response(), Err(r) => r }
}

fn show(s: StatusCode, title: &str, inner: &str, framed: bool) -> Resp {
    let csp = format!("default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; base-uri 'none'; frame-ancestors {}", if framed { "*" } else { "'none'" });
    (s, [("content-type", "text/html; charset=utf-8".to_string()), ("content-security-policy", csp), ("cache-control", "no-store".into()), ("referrer-policy", "no-referrer".into()), ("x-content-type-options", "nosniff".into())], c::page(title, inner)).into_response()
}

/// The two plain pages of this file. Everything else goes on.
pub async fn mw(req: Request, next: Next) -> Resp {
    let (path, get) = (req.uri().path().to_string(), req.method() == Method::GET);
    let html = req.headers().get("content-type").and_then(|v| v.to_str().ok()).unwrap_or("").starts_with("application/x-www-form-urlencoded");
    let post = req.method() == Method::POST;
    let stop = path == "/rpc/crm.mail.stop" && (get || (post && (html || req.uri().query().is_some())));
    if !stop && !(path == "/rpc/crm.form.page" && (get || post)) { return next.run(req).await; }
    if braked(&format!("page:{}", net(req.headers())), 120, 600) { return show(StatusCode::TOO_MANY_REQUESTS, "Please wait a little and try again.", "", !stop); }
    let q = c::form_values(req.uri().query().unwrap_or(""));
    let of = |l: &[(String, String)], k: &str| l.iter().find(|x| x.0 == k).map(|x| x.1.clone()).unwrap_or_default();
    if stop {
        let t = of(&q, "t");
        if !c::token_ok(&t) { return show(StatusCode::GONE, "This link has ended.", "", false); }
        // a mail scanner opens every link, so opening alone stops nothing; the button or the mail program's one click does
        if get { return show(StatusCode::OK, "Stop these mails?", &format!("<p>You will not get such mails from this company any more.</p><form method=\"post\" action=\"/rpc/crm.mail.stop?t={t}\"><button>Yes, stop them</button></form>"), false); }
        return match ask("crm_stop291", json!({ "p_token": t })).await { Ok(_) => show(StatusCode::OK, "Done. You will not get these mails any more.", "", false), Err(r) => show(r.status(), "This link has ended.", "", false) };
    }
    let slug = of(&q, "f");
    if !c::slug_ok(&slug) { return show(StatusCode::NOT_FOUND, "This form is not available.", "", true); }
    if post {
        let Ok(b) = axum::body::to_bytes(req.into_body(), 32 * 1024).await else { return show(StatusCode::PAYLOAD_TOO_LARGE, "This is too long.", "", true) };
        let v = c::form_values(&String::from_utf8_lossy(&b));
        let data: Map<String, Value> = v.iter().filter(|x| x.0 != "_hp" && x.0 != "_at" && !x.1.is_empty()).map(|x| (x.0.clone(), json!(x.1))).collect();
        let ms = of(&v, "_at").parse::<i64>().map(|a| now_ms() - a).unwrap_or(-1);
        let r = crate::crmx_glue::public("crm.form.submit", &json!({ "slug": slug, "data": data, "hp": of(&v, "_hp"), "ms": ms })).await;
        let (s, w) = match r.status().as_u16() { 200 => (StatusCode::OK, "Thank you. Your message has arrived."), 429 => (r.status(), "Too many messages. Please try again in a few minutes."), 404 => (r.status(), "This form is not available."), 400 => (r.status(), "Please go back and check what you wrote."), _ => (StatusCode::BAD_GATEWAY, "This could not be sent. Please try again.") };
        return show(s, w, "", true);
    }
    let f = match crate::sb_rpc("crm_form_public", json!({ "p_slug": slug })).await { Ok(v) if v["ok"] == json!(true) => v, _ => return show(StatusCode::NOT_FOUND, "This form is not available.", "", true) };
    { let g = slug.clone(); tokio::spawn(async move { let _ = crate::sb_rpc("ent_form_seen292", json!({ "p_slug": g })).await; }); } // SQL E292: how often the form was looked at
    let mut h = format!("<form method=\"post\" action=\"/rpc/crm.form.page?f={slug}\"><input type=\"hidden\" name=\"_at\" value=\"{}\"><div class=\"hp\" aria-hidden=\"true\"><input name=\"_hp\" tabindex=\"-1\" autocomplete=\"off\"></div>", now_ms());
    for x in f["fields"].as_array().cloned().unwrap_or_default() {
        let (k, l, kind) = (c::html(st(&x, "key")), c::html(st(&x, "label")), st(&x, "kind").to_string());
        let need = if x["required"] == json!(true) { " required" } else { "" };
        h += &format!("<label for=\"{k}\">{l}{}</label>", if need.is_empty() { "" } else { " *" });
        h += &match kind.as_str() {
            "textarea" => format!("<textarea id=\"{k}\" name=\"{k}\" rows=\"4\" maxlength=\"500\"{need}></textarea>"),
            "select" => format!("<select id=\"{k}\" name=\"{k}\"{need}><option value=\"\"></option>{}</select>", x["options"].as_array().map(|a| a.iter().filter_map(|o| o.as_str()).map(|o| format!("<option>{}</option>", c::html(o))).collect::<String>()).unwrap_or_default()),
            _ => format!("<input id=\"{k}\" name=\"{k}\" type=\"{}\" maxlength=\"500\"{need}>", match kind.as_str() { "email" => "email", "number" => "number", "date" => "date", _ => "text" }),
        };
    }
    show(StatusCode::OK, st(&f, "name"), &(h + "<button>Send</button></form>"), true)
}
fn now_ms() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0) }

/* ---- the clock and the mail */
fn off(k: &str) -> bool { std::env::var(k).map(|v| v == "off").unwrap_or(false) }
pub async fn clock_loop() {
    if off("CRM_CLOCK") { eprintln!("[salesx] the clock is OFF by CRM_CLOCK"); return; }
    let mut t = tokio::time::interval(Duration::from_secs(60));
    t.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let mut told = false;
    loop {
        t.tick().await;
        match crate::sb_rpc("crm_tick291", json!({})).await {
            Ok(v) => { told = false; if v.get("skipped").and_then(|x| x.as_i64()).unwrap_or(0) > 0 { eprintln!("[salesx] clock: {v}"); } }
            Err(e) => if !told { eprintln!("[salesx] the clock round failed (SQL E291 installed?): {}", e.chars().take(160).collect::<String>()); told = true; }
        }
    }
}
/// One waiting mail as the bytes the local mail server gets. None = something in it could break the mail, so it never leaves.
pub fn mail_bytes(x: &Value, unix: i64) -> Option<(String, String, String)> {
    let (from, to, id) = (st(x, "sender"), st(x, "to"), st(x, "id"));
    if !crate::mail_core::valid_addr(from) || !crate::mail_core::valid_addr(to) || !c::uuid_ok(id) || format!("{from}{to}").chars().any(|z| z.is_control() || z.is_whitespace() || matches!(z, '<' | '>' | ',' | ';' | '"')) { return None; }
    let text = c::mail_text(st(x, "body"), st(x, "link"), st(x, "stop"))?;
    let (name, subject) = (c::clean(st(x, "name"), 100), c::clean(st(x, "subject"), 200));
    // 31 Dec 2026 (his 06:22 photo: the mail came as a bare address and landed in spam): a mail with no sender name looks automated,
    // so when the member has no name yet the name is made from the address itself ("business.max.test" -> "Business Max Test")
    let name = if name.trim().is_empty() { c::name_from_address(from) } else { name };
    let rc = vec![to.to_string()];
    let mid = format!("crm-{}@{}", id.replace('-', ""), from.rsplit('@').next()?); // the same id on every try: a mail sent twice is seen as one
    let date = crate::mail_core::rfc_date(unix);
    let m = crate::mail_core::Msg { from, from_name: Some(&name), to: &rc, cc: &[], reply_to: None, subject: &subject, text: &text, html: None, message_id: &mid, date: &date, boundary: "ax_crm" };
    Some((from.to_string(), to.to_string(), format!("{}{}", c::stop_headers(st(x, "stop")), crate::mail_core::build_message(&m))))
}
pub async fn mail_loop() {
    if off("CRM_MAIL") { eprintln!("[salesx] sending is OFF by CRM_MAIL"); return; }
    let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
    let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
    loop {
        let got = crate::sb_rpc("crm_out_take291", json!({ "p_limit": 10 })).await.ok().and_then(|v| v.as_array().cloned()).unwrap_or_default();
        if got.is_empty() { tokio::time::sleep(Duration::from_secs(15)).await; continue; }
        for x in got {
            let r = match mail_bytes(&x, now_ms() / 1000) {
                None => Err("this mail has the wrong form".to_string()),
                Some((from, to, data)) => {
                    let h = host.clone();
                    match tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&h, port, &from, &[to], &data)).await { Ok(Ok(_)) => Ok(()), Ok(Err(e)) => Err(e.chars().take(200).collect()), Err(_) => Err("the send stopped".into()) }
                }
            };
            let b = json!({ "p_id": st(&x, "id"), "p_ok": r.is_ok(), "p_error": r.err() });
            // the answer is written again when the database was away for a moment, so a sent mail is not sent twice
            for w in [0u64, 2, 10, 30] { tokio::time::sleep(Duration::from_secs(w)).await; if crate::sb_rpc("crm_out_done291", b.clone()).await.is_ok() { break; } }
            tokio::time::sleep(Duration::from_millis(300)).await;
        }
    }
}

#[cfg(test)]
mod salesx_tests {
    use super::*;
    const T: &str = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
    const I: &str = "3f0d5006-193b-4330-b1b0-d7e710f38c96";
    #[test]
    fn the_person_is_never_taken_from_the_call() {
        for d in c::DOORS {
            let b = call(d, "me", &json!({ "p_user": "other", "user_id": "other", "id": I, "org_id": "x" })).unwrap();
            assert_eq!(b["p_user"], json!("me"), "{}", d.name);
            assert!(b.get("p").and_then(|p| p.get("org_id")).is_none());
        }
        assert!(call(c::door("crm.quotes.send").unwrap(), "me", &json!({ "id": "x' or 1" })).is_none());
        assert!(call(c::door("crm.timeline.all").unwrap(), "me", &json!({ "before": "now()" })).is_none());
        assert!(call(c::door("crm.rules.delete").unwrap(), "me", &json!({})).is_none(), "a delete without a name of what is never asked");
    }
    #[test]
    fn no_line_can_be_put_into_the_head_of_a_mail() {
        let m = |s: &str, t: &str, n: &str, j: &str, st: &str| mail_bytes(&json!({ "id": I, "sender": s, "to": t, "name": n, "subject": j, "body": "hi\r\n.\r\nMAIL FROM", "stop": st }), 0);
        assert!(m("a@b.co\r\nRCPT TO:<x@y.z>", "c@d.co", "", "", "").is_none() && m("a@b.co", "c@d.co>,x@y.zz", "", "", "").is_none());
        let (_, _, d) = m("a@b.co", "c@d.co", "Al\r\nBcc: x@y.zz", "S\r\nBcc: x@y.zz", T).unwrap();
        let head = d.split("\r\n\r\n").next().unwrap();
        assert!(!head.lines().any(|l| l.starts_with("Bcc")) && head.contains("List-Unsubscribe-Post"));
        assert!(!m("a@b.co", "c@d.co", "", "x", "bad").unwrap().2.contains("List-Unsubscribe"));
    }
    #[test]
    fn the_brake_holds() {
        assert!((0..5).all(|_| !braked("t:a", 5, 60)) && braked("t:a", 5, 60) && !braked("t:b", 5, 60));
    }
}
