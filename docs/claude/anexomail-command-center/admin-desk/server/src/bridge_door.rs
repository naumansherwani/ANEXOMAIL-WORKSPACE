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
/// BL-29CC1-D3: the second purpose of the same door family, a founder escalation that becomes a case (checklist D3-12).
pub const PATH_ESC: &str = "/desk/v1/bridge/escalate";
pub const TAG: &str = "anexo-founder-bridge";
pub const RTAG: &str = "anexo-desk-bridge";
/// BL-29CC1-D5C U11 follow-up (checklist U11-45..50, SQL AD79): the CLOSED LIST of peers. The RFC 9421 tag parameter names the application a signature is for; the parser above accepts only the tags listed here, and the arrival line learns which program sent a call from it. The word is a label the sender chooses, the two signatures (not the tag) prove who sent it. A new program needs a new entry here AND a new word in desk.bridge_peer_ok (AD79).
pub const PEERS: [(&str, &str); 1] = [(TAG, "founder-bridge")];
pub fn peer_of(tag: &str) -> Option<&'static str> { PEERS.iter().find(|(t, _)| *t == tag).map(|(_, w)| *w) }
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

/// The closed escalation fields (D3-14): the Desk takes exactly these five and nothing else.
pub struct Esc { pub request_id: String, pub company: String, pub reason: String, pub priority: String, pub note: String }
pub struct Parsed { pub esc: Option<Esc>, pub created: i64, pub nonce: String, pub keyid: String, pub pk_ed: [u8; 32], pub pk_pq: Vec<u8>, pub base_ed: String, pub base_pq: String, pub sig_ed: Vec<u8>, pub sig_pq: Vec<u8> }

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
fn req_base(path: &str, content_digest: &str, params: &str) -> String {
    format!("\"@method\": POST\n\"@path\": {path}\n\"content-type\": application/json\n\"content-digest\": {content_digest}\n\"@signature-params\": {params}")
}
/// The registered fingerprint of a hybrid key.
pub fn fingerprint(pk_ed: &[u8], pk_pq: &[u8]) -> [u8; 32] { let mut h = Sha256::new(); h.update(FP_DOMAIN); h.update(pk_ed); h.update(pk_pq); h.finalize().into() }

/// Everything that needs no database: shape, Content-Digest, window, body keys. `now` is unix seconds.
pub fn parse(now: i64, ct: &str, digest: &str, siginput: &str, signature: &str, body: &[u8]) -> Result<Parsed, &'static str> { parse_at(PATH, now, ct, digest, siginput, signature, body) }
/// The same strict parse for either door: the path decides the purpose and the closed body shape (glance = 3 keys, escalate = 8 keys).
pub fn parse_at(path: &str, now: i64, ct: &str, digest: &str, siginput: &str, signature: &str, body: &[u8]) -> Result<Parsed, &'static str> {
    let escalate = path == PATH_ESC;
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
    let want_purpose = if escalate { "escalate" } else { "glance" };
    if o.len() != if escalate { 8 } else { 3 } || o.get("purpose").and_then(|x| x.as_str()) != Some(want_purpose) { return Err("bad_input"); }
    let esc = if escalate {
        let f = |k: &str, max: usize| o.get(k).and_then(|x| x.as_str()).filter(|t| t.len() <= max).map(str::to_string);
        Some(Esc { request_id: f("request_id", 64).ok_or("bad_input")?, company: f("company", 64).ok_or("bad_input")?, reason: f("reason", 40).ok_or("bad_input")?, priority: f("priority", 10).ok_or("bad_input")?, note: f("note", 280).ok_or("bad_input")? })
    } else { None };
    let pk_ed: [u8; 32] = o.get("pk_ed").and_then(|x| x.as_str()).and_then(|s| B64.decode(s).ok()).and_then(|b| b.try_into().ok()).ok_or("bad_input")?;
    let pk_pq = o.get("pk_pq").and_then(|x| x.as_str()).and_then(|s| B64.decode(s).ok()).filter(|b| b.len() == pq::PK_LEN).ok_or("bad_input")?;
    Ok(Parsed { esc, created: me.created, nonce: me.nonce, keyid: me.keyid, pk_ed, pk_pq, base_ed: req_base(path, digest, &me.params), base_pq: req_base(path, digest, &mp.params), sig_ed, sig_pq })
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
    match w { "off" => StatusCode::SERVICE_UNAVAILABLE, "key" | "sig" => StatusCode::FORBIDDEN, "stale" => StatusCode::REQUEST_TIMEOUT, "replay" => StatusCode::CONFLICT, "rate" => StatusCode::TOO_MANY_REQUESTS, "purpose" | "bad_input" | "digest" => StatusCode::BAD_REQUEST, "conflict" => StatusCode::UNPROCESSABLE_ENTITY, "no_principal" => StatusCode::SERVICE_UNAVAILABLE, _ => StatusCode::BAD_GATEWAY }
}
fn hv(req: &Request, n: &'static str) -> String { req.headers().get_all(n).iter().filter_map(|v| v.to_str().ok()).collect::<Vec<_>>().join(", ") }
fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }

