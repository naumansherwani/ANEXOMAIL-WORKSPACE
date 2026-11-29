// ANEXOMAIL ADMIN DESK mailguard.rs (BL-49 B11 step F2, 29 Nov 2026): the INBOUND SPOOF AND LINK GUARD. Rust + Tokio + Axum 0.8, Rule 52 (sealed router answers, kernel-verified in the browser).
// WHAT IT DOES: reads the facts of one inbound message and sends ONLY closed words and counts to SQL AD42 (desk.mailguard_record); the DATABASE decides clean | caution | suspicious | spoof. This file never rejects mail.
//   1) LINKS: WHATWG URL parse (the `url` crate), IDNA / UTS #46 (the `idna` crate), UTS #39 (the `unicode-security` crate, Unicode data version below): restriction level, mixed script, confusable skeleton against OUR known company
//      domains (the skeleton is compared and thrown away, never stored or shown), user-info trick (a@b), IP literals, punycode labels, plain http, and known redirect wrappers unrolled FROM THE ADDRESS ITSELF (no network call, no click, no SSRF).
//   2) IMAGES: remote images are counted and never fetched; 0/1 pixel, hidden and beacon-path images are counted as trackers.
//   3) AUTHENTICATION: RFC 8601 Authentication-Results is trusted ONLY when its authserv-id is OUR border MTA's (the trusted list starts empty); DMARC words follow RFC 9989 (obsoletes RFC 7489): the border MTA's dmarc=pass means an ALIGNED pass.
//      ARC (RFC 8617) is read as pass | fail | none; a failed chain is the same as no chain and never rescues a failed DMARC.
// RULE 52 COMBO: S = the read answer is one closed JSON shape on the sealed router; M = RFC 9989 alignment words only; L = OWASP Logging: this file logs no address, host, URL, subject or message id, only counts and closed words.
// HONEST LIMITS: the ingest path that collects the message headers and HTML calls `facts_for` and `record`; this file does not read the mail spool itself.
use crate::bind_exception::valid_case;
use crate::bridge::owner;
use crate::door::{lit, rows};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;
use sha2::{Digest, Sha256};
use unicode_security::{confusable_detection::skeleton, MixedScript, RestrictionLevel, RestrictionLevelDetection};
use url::{Host, Url};

pub const UNICODE_DATA: (u64, u64, u64) = unicode_security::UNICODE_VERSION;
pub const VERDICTS: [&str; 4] = ["clean", "caution", "suspicious", "spoof"];
pub const REASONS: [&str; 15] = ["auth_untrusted", "dmarc_fail", "dmarc_none", "spf_fail", "dkim_fail", "arc_fail", "from_lookalike", "from_mixed_script", "from_unrestricted", "link_lookalike", "link_mixed_script", "link_userinfo", "link_ip", "link_punycode", "link_http"];
const REASONS_ALL: [&str; 16] = ["auth_untrusted", "dmarc_fail", "dmarc_none", "spf_fail", "dkim_fail", "arc_fail", "from_lookalike", "from_mixed_script", "from_unrestricted", "link_lookalike", "link_mixed_script", "link_userinfo", "link_ip", "link_punycode", "link_http", "tracker_images"];
pub const MAX_ITEMS: usize = 200;
const CAP: usize = 500;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }

// ---------- 1) one host ----------
#[derive(Debug, Clone, Default, PartialEq)]
pub struct HostFacts { pub level: &'static str, pub mixed: bool, pub confusable: bool, pub punycode: bool }
fn level_word(l: RestrictionLevel) -> &'static str {
    match l { RestrictionLevel::ASCIIOnly => "ascii", RestrictionLevel::SingleScript => "single", RestrictionLevel::HighlyRestrictive => "highly", RestrictionLevel::ModeratelyRestrictive => "moderately", RestrictionLevel::MinimallyRestrictive => "minimally", RestrictionLevel::Unrestricted => "unrestricted" }
}
fn rank(w: &str) -> u8 { match w { "ascii" => 0, "single" => 1, "highly" => 2, "moderately" => 3, "minimally" => 4, _ => 5 } }
fn under(host: &str, base: &str) -> bool { host == base || host.strip_suffix(base).map(|p| p.ends_with('.')).unwrap_or(false) }
fn skel(s: &str) -> String { skeleton(s).collect::<String>() }

