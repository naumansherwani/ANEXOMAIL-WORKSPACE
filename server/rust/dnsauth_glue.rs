// ============================================================================
// dnsauth_glue.rs — D2 "Authoritative-NS live check" ka I/O hissa (Rust PRIMARY; founder HAAN 20 Oct 2026, Domains list #1).
//
//   mail.domains.verify  {domain_id}  -> {ok, ready, checks, domain} + {source, zone, nameservers, public} + {proof} (15 Dec 2026, SQL E243)
//   mail.domains.lookup  {domain_id}  -> {ns, mx, txt, provider} of a domain of the caller's company, asked through the server's OWN resolver (step 2 help);
//                         provider = SQL E247 (his DNS provider list, 16 Dec 2026): only verdict match names one, else by hand
//   mail.domains.proofs  {domain_id}  -> the last proof lines of that domain (SQL E243)
//
// How a check runs: (1) the zone and its nameservers are found through the server's OWN resolver (/etc/resolv.conf); (2) every record is asked
// DIRECTLY from the domain's own nameservers (RD=0, no cache): the moment the DNS host publishes, the tick is green; (3) the "is it spreading"
// view also comes from our own resolver. NO outside DNS service is asked anywhere (his vendor law). If the nameservers cannot be reached
// (firewall, NS down), the resolver view decides, and the ledger says so (source resolver).
// RULE 52 (E243): every check becomes a line of the company's own chain (SHA-256 AND SHA-512 over the DNS evidence), the new head (RFC 9162
// Merkle root) is signed with Ed25519 AND ML-DSA-65 (ansign_glue::sign_statement), and the whole answer travels the signed mail. road, where
// the browser's Rust WASM kernel checks both signatures, the HMAC-SHA256 and the HMAC-SHA512 seal before a tick is shown.
// UDP + EDNS0 (4096); jawab kata (TC) => wohi sawal TCP par. Har sawal 2.5s, sab nameservers ek saath (Tokio join).
// Child module of the crate root: uses `mail_identity`, `mail_can_manage`, `forbidden`, `dns_records`, `sb_rpc`, `MAIL_HOST`, `ok`, `err`,
// `ansign_glue::sign_statement`. Crates: tokio net + std + sha2 (already in the engine).
// ============================================================================

use crate::dnsauth_core::{self as dc, Reply};
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::net::{Ipv4Addr, SocketAddr};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpStream, UdpSocket};

type Resp = axum::response::Response;

const STEP: Duration = Duration::from_millis(2500);
const MAX_NS: usize = 4;

pub fn owns(proc: &str) -> bool {
    proc == "mail.domains.verify"
        || proc == "mail.domains.lookup"
        || proc == "mail.domains.proofs"
        // 15 Dec 2026 (E243, found live): the Rust installer never replaces the LIVE main.rs (it only patches module hooks), so the
        // mailbox-owner code written in the repo main.rs never reached the server (the live page answered procedure_not_in_rust).
        // These two doors therefore live HERE, in a module the installer copies, and are taken before the old mail dispatch.
        || proc == "mail.addresses.create"
        || proc == "mail.addresses.setOwner"
        // 22 Dec 2026 (SQL E257, P9 AW-ONB S1): "Create your company account" lives here too, for the same installer reason.
        || company_owns(proc)
        // 22 Dec 2026 (SQL E260, footer promise OpenPGP PQC RFC 9980, Business Premium and Business Max only): the post-quantum key directory.
        || pqc_owns(proc)
        // 22 Dec 2026 (SQL E261, his demo v2 approval): the key record on the person's own device, key watch, fresh answers.
        || pqc_watch_owns(proc)
        // 22 Dec 2026 (SQL E262, AW-PQC N4): mail locked with the recipient's own post-quantum key (RFC 9980), Business Premium and Business Max only.
        || pqc_lock_owns(proc)
        // 24 Dec 2026 (SQL E271, his word: no Lovable setting may do nothing): the read receipt the sender asked for, only when the reader turned it on.
        || proc == "mail.receipts.send"
        // 23 Dec 2026 (his word: Business Max mailbox demo v3 APPROVED, every older package feature intact): the Max views and label doors.
        // "mail.threads" of every OTHER folder is handed to the old road (mailx) unchanged, word for word.
        || max_owns(proc)
        // 23 Dec 2026 (his 20:38 word: "FASILA AB TUMHAY KHUD KERNA HAI ... AUTO SYSTEM"): the Business Max key directory screen (SQL E266 doors).
        || wkd_owns(proc)
}

/// The three doors of the Business Max key directory screen (SQL E266). Exact names only.
pub fn wkd_owns(proc: &str) -> bool {
    matches!(proc, "mail.wkd.state" | "mail.wkd.publish" | "mail.wkd.hide" | "mail.wkd.check")
}

/// Plain words for a refusal of the key directory doors (pure, tested). No technology word.
pub(crate) fn wkd_words(reason: &str) -> &'static str {
    match reason {
        "not_allowed" => "The key directory is part of Business Max.",
        "not_manager" => "Only the owner or an admin of your company can change this.",
        "not_found" => "This mailbox could not be found.",
        "bad_request" => "Something in the request was not right. Please try again.",
        "off" => "This is paused for a moment. Please try again later.",
        _ => "This could not be changed. Please try again.",
    }
}

fn wkd_ids(v: &Value, key: &str) -> std::collections::HashSet<String> {
    v.as_array().map(|a| a.iter().filter_map(|r| r.get(key).and_then(|x| x.as_str()).map(|x| x.to_string())).collect()).unwrap_or_default()
}

/// The mailbox rows of the screen (pure, tested): every company mailbox, whether it has an active key, whether it is hidden,
/// whether it is listed now, and whether THIS person may change it (his own mailbox, or every mailbox for the owner and admins).
pub(crate) fn wkd_rows(addresses: &Value, keyed: &std::collections::HashSet<String>, hidden: &std::collections::HashSet<String>, me: &str, manager: bool, publish: bool) -> Vec<Value> {
    let mut out: Vec<Value> = addresses
        .as_array()
        .map(|a| {
            a.iter()
                .filter(|r| r.get("active").and_then(|x| x.as_bool()).unwrap_or(true))
                .filter_map(|r| {
                    let id = r.get("id")?.as_str()?.to_string();
                    let addr = r.get("address")?.as_str()?.to_lowercase();
                    let mine = r.get("owner_user_id").and_then(|x| x.as_str()) == Some(me);
                    let key = keyed.contains(&id);
                    let hid = hidden.contains(&id);
                    Some(json!({ "id": id, "address": addr, "mine": mine, "key": key, "hidden": hid, "listed": publish && key && !hid, "can_change": key && (manager || mine) }))
                })
                .collect()
        })
        .unwrap_or_default();
    out.sort_by(|a, b| b["mine"].as_bool().cmp(&a["mine"].as_bool()).then(a["address"].as_str().cmp(&b["address"].as_str())));
    out
}

/// The first day of the month (UTC) for a unix time, as YYYY-MM-01 (pure, tested; civil calendar, no outside crate).
pub(crate) fn wkd_month_start_of(unix: i64) -> String {
    let z = unix.div_euclid(86_400) + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + if m <= 2 { 1 } else { 0 };
    format!("{y:04}-{m:02}-01")
}

fn wkd_month_start() -> String {
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    wkd_month_start_of(now)
}

/// Is this company Business Max? Cached for 5 minutes per company (a package change shows within 5 minutes; the database still decides every change).
async fn wkd_is_max(org: &str) -> bool {
    use std::sync::{Mutex, OnceLock};
    static C: OnceLock<Mutex<std::collections::HashMap<String, (bool, std::time::Instant)>>> = OnceLock::new();
    let c = C.get_or_init(|| Mutex::new(std::collections::HashMap::new()));
    if let Some((v, at)) = c.lock().ok().and_then(|m| m.get(org).copied()) {
        if at.elapsed() < std::time::Duration::from_secs(300) { return v; }
    }
    let v = matches!(crate::sb_rpc("wkd_max_org266", json!({ "p_org": org })).await, Ok(Value::Bool(true)));
    if let Ok(mut m) = c.lock() { m.insert(org.to_string(), (v, std::time::Instant::now())); }
    v
}

/// The search text of the mailbox list (pure, tested): letters, digits and @ . - _ only, at most 80, then the LIKE wildcards are not possible.
pub(crate) fn wkd_q(raw: &str) -> String {
    raw.trim().to_lowercase().chars().filter(|c| c.is_ascii_alphanumeric() || matches!(c, '@' | '.' | '-' | '_')).take(80).collect()
}

pub(crate) const WKD_PAGE: usize = 100;

async fn wkd(proc: &str, org: &str, me: &str, input: &Value) -> Resp {
    if !wkd_is_max(org).await {
        return company_refusal(403, "not_allowed", wkd_words("not_allowed"));
    }
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    match proc {
        "mail.wkd.publish" => {
            let Some(publish) = input.get("publish").and_then(|v| v.as_bool()) else { return company_refusal(400, "bad_request", wkd_words("bad_request")) };
            wkd_door("wkd_publish_set266", json!({ "p_org": org, "p_actor": me, "p_publish": publish, "p_apply": true })).await
        }
        "mail.wkd.hide" => {
            let id = g("address_id");
            let Some(hidden) = input.get("hidden").and_then(|v| v.as_bool()) else { return company_refusal(400, "bad_request", wkd_words("bad_request")) };
            if !dc::max_ids(&[id.clone()], 1).map(|v| v.len() == 1).unwrap_or(false) {
                return company_refusal(400, "bad_request", wkd_words("bad_request"));
            }
            wkd_door("wkd_hide_set266", json!({ "p_org": org, "p_actor": me, "p_address": id, "p_hidden": hidden, "p_apply": true })).await
        }
        "mail.wkd.check" => {
            // what another mail system sees: found only when the address is listed; one answer for every other case.
            // Review 23 Dec 20:5x: a brake of 60 checks a minute per person, so the door can not be used to walk through addresses.
            if wkd_check_braked(me) {
                return company_refusal(429, "slow_down", "Please wait a moment before checking again.");
            }
            let address = g("address").trim().to_lowercase();
            let Some((local, domain)) = address.rsplit_once('@') else { return crate::ok(json!({ "ok": true, "found": false })).into_response() };
            // the name is hashed here (the same z-base-32 SHA-1 the database uses, proven equal by the wkd tests): one database call, not two
            let (Some(hu), Some(domain)) = (crate::wkd_core::hu_of(local), crate::wkd_core::domain_norm(domain)) else { return crate::ok(json!({ "ok": true, "found": false })).into_response() };
            let found = matches!(crate::sb_rpc("wkd_lookup266", json!({ "p_domain": domain, "p_hu": hu, "p_local": local })).await, Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) && v.get("org_id").and_then(|x| x.as_str()) == Some(org));
            crate::ok(json!({ "ok": true, "found": found })).into_response()
        }
        _ => {
            // one page of mailboxes (100), searchable; the counts are for the whole company, so a company of 125,000 people works the same way
            let page = input.get("page").and_then(|v| v.as_u64()).unwrap_or(0).min(10_000) as usize;
            let q = wkd_q(&g("q"));
            let filter = if q.is_empty() { String::new() } else { format!("&address=ilike.*{}*", q.replace('_', "%5C_")) };
            let base = format!("org_addresses?select=id,address,owner_user_id,active&org_id=eq.{org}&kind=eq.mailbox&active=is.true{filter}");
            let qs = [
                format!("wkd_settings266?select=publish&org_id=eq.{org}&limit=1"),
                format!("{base}&order=address.asc&limit={}&offset={}", WKD_PAGE + 1, page * WKD_PAGE),
                format!("wkd_served266?select=served&org_id=eq.{org}&day=gte.{}", wkd_month_start()),
                format!("wkd_heads266?select=ts,size&org_id=eq.{org}&order=seq.desc&limit=1"),
                format!("org_domains?select=domain&org_id=eq.{org}&status=eq.verified&limit=50"),
            ];
            let cq = [
                format!("org_addresses?select=id&org_id=eq.{org}&kind=eq.mailbox&active=is.true{filter}"),
                format!("pqc_keys260?select=id&org_id=eq.{org}&state=eq.active"),
                format!("wkd_hidden266?select=address_id&org_id=eq.{org}&hidden=eq.true"),
            ];
            let (manager, set, addrs, served, head, doms, total, keyed_n, hidden_n) = tokio::join!(
                crate::mail_can_manage(org, me),
                crate::sb_select(&qs[0]),
                crate::sb_select(&qs[1]),
                crate::sb_select(&qs[2]),
                crate::sb_select(&qs[3]),
                crate::sb_select(&qs[4]),
                crate::sb_count(&cq[0]),
                crate::sb_count(&cq[1]),
                crate::sb_count(&cq[2]),
            );
            let Ok(mut addrs) = addrs else { return company_refusal(503, "off", wkd_words("off")) };
            let more = addrs.as_array().map(|a| a.len() > WKD_PAGE).unwrap_or(false);
            if let Some(a) = addrs.as_array_mut() { a.truncate(WKD_PAGE); }
            let ids: Vec<String> = addrs.as_array().map(|a| a.iter().filter_map(|r| r.get("id").and_then(|x| x.as_str()).map(str::to_string)).collect()).unwrap_or_default();
            // keys and hidden marks only for the mailboxes of THIS page
            let (keys, hid) = if ids.is_empty() {
                (Ok(json!([])), Ok(json!([])))
            } else {
                let inn = ids.join(",");
                let kq = format!("pqc_keys260?select=address_id&org_id=eq.{org}&state=eq.active&address_id=in.({inn})");
                let hq = format!("wkd_hidden266?select=address_id&org_id=eq.{org}&hidden=eq.true&address_id=in.({inn})");
                tokio::join!(crate::sb_select(&kq), crate::sb_select(&hq))
            };
            let (Ok(keys), Ok(hid)) = (keys, hid) else { return company_refusal(503, "off", wkd_words("off")) };
            let publish = set.ok().and_then(|v| v.get(0).and_then(|r| r.get("publish")).and_then(|x| x.as_bool())).unwrap_or(true);
            let rows = wkd_rows(&addrs, &wkd_ids(&keys, "address_id"), &wkd_ids(&hid, "address_id"), me, manager, publish);
            let served: i64 = served.ok().and_then(|v| v.as_array().map(|a| a.iter().filter_map(|r| r.get("served").and_then(|x| x.as_i64())).sum())).unwrap_or(0);
            let head = head.ok().and_then(|v| v.get(0).cloned());
            // listed: the size of the last signed directory record (exact, signed); before the first record, keys minus hidden marks
            let listed = if !publish { 0 } else {
                head.as_ref().and_then(|h| h.get("size")).and_then(|x| x.as_i64())
                    .unwrap_or_else(|| (keyed_n.clone().unwrap_or(0) - hidden_n.clone().unwrap_or(0)).max(0))
            };
            let domains: Vec<Value> = doms.ok().and_then(|v| v.as_array().cloned()).unwrap_or_default().into_iter()
                .filter_map(|r| r.get("domain").and_then(|x| x.as_str()).map(str::to_string))
                .map(|d| {
                    let st = match crate::wkd_glue::domain_state(&d) {
                        Some((crate::wkd_glue::DomainState::Ready, _)) => "ready",
                        Some((crate::wkd_glue::DomainState::Waiting, _)) => "waiting",
                        Some((crate::wkd_glue::DomainState::NoDns, _)) => "no_dns",
                        None => "not_checked",
                    };
                    let at = crate::wkd_glue::domain_state(&d).map(|x| x.1).unwrap_or(0);
                    json!({ "domain": d, "state": st, "checked_at": at })
                })
                .collect();
            crate::ok(json!({
                "ok": true, "manager": manager, "publish": publish, "listed": listed, "served_month": served, "head": head, "domains": domains,
                "rows": rows, "page": page, "page_size": WKD_PAGE, "more": more, "total": total.unwrap_or(0), "keyed": keyed_n.unwrap_or(0), "q": q
            })).into_response()
        }
    }
}

/// 60 checks a minute per person (pure memory brake, resets every minute).
fn wkd_check_braked(who: &str) -> bool {
    use std::sync::{Mutex, OnceLock};
    static B: OnceLock<Mutex<(u64, std::collections::HashMap<String, u32>)>> = OnceLock::new();
    let m = B.get_or_init(|| Mutex::new((0, std::collections::HashMap::new())));
    let Ok(mut g) = m.lock() else { return false };
    let minute = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() / 60).unwrap_or(0);
    if g.0 != minute {
        g.0 = minute;
        g.1.clear();
    }
    let n = g.1.entry(who.to_string()).or_insert(0);
    *n += 1;
    *n > 60
}

