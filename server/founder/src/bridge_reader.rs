//! BL-29CC1-F2 (SIDE: FOUNDER, 1 Dec 2026): the founder READER of the one-way bridge to the Anexomail Command Center (the Admin Desk), and the copy of every signed head OUTSIDE the database.
//! RULE 52 HYBRID in both directions: every request is signed TWICE over the same RFC 9421 components (label bed = Ed25519, label bpq = ML-DSA-65, FIPS 204 context anexo-bridge-req-v1);
//! the answer is accepted only if BOTH answer signatures (rbed, rbpq, context anexo-bridge-resp-v1) verify against the PINNED Desk keys (composite rule of IETF LAMPS id-MLDSA65-Ed25519-SHA512: both are always evaluated).
//! Also: RFC 9530 Content-Digest, WIMSE wimse-req-nonce echo, OWASP intent-before-outcome (E210 fbridge_intent / fbridge_outcome), HTTP/3 ONLY (quinn + h3, AES-256-GCM, X25519MLKEM768, host pinned),
//! RFC 9162 signed heads written as C2SP-style notes to an append-only file on his Storage Box mount (no third party witness: vendor ban), their SHA-256 recorded in E211.
//! BL-29CC1-F3 (2 Dec 2026): also the SENDER of an escalation (outbox E212 -> hybrid request -> case number). F3-20 NO SCREEN: this change adds no SPA screen or icon (UI law: F4, his demo first).
//! DESK ISOLATION LAW: this file never names the Desk's door path, its tables or its cookie: the path comes from the config (FBRIDGE_DOOR_PATH). One way only: the Desk never calls the founder.
//! Config (all env, everything OFF unless set): FBRIDGE_ADDR host:port, FBRIDGE_HOST, FBRIDGE_DOOR_PATH, FBRIDGE_KEY_ID, FBRIDGE_ED_SEED_FILE, FBRIDGE_PQ_SEED_FILE, FBRIDGE_PEER_ED (b64), FBRIDGE_PEER_PQ (b64), FBRIDGE_HEAD_DIR, FBRIDGE_UID.
use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
use ring::{rand::{SecureRandom, SystemRandom}, signature::{Ed25519KeyPair, KeyPair, UnparsedPublicKey, ED25519}};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::{io::Write, sync::{Arc, Mutex, OnceLock}, time::{Duration, Instant}};

use crate::keylog_pq::{self as pq, PqSigner};
use crate::passkey::{self as pk, refuse, sbx};
use crate::S;
use axum::{extract::State, http::{HeaderMap, StatusCode}, response::Response};

// ---- the closed constants of the wire (the Desk door states the same ones; nothing is shared as code) ----
pub const TAG: &str = "anexo-founder-bridge";
pub const RTAG: &str = "anexo-desk-bridge";
pub const CTX_REQ: &[u8] = b"anexo-bridge-req-v1";
pub const CTX_RESP: &[u8] = b"anexo-bridge-resp-v1";
pub const CTX_HEAD: &[u8] = b"anexo-bridge-head-v1";
pub const CTX_RECEIPT: &[u8] = b"anexo-bridge-receipt-v1";   // F4-36: its own FIPS 204 context, so a head or a request signature never passes as a receipt
pub const FP_DOMAIN: &[u8] = b"anexo-bridge-hybrid-v1";
/// The only three names of an answer that may carry a small map of counts (see verify_answer).
pub const COUNT_MAPS: [&str; 3] = ["alerts_open", "cases_open", "escalations_24h"];
const COV: &str = "(\"@method\" \"@path\" \"content-type\" \"content-digest\")";
const RCOV: &str = "(\"@status\" \"content-type\" \"content-digest\" \"wimse-req-nonce\")";
const LIFE: i64 = 30;           // a request lives 30 s (the door allows 60)
const PAST: i64 = 60;           // an answer older than this is stale
const FUTURE: i64 = 5;
const MAX_ANSWER: usize = 8192; // OWASP API4: the answer is capped before it is parsed
const CALL_TIMEOUT: Duration = Duration::from_secs(8);
const MAX_PER_MIN: u32 = 30;
const CACHE_S: u64 = 15;
const HEAD_EVERY_S: u64 = 60;

pub(crate) fn hex<T: AsRef<[u8]>>(b: T) -> String { hex::encode(b) }
pub(crate) fn bytea(b: &[u8]) -> String { format!("\\x{}", hex::encode(b)) }
pub(crate) fn now_s() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }
pub(crate) fn sha(b: &[u8]) -> [u8; 32] { Sha256::digest(b).into() }
pub fn content_digest(body: &[u8]) -> String { format!("sha-256=:{}:", B64.encode(Sha256::digest(body))) }
/// RFC 3339 UTC from epoch seconds (the database column is timestamptz).
fn rfc3339(t: i64) -> String { let (y, m, d) = crate::fmail_perf::civil_from_days(t.div_euclid(86400)); let s = t.rem_euclid(86400); format!("{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z", s / 3600, s % 3600 / 60, s % 60) }

// ---------------------------------------------------------------- F2-2, F2-3: the hybrid keys and the signed request
pub struct Keys { ed: Ed25519KeyPair, pq: PqSigner }
impl Keys {
    pub fn from_seeds(ed_hex: &str, pq_hex: &str) -> Result<Keys, String> {
        let b = hex::decode(ed_hex.trim()).ok().filter(|b| b.len() == 32).ok_or("FBRIDGE ed seed must be 64 hex characters")?;
        let ed = Ed25519KeyPair::from_seed_unchecked(&b).map_err(|_| "bad ed seed".to_string())?;
        Ok(Keys { ed, pq: PqSigner::from_seed_hex(pq_hex)? })
    }
    pub fn ed_pk(&self) -> Vec<u8> { self.ed.public_key().as_ref().to_vec() }
    /// F4-48: sign ONE message twice (Ed25519 AND ML-DSA-65 under the given FIPS 204 context); the witness uses its own keys and its own context.
    pub fn sign_both(&self, msg: &[u8], ctx: &[u8]) -> Result<HeadSig, String> { Ok(HeadSig { ed: self.ed.sign(msg).as_ref().to_vec(), pq: self.pq.sign_ctx(msg, ctx)? }) }
    pub fn pq_pk(&self) -> Vec<u8> { self.pq.public_bytes().to_vec() }
    /// SHA-256(domain || ed pk || pq pk): the one value registered on both sides (fbridge_key_register here, the Desk's key door there).
    pub fn fingerprint(&self) -> [u8; 32] { fingerprint(&self.ed_pk(), &self.pq_pk()) }
}
pub fn fingerprint(ed: &[u8], pqk: &[u8]) -> [u8; 32] { let mut h = Sha256::new(); h.update(FP_DOMAIN); h.update(ed); h.update(pqk); h.finalize().into() }

pub struct Req { pub body: Vec<u8>, pub digest: String, pub siginput: String, pub signature: String, pub nonce: String, pub base_hash: [u8; 32], pub sig_digest: [u8; 32], pub created: i64 }
fn req_base(path: &str, digest: &str, params: &str) -> String { format!("\"@method\": POST\n\"@path\": {path}\n\"content-type\": application/json\n\"content-digest\": {digest}\n\"@signature-params\": {params}") }
pub fn new_nonce() -> String { let mut b = [0u8; 16]; let _ = SystemRandom::new().fill(&mut b); hex(&b) }   // 128 bit, one use
/// One request, signed twice over the same covered components. `path` comes from the config, never from this source file.
pub fn build_request(k: &Keys, key_id: &str, path: &str, created: i64, nonce: &str) -> Result<Req, String> {
    let body = json!({"purpose": "glance", "pk_ed": B64.encode(k.ed_pk()), "pk_pq": B64.encode(k.pq_pk())}).to_string().into_bytes();
    build_request_with(k, key_id, path, created, nonce, body)
}
/// F3-8: the escalate body is EXACTLY the eight closed keys (purpose, both public keys, request id, company, reason, priority, note).
pub fn esc_body(k: &Keys, request_id: &str, company: &str, reason: &str, priority: &str, note: &str) -> Vec<u8> {
    json!({"purpose": "escalate", "pk_ed": B64.encode(k.ed_pk()), "pk_pq": B64.encode(k.pq_pk()), "request_id": request_id, "company": company, "reason": reason, "priority": priority, "note": note}).to_string().into_bytes()
}
/// One request signing for any purpose: the SAME two RFC 9421 signatures (Ed25519 and ML-DSA-65) over the same components; every call gets a fresh created, expires and nonce (WIMSE draft 08).
pub fn build_request_with(k: &Keys, key_id: &str, path: &str, created: i64, nonce: &str, body: Vec<u8>) -> Result<Req, String> {
    let digest = content_digest(&body);
    let pe = format!("{COV};created={created};expires={};nonce=\"{nonce}\";tag=\"{TAG}\";alg=\"ed25519\";keyid=\"{key_id}\"", created + LIFE);
    let pp = format!("{COV};created={created};expires={};nonce=\"{nonce}\";tag=\"{TAG}\";alg=\"ml-dsa-65\";keyid=\"{key_id}\"", created + LIFE);
    let (be, bp) = (req_base(path, &digest, &pe), req_base(path, &digest, &pp));
    let se = k.ed.sign(be.as_bytes()).as_ref().to_vec();
    let sp = k.pq.sign_ctx(bp.as_bytes(), CTX_REQ)?;
    let mut both = se.clone(); both.extend_from_slice(&sp);
    Ok(Req { body, digest, siginput: format!("bed={pe}, bpq={pp}"), signature: format!("bed=:{}:, bpq=:{}:", B64.encode(&se), B64.encode(&sp)), nonce: nonce.to_string(), base_hash: sha(be.as_bytes()), sig_digest: sha(&both), created })
}

// ---------------------------------------------------------------- F2-6, F2-7, F2-8: the answer: BOTH signatures, nonce echo, closed shape
pub struct Peer { pub ed: [u8; 32], pub pq: Vec<u8> }
fn quoted<'a>(s: &'a str, name: &str) -> Option<&'a str> { s.strip_prefix(name)?.strip_prefix("=\"")?.strip_suffix('"') }
fn int(s: &str) -> Option<i64> { if s.is_empty() || s.len() > 12 || !s.bytes().all(|b| b.is_ascii_digit()) { None } else { s.parse().ok() } }
fn resp_base(digest: &str, nonce: &str, params: &str) -> String { format!("\"@status\": 200\n\"content-type\": application/json\n\"content-digest\": {digest}\n\"wimse-req-nonce\": {nonce}\n\"@signature-params\": {params}") }
/// One answer Signature-Input member in the exact shape the Desk builds; anything else is refused.
fn amember(h: &str, label: &str, alg: &str, now: i64) -> Result<String, &'static str> {
    if !h.is_ascii() { return Err("bad_answer"); }
    let p = h.strip_prefix(label).and_then(|r| r.strip_prefix('=')).ok_or("bad_answer")?;
    let rest = p.strip_prefix(RCOV).and_then(|r| r.strip_prefix(';')).ok_or("bad_answer")?;
    let parts: Vec<&str> = rest.split(';').collect();
    if parts.len() != 5 { return Err("bad_answer"); }
    let created = parts[0].strip_prefix("created=").and_then(int).ok_or("bad_answer")?;
    let expires = parts[1].strip_prefix("expires=").and_then(int).ok_or("bad_answer")?;
    if quoted(parts[2], "tag") != Some(RTAG) || quoted(parts[3], "alg") != Some(alg) || quoted(parts[4], "keyid").map_or(true, |k| k.is_empty() || k.len() > 64) { return Err("bad_answer"); }
    if created < now - PAST || created > now + FUTURE || expires < created || expires - created > PAST || now > expires { return Err("stale_answer"); }
    Ok(p.to_string())
}
fn sigval(h: &str, label: &str, len: usize) -> Result<Vec<u8>, &'static str> {
    let v = h.strip_prefix(label).and_then(|r| r.strip_prefix("=:")).and_then(|r| r.strip_suffix(':')).ok_or("bad_answer")?;
    let b = B64.decode(v).map_err(|_| "bad_answer")?;
    if b.len() == len { Ok(b) } else { Err("bad_answer") }
}
pub struct Verified { pub body: Value, pub resp_digest: [u8; 32], pub echo_hash: [u8; 32], pub base_hash: [u8; 32], pub sig_digest: [u8; 32] }
/// Accepts an answer only if: size cap, digest = body, nonce echo = our nonce, shape closed, BOTH signatures verify (both always evaluated, never short-circuited).
pub fn verify_answer(peer: &Peer, now: i64, nonce: &str, digest_h: &str, echo_h: &str, si: &str, sg: &str, body: &[u8]) -> Result<Verified, &'static str> {
    if body.len() > MAX_ANSWER { return Err("too_big"); }
    if digest_h != content_digest(body) { return Err("digest"); }
    if echo_h != nonce { return Err("echo"); }
    let (si_e, si_p) = si.split_once(", ").ok_or("bad_answer")?;
    let (sg_e, sg_p) = sg.split_once(", ").ok_or("bad_answer")?;
    let (pe, pp) = (amember(si_e, "rbed", "ed25519", now)?, amember(si_p, "rbpq", "ml-dsa-65", now)?);
    let (se, sp) = (sigval(sg_e, "rbed", 64)?, sigval(sg_p, "rbpq", pq::SIG_LEN)?);
    let (be, bp) = (resp_base(digest_h, nonce, &pe), resp_base(digest_h, nonce, &pp));
    let ed_ok = UnparsedPublicKey::new(&ED25519, &peer.ed).verify(be.as_bytes(), &se).is_ok();
    let pq_ok = pq::verify_ctx(&peer.pq, bp.as_bytes(), &sp, CTX_RESP);
    if !(ed_ok & pq_ok) { return Err("sig"); }
    let v: Value = serde_json::from_slice(body).map_err(|_| "bad_answer")?;
    let o = v.as_object().ok_or("bad_answer")?;
    if o.len() > 40 || o.get("nonce_echo").and_then(|n| n.as_str()) != Some(nonce) { return Err("echo"); }
    // LIVE WIRE (4 Dec 2026, the first real crossing showed it): the Command Center sends its three counts as small maps (alerts_open by severity, cases_open by queue,
    // escalations_24h by priority). Only these three names may hold a map, one level deep, of whole numbers or a short hidden-small-number word; they are flattened to name_part
    // so the rest of this side keeps one flat closed shape. Every other nested value is still refused.
    let key_ok = |k: &str, max: usize| !k.is_empty() && k.len() <= max && k.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'_');
    let mut flat = serde_json::Map::new();
    for (k, x) in o {
        if !key_ok(k, 40) { return Err("shape"); }
        if let (true, Some(m)) = (COUNT_MAPS.contains(&k.as_str()), x.as_object()) {
            if m.len() > 24 { return Err("shape"); }
            for (ik, iv) in m { if !key_ok(ik, 24) || !(iv.is_u64() || iv.as_str().map_or(false, |s| !s.is_empty() && s.len() <= 8)) { return Err("shape"); } flat.insert(format!("{k}_{ik}"), iv.clone()); }
            if m.is_empty() { flat.insert(k.clone(), json!(0)); }
            continue;
        }
        if !(x.is_i64() || x.is_u64() || x.is_boolean() || x.is_null() || x.as_str().map_or(false, |s| s.len() <= 64)) { return Err("shape"); }
        flat.insert(k.clone(), x.clone());
    }
    let v = Value::Object(flat);
    let mut both = se.clone(); both.extend_from_slice(&sp);
    Ok(Verified { body: v, resp_digest: sha(body), echo_hash: sha(echo_h.as_bytes()), base_hash: sha(be.as_bytes()), sig_digest: sha(&both) })
}

