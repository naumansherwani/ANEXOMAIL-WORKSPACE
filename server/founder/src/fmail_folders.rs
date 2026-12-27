//! The clean founder mailbox (phase Q, CF-9 and CF-10, his 27 Dec 2026 06:07 word "DEMO V1 IS APPROVED CODES LIKHO"). Pure header facts at arrival plus the signed doors over SQL E285.
//! Header facts only: Auto-Submitted (RFC 3834), List-Id (RFC 2919), List-Unsubscribe with List-Unsubscribe-Post (RFC 8058) and our own monitor address. The text of a mail is never looked at.
//! A machine report is filed in Reports by the database in the same transaction that stores it (`fmail_deliver285`), so it never flashes in the Inbox. A person's own rule always wins.
//! The one-click unsubscribe address is a secret of this mailbox: it is sealed (AES-256-GCM, own key purpose) before it is stored, opened here only on his click, and called once, HTTPS only, to a public address
//! pinned by our own DNS answer, with no redirect followed. Doors: signed answers, WebTransport primary, HTTP/3 fallback, like every other mail door.
use crate::{fmail_ep as ep, fmail_seal as seal, lease, passkey as pk, S};
use axum::{extract::State, http::{HeaderMap, StatusCode, Uri}, response::{IntoResponse, Response}};
use serde_json::{json, Value};
use std::net::SocketAddr;

/// Our own report senders. Only these (and any automatic mail of our own domain) are machine reports by themselves; an automatic mail of ANOTHER company (a receipt, a sign-in code, a bank notice) stays in the
/// Inbox until he says "Always send to Reports" for that sender, so nothing important can hide.
pub const MONITORS: [&str; 1] = ["monitor@anexomail.com"];
pub const OWN_DOMAIN: &str = "anexomail.com";
pub const VIEWS: [&str; 15] = ["inbox", "starred", "snoozed", "sent", "drafts", "important", "scheduled", "all", "spam", "trash", "reports", "quarantine", "vault", "archive", "outbox"];
pub const OPS: [&str; 9] = ["delete", "read", "unread", "star", "unstar", "important", "unimportant", "move", "spam"];
pub const MOVE_TO: [&str; 4] = ["inbox", "archive", "reports", "vault"];
pub const RULES: [&str; 4] = ["block", "reports", "inbox", "none"];
/// One request names at most this many mails; a bigger set is a whole folder (`view` + `upto`), which has no limit.
pub const IDS_PER_CALL: usize = 5000;

// ---------------------------------------------------------------- pure: header facts

/// The header block, unfolded (RFC 5322 2.2.3), as (lower-case name, value). Reads at most 256 KiB and stops at the first empty line: the body is never touched.
pub fn headers(raw: &[u8]) -> Vec<(String, String)> {
    let head = String::from_utf8_lossy(&raw[..raw.len().min(256 * 1024)]);
    let mut out: Vec<(String, String)> = vec![];
    for line in head.split('\n') {
        let line = line.strip_suffix('\r').unwrap_or(line);
        if line.is_empty() { break; }
        if line.starts_with(' ') || line.starts_with('\t') { if let Some(l) = out.last_mut() { l.1.push(' '); l.1.push_str(line.trim()); } continue; }
        if let Some((n, v)) = line.split_once(':') { if !n.is_empty() && n.bytes().all(|b| b.is_ascii_graphic()) { out.push((n.to_ascii_lowercase(), v.trim().to_string())); } }
    }
    out
}
fn first<'a>(h: &'a [(String, String)], name: &str) -> Option<&'a str> { h.iter().find(|x| x.0 == name).map(|x| x.1.as_str()) }

/// RFC 3834: the keyword before any parameter; "no" (or nothing) means a person wrote it.
fn auto_submitted(h: &[(String, String)]) -> Option<String> {
    let v = first(h, "auto-submitted")?.split(|c: char| c == ';' || c == '(').next().unwrap_or("").trim().to_ascii_lowercase();
    if v.is_empty() || v == "no" { None } else { Some(v) }
}