async fn wkd_door(door: &str, body: Value) -> Resp {
    match crate::sb_rpc(door, body).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
        Ok(v) => {
            let r = v.get("reason").and_then(|x| x.as_str()).unwrap_or("refused").to_string();
            let st = match r.as_str() { "not_manager" | "not_allowed" => 403, "not_found" => 404, "bad_request" => 400, _ => 409 };
            company_refusal(st, &r, wkd_words(&r))
        }
        Err(_) => company_refusal(503, "off", wkd_words("off")),
    }
}

/// The four doors of the mail lock (SQL E262). Exact names only.
pub fn pqc_lock_owns(proc: &str) -> bool {
    matches!(proc, "mail.pqc.lock" | "mail.pqc.lock.mode" | "mail.pqc.lock.mode.set" | "mail.pqc.lock.receipt")
}

/// The HTTP status of a lock refusal (pure, tested). A changed key or keys looked up too long ago is a conflict: the sender sends again.
pub(crate) fn pqc_lock_status(reason: &str) -> u16 {
    match reason {
        "not_allowed" | "not_member" | "not_manager" => 403,
        "not_found" => 404,
        "key_changed" | "plan_old" | "lock_key_changed" => 409,
        "busy" => 429,
        "off" | "lock_random" => 503,
        "lock_too_large" => 413,
        _ => 422,
    }
}

/// What one lock request asks for (pure, tested): the people to lock for (lower case, no doubles, at most 100), the sender's own address (optional: his key is
/// added so his Sent copy stays readable; it is never counted as missing) and the bytes to lock (text, or standard base64 in content_b64). None = unreadable.
pub(crate) struct LockAsk {
    pub to: Vec<String>,
    pub from: Option<String>,
    pub content: Vec<u8>,
    /// true when the subject and the files are locked INSIDE the mail (RFC 9788 protected entity)
    pub protected: bool,
}
pub(crate) const PQC_LOCK_MAX_REQUEST: usize = 24 * 1024 * 1024;
pub(crate) fn pqc_lock_ask(input: &Value) -> Result<LockAsk, &'static str> {
    use base64::Engine as _;
    let norm = |v: &Value| v.as_str().map(|x| x.trim().to_ascii_lowercase()).filter(|x| !x.is_empty());
    let mut to: Vec<String> = Vec::new();
    for v in input.get("to").and_then(|v| v.as_array()).cloned().unwrap_or_default() {
        let Some(a) = norm(&v) else { return Err("bad_address") };
        if !to.contains(&a) {
            to.push(a);
        }
    }
    if to.is_empty() {
        return Err("no_recipient");
    }
    if to.len() > crate::pqclock_core::MAX_RECIPIENTS {
        return Err("too_many");
    }
    let from = input.get("from").and_then(norm).filter(|f| !to.contains(f));
    // subject and files, when given, are locked INSIDE the mail together with the text: nothing of them is readable on the road
    let subject = input.get("subject").and_then(|v| v.as_str()).map(|x| x.trim()).filter(|x| !x.is_empty());
    let file_items: Vec<Value> = match input.get("files") {
        None | Some(Value::Null) => Vec::new(),
        Some(Value::Array(a)) => a.clone(),
        Some(_) => return Err("lock_file"),
    };
    let protected = subject.is_some() || !file_items.is_empty();
    if protected {
        if input.get("content_b64").is_some() {
            return Err("bad_lock");
        }
        if file_items.len() > crate::pqclock_core::MAX_LOCK_FILES {
            return Err("lock_files_many");
        }
        let mut files = Vec::with_capacity(file_items.len());
        let mut total = 0usize;
        for f in &file_items {
            let name = f.get("name").and_then(|v| v.as_str()).ok_or("lock_file_name")?;
            let raw: String = f.get("data_b64").and_then(|v| v.as_str()).ok_or("lock_file")?.chars().filter(|c| !c.is_ascii_whitespace()).collect();
            total += raw.len() / 4 * 3;
            if total > PQC_LOCK_MAX_REQUEST {
                return Err("lock_too_large");
            }
            let data = base64::engine::general_purpose::STANDARD.decode(raw.as_bytes()).map_err(|_| "lock_file")?;
            files.push(crate::pqclock_core::LockFile { name: name.to_string(), mime: f.get("type").and_then(|v| v.as_str()).unwrap_or("").to_string(), data });
        }
        let text = input.get("text").and_then(|v| v.as_str()).unwrap_or("");
        let content = crate::pqclock_core::protected_entity(subject, text, &files)?;
        if content.len() > PQC_LOCK_MAX_REQUEST * 4 / 3 + 65536 {
            return Err("lock_too_large");
        }
        return Ok(LockAsk { to, from, content, protected: true });
    }
    let content = match (input.get("text").and_then(|v| v.as_str()), input.get("content_b64").and_then(|v| v.as_str())) {
        (Some(t), None) => t.as_bytes().to_vec(),
        (None, Some(b)) => {
            let raw: String = b.chars().filter(|c| !c.is_ascii_whitespace()).collect();
            if raw.len() > PQC_LOCK_MAX_REQUEST * 4 / 3 + 8 {
                return Err("lock_too_large");
            }
            base64::engine::general_purpose::STANDARD.decode(raw.as_bytes()).map_err(|_| "bad_lock")?
        }
        _ => return Err("bad_lock"),
    };
    if content.is_empty() {
        return Err("bad_lock");
    }
    if content.len() > PQC_LOCK_MAX_REQUEST {
        return Err("lock_too_large");
    }
    Ok(LockAsk { to, from, content, protected: false })
}

/// One key the plan handed out, checked by the engine itself before it is used (pure, tested): the bytes must be the bytes the database hashed (SHA-512), the key's
/// own signatures must hold NOW (N3: ML-DSA AND EdDSA, both), and it must carry a part that can lock mail. Returns the recipient and the algorithm.
pub(crate) fn pqc_lock_recipient(item: &Value, now_s: u64) -> Result<crate::pqclock_core::Recipient, &'static str> {
    use base64::Engine as _;
    use sha2::{Digest, Sha512};
    let key = item.get("key").and_then(|v| v.as_str()).unwrap_or("");
    let bytes = base64::engine::general_purpose::STANDARD.decode(key.as_bytes()).map_err(|_| "lock_key_shape")?;
    if bytes.len() < 64 || bytes.len() > 65_536 {
        return Err("lock_key_shape");
    }
    let want = item.get("key512").and_then(|v| v.as_str()).unwrap_or("");
    if want.len() != 128 || hex(&Sha512::digest(&bytes)) != want {
        return Err("lock_key_changed");
    }
    crate::pqcsig_core::verify_key(&bytes, now_s).map_err(|_| "lock_key_shape")?;
    crate::pqclock_core::recipient_from_key(&bytes)
}

/// The words of a lock refusal: the database's own sentence for its reasons, the engine's for its own (lock_*). No technology word reaches the customer.
async fn pqc_lock_refusal(reason: &str, extra: Option<Value>) -> Resp {
    let words = if reason.starts_with("lock_") {
        crate::pqclock_core::words(reason).to_string()
    } else {
        match crate::sb_rpc("pqc_lock_words262", json!({ "p_reason": reason })).await {
            Ok(Value::String(w)) => w,
            _ => "The mail could not be locked. Nothing was sent.".to_string(),
        }
    };
    let status = StatusCode::from_u16(pqc_lock_status(reason)).unwrap_or(StatusCode::UNPROCESSABLE_ENTITY);
    let mut body = json!({ "error": { "code": reason, "message": words }, "locked": false, "sent": false });
    if let Some(Value::Object(m)) = extra {
        for (k, v) in m {
            body[k] = v;
        }
    }
    (status, [(axum::http::header::CACHE_CONTROL, "no-store")], axum::Json(body)).into_response()
}

/// AW-PQC N4: lock ONE mail for its recipients with their own post-quantum keys (RFC 9980). The order is fixed:
///   1 the database plans (every key from the key log, never older than the sender's package allows: Max 30 s, Premium 120 s);
///   2 anybody without a key = nothing is locked and nothing is sent locked for only some (a half-locked mail would leak);
///   3 the engine checks every key itself (bytes, both signatures, a part that locks) and locks the mail in memory;
///   4 the database asks every key again THIS second and writes one chained line (SHA-256 AND SHA-512); a refusal there drops the locked bytes.
/// The plain words of the mail are never written to disk, a log or the database by this door.
async fn pqc_lock(proc: &str, org: &str, me: &str, input: &Value) -> Resp {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let simple = match proc {
        "mail.pqc.lock.mode" => Some(("pqc_lock_mode262", json!({ "p_org": org }))),
        "mail.pqc.lock.mode.set" => Some(("pqc_lock_mode_set262", json!({ "p_org": org, "p_actor": me, "p_mode": g("mode") }))),
        "mail.pqc.lock.receipt" => Some(("pqc_lock_receipt262", json!({ "p_org": org, "p_actor": me, "p_n": input.get("line").and_then(|v| v.as_i64()).unwrap_or(0) }))),
        _ => None,
    };
    if let Some((door, body)) = simple {
        return match crate::sb_rpc(door, body).await {
            Ok(Value::String(mode)) => crate::ok(json!({ "ok": true, "mode": mode })).into_response(),
            Ok(Value::Null) => pqc_lock_refusal("not_allowed", None).await,
            Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
            Ok(v) => pqc_lock_refusal(v.get("reason").and_then(|x| x.as_str()).unwrap_or("refused"), None).await,
            Err(e) => company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200)),
        };
    }
    let ask = match pqc_lock_ask(input) {
        Ok(a) => a,
        Err(reason) => return pqc_lock_refusal(reason, None).await,
    };
    let mut addrs = ask.to.clone();
    if let Some(f) = &ask.from {
        addrs.push(f.clone());
    }
    // the key log head is signed before the plan, so every key handed out sits under a signed head
    let _ = pqc_sign_log().await;
    let plan = match crate::sb_rpc("pqc_lock_plan262", json!({ "p_org": org, "p_actor": me, "p_addresses": addrs })).await {
        Ok(v) => v,
        Err(e) => return company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200)),
    };
    if plan.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return pqc_lock_refusal(plan.get("reason").and_then(|x| x.as_str()).unwrap_or("refused"), None).await;
    }
    let missing: Vec<String> = plan.get("missing").and_then(|v| v.as_array()).map(|a| a.iter().filter_map(|x| x.as_str().map(String::from)).collect()).unwrap_or_default();
    let missing_to: Vec<&String> = missing.iter().filter(|m| ask.to.contains(m)).collect();
    if !missing_to.is_empty() {
        let unlocked = plan.get("send_unlocked_allowed").and_then(|v| v.as_bool()).unwrap_or(false);
        return pqc_lock_refusal("key_missing", Some(json!({ "missing": missing_to, "send_unlocked_allowed": unlocked }))).await;
    }
    let items: Vec<Value> = plan.get("recipients").and_then(|v| v.as_array()).cloned().unwrap_or_default();
    let as_of = plan.get("as_of").and_then(|v| v.as_i64()).unwrap_or(0);
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0);
    let protected = ask.protected;
    let content = ask.content;
    let work = items.clone();
    // the locking is CPU work: off the async threads
    let locked = tokio::task::spawn_blocking(move || -> Result<(Vec<u8>, Vec<u8>), &'static str> {
        let mut rcpts = Vec::with_capacity(work.len());
        let mut algs: Vec<u8> = Vec::new();
        for it in &work {
            let r = pqc_lock_recipient(it, now)?;
            if !algs.contains(&r.alg) {
                algs.push(r.alg);
            }
            rcpts.push(r);
        }
        algs.sort_unstable();
        Ok((crate::pqclock_core::lock(&rcpts, &content)?, algs))
    })
    .await;
    let (bin, algs) = match locked {
        Ok(Ok(x)) => x,
        Ok(Err(reason)) => return pqc_lock_refusal(reason, None).await,
        Err(_) => return pqc_lock_refusal("lock_failed", None).await,
    };
    let (m256, m512) = {
        use sha2::{Digest, Sha256, Sha512};
        (hex(&Sha256::digest(&bin)), hex(&Sha512::digest(&bin)))
    };
    let rec_items: Vec<Value> = items.iter().map(|it| json!({ "address": it.get("address"), "fp": it.get("fp"), "ver": it.get("ver") })).collect();
    let rec = match crate::sb_rpc(
        "pqc_lock_record262",
        json!({ "p_org": org, "p_actor": me, "p_items": rec_items, "p_as_of": as_of, "p_msg256": m256, "p_msg512": m512, "p_size": bin.len(), "p_algs": algs }),
    )
    .await
    {
        Ok(v) => v,
        Err(e) => return company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200)),
    };
    if rec.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        // the locked bytes are dropped here: a key changed between the plan and this second, so nothing may leave
        return pqc_lock_refusal(rec.get("reason").and_then(|x| x.as_str()).unwrap_or("refused"), None).await;
    }
    crate::ok(json!({
        "ok": true, "locked": true, "armored": crate::pqclock_core::armor(&bin), "size": bin.len(), "msg256": m256, "msg512": m512,
        "locked_for": rec.get("locked_for"), "own_copy": ask.from.as_ref().map(|f| !missing.contains(f)).unwrap_or(false),
        "line": rec.get("line"), "h256": rec.get("h256"), "h512": rec.get("h512"), "at": rec.get("at"), "algs": algs,
        // subject and files locked inside: the mail is then sent with this outer subject and NO separate file
        "protected": protected, "outer_subject": if protected { Value::String(crate::pqclock_core::OUTER_SUBJECT.to_string()) } else { Value::Null },
    }))
    .into_response()
}

/// What the send gate hands the database (pure, tested): every recipient of the mail (to, cc and bcc), the body as typed, the web part, whether a file rides along,
/// and the age limit of the lock (15 minutes for a mail that leaves now or is put on hold now).
pub(crate) fn pqc_send_gate_body(org: &str, actor: &str, to: &[String], cc: &[String], bcc: &[String], input: &Value) -> Value {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let files = match input.get("attachment_ids") {
        Some(Value::Array(a)) => !a.is_empty(),
        Some(Value::String(x)) => !x.trim().is_empty(),
        _ => false,
    };
    let mut addrs: Vec<String> = Vec::new();
    for a in to.iter().chain(cc.iter()).chain(bcc.iter()) {
        let a = a.trim().to_lowercase();
        if !a.is_empty() && !addrs.contains(&a) {
            addrs.push(a);
        }
    }
    json!({ "p_org": org, "p_actor": actor, "p_body": g("body"), "p_html": g("html"), "p_addresses": addrs, "p_has_files": files, "p_fresh_s": 900 })
}

/// AW-PQC N4, THE SEND GATE (his word 22 Dec 2026 22:36 PKT: in the company mode "always lock" a mail without the lock is refused at once). Asked by mail.send and
/// mail.schedule BEFORE anything is stored or sent. None = the mail may go on (every company that did not choose always, and a locked mail of one that did).
/// Some = the refusal in plain words; nothing was stored and nothing was sent. The database decides (SQL E262 pqc_lock_send_gate262) and holds the same rule again
/// as a wall on the mail tables, so the old road is refused too. An engine in front of a database without the gate (E262 not yet run again) lets the mail go on as before.
pub async fn pqc_send_gate(org: &str, actor: &str, to: &[String], cc: &[String], bcc: &[String], input: &Value) -> Option<Resp> {
    match crate::sb_rpc("pqc_lock_send_gate262", pqc_send_gate_body(org, actor, to, cc, bcc, input)).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => None,
        Ok(v) => Some(pqc_lock_refusal(v.get("reason").and_then(|x| x.as_str()).unwrap_or("always_unlocked"), Some(json!({ "must_lock": true }))).await),
        Err(e) if pqc_door_missing(&e) => None,
        Err(e) => Some(company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200))),
    }
}

/// The four doors of the key log (SQL E261). Exact names only.
pub fn pqc_watch_owns(proc: &str) -> bool {
    matches!(proc, "mail.pqc.watch" | "mail.pqc.answer" | "mail.pqc.consistency" | "mail.pqc.still")
}

/// true only when the database says the function is not there yet (E261 not installed); every other fault stays a fault, so a broken log can never fall back quietly.
pub(crate) fn pqc_door_missing(e: &str) -> bool {
    e.contains("PGRST202")
}

