// ============================================================================
// wimse2_glue.rs — K11.4 (his 28 Dec 2026 00:17 word): the awam engine's side of the WIMSE mesh (SQL E286).
//   * wimse.wit        a witness that signs the request with its REGISTERED cosign keys (E224) receives a Workload Identity Token bound to
//                      a NEW WIMSE key pair (Ed25519 AND ML-DSA-65); the token is stored only as SHA-256 AND SHA-512.
//   * middleware mw    every call of the six witness doors that carries a token is verified here (issuer signature, registry record, both
//                      request signatures, one-time nonce, Content-Digest), the proof is written as a chained line, and the answer is
//                      signed with both algorithms, bound to the request nonce. A proof that fails is NEVER rescued by the old token.
//   * proven_name      what orghead_glue::witness_login trusts: a header this process made with its own random secret; a header from the
//                      network can not be forged, with or without the middleware.
// Keys: the folder of the older WIMSE identity (/var/lib/anexomail/wimse, WIMSE_DIR): mesh-issuer/ and mesh-engine/ (ed.seed, pq.seed, mode 600).
// HONEST LIMIT: the issuer key sits in the same root-only folder as the engine's keys; a separate issuer program is later work.
// ============================================================================
use crate::orghead_sig as sg;
use crate::wimse2_core as w;
use crate::wimse2_http as h;
use axum::{
    body::Body,
    extract::Request,
    http::{HeaderMap, HeaderValue, StatusCode},
    middleware::Next,
    response::{IntoResponse, Response},
};
use hmac::{Hmac, Mac};
use serde_json::{json, Value};
use sha2::Sha256;
use std::sync::{Mutex, OnceLock};

const DOORS: [&str; 6] = ["org.witness.feed", "org.witness.cosign", "attvault.witness.feed", "attvault.witness.cosign", "wkd.witness.feed", "wkd.witness.cosign"];
const PROVEN: &str = "x-wimse-proven";
const MAX_REQUEST: usize = 128 * 1024;
const MAX_ANSWER: usize = 8 * 1024 * 1024;

fn now() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }

fn dir() -> std::path::PathBuf { std::env::var("WIMSE_DIR").unwrap_or_else(|_| "/var/lib/anexomail/wimse".into()).into() }

fn issuer() -> Option<&'static sg::Keys> {
    static K: OnceLock<Option<sg::Keys>> = OnceLock::new();
    K.get_or_init(|| sg::load_keys_from(&dir().join("mesh-issuer"))).as_ref()
}
fn engine() -> Option<&'static sg::Keys> {
    static K: OnceLock<Option<sg::Keys>> = OnceLock::new();
    K.get_or_init(|| sg::load_keys_from(&dir().join("mesh-engine"))).as_ref()
}

/// The engine's own token (renewed before it ends), for the signed answers.
fn engine_wit() -> Option<String> {
    static HELD: Mutex<Option<(String, i64)>> = Mutex::new(None);
    let t = now();
    let mut g = HELD.lock().unwrap_or_else(|e| e.into_inner());
    if g.as_ref().map(|(_, exp)| w::renew_due(*exp, t)).unwrap_or(true) {
        let e = engine()?;
        let wit = h::issue_wit(issuer()?, w::ENGINE, &e.ed_pub, &h::sha256_hex(&e.pq_pub), t, &h::nonce()?)?;
        *g = Some((wit, t + w::WIT_LIFE));
    }
    publish_mesh_pub();
    g.as_ref().map(|(wit, _)| wit.clone())
}

/// The PUBLIC values the checkout engine needs to check our calls (it runs as its own user and can read no seed): the issuer key and the
/// SHA-256 of the engine's ML-DSA-65 key, pinned there so a stolen issuer key alone can never pass. Written only when it changed.
fn publish_mesh_pub() {
    use std::os::unix::fs::PermissionsExt;
    let (Some(iss), Some(e)) = (issuer(), engine()) else { return };
    let want = json!({ "issuer_ed_pub": w::hex(&iss.ed_pub), "issuer_kid": iss.kid, "engine_pq_sha256": h::sha256_hex(&e.pq_pub) }).to_string();
    let path = dir().join("mesh.pub");
    if std::fs::read_to_string(&path).map(|t| t == want).unwrap_or(false) { return; }
    let tmp = dir().join("mesh.pub.tmp");
    let _ = std::fs::set_permissions(dir(), std::fs::Permissions::from_mode(0o755));   // the folder holds public files; every seed inside is 600 or in a 700 folder
    if std::fs::write(&tmp, &want).is_ok() && std::fs::set_permissions(&tmp, std::fs::Permissions::from_mode(0o644)).is_ok() { let _ = std::fs::rename(&tmp, &path); }
}