// ---------------------------------------------------------------- F2-11, F2-12, F2-13: the signed head and its copy OUTSIDE the database
/// C2SP style note: label line, origin, size, base64 root, time. One more line each is never added.
pub fn head_note(stream: &str, size: i64, root_hex: &str, at: i64) -> Result<String, &'static str> {
    let r = hex::decode(root_hex).ok().filter(|r| r.len() == 32).ok_or("bad_root")?;
    if !(stream == "glance" || stream == "escalate") || size < 1 { return Err("bad_head"); }
    Ok(format!("anexo-founder-bridge-head v1\nanexomail.founder.bridge/{stream}\n{size}\n{}\n{at}\n", B64.encode(r)))
}
pub struct HeadSig { pub ed: Vec<u8>, pub pq: Vec<u8> }
pub fn sign_head(k: &Keys, note: &str) -> Result<HeadSig, String> { Ok(HeadSig { ed: k.ed.sign(note.as_bytes()).as_ref().to_vec(), pq: k.pq.sign_ctx(note.as_bytes(), CTX_HEAD)? }) }
pub fn copy_line(head_id: i64, key_id: &str, note: &str, s: &HeadSig) -> String {
    format!("{}\n", json!({"v": 1, "head_id": head_id, "key_id": key_id, "note": B64.encode(note), "ed": B64.encode(&s.ed), "pq": B64.encode(&s.pq)}))
}
/// Verifies ONE copy line against the founder public keys: both signatures, closed fields. Returns (stream, size, root hex).
pub fn verify_copy_line(line: &str, ed_pk: &[u8], pq_pk: &[u8]) -> Result<(String, i64, String), &'static str> {
    let v: Value = serde_json::from_str(line.trim_end()).map_err(|_| "bad_line")?;
    let o = v.as_object().ok_or("bad_line")?;
    if o.len() != 6 || o.get("v") != Some(&json!(1)) { return Err("bad_line"); }
    let note = String::from_utf8(B64.decode(o.get("note").and_then(|x| x.as_str()).ok_or("bad_line")?).map_err(|_| "bad_line")?).map_err(|_| "bad_line")?;
    let ed = B64.decode(o.get("ed").and_then(|x| x.as_str()).ok_or("bad_line")?).map_err(|_| "bad_line")?;
    let pqs = B64.decode(o.get("pq").and_then(|x| x.as_str()).ok_or("bad_line")?).map_err(|_| "bad_line")?;
    let ed_ok = UnparsedPublicKey::new(&ED25519, ed_pk).verify(note.as_bytes(), &ed).is_ok();
    let pq_ok = pq::verify_ctx(pq_pk, note.as_bytes(), &pqs, CTX_HEAD);
    if !(ed_ok & pq_ok) { return Err("sig"); }
    let l: Vec<&str> = note.lines().collect();
    if l.len() != 5 || l[0] != "anexo-founder-bridge-head v1" { return Err("bad_note"); }
    let stream = l[1].strip_prefix("anexomail.founder.bridge/").ok_or("bad_note")?;
    let size: i64 = l[2].parse().map_err(|_| "bad_note")?;
    let root = B64.decode(l[3]).map_err(|_| "bad_note")?;
    if root.len() != 32 || size < 1 || !(stream == "glance" || stream == "escalate") { return Err("bad_note"); }
    Ok((stream.to_string(), size, hex(&root)))
}
/// The copy verifier: every line verifies and the tree size of one stream NEVER decreases (C2SP). Returns the number of lines.
pub fn verify_copy_text(text: &str, ed_pk: &[u8], pq_pk: &[u8]) -> Result<usize, String> {
    let (mut g, mut e, mut n) = (0i64, 0i64, 0usize);
    for (i, line) in text.lines().enumerate() {
        let (s, size, _) = verify_copy_line(line, ed_pk, pq_pk).map_err(|w| format!("line {} refused: {w}", i + 1))?;
        let last = if s == "glance" { &mut g } else { &mut e };
        if size < *last { return Err(format!("line {}: the {s} tree shrank ({size} < {})", i + 1, *last)); }
        *last = size; n += 1;
    }
    Ok(n)
}
/// Append one line and flush it to disk before anything is recorded (the file is the witness; the database only holds its SHA-256).
pub fn append_line(dir: &str, line: &str) -> Result<(), String> {
    let p = std::path::Path::new(dir).join("anexo-bridge-heads.log");
    let mut f = std::fs::OpenOptions::new().create(true).append(true).open(&p).map_err(|e| format!("copy file: {e}"))?;
    f.write_all(line.as_bytes()).map_err(|e| format!("copy file: {e}"))?;
    f.sync_all().map_err(|e| format!("copy file: {e}"))
}

// ---------------------------------------------------------------- F2-5: HTTP/3 ONLY client (quinn + h3), AES-256-GCM, X25519MLKEM768, host pinned, timeout, 8 KiB cap
pub struct Cfg { pub addr: String, pub host: String, pub path: String, pub esc_path: Option<String>, pub key_id: String, pub peer: Peer, pub dir: Option<String>, pub uid: String }
fn tls_client(roots: rustls::RootCertStore) -> Result<quinn::ClientConfig, String> {
    let mut p = rustls::crypto::ring::default_provider();
    p.cipher_suites = vec![rustls::crypto::ring::cipher_suite::TLS13_AES_256_GCM_SHA384, rustls::crypto::ring::cipher_suite::TLS13_AES_128_GCM_SHA256];   // AES-256-GCM first; AES-128 only because RFC 9001 needs it for the QUIC Initial
    p.kx_groups.insert(0, rustls_post_quantum::X25519MLKEM768);
    let mut cc = rustls::ClientConfig::builder_with_provider(Arc::new(p)).with_protocol_versions(&[&rustls::version::TLS13]).map_err(|e| e.to_string())?.with_root_certificates(roots).with_no_client_auth();
    cc.alpn_protocols = vec![b"h3".to_vec()];
    Ok(quinn::ClientConfig::new(Arc::new(quinn::crypto::rustls::QuicClientConfig::try_from(cc).map_err(|e| e.to_string())?)))
}
fn web_roots() -> rustls::RootCertStore { rustls::RootCertStore { roots: webpki_roots::TLS_SERVER_ROOTS.to_vec() } }
pub struct Raw { pub status: u16, pub digest: String, pub echo: String, pub si: String, pub sg: String, pub body: Vec<u8> }
async fn h3_post(cfg: &Cfg, path: &str, roots: rustls::RootCertStore, rq: &Req) -> Result<Raw, &'static str> {
    use bytes::Buf;
    let work = async {
        let addr = tokio::net::lookup_host(&cfg.addr).await.map_err(|_| "unreachable")?.next().ok_or("unreachable")?;
        let mut ep = quinn::Endpoint::client(if addr.is_ipv4() { "0.0.0.0:0" } else { "[::]:0" }.parse().unwrap()).map_err(|_| "unreachable")?;
        ep.set_default_client_config(tls_client(roots).map_err(|_| "tls")?);
        let conn = ep.connect(addr, &cfg.host).map_err(|_| "unreachable")?.await.map_err(|_| "unreachable")?;
        let (mut driver, mut send) = h3::client::new(h3_quinn::Connection::new(conn)).await.map_err(|_| "unreachable")?;
        tokio::spawn(async move { let _ = std::future::poll_fn(|cx| driver.poll_close(cx)).await; });
        let r = axum::http::Request::builder().method("POST").uri(format!("https://{}{}", cfg.host, path)).header("content-type", "application/json").header("content-digest", &rq.digest)
            .header("signature-input", &rq.siginput).header("signature", &rq.signature).body(()).map_err(|_| "bad_request")?;
        let mut s = send.send_request(r).await.map_err(|_| "unreachable")?;
        s.send_data(bytes::Bytes::from(rq.body.clone())).await.map_err(|_| "unreachable")?;
        s.finish().await.map_err(|_| "unreachable")?;
        let resp = s.recv_response().await.map_err(|_| "unreachable")?;
        let hv = |n: &str| resp.headers().get_all(n).iter().filter_map(|v| v.to_str().ok()).collect::<Vec<_>>().join(", ");
        let (digest, echo, si, sg) = (hv("content-digest"), hv("wimse-req-nonce"), hv("signature-input"), hv("signature"));
        let mut body = Vec::new();
        while let Some(mut b) = s.recv_data().await.map_err(|_| "unreachable")? { let n = b.remaining(); if body.len() + n > MAX_ANSWER { return Err("too_big"); } body.extend_from_slice(&b.copy_to_bytes(n)); }
        ep.close(0u32.into(), b"");
        Ok(Raw { status: resp.status().as_u16(), digest, echo, si, sg, body })
    };
    tokio::time::timeout(CALL_TIMEOUT, work).await.map_err(|_| "timeout")?
}

// ---------------------------------------------------------------- F2-4, F2-9, F2-10: one call, intent before, outcome after, pre-limit and single flight
fn window_ok(w: &Mutex<(i64, u32)>, now: i64) -> bool { let mut g = w.lock().unwrap_or_else(|e| e.into_inner()); if g.0 != now / 60 { *g = (now / 60, 0); } if g.1 >= MAX_PER_MIN { return false; } g.1 += 1; true }
static WINDOW: Mutex<(i64, u32)> = Mutex::new((0, 0));
static FLIGHT: tokio::sync::Mutex<Option<(Instant, Value)>> = tokio::sync::Mutex::const_new(None);
/// BL-29CC1-D5C closed-link probe (his 9 Dec 2026 word: both sides, one true understanding): while the other side answers that the link is OFF, this side does not knock again at every refresh.
/// It remembers the word for a short, growing wait (30 s, 60 s, then 120 s at most) and answers the page from that memory. The first good answer clears it. The other side counts such a knock as a closed try, never as a refusal.
static CLOSED: Mutex<(i64, u32)> = Mutex::new((0, 0));
pub const CLOSED_WAITS_S: [i64; 3] = [30, 60, 120];
/// The wait in seconds after the `level`-th closed answer in a row (level 0 is the first).
pub fn closed_wait_s(level: u32) -> i64 { CLOSED_WAITS_S[(level as usize).min(CLOSED_WAITS_S.len() - 1)] }
/// True while a remembered closed answer is still inside its wait: the call must NOT cross.
pub fn closed_hold(until: i64, now: i64) -> bool { until > now }
/// One closed answer: the next hold ends `closed_wait_s(level)` seconds from `now`, and the level grows by one.
pub fn closed_next(level: u32, now: i64) -> (i64, u32) { (now + closed_wait_s(level), level.saturating_add(1).min(8)) }
fn closed_held_now() -> bool { let g = CLOSED.lock().unwrap_or_else(|e| e.into_inner()); closed_hold(g.0, now_s()) }
fn closed_note(word: &str) { let mut g = CLOSED.lock().unwrap_or_else(|e| e.into_inner()); if word == "off" { *g = closed_next(g.1, now_s()); } else { *g = (0, 0); } }
static STATE: OnceLock<Option<(Cfg, Keys)>> = OnceLock::new();