/// Is this one of our own machine reports? Our monitor address always; any other automatic mail only when it comes from our own domain. A vacation answer (auto-replied) is a person's mail and stays.
pub fn machine_mail(h: &[(String, String)], from: &str) -> bool {
    let from = seal::norm_addr(from);
    if MONITORS.contains(&from.as_str()) { return true; }
    let own = from.rsplit_once('@').is_some_and(|(_, d)| d == OWN_DOMAIN || d.ends_with(&format!(".{OWN_DOMAIN}")));
    own && (auto_submitted(h).is_some_and(|v| v != "auto-replied") || first(h, "x-cron-env").is_some())
}

/// A newsletter names its list (RFC 2919) and offers a way out (RFC 2369): both, so a normal company mail that only carries one of them is not called a newsletter.
pub fn newsletter(h: &[(String, String)]) -> bool { first(h, "list-unsubscribe").is_some() && (first(h, "list-id").is_some() || first(h, "precedence").is_some_and(|p| matches!(p.to_ascii_lowercase().as_str(), "bulk" | "list"))) }

/// RFC 8058: the HTTPS address of a one-click unsubscribe, only when the sender also says `List-Unsubscribe-Post: List-Unsubscribe=One-Click`.
pub fn one_click(h: &[(String, String)]) -> Option<String> {
    if !first(h, "list-unsubscribe-post")?.replace(' ', "").eq_ignore_ascii_case("list-unsubscribe=one-click") { return None; }
    first(h, "list-unsubscribe")?.split(',').filter_map(|p| p.trim().strip_prefix('<')?.strip_suffix('>').map(|u| u.trim().replace(' ', ""))).find(|u| safe_url(u).is_some())
}

/// An unsubscribe address we are willing to call: https, the normal port, a real host name (never an address literal, never our own names), no user part. Returns the host.
pub fn safe_url(u: &str) -> Option<String> {
    if u.len() > 2000 || !u.bytes().all(|b| b.is_ascii_graphic()) { return None; }
    let p = reqwest::Url::parse(u).ok()?;
    if p.scheme() != "https" || p.port().is_some() || !p.username().is_empty() || p.password().is_some() { return None; }
    let h = p.domain()?.trim_end_matches('.').to_ascii_lowercase();
    if !h.contains('.') || h == "localhost" || h.ends_with(".localhost") || h.ends_with(".local") || h.ends_with(".internal") || h == OWN_DOMAIN || h.ends_with(&format!(".{OWN_DOMAIN}")) { return None; }
    Some(h)
}

fn hexb(b: &[u8]) -> String { format!("\\x{}", hex::encode(b)) }
/// The facts the database files this mail by. The unsubscribe address leaves this function only sealed.
pub fn facts(master: &seal::Key, mailbox: &str, raw: &[u8], from: &str) -> Value {
    let h = headers(raw);
    let news = newsletter(&h);
    let mut f = json!({"machine": machine_mail(&h, from), "newsletter": news});
    if news { if let Some(u) = one_click(&h) { if let Some((n, c)) = seal_url(master, mailbox, &u) { f["unsub_nonce"] = json!(hexb(&n)); f["unsub_sealed"] = json!(hexb(&c)); } } }
    f
}
fn url_aad(mailbox: &str) -> Vec<u8> { seal::aad(&["anexo-founder-unsub-v1", mailbox]) }
fn seal_url(master: &seal::Key, mailbox: &str, u: &str) -> Option<([u8; 12], Vec<u8>)> { seal::seal(&seal::derive(master, "fmail-unsub-v1", mailbox).ok()?, &url_aad(mailbox), u.as_bytes()).ok() }
fn open_url(master: &seal::Key, mailbox: &str, nonce: &[u8], sealed: &[u8]) -> Option<String> {
    String::from_utf8(seal::open(&seal::derive(master, "fmail-unsub-v1", mailbox).ok()?, nonce, &url_aad(mailbox), sealed)?).ok()
}
/// The blind index of our monitor senders for one mailbox: the only way to find their old mails, because an address is never stored readable.
pub fn monitor_blinds(master: &seal::Key, mailbox: &str) -> Result<Vec<String>, &'static str> {
    let bk = seal::blind_key(master, mailbox)?;
    Ok(MONITORS.iter().map(|m| hex::encode(seal::blind(&bk, "sender", &seal::norm_addr(m)))).collect())
}