/// UTS #39 facts of ONE host name (any case, ASCII punycode or Unicode). `known` = our own company domains (lower case, ASCII or Unicode).
pub fn host_facts(host: &str, known: &[String]) -> HostFacts {
    let lower = host.trim_end_matches('.').to_lowercase();
    let (uni, res) = idna::domain_to_unicode(&lower);
    let uni = if res.is_ok() { uni } else { lower.clone() };
    let punycode = lower.split('.').any(|l| l.starts_with("xn--"));
    let mut level = "ascii"; let mut mixed = false;
    for label in uni.split('.') {
        let w = level_word(label.detect_restriction_level());
        if rank(w) > rank(level) { level = w; }
        if !label.is_single_script() { mixed = true; }
    }
    let hs = skel(&uni);
    let confusable = known.iter().any(|k| {
        let k = k.trim_end_matches('.').to_lowercase();
        if k.is_empty() || under(&uni, &k) || under(&lower, &k) { return false; }   // the real domain (or a sub-domain of it) is never "a lookalike of itself"
        let ks = skel(&k); hs == ks || hs.strip_suffix(ks.as_str()).map(|p| p.ends_with('.')).unwrap_or(false)
    });
    HostFacts { level, mixed, confusable, punycode }
}

// ---------- 2) one link ----------
#[derive(Debug, Clone, Default, PartialEq)]
pub struct LinkFacts { pub mixed: bool, pub confusable: bool, pub userinfo: bool, pub ip: bool, pub punycode: bool, pub wrapped: bool, pub http: bool }
/// Known redirect wrappers: (host, path, query key). The destination is read from the address itself; nothing is fetched.
const WRAPPERS: [(&str, &str, &str); 5] = [("www.google.com", "/url", "q"), ("google.com", "/url", "q"), ("l.facebook.com", "/l.php", "u"), ("safelinks.protection.outlook.com", "/", "url"), ("www.linkedin.com", "/redir/redirect", "url")];
fn unwrap_once(u: &Url) -> Option<Url> {
    let h = u.host_str()?.to_lowercase();
    let h = h.trim_start_matches("emea01.").trim_start_matches("eur01.").to_string();   // Outlook safelinks regional prefixes are different hosts: matched by suffix below
    for (wh, wp, wk) in WRAPPERS {
        if (h == wh || h.ends_with(&format!(".{wh}"))) && u.path().starts_with(wp) {
            let v = u.query_pairs().find(|(k, _)| k == wk)?.1.into_owned();
            return Url::parse(&v).ok().filter(|x| matches!(x.scheme(), "http" | "https"));
        }
    }
    None
}
/// Facts of one address. Only http and https addresses count as links (mailto: and the like are not links to a site). A wrapper is unrolled (at most 3 times) and the DESTINATION is judged.
pub fn link_facts(raw: &str, known: &[String]) -> Option<LinkFacts> {
    let mut u = Url::parse(raw.trim()).ok().filter(|x| matches!(x.scheme(), "http" | "https"))?;
    let mut wrapped = false;
    for _ in 0..3 { match unwrap_once(&u) { Some(n) => { u = n; wrapped = true; } None => break } }
    let userinfo = !u.username().is_empty() || u.password().is_some();
    let (ip, hf) = match u.host() {
        Some(Host::Ipv4(_)) | Some(Host::Ipv6(_)) => (true, HostFacts::default()),
        Some(Host::Domain(d)) => (false, host_facts(d, known)),
        None => return None,
    };
    Some(LinkFacts { mixed: hf.mixed || rank(hf.level) >= rank("minimally"), confusable: hf.confusable, userinfo, ip, punycode: hf.punycode, wrapped, http: u.scheme() == "http" })
}