/// SQL E261: signs the newest head of the mail key log with BOTH keys (Ed25519 AND ML-DSA-65) and stores it. The text is rebuilt here from checked parts and must equal
/// the database's. false = nothing signed (already signed, empty, signing off, or refused); the key itself is never undone by it.
async fn pqc_sign_log() -> bool {
    let Ok(next) = crate::sb_rpc("pqc_log_head_next261", json!({})).await else { return false };
    if next.get("ok").and_then(|v| v.as_bool()) != Some(true) {
        return false;
    }
    let g = |k: &str| next.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let size = next.get("tree_size").and_then(|v| v.as_i64()).unwrap_or(0);
    let (root, last512) = (g("root"), g("last512"));
    let Some(text) = dc::pqc_log_head_text(size, &root, &last512) else { return false };
    if text != g("text") {
        return false;
    }
    let nonce: String = root.chars().take(32).collect();
    let Some(sig) = crate::ansign_glue::sign_statement("/mail-key-log-head", &nonce, text.as_bytes()) else { return false };
    crate::sb_rpc("pqc_log_head_store261", json!({ "p_size": size, "p_root": root, "p_last512": last512, "p_sig": sig }))
        .await
        .map(|v| v.get("ok").and_then(|x| x.as_bool()) == Some(true))
        .unwrap_or(false)
}

/// true when an answer shows a line of the log that no signed head covers yet (pure, tested).
pub(crate) fn pqc_line_unsigned(v: &Value) -> bool {
    match v.get("line") {
        Some(l) if l.is_object() => !l.get("head").map(|h| h.is_object()).unwrap_or(false),
        _ => false,
    }
}

/// The body of one E261 door (pure, tested). The actor and the company are always the signed-in person's, never a field of the request.
pub(crate) fn pqc_watch_call(proc: &str, org: &str, me: &str, input: &Value) -> Option<(&'static str, Value)> {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").trim().to_string();
    let uuid = |s: &str| s.len() == 36 && s.bytes().all(|b| b.is_ascii_hexdigit() || b == b'-');
    match proc {
        "mail.pqc.watch" if uuid(&g("address_id")) => Some(("pqc_watch261", json!({ "p_org": org, "p_actor": me, "p_address_id": g("address_id"), "p_seen_fp": g("seen_fp") }))),
        "mail.pqc.answer" if uuid(&g("alert_id")) => Some(("pqc_watch_answer261", json!({ "p_org": org, "p_actor": me, "p_alert": g("alert_id"), "p_answer": g("answer") }))),
        "mail.pqc.consistency" => {
            let first = dc::company_seen_size(&g("first"))?;
            let second = if g("second").is_empty() { Value::Null } else { json!(dc::company_seen_size(&g("second"))?) };
            Some(("pqc_log_consistency261", json!({ "p_first": first, "p_second": second })))
        }
        "mail.pqc.still" if g("address").len() <= 320 && g("fp").len() == 64 => Some(("pqc_key_still261", json!({ "p_address": g("address"), "p_fp": g("fp") }))),
        _ => None,
    }
}

async fn pqc_watch(proc: &str, org: &str, me: &str, input: &Value) -> Resp {
    let Some((door, body)) = pqc_watch_call(proc, org, me, input) else {
        return company_refusal(400, "bad_request", "This could not be checked. Please try again.");
    };
    let mut v = match crate::sb_rpc(door, body.clone()).await {
        Ok(v) => v,
        Err(e) => return company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200)),
    };
    // REVIEW FIX: another request may have signed the same head a moment ago (pqc_sign_log then says false); ask again either way
    if proc == "mail.pqc.watch" && pqc_line_unsigned(&v) {
        let _ = pqc_sign_log().await;
        if let Ok(again) = crate::sb_rpc(door, body).await {
            v = again;
        }
    }
    if v.get("ok").and_then(|x| x.as_bool()) == Some(true) {
        return crate::ok(v).into_response();
    }
    let reason = v.get("reason").and_then(|x| x.as_str()).unwrap_or("refused").to_string();
    let words = match crate::sb_rpc("pqc_words261", json!({ "p_reason": reason })).await {
        Ok(Value::String(w)) => w,
        _ => "This could not be checked. Please try again.".to_string(),
    };
    company_refusal(if reason == "not_signed_yet" { 503 } else { pqc_status(&reason) }, &reason, &words)
}

/// The four doors of the RFC 9980 key directory (SQL E260). Exact names only.
pub fn pqc_owns(proc: &str) -> bool {
    matches!(proc, "mail.pqc.list" | "mail.pqc.publish" | "mail.pqc.revoke" | "mail.pqc.lookup")
}

/// N3: why this upload's own signatures do not hold, or None. An upload that is not readable base64 is left to the body check below (pure, tested).
pub(crate) fn pqc_key_signature_refusal(input: &Value) -> Option<&'static str> {
    use base64::Engine as _;
    let raw = input.get("key").and_then(|v| v.as_str()).unwrap_or("").chars().filter(|c| !c.is_ascii_whitespace()).collect::<String>();
    if raw.is_empty() || raw.len() > 90_000 {
        return None;
    }
    let bytes = base64::engine::general_purpose::STANDARD.decode(raw.as_bytes()).ok()?;
    if bytes.len() < 64 || bytes.len() > 65_536 {
        return None;
    }
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0);
    crate::pqcsig_core::verify_key(&bytes, now).err()
}

/// The body of pqc_key_publish260 for one request (pure, tested). The key comes as standard base64 of the binary transferable PUBLIC key; the database gets it as
/// a bytea hex literal. The publisher is always the signed-in person, never a field of the request. A key above 64 KiB or not base64 is refused here already.
pub(crate) fn pqc_publish_body(org: &str, me: &str, input: &Value) -> Option<Value> {
    use base64::Engine as _;
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let addr = g("address_id");
    if addr.len() != 36 || !addr.chars().all(|c| c.is_ascii_hexdigit() || c == '-') {
        return None;
    }
    let raw = g("key").chars().filter(|c| !c.is_ascii_whitespace()).collect::<String>();
    if raw.is_empty() || raw.len() > 90_000 {
        return None;
    }
    let bytes = base64::engine::general_purpose::STANDARD.decode(raw.as_bytes()).ok()?;
    if bytes.len() < 64 || bytes.len() > 65_536 {
        return None;
    }
    let hex: String = bytes.iter().map(|b| format!("{b:02x}")).collect();
    let dry = input.get("dry_run").and_then(|v| v.as_bool()).unwrap_or(false);
    Some(json!({ "p_org": org, "p_actor": me, "p_address_id": addr, "p_key": format!("\\x{hex}"), "p_dry": dry }))
}

fn pqc_status(reason: &str) -> u16 {
    match reason {
        "ok" => 200,
        "not_allowed" => 403,
        "plan_not_entitled" => 402,
        "not_found" => 404,
        "key_in_use" | "already_ended" => 409,
        "too_many" => 429,
        "off" => 503,
        _ => 422,
    }
}

/// The sender road (SQL E261): the key with its own time, a life of two minutes at most and its line of the signed log. Only while E261 is not installed at all the
/// plain E260 answer is given; any other fault is a refusal, never an older answer.
async fn pqc_lookup(address: &str) -> Resp {
    let ask = || crate::sb_rpc("pqc_key_fresh261", json!({ "p_address": address }));
    let mut got = ask().await;
    if matches!(&got, Ok(v) if pqc_line_unsigned(v)) {
        let _ = pqc_sign_log().await;
        got = ask().await;
    }
    if matches!(&got, Err(e) if pqc_door_missing(e)) {
        got = crate::sb_rpc("pqc_key_lookup260", json!({ "p_address": address })).await;
    }
    match got {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
        Ok(v) if v.get("reason").and_then(|x| x.as_str()) == Some("off") => company_refusal(503, "off", "This is paused for a moment. Please try again later."),
        Ok(_) => company_refusal(404, "not_found", "No key was found for this address."),
        Err(e) => company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200)),
    }
}

async fn pqc(proc: &str, org: &str, me: &str, input: &Value) -> Resp {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let call = match proc {
        "mail.pqc.list" => Some(("pqc_keys_list260", json!({ "p_org": org, "p_actor": me }))),
        "mail.pqc.lookup" => return pqc_lookup(&g("address")).await,
        "mail.pqc.revoke" => Some(("pqc_key_revoke260", json!({ "p_org": org, "p_actor": me, "p_key_id": g("key_id"), "p_reason": g("reason") }))),
        _ => {
            // AW-PQC N3: the key's own signatures (ML-DSA AND EdDSA, both) are checked here, before the database is asked to take the key.
            if let Some(reason) = pqc_key_signature_refusal(input) {
                return company_refusal(422, reason, crate::pqcsig_core::words(reason));
            }
            pqc_publish_body(org, me, input).map(|b| ("pqc_key_publish260", b))
        }
    };
    let Some((door, body)) = call else {
        return company_refusal(400, "bad_key", "This key could not be read. Upload the public key file (binary or base64).");
    };
    let v = match crate::sb_rpc(door, body).await {
        Ok(v) => v,
        Err(e) => return company_refusal(503, "pqc_not_ready", &dc::one_line(&dc::no_address(&e), 200)),
    };
    let ok = v.get("ok").and_then(|x| x.as_bool()).unwrap_or(false);
    let reason = v.get("reason").and_then(|x| x.as_str()).unwrap_or(if ok { "ok" } else { "refused" }).to_string();
    let status = if ok { 200 } else { pqc_status(&reason) };
    if status == 200 {
        // SQL E261: the publish or revoke is a new line of the key log; its head is signed now. A failure never undoes the key: the next look signs it.
        if matches!(proc, "mail.pqc.publish" | "mail.pqc.revoke") && v.get("dry_run").is_none() {
            pqc_sign_log().await;
        }
        return crate::ok(v).into_response();
    }
    let words = match crate::sb_rpc("pqc_reason_words260", json!({ "p_reason": reason })).await {
        Ok(Value::String(w)) => w,
        _ => "This key could not be accepted.".to_string(),
    };
    company_refusal(status, &reason, &words)
}

/// The six doors of "Create your company account" (SQL E257, and the signed receipt of SQL E258). Exact names only.
pub fn company_owns(proc: &str) -> bool {
    matches!(proc, "mail.company.offer" | "mail.company.check" | "mail.company.create" | "mail.company.state" | "mail.company.retry" | "mail.company.receipt" | "mail.company.witness" | "mail.company.seal")
}

/// The body of org_address_create (E15 + E243 owner rule) for one request (pure, tested): a mailbox with no owner given gets the
/// person who makes it as owner; shared and alias addresses keep the old behaviour (no owner unless one is given).
// ── Business Max mailbox (his 23 Dec 2026 00:05 word: demo v3 APPROVED) ─────────────────────────────────────────────────
// Views Starred, All Mail and Scheduled, select-and-mark-read, and the label doors (create, rename, remove).
// Business Max only: every other package answers 403 and keeps its own mailbox exactly as it was.

/// The Max mailbox doors. Exact names only.
pub fn max_owns(proc: &str) -> bool {
    matches!(
        proc,
        "mail.threads" | "mail.max.read" | "mail.max.labels.create" | "mail.max.labels.rename" | "mail.max.labels.delete" | "mail.max.flag" | "mail.max.counts" | "mail.max.subs" | "mail.max.unsubscribe" | "mail.max.nudges"
    )
}

/// One row of the thread list, the same shape the old road answers (so the screen reads both the same way).
pub(crate) fn max_thread_item(t: &Value, labels: Vec<Value>) -> Value {
    let unread = t.get("unread").and_then(|v| v.as_bool()).or_else(|| t.get("is_unread").and_then(|v| v.as_bool())).unwrap_or(false);
    json!({
        "id": t.get("id"),
        "subject": t.get("subject").and_then(|v| v.as_str()).unwrap_or(""),
        "snippet": t.get("snippet"),
        "from_name": t.get("from_name"),
        "from_address": t.get("from_address").and_then(|v| v.as_str()).unwrap_or(""),
        "account_id": t.get("account_id"),
        "account_address": t.get("mailbox_address"),
        "message_count": t.get("message_count").and_then(|v| v.as_i64()).unwrap_or(0),
        "unread": unread,
        "starred": t.get("starred").and_then(|v| v.as_bool()).unwrap_or(false),
        "has_attachments": t.get("has_attachments").and_then(|v| v.as_bool()).unwrap_or(false),
        "important": t.get("max_important").and_then(|v| v.as_bool()).unwrap_or(false),
        "purchase": t.get("max_purchase").and_then(|v| v.as_bool()).unwrap_or(false),
        "status": t.get("status").and_then(|v| v.as_str()).or_else(|| t.get("state").and_then(|v| v.as_str())).unwrap_or("open"),
        "assignee": t.get("assignee"),
        "labels": labels,
        "category": t.get("category"),
        "snoozed_until": t.get("snoozed_until"),
        "last_message_at": t.get("last_message_at").cloned().or_else(|| t.get("created_at").cloned()),
    })
}


/// Thread ids out of the request, as text (the core checks every one).
pub(crate) fn max_raw_ids(input: &Value) -> Vec<String> {
    input.get("ids").and_then(|v| v.as_array()).map(|a| a.iter().map(|x| x.as_str().unwrap_or("").to_string()).collect()).unwrap_or_default()
}

fn max_fail(status: StatusCode, code: &str, words: &str) -> Resp {
    crate::err(status, code, words).into_response()
}

async fn max_delete(path: &str) -> Result<(), String> {
    let (url, key) = crate::sb().ok_or_else(|| "supabase_not_configured".to_string())?;
    let res = crate::http()
        .delete(format!("{url}/rest/v1/{path}"))
        .header("apikey", &key)
        .header("authorization", format!("Bearer {key}"))
        .send()
        .await
        .map_err(|e| e.to_string())?;
    if res.status().is_success() { Ok(()) } else { Err(format!("delete {}", res.status())) }
}