/// The closed word of a refused status. glance keeps its F2 mapping; escalate maps the Desk door statuses (503 off, 403 key, 400 bad_input, 422 conflict, 409 replay, 429 rate, 408 stale).
fn status_word(purpose: &str, status: u16) -> &'static str {
    if purpose == "escalate" { match status { 503 | 404 | 426 => "off", 401 | 403 => "key", 409 => "replay", 429 => "rate", 408 | 425 => "stale", 400 => "bad_input", 422 => "conflict", _ => "failed" } }
    else { match status { 403 | 404 => "off", 401 => "key", 409 => "replay", 429 => "rate", 408 | 425 => "stale", _ => "failed" } }
}
fn outcome_word(why: &str) -> &'static str { match why { "off" => "refused_off", "key" => "refused_key", "stale" | "stale_answer" => "refused_stale", "rate" => "refused_rate", "replay" => "refused_replay", "purpose" => "refused_purpose", "timeout" => "timeout", _ => "failed" } }
/// Never throws a secret: closed words only. Returns the Desk counts (closed shape) or a closed word.
pub async fn glance_call(sb: &crate::data::Sb, cfg: &Cfg, k: &Keys, roots: rustls::RootCertStore) -> Result<Value, String> { cross(sb, cfg, k, roots, "glance", &cfg.path, None).await }
/// One crossing of the bridge for any purpose: intent first (E210), the hybrid request over HTTP/3, the answer verified (both Desk signatures + nonce echo), outcome after (E210).
async fn cross(sb: &crate::data::Sb, cfg: &Cfg, k: &Keys, roots: rustls::RootCertStore, purpose: &'static str, path: &str, body: Option<Vec<u8>>) -> Result<Value, String> {
    let now = now_s();
    if !window_ok(&WINDOW, now) { return Err("rate".into()); }
    let nonce = new_nonce();
    let rq = match body { Some(b) => build_request_with(k, &cfg.key_id, path, now, &nonce, b)?, None => build_request(k, &cfg.key_id, path, now, &nonce)? };
    let r = sb.rpc_msg("fbridge_intent", json!({"p_uid": cfg.uid, "p_purpose": purpose, "p_nonce_hash": bytea(&sha(nonce.as_bytes())), "p_key_id": cfg.key_id, "p_created": rfc3339(now), "p_sigbase_hash": bytea(&rq.base_hash), "p_req_sig_digest": bytea(&rq.sig_digest)})).await.map_err(|_| "db".to_string())?;
    if r["why"] != "ok" { return Err(r["why"].as_str().unwrap_or("db").to_string()); }
    let intent = r["intent_id"].as_i64().ok_or("db")?;
    let close = |o: &'static str, v: Option<&Verified>| { let (rd, eh, bh, sd) = v.map(|v| (Some(bytea(&v.resp_digest)), Some(bytea(&v.echo_hash)), Some(bytea(&v.base_hash)), Some(bytea(&v.sig_digest)))).unwrap_or((None, None, None, None));
        json!({"p_uid": cfg.uid, "p_intent": intent, "p_outcome": o, "p_resp_digest": rd, "p_echo_nonce_hash": eh, "p_resp_sigbase_hash": bh, "p_resp_sig_digest": sd, "p_ed_ok": v.is_some(), "p_pq_ok": v.is_some()}) };
    let res = match h3_post(cfg, path, roots, &rq).await {
        Err(w) => Err(w),
        Ok(raw) if raw.status != 200 => Err(status_word(purpose, raw.status)),
        Ok(raw) => verify_answer(&cfg.peer_ref(), now_s(), &nonce, &raw.digest, &raw.echo, &raw.si, &raw.sg, &raw.body),
    };
    match res {
        Ok(v) => { let _ = sb.rpc_msg("fbridge_outcome", close("ok", Some(&v))).await; Ok(v.body) }
        Err(w) => { let _ = sb.rpc_msg("fbridge_outcome", close(outcome_word(w), None)).await; Err(w.to_string()) }
    }
}
impl Cfg { fn peer_ref(&self) -> Peer { Peer { ed: self.peer.ed, pq: self.peer.pq.clone() } } }