/// The mesh headers of one call from the awam engine to our checkout engine: identity token, Content-Digest and two signatures
/// (Ed25519 AND ML-DSA-65). None = a key or random source is not there (the caller then uses the older single-signature proof).
pub fn checkout_headers(path: &str, body: &[u8]) -> Option<Vec<(&'static str, String)>> {
    let (k, wit) = (engine()?, engine_wit()?);
    let s = h::sign_request(k, &wit, "POST", path, None, body, now(), w::POLAR, false)?;
    Some(vec![("workload-identity-token", wit), ("content-digest", s.digest), ("signature-input", s.input), ("signature", s.signature), ("x-wimse-pq-key", w::b64(&k.pq_pub)), (w::PROFILE_HEADER, w::PROFILE.to_string())])
}

/* ------------------------------------------------------------------ the proven mark (made and checked only in this process) */

fn secret() -> Option<&'static str> {
    static S: OnceLock<Option<String>> = OnceLock::new();
    S.get_or_init(h::nonce).as_deref()
}
fn mac(name: &str) -> Option<String> {
    let mut m = <Hmac<Sha256> as Mac>::new_from_slice(secret()?.as_bytes()).ok()?;
    m.update(name.as_bytes());
    Some(w::hex(&m.finalize().into_bytes()))
}
/// The witness name this process itself proved for this request, or None.
pub fn proven_name(headers: &HeaderMap) -> Option<String> {
    let (name, got) = headers.get(PROVEN)?.to_str().ok()?.split_once('|')?;
    if mac(name)? == got { Some(name.to_string()) } else { None }
}

/* ------------------------------------------------------------------ database doors (SQL E286) */

/// FINAL AUDIT 28 Dec (root): "the function is unknown" means "SQL E286 is not installed yet" ONLY until the first time the database
/// answered one of its doors. From that moment (remembered in a file, so a restart does not forget) the same answer is a fault and the
/// door stays CLOSED: a database hiccup can never bring the old token back.
fn seen_path() -> std::path::PathBuf { dir().join("mesh-seen") }
fn mesh_seen() -> bool {
    static SEEN: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);
    if SEEN.load(std::sync::atomic::Ordering::Relaxed) { return true; }
    let on_disk = seen_path().exists();
    if on_disk { SEEN.store(true, std::sync::atomic::Ordering::Relaxed); }
    on_disk
}
fn note_seen() {
    if mesh_seen() { return; }
    let _ = std::fs::create_dir_all(dir());
    let _ = std::fs::write(seen_path(), b"1\n");
}
/// True when SQL E286 is not installed yet. Any other fault, and this one after the mesh was ever seen, closes the door.
fn not_installed(e: &str) -> bool { e.contains("PGRST202") && !mesh_seen() }

/// Must this witness use WIMSE at this door now? Err = the check could not run (refuse).
pub async fn required(witness: &str, door: &str) -> Result<bool, ()> {
    let Some(wl) = w::witness_workload(witness) else { return Err(()) };
    match crate::sb_rpc("wimse_required286", json!({ "p_workload": wl, "p_door": door })).await {
        Ok(v) => { note_seen(); v.as_bool().ok_or(()) }
        Err(e) if not_installed(&e) => Ok(false),
        Err(_) => Err(()),
    }
}

/// One chained proof line. Err = the line was not written (the caller refuses); a missing E286 is not an error.
pub async fn prove(workload: &str, door: &str, outcome: &str, by: &str, ms: u128) -> Result<(), ()> {
    match crate::sb_rpc("wimse_prove286", json!({ "p_workload": workload, "p_door": door, "p_outcome": outcome, "p_by": by, "p_ms": ms.min(600_000) as i64 })).await {
        Ok(v) if v.get("ok").and_then(Value::as_bool) == Some(true) => { note_seen(); Ok(()) }
        Err(e) if not_installed(&e) => Ok(()),
        _ => Err(()),
    }
}