// ---------- 3) the HTML of the message: <a href> and <img> ----------
#[derive(Debug, Default, PartialEq)]
pub struct HtmlFacts { pub hrefs: Vec<String>, pub images_remote: usize, pub images_tracker: usize }
fn attr_val(tag: &str, name: &str) -> Option<String> {
    let l = tag.to_lowercase(); let mut from = 0;
    while let Some(p) = l[from..].find(name) {
        let s = from + p; let before_ok = s == 0 || !l.as_bytes()[s - 1].is_ascii_alphanumeric() && l.as_bytes()[s - 1] != b'-';
        let mut i = s + name.len(); let b = tag.as_bytes();
        while i < b.len() && b[i] == b' ' { i += 1; }
        if before_ok && i < b.len() && b[i] == b'=' {
            i += 1; while i < b.len() && b[i] == b' ' { i += 1; }
            if i >= b.len() { return None; }
            return Some(if b[i] == b'"' || b[i] == b'\'' { let q = b[i]; let r = &tag[i + 1..]; r[..r.bytes().position(|c| c == q).unwrap_or(r.len())].to_string() } else { let r = &tag[i..]; r[..r.bytes().position(|c| c == b' ' || c == b'>').unwrap_or(r.len())].to_string() });
        }
        from = s + name.len();
    }
    None
}
fn tiny(v: &str) -> bool { let t = v.trim().trim_end_matches("px"); matches!(t.parse::<f64>(), Ok(n) if n <= 1.0) }
fn beacon(src: &str) -> bool { let l = src.to_lowercase(); ["/open", "pixel", "track", "beacon", "/wf/open", "/o.gif", "/e/o"].iter().any(|w| l.contains(w)) }
/// A small tag scanner (no network, no script, no style engine): `<a href>` addresses and `<img>` counts. Enough to find what a link or a pixel is, never enough to run anything.
pub fn html_facts(html: &str) -> HtmlFacts {
    let mut f = HtmlFacts::default(); let b = html.as_bytes(); let mut i = 0;
    while i < b.len() {
        if b[i] != b'<' { i += 1; continue; }
        let Some(e) = html[i..].find('>') else { break };
        let tag = &html[i + 1..i + e]; i += e + 1;
        let name: String = tag.chars().take_while(|c| c.is_ascii_alphabetic()).collect::<String>().to_lowercase();
        if name == "a" { if let Some(h) = attr_val(tag, "href") { if f.hrefs.len() < CAP { f.hrefs.push(h); } } }
        else if name == "img" {
            let Some(src) = attr_val(tag, "src") else { continue };
            let s = src.trim().to_lowercase();
            if s.starts_with("http://") || s.starts_with("https://") || s.starts_with("//") {
                f.images_remote = (f.images_remote + 1).min(CAP);
                let style = attr_val(tag, "style").unwrap_or_default().to_lowercase().replace(' ', "");
                let hidden = style.contains("display:none") || style.contains("visibility:hidden") || style.contains("width:0") || style.contains("height:0") || style.contains("width:1px") || style.contains("height:1px");
                if hidden || attr_val(tag, "width").map(|v| tiny(&v)).unwrap_or(false) || attr_val(tag, "height").map(|v| tiny(&v)).unwrap_or(false) || beacon(&s) { f.images_tracker = (f.images_tracker + 1).min(CAP); }
            }
        }
    }
    f
}

// ---------- 4) Authentication-Results (RFC 8601 + RFC 9989 words + RFC 8617) ----------
#[derive(Debug, Clone, PartialEq)]
pub struct AuthFacts { pub trusted: bool, pub dmarc: &'static str, pub spf: &'static str, pub dkim: &'static str, pub arc: &'static str }
fn word3(v: &str) -> &'static str { match v { "pass" => "pass", "fail" => "fail", "none" => "none", _ => "unknown" } }
/// Reads ONLY the first Authentication-Results header whose authserv-id is `own_id` (RFC 8601 section 5 and 7.1: any other header says nothing; the trusted list starts empty). No such header: trusted=false and every result unknown.
pub fn parse_auth_results(headers: &[String], own_id: &str) -> AuthFacts {
    let mut a = AuthFacts { trusted: false, dmarc: "unknown", spf: "unknown", dkim: "unknown", arc: "none" };
    if own_id.is_empty() { return a; }
    for h in headers {
        let mut parts = h.split(';'); let id = parts.next().unwrap_or("").split_whitespace().next().unwrap_or("").to_lowercase();
        if id != own_id.to_lowercase() { continue; }
        a.trusted = true; let (mut dk_pass, mut dk_fail, mut dk_other) = (false, false, false);
        for p in parts {
            let tok = p.split_whitespace().next().unwrap_or(""); let Some((m, r)) = tok.split_once('=') else { continue };
            let (m, r) = (m.to_lowercase(), r.to_lowercase());
            match m.as_str() {
                "dmarc" => a.dmarc = match r.as_str() { "pass" => "aligned_pass", "fail" => "aligned_fail", "none" => "none", _ => "unknown" },
                "spf" => a.spf = word3(&r),
                "dkim" => match r.as_str() { "pass" => dk_pass = true, "fail" => dk_fail = true, _ => dk_other = true },
                "arc" => a.arc = match r.as_str() { "pass" => "pass", "fail" => "fail", _ => "none" },
                _ => {}   // unknown methods are ignored (RFC 8601 section 4.1)
            }
        }
        a.dkim = if dk_pass { "pass" } else if dk_fail { "fail" } else if dk_other { "unknown" } else { "none" };
        break;
    }
    a
}