// ---------------------------------------------------------------- pure: what a request may ask

#[derive(Debug, PartialEq)]
pub struct Bulk { pub mailbox: String, pub ids: Option<Vec<String>>, pub view: Option<String>, pub upto: Option<String>, pub op: String, pub to: Option<String> }

fn uuid_of(j: &Value, k: &str) -> Option<String> { pk::txt(j, k, 40).filter(|x| pk::is_uuid(x)) }

/// Which mails (a list of ids, or a whole folder up to one instant), and what to do. Everything outside the closed lists is refused before SQL.
pub fn parse_bulk(j: &Value) -> Result<Bulk, &'static str> {
    let mailbox = uuid_of(j, "box").ok_or("box is needed")?;
    let op = pk::txt(j, "op", 16).filter(|o| OPS.contains(&o.as_str())).ok_or("unknown action")?;
    let to = match (op.as_str(), pk::txt(j, "to", 16)) { ("move", Some(t)) if MOVE_TO.contains(&t.as_str()) => Some(t), ("move", _) => return Err("unknown folder to move to"), (_, None) => None, _ => return Err("only a move has a folder") };
    let ids = match j.get("ids") {
        None | Some(Value::Null) => None,
        Some(Value::Array(a)) if !a.is_empty() && a.len() <= IDS_PER_CALL => Some(a.iter().map(|x| x.as_str().filter(|s| pk::is_uuid(s)).map(str::to_string).ok_or("invalid id")).collect::<Result<Vec<_>, _>>()?),
        _ => return Err("invalid ids"),
    };
    let view = match pk::txt(j, "view", 16) { None => None, Some(v) if VIEWS.contains(&v.as_str()) => Some(v), _ => return Err("unknown folder") };
    let upto = match pk::txt(j, "upto", 32) { None => None, Some(t) if ep::is_ts(&t) => Some(t), _ => return Err("invalid time") };
    match (&ids, &view, &upto) { (Some(_), None, None) | (None, Some(_), Some(_)) => {} _ => return Err("say which mails, or a folder and a time") }
    Ok(Bulk { mailbox, ids, view, upto, op, to })
}

/// `box`, `view`, `ts` + `id` cursor, `limit` 1..=100: the old list parser, with the longer folder list.
pub fn parse_list(q: Option<&str>) -> Result<ep::ListQ, &'static str> {
    let q = q.unwrap_or("");
    let view = q.split('&').find_map(|p| p.strip_prefix("view=")).unwrap_or("inbox").to_string();
    if !VIEWS.contains(&view.as_str()) { return Err("invalid view"); }
    if q.split('&').filter(|p| p.starts_with("view=")).count() > 1 { return Err("view twice"); }
    let rest = q.split('&').filter(|p| !p.starts_with("view=")).collect::<Vec<_>>().join("&");
    let mut l = ep::parse_list(Some(&rest))?;
    l.view = view;
    Ok(l)
}

// ---------------------------------------------------------------- doors