fn refuse(f: w::Fail) -> Response {
    let status = if f == w::Fail::Unavailable { StatusCode::SERVICE_UNAVAILABLE } else { StatusCode::UNAUTHORIZED };
    (status, axum::Json(json!({ "error": { "code": f.code(), "message": w::plain(f.code()) } }))).into_response()
}

/* ------------------------------------------------------------------ one proven call */

struct Proven { witness: String, workload: String, req_nonce: String }

/// The full check of a call that carries a token. The Err carries the workload only when the token itself was genuine (so strangers can
/// never write lines under one of our names).
async fn check(method: &str, path: &str, query: Option<&str>, headers: &HeaderMap, body: &[u8]) -> Result<Proven, (w::Fail, Option<String>)> {
    use w::Fail as F;
    let hv = |n: &str| headers.get(n).and_then(|v| v.to_str().ok());
    if !w::profile_ok(hv(w::PROFILE_HEADER)) { return Err((F::InputShape, None)); }
    let wit = hv("workload-identity-token").ok_or((F::NoToken, None))?;
    let iss = issuer().ok_or((F::Unavailable, None))?;
    let t = now();
    let c = h::read_wit(wit, &iss.ed_pub, &iss.kid, t).map_err(|f| (f, None))?;
    let who = Some(c.sub.clone());
    let reg = match crate::sb_rpc("wimse_wit_lookup286", json!({ "p_jti": c.jti })).await { Ok(v) => v, Err(_) => return Err((F::Unavailable, who)) };
    let rs = |k: &str| reg.get(k).and_then(Value::as_str).unwrap_or("").to_string();
    let flag = |k: &str| reg.get(k).and_then(Value::as_bool).unwrap_or(true);
    if reg.get("ok").and_then(Value::as_bool) != Some(true) || rs("wit_sha256") != h::sha256_hex(wit.as_bytes()) || rs("workload") != c.sub
        || flag("revoked") || flag("retired") || flag("key_superseded") {
        return Err((F::Revoked, who));
    }
    let (Some(ed_pub), Some(pq_pub)) = (w::hex_dec(&rs("ed_pub")), w::hex_dec(&rs("pq_pub"))) else { return Err((F::Cnf, who)) };
    if ed_pub != c.ed_pub || h::sha256_hex(&pq_pub) != c.pq_sha256 { return Err((F::Cnf, who)); }
    let witness = rs("witness");
    if hv("x-witness").map(|x| x.trim().to_ascii_lowercase()) != Some(witness.clone()) || w::witness_workload(&witness).as_deref() != Some(c.sub.as_str()) {
        return Err((F::Workload, who));
    }
    let parts = h::Parts { method, path, query, ctype: hv("content-type").unwrap_or(""), body, wit,
        digest: hv("content-digest"), input: hv("signature-input"), signature: hv("signature") };
    let (nonce, expires) = h::verify_request(&parts, &ed_pub, &pq_pub, t, w::ENGINE).map_err(|f| (f, who.clone()))?;
    let until = utc(expires + w::CLOCK_SKEW);
    match crate::sb_rpc("wimse_nonce_claim286", json!({ "p_workload": c.sub, "p_nonce_hash": h::sha256_hex(nonce.as_bytes()), "p_use": "request", "p_expires_at": until })).await {
        Ok(v) if v.as_bool() == Some(true) => Ok(Proven { witness, workload: c.sub, req_nonce: nonce }),
        Ok(_) => Err((F::Replay, who)),
        Err(_) => Err((F::Unavailable, who)),
    }
}

/// Seconds since 1970 as "YYYY-MM-DDTHH:MM:SSZ" (civil-from-days, no date crate).
pub fn utc(t: i64) -> String {
    let (days, secs) = (t.div_euclid(86_400), t.rem_euclid(86_400));
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + i64::from(m <= 2);
    format!("{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z", secs / 3600, secs / 60 % 60, secs % 60)
}

