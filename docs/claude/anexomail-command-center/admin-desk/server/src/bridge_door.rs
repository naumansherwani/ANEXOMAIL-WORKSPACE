// ANEXOMAIL ADMIN DESK bridge_door.rs (BL-29CC1-D2, 1 Dec 2026): the Rust door of the Founder-to-Desk bridge. Rust + Axum + Tokio, HTTP/3 only, Desk code only (Desk Isolation law: no founder code, key or table is touched here).
// RULE 52 HYBRID: the request is signed with TWO RFC 9421 signatures over the SAME covered components (label bed = Ed25519, label bpq = ML-DSA-65, FIPS 204 context anexo-bridge-req-v1); it counts only when BOTH verify
// (IETF LAMPS composite rule, logical AND, both are always evaluated so no timing oracle tells which one failed). The answer is signed by the DESK with its OWN two keys (Ed25519 + ML-DSA-65, context anexo-bridge-resp-v1)
// and echoes the request nonce in wimse-req-nonce, which the signature covers (IETF WIMSE HTTP-signature draft), so an answer belongs to exactly one request.
// Standards read before this code: docs/claude/anexomail-command-center/admin-desk/D2-BL-29CC1-FEATURE-CHECKLIST-01DEC.md (RFC 9421, RFC 9530, composite ML-DSA, FIPS 204, WIMSE, OWASP API4).
// Order of the door (checklist D2-1..D2-12): HTTP/3 only -> body cap 8 KiB -> strict parse -> Content-Digest -> window (created at most 60 s old, at most 5 s ahead) -> Rust pre-limit 120 a minute BEFORE the expensive check
// -> registered fingerprint from SQL (AD54) -> key binding -> hybrid verify -> the Desk can sign (else refuse BEFORE a crossing is written) -> SQL crossing + counts (AD53, crossing written first) -> sign the answer
// -> record the reply digests (AD54, else the counts are NOT released) -> answer. Every refusal is a CLOSED WORD; no key, signature, nonce or count text is ever logged or echoed in an error.
use crate::door::{connect, lit, rows};
use crate::{pq, sign};
use axum::{body::Body, extract::Request, http::{header, HeaderName, HeaderValue, StatusCode, Version}, response::{IntoResponse, Response}};
use base64::{engine::general_purpose::STANDARD as B64, Engine};
use ed25519_dalek::{Signature, VerifyingKey};
use sha2::{Digest, Sha256};
use std::sync::Mutex;
use subtle::ConstantTimeEq;

pub const PATH: &str = "/desk/v1/bridge/glance";
pub const TAG: &str = "anexo-founder-bridge";
pub const RTAG: &str = "anexo-desk-bridge";
/// FIPS 204 contexts: a signature made for another purpose never verifies here.
pub const CTX_REQ: &[u8] = b"anexo-bridge-req-v1";
pub const CTX_RESP: &[u8] = b"anexo-bridge-resp-v1";
/// Domain of the registered fingerprint: SHA-256(FP_DOMAIN || Ed25519 public key || ML-DSA-65 public key).
pub const FP_DOMAIN: &[u8] = b"anexo-bridge-hybrid-v1";
const COV: &str = "(\"@method\" \"@path\" \"content-type\" \"content-digest\")";
const RCOV: &str = "(\"@status\" \"content-type\" \"content-digest\" \"wimse-req-nonce\")";
const MAX_BODY: usize = 8192;
const MAX_LIFE: i64 = 60;
const FUTURE: i64 = 5;
const PRELIMIT: u32 = 120;

pub struct Parsed { pub created: i64, pub nonce: String, pub keyid: String, pub pk_ed: [u8; 32], pub pk_pq: Vec<u8>, pub base_ed: String, pub base_pq: String, pub sig_ed: Vec<u8>, pub sig_pq: Vec<u8> }

fn key_ok(s: &str) -> bool { (3..=64).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b"_.:-".contains(&b)) }
fn int(s: &str) -> Option<i64> { if s.is_empty() || s.len() > 12 || !s.bytes().all(|b| b.is_ascii_digit()) { None } else { s.parse().ok() } }
fn quoted<'a>(s: &'a str, name: &str) -> Option<&'a str> { s.strip_prefix(name)?.strip_prefix("=\"")?.strip_suffix('"') }

