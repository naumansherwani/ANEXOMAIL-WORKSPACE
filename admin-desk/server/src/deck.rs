// ANEXOMAIL RESOLUTION HUB deck.rs (awam P7 K11.3.C, 28 Dec 2026): the 23 customer doors that ran on the old Bun server. Rust + Axum + Tokio + HTTP/3 client. His 08:29 law: a customer matter is the Hub's.
// ONE door, POST /desk/v1/vault/deck, under the vault prefix, so http_sig.rs demands RFC 9421 HMAC-SHA-512. Order is fixed:
// 1) vault_gate::require_open: only the Chairman, only while the vault is open (404 for anyone else, 423 while locked);
// 2) a closed request: {"door"} for one of 9 read doors, or {"door","args","change","dry","touch"} for one of 14 change doors; anything else is 400;
// 3) a change (never a dry run) is first written into the Hub's own record (AD88 fadm_hub_change_begin): right, closed door list, ONE fresh hardware touch for the seven dangerous doors, one line per change id;
// 4) a signed request to the Control Plane (own audience desk-deck, 60 s expiry, one use, HTTP/3) which runs ONE database door (AD87); 5) its answer is verified: key, request id, method, door, time;
// 6) the Hub signs the answer with Ed25519 AND ML-DSA-65 over the same bytes (own domain and FIPS 204 context).
// FAIL CLOSED: any doubt, no post-quantum key, database down = 503, never a made-up number. No money field exists on these doors. No screen uses this door yet: a Hub screen needs his look at a demo first.
use crate::door::{lit, rows};
use crate::lookup::{cp_pub, plane, uuid4, Breaker, Plane, ANS_DOMAIN, DEADLINE_SECS, EXPIRY, FRESH, REQ_DOMAIN};
use crate::sign::{hex, sha256_hex, unhex, Signer};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde_json::{json, Value};

pub const AUD_DECK: &str = "desk-deck";
pub const CP_PATH: &str = "/control/v1/deck";
pub const DOMAIN: &str = "anexo-hub-deck-v1";
pub const READS: [&str; 9] = ["admin/overview", "support/replies", "crm/state", "mailboxes", "glitch/health", "org/state", "org/list", "perf/overview", "storage/volumes"];
/// The change doors; true = dangerous, needs ONE fresh hardware touch (the same rows as desk.fadm_hub_door, AD88; a test keeps the two equal).
pub const WRITES: [(&str, bool); 14] = [("support/replies/:id/replied", false), ("movein/transition", false), ("movein/schedule", false), ("movein/mailbox", false), ("movein/dns", false), ("movein/runbook", false),
    ("movein/exception", false), ("movein/arm", true), ("movein/rollback", true), ("crm/toggle", true), ("org/kill-switch", true), ("org/impersonate", true), ("mailboxes/provision", true), ("storage/volume", true)];
const MAX_ARGS: usize = 8000;
const BEGIN_WORDS: [&str; 5] = ["ok", "not_chairman", "bad_input", "request_used", "no_fresh_touch"];

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, json!({"error": e}).to_string()) }
fn unavailable() -> Response { err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
fn uuid_ok(s: &str) -> bool { s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_digit() || (b'a'..=b'f').contains(&b) }) }