/// The middleware over the six witness doors. Every other path passes untouched except that a proven mark from the network is removed.
pub async fn mw(req: Request, next: Next) -> Response {
    let (mut parts, body) = req.into_parts();
    parts.headers.remove(PROVEN);
    let path = parts.uri.path().to_string();
    let door = path.strip_prefix("/rpc/").and_then(|p| DOORS.iter().find(|d| **d == p));
    parts.headers.remove(crate::wimse2_core::WITNESS_DOOR);
    if let Some(d) = door { parts.headers.insert(crate::wimse2_core::WITNESS_DOOR, HeaderValue::from_static(d)); }
    let (Some(door), true) = (door, parts.headers.contains_key("workload-identity-token")) else {
        return next.run(Request::from_parts(parts, body)).await;
    };
    let bytes = match axum::body::to_bytes(body, MAX_REQUEST).await { Ok(b) => b, Err(_) => return refuse(w::Fail::DigestWrong) };
    let (method, query, started) = (parts.method.as_str().to_string(), parts.uri.query().map(str::to_string), std::time::Instant::now());
    let p = match check(&method, &path, query.as_deref(), &parts.headers, &bytes).await {
        Ok(p) => p,
        Err((f, workload)) => {
            eprintln!("wimse: {door}: {}", f.code());
            if let Some(wl) = workload { let _ = prove(&wl, door, f.code(), "none", started.elapsed().as_millis()).await; }
            return refuse(f);
        }
    };
    if prove(&p.workload, door, "ok", "wimse", started.elapsed().as_millis()).await.is_err() { return refuse(w::Fail::Unavailable); }
    let Some(mark) = mac(&p.witness).and_then(|m| HeaderValue::from_str(&format!("{}|{m}", p.witness)).ok()) else { return refuse(w::Fail::Unavailable) };
    parts.headers.insert(PROVEN, mark);
    let answer = next.run(Request::from_parts(parts, Body::from(bytes))).await;
    sign_answer(answer, &method, &path, query.as_deref(), &p.req_nonce).await
}

async fn sign_answer(answer: Response, method: &str, path: &str, query: Option<&str>, req_nonce: &str) -> Response {
    let (mut head, body) = answer.into_parts();
    let Ok(bytes) = axum::body::to_bytes(body, MAX_ANSWER).await else { return refuse(w::Fail::Unavailable) };
    let (Some(k), Some(wit)) = (engine(), engine_wit()) else { return refuse(w::Fail::Unavailable) };
    let Some(s) = h::sign_response(k, &wit, head.status.as_u16(), method, path, query, &bytes, now(), req_nonce) else { return refuse(w::Fail::Unavailable) };
    let pq = w::b64(&k.pq_pub);
    for (name, value) in [("content-type", h::CTYPE), ("content-digest", s.digest.as_str()), ("signature-input", s.input.as_str()), ("signature", s.signature.as_str()),
                          ("workload-identity-token", wit.as_str()), ("x-wimse-pq-key", pq.as_str()), (w::PROFILE_HEADER, w::PROFILE)] {
        match HeaderValue::from_str(value) { Ok(v) => { head.headers.insert(axum::http::HeaderName::from_static(name), v); } Err(_) => return refuse(w::Fail::Unavailable) }
    }
    head.headers.remove(axum::http::header::CONTENT_LENGTH);
    Response::from_parts(head, Body::from(bytes))
}

/* ------------------------------------------------------------------ AUTO AUDIT (his 28 Dec 2026 00:31 word) */

/// Every 10 minutes the engine asks the database's own audit (SQL E286 wimse_health286: a silent program, an identity that was not
/// renewed, a burst of refusals, a replay, the old way after the move, an open wall) and writes every finding to its log, so a quiet
/// failure is never quiet. WIMSE_AUDIT=off stops it. It changes nothing.
pub async fn audit_loop() {
    publish_mesh_pub();
    tokio::spawn(checkout_watch());
    if std::env::var("WIMSE_AUDIT").map(|v| v == "off").unwrap_or(false) { return; }
    tokio::time::sleep(std::time::Duration::from_secs(90)).await;
    let mut last = String::new();
    loop {
        match crate::sb_rpc("wimse_health286", json!({})).await {
            Ok(Value::Array(rows)) => {
                note_seen();
                let text: Vec<String> = rows.iter().map(|r| {
                    let g = |k: &str| r.get(k).and_then(Value::as_str).unwrap_or("").to_string();
                    format!("{}: {} {} ({})", g("level"), g("finding"), g("workload"), g("detail"))
                }).collect();
                let now_text = text.join(" | ");
                if now_text != last {
                    if text.is_empty() { println!("[wimse] audit: quiet"); } else { for t in &text { eprintln!("[wimse] AUDIT {t}"); } }
                    last = now_text;
                }
            }
            Ok(_) => {}
            Err(e) if not_installed(&e) => {}
            Err(_) => eprintln!("[wimse] AUDIT the audit could not run"),
        }
        tokio::time::sleep(std::time::Duration::from_secs(600)).await;
    }
}