// ---------- 5) the closed facts sent to SQL ----------
/// The 18 closed keys of desk.mailguard_record. `from_domain` is the RFC5322.From domain (used here, never sent).
pub fn facts_for(auth: &AuthFacts, from_domain: &str, html: &str, known: &[String]) -> serde_json::Value {
    let hf = host_facts(from_domain, known); let h = html_facts(html);
    let mut c = (0usize, 0usize, 0usize, 0usize, 0usize, 0usize, 0usize, 0usize); // links, mixed, confusable, userinfo, ip, punycode, wrapped, http
    for href in &h.hrefs { if let Some(l) = link_facts(href, known) {
        c.0 += 1; c.1 += l.mixed as usize; c.2 += l.confusable as usize; c.3 += l.userinfo as usize; c.4 += l.ip as usize; c.5 += l.punycode as usize; c.6 += l.wrapped as usize; c.7 += l.http as usize;
    } }
    let t = |x: usize| x.min(CAP);
    let (dmarc, spf, dkim, arc) = if auth.trusted { (auth.dmarc, auth.spf, auth.dkim, auth.arc) } else { ("unknown", "unknown", "unknown", "none") };
    // an ASCII-only name can be a lookalike (paypa1.com) but never mixed-script; the SQL CHECK says the same
    serde_json::json!({"trusted": auth.trusted, "dmarc": dmarc, "spf": spf, "dkim": dkim, "arc": arc, "from_level": hf.level, "from_mixed": hf.mixed, "from_confusable": hf.confusable,
        "links": t(c.0), "link_mixed": t(c.1), "link_confusable": t(c.2), "link_userinfo": t(c.3), "link_ip": t(c.4), "link_punycode": t(c.5), "link_wrapped": t(c.6), "link_http": t(c.7),
        "images_remote": t(h.images_remote), "images_tracker": t(h.images_tracker.min(h.images_remote))})
}
/// The message key: SHA-256 of the Message-ID, 64 hex. The Message-ID itself is never sent or stored.
pub fn msg_key(message_id: &str) -> String { Sha256::digest(message_id.trim().as_bytes()).iter().map(|b| format!("{b:02x}")).collect() }
pub const OUTCOMES: [&str; 8] = ["ok", "duplicate", "unknown_case", "bad_shape", "bad_word", "bad_count", "untrusted_claims", "msg_reused"];
/// Writes one verdict through the AD42 door and returns its closed outcome word (anything else is an error: fail closed).
pub async fn record(c: &tokio_postgres::Client, case_ref: &str, message_id: &str, facts: &serde_json::Value) -> Result<String, String> {
    if !valid_case(case_ref) { return Err("bad_case".into()); }
    let q = format!("select desk.mailguard_record({}, {}, {}::jsonb)", lit(case_ref), lit(&msg_key(message_id)), lit(&facts.to_string()));
    let r = rows(c, &q).await.map_err(|e| format!("db: {e}"))?;
    let w = r.first().and_then(|x| x.get(0)).unwrap_or("").to_string();
    if OUTCOMES.contains(&w.as_str()) { Ok(w) } else { Err("bad_outcome".into()) }
}

/// ONE call for the mail door: header results + From domain + HTML in, one stored verdict out (closed outcome word). `own_authserv` = OUR border MTA's authserv-id (empty = trust nothing). `known` = our own company domains.
pub async fn guard_message(c: &tokio_postgres::Client, case_ref: &str, message_id: &str, auth_headers: &[String], own_authserv: &str, from_domain: &str, html: &str, known: &[String]) -> Result<String, String> {
    let facts = facts_for(&parse_auth_results(auth_headers, own_authserv), from_domain, html, known);
    record(c, case_ref, message_id, &facts).await
}