#[derive(Debug, PartialEq, Clone)]
pub enum Ask { Read { door: &'static str }, Write { door: &'static str, args: Value, change: String, dry: bool, touch: Option<i64> } }
impl Ask {
    pub fn method(&self) -> &'static str { match self { Ask::Read { .. } => "read", Ask::Write { .. } => "write" } }
    pub fn door(&self) -> &'static str { match self { Ask::Read { door } | Ask::Write { door, .. } => door } }
}
/// The closed request. A dangerous change without a touch is refused here already (the database refuses it again).
pub fn ask_of(b: &[u8]) -> Option<Ask> {
    if b.len() > MAX_ARGS + 400 { return None; }
    let v: Value = serde_json::from_slice(b).ok()?; let o = v.as_object()?; let d = o.get("door")?.as_str()?;
    if let Some(door) = READS.iter().find(|x| **x == d) { return (o.len() == 1).then_some(Ask::Read { door }); }
    let (door, danger) = WRITES.iter().find(|x| x.0 == d)?;
    if !o.keys().all(|k| ["door", "args", "change", "dry", "touch"].contains(&k.as_str())) { return None; }
    let args = o.get("args")?.clone(); if !args.is_object() || args.to_string().len() > MAX_ARGS { return None; }
    let change = o.get("change")?.as_str().filter(|s| uuid_ok(s))?.to_string();
    let dry = match o.get("dry") { None => false, Some(x) => x.as_bool()? };
    let touch = match o.get("touch") { None => None, Some(x) => Some(x.as_i64().filter(|t| *t >= 1)?) };
    if *danger && !dry && touch.is_none() { return None; }
    Some(Ask::Write { door, args, change, dry, touch })
}
/// The fingerprint of a change: the door and its exact arguments. A touch and a change id are tied to it.
pub fn args256(door: &str, args: &Value) -> String { sha256_hex(format!("{door}\n{args}").as_bytes()) }
pub fn build_request(s: &Signer, rid: &str, who: &str, ask: &Ask, now: i64) -> String {
    let mut b = json!({"aud": AUD_DECK, "method": ask.method(), "request_id": rid, "employee_id": who, "issued_at": now, "expires_at": now + EXPIRY, "path": CP_PATH, "door": ask.door()});
    if let Ask::Write { args, change, dry, .. } = ask { b["args"] = args.clone(); b["change"] = json!(change); b["dry"] = json!(dry); }
    let body = b.to_string();
    json!({"kid": s.kid(), "body": body, "sig": s.sign_raw(format!("{REQ_DOMAIN}\n{body}").as_bytes())}).to_string()
}
/// What the database may answer: this door, connected with its data or the plain name of what is missing; a change is ok or a refusal in plain words. A money key is refused even here.
pub fn body_ok(d: &Value, ask: &Ask) -> bool {
    if money(d) { return false; }
    match ask {
        Ask::Read { door } => d["door"] == *door && d["as_of"].is_string() && match d["connected"].as_bool() { Some(true) => d["data"].is_object(), Some(false) => d["missing"].as_str().is_some_and(|m| !m.is_empty()), None => false },
        Ask::Write { door, .. } => match d["ok"].as_bool() { Some(true) => d["door"] == *door, Some(false) => d["why"].as_str().is_some_and(|w| !w.is_empty() && w.len() <= 300), None => false },
    }
}
fn money(v: &Value) -> bool {
    match v {
        Value::Object(o) => o.iter().any(|(k, x)| { let k = k.to_ascii_lowercase(); ["amount", "price", "_gbp", "revenue", "invoice", "payment", "iban"].iter().any(|w| k.contains(w)) || k == "mrr" || k == "arr" || money(x) }),   // no-money-gate-ok: this line refuses the word
        Value::Array(a) => a.iter().any(money), _ => false,
    }
}
/// Verify the Control Plane answer; None = fail closed.
pub fn accept(env: &str, cp_hex: &str, rid: &str, ask: &Ask, issued: i64, now: i64) -> Option<Value> {
    use ed25519_dalek::{Signature, Verifier, VerifyingKey};
    let e: Value = serde_json::from_str(env).ok()?; let body = e["body"].as_str()?;
    let vk = VerifyingKey::from_bytes(&<[u8; 32]>::try_from(unhex(cp_hex)?).ok()?).ok()?;
    vk.verify(format!("{ANS_DOMAIN}\n{body}").as_bytes(), &Signature::from_slice(&unhex(e["sig"].as_str()?)?).ok()?).ok()?;
    let b: Value = serde_json::from_str(body).ok()?;
    if b["kind"] != "deck" || b["method"] != ask.method() || b["door"] != ask.door() || b["request_id"] != rid || b["refused"] != false { return None; }
    let at = b["answered_at"].as_i64()?;
    if at > now + 5 || now - at > FRESH || at < issued - 2 { return None; }
    let d = b["result"].clone();
    body_ok(&d, ask).then_some(d)
}
pub fn seal(s: &Signer, q: &crate::pq::PqSigner, ask: &Ask, d: &Value, now: i64) -> Option<Value> {
    let text = d.to_string();
    let doc = json!({"v": 1, "method": ask.method(), "door": ask.door(), "answered_at": now, "text": text, "sha256": sha256_hex(text.as_bytes())}).to_string();
    let msg = format!("{DOMAIN}\n{doc}").into_bytes(); let pq = q.sign_ctx(&msg, DOMAIN.as_bytes()).ok()?;
    if !crate::pq::verify_ctx(q.public_bytes(), &msg, &pq, DOMAIN.as_bytes()) { return None; }
    Some(json!({"doc": doc, "ed": s.sign_raw(&msg), "pq": hex(&pq)}))
}
/// The Hub's own record comes first: Ok(()) only when the database wrote (or already holds) the line of this change.
async fn begin(c: &tokio_postgres::Client, who: &str, door: &str, args: &Value, change: &str, touch: Option<i64>) -> Result<(), Response> {
    let t = touch.map(|t| t.to_string()).unwrap_or_else(|| "NULL".into());
    let q = format!("select desk.fadm_hub_change_begin('{who}'::uuid, {}, {}, '{change}'::uuid, {t})::text", lit(door), lit(&args256(door, args)));
    let v = match tokio::time::timeout(std::time::Duration::from_secs(DEADLINE_SECS), rows(c, &q)).await { Ok(Ok(v)) => v, _ => return Err(unavailable()) };
    let j: Value = v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str(t).ok()).unwrap_or_default();
    match j["why"].as_str().and_then(|w| BEGIN_WORDS.iter().find(|x| **x == w)) {
        Some(&"ok") => Ok(()), Some(w) => Err(out(StatusCode::CONFLICT, json!({"why": w}).to_string())), None => Err(unavailable()),
    }
}