struct Member { created: i64, expires: i64, nonce: String, keyid: String, params: String }
/// One Signature-Input member in the exact shape the Founder reader builds; anything else (extra, duplicate, reordered, wrong tag, wrong alg) is refused.
fn member(h: &str, label: &str, alg: &str) -> Result<Member, &'static str> {
    if !h.is_ascii() { return Err("bad_input"); }
    let p = h.strip_prefix(label).and_then(|r| r.strip_prefix('=')).ok_or("bad_input")?;
    let rest = p.strip_prefix(COV).and_then(|r| r.strip_prefix(';')).ok_or("bad_input")?;
    let parts: Vec<&str> = rest.split(';').collect();
    if parts.len() != 6 { return Err("bad_input"); }
    let created = parts[0].strip_prefix("created=").and_then(int).ok_or("bad_input")?;
    let expires = parts[1].strip_prefix("expires=").and_then(int).ok_or("bad_input")?;
    let nonce = quoted(parts[2], "nonce").filter(|n| sign::nonce_ok(n)).ok_or("bad_input")?.to_string();
    if quoted(parts[3], "tag") != Some(TAG) || quoted(parts[4], "alg") != Some(alg) { return Err("bad_input"); }
    let keyid = quoted(parts[5], "keyid").filter(|k| key_ok(k)).ok_or("bad_input")?.to_string();
    Ok(Member { created, expires, nonce, keyid, params: p.to_string() })
}
fn sig_member(h: &str, label: &str, len: usize) -> Result<Vec<u8>, &'static str> {
    let v = h.strip_prefix(label).and_then(|r| r.strip_prefix("=:")).and_then(|r| r.strip_suffix(':')).ok_or("bad_input")?;
    let b = B64.decode(v).map_err(|_| "bad_input")?;
    if b.len() == len { Ok(b) } else { Err("bad_input") }
}
fn req_base(content_digest: &str, params: &str) -> String {
    format!("\"@method\": POST\n\"@path\": {PATH}\n\"content-type\": application/json\n\"content-digest\": {content_digest}\n\"@signature-params\": {params}")
}
/// The registered fingerprint of a hybrid key.
pub fn fingerprint(pk_ed: &[u8], pk_pq: &[u8]) -> [u8; 32] { let mut h = Sha256::new(); h.update(FP_DOMAIN); h.update(pk_ed); h.update(pk_pq); h.finalize().into() }

/// Everything that needs no database: shape, Content-Digest, window, body keys. `now` is unix seconds.
pub fn parse(now: i64, ct: &str, digest: &str, siginput: &str, signature: &str, body: &[u8]) -> Result<Parsed, &'static str> {
    if body.len() > MAX_BODY || body.is_empty() || ct != "application/json" { return Err("bad_input"); }
    let want = crate::http_sig::content_digest(body);
    if digest.len() != want.len() || !bool::from(want.as_bytes().ct_eq(digest.as_bytes())) { return Err("digest"); }
    let (si, sg): (Vec<&str>, Vec<&str>) = (siginput.split(", ").collect(), signature.split(", ").collect());
    if si.len() != 2 || sg.len() != 2 { return Err("bad_input"); }
    let (me, mp) = (member(si[0], "bed", "ed25519")?, member(si[1], "bpq", "ml-dsa-65")?);
    if me.created != mp.created || me.expires != mp.expires || me.nonce != mp.nonce || me.keyid != mp.keyid { return Err("bad_input"); }
    let (sig_ed, sig_pq) = (sig_member(sg[0], "bed", 64)?, sig_member(sg[1], "bpq", pq::SIG_LEN)?);
    if me.expires - me.created < 1 || me.expires - me.created > MAX_LIFE || now - me.created > MAX_LIFE || me.created - now > FUTURE || now > me.expires { return Err("stale"); }
    let v: serde_json::Value = serde_json::from_slice(body).map_err(|_| "bad_input")?;
    let o = v.as_object().ok_or("bad_input")?;
    if o.len() != 3 || o.get("purpose").and_then(|x| x.as_str()) != Some("glance") { return Err("bad_input"); }
    let pk_ed: [u8; 32] = o.get("pk_ed").and_then(|x| x.as_str()).and_then(|s| B64.decode(s).ok()).and_then(|b| b.try_into().ok()).ok_or("bad_input")?;
    let pk_pq = o.get("pk_pq").and_then(|x| x.as_str()).and_then(|s| B64.decode(s).ok()).filter(|b| b.len() == pq::PK_LEN).ok_or("bad_input")?;
    Ok(Parsed { created: me.created, nonce: me.nonce, keyid: me.keyid, pk_ed, pk_pq, base_ed: req_base(digest, &me.params), base_pq: req_base(digest, &mp.params), sig_ed, sig_pq })
}
/// Key binding + HYBRID AND. Both signatures are always evaluated; one closed word for every failure.
pub fn verify(p: &Parsed, registered_fp: &[u8]) -> Result<(), &'static str> {
    let fp = fingerprint(&p.pk_ed, &p.pk_pq);
    if registered_fp.len() != 32 || !bool::from(fp.as_slice().ct_eq(registered_fp)) { return Err("key"); }
    let ed_ok = VerifyingKey::from_bytes(&p.pk_ed).ok().zip(Signature::from_slice(&p.sig_ed).ok()).is_some_and(|(k, s)| k.verify_strict(p.base_ed.as_bytes(), &s).is_ok());
    let pq_ok = pq::verify_ctx(&p.pk_pq, p.base_pq.as_bytes(), &p.sig_pq, CTX_REQ);
    if ed_ok & pq_ok { Ok(()) } else { Err("sig") }
}