fn bad(e: &str) -> Response { pk::refuse(StatusCode::BAD_REQUEST, e) }
fn missing() -> Value { json!({"connected": false, "note": "run the E285 SQL step (sql-run.sh)"}) }
/// Every write door: fresh session, request signature, device token, the mailbox is his. Returns (uid, body).
async fn write<'a>(st: &'a crate::St, uri: &Uri, h: &HeaderMap, body: &axum::body::Bytes) -> Result<(String, Value, &'a crate::data::Sb), Response> {
    let (uid, _e, _d) = pk::ctx(st, h, uri.path(), body, true).await?;
    let sb = pk::sbx(st)?;
    let j = pk::body_json(body)?;
    let Some(b) = uuid_of(&j, "box") else { return Err(bad("box is needed")) };
    ep::own(sb, &uid, &b).await?;
    Ok((uid, j, sb))
}
/// The database says why in plain words; the file number in front of them is for us, not for him.
/// Before the database step of this phase is installed a door is unknown (404); he then reads one calm sentence, never the text of another step.
fn plain((c, m): (u16, String)) -> (u16, String) {
    if c == 404 { return (503, "This part of your mailbox is being set up. Please try again in a few minutes.".into()); }
    let t = m.split_once(": ").filter(|(p, _)| p.len() <= 5 && p.starts_with('E')).map(|(_, t)| t.to_string()).unwrap_or(m); (c, t)
}
fn answer(st: &crate::St, r: Result<Value, (u16, String)>) -> Response { match r { Ok(v) => crate::signed(st, json!({"ok": true, "result": v})), Err(e) => pk::sql_err(plain(e)) } }