static BREAKER: std::sync::OnceLock<Breaker> = std::sync::OnceLock::new();
/// POST /desk/v1/vault/deck
pub async fn door(h: HeaderMap, body: Bytes) -> Response {
    let (c, who) = match tokio::time::timeout(std::time::Duration::from_secs(DEADLINE_SECS), crate::vault_gate::require_open(&h)).await {
        Err(_) => { eprintln!("hub customer door: vault check timed out"); return unavailable() } Ok(Err(r)) => return r, Ok(Ok(x)) => x,
    };
    let Some(a) = ask_of(&body) else { return err(StatusCode::BAD_REQUEST, "bad_input") };
    let (Some(s), Some(q)) = (crate::signed::signer(), crate::pq::signer()) else { eprintln!("hub customer door: a signing key is missing"); return unavailable() };
    let brk = BREAKER.get_or_init(Breaker::default); let now = crate::signed::now_secs();
    if !brk.allow(now) { return unavailable(); }   // before the record and the touch: a touch is not spent while the Control Plane is known to be down
    if let Ask::Write { door, args, change, dry: false, touch } = &a { if let Err(r) = begin(&c, &who, door, args, change, *touch).await { return r; } }
    match ask(&plane(), &cp_pub(), s, &who, &a, now, brk).await.and_then(|d| seal(s, q, &a, &d, crate::signed::now_secs())) {
        Some(v) => out(StatusCode::OK, json!({"signed": v}).to_string()), None => unavailable(),
    }
}
pub(crate) async fn ask(p: &Plane, cp_hex: &str, s: &Signer, who: &str, a: &Ask, now: i64, brk: &Breaker) -> Option<Value> {
    let rid = uuid4(); let env = build_request(s, &rid, who, a, now); let t = std::time::Instant::now();
    let r = tokio::time::timeout(std::time::Duration::from_secs(DEADLINE_SECS), p.ask_path(CP_PATH, &env)).await.ok().flatten();
    let d = r.as_deref().and_then(|r| accept(r, cp_hex, &rid, a, now, now + t.elapsed().as_secs() as i64));
    if d.is_some() { brk.ok(); } else { eprintln!("hub customer door {}: no trusted answer from the Control Plane", a.door()); brk.fail(now); }
    d
}