/// POST /desk/v1/bridge/glance
pub async fn glance(req: Request) -> Response { door(req, PATH).await }
/// POST /desk/v1/bridge/escalate (BL-29CC1-D3): the same hybrid door, the same order; the SQL call differs (the crossing is written first, then the case).
pub async fn escalate(req: Request) -> Response { door(req, PATH_ESC).await }
/// BL-29CC1-D5C U10 (checklist U10-5): what the arrival line needs to know, filled by the door core. A call that never parsed (garbage bytes, wrong version) is not an arrival and leaves this empty.
#[derive(Default)]
pub struct Rec { key: Option<String>, nonce: String, created: i64, escalate: bool, req: Option<(String, String)>, flags: Option<(bool, bool)>, case_no: Option<String>, peer: Option<&'static str> }
impl Rec {
    fn set(&mut self, p: &Parsed, escalate: bool) { self.key = Some(p.keyid.clone()); self.nonce = p.nonce.clone(); self.created = p.created; self.escalate = escalate; self.req = p.esc.as_ref().map(|e| (e.request_id.clone(), e.company.clone())); self.peer = peer_of(TAG); }   // the parser accepted this call only because its tag is in the closed list
}
/// The two halves of the hybrid check, each on its own (the Hub shows staff which half failed; the sender only ever gets one closed word).
pub fn verify_flags(p: &Parsed) -> (bool, bool) {
    let ed_ok = VerifyingKey::from_bytes(&p.pk_ed).ok().zip(Signature::from_slice(&p.sig_ed).ok()).is_some_and(|(k, s)| k.verify_strict(p.base_ed.as_bytes(), &s).is_ok());
    let pq_ok = pq::verify_ctx(&p.pk_pq, p.base_pq.as_bytes(), &p.sig_pq, CTX_REQ);
    (ed_ok, pq_ok)
}
/// The closed reason words of the arrival record (AD71); anything else is written as the word refused.
const ARRIVAL_WORDS: [&str; 16] = ["ok", "off", "key", "sig", "stale", "replay", "rate", "purpose", "bad_input", "digest", "conflict", "no_principal", "no_signer", "db_unavailable", "audit_unavailable", "refused"];
pub fn arrival_word(w: &str) -> &'static str { ARRIVAL_WORDS.iter().find(|x| **x == w).copied().unwrap_or("refused") }
fn opt(v: Option<&str>) -> String { v.map(crate::door::lit).unwrap_or_else(|| "NULL".to_string()) }
/// The SQL call that writes one arrival line (AD71 fadm_bridge_arrival_note). Every text is passed through lit(); the SQL door checks the shapes again.
pub fn note_sql(r: &Rec, why: &str, ms: u128) -> Option<String> {
    let key = r.key.as_deref()?;
    let nh = Sha256::digest(r.nonce.as_bytes());
    let ok = why == "ok";
    let (ed, pqf) = match r.flags { Some((a, b)) => (a.to_string(), b.to_string()), None => ("NULL".to_string(), "NULL".to_string()) };
    Some(format!("select desk.fadm_bridge_arrival_note('\\x{}'::bytea, {}, {}, {}, {}, {}, {}, to_timestamp({}), {}, {}, {}, {})::text",
        hex(&nh), crate::door::lit(if r.escalate { "escalate" } else { "glance" }), crate::door::lit(key), crate::door::lit(if ok { "accepted" } else { "refused" }), crate::door::lit(arrival_word(why)),
        opt(r.req.as_ref().map(|x| x.0.as_str())), opt(r.req.as_ref().map(|x| x.1.as_str())), r.created, ms.min(600_000), ed, pqf, opt(r.case_no.as_deref())))
}
/// The SQL call that records WHICH PROGRAM sent the line (AD79 fadm_bridge_arrival_peer_note): the same nonce hash as the arrival line, one closed peer word; None when the call never parsed or its tag is not in the list.
pub fn peer_sql(r: &Rec) -> Option<String> {
    let peer = r.peer?; r.key.as_deref()?;
    let nh = Sha256::digest(r.nonce.as_bytes());
    Some(format!("select desk.fadm_bridge_arrival_peer_note('\\x{}'::bytea, {})::text", hex(&nh), crate::door::lit(peer)))
}
/// The wrapper: the door core answers exactly as before; afterwards ONE arrival line is written in the background (fail-open: a failed note never blocks or changes an answer, the reply record of AD54 stays the fail-closed audit).
async fn door(req: Request, path: &str) -> Response {
    let t0 = std::time::Instant::now();
    let mut rec = Rec::default();
    let resp = door_core(req, path, &mut rec).await;
    if rec.key.is_none() { return resp; }
    let (parts, body) = resp.into_parts();
    let bytes = axum::body::to_bytes(body, 65536).await.unwrap_or_default();
    let why = if parts.status == StatusCode::OK { "ok".to_string() } else { serde_json::from_slice::<serde_json::Value>(&bytes).ok().and_then(|j| j.get("why").and_then(|w| w.as_str()).map(str::to_string)).unwrap_or_else(|| "refused".to_string()) };
    if let Some(q) = note_sql(&rec, &why, t0.elapsed().as_millis()) {
        let pq_line = peer_sql(&rec);
        tokio::spawn(async move { match connect().await { Ok(c) => { if let Err(e) = rows(&c, &q).await { eprintln!("desk bridge arrival note: db: {e}"); } else if let Some(pq) = pq_line { if let Err(e) = rows(&c, &pq).await { eprintln!("desk bridge peer note: db: {e}"); } } } Err(e) => eprintln!("desk bridge arrival note: connect: {e}") } });
    }
    Response::from_parts(parts, Body::from(bytes))
}
async fn door_core(req: Request, path: &str, rec: &mut Rec) -> Response {
    if req.version() != Version::HTTP_3 { return word(StatusCode::UPGRADE_REQUIRED, "h3_only"); }   // D2-1: HTTP/3 ONLY
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let (ct, digest, si, sg) = (req.headers().get(header::CONTENT_TYPE).and_then(|v| v.to_str().ok()).unwrap_or("").to_string(), hv(&req, "content-digest"), hv(&req, "signature-input"), hv(&req, "signature"));
    let (parts, body) = req.into_parts();
    if parts.method != axum::http::Method::POST || parts.uri.path() != path { return word(StatusCode::BAD_REQUEST, "bad_input"); }
    let Ok(body) = axum::body::to_bytes(body, MAX_BODY).await else { return word(StatusCode::PAYLOAD_TOO_LARGE, "bad_input") };
    let p = match parse_at(path, now, &ct, &digest, &si, &sg, &body) { Ok(p) => p, Err(w) => return word(status_of(w), w) };
    rec.set(&p, path == PATH_ESC);   // U10-5: from here on this is an arrival line
    if !prelimit_ok(now) { return word(StatusCode::TOO_MANY_REQUESTS, "rate"); }
    let Ok(c) = connect().await else { return word(StatusCode::SERVICE_UNAVAILABLE, "db_unavailable") };
    // registered fingerprint (AD54); NULL = off, unknown or retired key
    let fp = match rows(&c, &format!("select encode(desk.fadm_bridge_key_fp({}), 'hex')", lit(&p.keyid))).await {
        Ok(v) => v.first().and_then(|r| r.get(0)).and_then(sign::unhex),
        Err(_) => return word(StatusCode::SERVICE_UNAVAILABLE, "db_unavailable"),
    };
    let Some(fp) = fp else { return word(StatusCode::FORBIDDEN, "key") };
    if let Err(w) = verify(&p, &fp) { if w == "sig" { rec.flags = Some(verify_flags(&p)); } return word(status_of(w), w); }
    // the Desk must be able to sign BEFORE a crossing is written (no crossing without an answer)
    let (Some(ed), Some(pqs)) = (crate::signed::signer(), pq::signer()) else { return word(StatusCode::SERVICE_UNAVAILABLE, "no_signer") };
    let nh = Sha256::digest(p.nonce.as_bytes());
    let q = match &p.esc {
        Some(e) => format!("select desk.fadm_bridge_escalate('\\x{}'::bytea, {}, to_timestamp({}), {}, {}, {}, {}, {})::text", hex(&nh), lit(&p.keyid), p.created, lit(&e.request_id), lit(&e.company), lit(&e.reason), lit(&e.priority), lit(&e.note)),
        None => format!("select desk.fadm_bridge_counts('glance', '\\x{}'::bytea, {}, to_timestamp({}))::text", hex(&nh), lit(&p.keyid), p.created),
    };
    let counts = match rows(&c, &q).await {
        Ok(v) => v.first().and_then(|r| r.get(0)).and_then(|t| serde_json::from_str::<serde_json::Value>(t).ok()),
        Err(_) => return word(StatusCode::SERVICE_UNAVAILABLE, "db_unavailable"),
    };
    let Some(mut j) = counts else { return word(StatusCode::BAD_GATEWAY, "refused") };
    let why = j.get("why").and_then(|w| w.as_str()).unwrap_or("refused").to_string();
    if why != "ok" { return word(status_of(&why), &why); }
    rec.flags = Some((true, true)); rec.case_no = j.get("case_no").and_then(|c| c.as_str()).map(str::to_string);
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
    fn build(f: &F, created: i64, life: i64, keyid: &str, tag: &str, body_override: Option<Vec<u8>>) -> Req { build_at(f, PATH, created, life, keyid, tag, body_override) }
    fn build_at(f: &F, path: &str, created: i64, life: i64, keyid: &str, tag: &str, body_override: Option<Vec<u8>>) -> Req {
        let body = body_override.unwrap_or_else(|| serde_json::json!({"purpose": "glance", "pk_ed": B64.encode(f.ed.verifying_key().as_bytes()), "pk_pq": B64.encode(&f.pq_pk)}).to_string().into_bytes());
        let digest = crate::http_sig::content_digest(&body);
        let nonce = "0123456789abcdef0123456789abcdef";
        let pe = format!("{COV};created={created};expires={};nonce=\"{nonce}\";tag=\"{tag}\";alg=\"ed25519\";keyid=\"{keyid}\"", created + life);
        let pp = format!("{COV};created={created};expires={};nonce=\"{nonce}\";tag=\"{tag}\";alg=\"ml-dsa-65\";keyid=\"{keyid}\"", created + life);
        let se = f.ed.sign(req_base(path, &digest, &pe).as_bytes()).to_bytes().to_vec();
        let sp = f.pq_sk.try_sign(req_base(path, &digest, &pp).as_bytes(), CTX_REQ).unwrap().to_vec();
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

    // ---- BL-29CC1-D3: the escalate door ----
    fn esc_body(f: &F, extra: Option<(&str, serde_json::Value)>) -> Vec<u8> {
        let mut v = serde_json::json!({"purpose": "escalate", "pk_ed": B64.encode(f.ed.verifying_key().as_bytes()), "pk_pq": B64.encode(&f.pq_pk), "request_id": "req0123456789abcdef", "company": "company-1", "reason": "cannot_sign_in", "priority": "urgent", "note": "Customer cannot sign in"});
        if let Some((k, x)) = extra { v[k] = x; }
        v.to_string().into_bytes()
    }
    fn esc_run(f: &F, body: Vec<u8>, path_signed: &str) -> Result<Parsed, &'static str> {
        let r = build_at(f, path_signed, NOW, 30, "founder-bridge-1", TAG, Some(body));
        let p = parse_at(PATH_ESC, NOW, &r.ct, &r.digest, &r.si, &r.sg, &r.body)?; verify(&p, &fingerprint(&p.pk_ed, &p.pk_pq))?; Ok(p)
    }
    #[test] fn escalate_good_request_passes_both_signatures_and_carries_the_closed_fields() {
        let f = fixture(); let p = esc_run(&f, esc_body(&f, None), PATH_ESC).unwrap(); let e = p.esc.unwrap();
        assert_eq!((e.request_id.as_str(), e.company.as_str(), e.reason.as_str(), e.priority.as_str()), ("req0123456789abcdef", "company-1", "cannot_sign_in", "urgent"));
    }
    #[test] fn escalate_signed_for_the_glance_path_is_refused() { let f = fixture(); assert_eq!(esc_run(&f, esc_body(&f, None), PATH).err(), Some("sig")); }
    #[test] fn escalate_extra_or_missing_body_keys_are_refused() {
        let f = fixture(); assert_eq!(esc_run(&f, esc_body(&f, Some(("extra", serde_json::json!(1)))), PATH_ESC).err(), Some("bad_input"));
        let mut v: serde_json::Value = serde_json::from_slice(&esc_body(&f, None)).unwrap(); v.as_object_mut().unwrap().remove("note");
        assert_eq!(esc_run(&f, v.to_string().into_bytes(), PATH_ESC).err(), Some("bad_input"));
    }
    #[test] fn escalate_wrong_purpose_and_long_fields_are_refused() {
        let f = fixture(); assert_eq!(esc_run(&f, esc_body(&f, Some(("purpose", serde_json::json!("glance")))), PATH_ESC).err(), Some("bad_input"));
        assert_eq!(esc_run(&f, esc_body(&f, Some(("note", serde_json::json!("a".repeat(281))))), PATH_ESC).err(), Some("bad_input"));
        assert_eq!(esc_run(&f, esc_body(&f, Some(("company", serde_json::json!(7)))), PATH_ESC).err(), Some("bad_input"));
    }
    #[test] fn a_glance_body_does_not_pass_the_escalate_door_and_the_reverse() {
        let f = fixture(); let r = build_at(&f, PATH_ESC, NOW, 30, "founder-bridge-1", TAG, None);
        assert_eq!(parse_at(PATH_ESC, NOW, &r.ct, &r.digest, &r.si, &r.sg, &r.body).err(), Some("bad_input"));
        let r = build_at(&f, PATH, NOW, 30, "founder-bridge-1", TAG, Some(esc_body(&f, None)));
        assert_eq!(parse_at(PATH, NOW, &r.ct, &r.digest, &r.si, &r.sg, &r.body).err(), Some("bad_input"));
    }
    #[test] fn escalate_words_map_to_closed_statuses() { assert_eq!(status_of("conflict"), StatusCode::UNPROCESSABLE_ENTITY); assert_eq!(status_of("no_principal"), StatusCode::SERVICE_UNAVAILABLE); assert_eq!(status_of("replay"), StatusCode::CONFLICT); }
}