// ---- the signed answer (Desk keys, WIMSE nonce echo) ----
pub fn resp_base(status: u16, content_digest: &str, req_nonce: &str, params: &str) -> String {
    format!("\"@status\": {status}\n\"content-type\": application/json\n\"content-digest\": {content_digest}\n\"wimse-req-nonce\": {req_nonce}\n\"@signature-params\": {params}")
}
pub struct Answer { pub digest: String, pub siginput: String, pub signature: String, pub resp_digest: [u8; 32], pub ed_sig_digest: [u8; 32], pub pq_sig_digest: [u8; 32] }
pub fn sign_answer(ed: &sign::Signer, pqs: &pq::PqSigner, created: i64, body: &[u8], req_nonce: &str) -> Result<Answer, &'static str> {
    let digest = crate::http_sig::content_digest(body);
    let pe = format!("{RCOV};created={created};expires={};tag=\"{RTAG}\";alg=\"ed25519\";keyid=\"{}\"", created + MAX_LIFE, ed.kid());
    let pp = format!("{RCOV};created={created};expires={};tag=\"{RTAG}\";alg=\"ml-dsa-65\";keyid=\"{}\"", created + MAX_LIFE, pqs.kid());
    let se = sign::unhex(&ed.sign_raw(resp_base(200, &digest, req_nonce, &pe).as_bytes())).ok_or("sign")?;
    let sp = pqs.sign_ctx(resp_base(200, &digest, req_nonce, &pp).as_bytes(), CTX_RESP).map_err(|_| "sign")?;
    Ok(Answer { siginput: format!("rbed={pe}, rbpq={pp}"), signature: format!("rbed=:{}:, rbpq=:{}:", B64.encode(&se), B64.encode(&sp)), resp_digest: Sha256::digest(body).into(), ed_sig_digest: Sha256::digest(&se).into(), pq_sig_digest: Sha256::digest(&sp).into(), digest })
}

// ---- the Rust pre-limit: a fixed one-minute window, counted BEFORE the expensive ML-DSA check (D2-9) ----
static WINDOW: Mutex<(i64, u32)> = Mutex::new((0, 0));
fn prelimit_ok(now: i64) -> bool {
    let mut g = WINDOW.lock().unwrap();
    if now - g.0 >= 60 { *g = (now, 0); }
    if g.1 >= PRELIMIT { return false; }
    g.1 += 1; true
}