#[cfg(test)]
mod tests {
    use super::*; use ed25519_dalek::{Signer as _, SigningKey};
    const RID: &str = "11111111-2222-4333-8444-555555555555"; const C: &str = "0b6c1c9e-1111-4222-8333-444455556666";
    fn w(door: &str, extra: &str) -> Vec<u8> { format!(r#"{{"door":"{door}","args":{{"a":1}},"change":"{C}"{extra}}}"#).into_bytes() }
    #[test] fn the_request_is_closed() {
        assert_eq!(ask_of(br#"{"door":"org/list"}"#), Some(Ask::Read { door: "org/list" }));
        assert!(matches!(ask_of(&w("movein/dns", "")), Some(Ask::Write { door: "movein/dns", dry: false, touch: None, .. })));
        assert!(ask_of(&w("crm/toggle", "")).is_none(), "a dangerous change without a touch"); assert!(ask_of(&w("crm/toggle", r#","touch":7"#)).is_some()); assert!(ask_of(&w("crm/toggle", r#","dry":true"#)).is_some());
        for b in [&b""[..], b"{}", b"[]", br#"{"door":"overview"}"#, br#"{"door":"revenue/overview"}"#, br#"{"door":"org/list","x":1}"#, br#"{"door":"movein/dns"}"#, br#"{"door":"movein/dns","args":[],"change":"0b6c1c9e-1111-4222-8333-444455556666"}"#] { assert!(ask_of(b).is_none(), "{}", String::from_utf8_lossy(b)); }
        for x in [r#","sql":1"#, r#","touch":0"#, r#","touch":"7""#, r#","dry":"yes""#] { assert!(ask_of(&w("movein/dns", x)).is_none(), "{x}"); }
        for d in ["movein/invoice", "ai-mail/approve", "MOVEIN/DNS", "movein/dns/"] { assert!(ask_of(&w(d, r#","touch":7"#)).is_none(), "{d}"); }   // no-money-gate-ok: this line refuses the word
        assert!(crate::http_sig::sha512_only("/desk/v1/vault/deck"), "the vault prefix demands HMAC-SHA-512");
    }
    #[test] fn the_lists_equal_the_two_databases() {
        let ad87 = include_str!("../../sql/AD87.sql"); let ad88 = include_str!("../../sql/AD88.sql");
        for r in READS { assert!(ad87.contains(&format!("('{r}','read')")), "{r}"); }
        for (d, t) in WRITES { assert!(ad87.contains(&format!("('{d}','write')")), "{d}"); assert!(ad88.contains(&format!("('{d}', {t})")), "{d}"); }
        assert_eq!(WRITES.iter().filter(|x| x.1).count(), 7);
    }
    #[test] fn a_fingerprint_belongs_to_one_door_and_one_change() {
        let a = args256("crm/toggle", &json!({"crm_writes_enabled": false})); assert_eq!(a.len(), 64);
        assert_ne!(a, args256("crm/toggle", &json!({"crm_writes_enabled": true}))); assert_ne!(a, args256("org/kill-switch", &json!({"crm_writes_enabled": false})));
    }
    fn ans(k: &SigningKey, kind: &str, method: &str, door: &str, at: i64, d: Value) -> String {
        let body = json!({"kind": kind, "method": method, "door": door, "request_id": RID, "answered_at": at, "result": d, "refused": false}).to_string();
        json!({"body": body, "sig": hex(&k.sign(format!("{ANS_DOMAIN}\n{body}").as_bytes()).to_bytes())}).to_string()
    }
    #[test] fn accept_only_this_answer() {
        let k = SigningKey::from_bytes(&[7u8; 32]); let p = hex(k.verifying_key().as_bytes()); let o = SigningKey::from_bytes(&[9u8; 32]); let a = Ask::Read { door: "org/list" };
        let good = json!({"door": "org/list", "connected": true, "as_of": "x", "data": {"organisations": []}});
        assert!(accept(&ans(&k, "deck", "read", "org/list", 1000, good.clone()), &p, RID, &a, 1000, 1003).is_some());
        for e in [ans(&o, "deck", "read", "org/list", 1000, good.clone()), ans(&k, "movein", "read", "org/list", 1000, good.clone()), ans(&k, "deck", "write", "org/list", 1000, good.clone()), ans(&k, "deck", "read", "org/state", 1000, good.clone()),
            ans(&k, "deck", "read", "org/list", 900, good.clone()), ans(&k, "deck", "read", "org/list", 1000, json!({"door": "org/list", "connected": true, "as_of": "x", "data": {"rows": [{"price_gbp": 5}]}})),
            ans(&k, "deck", "read", "org/list", 1000, json!({"door": "org/list", "connected": false, "as_of": "x"})), ans(&k, "deck", "read", "org/list", 1000, Value::Null), "x".into()] { assert!(accept(&e, &p, RID, &a, 1000, 1003).is_none(), "{e}"); }
        let t = Ask::Write { door: "movein/dns", args: json!({}), change: C.into(), dry: false, touch: None };
        assert!(body_ok(&json!({"ok": false, "why": "deal_id is required"}), &t) && body_ok(&json!({"ok": true, "door": "movein/dns", "result": {}}), &t) && !body_ok(&json!({"ok": true, "door": "crm/toggle"}), &t));
    }
    #[test] fn the_request_carries_the_change_and_never_the_touch() {
        let s = Signer::from_seed_hex(&"01".repeat(32)).unwrap(); let a = ask_of(&w("crm/toggle", r#","touch":7"#)).unwrap();
        let e: Value = serde_json::from_str(&build_request(&s, RID, "emp", &a, 1000)).unwrap(); let b: Value = serde_json::from_str(e["body"].as_str().unwrap()).unwrap();
        assert_eq!((b["door"].as_str(), b["change"].as_str(), b["dry"].as_bool()), (Some("crm/toggle"), Some(C), Some(false))); assert!(b.get("touch").is_none()); assert_eq!(b.as_object().unwrap().len(), 11);
    }
    #[test] fn the_seal_has_both_signatures() {
        let s = Signer::from_seed_hex(&"01".repeat(32)).unwrap(); let q = crate::pq::PqSigner::from_seed_hex(&"02".repeat(32)).unwrap(); let a = Ask::Read { door: "org/list" };
        let v = seal(&s, &q, &a, &json!({"door": "org/list"}), 1000).unwrap(); let m = format!("{DOMAIN}\n{}", v["doc"].as_str().unwrap()); let pq = unhex(v["pq"].as_str().unwrap()).unwrap();
        assert!(crate::pq::verify_ctx(q.public_bytes(), m.as_bytes(), &pq, DOMAIN.as_bytes())); assert!(!crate::pq::verify(q.public_bytes(), m.as_bytes(), &pq)); assert_eq!(v["ed"].as_str().unwrap().len(), 128);
    }
}