// ---------- 6) the READ door for the case card ----------
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct In { case_ref: String }
fn word_in(v: &serde_json::Value, list: &[&str]) -> bool { v.as_str().map(|s| list.contains(&s)).unwrap_or(false) }
fn count(v: &serde_json::Value) -> bool { v.as_i64().map(|n| (0..=CAP as i64).contains(&n)).unwrap_or(false) }
/// Is one row exactly the AD42 reader shape (14 closed fields)? Anything else fails the whole answer.
pub fn row_ok(r: &serde_json::Value) -> bool {
    let Some(o) = r.as_object() else { return false };
    o.len() == 14 && o.get("msg_ref").and_then(|x| x.as_str()).map(|s| s.len() == 64 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))).unwrap_or(false)
        && o["at"].is_string() && word_in(&o["verdict"], &VERDICTS) && o["reasons"].as_array().map(|a| a.len() <= 20 && a.iter().all(|x| word_in(x, &REASONS_ALL))).unwrap_or(false)
        && o["trusted"].is_boolean() && word_in(&o["dmarc"], &["aligned_pass", "aligned_fail", "none", "unknown"]) && word_in(&o["spf"], &["pass", "fail", "none", "unknown"]) && word_in(&o["dkim"], &["pass", "fail", "none", "unknown"])
        && word_in(&o["arc"], &["pass", "fail", "none"]) && word_in(&o["from_level"], &["ascii", "single", "highly", "moderately", "minimally", "unrestricted"])
        && count(&o["links"]) && count(&o["link_wrapped"]) && count(&o["images_remote"]) && count(&o["images_tracker"])
}
/// POST /desk/v1/case/mailguard {case_ref}: 200 {items:[...up to 200 newest verdicts...]}; 404 {error:"no_case"} when the case has no verdict row; 503 {error:"data_unavailable"} when the database answered a shape that is not allowed.
pub async fn read(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<In>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !valid_case(&b.case_ref) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let q = format!("select coalesce(json_agg(t), '[]'::json)::text from (select msg_ref, at, verdict, reasons, trusted, dmarc, spf, dkim, arc, from_level, links, link_wrapped, images_remote, images_tracker from desk.mailguard_for_case('{o}'::uuid, {})) t", lit(&b.case_ref));
    match rows(&c, &q).await {
        Ok(v) => match v.first().and_then(|r| r.get(0)).and_then(|j| serde_json::from_str::<Vec<serde_json::Value>>(j).ok()) {
            Some(items) if items.iter().all(row_ok) && items.len() <= MAX_ITEMS => { if items.is_empty() { return err(StatusCode::NOT_FOUND, "no_case"); } out(StatusCode::OK, serde_json::json!({"items": items}).to_string()) }
            _ => { eprintln!("desk mailguard: the database answered a shape that is not allowed"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
        },
        Err(e) => { eprintln!("desk mailguard: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn known() -> Vec<String> { vec!["apple.com".into(), "paypal.com".into(), "anexomail.com".into()] }
    #[test] fn unicode_data_is_the_crates_current_table() { assert!(UNICODE_DATA.0 >= 17); }
    #[test] fn plain_ascii_host_is_clean() { let h = host_facts("www.example.org", &known()); assert_eq!(h, HostFacts { level: "ascii", mixed: false, confusable: false, punycode: false }); }
    #[test] fn the_real_domain_and_its_subdomain_are_never_a_lookalike() { assert!(!host_facts("apple.com", &known()).confusable); assert!(!host_facts("id.apple.com", &known()).confusable); }
    #[test] fn cyrillic_a_in_apple_is_mixed_script_and_a_lookalike() { let h = host_facts("\u{0430}pple.com", &known()); assert!(h.mixed && h.confusable); assert!(rank(h.level) >= rank("minimally")); }
    #[test] fn a_whole_cyrillic_lookalike_is_single_script_but_still_confusable() { let h = host_facts("\u{0430}\u{0440}\u{0440}\u{04CF}\u{0435}.com", &known()); assert!(h.confusable, "skeleton must equal apple.com"); assert!(!h.mixed); }
    #[test] fn the_punycode_form_of_the_lookalike_is_decoded_and_caught() { let (p, _) = (idna::domain_to_ascii("\u{0430}pple.com").unwrap(), ()); assert!(p.starts_with("xn--")); let h = host_facts(&p, &known()); assert!(h.punycode && h.confusable && h.mixed); }
    #[test] fn digit_one_for_l_and_rn_for_m_are_lookalikes() { assert!(host_facts("paypa1.com", &known()).confusable); assert!(host_facts("anexornail.com", &known()).confusable); }
    #[test] fn a_lookalike_label_in_front_of_a_foreign_tld_is_caught_by_suffix() { assert!(host_facts("login.paypa1.com", &known()).confusable); }
    #[test] fn an_ordinary_german_site_is_not_flagged() { let h = host_facts("m\u{00FC}nchen.de", &known()); assert!(!h.confusable && !h.mixed && h.level == "single"); }
    #[test] fn userinfo_trick_is_seen() { let l = link_facts("https://www.anexomail.com@evil.example/login", &known()).unwrap(); assert!(l.userinfo && !l.confusable); }
    #[test] fn ip_literals_in_every_spelling_are_seen() { for u in ["http://192.168.0.1/x", "http://3232235521/x", "https://[::1]/x", "http://0xC0A80001/x"] { assert!(link_facts(u, &known()).unwrap().ip, "{u}"); } }
    #[test] fn http_is_seen_and_other_schemes_are_not_links() { assert!(link_facts("http://example.org/", &known()).unwrap().http); assert!(!link_facts("https://example.org/", &known()).unwrap().http); assert!(link_facts("mailto:a@b.c", &known()).is_none()); assert!(link_facts("javascript:alert(1)", &known()).is_none()); assert!(link_facts("not a url", &known()).is_none()); }
    #[test] fn a_known_wrapper_is_unrolled_without_network_and_the_destination_is_judged() {
        let l = link_facts("https://www.google.com/url?q=http%3A%2F%2F%D0%B0pple.com%2Fx&sa=D", &known()).unwrap(); assert!(l.wrapped && l.http && l.confusable);
        let l = link_facts("https://l.facebook.com/l.php?u=https%3A%2F%2Fexample.org%2F", &known()).unwrap(); assert!(l.wrapped && !l.http);
    }
    #[test] fn a_wrapper_pointing_at_a_non_http_target_is_not_unrolled() { let l = link_facts("https://www.google.com/url?q=javascript:alert(1)", &known()).unwrap(); assert!(!l.wrapped); }
    #[test] fn html_scan_finds_hrefs_and_trackers() {
        let h = html_facts(r#"<p><a href="https://example.org/a">x</a> <A HREF='http://evil.example/b'>y</A><img src="https://t.example/o.gif" width="1" height="1"><img src="https://cdn.example/logo.png" width="200"><img src="cid:abc"><img src="https://x.example/pixel?id=1"></p>"#);
        assert_eq!(h.hrefs, vec!["https://example.org/a", "http://evil.example/b"]); assert_eq!(h.images_remote, 3); assert_eq!(h.images_tracker, 2);
    }
    #[test] fn html_scan_survives_garbage() { let h = html_facts("<<<a href=\"x<img src='http://a/b'><"); assert!(h.hrefs.len() <= 1); let _ = html_facts(""); let _ = html_facts("<"); let _ = html_facts("<a href="); }
    #[test] fn auth_results_trust_only_our_authserv_id() {
        let own = vec!["mx.anexomail.com; spf=pass smtp.mailfrom=a@b.c; dkim=pass header.d=b.c; dmarc=pass header.from=b.c; arc=none".to_string()];
        let a = parse_auth_results(&own, "mx.anexomail.com"); assert!(a.trusted && a.dmarc == "aligned_pass" && a.spf == "pass" && a.dkim == "pass" && a.arc == "none");
        let forged = vec!["evil.example; dmarc=pass; spf=pass; dkim=pass".to_string()];
        let f = parse_auth_results(&forged, "mx.anexomail.com"); assert!(!f.trusted && f.dmarc == "unknown" && f.spf == "unknown" && f.dkim == "unknown");
        assert!(!parse_auth_results(&own, "").trusted);   // the trusted list starts empty
    }
    #[test] fn auth_results_words_are_closed() {
        let h = vec!["MX.ANEXOMAIL.COM; dmarc=fail; spf=softfail; dkim=fail; dkim=pass; arc=weird; foo=bar".to_string()];
        let a = parse_auth_results(&h, "mx.anexomail.com"); assert!(a.dmarc == "aligned_fail" && a.spf == "unknown" && a.dkim == "pass" && a.arc == "none");
    }
    #[test] fn the_first_trusted_header_wins_and_a_later_forged_one_cannot_change_it() {
        let h = vec!["mx.anexomail.com; dmarc=fail".to_string(), "mx.anexomail.com; dmarc=pass".to_string()];
        assert_eq!(parse_auth_results(&h, "mx.anexomail.com").dmarc, "aligned_fail");
    }
    #[test] fn facts_have_exactly_the_eighteen_keys_and_fit_the_sql_rules() {
        let a = parse_auth_results(&["mx.anexomail.com; dmarc=pass; spf=pass; dkim=pass".to_string()], "mx.anexomail.com");
        let f = facts_for(&a, "example.org", r#"<a href="https://example.org">x</a><img src="https://t.example/o.gif" width=1>"#, &known());
        let o = f.as_object().unwrap(); assert_eq!(o.len(), 18);
        for k in ["trusted","dmarc","spf","dkim","arc","from_level","from_mixed","from_confusable","links","link_mixed","link_confusable","link_userinfo","link_ip","link_punycode","link_wrapped","link_http","images_remote","images_tracker"] { assert!(o.contains_key(k), "{k}"); }
        assert_eq!(f["links"], 1); assert_eq!(f["images_remote"], 1); assert_eq!(f["images_tracker"], 1); assert_eq!(f["from_level"], "ascii");
    }
    #[test] fn an_untrusted_message_sends_no_claims() { let a = parse_auth_results(&[], "mx.anexomail.com"); let f = facts_for(&a, "example.org", "", &known()); assert_eq!((f["trusted"].as_bool(), f["dmarc"].as_str(), f["spf"].as_str(), f["dkim"].as_str(), f["arc"].as_str()), (Some(false), Some("unknown"), Some("unknown"), Some("unknown"), Some("none"))); }
    #[test] fn a_lookalike_from_domain_is_reported_with_a_non_ascii_level() { let a = parse_auth_results(&["mx.anexomail.com; dmarc=none".to_string()], "mx.anexomail.com"); let f = facts_for(&a, "\u{0430}pple.com", "", &known()); assert_eq!(f["from_confusable"], true); assert_eq!(f["from_mixed"], true); assert_ne!(f["from_level"], "ascii"); }
    #[test] fn an_ascii_lookalike_is_reported_as_a_lookalike_and_never_as_mixed() { let a = parse_auth_results(&["mx.anexomail.com; dmarc=none".to_string()], "mx.anexomail.com"); let f = facts_for(&a, "paypa1.com", "", &known()); assert_eq!((f["from_level"].as_str(), f["from_confusable"].as_bool(), f["from_mixed"].as_bool()), (Some("ascii"), Some(true), Some(false))); }
    #[test] fn counts_are_capped_at_500() { let html = "<a href=\"https://e.org\">".repeat(900); let f = facts_for(&parse_auth_results(&[], "x"), "example.org", &html, &known()); assert_eq!(f["links"], 500); }
    #[test] fn message_key_is_sha256_hex_and_never_the_id() { let k = msg_key(" <abc@x> "); assert_eq!(k.len(), 64); assert!(!k.contains("abc")); assert_eq!(k, msg_key("<abc@x>")); }
    #[test] fn read_rows_must_have_exactly_the_closed_shape() {
        let good = serde_json::json!({"msg_ref":"a".repeat(64),"at":"2026-11-29T00:00:00Z","verdict":"caution","reasons":["dmarc_none","tracker_images"],"trusted":true,"dmarc":"none","spf":"pass","dkim":"pass","arc":"none","from_level":"ascii","links":1,"link_wrapped":0,"images_remote":1,"images_tracker":1});
        assert!(row_ok(&good));
        for k in ["verdict","reasons","dmarc","from_level","links"] { let mut b = good.clone(); b.as_object_mut().unwrap().remove(k); assert!(!row_ok(&b), "{k}"); }
        let mut b = good.clone(); b["verdict"] = "fine".into(); assert!(!row_ok(&b)); let mut b = good.clone(); b["url"] = "https://x".into(); assert!(!row_ok(&b));
        let mut b = good.clone(); b["reasons"] = serde_json::json!(["a url https://x"]); assert!(!row_ok(&b)); let mut b = good.clone(); b["links"] = 501.into(); assert!(!row_ok(&b));
    }
    #[test] fn closed_lists_match_the_sql() { assert_eq!(VERDICTS.len(), 4); assert_eq!(REASONS_ALL.len(), REASONS.len() + 1); assert!(REASONS_ALL.contains(&"tracker_images")); assert_eq!(OUTCOMES.len(), 8); }
}