async fn max_labels_for(ids: &[String]) -> std::collections::HashMap<String, Vec<Value>> {
    let mut map: std::collections::HashMap<String, Vec<Value>> = std::collections::HashMap::new();
    if ids.is_empty() {
        return map;
    }
    let Ok(rows) = crate::sb_select(&format!("mail_thread_labels?select=thread_id,mail_labels(name)&thread_id=in.({})", ids.join(","))).await else {
        return map;
    };
    for r in rows.as_array().cloned().unwrap_or_default() {
        let tid = r.get("thread_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
        if let Some(n) = r.get("mail_labels").and_then(|v| v.get("name")).and_then(|v| v.as_str()) {
            if !tid.is_empty() {
                map.entry(tid).or_default().push(Value::String(n.to_string()));
            }
        }
    }
    map
}

async fn max_label_of_org(org: &str, id: &str) -> bool {
    dc::max_uuid_ok(id) && crate::sb_count(&format!("mail_labels?select=id&org_id=eq.{org}&id=eq.{id}")).await.unwrap_or(0) > 0
}

async fn max_mailbox(proc: &str, me: &crate::MailMe, input: &Value) -> Resp {
    let plan = crate::sb_rpc("resolve_plan", json!({ "_user_id": me.id, "_email": me.email }))
        .await
        .ok()
        .and_then(|v| v.as_str().map(|s| s.to_string()))
        .unwrap_or_default();
    if !dc::max_plan_ok(&plan) {
        return max_fail(StatusCode::FORBIDDEN, "feature_not_available", "This part of the mailbox is included in Business Max.");
    }
    let org = me.org_id.as_str();
    let st = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    match proc {
        "mail.threads" => {
            let view = st("folder");
            let only: Option<Vec<String>> = if view == "scheduled" {
                let now = crate::mailx_core::iso_prefix(std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0));
                let rows = match crate::sb_select(&format!("mail_messages?select=thread_id&org_id=eq.{org}&scheduled_at=gt.{now}&limit=500")).await {
                    Ok(v) => v,
                    Err(e) => return max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
                };
                let mut ids: Vec<String> = Vec::new();
                for r in rows.as_array().cloned().unwrap_or_default() {
                    if let Some(t) = r.get("thread_id").and_then(|v| v.as_str()) {
                        if dc::max_uuid_ok(t) && !ids.iter().any(|x| x == t) {
                            ids.push(t.to_string());
                        }
                    }
                }
                if ids.is_empty() {
                    return crate::ok(json!({ "threads": [] })).into_response();
                }
                Some(ids)
            } else {
                None
            };
            let Some(path) = dc::max_view_path(org, &view, &st("account"), &st("category"), &st("q"), only.as_deref()) else {
                return max_fail(StatusCode::BAD_REQUEST, "bad_request", "This folder is not known.");
            };
            let rows = match crate::sb_select(&path).await {
                Ok(v) => v.as_array().cloned().unwrap_or_default(),
                Err(e) => return max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            };
            let ids: Vec<String> = rows.iter().filter_map(|t| t.get("id")?.as_str().map(|s| s.to_string())).collect();
            let lmap = max_labels_for(&ids).await;
            let threads: Vec<Value> = rows
                .iter()
                .map(|t| {
                    let id = t.get("id").and_then(|v| v.as_str()).unwrap_or("");
                    max_thread_item(t, lmap.get(id).cloned().unwrap_or_default())
                })
                .collect();
            crate::ok(json!({ "threads": threads })).into_response()
        }
        "mail.max.read" => {
            let Some(ids) = dc::max_ids(&max_raw_ids(input), 200) else {
                return max_fail(StatusCode::BAD_REQUEST, "ids_required", "Select one or more messages.");
            };
            let unread = input.get("unread").and_then(|v| v.as_bool()).unwrap_or(false);
            match crate::sb_patch(&format!("mail_threads?org_id=eq.{org}&id=in.({})", ids.join(",")), json!({ "unread": unread })).await {
                Ok(_) => crate::ok(json!({ "ok": true, "count": ids.len(), "unread": unread })).into_response(),
                Err(e) => max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            }
        }
        "mail.max.labels.create" => {
            let name = match dc::max_label_name(&st("name")) {
                Ok(n) => n,
                Err(w) => return max_fail(StatusCode::BAD_REQUEST, "label_name", w),
            };
            if crate::sb_count(&format!("mail_labels?select=id&org_id=eq.{org}&name=eq.{}", dc::max_pct(&name))).await.unwrap_or(0) > 0 {
                return max_fail(StatusCode::CONFLICT, "label_exists", "A label with this name already exists.");
            }
            match crate::sb_insert("mail_labels?select=id,name,colour", json!({ "org_id": org, "name": name })).await {
                Ok(v) => crate::ok(json!({ "label": v.as_array().and_then(|a| a.first()).cloned().unwrap_or(v) })).into_response(),
                Err(e) => max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            }
        }
        "mail.max.labels.rename" => {
            let id = st("id");
            if !max_label_of_org(org, &id).await {
                return max_fail(StatusCode::NOT_FOUND, "not_found", "This label was not found.");
            }
            let name = match dc::max_label_name(&st("name")) {
                Ok(n) => n,
                Err(w) => return max_fail(StatusCode::BAD_REQUEST, "label_name", w),
            };
            if crate::sb_count(&format!("mail_labels?select=id&org_id=eq.{org}&name=eq.{}&id=neq.{id}", dc::max_pct(&name))).await.unwrap_or(0) > 0 {
                return max_fail(StatusCode::CONFLICT, "label_exists", "A label with this name already exists.");
            }
            match crate::sb_patch(&format!("mail_labels?id=eq.{id}&org_id=eq.{org}"), json!({ "name": name })).await {
                Ok(_) => crate::ok(json!({ "ok": true, "id": id, "name": name })).into_response(),
                Err(e) => max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            }
        }
        "mail.max.labels.delete" => {
            let id = st("id");
            if !max_label_of_org(org, &id).await {
                return max_fail(StatusCode::NOT_FOUND, "not_found", "This label was not found.");
            }
            // The label leaves the mail; the mail itself is never touched or removed.
            if let Err(e) = max_delete(&format!("mail_thread_labels?label_id=eq.{id}")).await {
                return max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e);
            }
            match max_delete(&format!("mail_labels?id=eq.{id}&org_id=eq.{org}")).await {
                Ok(()) => crate::ok(json!({ "ok": true, "id": id })).into_response(),
                Err(e) => max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            }
        }
        // E263 (approved demo v3): Important / Purchases flags, the "N new" counts, Manage subscriptions. Every door asks the database for the signed-in person's own company.
        "mail.max.flag" => {
            let Some(ids) = dc::max_ids(&max_raw_ids(input), 200) else {
                return max_fail(StatusCode::BAD_REQUEST, "ids_required", "Select one or more messages.");
            };
            let flag = st("flag");
            if flag != "important" && flag != "purchase" {
                return max_fail(StatusCode::BAD_REQUEST, "bad_flag", "This mark is not known.");
            }
            let on = input.get("on").and_then(|v| v.as_bool()).unwrap_or(false);
            max_door("mail_max_flag_set263", json!({ "p_org": org, "p_user": me.id, "p_ids": ids, "p_flag": flag, "p_on": on })).await
        }
        "mail.max.counts" => max_door("mail_max_counts263", json!({ "p_org": org, "p_user": me.id })).await,
        "mail.max.subs" => max_door("mail_max_subs263", json!({ "p_org": org, "p_user": me.id })).await,
        // his 23 Dec 2026 02:18 list: mails you sent that got no answer for N days (default 3, 1 to 14), E264 mail_nudges264
        "mail.max.nudges" => {
            let days = input.get("days").and_then(|v| v.as_i64()).unwrap_or(3);
            if !(1..=14).contains(&days) {
                return max_fail(StatusCode::BAD_REQUEST, "bad_days", "Choose between 1 and 14 days.");
            }
            max_door("mail_nudges264", json!({ "p_org": org, "p_user": me.id, "p_email": me.email, "p_days": days })).await
        }
        "mail.max.unsubscribe" => {
            let id = st("id");
            if !dc::max_uuid_ok(&id) {
                return max_fail(StatusCode::BAD_REQUEST, "bad_request", "This sender was not found.");
            }
            max_door("mail_max_unsubscribe263", json!({ "p_org": org, "p_user": me.id, "p_id": id })).await
        }
        _ => max_fail(StatusCode::NOT_FOUND, "procedure_not_in_rust", "Unknown procedure"),
    }
}

/// One E263 door: a refusal comes back as data and is turned into plain words; a missing E263 says "not ready", never a made-up answer.
async fn max_door(fname: &str, body: Value) -> Resp {
    match crate::sb_rpc(fname, body).await {
        Ok(v) => {
            if v.get("ok").and_then(|x| x.as_bool()) == Some(false) {
                let reason = v.get("reason").and_then(|x| x.as_str()).unwrap_or("not_allowed");
                let (status, words) = dc::max_door_refusal(reason);
                return max_fail(status_of(status), reason, words);
            }
            crate::ok(v).into_response()
        }
        Err(e) if e.contains("PGRST202") || e.contains("does not exist") => max_fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This part is being set up. Please try again in a minute."),
        Err(e) => max_fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
    }
}

fn status_of(code: u16) -> StatusCode {
    StatusCode::from_u16(code).unwrap_or(StatusCode::BAD_REQUEST)
}

pub(crate) fn address_create_body(org: &str, me: &str, input: &Value) -> Value {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let kind = if g("kind").is_empty() { "mailbox".to_string() } else { g("kind") };
    let mut body = json!({ "_org": org, "_domain_id": g("domain_id"), "_local": g("local_part"), "_kind": kind });
    if !g("owner_user_id").is_empty() {
        body["_owner"] = json!(g("owner_user_id"));
    } else if kind == "mailbox" {
        body["_owner"] = json!(me);
    }
    if !g("alias_target").is_empty() {
        body["_alias_target"] = json!(g("alias_target"));
    }
    body
}

/// The body of org_address_owner_set243 (pure, tested): default owner = the manager who presses the button.
pub(crate) fn owner_set_body(org: &str, me: &str, input: &Value) -> Value {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let owner = if g("owner_user_id").is_empty() { me.to_string() } else { g("owner_user_id") };
    json!({ "p_org": org, "p_address": g("address_id"), "p_owner": owner, "p_actor": me })
}

/// The server's OWN resolver (/etc/resolv.conf: Hetzner / systemd-resolved), never an outside DNS company (his vendor law; 15 Dec 2026, E243).
/// Used only to find the zone and its nameservers and for the "is it spreading" view; the decision comes from the domain's own nameservers.
/// `DNSAUTH_RESOLVERS="127.0.0.1:5353"` replaces the list in tests.
fn resolvers() -> Vec<SocketAddr> {
    let env = std::env::var("DNSAUTH_RESOLVERS").unwrap_or_default();
    let list: Vec<SocketAddr> = env.split(',').filter_map(|s| s.trim().parse().ok()).collect();
    if !list.is_empty() {
        return list;
    }
    own_resolvers(&std::fs::read_to_string("/etc/resolv.conf").unwrap_or_default())
}

/// The `nameserver` lines of a resolv.conf text (pure, tested).
fn own_resolvers(text: &str) -> Vec<SocketAddr> {
    text.lines()
        .filter_map(|l| l.trim().strip_prefix("nameserver").map(|x| x.trim().to_string()))
        .filter_map(|ip| ip.parse::<std::net::IpAddr>().ok().map(|a| SocketAddr::new(a, 53)))
        .collect()
}

/// Test mein authoritative server ka port badalna (asli duniya mein hamesha 53).
fn ns_port() -> u16 {
    std::env::var("DNSAUTH_NS_PORT").ok().and_then(|p| p.parse().ok()).unwrap_or(53)
}

fn qid() -> u16 {
    let n = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(7);
    (n ^ (n >> 16)) as u16
}

async fn tcp_query(server: SocketAddr, pkt: &[u8], id: u16) -> Option<Reply> {
    let fut = async {
        let mut s = TcpStream::connect(server).await.ok()?;
        let mut framed = Vec::with_capacity(pkt.len() + 2);
        framed.extend_from_slice(&(pkt.len() as u16).to_be_bytes());
        framed.extend_from_slice(pkt);
        s.write_all(&framed).await.ok()?;
        let mut len = [0u8; 2];
        s.read_exact(&mut len).await.ok()?;
        let n = u16::from_be_bytes(len) as usize;
        let mut buf = vec![0u8; n];
        s.read_exact(&mut buf).await.ok()?;
        dc::parse_reply(&buf).filter(|r| r.id == id)
    };
    tokio::time::timeout(STEP, fut).await.ok().flatten()
}

/// Ek sawal ek server se. UDP, kata ho to TCP.
async fn query(server: SocketAddr, name: &str, qtype: u16, recurse: bool) -> Option<Reply> {
    let id = qid();
    let pkt = dc::build_query(id, name, qtype, recurse);
    let udp = async {
        let sock = UdpSocket::bind(("0.0.0.0", 0)).await.ok()?;
        sock.send_to(&pkt, server).await.ok()?;
        let mut buf = vec![0u8; 4096];
        loop {
            let (n, from) = sock.recv_from(&mut buf).await.ok()?;
            if from.ip() != server.ip() {
                continue; // kisi aur ka packet — nazar-andaaz (spoofing se bachav)
            }
            if let Some(r) = dc::parse_reply(&buf[..n]) {
                if r.id == id {
                    return Some(r);
                }
            }
        }
    };
    let r = tokio::time::timeout(STEP, udp).await.ok().flatten()?;
    if r.truncated { tcp_query(server, &pkt, id).await.or(Some(r)) } else { Some(r) }
}

/// Recursive resolver se (pehla jo jawab de).
async fn ask_resolver(name: &str, qtype: u16) -> Option<Reply> {
    for r in resolvers() {
        if let Some(rep) = query(r, name, qtype, true).await {
            if rep.rcode == 0 || rep.rcode == 3 {
                return Some(rep);
            }
        }
    }
    None
}

/// Zone (jahan NS records hain) + uske nameservers ke IPv4. Subdomain (mail.acme.co.uk) par bhi sahi zone (acme.co.uk).
pub async fn zone_nameservers(domain: &str) -> Option<(String, Vec<(String, Vec<Ipv4Addr>)>)> {
    for cand in dc::zone_candidates(domain) {
        let Some(rep) = ask_resolver(&cand, dc::T_NS).await else { continue };
        let names: Vec<String> = rep
            .answers
            .iter()
            .filter(|rr| rr.name == cand)
            .filter_map(|rr| match &rr.data {
                dc::Data::Ns(h) => Some(h.clone()),
                _ => None,
            })
            .collect();
        if names.is_empty() {
            continue;
        }
        let mut out = Vec::new();
        for ns in names.into_iter().take(MAX_NS) {
            let mut ips: Vec<Ipv4Addr> = dc::a_records(&rep, &ns).into_iter().map(Ipv4Addr::from).collect();
            if ips.is_empty() {
                if let Some(a) = ask_resolver(&ns, dc::T_A).await {
                    ips = dc::a_records(&a, &ns).into_iter().map(Ipv4Addr::from).collect();
                }
            }
            if !ips.is_empty() {
                out.push((ns, ips));
            }
        }
        if !out.is_empty() {
            return Some((cand, out));
        }
    }
    None
}

/// Har nameserver se ek saath; jo authoritative (AA) jawab de wahi ginti mein. Wapas: (har NS ka jawab, kitne NS ne jawab diya)
async fn ask_authoritative(ns: &[(String, Vec<Ipv4Addr>)], name: &str, qtype: u16) -> (Vec<Reply>, usize) {
    let port = ns_port();
    let futs = ns.iter().map(|(_, ips)| {
        let ip = ips[0];
        let name = name.to_string();
        async move { query(SocketAddr::from((ip, port)), &name, qtype, false).await }
    });
    let all = futures_join(futs.collect()).await;
    let answered: Vec<Reply> = all.into_iter().flatten().filter(|r| r.authoritative && (r.rcode == 0 || r.rcode == 3)).collect();
    let n = answered.len();
    (answered, n)
}

/// `futures::join_all` ke baghair (koi naya crate nahi): har future alag task, phir intezar.
async fn futures_join<F>(futs: Vec<F>) -> Vec<Option<Reply>>
where
    F: std::future::Future<Output = Option<Reply>> + Send + 'static,
{
    let handles: Vec<_> = futs.into_iter().map(tokio::spawn).collect();
    let mut out = Vec::with_capacity(handles.len());
    for h in handles {
        out.push(h.await.ok().flatten());
    }
    out
}

fn uniq_txt(rs: &[Reply], name: &str) -> Vec<String> {
    let mut v: Vec<String> = rs.iter().flat_map(|r| dc::txts(r, name)).collect();
    v.sort();
    v.dedup();
    v
}