/// GET /founder/v1/mail/folders?box= : the folder list in its order, with counts and how many rules exist.
pub async fn views_ep(State(st): State<S>, uri: Uri, h: HeaderMap) -> Response {
    let c = match crate::authed(&st, &h).await { Ok(c) => c, Err(e) => return e.into_response() };
    let b = match ep::parse_box(uri.query()) { Ok(b) => b, Err(e) => return bad(e) };
    let Some(sb) = st.sb.as_ref() else { return StatusCode::SERVICE_UNAVAILABLE.into_response() };
    if let Err(r) = ep::own(sb, &c.sub, &b).await { return r; }
    match sb.rpc("fmail_views_state285", json!({"p_mailbox": b})).await { Some(v) if v["views"].is_array() => crate::signed(&st, json!({"connected": true, "folders": v})), _ => crate::signed(&st, missing()) }
}
/// GET /founder/v1/mail/folder?box=&view=&ts=&id=&limit= : one page of any folder (the old list door keeps serving the ten older ones).
pub async fn list_ep(State(st): State<S>, uri: Uri, h: HeaderMap) -> Response {
    let c = match crate::authed(&st, &h).await { Ok(c) => c, Err(e) => return e.into_response() };
    let q = match parse_list(uri.query()) { Ok(q) => q, Err(e) => return bad(e) };
    let Some(sb) = st.sb.as_ref() else { return StatusCode::SERVICE_UNAVAILABLE.into_response() };
    if let Err(r) = ep::own(sb, &c.sub, &q.mailbox).await { return r; }
    let (ts, id) = q.after.clone().map(|(t, i)| (Value::String(t), Value::String(i))).unwrap_or((Value::Null, Value::Null));
    let Some(mut v) = sb.rpc("fmail_list285", json!({"p_mailbox": q.mailbox, "p_view": q.view, "p_after_ts": ts, "p_after_id": id, "p_limit": q.limit})).await.filter(|v| v.is_object()) else { return crate::signed(&st, missing()) };
    let master = lease::MASTER.get();
    v["rows"] = Value::Array(v["rows"].as_array().map(|a| a.iter().map(|r| ep::shape_row(master, &q.mailbox, r)).collect()).unwrap_or_default());
    crate::signed(&st, json!({"connected": true, "list": v, "view": q.view}))
}
/// POST /founder/v1/mail/bulk {box, op, ids[] | view + upto, to?}: many mails, all or nothing; the answer names the batch that Undo takes back.
pub async fn bulk_ep(State(st): State<S>, uri: Uri, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, j, sb) = match write(&st, &uri, &h, &body).await { Ok(x) => x, Err(r) => return r };
    let b = match parse_bulk(&j) { Ok(b) => b, Err(e) => return bad(e) };
    let mut a = json!({"p_actor": uid, "p_mailbox": b.mailbox, "p_op": b.op, "p_to": b.to, "p_view": b.view, "p_upto": b.upto});
    if let Some(ids) = b.ids { a["p_ids"] = json!(ids); }   // an absent list stays absent: the database door has a default, and a JSON null is not an array
    answer(&st, sb.rpc_msg("fmail_bulk285", a).await)
}
/// POST /founder/v1/mail/bulk/undo {box, batch}
pub async fn undo_ep(State(st): State<S>, uri: Uri, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, j, sb) = match write(&st, &uri, &h, &body).await { Ok(x) => x, Err(r) => return r };
    let Some(batch) = uuid_of(&j, "batch") else { return bad("batch is needed") };
    answer(&st, sb.rpc_msg("fmail_undo285", json!({"p_actor": uid, "p_mailbox": j["box"], "p_batch": batch})).await)
}
/// POST /founder/v1/mail/rule {box, id, rule: block | reports | inbox | none}: the sender is named by one of his mails, so no address is sent.
pub async fn rule_ep(State(st): State<S>, uri: Uri, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, j, sb) = match write(&st, &uri, &h, &body).await { Ok(x) => x, Err(r) => return r };
    let Some(id) = uuid_of(&j, "id") else { return bad("id is needed") };
    let Some(rule) = pk::txt(&j, "rule", 10).filter(|r| RULES.contains(&r.as_str())) else { return bad("unknown rule") };
    answer(&st, sb.rpc_msg("fmail_sender_rule285", json!({"p_actor": uid, "p_mailbox": j["box"], "p_message": id, "p_action": rule})).await)
}
/// POST /founder/v1/mail/reports/sweep {box, apply?}: our own reports that still sit in the Inbox. Without `apply` it only counts.
pub async fn sweep_ep(State(st): State<S>, uri: Uri, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, j, sb) = match write(&st, &uri, &h, &body).await { Ok(x) => x, Err(r) => return r };
    let Some(master) = lease::MASTER.get() else { return pk::refuse(StatusCode::SERVICE_UNAVAILABLE, "the mailbox key is not set up on the server") };
    let blinds = match monitor_blinds(master, j["box"].as_str().unwrap_or("")) { Ok(b) => b, Err(e) => return pk::refuse(StatusCode::INTERNAL_SERVER_ERROR, e) };
    answer(&st, sb.rpc_msg("fmail_reports_sweep285", json!({"p_actor": uid, "p_mailbox": j["box"], "p_senders": blinds, "p_apply": j["apply"] == true})).await)
}
/// GET /founder/v1/mail/newsletters?box= : one line per newsletter sender, inside All Mail.
pub async fn newsletters_ep(State(st): State<S>, uri: Uri, h: HeaderMap) -> Response {
    let c = match crate::authed(&st, &h).await { Ok(c) => c, Err(e) => return e.into_response() };
    let b = match ep::parse_box(uri.query()) { Ok(b) => b, Err(e) => return bad(e) };
    let Some(sb) = st.sb.as_ref() else { return StatusCode::SERVICE_UNAVAILABLE.into_response() };
    if let Err(r) = ep::own(sb, &c.sub, &b).await { return r; }
    let Some(Value::Array(a)) = sb.rpc("fmail_newsletters285", json!({"p_mailbox": b})).await else { return crate::signed(&st, missing()) };
    let ids: Vec<Value> = a.iter().map(|r| { let mut r = r.clone(); r["direction"] = json!("in"); r["gated"] = json!(false); ep::shape_row(lease::MASTER.get(), &b, &r) }).collect();
    crate::signed(&st, json!({"connected": true, "senders": ids}))
}
/// POST /founder/v1/mail/unsubscribe {box, id}: one call to the sender's own one-click address (RFC 8058), on his click only.
pub async fn unsubscribe_ep(State(st): State<S>, uri: Uri, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, j, sb) = match write(&st, &uri, &h, &body).await { Ok(x) => x, Err(r) => return r };
    let Some(id) = uuid_of(&j, "id") else { return bad("id is needed") };
    let args = json!({"p_actor": uid, "p_mailbox": j["box"], "p_message": id});
    let v = match sb.rpc_msg("fmail_unsub_get285", args).await { Ok(v) => v, Err(e) => return pk::sql_err(plain(e)) };
    let (Some(n), Some(c), Some(master)) = (v["nonce"].as_str().and_then(|x| hex::decode(x).ok()), v["sealed"].as_str().and_then(|x| hex::decode(x).ok()), lease::MASTER.get()) else { return pk::refuse(StatusCode::SERVICE_UNAVAILABLE, "the unsubscribe address cannot be opened") };
    let Some(url) = open_url(master, j["box"].as_str().unwrap_or(""), &n, &c) else { return pk::refuse(StatusCode::CONFLICT, "the unsubscribe address does not verify") };
    let status = match call_one_click(&url).await { Ok(s) => s, Err(e) => return pk::refuse(StatusCode::BAD_GATEWAY, e) };
    match sb.rpc_msg("fmail_unsub_done285", json!({"p_actor": uid, "p_mailbox": j["box"], "p_message": id, "p_status": status})).await {
        Ok(v) if v["ok"] == true => crate::signed(&st, json!({"ok": true, "result": v})),
        Ok(_) => pk::refuse(StatusCode::BAD_GATEWAY, "the sender did not accept the unsubscribe; you can block the sender"),
        Err(e) => pk::sql_err(plain(e)),
    }
}
/// The one outgoing call: our own DNS answer, every address public, the connection pinned to it, 10 s, no redirect, no cookie, nothing about him in the request.
async fn call_one_click(url: &str) -> Result<u16, &'static str> {
    let host = safe_url(url).ok_or("this unsubscribe address is not safe to call")?;
    let addrs: Vec<SocketAddr> = tokio::time::timeout(std::time::Duration::from_secs(5), tokio::net::lookup_host((host.as_str(), 443))).await.map_err(|_| "the sender's server was not found")?.map_err(|_| "the sender's server was not found")?.collect();
    if addrs.is_empty() || addrs.iter().any(|a| !crate::fmail_smtp::is_public(&a.ip())) { return Err("this unsubscribe address is not safe to call"); }
    let c = reqwest::Client::builder().https_only(true).no_proxy().redirect(reqwest::redirect::Policy::none()).timeout(std::time::Duration::from_secs(10)).resolve_to_addrs(&host, &addrs).build().map_err(|_| "the call could not be prepared")?;
    let r = c.post(url).header("content-type", "application/x-www-form-urlencoded").body("List-Unsubscribe=One-Click").send().await.map_err(|_| "the sender's server did not answer; try again, or block the sender")?;
    Ok(r.status().as_u16())
}
/// POST /founder/v1/mail/snooze {box, thread, until_ms}: the conversation leaves the Inbox and comes back by itself at that time.
pub async fn snooze_ep(State(st): State<S>, uri: Uri, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (_uid, j, sb) = match write(&st, &uri, &h, &body).await { Ok(x) => x, Err(r) => return r };
    let Some(t) = uuid_of(&j, "thread") else { return bad("thread is needed") };
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0);
    let Some(until) = j["until_ms"].as_i64().filter(|u| *u > now && *u <= now + 365 * 86_400_000) else { return bad("choose a time in the future, at most a year away") };
    match sb.rpc_msg("fmail_snooze", json!({"p_mailbox": j["box"], "p_thread": t, "p_until": crate::fmail_followup::iso_from_ms(until)})).await {
        Ok(v) if v == json!(true) => crate::signed(&st, json!({"ok": true})),
        Ok(_) => pk::refuse(StatusCode::NOT_FOUND, "no such conversation"),
        Err(e) => pk::sql_err(plain(e)),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn h(s: &str) -> Vec<(String, String)> { headers(s.as_bytes()) }
    const B: &str = "11111111-1111-4111-8111-111111111111";

    #[test] fn headers_unfold_and_never_read_the_body() {
        let x = h("Subject: a\r\n b\r\nList-Id: <n.example>\r\n\r\nAuto-Submitted: auto-generated\r\n");
        assert_eq!(first(&x, "subject"), Some("a b")); assert_eq!(first(&x, "auto-submitted"), None);
    }
    #[test] fn only_our_own_machines_are_reports() {
        assert!(machine_mail(&h("Subject: x\r\n\r\n"), "ANEXOMAIL Monitor <monitor@anexomail.com>".rsplit_once('<').unwrap().1));
        assert!(machine_mail(&h("Auto-Submitted: auto-generated; owner=x\r\n\r\n"), "root@mail.anexomail.com"));
        assert!(!machine_mail(&h("Auto-Submitted: auto-replied\r\n\r\n"), "sales@anexomail.com"));      // a vacation answer
        assert!(!machine_mail(&h("Auto-Submitted: no\r\n\r\n"), "root@anexomail.com"));
        assert!(!machine_mail(&h("Auto-Submitted: auto-generated\r\n\r\n"), "alerts@bank.example"));      // a bank notice stays in the Inbox
        assert!(!machine_mail(&h("Auto-Submitted: auto-generated\r\n\r\n"), "root@notanexomail.com")); assert!(!machine_mail(&h("\r\n"), ""));
        assert!(!machine_mail(&h("Subject: x\r\n\r\nAuto-Submitted: auto-generated"), "root@anexomail.com"));
    }
    #[test] fn newsletters_need_a_list_and_a_way_out() {
        assert!(newsletter(&h("List-Id: <a>\r\nList-Unsubscribe: <mailto:x@y.z>\r\n\r\n"))); assert!(newsletter(&h("Precedence: bulk\r\nList-Unsubscribe: <https://a.example/u>\r\n\r\n")));
        assert!(!newsletter(&h("List-Unsubscribe: <https://a.example/u>\r\n\r\n"))); assert!(!newsletter(&h("List-Id: <a>\r\n\r\n")));
    }
    #[test] fn one_click_only_when_the_sender_says_so_and_the_address_is_safe() {
        let ok = "List-Unsubscribe: <mailto:u@a.example>,\r\n <https://a.example/u?t=1>\r\nList-Unsubscribe-Post: List-Unsubscribe=One-Click\r\n\r\n";
        assert_eq!(one_click(&h(ok)).as_deref(), Some("https://a.example/u?t=1"));
        assert_eq!(one_click(&h("List-Unsubscribe: <https://a.example/u>\r\n\r\n")), None);
        for bad in ["http://a.example/u", "https://127.0.0.1/u", "https://[::1]/u", "https://localhost/u", "https://a.example:8443/u", "https://u:p@a.example/", "https://x.internal/", "https://founderworkspace.anexomail.com/x", "https://intranet/", "ftp://a.example/", "https://a.example/\u{7f}"] { assert_eq!(safe_url(bad), None, "{bad}"); }
        assert_eq!(safe_url("https://News.Example.org/u").as_deref(), Some("news.example.org"));
    }
    #[test] fn the_unsubscribe_address_is_sealed_and_bound_to_its_mailbox() {
        let m = seal::new_key().unwrap();
        let f = facts(&m, B, b"From: n@a.example\r\nList-Id: <a>\r\nList-Unsubscribe: <https://a.example/secret>\r\nList-Unsubscribe-Post: List-Unsubscribe=One-Click\r\n\r\nhi", "n@a.example");
        assert_eq!(f["newsletter"], true); assert_eq!(f["machine"], false); assert!(!f.to_string().contains("secret"));
        let d = |k: &str| hex::decode(f[k].as_str().unwrap().trim_start_matches("\\x")).unwrap();
        assert_eq!(open_url(&m, B, &d("unsub_nonce"), &d("unsub_sealed")).as_deref(), Some("https://a.example/secret"));
        assert_eq!(open_url(&m, "22222222-2222-4222-8222-222222222222", &d("unsub_nonce"), &d("unsub_sealed")), None);
        assert!(facts(&m, B, b"From: a@b.example\r\n\r\nx", "a@b.example").get("unsub_sealed").is_none());
    }
    #[test] fn monitor_index_is_the_same_one_the_intake_stores() {
        let m = seal::new_key().unwrap(); let bk = seal::blind_key(&m, B).unwrap();
        assert_eq!(monitor_blinds(&m, B).unwrap(), vec![hex::encode(seal::blind(&bk, "sender", "monitor@anexomail.com"))]);
        assert_ne!(monitor_blinds(&m, B), monitor_blinds(&m, "22222222-2222-4222-8222-222222222222"));
    }
    #[test] fn bulk_takes_ids_or_a_whole_folder_never_both() {
        let id = "22222222-2222-4222-8222-222222222222";
        assert_eq!(parse_bulk(&json!({"box": B, "ids": [id], "op": "delete"})).unwrap().op, "delete");
        let w = parse_bulk(&json!({"box": B, "view": "all", "upto": "2026-12-27T01:00:00.000000Z", "op": "move", "to": "reports"})).unwrap();
        assert_eq!((w.view.as_deref(), w.to.as_deref()), (Some("all"), Some("reports")));
        for bad in [json!({"box": B, "op": "delete"}), json!({"box": B, "ids": [], "op": "read"}), json!({"box": B, "ids": [id], "view": "all", "upto": "2026-12-27T01:00:00.000000Z", "op": "read"}), json!({"box": B, "view": "all", "op": "read"}),
                    json!({"box": B, "ids": [id], "op": "burn"}), json!({"box": B, "ids": [id], "op": "move"}), json!({"box": B, "ids": [id], "op": "move", "to": "sent"}), json!({"box": B, "ids": [id], "op": "read", "to": "inbox"}),
                    json!({"box": B, "ids": ["x"], "op": "read"}), json!({"box": "x", "ids": [id], "op": "read"}), json!({"box": B, "view": "purchases", "upto": "2026-12-27T01:00:00.000000Z", "op": "read"})] { assert!(parse_bulk(&bad).is_err(), "{bad}"); }
    }
    #[test] fn the_list_reads_every_folder_and_no_other() {
        for v in VIEWS { assert_eq!(parse_list(Some(&format!("box={B}&view={v}&limit=100"))).unwrap().view, v); }
        assert!(parse_list(Some(&format!("box={B}&view=purchases"))).is_err()); assert!(parse_list(Some("view=inbox")).is_err()); assert!(parse_list(Some(&format!("box={B}&view=all&view=inbox"))).is_err());
        assert_eq!(parse_list(Some(&format!("box={B}"))).unwrap().view, "inbox");
    }
    #[test] fn the_answer_drops_only_our_file_number() { assert_eq!(plain((400, "E285: no mail is selected".into())).1, "no mail is selected"); assert_eq!(plain((400, "Trash: full".into())).1, "Trash: full"); assert_eq!(plain((404, "The server's settings time machine is older".into())).0, 503); }
    #[tokio::test] async fn an_unsafe_address_is_never_called() { for u in ["http://a.example/", "https://127.0.0.1/", "https://localhost/x"] { assert!(call_one_click(u).await.is_err()); } }
}