/// The checkout road is proven every minute with a real signed call that asks nothing of the payment company (the checkout engine answers
/// a probe before it reads any order). A refusal is in the log within a minute, not at a customer's click; the proof record gets one line
/// when the outcome changes and at most one every ten minutes after that.
async fn checkout_watch() {
    let (mut last, mut written) = (String::new(), 0i64);
    tokio::time::sleep(std::time::Duration::from_secs(10)).await;
    loop {
        let outcome = crate::billx_glue::checkout_probe().await;
        if let Some(o) = outcome {
            if o != last { if o == "ok" { println!("[wimse] checkout road proven (two signatures)"); } else { eprintln!("[wimse] AUDIT checkout road: {o}"); } }
            if o != last || now() - written >= 600 {
                let _ = prove(w::ENGINE, "checkout.intent", &o, "wimse", 0).await;
                (last, written) = (o, now());
            }
        }
        tokio::time::sleep(std::time::Duration::from_secs(60)).await;
    }
}

/* ------------------------------------------------------------------ issuing an identity */

/// True when the call came through a proxy (Caddy always adds these; a client cannot remove them).
fn from_outside(headers: &HeaderMap) -> bool { ["x-forwarded-for", "x-real-ip", "forwarded", "x-forwarded-host"].iter().any(|h| headers.contains_key(*h)) }

/// The brake of the identity door: at most 30 asks in one minute (window start, count).
fn wit_door_allows(t: i64) -> bool {
    static W: Mutex<(i64, u32)> = Mutex::new((0, 0));
    let mut g = W.lock().unwrap_or_else(|e| e.into_inner());
    if t - g.0 >= 60 { *g = (t, 0); }
    g.1 = g.1.saturating_add(1);
    g.1 <= 30
}