async fn sent_threads(token: &str, input: &Value) -> Option<Resp> {
    let requested = input.get("org_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let me = crate::mail_identity(token, &requested).await.ok()?;
    let st = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let path = dc::sent_view_path(&me.org_id, &st("account"), &st("category"), &st("q"))?;
    let rows = crate::sb_select(&path).await.ok()?.as_array().cloned().unwrap_or_default();
    let ids: Vec<String> = rows.iter().filter_map(|t| t.get("id")?.as_str().map(|s| s.to_string())).collect();
    let lmap = max_labels_for(&ids).await;
    let threads: Vec<Value> = rows
        .iter()
        .map(|t| {
            let id = t.get("id").and_then(|v| v.as_str()).unwrap_or("");
            max_thread_item(t, lmap.get(id).cloned().unwrap_or_default())
        })
        .collect();
    Some(crate::ok(json!({ "threads": threads })).into_response())
}

/// One list item per draft: the newest version only, newest draft first, at most 100; a search matches subject, recipient or text.
pub(crate) fn drafts_items(rows: &[Value], q: &str) -> Vec<Value> {
    let needle = q.trim().to_lowercase();
    let mut seen: std::collections::HashSet<String> = std::collections::HashSet::new();
    let mut out = Vec::new();
    for r in rows {
        let id = r.get("draft_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
        if !dc::max_uuid_ok(&id) || !seen.insert(id.clone()) {
            continue;
        }
        let g = |k: &str| r.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
        let (subject, body, to) = (g("subject"), g("body"), g("to"));
        if subject.trim().is_empty() && body.trim().is_empty() && to.trim().is_empty() {
            continue;
        }
        if !needle.is_empty() && ![&subject, &body, &to].iter().any(|t| t.to_lowercase().contains(&needle)) {
            continue;
        }
        let snippet: String = body.split_whitespace().collect::<Vec<_>>().join(" ").chars().take(180).collect();
        out.push(json!({
            "id": id, "draft": true, "subject": subject, "snippet": snippet,
            "from_name": Value::Null, "from_address": if to.is_empty() { "No recipient yet".to_string() } else { format!("To: {to}") },
            "draft_to": to, "draft_cc": g("cc"), "draft_body": body,
            "message_count": 1, "unread": false, "starred": false, "has_attachments": false, "important": false, "purchase": false,
            "status": "open", "labels": [], "category": "primary", "snoozed_until": Value::Null,
            "last_message_at": r.get("saved_at").cloned().unwrap_or(Value::Null),
        }));
        if out.len() >= 100 {
            break;
        }
    }
    out
}

async fn drafts_threads(token: &str, input: &Value) -> Option<Resp> {
    let requested = input.get("org_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let me = crate::mail_identity(token, &requested).await.ok()?;
    let path = dc::drafts_view_path(&me.org_id, &me.id)?;
    let rows = crate::sb_select(&path).await.ok()?.as_array().cloned().unwrap_or_default();
    let q = input.get("q").and_then(|v| v.as_str()).unwrap_or("");
    Some(crate::ok(json!({ "threads": drafts_items(&rows, q) })).into_response())
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) {
        return crate::err(StatusCode::NOT_FOUND, "procedure_not_in_rust", "Unknown procedure").into_response();
    }
    // Business Max mailbox: only the three Max views are answered here; every other folder goes to the old road exactly as before.
    // SENT for every package (SQL E263 6l): the conversations you wrote in, also when a reply brought them back to the Inbox. If the column is not
    // there yet (SQL not run) or anything fails, the old road answers exactly as before.
    if proc == "mail.threads" && input.get("folder").and_then(|v| v.as_str()) == Some("sent") {
        if let Some(r) = sent_threads(token, input).await {
            return r;
        }
        return crate::mailx_glue::dispatch(proc, token, input).await;
    }
    // DRAFTS for every package: the drafts you saved (mail_drafts_versions), newest first; the old road answers if anything fails.
    if proc == "mail.threads" && input.get("folder").and_then(|v| v.as_str()) == Some("drafts") {
        if let Some(r) = drafts_threads(token, input).await {
            return r;
        }
        return crate::mailx_glue::dispatch(proc, token, input).await;
    }
    if proc == "mail.threads" && dc::max_view_filter(input.get("folder").and_then(|v| v.as_str()).unwrap_or("")).is_none() {
        return crate::mailx_glue::dispatch(proc, token, input).await;
    }
    let requested = input.get("org_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let me = match crate::mail_identity(token, &requested).await {
        Ok(me) => me,
        Err((status, code, detail)) => return crate::err(status, code, &detail).into_response(),
    };
    if max_owns(proc) {
        return max_mailbox(proc, &me, input).await;
    }
    // SQL E271: read receipts. The database decides (the reader's own setting, the sender's own request, once only); the engine sends through the local mail server.
    if proc == "mail.receipts.send" {
        return receipts_send(&me.id, &me.email, input).await;
    }
    // SQL E260: the owner of a mailbox (a plain member) publishes his own key; the database checks owner or manager and the plan itself.
    if pqc_watch_owns(proc) {
        return pqc_watch(proc, &me.org_id, &me.id, input).await;
    }
    if pqc_owns(proc) {
        return pqc(proc, &me.org_id, &me.id, input).await;
    }
    // SQL E266: the key directory screen; a member hides or shows his own mailbox, the database checks owner or manager and the package itself.
    if wkd_owns(proc) {
        return wkd(proc, &me.org_id, &me.id, input).await;
    }
    // SQL E262: a member locks his own mail; the database checks the package, the membership and every key itself.
    if pqc_lock_owns(proc) {
        return pqc_lock(proc, &me.org_id, &me.id, input).await;
    }
    if !crate::mail_can_manage(&me.org_id, &me.id).await {
        return crate::forbidden();
    }
    if company_owns(proc) {
        return company(proc, &me.org_id, &me.id, input).await;
    }
    if proc == "mail.addresses.create" || proc == "mail.addresses.setOwner" {
        let (door, body) = if proc == "mail.addresses.create" {
            ("org_address_create", address_create_body(&me.org_id, &me.id, input))
        } else {
            ("org_address_owner_set243", owner_set_body(&me.org_id, &me.id, input))
        };
        return match crate::sb_rpc(door, body).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => crate::err(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e).into_response(),
        };
    }
    let id = input.get("domain_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    if proc == "mail.domains.lookup" {
        return match lookup(&me.org_id, &id).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => crate::err(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e).into_response(),
        };
    }
    if proc == "mail.domains.proofs" {
        return match crate::sb_rpc("org_domain_proofs243", json!({ "p_org": me.org_id, "p_domain": id })).await {
            Ok(v) => crate::ok(json!({ "ok": true, "proofs": v })).into_response(),
            // before SQL E243 is installed there is no proof list: an empty list, never an error on the page
            Err(_) => crate::ok(json!({ "ok": true, "proofs": [] })).into_response(),
        };
    }
    match verify(&me.org_id, &me.id, &id).await {
        Ok(v) => crate::ok(v).into_response(),
        Err(e) => crate::err(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e).into_response(),
    }
}

/// What the page needs to help a person at step 2 (which DNS provider, is there mail on the domain already), asked through the server's OWN
/// resolver. Only for a domain that is in the caller's company (never an open DNS relay). No outside DNS service sees the customer's domain.
async fn lookup(org: &str, id: &str) -> Result<Value, String> {
    let list = crate::sb_rpc("org_domain_list", json!({ "_org": org })).await?;
    let Some(d) = list.as_array().and_then(|a| a.iter().find(|x| x.get("id").and_then(|v| v.as_str()) == Some(id))).cloned() else {
        return Ok(json!({ "ok": false, "error": "domain_not_found" }));
    };
    let Some(dom) = dc::clean_domain(d.get("domain").and_then(|v| v.as_str()).unwrap_or("")) else {
        return Ok(json!({ "ok": false, "error": "domain_invalid" }));
    };
    let mut ns: Vec<String> = Vec::new();
    for cand in dc::zone_candidates(&dom) {
        if let Some(rep) = ask_resolver(&cand, dc::T_NS).await {
            ns = dc::ns_names(&rep);
            if !ns.is_empty() {
                break;
            }
        }
    }
    let (mx, txt) = tokio::join!(ask_resolver(&dom, dc::T_MX), ask_resolver(&dom, dc::T_TXT));
    let mx: Vec<String> = mx.as_ref().map(dc::mxs).unwrap_or_default().into_iter().map(|(_, h)| h).collect();
    let txt: Vec<String> = txt.as_ref().map(|r| dc::txts(r, &dom)).unwrap_or_default();
    // AW-DNS-PROVIDERS (16 Dec 2026, his word): WHICH provider carries the domain is decided by SQL E247 from the nameservers we just read
    // (dns_provider_seen_record247 -> dns_provider_match247, his list; a change is recorded append-only, the names only as SHA-256).
    // This answer travels the signed mail. road (Ed25519 AND ML-DSA-65 + HMAC-SHA256 + the SHA-512 seal, checked by the Rust WASM kernel).
    // Before E247 is installed, or on any fault, the provider is "none" and the page shows the general steps (by hand); the lookup never fails for it.
    let provider = if ns.is_empty() {
        provider_none("no_nameservers")
    } else {
        match crate::sb_rpc("dns_provider_seen_record247", json!({ "_domain_id": id, "_ns": ns })).await {
            Ok(v) => provider_from_rows(&v),
            Err(_) => provider_none("registry_unavailable"),
        }
    };
    Ok(json!({ "ok": true, "domain": dom, "ns": ns, "mx": mx, "txt": txt, "source": "own_resolver", "provider": provider }))
}

/// "By hand": no provider is named (pure).
pub(crate) fn provider_none(why: &str) -> Value {
    json!({ "slug": null, "name": null, "login_url": null, "verdict": "none", "source": why })
}

/// The answer of dns_provider_seen_record247 (one row) in the shape the page reads (pure, tested). Only the verdict "match" names a provider;
/// a refused call (unknown or removed domain) or a damaged row is "none". The login link is passed only when it is plain https with no user part
/// or port (the database already refuses anything else; this is the second lock).
pub(crate) fn provider_from_rows(v: &Value) -> Value {
    let row = match v.as_array().and_then(|a| a.first()).or_else(|| v.as_object().map(|_| v)) {
        Some(r) => r,
        None => return provider_none("registry_empty"),
    };
    if let Some(why) = row.get("refused").and_then(|x| x.as_str()) {
        return provider_none(why);
    }
    let s = |k: &str| row.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    let verdict = s("verdict");
    let slug = s("slug");
    let slug_ok = !slug.is_empty() && slug.len() <= 40 && slug.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-');
    if verdict != "match" || !slug_ok {
        let v = if ["partial", "mixed", "none"].contains(&verdict.as_str()) { verdict } else { "none".to_string() };
        return json!({ "slug": null, "name": null, "login_url": null, "verdict": v, "source": "E247" });
    }
    let url = s("login_url");
    let url_ok = url.starts_with("https://")
        && url.len() <= 300
        && !url[8..].contains('@')
        && !url[8..].split('/').next().unwrap_or("").contains(':')
        && !url.contains('?')
        && !url.contains('#');
    json!({
        "slug": slug, "name": s("display_name"), "login_url": if url_ok { Value::String(url) } else { Value::Null },
        "verdict": "match", "source": "E247",
    })
}

/// The canonical evidence text of ONE check (pure, tested): what was asked and what the DNS answered, one fact per line, sorted, so the same DNS
/// always gives the same SHA-256 and SHA-512. The verify token and the records are inside the hashed text only; the ledger stores the two hashes.
pub(crate) fn evidence_text(dom: &str, source: &str, zone: &str, ns: &[String], facts: &[(&str, Vec<String>)]) -> String {
    let mut lines = vec![format!("anexo-domain-evidence-v1"), format!("domain:{dom}"), format!("source:{source}"), format!("zone:{zone}")];
    let mut n: Vec<String> = ns.to_vec();
    n.sort();
    n.dedup();
    lines.extend(n.into_iter().map(|x| format!("ns:{x}")));
    for (k, vals) in facts {
        let mut v = vals.clone();
        v.sort();
        v.dedup();
        if v.is_empty() {
            lines.push(format!("{k}:-"));
        }
        lines.extend(v.into_iter().map(|x| format!("{k}:{x}")));
    }
    lines.join("\n")
}

/// The text the engine signs for a head of a company's domain chain (the same text as SQL org_domain_head_text243).
pub(crate) fn head_text(org: &str, size: i64, root: &str, last512: &str) -> String {
    format!("anexo-domain-head-v1\n{org}\n{size}\n{root}\n{last512}")
}

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

/// The first published DMARC record (v=DMARC1 ...) of a list of TXT values.
pub(crate) fn dmarc_record(values: &[String]) -> Option<String> {
    values.iter().find(|v| v.trim_start().to_ascii_lowercase().starts_with("v=dmarc1")).cloned()
}

/// Records the proof of ONE check on the company's own chain (SQL E243, SHA-256 AND SHA-512), then signs the new head with Ed25519 AND ML-DSA-65
/// and stores it. Any failure answers Null: the check itself never fails because the proof could not be written (and before E243 there is none).
async fn record_proof(org: &str, actor: &str, id: &str, checks: &Value, sql_source: &str, evidence: &str, dmarc: Option<String>) -> Value {
    use sha2::{Digest, Sha256, Sha512};
    let b = |k: &str| checks.get(k).and_then(|v| v.as_bool()).unwrap_or(false);
    let ev256 = hex(&Sha256::digest(evidence.as_bytes()));
    let ev512 = hex(&Sha512::digest(evidence.as_bytes()));
    let rec = crate::sb_rpc(
        "org_domain_proof_record243",
        json!({ "p_org": org, "p_domain": id, "p_actor": actor, "p_txt": b("txt"), "p_mx": b("mx"), "p_spf": b("spf"), "p_dkim": b("dkim"), "p_dmarc": b("dmarc"),
                "p_source": sql_source, "p_ev256": ev256, "p_ev512": ev512, "p_dmarc_record": dmarc }),
    )
    .await;
    let rec = match rec {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => v,
        Ok(v) => {
            let why = v.get("error").and_then(|x| x.as_str()).unwrap_or("refused").to_string();
            return json!({ "recorded": false, "reason": why });
        }
        Err(_) => return Value::Null,
    };
    let g = |k: &str| rec.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let seq = rec.get("seq").and_then(|v| v.as_i64()).unwrap_or(0);
    let (root, h256, h512) = (g("root"), g("h256"), g("h512"));
    // the signed head: one statement, BOTH signatures (Ed25519 AND ML-DSA-65); the nonce of the statement is the first 32 hex of the line's SHA-256
    let text = head_text(org, seq, &root, &h512);
    let nonce: String = h256.chars().take(32).collect();
    let sig = crate::ansign_glue::sign_statement("/domain-head", &nonce, text.as_bytes());
    let mut stored = false;
    if let Some(s) = &sig {
        stored = crate::sb_rpc("org_domain_head_store243", json!({ "p_org": org, "p_size": seq, "p_root": root, "p_last512": h512, "p_sig": s }))
            .await
            .map(|v| v.get("ok").and_then(|x| x.as_bool()) == Some(true))
            .unwrap_or(false);
    }
    json!({
        "recorded": true, "seq": seq, "h256": h256, "h512": h512, "root": root, "ev256": ev256, "ev512": ev512, "at": g("at"),
        "dmarc": rec.get("dmarc").cloned().unwrap_or(Value::Null),
        "head": { "signed": sig.is_some(), "stored": stored, "alg": "ed25519+ml-dsa-65", "path": "/domain-head", "nonce": nonce, "sig": sig },
    })
}

async fn verify(org: &str, actor: &str, id: &str) -> Result<Value, String> {
    let list = crate::sb_rpc("org_domain_list", json!({ "_org": org })).await?;
    let d = match list.as_array().and_then(|a| a.iter().find(|x| x.get("id").and_then(|v| v.as_str()) == Some(id))).cloned() {
        Some(d) => d,
        None => return Ok(json!({ "ok": false, "error": "domain_not_found" })),
    };
    let g = |k: &str| d.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let Some(dom) = dc::clean_domain(&g("domain")) else {
        return Ok(json!({ "ok": false, "error": "domain_invalid" }));
    };
    let token = g("verify_token");
    let sel = {
        let x = g("dkim_selector");
        if x.is_empty() { "anexo1".to_string() } else { x }
    };
    let dkim_pub: String = g("dkim_public").split_whitespace().collect();
    let n_txt = format!("_anexomail-verify.{dom}");
    let n_dkim = format!("{sel}._domainkey.{dom}");
    let n_dmarc = format!("_dmarc.{dom}");
    let host = crate::MAIL_HOST;

    // the "is it spreading" view: the server's OWN resolver (recursive), never an outside DNS service. Information only; the decision is authoritative.
    let public = async {
        let (txt, mx, spf, dkim, dmarc) = tokio::join!(
            ask_resolver(&n_txt, dc::T_TXT),
            ask_resolver(&dom, dc::T_MX),
            ask_resolver(&dom, dc::T_TXT),
            ask_resolver(&n_dkim, dc::T_TXT),
            ask_resolver(&n_dmarc, dc::T_TXT),
        );
        let tx = |r: &Option<Reply>, n: &str| r.as_ref().map(|x| dc::txts(x, n)).unwrap_or_default();
        let mx_pairs: Vec<(u16, String)> = mx.as_ref().map(dc::mxs).unwrap_or_default();
        let (v_txt, v_spf, v_dkim, v_dmarc) = (tx(&txt, &n_txt), tx(&spf, &dom), tx(&dkim, &n_dkim), tx(&dmarc, &n_dmarc));
        let checks = json!({
            "txt": dc::txt_ok(&v_txt, &token), "mx": dc::mx_ok(&mx_pairs, host), "spf": dc::spf_ok(&v_spf, host),
            "dkim": dc::dkim_ok(&v_dkim, &dkim_pub), "dmarc": dc::dmarc_ok(&v_dmarc)
        });
        let facts = vec![
            ("txt", v_txt), ("mx", mx_pairs.iter().map(|(p, h)| format!("{p} {h}")).collect()), ("spf", v_spf), ("dkim", v_dkim), ("dmarc", v_dmarc.clone()),
        ];
        (checks, facts, dmarc_record(&v_dmarc))
    };

    let auth = async {
        let (zone, ns) = zone_nameservers(&dom).await?;
        let (t, m, s, k, r) = tokio::join!(
            ask_authoritative(&ns, &n_txt, dc::T_TXT),
            ask_authoritative(&ns, &dom, dc::T_MX),
            ask_authoritative(&ns, &dom, dc::T_TXT),
            ask_authoritative(&ns, &n_dkim, dc::T_TXT),
            ask_authoritative(&ns, &n_dmarc, dc::T_TXT),
        );
        if t.1 + m.1 + s.1 + k.1 + r.1 == 0 {
            return None; // koi nameserver ne authoritative jawab nahi diya — public raasta
        }
        let mx: Vec<(u16, String)> = {
            let mut v: Vec<(u16, String)> = m.0.iter().flat_map(dc::mxs).collect();
            v.sort();
            v.dedup();
            v
        };
        let (v_txt, v_spf, v_dkim, v_dmarc) = (uniq_txt(&t.0, &n_txt), uniq_txt(&s.0, &dom), uniq_txt(&k.0, &n_dkim), uniq_txt(&r.0, &n_dmarc));
        let checks = json!({
            "txt": dc::txt_ok(&v_txt, &token),
            "mx": dc::mx_ok(&mx, host),
            "spf": dc::spf_ok(&v_spf, host),
            "dkim": dc::dkim_ok(&v_dkim, &dkim_pub),
            "dmarc": dc::dmarc_ok(&v_dmarc),
        });
        let names: Vec<String> = ns.iter().map(|(n, _)| n.clone()).collect();
        let facts = vec![("txt", v_txt), ("mx", mx.iter().map(|(p, h)| format!("{p} {h}")).collect()), ("spf", v_spf), ("dkim", v_dkim), ("dmarc", v_dmarc.clone())];
        Some((zone, names, checks, facts, dmarc_record(&v_dmarc)))
    };

    let ((public, public_facts, public_dmarc), auth) = tokio::join!(public, auth);
    // the answer keeps its old words ("authoritative" | "public"); the ledger says where the facts came from: the domain's own nameservers or OUR resolver
    let (source, sql_source, zone, names, checks, facts, dmarc_rec) = match auth {
        Some((zone, names, checks, facts, dm)) => ("authoritative", "authoritative", zone, names, checks, facts, dm),
        None => ("public", "resolver", String::new(), Vec::new(), public.clone(), public_facts, public_dmarc),
    };
    let evidence = evidence_text(&dom, sql_source, &zone, &names, &facts);
    let (zone, nameservers) = (if zone.is_empty() { Value::Null } else { Value::String(zone) }, json!(names));
    let b = |k: &str| checks.get(k).and_then(|v| v.as_bool()).unwrap_or(false);
    let saved = crate::sb_rpc(
        "org_domain_set_checks",
        json!({ "_id": id, "_txt": b("txt"), "_mx": b("mx"), "_spf": b("spf"), "_dkim": b("dkim"), "_dmarc": b("dmarc") }),
    )
    .await?;
    let mut domain = saved.get("domain").cloned().unwrap_or(Value::Null);
    if domain.is_object() {
        let rec = crate::dns_records(&domain);
        domain["records"] = rec;
    }
    let saved_ok = saved.get("ok").and_then(|v| v.as_bool()).unwrap_or(false);
    let proof = if saved_ok { record_proof(org, actor, id, &checks, sql_source, &evidence, dmarc_rec).await } else { Value::Null };
    Ok(json!({
        "ok": saved_ok,
        "proof": proof,
        "ready": domain.get("status").and_then(|v| v.as_str()) == Some("verified"),
        "checks": checks,
        "domain": domain,
        "source": source,
        "zone": zone,
        "nameservers": nameservers,
        "public": public,
        "checked_at": crate::locale_core::now_rfc3339(),
    }))
}