#[cfg(test)]
mod arrival_tests {
    use super::*;
    fn rec(escalate: bool) -> Rec { let mut r = Rec::default(); r.key = Some("bridge-key-1".into()); r.nonce = "n0nce".into(); r.created = 1_800_000_000; r.escalate = escalate; r }
    /// U10-5 the closed word list: an unknown word is written as refused, never as free text.
    #[test] fn unknown_words_become_refused() { assert_eq!(arrival_word("sig"), "sig"); assert_eq!(arrival_word("ok"), "ok"); assert_eq!(arrival_word("drop table"), "refused"); assert_eq!(arrival_word("h3_only"), "refused"); }
    /// U10-5 a call that never parsed writes no line.
    /// U11-45..47 the peer list is closed: the founder tag maps to the founder word, any other tag to nothing.
    #[test] fn peer_list_is_closed() { assert_eq!(peer_of(TAG), Some("founder-bridge")); assert_eq!(peer_of("someone-else"), None); assert_eq!(peer_of(""), None); assert_eq!(PEERS.len(), 1); }
    /// U11-47 the peer line carries the same nonce hash as the arrival line and the closed word, quoted; a call with no key or no peer writes none.
    #[test] fn peer_sql_shape() {
        let mut r = rec(false); r.peer = peer_of(TAG);
        let q = peer_sql(&r).unwrap();
        let nh = hex(&Sha256::digest(r.nonce.as_bytes()));
        assert!(q.starts_with("select desk.fadm_bridge_arrival_peer_note('\\x") && q.contains(&nh) && q.contains("'founder-bridge'"), "{q}");
        assert!(note_sql(&r, "ok", 1).unwrap().contains(&nh));
        assert!(peer_sql(&Rec::default()).is_none());
        let mut r2 = rec(false); r2.peer = None; assert!(peer_sql(&r2).is_none());
    }
    #[test] fn no_key_no_line() { assert!(note_sql(&Rec::default(), "bad_input", 3).is_none()); }
    /// U10-5 an accepted glance: both flags true, no request number, no company, the SQL text is quoted.
    #[test] fn accepted_glance_line() {
        let mut r = rec(false); r.flags = Some((true, true));
        let q = note_sql(&r, "ok", 120).unwrap();
        assert!(q.contains("'glance'") && q.contains("'accepted'") && q.contains("'ok'") && q.contains("true, true") && q.contains("NULL, NULL"), "{q}");
        assert!(q.starts_with("select desk.fadm_bridge_arrival_note('\\x"));
    }
    /// U10-5 a refused escalation carries its request number and company, a signature half that failed, and a quote in a company cannot break out of the text.
    #[test] fn refused_escalation_line_quotes_everything() {
        let mut r = rec(true); r.req = Some(("req'; drop table x; --".into(), "Acme".into())); r.flags = Some((true, false));
        let q = note_sql(&r, "sig", 5).unwrap();
        assert!(q.contains("'refused'") && q.contains("'sig'") && q.contains("true, false") && q.contains("'req''; drop table x; --'"), "{q}");
    }
    /// U10-5 the answer time is capped at the SQL limit and the line holds no signature, key or nonce text, only the nonce digest.
    #[test] fn answer_time_is_capped_and_no_secret_text() {
        let r = rec(false); let q = note_sql(&r, "key", 9_999_999).unwrap();
        assert!(q.contains(", 600000, NULL, NULL, NULL)"), "{q}");
        assert!(!q.contains("n0nce"));
    }
    /// U10-5 the wrapper is fail-open: the note is spawned, never awaited before the answer.
    #[test] fn note_is_spawned_not_awaited() {
        let t = std::fs::read_to_string(file!()).or_else(|_| std::fs::read_to_string("src/bridge_door.rs")).unwrap_or_default();
        let w = t.split("async fn door(req: Request, path: &str)").nth(1).unwrap_or("").split("async fn door_core").next().unwrap_or("");
        assert!(w.contains("tokio::spawn") && w.contains("Response::from_parts"));
    }
}