fn word(status: StatusCode, w: &str) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], serde_json::json!({"why": w}).to_string()).into_response() }
fn status_of(w: &str) -> StatusCode {
    match w { "off" => StatusCode::SERVICE_UNAVAILABLE, "key" | "sig" => StatusCode::FORBIDDEN, "stale" => StatusCode::REQUEST_TIMEOUT, "replay" => StatusCode::CONFLICT, "rate" => StatusCode::TOO_MANY_REQUESTS, "purpose" | "bad_input" | "digest" => StatusCode::BAD_REQUEST, _ => StatusCode::BAD_GATEWAY }
}
fn hv(req: &Request, n: &'static str) -> String { req.headers().get_all(n).iter().filter_map(|v| v.to_str().ok()).collect::<Vec<_>>().join(", ") }
fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }

/// POST /desk/v1/bridge/glance
pub async fn glance(req: Request) -> Response {
    if req.version() != Version::HTTP_3 { return word(StatusCode::UPGRADE_REQUIRED, "h3_only"); }   // D2-1: HTTP/3 ONLY
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let (ct, digest, si, sg) = (req.headers().get(header::CONTENT_TYPE).and_then(|v| v.to_str().ok()).unwrap_or("").to_string(), hv(&req, "content-digest"), hv(&req, "signature-input"), hv(&req, "signature"));
    let (parts, body) = req.into_parts();
    if parts.method != axum::http::Method::POST || parts.uri.path() != PATH { return word(StatusCode::BAD_REQUEST, "bad_input"); }
    let Ok(body) = axum::body::to_bytes(body, MAX_BODY).await else { return word(StatusCode::PAYLOAD_TOO_LARGE, "bad_input") };
    let p = match parse(now, &ct, &digest, &si, &sg, &body) { Ok(p) => p, Err(w) => return word(status_of(w), w) };
    if !prelimit_ok(now) { return word(StatusCode::TOO_MANY_REQUESTS, "rate"); }
    let Ok(c) = connect().await else { return word(StatusCode::SERVICE_UNAVAILABLE, "db_unavailable") };
    // registered fingerprint (AD54); NULL = off, unknown or retired key
    let fp = match rows(&c, &format!("select encode(desk.fadm_bridge_key_fp({}), 'hex')", lit(&p.keyid))).await {
        Ok(v) => v.first().and_then(|r| r.get(0)).and_then(sign::unhex),
        Err(_) => return word(StatusCode::SERVICE_UNAVAILABLE, "db_unavailable"),
    };
    let Some(fp) = fp else { return word(StatusCode::FORBIDDEN, "key") };
    if let Err(w) = verify(&p, &fp) { return word(status_of(w), w); }
    // the Desk must be able to sign BEFORE a crossing is written (no crossing without an answer)
    let (Some(ed), Some(pqs)) = (crate::signed::signer(), pq::signer()) else { return word(StatusCode::SERVICE_UNAVAILABLE, "no_signer") };
    let nh = Sha256::digest(p.nonce.as_bytes());
    let q = format!("select desk.fadm_bridge_counts('glance', '\\x{}'::bytea, {}, to_timestamp({}))::text", hex(&nh), lit(&p.keyid), p.created);
    let counts = match rows(&c, &q).await {
        Ok(v) => v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()),
        Err(_) => return word(StatusCode::SERVICE_UNAVAILABLE, "db_unavailable"),
    };
    let Some(mut j) = counts else { return word(StatusCode::BAD_GATEWAY, "refused") };
    let why = j.get("why").and_then(|w| w.as_str()).unwrap_or("refused").to_string();
    if why != "ok" { return word(status_of(&why), &why); }
    j["nonce_echo"] = serde_json::Value::String(p.nonce.clone());   // counts + the echo, nothing else (D2-12)
    let body_out = j.to_string().into_bytes();
    let Ok(a) = sign_answer(ed, pqs, now, &body_out, &p.nonce) else { return word(StatusCode::SERVICE_UNAVAILABLE, "no_signer") };
    let sbh = Sha256::digest(p.base_ed.as_bytes());
    let (red, rpq) = (Sha256::digest(&p.sig_ed), Sha256::digest(&p.sig_pq));   // D2-15: both REQUEST signature digests go into the reply row; the door only gets here after Ed25519 AND ML-DSA-65 verified and the echo is set
    let note = format!("select desk.fadm_bridge_reply_note('\\x{}'::bytea, {}, '\\x{}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea, '\\x{}'::bytea, true, true, true)::text", hex(&nh), lit(&p.keyid), hex(&a.resp_digest), hex(&sbh), hex(&red), hex(&rpq), hex(&a.ed_sig_digest), hex(&a.pq_sig_digest));
    let noted = rows(&c, &note).await.ok().and_then(|v| v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok())).and_then(|j| j.get("why").and_then(|w| w.as_str()).map(str::to_string));
    if noted.as_deref() != Some("ok") { return word(StatusCode::SERVICE_UNAVAILABLE, "audit_unavailable"); }   // fail closed: no reply record, no counts released
    let mut r = Response::new(Body::from(body_out));
    let h = r.headers_mut();
    h.insert(header::CONTENT_TYPE, HeaderValue::from_static("application/json"));
    h.insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    for (n, v) in [("content-digest", a.digest.as_str()), ("signature-input", a.siginput.as_str()), ("signature", a.signature.as_str()), ("wimse-req-nonce", p.nonce.as_str())] {
        if let Ok(v) = HeaderValue::from_str(v) { h.insert(HeaderName::from_static(n), v); }
    }
    r
}