// ============================================================================
// 22 Dec 2026, SQL E257 (P9 AW-ONB S1, AUTH-65..72): "Create your company account" inside the Domains page.
//   mail.company.offer  {}                                              -> what the form may show (verified domains, the sign-in switch, the account already made)
//   mail.company.check  {domain_id, local}                              -> is this name free right now (nothing is written)
//   mail.company.create {domain_id, local, display_name, signin, idempotency_key}
//                         -> ONE database transaction (mailbox with the maker as owner, the sign-in name when asked, the welcome mail record, a ledger line;
//                            or nothing), then the welcome mail is handed to the local mail server and the four ticks are answered
//   mail.company.state  {setup_id}                                      -> the ticks; "mail delivered" is true only when the welcome mail is IN the mailbox
//   mail.company.retry  {setup_id}                                      -> sends the welcome mail again (never makes anything twice)
//   mail.company.seal   {size}                                          -> SQL E259: the clean start of a new device (signed seal on the E225 ledger + RFC 9162 proof)
// The request key (IETF draft-ietf-httpapi-idempotency-key-header-09): the browser makes one key per press; it travels in the request body as
// idempotency_key because the WebTransport road carries no HTTP header; a finished retry gets the first answer, a retry while the first call
// runs gets 409, the same key with other details gets 422, a missing or malformed key 400.
// RULE 52: the answers travel the signed mail. road (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal, checked by the WASM kernel).
// The caller is already proven an owner or admin of the company by dispatch(); the database checks it again.
// ============================================================================

fn company_from() -> String {
    let v = crate::env_var("COMPANY_WELCOME_FROM").trim().to_lowercase();
    if dc::header_addr_ok(&v) {
        v
    } else {
        "no-reply@anexomail.com".to_string()
    }
}

fn unix_now() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

/// One SMTP reply (possibly several lines): the code of the last line and its text.
async fn smtp_reply(sock: &mut TcpStream) -> Result<(u16, String), String> {
    let mut buf: Vec<u8> = Vec::with_capacity(512);
    let mut chunk = [0u8; 512];
    loop {
        let n = tokio::time::timeout(Duration::from_secs(15), sock.read(&mut chunk))
            .await
            .map_err(|_| "mail server did not answer in time".to_string())?
            .map_err(|e| e.to_string())?;
        if n == 0 {
            return Err("mail server closed the connection".to_string());
        }
        buf.extend_from_slice(&chunk[..n]);
        if buf.len() > 16 * 1024 {
            return Err("mail server answer too long".to_string());
        }
        let text = String::from_utf8_lossy(&buf).to_string();
        if let Some(last) = text.trim_end().lines().last() {
            if text.ends_with('\n') && last.len() >= 4 && last.as_bytes()[3] == b' ' {
                let code: u16 = last[..3].parse().map_err(|_| "mail server answer not understood".to_string())?;
                return Ok((code, last[4..].to_string()));
            }
        }
    }
}

async fn smtp_cmd(sock: &mut TcpStream, line: &str, want: &[u16]) -> Result<(), String> {
    sock.write_all(format!("{}\r\n", line).as_bytes()).await.map_err(|e| e.to_string())?;
    let (code, text) = smtp_reply(sock).await?;
    if want.contains(&code) {
        Ok(())
    } else {
        Err(format!("{} {}", code, text))
    }
}

/// E271: send the read receipts that are due for ONE conversation the reader opened. Never fails the reading: any fault answers sent 0.
async fn receipts_send(uid: &str, email: &str, input: &Value) -> Resp {
    let thread = input.get("thread_id").and_then(|v| v.as_str()).unwrap_or("");
    if thread.len() != 36 || !thread.chars().all(|c| c.is_ascii_hexdigit() || c == '-') {
        return crate::err(StatusCode::BAD_REQUEST, "bad_request", "thread_id is needed").into_response();
    }
    let due = match crate::sb_rpc("mail_receipt_due271", json!({ "p_user": uid, "p_thread": thread })).await {
        Ok(v) => v,
        Err(_) => return axum::Json(json!({ "ok": true, "sent": 0, "ready": false })).into_response(),
    };
    let mut sent = 0;
    for d in due.get("due").and_then(|v| v.as_array()).cloned().unwrap_or_default() {
        let row = d.get("message_row").and_then(|v| v.as_str()).unwrap_or("");
        let to = d.get("to").and_then(|v| v.as_str()).unwrap_or("");
        let orig = d.get("message_id").and_then(|v| v.as_str()).unwrap_or("");
        let subj = d.get("subject").and_then(|v| v.as_str()).unwrap_or("");
        let mid = format!("mdn-{}@anexomail.com", row.replace('-', ""));
        let Some(raw) = dc::read_receipt_mail(email, to, orig, subj, &mid, std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)) else { continue };
        if company_smtp_send(email, to, &raw).await.is_ok() {
            let _ = crate::sb_rpc("mail_receipt_mark271", json!({ "p_user": uid, "p_message_row": row })).await;
            sent += 1;
        }
    }
    axum::Json(json!({ "ok": true, "sent": sent })).into_response()
}

/// E271: the retention window the company OWNER chose. Every six hours the engine moves conversations older than the window to Trash
/// (never deletes, never starred, never Spam, Drafts or Trash) through ONE SQL door. MAIL_RETENTION_TIMER=off switches it off.
pub async fn retention_loop() {
    if std::env::var("MAIL_RETENTION_TIMER").map(|v| v == "off").unwrap_or(false) {
        eprintln!("[mail] retention timer OFF by MAIL_RETENTION_TIMER");
        return;
    }
    let mut tick = tokio::time::interval(Duration::from_secs(6 * 3600));
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let mut warned = false;
    loop {
        tick.tick().await;
        match crate::sb_rpc("mail_retention_sweep271", json!({ "p_apply": true, "p_limit": 500 })).await {
            Ok(v) => {
                warned = false;
                let n = v.get("moved").and_then(|x| x.as_i64()).unwrap_or(0);
                if n > 0 {
                    eprintln!("[mail] retention: moved {} conversations to Trash in {} companies", n, v.get("companies").and_then(|x| x.as_i64()).unwrap_or(0));
                }
            }
            Err(e) => {
                if !warned {
                    eprintln!("[mail] retention round failed (SQL E271 installed?): {}", e.chars().take(200).collect::<String>());
                    warned = true;
                }
            }
        }
    }
}

/// Hands one mail to the LOCAL mail server (127.0.0.1:25; the same road the invitations use). Nothing leaves the server from here.
async fn company_smtp_send(from: &str, rcpt: &str, raw: &str) -> Result<(), String> {
    if !dc::header_addr_ok(from) || !dc::header_addr_ok(rcpt) {
        return Err("address shape".to_string());
    }
    let host = {
        let h = crate::env_var("MAIL_SMTP_HOST");
        if h.is_empty() { "127.0.0.1".to_string() } else { h }
    };
    let port: u16 = crate::env_var("MAIL_SMTP_PORT").parse().unwrap_or(25);
    let mut sock = tokio::time::timeout(Duration::from_secs(8), TcpStream::connect((host.as_str(), port)))
        .await
        .map_err(|_| "mail server connect timeout".to_string())?
        .map_err(|e| format!("mail server connect: {}", e))?;
    let (code, greeting) = smtp_reply(&mut sock).await?;
    if code != 220 {
        return Err(format!("greeting {}", greeting));
    }
    smtp_cmd(&mut sock, "EHLO anexomail.com", &[250]).await?;
    smtp_cmd(&mut sock, &format!("MAIL FROM:<{}>", from), &[250]).await?;
    smtp_cmd(&mut sock, &format!("RCPT TO:<{}>", rcpt), &[250, 251]).await?;
    smtp_cmd(&mut sock, "DATA", &[354]).await?;
    sock.write_all(format!("{}.\r\n", dc::dot_stuffed(raw)).as_bytes()).await.map_err(|e| e.to_string())?;
    let (code, text) = smtp_reply(&mut sock).await?;
    if code >= 400 {
        return Err(format!("refused {} {}", code, text));
    }
    let _ = smtp_cmd(&mut sock, "QUIT", &[221, 250]).await;
    Ok(())
}

/// The body of company_account_create257 for one request (pure, tested). None = the key is missing or malformed (400, nothing is asked).
pub(crate) fn company_create_body(org: &str, me: &str, input: &Value) -> Option<Value> {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let key = dc::idem_key(&g("idempotency_key"))?;
    let signin = input.get("signin").and_then(|v| v.as_bool()).unwrap_or(false);
    Some(json!({ "p_org": org, "p_actor": me, "p_domain": g("domain_id"), "p_local": g("local"), "p_display": g("display_name"), "p_signin": signin, "p_key": key }))
}

/// What the browser gets from an answer of SQL E257 (pure, tested): the internal message id of the welcome mail never leaves the server.
pub(crate) fn company_public(mut v: Value) -> Value {
    if let Some(o) = v.as_object_mut() {
        o.remove("welcome_mid");
    }
    v
}

/// A refusal with its status; "not now" answers (409, 429, 503) also carry Retry-After so the client backs off (RFC 9110).
fn company_refusal(status: u16, reason: &str, words: &str) -> Resp {
    let mut res = crate::err(StatusCode::from_u16(status).unwrap_or(StatusCode::BAD_REQUEST), reason, words).into_response();
    if let Some(secs) = dc::company_retry_after(status, reason) {
        if let Ok(v) = axum::http::HeaderValue::from_str(&secs.to_string()) {
            res.headers_mut().insert(axum::http::header::RETRY_AFTER, v);
        }
    }
    res
}

fn company_answer(v: Value) -> Resp {
    let reason = v.get("reason").and_then(|x| x.as_str()).unwrap_or("ok").to_string();
    let ok = v.get("ok").and_then(|x| x.as_bool()).unwrap_or(false);
    let status = dc::company_status(if ok { "ok" } else { &reason });
    if status == 200 {
        return crate::ok(company_public(v)).into_response();
    }
    let words = v.get("words").and_then(|x| x.as_str()).unwrap_or("This could not be done. Please try again.").to_string();
    company_refusal(status, &reason, &words)
}

/// Sends the welcome mail of one company account and tells the database what the mail server said. Never fails the request: the tick tells.
async fn company_welcome(org: &str, made: &Value) {
    let g = |k: &str| made.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let (setup, to, mid) = (g("setup_id"), g("address"), g("welcome_mid"));
    let signin = made.get("signin_on").and_then(|v| v.as_bool()).unwrap_or(false);
    let from = company_from();
    let sent = match dc::welcome_mail(&from, &to, &g("display_name"), &mid, unix_now(), signin) {
        Some(raw) => company_smtp_send(&from, &to, &raw).await,
        None => Err("welcome mail could not be built".to_string()),
    };
    // PRIVACY: what the mail server said may name the address; neither the log line nor the stored note ever carries one
    let note = sent.as_ref().err().map(|e| dc::one_line(&dc::no_address(e), 180));
    if let Some(n) = &note {
        eprintln!("company: welcome mail not accepted by the mail server: {}", n);
    }
    let _ = crate::sb_rpc("company_account_welcome_mark257", json!({ "p_org": org, "p_setup": setup, "p_ok": sent.is_ok(), "p_note": note })).await;
}

/// SQL E258: signs the newest head of the company's account chain with BOTH keys and stores it. false = nothing stored (no E258 yet, signing off, or refused).
async fn company_sign_head(org: &str) -> bool {
    let Ok(next) = crate::sb_rpc("company_head_next258", json!({ "p_org": org })).await else { return false };
    let g = |k: &str| next.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let size = next.get("tree_size").and_then(|v| v.as_i64()).unwrap_or(0);
    let (root, last512) = (g("root"), g("last512"));
    let Some(text) = dc::company_head_text(org, size, &root, &last512) else { return false };
    let nonce: String = root.chars().take(32).collect();
    let Some(sig) = crate::ansign_glue::sign_statement("/company-account-head", &nonce, text.as_bytes()) else { return false };
    let stored = crate::sb_rpc("company_head_store258", json!({ "p_org": org, "p_size": size, "p_root": root, "p_last512": last512, "p_sig": sig }))
        .await
        .map(|v| v.get("ok").and_then(|x| x.as_bool()) == Some(true))
        .unwrap_or(false);
    if stored {
        // SQL E259: the seal of this head on the E225 system ledger, signed by the engine (the clean start of a new device); never undoes the head
        company_seal(org, size).await;
        // the anchor on the system ledger (at most one in ten minutes, the database decides) and the sweep of old brake rows; neither can undo the head
        let _ = crate::sb_rpc("company_heads_anchor258", json!({ "p_force": false })).await;
        let _ = crate::sb_rpc("company_receipt_sweep258", json!({ "p_dry_run": false })).await;
    }
    stored
}

/// SQL E259: seals one signed head on the E225 system ledger and signs the seal statement with BOTH keys. The text is rebuilt here from checked parts and must equal
/// the database's; a seal already signed is left alone. false = no seal signed now (no E259 yet, signing off, or refused).
async fn company_seal(org: &str, size: i64) -> bool {
    let Ok(v) = crate::sb_rpc("company_head_seal259", json!({ "p_org": org, "p_size": size })).await else { return false };
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return false;
    }
    if v.get("signed").and_then(|x| x.as_bool()) == Some(true) {
        return true;
    }
    let Some(text) = v.get("text").and_then(|x| x.as_str()) else { return false };
    let parts: Vec<&str> = text.split('\n').collect();
    let Some(mine) = (match parts.as_slice() {
        ["anexo-company-head-seal-v1", o, sz, root, h512, seq, h, h5] if *o == org && sz.parse::<i64>().ok() == Some(size) => {
            seq.parse::<i64>().ok().and_then(|q| dc::company_seal_text(org, size, root, h512, q, h, h5))
        }
        _ => None,
    }) else {
        return false;
    };
    if mine != text {
        return false;
    }
    let nonce: String = parts[6].chars().take(32).collect();
    let Some(sig) = crate::ansign_glue::sign_statement("/company-head-seal", &nonce, mine.as_bytes()) else { return false };
    crate::sb_rpc("company_seal_sign259", json!({ "p_org": org, "p_size": size, "p_sig": sig }))
        .await
        .map(|v| v.get("ok").and_then(|x| x.as_bool()) == Some(true))
        .unwrap_or(false)
}