// ---------------------------------------------------------------- BL-29CC1-F3: the SENDER of an escalation (outbox -> hybrid bridge -> case number)
const ESC_EVERY_S: u64 = 5;
const ESC_LEASE_S: i64 = 60;
/// F3-11: the circuit breaker (closed / open / half-open). 3 failures inside 30 s open it for 15 s, doubling up to 300 s; then ONE trial call is let through.
pub struct Breaker { fails: Vec<i64>, open_until: i64, open_s: i64, trial: bool }
impl Breaker {
    pub fn new() -> Self { Breaker { fails: Vec::new(), open_until: 0, open_s: 15, trial: false } }
    pub fn allow(&mut self, now: i64) -> bool {
        if self.open_until == 0 { return true; }                 // closed
        if now < self.open_until { return false; }               // open: fail at once
        if self.trial { return false; }                          // half-open: the one trial is already out
        self.trial = true; true                                  // half-open: let ONE trial through
    }
    pub fn record(&mut self, ok: bool, now: i64) {
        if ok { *self = Breaker::new(); return; }
        if self.trial { self.open_s = (self.open_s * 2).min(300); self.open_until = now + self.open_s; self.trial = false; return; }   // the trial failed: open again, longer
        self.fails.retain(|t| now - *t < 30); self.fails.push(now);
        if self.fails.len() >= 3 { self.open_until = now + self.open_s; self.fails.clear(); }
    }
}
/// F3-6: the words that say the BRIDGE ITSELF is unhealthy (they count for the breaker); off, key and the Desk's own refusals never do.
pub fn breaker_word(w: &str) -> bool { ["timeout", "unreachable", "tls", "failed", "sig", "echo", "shape", "digest", "too_big", "bad_answer", "stale_answer", "db"].contains(&w) }
/// F3-9: the closed shape of a good escalate answer, read only AFTER both Desk signatures and the nonce echo verified.
pub fn read_case(v: &Value) -> Result<(String, bool, i64, i64), &'static str> {
    let o = v.as_object().ok_or("shape")?;
    if o.len() > 8 || !o.keys().all(|k| ["why", "case_no", "duplicate", "priority", "target_minutes", "due_at", "nonce_echo"].contains(&k.as_str())) { return Err("shape"); }
    if o.get("why").and_then(|x| x.as_str()) != Some("ok") { return Err("shape"); }
    let c = o.get("case_no").and_then(|x| x.as_str()).filter(|c| (3..=40).contains(&c.len()) && c.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')).ok_or("shape")?;
    Ok((c.to_string(), o.get("duplicate").and_then(|x| x.as_bool()).ok_or("shape")?, o.get("target_minutes").and_then(|x| x.as_i64()).filter(|n| *n > 0).ok_or("shape")?, o.get("due_at").and_then(|x| x.as_i64()).filter(|n| *n > 0).ok_or("shape")?))
}
/// One round of the sender: claim ONE due row (lease), send it, record the closed result. Returns true when a row was handled.
pub async fn esc_round(sb: &crate::data::Sb, cfg: &Cfg, k: &Keys, br: &mut Breaker) -> Result<bool, String> {
    let Some(path) = cfg.esc_path.as_deref() else { return Ok(false); };
    if !br.allow(now_s()) { return Ok(false); }
    if sender_paused(sb).await { return Ok(false); }   // D4a-8: the persisted kill switch is asked BEFORE claiming, so no attempt is burnt while paused
    let c = sb.rpc_msg("fbridge_esc_claim", json!({"p_uid": cfg.uid, "p_lease_s": ESC_LEASE_S})).await.map_err(|_| "db".to_string())?;
    if c["why"] != "ok" { if br.trial { br.trial = false; } return Ok(false); }
    let s = |n: &str| c[n].as_str().unwrap_or("").to_string();
    let (oid, rid) = (c["outbox_id"].as_i64().ok_or("db")?, s("request_id"));
    let body = esc_body(k, &rid, &s("company"), &s("reason"), &s("priority"), &s("note"));   // the SAME request id on every retry; a fresh nonce and signature come from cross()
    let res = cross(sb, cfg, k, web_roots(), "escalate", path, Some(body)).await;
    let (word, case): (String, Option<(String, bool, i64, i64)>) = match res {
        Ok(v) => match read_case(&v) { Ok(x) => ("ok".into(), Some(x)), Err(w) => (w.into(), None) },
        Err(w) => (w, None),
    };
    br.record(case.is_some() || !breaker_word(&word), now_s());
    let (cn, dup, tm, due) = case.map(|(a, b, c, d)| (Some(a), Some(b), Some(c), Some(d))).unwrap_or((None, None, None, None));
    sb.rpc_msg("fbridge_esc_result", json!({"p_uid": cfg.uid, "p_outbox_id": oid, "p_word": word, "p_case_no": cn, "p_duplicate": dup, "p_target_minutes": tm, "p_due_at": due})).await.map_err(|_| "db".to_string())?;
    Ok(true)
}
async fn esc_worker(sb: crate::data::Sb, cfg: &'static Cfg, k: &'static Keys) {
    if cfg.esc_path.is_none() { eprintln!("founder: escalation sender OFF (FBRIDGE_ESC_PATH not set)"); return; }
    eprintln!("founder: escalation sender ON (every {ESC_EVERY_S} s, one call at a time, circuit breaker on)");
    let mut br = Breaker::new();
    let mut t = tokio::time::interval(Duration::from_secs(ESC_EVERY_S)); t.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    loop { t.tick().await; match esc_round(&sb, cfg, k, &mut br).await { Ok(true) => eprintln!("founder: escalation try recorded"), Err(e) => eprintln!("founder: escalation round: {e}"), _ => {} } }
}
/// F3-14: POST /founder/v1/command-center/escalate {request_id, company, reason, priority, note}: queued in the outbox at once (never waits for the Desk). Founder session + device token + signed write.
pub async fn escalate(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    const PATH: &str = "/founder/v1/command-center/escalate";
    let (uid, _e, _d) = match pk::ctx(&st, &h, PATH, &body, true).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if body.len() > 2048 { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let Ok(v) = serde_json::from_slice::<Value>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body"); };
    let Some(o) = v.as_object() else { return refuse(StatusCode::BAD_REQUEST, "bad_body"); };
    if o.len() != 5 || !o.values().all(|x| x.is_string()) { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let f = |n: &str| o.get(n).and_then(|x| x.as_str()).map(str::to_string);
    let (Some(rid), Some(co), Some(re), Some(pr), Some(no)) = (f("request_id"), f("company"), f("reason"), f("priority"), f("note")) else { return refuse(StatusCode::BAD_REQUEST, "bad_body"); };
    match sb.rpc_msg("fbridge_esc_queue", json!({"p_uid": uid, "p_request_id": rid, "p_company": co, "p_reason": re, "p_priority": pr, "p_note": no})).await {
        Ok(r) => { let w = r["why"].as_str().unwrap_or("db").to_string(); crate::signed(&st, json!({"why": w, "duplicate": r["duplicate"], "queued": r["why"] == "ok"})) }
        Err(_) => refuse(StatusCode::SERVICE_UNAVAILABLE, "database unavailable"),
    }
}
/// F3-15: POST /founder/v1/command-center/escalations {}: the state of the outbox (word, case number, target minutes, due time). The note is never returned.
pub async fn escalations(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    const PATH: &str = "/founder/v1/command-center/escalations";
    let (uid, _e, _d) = match pk::ctx(&st, &h, PATH, &body, false).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if !(body.is_empty() || &body[..] == b"{}") { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    match sb.rpc_msg("fbridge_esc_list", json!({"p_uid": uid, "p_limit": 50})).await {
        Ok(r) => crate::signed(&st, r),
        Err(_) => refuse(StatusCode::SERVICE_UNAVAILABLE, "database unavailable"),
    }
}

/// F4-2 (BL-29CC1-F4, SIDE: FOUNDER): POST /founder/v1/command-center/wire {}: the real state of the connection for the Command Center page (key registered, key check done, paused, key age, escalations waiting). Read only, founder session + device token, closed answer from E213 fbridge_wire_status; no seed, no key, no address.
pub async fn wire(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    const PATH: &str = "/founder/v1/command-center/wire";
    let (uid, _e, _d) = match pk::ctx(&st, &h, PATH, &body, false).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if !(body.is_empty() || &body[..] == b"{}") { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    match sb.rpc_msg("fbridge_wire_status", json!({"p_uid": uid})).await {
        Ok(r) => {
            let mut v = wire_shape(&r);
            // F4-OPEN-3 (F4-58): how many places hold the signed heads (E216), a closed shape; if the question fails the page is told so and says so (never a made up number)
            let p = sb.rpc_msg("fbridge_places_status", json!({"p_uid": uid})).await.map(|x| places_shape(&x)).unwrap_or_else(|_| json!({"why": "unavailable"}));
            if let Some(o) = v.as_object_mut() { o.insert("places".into(), p); }
            crate::signed(&st, v)
        }
        Err(_) => refuse(StatusCode::SERVICE_UNAVAILABLE, "database unavailable"),
    }
}
/// F4-2: only the closed keys of the wire status leave the server; anything else the database might add is dropped here.
pub fn wire_shape(r: &Value) -> Value {
    let word = |k: &str| r.get(k).and_then(|x| x.as_str()).filter(|s| s.len() <= 16 && s.bytes().all(|b| b.is_ascii_lowercase() || b == b'_')).map(|s| json!(s)).unwrap_or(Value::Null);
    let flag = |k: &str| json!(r.get(k).and_then(|x| x.as_bool()).unwrap_or(false));
    if r.get("why").and_then(|x| x.as_str()) != Some("ok") { return json!({"why": word("why")}); }
    json!({"why": "ok", "key_registered": flag("key_registered"), "ceremony_done": flag("ceremony_done"), "paused": r.get("paused").and_then(|x| x.as_bool()).unwrap_or(true), "key_level": word("key_level"), "escalations_waiting": r.get("escalations_waiting").and_then(|x| x.as_i64()).unwrap_or(0).clamp(0, 1_000_000)})
}

/// F4-58: only the closed numbers of the places status leave the server (E216 fbridge_places_status); every number is clamped, anything else the database might add is dropped.
pub fn places_shape(r: &Value) -> Value {
    if r.get("why").and_then(|x| x.as_str()) != Some("ok") { return json!({"why": "unavailable"}); }
    let n = |k: &str, hi: i64| json!(r.get(k).and_then(|x| x.as_i64()).unwrap_or(0).clamp(0, hi));
    json!({"why": "ok", "of": 2, "latest_kept": n("latest_kept", 2), "heads": n("heads", 100_000_000), "in_two_places": n("in_two_places", 100_000_000), "in_one_place": n("in_one_place", 100_000_000), "waiting_for_witness": n("waiting_for_witness", 100_000_000), "oldest_waiting_s": n("oldest_waiting_s", 31_536_000)})
}

// ---------------------------------------------------------------- F2-16: the head worker (OFF unless configured)
pub async fn head_round(sb: &crate::data::Sb, cfg: &Cfg, k: &Keys, dir: &str) -> Result<usize, String> {
    let _ = sb.rpc_msg("fbridge_close_stale", json!({"p_uid": cfg.uid})).await;
    let _ = sb.rpc_msg("fbridge_head_take", json!({})).await;
    let l = sb.rpc_msg("fbridge_head_list", json!({"p_uid": cfg.uid, "p_limit": 50})).await.map_err(|_| "db")?;
    let mut done = 0;
    for h in l["heads"].as_array().cloned().unwrap_or_default().iter().rev() {
        if h["attested"].as_bool() == Some(true) { continue; }   // an attested head whose copy is missing is only COUNTED by the gap door: its line cannot be re-made (ML-DSA is hedged)
        let (id, stream, size, root, at) = (h["id"].as_i64().ok_or("db")?, h["stream"].as_str().unwrap_or(""), h["size"].as_i64().unwrap_or(0), h["root"].as_str().unwrap_or(""), h["at"].as_i64().unwrap_or(0));
        let note = head_note(stream, size, root, at).map_err(|w| w.to_string())?;
        let s = sign_head(k, &note)?;
        let line = copy_line(id, &cfg.key_id, &note, &s);
        append_line(dir, &line)?;   // the file first, flushed
        let a = sb.rpc_msg("fbridge_head_attest", json!({"p_uid": cfg.uid, "p_head_id": id, "p_key_id": cfg.key_id, "p_ed_sig_digest": bytea(&sha(&s.ed)), "p_pq_sig_digest": bytea(&sha(&s.pq))})).await.map_err(|e| format!("db: head attest refused by the database ({})", e.0))?;
        if a["why"] != "ok" { continue; }
        let c = sb.rpc_msg("fbridge_head_copy_note", json!({"p_uid": cfg.uid, "p_head_id": id, "p_kind": "file", "p_line_sha256": bytea(&sha(line.as_bytes()))})).await.map_err(|_| "db")?;
        if c["why"] == "ok" { done += 1; }
    }
    // E218-12: every head that has no signature of its own is covered by the next signed head (RFC 9162 proof in SQL), oldest first, no limit-50 blind spot; harmless before E218 is installed
    let _ = sb.rpc_msg("fbridge_head_cover_run", json!({"p_uid": cfg.uid, "p_limit": 50})).await;
    Ok(done)
}
fn load() -> Option<Result<(Cfg, Keys), String>> {
    let e = |n: &str| std::env::var(n).ok().filter(|v| !v.trim().is_empty());
    let addr = e("FBRIDGE_ADDR")?;
    Some((|| {
        let seed = |n: &str| std::fs::read_to_string(e(n).ok_or(format!("{n} missing"))?).map_err(|_| format!("{n} unreadable"));
        let k = Keys::from_seeds(&seed("FBRIDGE_ED_SEED_FILE")?, &seed("FBRIDGE_PQ_SEED_FILE")?)?;
        let ped = B64.decode(e("FBRIDGE_PEER_ED").ok_or("FBRIDGE_PEER_ED missing")?).ok().and_then(|b| <[u8; 32]>::try_from(b).ok()).ok_or("FBRIDGE_PEER_ED must be 32 bytes base64")?;
        let ppq = B64.decode(e("FBRIDGE_PEER_PQ").ok_or("FBRIDGE_PEER_PQ missing")?).ok().filter(|b| b.len() == pq::PK_LEN).ok_or("FBRIDGE_PEER_PQ must be an ML-DSA-65 public key")?;
        let host = e("FBRIDGE_HOST").ok_or("FBRIDGE_HOST missing")?;
        let path = e("FBRIDGE_DOOR_PATH").filter(|p| p.starts_with('/') && p.len() < 100 && p.is_ascii()).ok_or("FBRIDGE_DOOR_PATH missing")?;
        Ok((Cfg { addr, host, path, esc_path: e("FBRIDGE_ESC_PATH").filter(|p| p.starts_with('/') && p.len() < 100 && p.is_ascii()), key_id: e("FBRIDGE_KEY_ID").ok_or("FBRIDGE_KEY_ID missing")?, peer: Peer { ed: ped, pq: ppq }, dir: e("FBRIDGE_HEAD_DIR"), uid: e("FBRIDGE_UID").ok_or("FBRIDGE_UID missing")? }, k))
    })())
}
pub async fn worker(st: S) {
    let Some(sb) = st.sb.clone() else { return; };
    let cell = STATE.get_or_init(|| match load() { None => { eprintln!("founder: bridge reader OFF (FBRIDGE_ADDR not set)"); None } Some(Err(e)) => { eprintln!("founder: bridge reader NOT started: {e}"); None } Some(Ok(x)) => Some(x) });
    let Some((cfg, k)) = cell else { return; };
    tokio::spawn(esc_worker(sb.clone(), cfg, k));   // F3: the escalation sender runs beside the head worker (OFF unless FBRIDGE_ESC_PATH is set)
    let Some(dir) = cfg.dir.clone() else { eprintln!("founder: bridge heads NOT copied (FBRIDGE_HEAD_DIR not set)"); return; };
    eprintln!("founder: bridge head worker ON (every {HEAD_EVERY_S} s, copy file in {dir})");
    let mut t = tokio::time::interval(Duration::from_secs(HEAD_EVERY_S)); t.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let wit = match crate::bridge_witness::load() { None => { eprintln!("founder: bridge witness OFF (FBRIDGE_WITNESS_DIR not set): heads stay in 1 of 2 places"); None } Some(Err(e)) => { eprintln!("founder: bridge witness NOT started: {e}"); None } Some(Ok(w)) => { eprintln!("founder: bridge witness ON (second place in {})", w.dir); Some(w) } };
    loop {
        t.tick().await;
        match head_round(&sb, cfg, k, &dir).await { Ok(n) if n > 0 => eprintln!("founder: bridge heads copied: {n}"), Err(e) => eprintln!("founder: bridge head round: {e}"), _ => {} }
        if let Some(w) = &wit {   // F4-OPEN-3: the second place, own keys, only after the first copy exists
            match crate::bridge_witness::witness_round(&sb, &cfg.uid, &dir, w, &k.ed_pk(), &k.pq_pk()).await { Ok(n) if n > 0 => eprintln!("founder: bridge heads witnessed: {n}"), Err(e) => eprintln!("founder: bridge witness round: {e}"), _ => {} }
        }
    }
}


// ---------------------------------------------------------------- BL-29CC1-F4 F4-OPEN-2 (SIDE: FOUNDER, 3 Dec 2026): the signed RECEIPT with an RFC 9162 inclusion proof (E215)
// Shape of RFC 9942 COSE Receipts / IETF SCITT: the signer states "this record is in my log" with the signed tree size and root plus the inclusion path, so the receipt verifies offline with only the public keys.
const RECEIPT_LABEL: &str = "anexo-founder-receipt v1";
/// F4-35: the receipt note is closed text of exactly 12 lines; nothing else is ever added.
pub struct ReceiptFields { pub request_id: String, pub case_no: String, pub payload_hex: String, pub target_minutes: i64, pub due_at: i64, pub sent_at: i64, pub leaf_hex: String, pub index: i64, pub size: i64, pub root_hex: String, pub signed_at: i64 }
fn is_hex32(h: &str) -> bool { h.len() == 64 && h.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase()) }
fn is_word(h: &str, lo: usize, hi: usize) -> bool { h.len() >= lo && h.len() <= hi && h.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-') }
pub fn receipt_note(f: &ReceiptFields) -> Result<String, &'static str> {
    if !is_word(&f.request_id, 16, 64) || !is_word(&f.case_no, 3, 40) || !is_hex32(&f.payload_hex) || !is_hex32(&f.leaf_hex) || !is_hex32(&f.root_hex) { return Err("bad_receipt"); }
    if f.target_minutes < 1 || f.due_at < 1 || f.sent_at < 1 || f.index < 0 || f.size < 1 || f.index >= f.size || f.signed_at < 1 { return Err("bad_receipt"); }
    let root = hex::decode(&f.root_hex).map_err(|_| "bad_receipt")?;
    Ok(format!("{RECEIPT_LABEL}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n", f.request_id, f.case_no, f.payload_hex, f.target_minutes, f.due_at, f.sent_at, f.leaf_hex, f.index, f.size, B64.encode(root), f.signed_at))
}
pub fn parse_receipt_note(note: &str) -> Result<ReceiptFields, &'static str> {
    let l: Vec<&str> = note.lines().collect();
    if l.len() != 12 || l[0] != RECEIPT_LABEL || !note.ends_with('\n') { return Err("bad_note"); }
    let n = |i: usize| l[i].parse::<i64>().map_err(|_| "bad_note");
    let root = B64.decode(l[10]).ok().filter(|r| r.len() == 32).ok_or("bad_note")?;
    let f = ReceiptFields { request_id: l[1].into(), case_no: l[2].into(), payload_hex: l[3].into(), target_minutes: n(4)?, due_at: n(5)?, sent_at: n(6)?, leaf_hex: l[7].into(), index: n(8)?, size: n(9)?, root_hex: hex(&root), signed_at: n(11)? };
    if receipt_note(&f)? != note { return Err("bad_note"); }   // the note must be exactly the canonical text, byte for byte
    Ok(f)
}
/// F4-36: BOTH signatures over the same note; Ed25519 and ML-DSA-65 under the receipt context.
pub fn sign_receipt(k: &Keys, note: &str) -> Result<HeadSig, String> { Ok(HeadSig { ed: k.ed.sign(note.as_bytes()).as_ref().to_vec(), pq: k.pq.sign_ctx(note.as_bytes(), CTX_RECEIPT)? }) }
/// F4-37: RFC 9162 section 2.1.3.2, step for step. `leaf` is the SQL row hash, the tree leaf is SHA-256(0x00 || leaf). Returns the recomputed root.
pub fn merkle_root_from_proof(leaf: &[u8; 32], index: u64, size: u64, proof: &[[u8; 32]]) -> Option<[u8; 32]> {
    if size < 1 || index >= size { return None; }
    let (mut fnn, mut snn) = (index, size - 1);
    let mut r: [u8; 32] = { let mut h = Sha256::new(); h.update([0u8]); h.update(leaf); h.finalize().into() };
    for p in proof {
        if snn == 0 { return None; }
        let node = |a: &[u8], b: &[u8]| -> [u8; 32] { let mut h = Sha256::new(); h.update([1u8]); h.update(a); h.update(b); h.finalize().into() };
        if fnn & 1 == 1 || fnn == snn {
            r = node(p, &r);
            if fnn & 1 == 0 { while fnn & 1 == 0 && fnn != 0 { fnn >>= 1; snn >>= 1; } }
        } else { r = node(&r, p); }
        fnn >>= 1; snn >>= 1;
    }
    if snn == 0 { Some(r) } else { None }
}
fn hex32(h: &str) -> Option<[u8; 32]> { hex::decode(h).ok().and_then(|b| <[u8; 32]>::try_from(b).ok()) }
/// The receipt FILE a founder saves: closed keys only.
pub fn receipt_file(note: &str, s: &HeadSig, proof: &[String]) -> Value { json!({"v": 1, "note": B64.encode(note), "ed": B64.encode(&s.ed), "pq": B64.encode(&s.pq), "proof": proof}) }
/// F4-38: the OFFLINE verifier. Accepts a receipt only if both signatures verify AND the inclusion path recomputes the signed root AND the note is canonical. Returns the verified fields.
pub fn verify_receipt_text(text: &str, ed_pk: &[u8], pq_pk: &[u8]) -> Result<ReceiptFields, &'static str> {
    let v: Value = serde_json::from_str(text.trim_end()).map_err(|_| "bad_file")?;
    let o = v.as_object().ok_or("bad_file")?;
    if o.len() != 5 || o.get("v") != Some(&json!(1)) { return Err("bad_file"); }
    let b = |n: &str| o.get(n).and_then(|x| x.as_str()).and_then(|x| B64.decode(x).ok()).ok_or("bad_file");
    let note = String::from_utf8(b("note")?).map_err(|_| "bad_file")?;
    let (ed, pqs) = (b("ed")?, b("pq")?);
    let ed_ok = UnparsedPublicKey::new(&ED25519, ed_pk).verify(note.as_bytes(), &ed).is_ok();
    let pq_ok = pq::verify_ctx(pq_pk, note.as_bytes(), &pqs, CTX_RECEIPT);
    if !(ed_ok & pq_ok) { return Err("sig"); }   // both are always evaluated, both must pass (LAMPS composite rule)
    let f = parse_receipt_note(&note)?;
    let arr = o.get("proof").and_then(|x| x.as_array()).filter(|a| a.len() <= 40).ok_or("bad_file")?;
    let mut path: Vec<[u8; 32]> = Vec::new();
    for e in arr { path.push(hex32(e.as_str().ok_or("bad_file")?).ok_or("bad_file")?); }
    let leaf = hex32(&f.leaf_hex).ok_or("bad_note")?; let root = hex32(&f.root_hex).ok_or("bad_note")?;
    if merkle_root_from_proof(&leaf, f.index as u64, f.size as u64, &path) != Some(root) { return Err("proof"); }
    Ok(f)
}
fn receipt_shape_in(r: &Value) -> Option<ReceiptFields> {
    let s = |k: &str| r.get(k).and_then(|x| x.as_str()).map(str::to_string);
    let i = |k: &str| r.get(k).and_then(|x| x.as_i64());
    Some(ReceiptFields { request_id: s("request_id")?, case_no: s("case_no")?, payload_hex: s("payload_sha256")?, target_minutes: i("target_minutes")?, due_at: i("due_at")?, sent_at: i("sent_at")?, leaf_hex: s("leaf")?, index: i("index")?, size: i("size")?, root_hex: s("root")?, signed_at: now_s() })
}
/// F4-39: POST /founder/v1/command-center/receipt {request_id}: founder session + device token, one-key closed body. The receipt is signed by BOTH founder bridge keys; the answer to the browser goes through the hybrid envelope (kernel verified).
pub async fn receipt(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    const PATH: &str = "/founder/v1/command-center/receipt";
    let (uid, _e, _d) = match pk::ctx(&st, &h, PATH, &body, false).await { Ok(x) => x, Err(r) => return r };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if body.len() > 256 { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let Ok(v) = serde_json::from_slice::<Value>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body"); };
    let Some(rid) = v.as_object().filter(|o| o.len() == 1).and_then(|o| o.get("request_id")).and_then(|x| x.as_str()).filter(|r| is_word(r, 16, 64)) else { return refuse(StatusCode::BAD_REQUEST, "bad_body"); };
    let Some((cfg, k)) = STATE.get().and_then(|s| s.as_ref()) else { return crate::signed(&st, json!({"why": "off"})); };
    let word = |w: &str| crate::signed(&st, json!({"why": if ["not_delivered", "no_such_request", "no_such_tree", "proof_failed", "not_founder", "bad_input"].contains(&w) { w } else { "failed" }}));
    let p = match sb.rpc_msg("fbridge_receipt_proof", json!({"p_uid": uid, "p_request_id": rid})).await { Ok(p) => p, Err(_) => return refuse(StatusCode::SERVICE_UNAVAILABLE, "database unavailable") };
    if p["why"] != "ok" { return word(p["why"].as_str().unwrap_or("failed")); }
    let Some(f) = receipt_shape_in(&p) else { return word("failed"); };
    let (Ok(note), Some(rid_n)) = (receipt_note(&f), p["receipt_id"].as_i64()) else { return word("failed"); };
    let Ok(sig) = sign_receipt(k, &note) else { return word("failed"); };
    let proof: Vec<String> = p["proof"].as_array().map(|a| a.iter().filter_map(|x| x.as_str().map(str::to_string)).collect()).unwrap_or_default();
    let file = receipt_file(&note, &sig, &proof);
    let (Some(root), true) = (hex32(&f.root_hex), verify_receipt_text(&file.to_string(), &k.ed_pk(), &k.pq_pk()).is_ok()) else { return word("failed"); };   // never hand out what our own verifier would refuse
    let _ = sb.rpc_msg("fbridge_receipt_attest", json!({"p_uid": uid, "p_receipt_id": rid_n, "p_size": f.size, "p_root": bytea(&root), "p_key_id": cfg.key_id, "p_ed_sig_digest": bytea(&sha(&sig.ed)), "p_pq_sig_digest": bytea(&sha(&sig.pq))})).await;
    crate::signed(&st, json!({"why": "ok", "case_no": f.case_no, "tree_size": f.size, "file_name": format!("receipt-{}.json", f.case_no), "receipt": file, "keys": {"ed_pk": B64.encode(k.ed_pk()), "pq_pk": B64.encode(k.pq_pk()), "fingerprint": hex(k.fingerprint())}}))   // F4-44: the kernel in the browser checks the file itself with these keys
}
/// F4-40: `anexomail-founder bridge-receipt-verify <file>`: offline check with the founder public keys (from the seed files); prints the verified fields.
pub fn receipt_verify_cli(path: &str) -> Result<String, String> {
    let e = |n: &str| std::env::var(n).ok().and_then(|p| std::fs::read_to_string(p).ok()).ok_or(format!("{n} unreadable"));
    let k = Keys::from_seeds(&e("FBRIDGE_ED_SEED_FILE")?, &e("FBRIDGE_PQ_SEED_FILE")?)?;
    let text = std::fs::read_to_string(path).map_err(|_| "file unreadable".to_string())?;
    let f = verify_receipt_text(&text, &k.ed_pk(), &k.pq_pk()).map_err(|w| format!("receipt REFUSED: {w}"))?;
    Ok(format!("receipt OK: case {} request {} index {} of {} root {}", f.case_no, f.request_id, f.index, f.size, f.root_hex))
}

// ---------------------------------------------------------------- F2-19, F2-20: the founder door that makes the Command Center feel built in (one way, founder session + device token, signed answer)
/// POST /founder/v1/command-center/glance {}: the Desk counts, fetched over the hybrid bridge, cached 15 s, single flight. The Desk never calls this side.
pub async fn glance(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    const PATH: &str = "/founder/v1/command-center/glance";
    if let Err(r) = pk::ctx(&st, &h, PATH, &body, false).await { return r; }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    if !(body.is_empty() || &body[..] == b"{}") { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let Some((cfg, k)) = STATE.get().and_then(|s| s.as_ref()) else { return crate::signed(&st, json!({"why": "off"})); };
    let mut g = FLIGHT.lock().await;   // single flight: one call at a time, the rest wait and share the answer
    if let Some((t, v)) = g.as_ref() { if t.elapsed().as_secs() < CACHE_S { return crate::signed(&st, json!({"why": "ok", "counts": v, "cached": true})); } }
    if closed_held_now() { return crate::signed(&st, json!({"why": "off"})); }   // closed-link probe: the link was just answered OFF, so no call crosses until the short wait ends
    match glance_call(&sb, cfg, k, web_roots()).await {
        Ok(v) => { closed_note("ok"); *g = Some((Instant::now(), v.clone())); crate::signed(&st, json!({"why": "ok", "counts": v, "cached": false})) }
        Err(w) => { closed_note(w.as_str()); crate::signed(&st, json!({"why": if ["off", "key", "stale", "rate", "replay", "purpose", "timeout", "unreachable", "sig", "echo", "shape", "digest", "too_big", "bad_answer", "stale_answer", "tls", "failed"].contains(&w.as_str()) { w.as_str() } else { "failed" }})) }
    }
}

/// F2-3: `anexomail-founder bridge-keys`: public keys + fingerprint (hex) for the two registrations. A seed is never printed.
pub fn print_keys() -> Result<String, String> {
    let e = |n: &str| std::env::var(n).ok().and_then(|p| std::fs::read_to_string(p).ok()).ok_or(format!("{n} unreadable"));
    let k = Keys::from_seeds(&e("FBRIDGE_ED_SEED_FILE")?, &e("FBRIDGE_PQ_SEED_FILE")?)?;
    Ok(format!("fingerprint: {}\npk_ed: {}\npk_pq_sha256: {}", hex(k.fingerprint()), B64.encode(k.ed_pk()), hex(sha(&k.pq_pk()))))
}

// ---------------------------------------------------------------- F2-17: installer self-test (`anexomail-founder bridge-selftest`), no network, no database
pub fn selftest() -> Result<String, String> {
    let k = Keys::from_seeds(&hex([5u8; 32]), &hex([6u8; 32]))?;
    let n = new_nonce(); let now = now_s();
    let rq = build_request(&k, "selftest-key", "/p", now, &n)?;
    if rq.body.len() > 8192 || rq.nonce.len() != 32 { return Err("request shape".into()); }
    let note = head_note("glance", 3, &hex(&[7u8; 32]), now).map_err(|e| e.to_string())?;
    let line = copy_line(1, "selftest-key", &note, &sign_head(&k, &note)?);
    verify_copy_text(&line, &k.ed_pk(), &k.pq_pk())?;
    receipt_selftest(&k, now)?;   // F4-40: a receipt is signed with both keys and verified offline
    crate::bridge_witness::selftest(&k)?;   // F4-OPEN-3: a witness cosigns a head and a bigger head only with a valid consistency proof
    Ok(format!("bridge-selftest OK: hybrid request signed, head copy line verified, receipt verified, fingerprint {}", &hex(&k.fingerprint())[..16]))
}

fn receipt_selftest(k: &Keys, now: i64) -> Result<(), String> {
    let leaves: Vec<[u8; 32]> = (0u8..5).map(|i| sha(&[i])).collect();
    let (root, path) = { let (r, p) = test_tree(&leaves, 3); (r, p) };
    let f = ReceiptFields { request_id: "req_selftest_000001".into(), case_no: "CASE-1".into(), payload_hex: hex(&sha(b"p")), target_minutes: 60, due_at: now + 3600, sent_at: now, leaf_hex: hex(&leaves[3]), index: 3, size: 5, root_hex: hex(&root), signed_at: now };
    let note = receipt_note(&f).map_err(|e| e.to_string())?;
    let file = receipt_file(&note, &sign_receipt(k, &note)?, &path.iter().map(|p| hex(p)).collect::<Vec<_>>());
    verify_receipt_text(&file.to_string(), &k.ed_pk(), &k.pq_pk()).map_err(|e| format!("receipt selftest: {e}"))?;
    Ok(())
}
/// RFC 9162 MTH and PATH over a small leaf list (used by the selftest and the tests only; the database builds the real tree).
fn test_tree(leaves: &[[u8; 32]], m: usize) -> ([u8; 32], Vec<[u8; 32]>) {
    fn mth(l: &[[u8; 32]]) -> [u8; 32] { match l.len() { 0 => sha(b""), 1 => { let mut h = Sha256::new(); h.update([0u8]); h.update(l[0]); h.finalize().into() } n => { let mut k = 1; while k * 2 < n { k *= 2; } let mut h = Sha256::new(); h.update([1u8]); h.update(mth(&l[..k])); h.update(mth(&l[k..])); h.finalize().into() } } }
    fn path(m: usize, l: &[[u8; 32]]) -> Vec<[u8; 32]> { let n = l.len(); if n <= 1 { return vec![]; } let mut k = 1; while k * 2 < n { k *= 2; } if m < k { let mut p = path(m, &l[..k]); p.push(mth(&l[k..])); p } else { let mut p = path(m - k, &l[k..]); p.push(mth(&l[..k])); p } }
    (mth(leaves), path(m, leaves))
}

// ---------------------------------------------------------------- BL-29CC1-D4a (SIDE: FOUNDER, 2 Dec 2026): the founder half of the live wire (E213)
static PAUSED: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);
/// D4a-9: the founder panic lock stops the sender at once in memory and writes the word `panic` into the persisted, hash-chained pause ledger (E213 fbridge_pause_set).
pub fn pause_sender() {
    PAUSED.store(true, std::sync::atomic::Ordering::SeqCst);
    let (Some(sb), Ok(uid)) = (crate::data::Sb::from_env(), std::env::var("FBRIDGE_UID")) else { return; };
    tokio::spawn(async move { let _ = sb.rpc_msg("fbridge_pause_set", json!({"p_uid": uid, "p_paused": true, "p_reason": "panic"})).await; });
}
/// D4a-8: true when the memory flag is set or the database says paused; a database that cannot answer also stops the sender (fail closed).
async fn sender_paused(sb: &crate::data::Sb) -> bool {
    if PAUSED.load(std::sync::atomic::Ordering::SeqCst) { return true; }
    match sb.rpc_msg("fbridge_pause_state", json!({})).await { Ok(v) => v["paused"].as_bool().unwrap_or(true), Err(_) => true }
}
pub fn pause_word_ok(paused: bool, reason: &str) -> bool { ["panic", "owner", "resume"].contains(&reason) && paused == (reason != "resume") }
/// D4a-2: a fingerprint in groups of four, so the founder can read it aloud and compare it out of band.
pub fn group4(h: &str) -> String { h.as_bytes().chunks(4).map(|c| String::from_utf8_lossy(c).into_owned()).collect::<Vec<_>>().join(" ") }
fn load_keys() -> Result<Keys, String> {
    let e = |n: &str| std::env::var(n).ok().and_then(|p| std::fs::read_to_string(p).ok()).ok_or(format!("{n} unreadable"));
    Keys::from_seeds(&e("FBRIDGE_ED_SEED_FILE")?, &e("FBRIDGE_PQ_SEED_FILE")?)
}
/// D4a-2: `anexomail-founder bridge-ceremony`: the two fingerprints (Ed25519 half, ML-DSA-65 half) and the composite one, in groups of four. No seed is printed.
pub fn print_ceremony() -> Result<String, String> { ceremony_text(&load_keys()?) }
pub fn ceremony_text(k: &Keys) -> Result<String, String> {
    Ok(format!("KEY CEREMONY (compare these with the Desk side, out of band, every group):\ned25519    : {}\nml-dsa-65   : {}\ncomposite   : {}", group4(&hex(sha(&k.ed_pk()))), group4(&hex(sha(&k.pq_pk()))), group4(&hex(k.fingerprint()))))
}
/// D4a-3: `anexomail-founder bridge-register`: registers the founder hybrid key (both fingerprints) through E210 fbridge_key_register. Refuses when a seed is missing; never switches the wire on.
pub async fn register_key() -> Result<String, String> {
    let k = load_keys()?;
    let (Some(sb), Ok(uid), Ok(kid)) = (crate::data::Sb::from_env(), std::env::var("FBRIDGE_UID"), std::env::var("FBRIDGE_KEY_ID")) else { return Err("database, FBRIDGE_UID or FBRIDGE_KEY_ID missing".into()); };
    let r = sb.rpc_msg("fbridge_key_register", json!({"p_uid": uid, "p_key_id": kid, "p_fp_ed25519": bytea(&sha(&k.ed_pk())), "p_fp_mldsa65": bytea(&sha(&k.pq_pk()))})).await.map_err(|_| "db".to_string())?;
    Ok(format!("bridge-register: {}", r["why"].as_str().unwrap_or("unknown")))
}
/// D4a-4: `anexomail-founder bridge-confirm <peer fingerprint hex>`: records that the founder compared the fingerprints out of band (E213 fbridge_ceremony_record).
pub async fn confirm_ceremony(peer_hex: &str) -> Result<String, String> {
    let k = load_keys()?; let peer = hex::decode(peer_hex.trim().replace(' ', "")).ok().filter(|b| b.len() == 32).ok_or("peer fingerprint must be 64 hex characters")?;
    let (Some(sb), Ok(uid), Ok(kid)) = (crate::data::Sb::from_env(), std::env::var("FBRIDGE_UID"), std::env::var("FBRIDGE_KEY_ID")) else { return Err("database, FBRIDGE_UID or FBRIDGE_KEY_ID missing".into()); };
    let r = sb.rpc_msg("fbridge_ceremony_record", json!({"p_uid": uid, "p_key_id": kid, "p_own_fp": bytea(&k.fingerprint()), "p_peer_fp": bytea(&peer)})).await.map_err(|_| "db".to_string())?;
    Ok(format!("bridge-confirm: {}", r["why"].as_str().unwrap_or("unknown")))
}

#[cfg(test)]
mod tests {
    use super::*;
    fn keys() -> Keys { Keys::from_seeds(&hex([5u8; 32]), &hex([6u8; 32])).unwrap() }
    /// The Desk side re-made for the test: signs an answer exactly like the Desk door does (labels rbed / rbpq, same RCOV, same contexts).
    fn desk_answer(nonce: &str, created: i64, body: &[u8], tweak: u8) -> (Peer, String, String, String, Vec<u8>) {
        let ed = Ed25519KeyPair::from_seed_unchecked(&[7u8; 32]).unwrap();
        let pqs = PqSigner::from_seed_hex(&hex([9u8; 32])).unwrap();
        let digest = content_digest(body);
        let pe = format!("{RCOV};created={created};expires={};tag=\"{RTAG}\";alg=\"ed25519\";keyid=\"desk-ed\"", created + 60);
        let pp = format!("{RCOV};created={created};expires={};tag=\"{RTAG}\";alg=\"ml-dsa-65\";keyid=\"desk-pq\"", created + 60);
        let mut se = ed.sign(resp_base(&digest, nonce, &pe).as_bytes()).as_ref().to_vec();
        let mut sp = pqs.sign_ctx(resp_base(&digest, nonce, &pp).as_bytes(), CTX_RESP).unwrap();
        if tweak == 1 { se[0] ^= 1; } if tweak == 2 { sp[0] ^= 1; }
        let mut pk_ed = [0u8; 32]; pk_ed.copy_from_slice(ed.public_key().as_ref());
        (Peer { ed: pk_ed, pq: pqs.public_bytes().to_vec() }, digest, format!("rbed={pe}, rbpq={pp}"), format!("rbed=:{}:, rbpq=:{}:", B64.encode(&se), B64.encode(&sp)), body.to_vec())
    }
    const NOW: i64 = 1_800_000_000;
    const N: &str = "0123456789abcdef0123456789abcdef";
    fn body() -> Vec<u8> { json!({"nonce_echo": N, "open_alerts": 2, "services_down": 0}).to_string().into_bytes() }
    #[test] fn the_request_is_signed_twice_over_the_same_components() {
        let k = keys(); let r = build_request(&k, "kid-1", "/some/door", NOW, N).unwrap();
        let (a, b) = r.siginput.split_once(", ").unwrap(); let (sa, sb_) = r.signature.split_once(", ").unwrap();
        assert!(a.starts_with("bed=(\"@method\" \"@path\" \"content-type\" \"content-digest\");created=") && b.starts_with("bpq=(\"@method\""));
        assert!(a.contains("alg=\"ed25519\"") && b.contains("alg=\"ml-dsa-65\"") && a.contains(&format!("nonce=\"{N}\"")) && a.contains("tag=\"anexo-founder-bridge\""));
        let pe = a.strip_prefix("bed=").unwrap(); let pp = b.strip_prefix("bpq=").unwrap();
        let se = B64.decode(sa.strip_prefix("bed=:").unwrap().strip_suffix(':').unwrap()).unwrap(); let sp = B64.decode(sb_.strip_prefix("bpq=:").unwrap().strip_suffix(':').unwrap()).unwrap();
        assert!(UnparsedPublicKey::new(&ED25519, k.ed_pk()).verify(req_base("/some/door", &r.digest, pe).as_bytes(), &se).is_ok());
        assert!(pq::verify_ctx(&k.pq_pk(), req_base("/some/door", &r.digest, pp).as_bytes(), &sp, CTX_REQ));
        assert!(!pq::verify_ctx(&k.pq_pk(), req_base("/some/door", &r.digest, pp).as_bytes(), &sp, CTX_RESP), "another context never verifies");
        assert_eq!(r.digest, content_digest(&r.body)); assert!(r.body.len() < 8192);
        let v: Value = serde_json::from_slice(&r.body).unwrap(); assert_eq!(v.as_object().unwrap().len(), 3);
    }
    #[test] fn nonces_are_128_bit_and_never_repeat() { let (a, b) = (new_nonce(), new_nonce()); assert_eq!(a.len(), 32); assert!(a.bytes().all(|c| c.is_ascii_hexdigit())); assert_ne!(a, b); }
    #[test] fn the_fingerprint_covers_both_keys_and_is_domain_separated() { let (e, p) = (vec![1u8; 32], vec![2u8; 1952]); let f = fingerprint(&e, &p); assert_ne!(f, fingerprint(&e, &vec![3u8; 1952])); assert_ne!(f, fingerprint(&[9u8; 32], &p)); let mut h = Sha256::new(); h.update(&e); h.update(&p); assert_ne!(f, <[u8; 32]>::from(h.finalize())); }
    #[test] fn a_good_answer_passes_both_signatures_and_the_echo() { let b = body(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0); let v = verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).unwrap(); assert_eq!(v.body["open_alerts"], 2); }
    #[test] fn ed25519_alone_is_not_enough() { let b = body(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 2); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("sig")); }
    #[test] fn ml_dsa_alone_is_not_enough() { let b = body(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 1); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("sig")); }
    #[test] fn another_desk_key_is_refused() { let b = body(); let (mut peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0); peer.ed[0] ^= 1; assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("sig")); }
    #[test] fn a_wrong_nonce_echo_header_or_body_is_refused() {
        let b = body(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0);
        assert_eq!(verify_answer(&peer, NOW, N, &d, "ffffffffffffffffffffffffffffffff", &si, &sg, &bd).err(), Some("echo"));
        let other = json!({"nonce_echo": "ffffffffffffffffffffffffffffffff", "open_alerts": 0}).to_string().into_bytes(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &other, 0);
        assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("echo"));
    }
    #[test] fn a_changed_body_breaks_the_digest() { let b = body(); let (peer, d, si, sg, mut bd) = desk_answer(N, NOW, &b, 0); bd.push(b' '); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("digest")); }
    #[test] fn stale_and_future_answers_are_refused() { let b = body(); let (peer, d, si, sg, bd) = desk_answer(N, NOW - 100, &b, 0); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("stale_answer")); let (peer, d, si, sg, bd) = desk_answer(N, NOW + 30, &b, 0); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("stale_answer")); }
    #[test] fn an_oversized_answer_is_refused_before_any_crypto() { let (peer, d, si, sg, _) = desk_answer(N, NOW, &body(), 0); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &vec![b'a'; MAX_ANSWER + 1]).err(), Some("too_big")); }
    /// LIVE WIRE: the exact answer the Command Center really sends (three small maps) is accepted and flattened; a map under any other name, a deeper map,
    /// a negative or fractional number, a long word or a bad inner name is refused.
    #[test] fn the_real_counts_answer_with_three_small_maps_is_accepted_and_flattened() {
        let real = json!({"why": "ok", "alerts_open": {"high": 1, "low": 2}, "cases_open": {"billing": "<3", "support": 9}, "escalations_24h": {}, "nonce_echo": N});
        let b = real.to_string().into_bytes(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0);
        let v = verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).unwrap().body;
        assert_eq!(v, json!({"why": "ok", "alerts_open_high": 1, "alerts_open_low": 2, "cases_open_billing": "<3", "cases_open_support": 9, "escalations_24h": 0, "nonce_echo": N}));
        for bad in [json!({"nonce_echo": N, "cases_open": {"a": {"b": 1}}}), json!({"nonce_echo": N, "cases_open": {"a": -1}}), json!({"nonce_echo": N, "cases_open": {"a": 1.5}}), json!({"nonce_echo": N, "cases_open": {"Bad-Key": 1}}),
                    json!({"nonce_echo": N, "cases_open": {"a": "much too long"}}), json!({"nonce_echo": N, "cases_open": {"a": true}}), json!({"nonce_echo": N, "other_name": {"a": 1}})] {
            let b = bad.to_string().into_bytes(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("shape"), "{bad}");
        }
    }
    #[test] fn the_answer_shape_is_closed() {
        for bad in [json!({"nonce_echo": N, "x": {"a": 1}}), json!({"nonce_echo": N, "Bad-Key": 1}), json!({"nonce_echo": N, "x": [1]}), json!({"nonce_echo": N, "s": "a".repeat(70)})] {
            let b = bad.to_string().into_bytes(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0); assert_eq!(verify_answer(&peer, NOW, N, &d, N, &si, &sg, &bd).err(), Some("shape"), "{bad}");
        }
    }
    #[test] fn one_signature_or_swapped_labels_are_refused() { let b = body(); let (peer, d, si, sg, bd) = desk_answer(N, NOW, &b, 0); let (e, _) = sg.split_once(", ").unwrap(); assert!(verify_answer(&peer, NOW, N, &d, N, &si, e, &bd).is_err()); let swapped = si.replacen("rbed=", "rbxx=", 1); assert!(verify_answer(&peer, NOW, N, &d, N, &swapped, &sg, &bd).is_err()); }
    #[test] fn f4_58_the_places_answer_is_closed_and_clamped() {
        let r = places_shape(&json!({"why": "ok", "of": 9, "latest_kept": 7, "heads": 5, "in_two_places": 3, "in_one_place": 2, "waiting_for_witness": 2, "oldest_waiting_s": 12, "secret": "x", "key": "y"}));
        assert_eq!(r, json!({"why": "ok", "of": 2, "latest_kept": 2, "heads": 5, "in_two_places": 3, "in_one_place": 2, "waiting_for_witness": 2, "oldest_waiting_s": 12}));
        assert_eq!(places_shape(&json!({"why": "not_founder"})), json!({"why": "unavailable"}));
        assert_eq!(places_shape(&json!({"why": "ok", "heads": -4}))["heads"], json!(0));
    }
    #[test] fn the_head_note_is_closed_and_roundtrips_with_both_signatures() {
        let k = keys(); let note = head_note("glance", 7, &hex(&[3u8; 32]), NOW).unwrap(); assert_eq!(note.lines().count(), 5);
        let s = sign_head(&k, &note).unwrap(); let line = copy_line(4, "kid", &note, &s);
        assert_eq!(verify_copy_line(&line, &k.ed_pk(), &k.pq_pk()).unwrap(), ("glance".to_string(), 7, hex(&[3u8; 32])));
        assert!(head_note("other", 7, &hex(&[3u8; 32]), NOW).is_err() && head_note("glance", 0, &hex(&[3u8; 32]), NOW).is_err() && head_note("glance", 1, "abcd", NOW).is_err());
    }
    #[test] fn a_copy_line_with_one_bad_signature_or_a_changed_note_is_refused() {
        let k = keys(); let note = head_note("glance", 7, &hex(&[3u8; 32]), NOW).unwrap(); let mut s = sign_head(&k, &note).unwrap();
        let good = copy_line(1, "kid", &note, &s); s.pq[0] ^= 1; assert_eq!(verify_copy_line(&copy_line(1, "kid", &note, &s), &k.ed_pk(), &k.pq_pk()).err(), Some("sig"));
        let mut s2 = sign_head(&k, &note).unwrap(); s2.ed[0] ^= 1; assert_eq!(verify_copy_line(&copy_line(1, "kid", &note, &s2), &k.ed_pk(), &k.pq_pk()).err(), Some("sig"));
        let other = head_note("glance", 8, &hex(&[3u8; 32]), NOW).unwrap(); let s3 = sign_head(&k, &note).unwrap(); assert_eq!(verify_copy_line(&copy_line(1, "kid", &other, &s3), &k.ed_pk(), &k.pq_pk()).err(), Some("sig"));
        assert_eq!(verify_copy_line(&good, &[0u8; 32], &k.pq_pk()).err(), Some("sig"));
    }
    #[test] fn the_wire_door_lets_only_the_closed_keys_out_and_a_missing_pause_means_paused() {
        let r = json!({"why": "ok", "key_registered": true, "key_id": "secret-key-id", "ceremony_done": false, "paused": null, "key_level": "amber", "escalations_waiting": 3, "seed": "x"});
        let o = wire_shape(&r); let m = o.as_object().unwrap();
        assert_eq!(m.len(), 6); assert!(!m.contains_key("key_id") && !m.contains_key("seed"));
        assert_eq!(o["paused"], json!(true)); assert_eq!(o["key_level"], json!("amber")); assert_eq!(o["escalations_waiting"], json!(3));
        assert_eq!(wire_shape(&json!({"why": "not_founder", "x": 1})), json!({"why": "not_founder"}));
        assert_eq!(wire_shape(&json!({"why": "ok", "key_level": "A B"}))["key_level"], Value::Null);
    }
    #[test] fn the_copy_file_verifier_refuses_a_shrinking_tree_and_counts_good_lines() {
        let k = keys(); let mk = |stream: &str, size: i64| { let n = head_note(stream, size, &hex(&[size as u8; 32]), NOW).unwrap(); copy_line(size, "kid", &n, &sign_head(&k, &n).unwrap()) };
        let ok = format!("{}{}{}", mk("glance", 2), mk("escalate", 1), mk("glance", 5)); assert_eq!(verify_copy_text(&ok, &k.ed_pk(), &k.pq_pk()).unwrap(), 3);
        let bad = format!("{}{}", mk("glance", 5), mk("glance", 3)); assert!(verify_copy_text(&bad, &k.ed_pk(), &k.pq_pk()).unwrap_err().contains("shrank"));
        assert!(verify_copy_text("not json\n", &k.ed_pk(), &k.pq_pk()).is_err());
    }
    #[test] fn the_copy_file_is_append_only_and_flushed() {
        let d = std::env::temp_dir().join(format!("fbr-{}", new_nonce())); std::fs::create_dir_all(&d).unwrap(); let ds = d.to_str().unwrap();
        append_line(ds, "one\n").unwrap(); append_line(ds, "two\n").unwrap(); assert_eq!(std::fs::read_to_string(d.join("anexo-bridge-heads.log")).unwrap(), "one\ntwo\n");
        assert!(append_line("/nonexistent-dir-zz", "x\n").is_err()); let _ = std::fs::remove_dir_all(d);
    }
    #[test] fn the_pre_limit_stops_after_30_a_minute() { let w = Mutex::new((0, 0)); let mut n = 0; for _ in 0..80 { if window_ok(&w, 6_000_000_000) { n += 1; } } assert_eq!(n, MAX_PER_MIN); assert!(window_ok(&w, 6_000_000_061)); }
    #[test] fn outcome_words_are_the_closed_e210_words() { for w in ["off", "key", "stale", "rate", "replay", "purpose", "timeout", "sig", "echo", "x"] { assert!(["refused_off", "refused_key", "refused_stale", "refused_rate", "refused_replay", "refused_purpose", "timeout", "failed"].contains(&outcome_word(w))); } }
    #[test] fn rfc3339_is_the_real_utc_time() { assert_eq!(rfc3339(0), "1970-01-01T00:00:00Z"); assert_eq!(rfc3339(1_800_000_000), "2027-01-15T08:00:00Z"); }
    // ---- BL-29CC1-F4 F4-OPEN-2: the receipt
    fn rfields(index: i64, size: i64, root: &[u8; 32], leaf: &[u8; 32]) -> ReceiptFields { ReceiptFields { request_id: "req_test_0000000001".into(), case_no: "CASE-42".into(), payload_hex: hex(&sha(b"payload")), target_minutes: 60, due_at: NOW + 3600, sent_at: NOW, leaf_hex: hex(leaf), index, size, root_hex: hex(root), signed_at: NOW } }
    fn made(k: &Keys, m: usize, n: usize) -> (String, Vec<[u8; 32]>) { let l: Vec<[u8; 32]> = (0..n).map(|i| sha(&[i as u8, 9])).collect(); let (root, path) = test_tree(&l, m); let f = rfields(m as i64, n as i64, &root, &l[m]); let note = receipt_note(&f).unwrap(); (receipt_file(&note, &sign_receipt(k, &note).unwrap(), &path.iter().map(|p| hex(p)).collect::<Vec<_>>()).to_string(), l) }
    #[test] fn the_rfc_9162_verifier_accepts_every_leaf_of_every_small_tree_and_refuses_a_wrong_one() {
        for n in 1usize..=17 { let l: Vec<[u8; 32]> = (0..n).map(|i| sha(&[i as u8])).collect(); for m in 0..n { let (root, path) = test_tree(&l, m); assert_eq!(merkle_root_from_proof(&l[m], m as u64, n as u64, &path), Some(root), "n={n} m={m}"); assert_ne!(merkle_root_from_proof(&sha(b"x"), m as u64, n as u64, &path), Some(root)); if n > 1 { assert_ne!(merkle_root_from_proof(&l[m], ((m + 1) % n) as u64, n as u64, &path), Some(root)); } } }
        assert_eq!(merkle_root_from_proof(&sha(b"a"), 1, 1, &[]), None);
    }
    #[test] fn a_good_receipt_verifies_offline_with_both_signatures_and_the_path() { let k = keys(); let (file, _) = made(&k, 3, 5); let f = verify_receipt_text(&file, &k.ed_pk(), &k.pq_pk()).unwrap(); assert_eq!((f.case_no.as_str(), f.index, f.size), ("CASE-42", 3, 5)); }
    #[test] fn a_receipt_with_one_bad_signature_is_refused() {
        let k = keys(); let (file, _) = made(&k, 2, 4); let mut v: Value = serde_json::from_str(&file).unwrap();
        for half in ["ed", "pq"] { let mut w = v.clone(); let mut b = B64.decode(w[half].as_str().unwrap()).unwrap(); b[0] ^= 1; w[half] = json!(B64.encode(b)); assert_eq!(verify_receipt_text(&w.to_string(), &k.ed_pk(), &k.pq_pk()).err(), Some("sig")); }
        v["note"] = json!(B64.encode("anexo-founder-receipt v1\nx\n")); assert!(verify_receipt_text(&v.to_string(), &k.ed_pk(), &k.pq_pk()).is_err());
        assert_eq!(verify_receipt_text(&file, &[0u8; 32], &k.pq_pk()).err(), Some("sig"));
    }
    #[test] fn a_receipt_signed_for_a_head_or_a_request_never_passes_as_a_receipt() {
        let k = keys(); let (file, _) = made(&k, 1, 3); let mut v: Value = serde_json::from_str(&file).unwrap(); let note = String::from_utf8(B64.decode(v["note"].as_str().unwrap()).unwrap()).unwrap();
        let wrong = k.pq.sign_ctx(note.as_bytes(), CTX_HEAD).unwrap(); v["pq"] = json!(B64.encode(wrong)); assert_eq!(verify_receipt_text(&v.to_string(), &k.ed_pk(), &k.pq_pk()).err(), Some("sig"));
    }
    #[test] fn a_changed_path_or_a_changed_note_field_is_refused() {
        let k = keys(); let (file, _) = made(&k, 2, 6); let mut v: Value = serde_json::from_str(&file).unwrap();
        let mut w = v.clone(); w["proof"][0] = json!(hex(&[1u8; 32])); assert_eq!(verify_receipt_text(&w.to_string(), &k.ed_pk(), &k.pq_pk()).err(), Some("proof"));
        let mut w = v.clone(); let arr = w["proof"].as_array_mut().unwrap(); arr.pop(); assert_eq!(verify_receipt_text(&w.to_string(), &k.ed_pk(), &k.pq_pk()).err(), Some("proof"));
        v["extra"] = json!(1); assert_eq!(verify_receipt_text(&v.to_string(), &k.ed_pk(), &k.pq_pk()).err(), Some("bad_file"));
    }
    #[test] fn the_receipt_note_is_closed_canonical_and_refuses_bad_fields() {
        let (root, leaf) = (sha(b"r"), sha(b"l")); let f = rfields(0, 1, &root, &leaf); let note = receipt_note(&f).unwrap(); assert_eq!(note.lines().count(), 12); assert!(parse_receipt_note(&note).is_ok());
        assert!(parse_receipt_note(&format!("{note}extra\n")).is_err() && parse_receipt_note(note.trim_end()).is_err());
        let mut b = rfields(0, 1, &root, &leaf); b.case_no = "a b".into(); assert!(receipt_note(&b).is_err());
        let mut b = rfields(1, 1, &root, &leaf); b.index = 1; assert!(receipt_note(&b).is_err());
        let mut b = rfields(0, 1, &root, &leaf); b.root_hex = "AB".repeat(32); assert!(receipt_note(&b).is_err());
    }
    #[test] fn the_receipt_door_input_and_selftest_are_closed() { let k = keys(); receipt_selftest(&k, NOW).unwrap(); let p = include_str!("bridge_reader.rs").split("#[cfg(test)]").next().unwrap(); assert!(p.contains("o.len() == 1") && p.contains("never hand out what our own verifier would refuse")); }
    #[test] fn the_installer_selftest_passes() { assert!(selftest().unwrap().starts_with("bridge-selftest OK")); }
    // BL-29CC1-D5C closed-link probe: no knock while the wait runs, a growing wait, the first good answer clears it
    #[test] fn closed_waits_grow_and_stop_at_two_minutes() { assert_eq!(closed_wait_s(0), 30); assert_eq!(closed_wait_s(1), 60); assert_eq!(closed_wait_s(2), 120); assert_eq!(closed_wait_s(7), 120); assert_eq!(closed_wait_s(u32::MAX), 120); }
    #[test] fn a_closed_answer_holds_the_next_call_until_the_wait_ends() { let (until, lvl) = closed_next(0, 1000); assert_eq!((until, lvl), (1030, 1)); assert!(closed_hold(until, 1000) && closed_hold(until, 1029)); assert!(!closed_hold(until, 1030) && !closed_hold(until, 5000)); let (u2, l2) = closed_next(lvl, 1030); assert_eq!((u2, l2), (1090, 2)); }
    #[test] fn nothing_held_before_the_first_closed_answer_and_the_level_is_capped() { assert!(!closed_hold(0, now_s())); let mut l = 0; for _ in 0..50 { l = closed_next(l, 10).1; } assert_eq!(l, 8); }
    #[test] fn only_the_closed_word_starts_a_wait_and_the_glance_door_wires_it() { let p = include_str!("bridge_reader.rs").split("#[cfg(test)]").next().unwrap(); assert!(p.contains("if word == \"off\" { *g = closed_next(g.1, now_s()); } else { *g = (0, 0); }") && p.contains("if closed_held_now() { return crate::signed(&st, json!({\"why\": \"off\"})); }") && p.contains("Ok(v) => { closed_note(\"ok\");")); }
    #[test] fn this_source_never_names_the_desk_door_its_tables_or_its_cookie() { let s = include_str!("bridge_reader.rs"); let p = s.split("#[cfg(test)]").next().unwrap(); for banned in [["/desk", "/v"].concat(), ["fad", "m_"].concat(), ["anexo.desk", ".session"].concat()] { assert!(!p.contains(banned.as_str()), "{banned}"); } }
    #[test] fn the_client_is_http3_only_with_the_post_quantum_group_and_no_older_protocol() { let p = include_str!("bridge_reader.rs").split("#[cfg(test)]").next().unwrap(); assert!(p.contains("alpn_protocols = vec![b\"h3\"") && p.contains("X25519MLKEM768") && p.contains("TLS13_AES_256_GCM_SHA384")); assert!(!p.contains("http2") && !p.contains("reqwest") && !p.contains("hyper") && !p.contains(["w", "ss://"].concat().as_str())); }
    // F2-18 GOLDEN VECTORS: made ONCE by the Desk's own code (sign_answer with its seeds), embedded as DATA; the founder reader must accept it. The founder request of the same day was accepted by the Desk's own parse + verify (his Desk tree, tested 1 Dec 2026 23:5x).
    const GOLD_NOW: i64 = 1_800_000_000;
    const GOLD_PEER_ED: &str = "0EqyMnQrtKs6E2i9RhXk5tAiSrcaAWuvhSCjMsl3hzc=";
    const GOLD_PEER_PQ: &str = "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";
    const GOLD_DIGEST: &str = "sha-256=:WZR+h44y+fMc8Wz+xy4c5K3PZaCyMEQntfKasJ7W1SA=:";
    const GOLD_SI: &str = "rbed=(\"@status\" \"content-type\" \"content-digest\" \"wimse-req-nonce\");created=1800000000;expires=1800000060;tag=\"anexo-desk-bridge\";alg=\"ed25519\";keyid=\"10ba682c8ad13513\", rbpq=(\"@status\" \"content-type\" \"content-digest\" \"wimse-req-nonce\");created=1800000000;expires=1800000060;tag=\"anexo-desk-bridge\";alg=\"ml-dsa-65\";keyid=\"c1f4a9647ca87f13\"";
    const GOLD_SG: &str = "rbed=:wHe8UUwCafaYYESZmmQJdJt9qNmFkE0tmLY+o+GC8+pSFFxH6ijPYPXDZV91rfPR7S5Y90BBMW5Yy0XKrI7VBQ==:, rbpq=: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:";
    const GOLD_BODY: &str = "{\"nonce_echo\":\"0123456789abcdef0123456789abcdef\",\"open_alerts\":2,\"services_down\":0}";
    fn gold_peer() -> Peer { Peer { ed: <[u8; 32]>::try_from(B64.decode(GOLD_PEER_ED).unwrap()).unwrap(), pq: B64.decode(GOLD_PEER_PQ).unwrap() } }
    #[test] fn the_answer_made_by_the_real_desk_code_is_accepted() {
        let v = verify_answer(&gold_peer(), GOLD_NOW, N, GOLD_DIGEST, N, GOLD_SI, GOLD_SG, GOLD_BODY.as_bytes()).unwrap();
        assert_eq!(v.body["open_alerts"], 2);
        assert_eq!(verify_answer(&gold_peer(), GOLD_NOW, N, GOLD_DIGEST, "ffffffffffffffffffffffffffffffff", GOLD_SI, GOLD_SG, GOLD_BODY.as_bytes()).err(), Some("echo"));
        assert_eq!(verify_answer(&gold_peer(), GOLD_NOW + 500, N, GOLD_DIGEST, N, GOLD_SI, GOLD_SG, GOLD_BODY.as_bytes()).err(), Some("stale_answer"));
    }

    // ---- BL-29CC1-F3 ----
    #[test] fn the_escalate_body_is_exactly_the_eight_closed_keys() { let k = Keys::from_seeds(&hex([5u8; 32]), &hex([6u8; 32])).unwrap(); let v: Value = serde_json::from_slice(&esc_body(&k, "req0123456789abcdef", "company-1", "other", "normal", "")).unwrap(); let o = v.as_object().unwrap(); assert_eq!(o.len(), 8); for key in ["purpose", "pk_ed", "pk_pq", "request_id", "company", "reason", "priority", "note"] { assert!(o.contains_key(key), "{key}"); } assert_eq!(o["purpose"], "escalate"); }
    #[test] fn a_retry_keeps_the_request_id_but_gets_a_fresh_nonce_and_signature() {
        let k = Keys::from_seeds(&hex([5u8; 32]), &hex([6u8; 32])).unwrap(); let now = now_s();
        let (n1, n2) = (new_nonce(), new_nonce()); assert_ne!(n1, n2); assert!(n1.len() >= 24);   // 128 bit, WIMSE draft 08 asks for at least 64
        let b = esc_body(&k, "req0123456789abcdef", "company-1", "other", "normal", "");
        let (r1, r2) = (build_request_with(&k, "kid-1", "/p", now, &n1, b.clone()).unwrap(), build_request_with(&k, "kid-1", "/p", now, &n2, b.clone()).unwrap());
        assert_eq!(r1.body, r2.body); assert_ne!(r1.signature, r2.signature); assert_ne!(r1.siginput, r2.siginput);
    }
    #[test] fn the_request_carries_both_signature_labels_over_the_escalate_body() { let k = Keys::from_seeds(&hex([5u8; 32]), &hex([6u8; 32])).unwrap(); let r = build_request_with(&k, "kid-1", "/p", now_s(), &new_nonce(), esc_body(&k, "req0123456789abcdef", "company-1", "other", "normal", "")).unwrap(); assert!(r.siginput.starts_with("bed=") && r.siginput.contains(", bpq=") && r.signature.starts_with("bed=:") && r.signature.contains(", bpq=:")); }
    #[test] fn the_breaker_opens_after_three_failures_then_lets_one_trial_through() {
        let mut b = Breaker::new(); assert!(b.allow(100));
        b.record(false, 100); b.record(false, 101); assert!(b.allow(102)); b.record(false, 102);
        assert!(!b.allow(103)); assert!(!b.allow(116));                 // open 15 s
        assert!(b.allow(118)); assert!(!b.allow(118));                  // half-open: ONE trial only
        b.record(false, 118); assert!(!b.allow(130));                   // the trial failed: open again, longer (30 s)
        assert!(b.allow(149)); b.record(true, 149); assert!(b.allow(150)); assert_eq!(b.open_until, 0);   // the trial worked: closed
    }
    #[test] fn old_failures_do_not_count_for_the_breaker() { let mut b = Breaker::new(); b.record(false, 100); b.record(false, 110); b.record(false, 140); assert!(b.allow(141)); }
    #[test] fn off_and_the_desk_own_refusals_never_trip_the_breaker() { for w in ["off", "key", "bad_input", "conflict", "purpose", "rate", "replay", "stale", "no_principal"] { assert!(!breaker_word(w), "{w}"); } for w in ["timeout", "unreachable", "tls", "sig", "echo", "shape"] { assert!(breaker_word(w), "{w}"); } }
    #[test] fn a_good_answer_is_read_and_a_bad_shape_is_refused() {
        let ok = json!({"why": "ok", "case_no": "CASE-0001", "duplicate": false, "priority": "urgent", "target_minutes": 15, "due_at": 1_800_000_900_i64, "nonce_echo": "x"});
        assert_eq!(read_case(&ok).unwrap(), ("CASE-0001".to_string(), false, 15, 1_800_000_900));
        let mut extra = ok.clone(); extra["secret"] = json!(1); assert!(read_case(&extra).is_err());
        let mut bad = ok.clone(); bad["case_no"] = json!("a b"); assert!(read_case(&bad).is_err());
        let mut zero = ok.clone(); zero["target_minutes"] = json!(0); assert!(read_case(&zero).is_err());
        assert!(read_case(&json!({"why": "off"})).is_err());
    }
    #[test] fn the_request_goes_to_the_path_it_was_signed_for() { let s = include_str!("bridge_reader.rs"); let a = s.find("async fn h3_post").unwrap(); let b = s[a..].find("let work").unwrap(); assert!(s[a..a + b].contains("path: &str")); assert!(!s[a + b..a + b + 1200].contains("cfg.host, cfg.path")); }
    #[test] fn escalate_statuses_map_to_the_closed_words() { for (s, w) in [(503, "off"), (404, "off"), (426, "off"), (403, "key"), (401, "key"), (409, "replay"), (429, "rate"), (408, "stale"), (400, "bad_input"), (422, "conflict"), (502, "failed")] { assert_eq!(status_word("escalate", s), w); } assert_eq!(status_word("glance", 403), "off"); }

    // ---- BL-29CC1-D4a tests
    fn repo_file(rel: &str) -> Option<String> { let mut d = std::env::current_dir().ok()?; for _ in 0..5 { let p = d.join(rel); if p.exists() { return std::fs::read_to_string(p).ok(); } if !d.pop() { break; } } None }
    #[test] fn d4a_fingerprint_is_shown_in_groups_of_four() { assert_eq!(group4("0123456789abcdef"), "0123 4567 89ab cdef"); assert_eq!(group4(&hex([0xabu8; 32])).split(' ').count(), 16); }
    #[test] fn d4a_ceremony_never_shows_a_seed() {
        let (sa, sp) = (hex([0x11u8; 32]), hex([0x22u8; 32]));
        let out = ceremony_text(&Keys::from_seeds(&sa, &sp).unwrap()).unwrap();
        assert!(!out.contains(&sa) && !out.contains(&sp) && out.contains("composite"));
        assert_eq!(out.lines().count(), 4);
    }
    #[test] fn d4a_pause_flag_and_words() {
        assert!(pause_word_ok(true, "panic") && pause_word_ok(true, "owner") && pause_word_ok(false, "resume"));
        assert!(!pause_word_ok(false, "panic") && !pause_word_ok(true, "resume") && !pause_word_ok(true, "bogus"));
    }
    #[test] fn d4a_the_door_path_of_the_desk_is_never_named_here() {
        // D4a-15: the D4a code carries NO door path literal at all; every path of the other side comes from the config (FBRIDGE_DOOR_PATH, FBRIDGE_ESC_PATH)
        let s = include_str!("bridge_reader.rs"); let start = s.find("BL-29CC1-D4a (SIDE: FOUNDER, 2 Dec 2026): the founder half").unwrap(); let end = s[start..].find("#[cfg(test)]").unwrap();
        let part = &s[start..start + end]; assert!(!part.contains("\"/"), "a path literal in the D4a code");
    }
    #[test] fn d4a_adds_no_screen() {
        let s = include_str!("bridge_reader.rs"); let start = s.find("BL-29CC1-D4a (SIDE: FOUNDER, 2 Dec 2026): the founder half").unwrap(); let end = s[start..].find("#[cfg(test)]").unwrap();
        let part = &s[start..start + end]; for bad in [".tsx", "<div", "Router", "spa/"] { assert!(!part.contains(bad), "{bad}"); }
    }
    /// D4a-16: no founder screen source calls a D4a door (the Bridge screen is phase F4, his demo first).
    #[test] fn d4a_no_founder_screen_calls_a_wire_door() {
        let mut d = std::env::current_dir().unwrap(); let mut root = None;
        for _ in 0..5 { if d.join("founder-web/src").is_dir() { root = Some(d.join("founder-web/src")); break; } if !d.pop() { break; } }
        let Some(r) = root else { return; };
        fn walk(p: &std::path::Path, hits: &mut Vec<String>) { if let Ok(rd) = std::fs::read_dir(p) { for e in rd.flatten() { let q = e.path(); if q.is_dir() { walk(&q, hits); } else if q.extension().map_or(false, |x| x == "ts" || x == "tsx") { let t = std::fs::read_to_string(&q).unwrap_or_default(); for w in ["fbridge_pause", "fbridge_wire_status", "fbridge_ceremony", "fbridge_key_age"] { if t.contains(w) { hits.push(format!("{} {w}", q.display())); } } } } } }
        let mut hits = Vec::new(); walk(&r, &mut hits); assert!(hits.is_empty(), "{hits:?}");
    }
    #[test] fn d4a_contract_carries_rule52_combo_and_the_wired_test_line() {
        let Some(c) = repo_file("docs/claude/tech-contracts/CURRENT.md") else { return; };
        assert!(c.contains("BL-29CC1-D4a FOUNDER CONTRACT") && c.contains("RULE 52 COMBO: S=yes M=N/A L=yes") && c.contains("WIRED TEST: BL-29CC1-D4a"));
    }
    #[test] fn d4a_blueprint_and_working_now_carry_d4a() {
        let Some(b) = repo_file("docs/claude/BLUEPRINT-ABC-01NOV.md") else { return; }; assert!(b.contains("BL-29CC1-D4a") && b.contains("WEB SEARCH RESULT"));
        if let Some(w) = repo_file("docs/claude/WORKING-NOW.md") { assert!(w.contains("BL-29CC1-D4a")); }
    }
    /// F4-43: writes the golden receipt the KERNEL test verifies (web-wasm/tests/f4_receipt_golden.json) when F4_GOLDEN_OUT is set; always checks itself.
    #[test] fn f4_43_golden_receipt_for_the_kernel() {
        let k = Keys::from_seeds(&"0b".repeat(32), &"0c".repeat(32)).unwrap();
        let (file, _) = made(&k, 3, 5);
        verify_receipt_text(&file, &k.ed_pk(), &k.pq_pk()).unwrap();
        let g = json!({"file": file, "ed_pk": B64.encode(k.ed_pk()), "pq_pk": B64.encode(k.pq_pk()), "case_no": "CASE-42", "made_by": "server/founder/src/bridge_reader.rs f4_43_golden_receipt_for_the_kernel"});
        if let Ok(out) = std::env::var("F4_GOLDEN_OUT") { std::fs::write(out, serde_json::to_string_pretty(&g).unwrap()).unwrap(); }
        assert_eq!(g["file"].as_str().unwrap(), file);
    }
}