#[cfg(test)]
mod tests {
    use super::*;
    use ed25519_dalek::{Signer as _, SigningKey};
    use fips204::ml_dsa_65 as m;
    use fips204::traits::{KeyGen, SerDes, Signer as _};
    const NOW: i64 = 1_800_000_000;
    struct F { ed: SigningKey, pq_pk: Vec<u8>, pq_sk: m::PrivateKey }
    fn fixture() -> F {
        let ed = SigningKey::from_bytes(&[7u8; 32]);
        let (pk, sk) = m::KG::keygen_from_seed(&[9u8; 32]);
        F { ed, pq_pk: pk.into_bytes().to_vec(), pq_sk: sk }
    }
    struct Req { ct: String, digest: String, si: String, sg: String, body: Vec<u8> }
    fn build(f: &F, created: i64, life: i64, keyid: &str, tag: &str, body_override: Option<Vec<u8>>) -> Req {
        let body = body_override.unwrap_or_else(|| serde_json::json!({"purpose": "glance", "pk_ed": B64.encode(f.ed.verifying_key().as_bytes()), "pk_pq": B64.encode(&f.pq_pk)}).to_string().into_bytes());
        let digest = crate::http_sig::content_digest(&body);
        let nonce = "0123456789abcdef0123456789abcdef";
        let pe = format!("{COV};created={created};expires={};nonce=\"{nonce}\";tag=\"{tag}\";alg=\"ed25519\";keyid=\"{keyid}\"", created + life);
        let pp = format!("{COV};created={created};expires={};nonce=\"{nonce}\";tag=\"{tag}\";alg=\"ml-dsa-65\";keyid=\"{keyid}\"", created + life);
        let se = f.ed.sign(req_base(&digest, &pe).as_bytes()).to_bytes().to_vec();
        let sp = f.pq_sk.try_sign(req_base(&digest, &pp).as_bytes(), CTX_REQ).unwrap().to_vec();
        Req { ct: "application/json".into(), digest, si: format!("bed={pe}, bpq={pp}"), sg: format!("bed=:{}:, bpq=:{}:", B64.encode(&se), B64.encode(&sp)), body }
    }
    fn good(f: &F) -> Req { build(f, NOW, 30, "founder-bridge-1", TAG, None) }
    fn run(f: &F, r: &Req, now: i64) -> Result<Parsed, &'static str> { let p = parse(now, &r.ct, &r.digest, &r.si, &r.sg, &r.body)?; verify(&p, &fingerprint(f.ed.verifying_key().as_bytes(), &f.pq_pk))?; Ok(p) }
    fn flip(s: &str) -> String { // flip one byte inside the first base64 signature of a header
        let i = s.find(":").unwrap() + 3; let mut b = s.as_bytes().to_vec(); b[i] = if b[i] == b'A' { b'B' } else { b'A' }; String::from_utf8(b).unwrap() }