/// THE CLEAN START OF A NEW DEVICE (SQL E259): the newest signed seal at or below the head the device was shown, its E225 line and the RFC 9162 proof up to that head.
/// A head that has no signed seal yet is sealed on the spot, once.
async fn company_seal_start(org: &str, me: &str, size: &str) -> Resp {
    let Some(n) = dc::company_seen_size(size) else {
        return crate::err(StatusCode::BAD_REQUEST, "bad_size", "Something went wrong. Please try again.").into_response();
    };
    let ask = || crate::sb_rpc("company_seal_bootstrap259", json!({ "p_org": org, "p_actor": me, "p_size": n }));
    let db = |e: String| company_refusal(503, "company_not_ready", &dc::one_line(&dc::no_address(&e), 200));
    let mut v = match ask().await {
        Ok(v) => v,
        Err(e) => return db(e),
    };
    if v.get("reason").and_then(|x| x.as_str()) == Some("not_sealed_yet") && company_seal(org, n).await {
        v = match ask().await {
            Ok(v) => v,
            Err(e) => return db(e),
        };
    }
    match v.get("reason").and_then(|x| x.as_str()) {
        Some("not_allowed") => company_refusal(403, "not_allowed", "Only a manager of the company can see this."),
        Some("too_many") => company_refusal(429, "too_many", "Too many tries. Please wait a moment."),
        _ => crate::ok(v).into_response(),
    }
}

/// THE WITNESS DOOR: the RFC 9162 consistency proof from the head this device saw before to the newest signed head. The device checks it with the kernel.
async fn company_witness(org: &str, me: &str, seen: &str) -> Resp {
    let Some(first) = dc::company_seen_size(seen) else {
        return crate::err(StatusCode::BAD_REQUEST, "bad_size", "Something went wrong. Please try again.").into_response();
    };
    match crate::sb_rpc("company_head_consistency258", json!({ "p_org": org, "p_actor": me, "p_first": first })).await {
        Ok(v) => match v.get("reason").and_then(|x| x.as_str()) {
            Some("not_allowed") => company_refusal(403, "not_allowed", "Only a manager of the company can see this."),
            Some("too_many") => company_refusal(429, "too_many", "Too many tries. Please wait a moment."),
            _ => crate::ok(v).into_response(),
        },
        Err(e) => crate::err(StatusCode::SERVICE_UNAVAILABLE, "company_not_ready", &dc::one_line(&dc::no_address(&e), 200)).into_response(),
    }
}

/// The signed receipt of one company account: the ledger line, its RFC 9162 proof and the signed head. A head that is still missing is signed on the spot.
async fn company_receipt(org: &str, me: &str, setup: &str) -> Resp {
    let ask = || crate::sb_rpc("company_account_receipt258", json!({ "p_org": org, "p_actor": me, "p_setup": setup }));
    let db = |e: String| company_refusal(503, "company_not_ready", &dc::one_line(&dc::no_address(&e), 200));
    let mut v = match ask().await {
        Ok(v) => v,
        Err(e) => return db(e),
    };
    if v.get("reason").and_then(|x| x.as_str()) == Some("not_signed_yet") && company_sign_head(org).await {
        v = match ask().await {
            Ok(v) => v,
            Err(e) => return db(e),
        };
    }
    match v.get("reason").and_then(|x| x.as_str()) {
        Some("not_allowed") => company_refusal(403, "not_allowed", "Only a manager of the company can see this."),
        Some("too_many") => company_refusal(429, "too_many", "Too many tries. Please wait a moment."),
        _ => crate::ok(v).into_response(),
    }
}