/// REAL-DATABASE WIRING TEST (his 30 Nov 2026 rule: no phase is wired without a real test). Not run by plain `cargo test` (it needs a scratch PG16 with AD01..AD42);
/// run it with: DESK_TEST_DB_URL=postgresql://postgres@/ad35t?host=/var/run/postgresql cargo test mailguard_wired -- --ignored
#[cfg(test)]
mod wired {
    use super::*;
    #[tokio::test] #[ignore]
    async fn mailguard_wired_rust_to_sql_to_reader() {
        let url = std::env::var("DESK_TEST_DB_URL").expect("set DESK_TEST_DB_URL to a scratch PG16 with AD01..AD42");
        let (c, conn) = tokio_postgres::connect(&url, tokio_postgres::NoTls).await.expect("connect"); tokio::spawn(conn);
        c.batch_execute("begin").await.unwrap();   // everything below is rolled back at the end
        let sfx = Sha256::digest(format!("{:?}", std::time::SystemTime::now()).as_bytes()).iter().take(4).map(|b| format!("{b:02x}")).collect::<String>();
        let adr: String = c.query_one("select local_part from desk.fadm_address limit 1", &[]).await.expect("an address").get(0);
        let actor: String = { let r = c.query_one(&format!("insert into desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) values ('w{sfx}@selftest.invalid', 'wired', 'agent', null, true, 'UTC') returning id::text"), &[]).await.unwrap(); r.get(0) };
        c.batch_execute(&format!("insert into desk.fadm_rel (object_type, object_id, relation, subject_type, subject_id, created_by) values ('unit', desk.fadm_unit_id('department','desk'), 'lead', 'owner', '{actor}', '{actor}')")).await.unwrap();
        let cref: String = c.query_one(&format!("insert into desk.fadm_case (queue, address, thread_id, subject) values ('support', '{adr}', 'thr-wired-{sfx}', 'wired') returning ref"), &[]).await.unwrap().get(0);
        let known = vec!["paypal.com".to_string(), "anexomail.com".to_string()];
        let own = "mx.anexomail.com"; let good = vec![format!("{own}; spf=pass; dkim=pass; dmarc=pass")]; let none = vec![format!("{own}; spf=pass; dkim=pass; dmarc=none")];
        let html_ok = r#"<a href="https://example.org/a">a</a><img src="https://t.example/o.gif" width="1" height="1">"#;
        // 1 genuine mail (a tracker image alone is not a danger)
        assert_eq!(guard_message(&c, &cref, "<m1@x>", &good, own, "example.org", html_ok, &known).await.unwrap(), "ok");
        // 2 a spoof: ASCII lookalike of a customer domain, no DMARC proof
        assert_eq!(guard_message(&c, &cref, "<m2@x>", &none, own, "paypa1.com", "", &known).await.unwrap(), "ok");
        // 3 a forged Authentication-Results from another server: nothing is trusted
        assert_eq!(guard_message(&c, &cref, "<m3@x>", &["evil.example; dmarc=pass; spf=pass; dkim=pass".to_string()], own, "example.org", "", &known).await.unwrap(), "ok");
        // 4 a user-info link trick
        assert_eq!(guard_message(&c, &cref, "<m4@x>", &good, own, "example.org", r#"<a href="https://www.paypal.com@evil.example/login">x</a>"#, &known).await.unwrap(), "ok");
        // 5 the same message again is a duplicate and writes nothing; the same id with other facts is refused
        assert_eq!(guard_message(&c, &cref, "<m1@x>", &good, own, "example.org", html_ok, &known).await.unwrap(), "duplicate");
        assert_eq!(guard_message(&c, &cref, "<m1@x>", &none, own, "example.org", html_ok, &known).await.unwrap(), "msg_reused");
        // 6 an unknown case is refused
        assert_eq!(guard_message(&c, "C-NOPE99", "<m6@x>", &good, own, "example.org", "", &known).await.unwrap(), "unknown_case");
        // the READER returns exactly the closed shape for every stored row, and the database decided what the facts say
        let j: String = c.query_one(&format!("select coalesce(json_agg(t), '[]'::json)::text from (select msg_ref, at, verdict, reasons, trusted, dmarc, spf, dkim, arc, from_level, links, link_wrapped, images_remote, images_tracker from desk.mailguard_for_case('{actor}'::uuid, '{cref}')) t"), &[]).await.unwrap().get(0);
        let items: Vec<serde_json::Value> = serde_json::from_str(&j).unwrap();
        assert_eq!(items.len(), 4, "four distinct messages are stored");
        assert!(items.iter().all(row_ok), "every row the database returns passes the Rust reader shape check");
        let verdict_of = |id: &str| items.iter().find(|i| i["msg_ref"] == msg_key(id)).map(|i| i["verdict"].as_str().unwrap().to_string()).unwrap();
        assert_eq!(verdict_of("<m1@x>"), "clean"); assert_eq!(verdict_of("<m2@x>"), "spoof"); assert_eq!(verdict_of("<m3@x>"), "caution"); assert_eq!(verdict_of("<m4@x>"), "suspicious");
        let m1 = items.iter().find(|i| i["msg_ref"] == msg_key("<m1@x>")).unwrap(); assert_eq!((m1["images_remote"].as_i64(), m1["images_tracker"].as_i64()), (Some(1), Some(1)));
        // the ledger holds one line per verdict, and the self-audit finds nothing
        let n: i64 = c.query_one("select count(*) from desk.fadm_ledger where kind = 'mailguard.verdict' and detail ->> 'case' = $1", &[&cref]).await.unwrap().get(0); assert_eq!(n, 4);
        let au: String = c.query_one("select desk.mailguard_audit()::text", &[]).await.unwrap().get(0); let au: serde_json::Value = serde_json::from_str(&au).unwrap();
        assert!(au["verdict_mismatch"] == 0 && au["no_ledger_line"] == 0 && au["untrusted_with_claims"] == 0 && au["spoof_without_reason"] == 0, "{au}");
        c.batch_execute("rollback").await.unwrap();
    }
}