    #[test] fn good_request_passes_both_signatures() { let f = fixture(); assert!(run(&f, &good(&f), NOW).is_ok()); }
    #[test] fn ed25519_alone_is_not_enough() { let f = fixture(); let mut r = good(&f); let (a, b) = r.sg.split_once(", ").unwrap(); r.sg = format!("{a}, {}", flip(b).replacen("bpq=", "bpq=", 1)); assert_eq!(run(&f, &r, NOW).err(), Some("sig")); }
    #[test] fn ml_dsa_alone_is_not_enough() { let f = fixture(); let mut r = good(&f); let (a, b) = r.sg.split_once(", ").unwrap(); r.sg = format!("{}, {b}", flip(a)); assert_eq!(run(&f, &r, NOW).err(), Some("sig")); }
    #[test] fn both_bad_is_refused_with_the_same_word() { let f = fixture(); let mut r = good(&f); let (a, b) = r.sg.split_once(", ").unwrap(); r.sg = format!("{}, {}", flip(a), flip(b)); assert_eq!(run(&f, &r, NOW).err(), Some("sig")); }
    #[test] fn wrong_registered_fingerprint_is_refused() { let f = fixture(); let r = good(&f); let p = parse(NOW, &r.ct, &r.digest, &r.si, &r.sg, &r.body).unwrap(); assert_eq!(verify(&p, &[0u8; 32]).err(), Some("key")); assert_eq!(verify(&p, &[0u8; 5]).err(), Some("key")); }
    #[test] fn a_swapped_public_key_cannot_use_the_registered_fingerprint() {
        let f = fixture(); let other = SigningKey::from_bytes(&[8u8; 32]);
        let body = serde_json::json!({"purpose": "glance", "pk_ed": B64.encode(other.verifying_key().as_bytes()), "pk_pq": B64.encode(&f.pq_pk)}).to_string().into_bytes();
        let r = build(&f, NOW, 30, "founder-bridge-1", TAG, Some(body)); assert_eq!(run(&f, &r, NOW).err(), Some("key")); }
    #[test] fn tampered_body_breaks_the_digest() { let f = fixture(); let mut r = good(&f); r.body.push(b' '); assert_eq!(run(&f, &r, NOW).err(), Some("digest")); }
    #[test] fn wrong_tag_is_refused() { let f = fixture(); let r = build(&f, NOW, 30, "founder-bridge-1", "someone-else", None); assert_eq!(run(&f, &r, NOW).err(), Some("bad_input")); }
    #[test] fn old_created_is_stale() { let f = fixture(); let r = build(&f, NOW - 120, 30, "founder-bridge-1", TAG, None); assert_eq!(run(&f, &r, NOW).err(), Some("stale")); }
    #[test] fn created_in_the_future_is_stale() { let f = fixture(); let r = build(&f, NOW + 10, 30, "founder-bridge-1", TAG, None); assert_eq!(run(&f, &r, NOW).err(), Some("stale")); }
    #[test] fn too_long_a_life_is_refused() { let f = fixture(); let r = build(&f, NOW, 120, "founder-bridge-1", TAG, None); assert_eq!(run(&f, &r, NOW).err(), Some("stale")); }
    #[test] fn expired_is_stale() { let f = fixture(); let r = good(&f); assert_eq!(run(&f, &r, NOW + 45).err(), Some("stale")); }
    #[test] fn wrong_content_type_and_extra_body_keys_are_refused() {
        let f = fixture(); let mut r = good(&f); r.ct = "text/plain".into(); assert_eq!(run(&f, &r, NOW).err(), Some("bad_input"));
        let body = serde_json::json!({"purpose": "glance", "pk_ed": B64.encode(f.ed.verifying_key().as_bytes()), "pk_pq": B64.encode(&f.pq_pk), "extra": 1}).to_string().into_bytes();
        assert_eq!(run(&f, &build(&f, NOW, 30, "founder-bridge-1", TAG, Some(body)), NOW).err(), Some("bad_input"));
        let body = serde_json::json!({"purpose": "everything", "pk_ed": B64.encode(f.ed.verifying_key().as_bytes()), "pk_pq": B64.encode(&f.pq_pk)}).to_string().into_bytes();
        assert_eq!(run(&f, &build(&f, NOW, 30, "founder-bridge-1", TAG, Some(body)), NOW).err(), Some("bad_input")); }
    #[test] fn one_signature_or_reordered_labels_are_refused() {
        let f = fixture(); let r = good(&f); let (a, b) = r.si.split_once(", ").unwrap();
        let mut one = good(&f); one.si = a.to_string(); assert_eq!(run(&f, &one, NOW).err(), Some("bad_input"));
        let mut sw = good(&f); sw.si = format!("{b}, {a}"); assert_eq!(run(&f, &sw, NOW).err(), Some("bad_input")); }
    #[test] fn oversized_body_is_refused_before_any_crypto() { let f = fixture(); let mut r = good(&f); r.body = vec![b'a'; MAX_BODY + 1]; r.digest = crate::http_sig::content_digest(&r.body); assert_eq!(run(&f, &r, NOW).err(), Some("bad_input")); }
    #[test] fn the_pre_limit_stops_after_120_a_minute() { let mut n = 0; for _ in 0..200 { if prelimit_ok(5_000_000_000) { n += 1; } } assert_eq!(n, PRELIMIT); assert!(prelimit_ok(5_000_000_061)); }
    #[test] fn fingerprint_is_domain_separated_and_covers_both_keys() {
        let f = fixture(); let a = fingerprint(f.ed.verifying_key().as_bytes(), &f.pq_pk); assert_ne!(a, fingerprint(f.ed.verifying_key().as_bytes(), &f.pq_pk[1..]));
        let mut h = Sha256::new(); h.update(f.ed.verifying_key().as_bytes()); h.update(&f.pq_pk); assert_ne!(a.to_vec(), h.finalize().to_vec()); }
    #[test] fn the_answer_is_signed_by_both_desk_keys_and_echoes_the_nonce() {
        let ed = sign::Signer::from_seed_hex(&"11".repeat(32)).unwrap(); let pqs = pq::PqSigner::from_seed_hex(&"22".repeat(32)).unwrap();
        let body = br#"{"why":"ok","nonce_echo":"0123456789abcdef0123456789abcdef"}"#; let nonce = "0123456789abcdef0123456789abcdef";
        let a = sign_answer(&ed, &pqs, NOW, body, nonce).unwrap();
        let (si_e, si_p) = a.siginput.split_once(", ").unwrap(); let (sg_e, sg_p) = a.signature.split_once(", ").unwrap();
        let pe = si_e.strip_prefix("rbed=").unwrap(); let pp = si_p.strip_prefix("rbpq=").unwrap();
        let se = B64.decode(sg_e.strip_prefix("rbed=:").unwrap().strip_suffix(':').unwrap()).unwrap(); let sp = B64.decode(sg_p.strip_prefix("rbpq=:").unwrap().strip_suffix(':').unwrap()).unwrap();
        let k = VerifyingKey::from_bytes(&sign::unhex(&ed.public_hex()).unwrap().try_into().unwrap()).unwrap();
        assert!(k.verify_strict(resp_base(200, &a.digest, nonce, pe).as_bytes(), &Signature::from_slice(&se).unwrap()).is_ok());
        assert!(pq::verify_ctx(pqs.public_bytes(), resp_base(200, &a.digest, nonce, pp).as_bytes(), &sp, CTX_RESP));
        assert!(!pq::verify_ctx(pqs.public_bytes(), resp_base(200, &a.digest, nonce, pp).as_bytes(), &sp, CTX_REQ), "another context must not verify");
        assert!(k.verify_strict(resp_base(200, &a.digest, "ffffffffffffffffffffffffffffffff", pe).as_bytes(), &Signature::from_slice(&se).unwrap()).is_err(), "another request nonce must not verify");
        assert_ne!(a.ed_sig_digest, a.pq_sig_digest); assert_eq!(a.digest, crate::http_sig::content_digest(body)); assert!(a.siginput.contains("wimse-req-nonce")); }
    #[test] fn refusal_words_map_to_closed_statuses() { for w in ["off", "key", "sig", "stale", "replay", "rate", "purpose", "bad_input", "digest", "nonsense"] { let _ = status_of(w); } assert_eq!(status_of("replay"), StatusCode::CONFLICT); assert_eq!(status_of("rate"), StatusCode::TOO_MANY_REQUESTS); }
}