async fn company(proc: &str, org: &str, me: &str, input: &Value) -> Resp {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let db = |e: String| company_refusal(503, "company_not_ready", &dc::one_line(&dc::no_address(&e), 200));
    match proc {
        "mail.company.offer" => match crate::sb_rpc("company_account_offer257", json!({ "p_org": org, "p_actor": me })).await {
            Ok(mut v) => {
                // SQL E258: the company mailboxes this person ALREADY has, so the form never leaves him at a dead end. Before E258 the field is simply absent.
                if v.get("ok").and_then(|x| x.as_bool()) == Some(true) {
                    if let Ok(owned) = crate::sb_rpc("company_account_owned258", json!({ "p_org": org, "p_actor": me })).await {
                        if let (Some(o), true) = (v.as_object_mut(), owned.is_array()) {
                            o.insert("owned".to_string(), owned);
                        }
                    }
                }
                company_answer(v)
            }
            Err(e) => db(e),
        },
        "mail.company.receipt" => company_receipt(org, me, &g("setup_id")).await,
        "mail.company.witness" => company_witness(org, me, &g("seen_size")).await,
        "mail.company.seal" => company_seal_start(org, me, &g("size")).await,
        "mail.company.check" => {
            match crate::sb_rpc("company_account_check257", json!({ "p_org": org, "p_actor": me, "p_domain": g("domain_id"), "p_local": g("local") })).await {
                Ok(v) => company_answer(v),
                Err(e) => db(e),
            }
        }
        "mail.company.create" => {
            let body = match company_create_body(org, me, input) {
                Some(b) => b,
                None => return crate::err(StatusCode::BAD_REQUEST, "key_bad", "Something went wrong. Please try again.").into_response(),
            };
            let made = match crate::sb_rpc("company_account_create257", body).await {
                Ok(v) => v,
                Err(e) => return db(e),
            };
            if made.get("ok").and_then(|v| v.as_bool()) != Some(true) {
                return company_answer(made);
            }
            // SQL E258: a request key lives 24 hours. A replay of an older key gets no stale answer (422), and nothing is made or sent again.
            if made.get("replayed").and_then(|v| v.as_bool()) == Some(true) {
                let expired = crate::sb_rpc("company_key_expired258", json!({ "p_org": org, "p_key": dc::idem_key(&g("idempotency_key")).unwrap_or_default() })).await;
                if expired.ok().and_then(|v| v.as_bool()) == Some(true) {
                    return company_refusal(422, "key_expired", "Please press the button again.");
                }
            }
            // the welcome mail goes out once: on the first answer, or on a retry of the same key while it was never accepted by the mail server
            let state = made.get("welcome_state").and_then(|v| v.as_str()).unwrap_or("");
            if state == "queued" || state == "failed" {
                company_welcome(org, &made).await;
            }
            // SQL E258: the new head of the company's account chain is signed now (Ed25519 AND ML-DSA-65); a failure here never undoes the account, the receipt signs it later
            company_sign_head(org).await;
            let setup = made.get("setup_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
            let ticks = crate::sb_rpc("company_account_state257", json!({ "p_org": org, "p_actor": me, "p_setup": setup })).await.unwrap_or(Value::Null);
            let mut out = company_public(made);
            if let Some(o) = out.as_object_mut() {
                o.insert("ticks".to_string(), company_public(ticks));
            }
            crate::ok(out).into_response()
        }
        "mail.company.state" => match crate::sb_rpc("company_account_state257", json!({ "p_org": org, "p_actor": me, "p_setup": g("setup_id") })).await {
            Ok(v) => company_answer(v),
            Err(e) => db(e),
        },
        _ => {
            let again = match crate::sb_rpc("company_account_retry257", json!({ "p_org": org, "p_actor": me, "p_setup": g("setup_id") })).await {
                Ok(v) => v,
                Err(e) => return db(e),
            };
            if again.get("ok").and_then(|v| v.as_bool()) != Some(true) {
                return company_answer(again);
            }
            company_welcome(org, &again).await;
            match crate::sb_rpc("company_account_state257", json!({ "p_org": org, "p_actor": me, "p_setup": g("setup_id") })).await {
                Ok(v) => company_answer(v),
                Err(e) => db(e),
            }
        }
    }
}

#[cfg(test)]
mod wkd_screen_tests {
    use super::*;
    #[test]
    fn the_key_directory_doors_rows_and_words() {
        assert!(wkd_owns("mail.wkd.state") && wkd_owns("mail.wkd.publish") && wkd_owns("mail.wkd.hide") && wkd_owns("mail.wkd.check"));
        assert!(!wkd_owns("mail.wkd") && !wkd_owns("wkd.witness.feed"));
        let me = "u1";
        let addrs = json!([
            {"id":"a1","address":"B@X.COM","owner_user_id":"u2","active":true},
            {"id":"a2","address":"a@x.com","owner_user_id":"u1","active":true},
            {"id":"a3","address":"c@x.com","owner_user_id":"u3","active":true},
            {"id":"a4","address":"old@x.com","owner_user_id":"u1","active":false}
        ]);
        let keyed: std::collections::HashSet<String> = ["a1", "a2"].iter().map(|s| s.to_string()).collect();
        let hidden: std::collections::HashSet<String> = ["a1"].iter().map(|s| s.to_string()).collect();
        let r = wkd_rows(&addrs, &keyed, &hidden, me, false, true);
        assert_eq!(r.len(), 3, "an inactive mailbox is not shown");
        assert_eq!(r[0]["address"], "a@x.com"); // own mailbox first
        assert_eq!(r[0]["listed"], true);
        assert_eq!(r[0]["can_change"], true);
        assert_eq!(r[1]["address"], "b@x.com"); // lower case
        assert_eq!(r[1]["listed"], false); // hidden
        assert_eq!(r[1]["can_change"], false); // a member may not change another's mailbox
        assert_eq!(r[2]["key"], false);
        assert_eq!(r[2]["can_change"], false); // no key, nothing to list
        let m = wkd_rows(&addrs, &keyed, &hidden, me, true, false);
        assert!(m.iter().all(|x| x["listed"] == false), "directory off lists nothing");
        assert_eq!(m.iter().find(|x| x["address"] == "b@x.com").unwrap()["can_change"], true);
        assert_eq!(wkd_q("  Ali%_Khan*@X.com\n"), "ali_khan@x.com");
        assert_eq!(wkd_q(&"a".repeat(200)).len(), 80);
        for _ in 0..60 { assert!(!wkd_check_braked("brake-test")); }
        assert!(wkd_check_braked("brake-test"), "the 61st check in a minute is braked");
        assert_eq!(wkd_month_start_of(0), "1970-01-01");
        assert_eq!(wkd_month_start_of(1_798_000_000), "2026-12-01");
        assert_eq!(wkd_month_start_of(951_782_400), "2000-02-01"); // 29 Feb 2000
        for r in ["not_allowed", "not_manager", "not_found", "bad_request", "off", "x"] {
            let w = wkd_words(r);
            assert!(!w.is_empty() && !w.contains("WKD") && !w.contains("OpenPGP"));
        }
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn drafts_list_newest_version_once() {
        let d = "33333333-3333-3333-3333-333333333333";
        let rows = vec![
            json!({"draft_id": d, "version": 2, "saved_at": "2026-12-23T01:00:00Z", "to": "a@b.com", "subject": "New", "body": "hello  there"}),
            json!({"draft_id": d, "version": 1, "saved_at": "2026-12-23T00:00:00Z", "to": "a@b.com", "subject": "Old", "body": "x"}),
            json!({"draft_id": "44444444-4444-4444-4444-444444444444", "version": 1, "saved_at": "2026-12-22T00:00:00Z", "to": "", "subject": "", "body": ""}),
        ];
        let it = drafts_items(&rows, "");
        assert_eq!(it.len(), 1);
        assert_eq!(it[0]["subject"], "New"); assert_eq!(it[0]["snippet"], "hello there"); assert_eq!(it[0]["draft"], true);
        assert_eq!(drafts_items(&rows, "zzz").len(), 0); assert_eq!(drafts_items(&rows, "A@B").len(), 1);
    }

    #[test]
    fn max_mailbox_doors_and_row_shape() {
        assert!(max_owns("mail.threads") && max_owns("mail.max.read") && max_owns("mail.max.labels.delete") && max_owns("mail.max.counts") && max_owns("mail.max.subs") && max_owns("mail.max.unsubscribe") && max_owns("mail.max.flag") && max_owns("mail.max.nudges"));
        assert!(!max_owns("mail.move") && !max_owns("mail.max") && !max_owns("mail.threadsx"));
        let row = max_thread_item(&json!({"id": "a", "subject": "Hi", "mailbox_address": "x@y.z", "starred": true, "has_attachments": true}), vec![json!("Contracts")]);
        assert_eq!(row["account_address"], "x@y.z");
        assert_eq!(row["starred"], true);
        assert_eq!(row["has_attachments"], true);
        assert_eq!(row["labels"][0], "Contracts");
        assert_eq!(row["status"], "open");
        assert_eq!(max_raw_ids(&json!({"ids": ["a", 3]})), vec!["a".to_string(), String::new()]);
        // every old folder keeps the old road: the hand-over sits before any Max check
        let src = include_str!("dnsauth_glue.rs");
        assert!(src.contains("return crate::mailx_glue::dispatch(proc, token, input).await;"));
    }

    use super::*;

    #[test]
    fn a_publish_is_refused_when_the_keys_own_signatures_do_not_hold() {
        use base64::Engine as _;
        let b64 = |b: &[u8]| json!({ "key": base64::engine::general_purpose::STANDARD.encode(b) });
        let good: &[u8] = include_bytes!("pqcsig_vector_65.bin");
        assert_eq!(pqc_key_signature_refusal(&b64(good)), None);
        let mut bad = good.to_vec();
        *bad.last_mut().unwrap() ^= 1;
        assert_eq!(pqc_key_signature_refusal(&b64(&bad)), Some("sig_bad"));
    }

    #[test]
    fn the_resolver_is_the_servers_own_and_never_an_outside_dns_service() {
        let r = own_resolvers("# made by systemd\nnameserver 127.0.0.53\noptions edns0\nnameserver 2a01:4ff:ff00::add:1\nsearch x\n");
        assert_eq!(r.len(), 2);
        assert_eq!(r[0], "127.0.0.53:53".parse().unwrap());
        assert!(own_resolvers("").is_empty());
        let src = include_str!("dnsauth_glue.rs");
        let body = &src[..src.find("#[cfg(test)]").unwrap()];
        assert!(body.contains("/etc/resolv.conf"));
        for banned in ["dns-query", "crate::doh", "8.8.8.8", "9.9.9.9", concat!("1.1", ".1.1")] {
            assert!(!body.contains(banned), "an outside DNS service is named in the domain check: {banned}");
        }
    }

    #[test]
    fn the_evidence_text_is_canonical_so_the_same_dns_gives_the_same_hashes() {
        let ns = vec!["dns2.example.net".to_string(), "dns1.example.net".to_string()];
        let a = evidence_text("acme.com", "authoritative", "acme.com", &ns, &[("txt", vec!["b".into(), "a".into(), "a".into()]), ("mx", vec![])]);
        let b = evidence_text("acme.com", "authoritative", "acme.com", &[ns[1].clone(), ns[0].clone()], &[("txt", vec!["a".into(), "b".into()]), ("mx", vec![])]);
        assert_eq!(a, b);
        assert!(a.starts_with("anexo-domain-evidence-v1\ndomain:acme.com\nsource:authoritative\nzone:acme.com\nns:dns1.example.net\nns:dns2.example.net\ntxt:a\ntxt:b\nmx:-"));
        // another source, another domain or another record is another text
        assert_ne!(a, evidence_text("acme.com", "resolver", "acme.com", &ns, &[("txt", vec!["a".into(), "b".into()]), ("mx", vec![])]));
        assert_ne!(a, evidence_text("acme.org", "authoritative", "acme.com", &ns, &[("txt", vec!["a".into(), "b".into()]), ("mx", vec![])]));
        assert_ne!(a, evidence_text("acme.com", "authoritative", "acme.com", &ns, &[("txt", vec!["a".into(), "c".into()]), ("mx", vec![])]));
    }

    #[test]
    fn the_head_text_is_the_sql_text_and_the_dmarc_record_is_found() {
        assert_eq!(head_text("o", 7, "r", "h"), "anexo-domain-head-v1\no\n7\nr\nh");
        let v = vec!["google-site-verification=x".to_string(), "V=DMARC1; p=none".to_string()];
        assert_eq!(dmarc_record(&v).as_deref(), Some("V=DMARC1; p=none"));
        assert!(dmarc_record(&["v=spf1 -all".to_string()]).is_none());
        assert_eq!(hex(&[0, 255, 16]), "00ff10");
    }

    #[test]
    fn the_provider_comes_from_e247_and_only_a_match_names_one() {
        let m = provider_from_rows(&json!([{ "slug": "namecheap", "display_name": "Namecheap", "login_url": "https://www.namecheap.com/myaccount/login/",
                                              "verdict": "match", "written": true, "refused": null }]));
        assert_eq!(m["slug"], "namecheap");
        assert_eq!(m["login_url"], "https://www.namecheap.com/myaccount/login/");
        assert_eq!(m["source"], "E247");
        for v in ["partial", "mixed", "none"] {
            let r = provider_from_rows(&json!([{ "slug": null, "display_name": null, "verdict": v }]));
            assert!(r["slug"].is_null() && r["verdict"] == v);
        }
        assert_eq!(provider_from_rows(&json!([{ "refused": "unknown_domain" }]))["source"], "unknown_domain");
        assert_eq!(provider_from_rows(&json!([]))["verdict"], "none");
        // a damaged slug or a bad link is never passed on
        assert!(provider_from_rows(&json!([{ "slug": "Bad Slug", "display_name": "X", "verdict": "match" }]))["slug"].is_null());
        for bad in ["http://x.com/", "https://u@x.com/", "https://x.com:8443/", "https://x.com/?a=1", "https://x.com/#f"] {
            let r = provider_from_rows(&json!([{ "slug": "x-com", "display_name": "X", "login_url": bad, "verdict": "match" }]));
            assert!(r["login_url"].is_null(), "{bad}");
        }
        assert_eq!(provider_none("registry_unavailable")["verdict"], "none");
    }

    #[test]
    fn the_three_doors_are_owned_and_nothing_else() {
        assert!(owns("mail.domains.verify") && owns("mail.domains.lookup") && owns("mail.domains.proofs"));
        assert!(!owns("mail.domains.list") && !owns("mail.domains.lookupx") && !owns("mail.addresses.remove"));
        assert!(owns("mail.addresses.create") && owns("mail.addresses.setOwner"));
    }

    #[test]
    fn mailbox_owner_bodies() {
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"s5try"}));
        assert_eq!(b["_owner"], json!("u1"));
        assert_eq!(b["_kind"], json!("mailbox"));
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"sales","kind":"shared"}));
        assert!(b.get("_owner").is_none());
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"x","owner_user_id":"u2"}));
        assert_eq!(b["_owner"], json!("u2"));
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"a","kind":"alias","alias_target":"t"}));
        assert_eq!(b["_alias_target"], json!("t"));
        assert!(b.get("_owner").is_none());
        let s = owner_set_body("o1", "u1", &json!({"address_id":"a1"}));
        assert_eq!(s, json!({"p_org":"o1","p_address":"a1","p_owner":"u1","p_actor":"u1"}));
        let s = owner_set_body("o1", "u1", &json!({"address_id":"a1","owner_user_id":"u3"}));
        assert_eq!(s["p_owner"], json!("u3"));
    }
    // ---- 22 Dec 2026, SQL E260 ----
    #[test]
    fn e260_pqc_doors_by_exact_name_and_the_publish_body() {
        use base64::Engine as _;
        for p in ["mail.pqc.list", "mail.pqc.publish", "mail.pqc.revoke", "mail.pqc.lookup"] {
            assert!(owns(p) && pqc_owns(p), "{p}");
        }
        for p in ["mail.pqc", "mail.pqc.", "mail.pqc.publishx", "mail.pqcx.list", "mail.pqc.delete"] {
            assert!(!pqc_owns(p), "{p}");
        }
        let key = vec![0xc6u8; 100];
        let b64 = base64::engine::general_purpose::STANDARD.encode(&key);
        let aid = "00000000-0000-4000-8000-000000000001";
        let b = pqc_publish_body("o1", "me", &json!({ "address_id": aid, "key": b64, "p_actor": "other" })).unwrap();
        assert_eq!(b["p_actor"], "me", "the publisher is the signed-in person");
        assert_eq!(b["p_key"], format!("\\x{}", "c6".repeat(100)));
        assert_eq!(b["p_dry"], false);
        assert!(pqc_publish_body("o", "m", &json!({ "address_id": aid, "key": "!!notbase64" })).is_none(), "REFUSED: not base64");
        assert!(pqc_publish_body("o", "m", &json!({ "address_id": aid, "key": base64::engine::general_purpose::STANDARD.encode([1u8; 10]) })).is_none(), "REFUSED: too small");
        assert!(pqc_publish_body("o", "m", &json!({ "address_id": "x'; drop", "key": b64 })).is_none(), "REFUSED: a malformed mailbox id");
        assert_eq!(pqc_status("plan_not_entitled"), 402);
        assert_eq!(pqc_status("secret_key_refused"), 422);
    }
    #[test]
    fn n4_gate_the_send_gate_hands_every_recipient_and_names_files() {
        let v = |x: &[&str]| x.iter().map(|s| s.to_string()).collect::<Vec<String>>();
        let b = pqc_send_gate_body("o", "u", &v(&["A@x.co", "b@x.co"]), &v(&["b@x.co"]), &v(&[" c@x.co "]), &json!({ "body": "hello", "html": "<p>x</p>", "attachment_ids": ["f1"] }));
        assert_eq!(b["p_addresses"], json!(["a@x.co", "b@x.co", "c@x.co"]), "to, cc and bcc, lower case, no doubles: a bcc person must be locked for too");
        assert_eq!(b["p_body"], "hello");
        assert_eq!(b["p_html"], "<p>x</p>");
        assert_eq!(b["p_has_files"], true);
        assert_eq!(b["p_fresh_s"], 900);
        assert_eq!((b["p_org"].as_str(), b["p_actor"].as_str()), (Some("o"), Some("u")));
        let plain = pqc_send_gate_body("o", "u", &v(&["a@x.co"]), &[], &[], &json!({ "body": "x", "attachment_ids": [] }));
        assert_eq!(plain["p_has_files"], false);
        assert_eq!(plain["p_html"], "");
        assert_eq!(pqc_lock_status("always_unlocked"), 422);
        assert_eq!(pqc_lock_status("always_files"), 422);
    }

    #[test]
    fn e261_doors_bodies_and_the_head_text() {
        for p in ["mail.pqc.watch", "mail.pqc.answer", "mail.pqc.consistency", "mail.pqc.still"] {
            assert!(owns(p) && pqc_watch_owns(p) && !pqc_owns(p), "{p}");
        }
        assert!(!pqc_watch_owns("mail.pqc.watchx") && !owns("mail.pqc.head"));
        let id = "00000000-0000-4000-8000-000000000001";
        let (d, b) = pqc_watch_call("mail.pqc.watch", "o", "me", &json!({ "address_id": id, "p_actor": "other", "seen_fp": "ab" })).unwrap();
        assert_eq!((d, b["p_actor"].as_str()), ("pqc_watch261", Some("me")));
        assert!(pqc_watch_call("mail.pqc.watch", "o", "m", &json!({ "address_id": "x' or 1=1" })).is_none(), "REFUSED: malformed mailbox id");
        assert!(pqc_watch_call("mail.pqc.answer", "o", "m", &json!({ "answer": "not_me" })).is_none(), "REFUSED: no alert");
        assert!(pqc_watch_call("mail.pqc.consistency", "o", "m", &json!({ "first": "0" })).is_none(), "REFUSED: size zero");
        assert!(pqc_watch_call("mail.pqc.consistency", "o", "m", &json!({ "first": "3", "second": "-1" })).is_none(), "REFUSED: a negative size");
        assert_eq!(pqc_watch_call("mail.pqc.consistency", "o", "m", &json!({ "first": "3" })).unwrap().1["p_second"], Value::Null);
        assert!(pqc_watch_call("mail.pqc.still", "o", "m", &json!({ "address": "a@b.c", "fp": "12" })).is_none(), "REFUSED: a short fingerprint");
        assert!(pqc_door_missing(r#"{"code":"PGRST202"}"#) && !pqc_door_missing(r#"{"code":"57014"}"#), "only a missing door falls back");
        assert!(pqc_line_unsigned(&json!({ "line": { "head": null } })) && !pqc_line_unsigned(&json!({ "line": { "head": {} } })) && !pqc_line_unsigned(&json!({})));
        let (r, l) = ("a".repeat(64), "b".repeat(128));
        assert_eq!(dc::pqc_log_head_text(7, &r, &l).unwrap(), format!("anexo-mail-key-log-head-v1\n7\n{r}\n{l}"));
        assert!(dc::pqc_log_head_text(0, &r, &l).is_none() && dc::pqc_log_head_text(1, "A", &l).is_none(), "REFUSED: a malformed head");
    }
    // ---- 22 Dec 2026, SQL E257 ----
    #[test]
    fn e257_company_doors_are_owned_by_exact_name() {
        for p in ["mail.company.offer", "mail.company.check", "mail.company.create", "mail.company.state", "mail.company.retry", "mail.company.receipt", "mail.company.witness", "mail.company.seal"] {
            assert!(owns(p) && company_owns(p), "{p}");
        }
        for p in ["mail.company", "mail.company.", "mail.company.receiptx", "mail.company.createx", "mail.companyx.create", "mail.company.delete", "team.company.create", "mail.company.sealx"] {
            assert!(!company_owns(p), "{p}");
        }
    }

    #[test]
    fn e257_create_body_needs_a_good_key_and_never_trusts_the_caller_for_who_he_is() {
        let input = json!({ "domain_id": "d", "local": "Nauman", "display_name": "Nauman S", "signin": true, "idempotency_key": "key-0123456789abcdef",
                            "p_actor": "someone-else", "org_id": "another-org" });
        let b = company_create_body("org-1", "me-1", &input).unwrap();
        assert_eq!(b["p_org"], "org-1");
        assert_eq!(b["p_actor"], "me-1", "the maker is the signed-in person, never a field of the request");
        assert_eq!(b["p_key"], "key-0123456789abcdef");
        assert_eq!(b["p_signin"], true);
        assert!(company_create_body("o", "m", &json!({ "domain_id": "d", "local": "x" })).is_none(), "REFUSED: no key");
        assert!(company_create_body("o", "m", &json!({ "idempotency_key": "short" })).is_none(), "REFUSED: a malformed key");
        let quiet = company_create_body("o", "m", &json!({ "idempotency_key": "key-0123456789abcdef", "signin": "yes" })).unwrap();
        assert_eq!(quiet["p_signin"], false, "the switch is on only for a real true");
    }

    #[test]
    fn e257_the_message_id_of_the_welcome_mail_never_leaves_the_server() {
        let v = company_public(json!({ "ok": true, "address": "a@b.example", "welcome_mid": "setup.x@anexomail.com", "welcome_state": "sent" }));
        assert!(v.get("welcome_mid").is_none() && v["welcome_state"] == "sent" && v["address"] == "a@b.example");
        assert_eq!(company_public(Value::Null), Value::Null);
    }

    #[test]
    fn e262_lock_doors_by_exact_name_and_their_statuses() {
        for p in ["mail.pqc.lock", "mail.pqc.lock.mode", "mail.pqc.lock.mode.set", "mail.pqc.lock.receipt"] {
            assert!(owns(p) && pqc_lock_owns(p), "{p}");
        }
        for p in ["mail.pqc.lockx", "mail.pqc.lock.", "mail.pqc.unlock", "mail.pqc.lock.mode.setx", "team.pqc.lock", "mail.pqc.lock.delete"] {
            assert!(!pqc_lock_owns(p), "{p}");
        }
        assert_eq!(pqc_lock_status("key_changed"), 409);
        assert_eq!(pqc_lock_status("plan_old"), 409);
        assert_eq!(pqc_lock_status("not_member"), 403);
        assert_eq!(pqc_lock_status("busy"), 429);
        assert_eq!(pqc_lock_status("off"), 503);
        assert_eq!(pqc_lock_status("key_missing"), 422);
        assert_eq!(pqc_lock_status("lock_too_large"), 413);
    }

    #[test]
    fn e262_the_lock_request_is_read_strictly() {
        let a = pqc_lock_ask(&json!({ "to": [" A@x.example ", "a@x.example", "b@x.example"], "from": "Me@x.example", "text": "hello" })).ok().unwrap();
        assert_eq!(a.to, vec!["a@x.example", "b@x.example"], "lower case, no doubles");
        assert_eq!(a.from.as_deref(), Some("me@x.example"));
        assert_eq!(a.content, b"hello");
        let own = pqc_lock_ask(&json!({ "to": ["a@x.example"], "from": "a@x.example", "text": "x" })).ok().unwrap();
        assert!(own.from.is_none(), "a sender who is also a recipient is one person");
        // subject and files are locked inside the mail
        let pr = pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "body", "subject": "Secret price", "files": [{ "name": "a.pdf", "type": "application/pdf", "data_b64": "AAEC\nAwQ=" }] })).ok().unwrap();
        assert!(pr.protected && String::from_utf8_lossy(&pr.content).contains("hp=\"cipher\"") && String::from_utf8_lossy(&pr.content).contains("filename=\"a.pdf\""));
        assert!(!pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "body" })).ok().unwrap().protected);
        assert!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "files": [{ "name": "a.pdf", "data_b64": "AAEC" }] })).ok().unwrap().protected);
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "b", "files": [{ "name": "a.pdf", "data_b64": "***" }] })).err(), Some("lock_file"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "b", "files": "x" })).err(), Some("lock_file"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "b", "files": [{ "name": "../x", "data_b64": "AAEC" }] })).err(), Some("lock_file_name"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "content_b64": "AAEC", "subject": "s" })).err(), Some("bad_lock"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "b", "subject": "a\nb" })).err(), Some("lock_subject"));
        assert_eq!(pqc_lock_ask(&json!({ "to": [], "text": "x" })).err(), Some("no_recipient"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example", 7], "text": "x" })).err(), Some("bad_address"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"] })).err(), Some("bad_lock"), "REFUSED: nothing to lock");
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "" })).err(), Some("bad_lock"));
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "text": "x", "content_b64": "eA==" })).err(), Some("bad_lock"), "REFUSED: two bodies");
        assert_eq!(pqc_lock_ask(&json!({ "to": ["a@x.example"], "content_b64": "not base64!" })).err(), Some("bad_lock"));
        let many: Vec<String> = (0..101).map(|i| format!("p{i}@x.example")).collect();
        assert_eq!(pqc_lock_ask(&json!({ "to": many, "text": "x" })).err(), Some("too_many"));
        let b = pqc_lock_ask(&json!({ "to": ["a@x.example"], "content_b64": "aGk=" })).ok().unwrap();
        assert_eq!(b.content, b"hi");
    }

    #[test]
    fn e262_the_engine_checks_a_key_itself_then_locks_and_only_the_right_key_opens() {
        use base64::Engine as _;
        use sha2::{Digest, Sha512};
        const NOW: u64 = 1_800_000_000;
        let k65: &[u8] = include_bytes!("pqcsig_vector_65.bin");
        let k87: &[u8] = include_bytes!("pqcsig_vector_87.bin");
        let s65: &[u8] = include_bytes!("pqclock_vector_65_sk.bin");
        let s87: &[u8] = include_bytes!("pqclock_vector_87_sk.bin");
        let item = |k: &[u8]| json!({ "key": base64::engine::general_purpose::STANDARD.encode(k), "key512": hex(&Sha512::digest(k)) });
        let r65 = pqc_lock_recipient(&item(k65), NOW).expect("the official ML-KEM-768 + X25519 key");
        let r87 = pqc_lock_recipient(&item(k87), NOW).expect("the official ML-KEM-1024 + X448 key");
        assert_eq!((r65.alg, r87.alg), (35, 36));
        // REFUSED: bytes that are not the bytes the database hashed; a key with one changed byte; a key from before its own time; rubbish
        let mut wrong = item(k65);
        wrong["key512"] = json!(hex(&Sha512::digest(k87)));
        assert_eq!(pqc_lock_recipient(&wrong, NOW).err(), Some("lock_key_changed"));
        let mut bad = k65.to_vec();
        let n = bad.len() - 40;
        bad[n] ^= 1;
        assert_eq!(pqc_lock_recipient(&item(&bad), NOW).err(), Some("lock_key_shape"), "REFUSED: the key's own signatures no longer hold");
        assert_eq!(pqc_lock_recipient(&item(k65), 1_000).err(), Some("lock_key_shape"), "REFUSED: a clock before the key was made");
        assert_eq!(pqc_lock_recipient(&json!({ "key": "AAAA", "key512": "" }), NOW).err(), Some("lock_key_shape"));
        // ONE mail for both people: each opens it with his own secret key, nobody else's key helps
        let words = "Board pack: the figures stay between us.".as_bytes();
        let bin = crate::pqclock_core::lock(&[r65, r87], words).expect("locked");
        assert!(!bin.windows(words.len()).any(|w| w == words), "the words are not readable in the locked bytes");
        for sk in [s65, s87] {
            let sec = crate::pqclock_core::secret_from_key(sk).expect("secret key");
            let open = crate::pqclock_core::open_message(&bin, &sec).expect("opens");
            assert_eq!(crate::pqclock_core::literal_content(&open).expect("literal"), words);
        }
        let only65 = crate::pqclock_core::lock(&[pqc_lock_recipient(&item(k65), NOW).unwrap()], words).unwrap();
        let sec87 = crate::pqclock_core::secret_from_key(s87).unwrap();
        assert_eq!(crate::pqclock_core::open_message(&only65, &sec87).err(), Some("open_not_for_this_key"), "REFUSED: a person the mail was not locked for");
        let armored = crate::pqclock_core::armor(&only65);
        assert!(armored.starts_with("-----BEGIN PGP MESSAGE-----") && armored.trim_end().ends_with("-----END PGP MESSAGE-----"));
    }
}