pub fn public_owns(proc: &str) -> bool { proc == "wimse.wit" }
/// No signed-in door lives here (the installer asks every module).
pub fn owns(_proc: &str) -> bool { false }
pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Response {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

fn fail(status: StatusCode, code: &str, msg: &str) -> Response { (status, axum::Json(json!({ "error": { "code": code, "message": msg } }))).into_response() }

/// wimse.wit: header x-witness; input { ed_pub, pq_pub, created, nonce, ed_sig, pq_sig } where the two signatures are by the witness's
/// REGISTERED cosign keys over wimse2_core::wit_request_text. Every failure answers the same "denied".
pub async fn public(_proc: &str, input: &Value, headers: &HeaderMap) -> Response {
    let denied = || fail(StatusCode::UNAUTHORIZED, "denied", "denied");
    // LIVE AUDIT 28 Dec 2026 (found in his own browser): /rpc/wimse.wit answers from the internet through Caddy, so a stranger could use up
    // the brake below and starve the real witnesses. Both witnesses run on THIS machine and call 127.0.0.1 directly (port 3200 is closed from
    // outside), so a call that came through a proxy is refused here, before the brake and before any work.
    if from_outside(headers) { return denied(); }
    // AUDIT 28 Dec: this door costs a database read and a post-quantum check, so it has its own brake: 30 asks a minute for the whole
    // engine (a real witness asks about once in 50 minutes). Past it the door answers "slow down" before any work is done.
    if !wit_door_allows(now()) { return fail(StatusCode::TOO_MANY_REQUESTS, "slow_down", "too many requests, wait a minute"); }
    let name = headers.get("x-witness").and_then(|v| v.to_str().ok()).unwrap_or("").trim().to_ascii_lowercase();
    let st = |k: &str| input.get(k).and_then(Value::as_str).unwrap_or("").to_string();
    let (ed_hex, pq_hex, nonce, ed_sig, pq_sig) = (st("ed_pub"), st("pq_pub"), st("nonce"), st("ed_sig"), st("pq_sig"));
    let created = input.get("created").and_then(Value::as_i64).unwrap_or(0);
    let t = now();
    let Some(wl) = w::witness_workload(&name) else { return denied() };
    let (Some(ed), Some(pq)) = (w::hex_dec(&ed_hex), w::hex_dec(&pq_hex)) else { return denied() };
    if ed.len() != 32 || pq_hex.len() != 3904 || !w::nonce_ok(&nonce) || (t - created).abs() > w::CLOCK_SKEW { return denied(); }
    let keys = match crate::sb_rpc("org_witness_keys225", json!({ "p_witness": name })).await {
        Ok(k) if k.is_object() && k.get("retired").and_then(Value::as_bool) == Some(false) => k,
        Ok(_) => { tokio::time::sleep(std::time::Duration::from_millis(250)).await; return denied() }
        Err(_) => return fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again"),
    };
    let ks = |k: &str| keys.get(k).and_then(Value::as_str).unwrap_or("").to_string();
    let text = w::wit_request_text(&name, &wl, &ed_hex, &h::sha256_hex(&pq), created, &nonce);
    if !sg::verify_pair(&ks("ed_pub"), &ks("pq_pub"), &text, &ed_sig, &pq_sig, w::WIT_REQ_CTX) {
        tokio::time::sleep(std::time::Duration::from_millis(250)).await;
        return denied();
    }
    let (Some(iss), Some(eng), Some(jti)) = (issuer(), engine(), h::nonce()) else { return fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again") };
    let pq_sha = h::sha256_hex(&pq);
    let Some(wit) = h::issue_wit(iss, &wl, &ed, &pq_sha, t, &jti) else { return denied() };
    let args = json!({ "p_witness": name, "p_ed_pub": ed_hex, "p_pq_pub": pq_hex, "p_jti": jti, "p_iat": t, "p_exp": t + w::WIT_LIFE,
        "p_wit_sha256": h::sha256_hex(wit.as_bytes()), "p_wit_sha512": h::sha512_hex(wit.as_bytes()), "p_nonce_hash": h::sha256_hex(nonce.as_bytes()) });
    match crate::sb_rpc("wimse_wit_issue286", args).await {
        Ok(v) if v.get("ok").and_then(Value::as_bool) == Some(true) => { note_seen(); crate::ok(json!({
            "wit": wit, "workload": wl, "exp": t + w::WIT_LIFE, "audience": w::ENGINE,
            "issuer_ed_pub": w::hex(&iss.ed_pub), "issuer_kid": iss.kid, "engine_ed_pub": w::hex(&eng.ed_pub), "engine_pq_sha256": h::sha256_hex(&eng.pq_pub),
        })).into_response() }
        Ok(v) => { eprintln!("wimse: identity refused for {name}: {}", v.get("error").and_then(Value::as_str).unwrap_or("?")); denied() }
        Err(e) if not_installed(&e) => fail(StatusCode::NOT_FOUND, "not_installed", "not installed yet"),
        Err(_) => fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again"),
    }
}

#[cfg(test)]
mod wimse2_glue_tests {
    use super::*;
    #[test]
    fn the_time_text_is_right() {
        assert_eq!(utc(0), "1970-01-01T00:00:00Z");
        assert_eq!(utc(1_800_000_000), "2027-01-15T08:00:00Z");
        assert_eq!(utc(951_827_696), "2000-02-29T12:34:56Z");
    }
    #[test]
    fn a_call_through_a_proxy_is_from_outside() {
        let mut h = HeaderMap::new();
        assert!(!from_outside(&h));
        h.insert("x-forwarded-for", HeaderValue::from_static("203.0.113.9"));
        assert!(from_outside(&h));
    }
    #[test]
    fn the_identity_door_has_a_brake() {
        let t = 2_000_000_000;
        assert!((0..30).all(|_| wit_door_allows(t)));
        assert!(!wit_door_allows(t + 5));
        assert!(wit_door_allows(t + 61));
    }
    #[test]
    fn only_this_process_can_mark_a_call_proven() {
        let mut h = HeaderMap::new();
        h.insert(PROVEN, HeaderValue::from_static("w-a.anexomail.com|00"));
        assert_eq!(proven_name(&h), None);
        let good = format!("w-a.anexomail.com|{}", mac("w-a.anexomail.com").unwrap());
        h.insert(PROVEN, HeaderValue::from_str(&good).unwrap());
        assert_eq!(proven_name(&h).as_deref(), Some("w-a.anexomail.com"));
        h.insert(PROVEN, HeaderValue::from_str(&good.replace("w-a", "w-b")).unwrap());
        assert_eq!(proven_name(&h), None);
    }
}
