// ANEXOMAIL RESOLUTION HUB name_log.rs (BL-29CC1-D5C part 3f, 9 Dec 2026): the HEAD SIGNER and the AS-OF / INCLUSION DOORS of the name history (SQL AD75). Rust + Tokio + Axum, Desk only (no founder or awam code, no new crate).
// SQL side is AD75: the database keeps the append-only, hash-chained name history (valid time + recorded time), the RFC 9162 tree over its event hashes, chained tree heads, the hybrid attestation table and the receipt table.
// What SQL can NOT do is checked here: PostgreSQL (with pgcrypto) has no ML-DSA code, so the signature work lives in Rust (fips204 for ML-DSA-65 FIPS 204, ed25519-dalek for Ed25519, both already in the Desk build).
// Three jobs, all Rule 52 HYBRID (Ed25519 AND ML-DSA-65, both or nothing, composite name id-MLDSA65-Ed25519-SHA512 as in the bridge):
//   1) `anexomail-desk name-log-sign` (timer, every 10 minutes): every head that has no attestation gets ONE hybrid signature over the same text (C2SP checkpoint shape: origin, size, base64 root, plus the head hash as an extension line);
//      then every attestation made with THIS key is verified again from the stored bytes (both halves are always evaluated) and ONE receipt is written (fadm_name_head_verify_put); a rejected half is tamper evidence, the audit turns red (signature_rejected);
//      then the self-audit runs (fadm_photo_names_audit: one ledger line per change). A missing post-quantum key means NOTHING is signed (never a classical-only head). An attestation of a key this process does not hold is counted and left alone (never judged).
//   2) POST /desk/v1/photo/asof {name, valid, known?}: who held this name at a past valid time (as known at a past recorded time): one / none / ambiguous; only for an active staff member (the database says no = 403).
//   3) POST /desk/v1/photo/inclusion {owner}: the RFC 9162 inclusion proof of one person in the picture list (index, size, root, leaf, path) for the kernel and for an outside monitor.
// The two doors sit behind the same sealed router as every Desk door (Rule 52: kernel MAC, RFC 9421 hybrid signature, RFC 9530 digest, hmac-sha512 only on /desk/v1/photo/*, HTTP/3 only) + a live Desk session + DBSC; the app role has no table right, only the SECURITY DEFINER doors of AD75.
// HONEST LIMIT: the receipts are written by the same Desk process that signs; an outside monitor that re-checks the signed heads with the public keys is the next hardening step (the public keys are served by /desk/v1/key).
use crate::bridge::owner;
use crate::door::{lit, rows};
use crate::{pq, sign};
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use base64::{engine::general_purpose::STANDARD as B64, Engine};
use ed25519_dalek::{Signature, VerifyingKey};
use serde::Deserialize;
use serde_json::Value;

/// The log name inside every signed head text (C2SP checkpoint origin line).
pub const ORIGIN: &str = "commandcenteros.anexomail.com/names";
/// FIPS 204 context of the name-log signatures: a signature made for another purpose never verifies here, and this one never verifies elsewhere.
pub const CTX: &[u8] = b"anexo-desk-namelog-v1";
/// The receipt writer id (SQL: verifier text, 3..64 characters of letters, digits and _ . : -).
const VERIFIER: &str = "desk-rust";

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store"), (header::HeaderName::from_static("x-content-type-options"), "nosniff")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
fn uuid_ok(s: &str) -> bool { s.len() == 36 && s.bytes().all(|b| b.is_ascii_hexdigit() || b == b'-') }
fn lower_hex(s: &str, n: usize) -> bool { s.len() == n && s.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f')) }

// ------------------------------------------------------------------ the signed text and the two signatures

/// The exact text both signatures cover: the three C2SP checkpoint lines (origin, tree size, base64 root) and the chained head hash as an extension line, so a signature can never be moved to another head.
pub fn head_base(size: i64, root_hex: &str, hash_hex: &str) -> Result<String, &'static str> {
    if size < 1 { return Err("size"); }
    if !lower_hex(root_hex, 64) { return Err("root"); }
    if !lower_hex(hash_hex, 64) { return Err("hash"); }
    let root = sign::unhex(root_hex).ok_or("root")?;
    Ok(format!("{ORIGIN}\n{size}\n{}\n{hash_hex}\n", B64.encode(root)))
}
/// The key id stored with an attestation: both key ids, so a rotated key is told apart (SQL: 8..64 characters of letters, digits and _ . : -).
pub fn key_id(ed: &sign::Signer, pqs: &pq::PqSigner) -> String { format!("ed:{}.pq:{}", ed.kid(), pqs.kid()) }
/// Both signatures over the same text: Ed25519 (64 bytes) and ML-DSA-65 (3309 bytes, FIPS 204, hedged, own context).
pub fn sign_head(ed: &sign::Signer, pqs: &pq::PqSigner, base: &str) -> Result<(Vec<u8>, Vec<u8>), String> {
    let e = sign::unhex(&ed.sign_raw(base.as_bytes())).filter(|b| b.len() == 64).ok_or("ERROR: Ed25519 signing failed")?;
    let p = pqs.sign_ctx(base.as_bytes(), CTX).map_err(|e| format!("ERROR: ML-DSA signing failed: {e}"))?;
    if p.len() != pq::SIG_LEN { return Err("ERROR: ML-DSA signature has the wrong length".into()); }
    Ok((e, p))
}
/// Both halves are ALWAYS evaluated (no early exit): (ed_ok, pq_ok). Anything malformed is false, never a panic.
pub fn verify_head(ed_pub_hex: &str, pq_pub: &[u8], base: &str, ed_sig: &[u8], pq_sig: &[u8]) -> (bool, bool) {
    let ed_ok = sign::unhex(ed_pub_hex).and_then(|b| <[u8; 32]>::try_from(b).ok()).and_then(|b| VerifyingKey::from_bytes(&b).ok())
        .zip(Signature::from_slice(ed_sig).ok()).is_some_and(|(k, s)| k.verify_strict(base.as_bytes(), &s).is_ok());
    let pq_ok = pq::verify_ctx(pq_pub, base.as_bytes(), pq_sig, CTX);
    (ed_ok, pq_ok)
}

// ------------------------------------------------------------------ the job

#[derive(Debug, Default, PartialEq)]
pub struct Summary { pub signed: usize, pub already: usize, pub verified: usize, pub rejected: usize, pub foreign: usize, pub sql_verified: usize, pub sql_rejected: usize, pub audit: String }

fn jstr<'a>(v: &'a Value, k: &str) -> Result<&'a str, String> { v.get(k).and_then(Value::as_str).ok_or_else(|| format!("ERROR: the work list has no {k}")) }
fn jint(v: &Value, k: &str) -> Result<i64, String> { v.get(k).and_then(Value::as_i64).ok_or_else(|| format!("ERROR: the work list has no {k}")) }
async fn one(c: &tokio_postgres::Client, q: &str) -> Result<Value, String> {
    let m = c.simple_query(q).await.map_err(|e| format!("ERROR: database: {e}"))?;
    let t = m.iter().find_map(|m| if let tokio_postgres::SimpleQueryMessage::Row(r) = m { r.get(0).map(str::to_string) } else { None }).ok_or("ERROR: the database answered nothing")?;
    serde_json::from_str(&t).map_err(|e| format!("ERROR: the database answer is not JSON: {e}"))
}

/// One pass: sign what is unsigned, verify what is unverified (own key only), run the self-audit. Err("TAMPER: ...") never happens here: a rejected half is WRITTEN as a receipt and shown in the summary (the audit turns red); Err("ERROR: ...") = could not do the job.
pub async fn run(c: &tokio_postgres::Client, ed: &sign::Signer, pqs: &pq::PqSigner) -> Result<Summary, String> {
    let mut s = Summary::default();
    let key = key_id(ed, pqs);
    // 1) sign every head that has no attestation
    let pend = one(c, "select desk.fadm_name_head_pending()::text").await?;
    for h in pend.get("to_sign").and_then(Value::as_array).ok_or("ERROR: the work list has no to_sign")? {
        let (id, size, root, hash) = (jint(h, "id")?, jint(h, "size")?, jstr(h, "root")?, jstr(h, "hash")?);
        let base = head_base(size, root, hash).map_err(|w| format!("ERROR: the head {id} has a bad {w}"))?;
        let (e, p) = sign_head(ed, pqs, &base)?;
        let a = c.query_one("select desk.fadm_name_head_attest_put($1, $2, $3, $4)::text", &[&id, &key, &e, &p]).await.map_err(|e| format!("ERROR: database: {e}"))?;
        let a: Value = serde_json::from_str(&a.get::<_, String>(0)).map_err(|e| format!("ERROR: attestation answer: {e}"))?;
        if a.get("ok") != Some(&Value::Bool(true)) { return Err(format!("ERROR: the database refused the attestation of head {id}: {}", a.get("why").and_then(Value::as_str).unwrap_or("?"))); }
        if a.get("duplicate") == Some(&Value::Bool(true)) { s.already += 1; } else { s.signed += 1; }
    }
    // 2) verify every attestation of this key again from the stored bytes; one receipt each (a rejected half is evidence, not an error)
    let pend = one(c, "select desk.fadm_name_head_pending()::text").await?;
    let ed_pub = ed.public_hex(); let verifier = format!("{VERIFIER}.{}", ed.kid());
    for v in pend.get("to_verify").and_then(Value::as_array).ok_or("ERROR: the work list has no to_verify")? {
        if jstr(v, "key")? != key { s.foreign += 1; continue; }   // another key: this process cannot judge it
        let (at, size, root, hash) = (jint(v, "attest")?, jint(v, "size")?, jstr(v, "root")?, jstr(v, "hash")?);
        let (Some(es), Some(ps)) = (sign::unhex(jstr(v, "ed")?), sign::unhex(jstr(v, "pq")?)) else { return Err(format!("ERROR: attestation {at} holds bytes that are not hex")) };
        let (e_ok, p_ok) = match head_base(size, root, hash) { Ok(base) => verify_head(&ed_pub, pqs.public_bytes(), &base, &es, &ps), Err(_) => (false, false) };
        let r = c.query_one("select desk.fadm_name_head_verify_put($1, $2, $3, $4)::text", &[&at, &verifier, &e_ok, &p_ok]).await.map_err(|e| format!("ERROR: database: {e}"))?;
        let r: Value = serde_json::from_str(&r.get::<_, String>(0)).map_err(|e| format!("ERROR: receipt answer: {e}"))?;
        if r.get("ok") != Some(&Value::Bool(true)) { return Err(format!("ERROR: the database refused the receipt of attestation {at}: {}", r.get("why").and_then(Value::as_str).unwrap_or("?"))); }
        if r.get("duplicate") == Some(&Value::Bool(true)) { continue; }
        if e_ok && p_ok { s.verified += 1; } else { s.rejected += 1; }
    }
    // 2b) THE DATABASE CHECKS THE ML-DSA-65 HALF ITSELF (AD75 pure PL/pgSQL FIPS 204 verifier): a second, independent receipt per attestation. The public key is bound to the key id inside the attestation.
    let todo = c.query_one("select desk.fadm_name_head_sql_pending($1)::text", &[&key]).await.map_err(|e| format!("ERROR: database: {e}"))?;
    let todo: Value = serde_json::from_str(&todo.get::<_, String>(0)).map_err(|e| format!("ERROR: database list: {e}"))?;
    for at in todo.as_array().ok_or("ERROR: the database list is not a list")? {
        let at = at.as_i64().ok_or("ERROR: the database list holds a bad id")?;
        let r = c.query_one("select desk.fadm_name_head_sql_verify($1, $2)::text", &[&at, &pqs.public_bytes()]).await.map_err(|e| format!("ERROR: database: {e}"))?;
        let r: Value = serde_json::from_str(&r.get::<_, String>(0)).map_err(|e| format!("ERROR: database check answer: {e}"))?;
        if r.get("ok") != Some(&Value::Bool(true)) { return Err(format!("ERROR: the database refused to check attestation {at}: {}", r.get("why").and_then(Value::as_str).unwrap_or("?"))); }
        if r.get("duplicate") == Some(&Value::Bool(true)) { continue; }
        if r.get("result").and_then(Value::as_str) == Some("verified") { s.sql_verified += 1; } else { s.sql_rejected += 1; }
    }
    // 3) the self-audit (one ledger line per change; counts only)
    let a = one(c, "select desk.fadm_photo_names_audit()::text").await?;
    s.audit = a.get("outcome").and_then(Value::as_str).unwrap_or("?").to_string();
    Ok(s)
}

/// `anexomail-desk name-log-sign`: exit 0 ok, 3 a signature was rejected or the log is broken, 4 could not do the job.
pub async fn cmd_sign() -> i32 {
    crate::signed::init(); pq::init();
    let Some(ed) = crate::signed::signer() else { println!("NAME LOG SIGN FAIL: ERROR: the Ed25519 signing key is missing"); return 4 };
    let Some(pqs) = pq::signer() else { println!("NAME LOG SIGN FAIL: ERROR: the post-quantum key is missing, nothing is signed (a head is never signed by one algorithm alone)"); return 4 };
    let c = match crate::door::connect().await { Ok(c) => c, Err(e) => { println!("NAME LOG SIGN FAIL: ERROR: database: {e}"); return 4 } };
    match run(&c, ed, pqs).await {
        Ok(r) => {
            let bad = r.rejected > 0 || r.sql_rejected > 0 || matches!(r.audit.as_str(), "log_broken" | "head_broken");
            println!("NAME LOG SIGN {}: {} signed, {} already signed, {} verified, {} rejected, {} verified by the database itself (ML-DSA-65 in SQL), {} rejected by the database, {} of another key left alone, audit {} (key {})", if bad { "FAIL" } else { "OK" }, r.signed, r.already, r.verified, r.rejected, r.sql_verified, r.sql_rejected, r.foreign, r.audit, key_id(ed, pqs));
            if bad { 3 } else { 0 }
        }
        Err(e) => { println!("NAME LOG SIGN FAIL: {e}"); 4 }
    }
}
/// `anexomail-desk name-log-selftest`: no database, no key file: fixed seeds, one head signed and verified, every tamper refused. The installer uses it to prove that the binary carries the signer.
pub fn cmd_selftest() -> i32 {
    let (Ok(ed), Ok(pqs)) = (sign::Signer::from_seed_hex(&"0d".repeat(32)), pq::PqSigner::from_seed_hex(&"0e".repeat(32))) else { println!("NAME LOG SELFTEST FAIL: seeds"); return 4 };
    let h = "ab".repeat(32); let r = "cd".repeat(32);
    let Ok(base) = head_base(5, &r, &h) else { println!("NAME LOG SELFTEST FAIL: base"); return 4 };
    let Ok((e, p)) = sign_head(&ed, &pqs, &base) else { println!("NAME LOG SELFTEST FAIL: sign"); return 4 };
    let good = verify_head(&ed.public_hex(), pqs.public_bytes(), &base, &e, &p) == (true, true);
    let other = head_base(6, &r, &h).unwrap_or_default();
    let moved = verify_head(&ed.public_hex(), pqs.public_bytes(), &other, &e, &p) == (false, false);
    let mut pbad = p.clone(); pbad[7] ^= 1; let half = verify_head(&ed.public_hex(), pqs.public_bytes(), &base, &e, &pbad) == (true, false);
    if good && moved && half { println!("NAME LOG SELFTEST OK: Ed25519 AND ML-DSA-65 over one head text, a moved or half-broken signature is refused"); 0 } else { println!("NAME LOG SELFTEST FAIL: good {good} moved {moved} half {half}"); 3 }
}

// ------------------------------------------------------------------ the two doors

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct AsofIn { name: String, valid: String, #[serde(default)] known: Option<String> }
#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct InclIn { owner: String }

/// A timestamp the database can read without surprise: YYYY-MM-DDTHH:MM:SS, optional fraction (1 to 6 digits), then Z or +HH:MM / -HH:MM; the calendar numbers are range checked.
pub fn ts_ok(s: &str) -> bool {
    let b = s.as_bytes();
    if b.len() < 20 || b.len() > 32 { return false; }
    let d = |i: usize, n: usize| b.get(i..i + n).is_some_and(|x| x.iter().all(u8::is_ascii_digit));
    let num = |i: usize, n: usize| s.get(i..i + n).and_then(|x| x.parse::<u32>().ok()).unwrap_or(u32::MAX);
    if !(d(0, 4) && b[4] == b'-' && d(5, 2) && b[7] == b'-' && d(8, 2) && b[10] == b'T' && d(11, 2) && b[13] == b':' && d(14, 2) && b[16] == b':' && d(17, 2)) { return false; }
    if !(1..=12).contains(&num(5, 2)) || !(1..=31).contains(&num(8, 2)) || num(11, 2) > 23 || num(14, 2) > 59 || num(17, 2) > 60 || !(1900..=2200).contains(&num(0, 4)) { return false; }
    let mut i = 19;
    if b[i] == b'.' { let st = i + 1; i = st; while i < b.len() && b[i].is_ascii_digit() { i += 1; } if !(1..=6).contains(&(i - st)) { return false; } }
    match &s[i..] { "Z" => true, z if z.len() == 6 && (z.starts_with('+') || z.starts_with('-')) && z.as_bytes()[3] == b':' && d(i + 1, 2) && d(i + 4, 2) && num(i + 1, 2) <= 23 && num(i + 4, 2) <= 59 => true, _ => false }
}
/// A name to look up: 1 to 120 characters, no control character, not only spaces.
pub fn name_ok(s: &str) -> bool { let n = s.chars().count(); (1..=120).contains(&n) && !s.chars().any(char::is_control) && !s.trim().is_empty() }

/// One answer of a SQL door: NULL = not allowed (403), else 200 with the JSON the database made.
async fn ask(c: &tokio_postgres::Client, sql: String, what: &str) -> Response {
    match tokio::time::timeout(std::time::Duration::from_secs(8), rows(c, &sql)).await {
        Ok(Ok(v)) => match v.first().and_then(|r| r.get(0)) { None => err(StatusCode::FORBIDDEN, "not_allowed"), Some(j) => out(StatusCode::OK, j.to_string()) },
        Ok(Err(e)) => { eprintln!("desk name log {what}: db: {e}"); err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") }
        Err(_) => err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
    }
}

/// POST /desk/v1/photo/asof {name, valid, known?}: who held this name at that valid time (and, with known, as the log knew it at that recorded time).
pub async fn asof(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 1024 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<AsofIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !name_ok(&b.name) || !ts_ok(&b.valid) || b.known.as_deref().is_some_and(|k| !ts_ok(k)) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    let known = b.known.as_deref().map_or("NULL".to_string(), |k| format!("{}::timestamptz", lit(k)));
    ask(&c, format!("select desk.fadm_photo_names_asof('{o}'::uuid, {}, {}::timestamptz, {known})::text", lit(&b.name), lit(&b.valid)), "asof").await
}
/// POST /desk/v1/photo/inclusion {owner}: the RFC 9162 inclusion proof of one person in the picture list.
pub async fn inclusion(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match owner(&h).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 128 { return err(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let Ok(b) = serde_json::from_slice::<InclIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if !uuid_ok(&b.owner) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    ask(&c, format!("select desk.fadm_photo_list_inclusion('{o}'::uuid, {}::uuid)::text", lit(&b.owner)), "inclusion").await
}

#[cfg(test)]
mod tests {
    use super::*;
    fn ed() -> sign::Signer { sign::Signer::from_seed_hex(&"0d".repeat(32)).unwrap() }
    fn pqs() -> pq::PqSigner { pq::PqSigner::from_seed_hex(&"0e".repeat(32)).unwrap() }
    fn hx(c: &str) -> String { c.repeat(32) }
    #[test] fn the_signed_text_is_the_c2sp_checkpoint_plus_the_head_hash() {
        let b = head_base(7, &hx("cd"), &hx("ab")).unwrap();
        let lines: Vec<&str> = b.split('\n').collect();
        assert_eq!(lines.len(), 5); assert_eq!(lines[0], ORIGIN); assert_eq!(lines[1], "7"); assert_eq!(lines[3], hx("ab")); assert_eq!(lines[4], "");
        assert_eq!(B64.decode(lines[2]).unwrap(), vec![0xcd; 32]);
        assert!(!b.contains("admindesk"), "the old name never appears");
    }
    #[test] fn bad_head_fields_are_refused() {
        assert_eq!(head_base(0, &hx("cd"), &hx("ab")), Err("size")); assert_eq!(head_base(-3, &hx("cd"), &hx("ab")), Err("size"));
        assert_eq!(head_base(1, &hx("CD"), &hx("ab")), Err("root")); assert_eq!(head_base(1, "abcd", &hx("ab")), Err("root"));
        assert_eq!(head_base(1, &hx("cd"), &hx("zz")), Err("hash")); assert_eq!(head_base(1, &hx("cd"), &"ab".repeat(31)), Err("hash"));
    }
    #[test] fn the_key_id_fits_the_sql_rule_and_names_both_keys() {
        let k = key_id(&ed(), &pqs());
        assert_eq!(k.len(), 3 + 16 + 4 + 16); assert!(k.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'.' | b':' | b'-')));
        assert!(k.starts_with(&format!("ed:{}", ed().kid()))); assert!(k.ends_with(&pqs().kid()));
        assert!((8..=64).contains(&k.len()));
    }
    #[test] fn both_signatures_verify_and_every_change_is_told_apart() {
        let (e, p) = (ed(), pqs()); let base = head_base(5, &hx("cd"), &hx("ab")).unwrap();
        let (se, sp) = sign_head(&e, &p, &base).unwrap(); assert_eq!(se.len(), 64); assert_eq!(sp.len(), 3309);
        assert_eq!(verify_head(&e.public_hex(), p.public_bytes(), &base, &se, &sp), (true, true));
        let moved = head_base(6, &hx("cd"), &hx("ab")).unwrap(); assert_eq!(verify_head(&e.public_hex(), p.public_bytes(), &moved, &se, &sp), (false, false), "a signature never moves to another head");
        let other_hash = head_base(5, &hx("cd"), &hx("ac")).unwrap(); assert_eq!(verify_head(&e.public_hex(), p.public_bytes(), &other_hash, &se, &sp), (false, false), "nor to another head hash");
        let mut be = se.clone(); be[3] ^= 1; assert_eq!(verify_head(&e.public_hex(), p.public_bytes(), &base, &be, &sp), (false, true), "only the Ed25519 half broken");
        let mut bp = sp.clone(); bp[11] ^= 1; assert_eq!(verify_head(&e.public_hex(), p.public_bytes(), &base, &se, &bp), (true, false), "only the ML-DSA half broken");
        let e2 = sign::Signer::from_seed_hex(&"07".repeat(32)).unwrap(); let p2 = pq::PqSigner::from_seed_hex(&"08".repeat(32)).unwrap();
        assert_eq!(verify_head(&e2.public_hex(), p2.public_bytes(), &base, &se, &sp), (false, false), "another key pair");
        assert_eq!(verify_head("zz", &[1, 2, 3], &base, &[1], &[2]), (false, false), "garbage never panics");
        assert_eq!(verify_head(&e.public_hex(), &p.public_bytes()[..100], &base, &se[..10], &sp[..100]), (false, false), "wrong lengths");
    }
    #[test] fn a_signature_from_another_purpose_never_verifies_here() {
        let p = pqs(); let base = head_base(5, &hx("cd"), &hx("ab")).unwrap();
        let sp = p.sign(base.as_bytes()).unwrap();   // the key-log context of pq.rs
        assert!(!pq::verify_ctx(p.public_bytes(), base.as_bytes(), &sp, CTX));
        let sn = p.sign_ctx(base.as_bytes(), CTX).unwrap(); assert!(!pq::verify(p.public_bytes(), base.as_bytes(), &sn));
        assert_ne!(CTX, pq::CTX);
    }
    #[test] fn the_selftest_passes() { assert_eq!(cmd_selftest(), 0); }
    #[test] fn timestamps_are_read_strictly() {
        for ok in ["2026-12-09T00:39:00Z", "2026-12-09T00:39:00.123456Z", "2026-12-09T05:39:00+05:00", "2026-12-09T05:39:00.5-04:30"] { assert!(ts_ok(ok), "{ok}"); }
        for bad in ["", "2026-12-09", "2026-12-09 00:39:00Z", "2026-13-09T00:39:00Z", "2026-12-32T00:39:00Z", "2026-12-09T24:39:00Z", "2026-12-09T00:60:00Z", "2026-12-09T00:39:00", "2026-12-09T00:39:00.Z", "2026-12-09T00:39:00.1234567Z", "2026-12-09T00:39:00+0500", "2026-12-09T00:39:00+25:00", "1800-12-09T00:39:00Z", "2026-12-09T00:39:00Z'; drop table x; --", "now"] { assert!(!ts_ok(bad), "{bad}"); }
    }
    #[test] fn names_are_checked() {
        assert!(name_ok("Anna Khan")); assert!(name_ok("Zoe")); assert!(!name_ok("")); assert!(!name_ok("   ")); assert!(!name_ok("a\nb")); assert!(!name_ok("a\u{0}b")); assert!(!name_ok(&"x".repeat(121))); assert!(name_ok(&"x".repeat(120)));
    }
    #[test] fn bodies_are_closed_and_ids_are_checked() {
        assert!(serde_json::from_str::<AsofIn>(r#"{"name":"A","valid":"2026-12-09T00:39:00Z"}"#).is_ok());
        assert!(serde_json::from_str::<AsofIn>(r#"{"name":"A","valid":"2026-12-09T00:39:00Z","known":null}"#).is_ok());
        assert!(serde_json::from_str::<AsofIn>(r#"{"name":"A","valid":"2026-12-09T00:39:00Z","extra":1}"#).is_err());
        assert!(serde_json::from_str::<InclIn>(r#"{"owner":"x","more":1}"#).is_err());
        assert!(uuid_ok("123e4567-e89b-12d3-a456-426614174000")); assert!(!uuid_ok("123e4567")); assert!(!uuid_ok("123e4567-e89b-12d3-a456-42661417400'"));
    }
    // ---- real PostgreSQL (scratch db with the whole AD line): sign, verify, tamper ----
    async fn pg() -> Option<tokio_postgres::Client> {
        let url = std::env::var("DESK_TEST_ADMIN_URL").ok()?;
        let (c, conn) = tokio_postgres::connect(&url, tokio_postgres::NoTls).await.expect("DESK_TEST_ADMIN_URL is set but the connection failed"); tokio::spawn(conn); Some(c)
    }
    // The database's own ML-DSA-65 verifier (AD75, pure PL/pgSQL, FIPS 204) must give the SAME answer as the Rust verifier for good, tampered, moved and foreign signatures.
    #[tokio::test] async fn the_sql_mldsa65_verifier_agrees_with_rust_on_real_postgres() {
        let Some(c) = pg().await else { eprintln!("name_log: no DESK_TEST_ADMIN_URL, SQL ML-DSA test skipped"); return };
        if one(&c, "select to_jsonb(to_regprocedure('desk.fadm_mldsa65_verify(bytea,bytea,bytea,bytea)') is not null)::text").await.ok() != Some(Value::Bool(true)) { eprintln!("name_log: the SQL verifier is not in the scratch db: skipped"); return; }
        let hexs = |b: &[u8]| sign::hex(b);
        let q = |pk: &[u8], m: &[u8], s: &[u8], ctx: &[u8]| format!("select to_jsonb(desk.fadm_mldsa65_verify(decode('{}','hex'), decode('{}','hex'), decode('{}','hex'), decode('{}','hex')))::text", hexs(pk), hexs(m), hexs(s), hexs(ctx));
        let mut cases = 0;
        for (n, seed) in ["0e", "21", "5a", "c3"].iter().enumerate() {
            let p = pq::PqSigner::from_seed_hex(&seed.repeat(32)).unwrap();
            let base = head_base(5 + n as i64, &hx("cd"), &hx("ab")).unwrap(); let m = base.as_bytes();
            let sg = p.sign_ctx(m, CTX).unwrap();
            assert_eq!(one(&c, &q(p.public_bytes(), m, &sg, CTX)).await.unwrap(), Value::Bool(true), "a good signature verifies in SQL (seed {seed})");
            let mut m2 = m.to_vec(); m2[3] ^= 1;
            assert_eq!(one(&c, &q(p.public_bytes(), &m2, &sg, CTX)).await.unwrap(), Value::Bool(false), "another message");
            assert_eq!(one(&c, &q(p.public_bytes(), m, &sg, pq::CTX)).await.unwrap(), Value::Bool(false), "another context");
            for at in [0usize, 47, 48, 1700, 3247, 3250, 3308] {
                let mut bad = sg.clone(); bad[at] ^= 0x10;
                let sql_ok = one(&c, &q(p.public_bytes(), m, &bad, CTX)).await.unwrap(); let rust_ok = pq::verify_ctx(p.public_bytes(), m, &bad, CTX);
                assert_eq!(sql_ok, Value::Bool(rust_ok), "SQL and Rust agree on a signature changed at byte {at}"); assert!(!rust_ok); cases += 1;
            }
            let mut pk2 = p.public_bytes().to_vec(); pk2[40] ^= 1;
            assert_eq!(one(&c, &q(&pk2, m, &sg, CTX)).await.unwrap(), Value::Bool(false), "another public key");
            assert_eq!(one(&c, &q(&p.public_bytes()[..100], m, &sg, CTX)).await.unwrap(), Value::Bool(false), "a short key is false, never an error");
            if n == 0 && std::env::var("NL_PRINT_VECTOR").is_ok() { println!("VECTOR pk={} msg={} sig={} ctx={}", hexs(p.public_bytes()), hexs(m), hexs(&sg), hexs(CTX)); }
        }
        // an empty context and a long message
        let p = pqs(); let long = vec![0x5au8; 3000]; let sg = p.sign_ctx(&long, b"").unwrap();
        assert_eq!(one(&c, &q(p.public_bytes(), &long, &sg, b"")).await.unwrap(), Value::Bool(true), "empty context, long message");
        assert!(cases >= 28);
    }
    #[tokio::test] async fn the_signer_works_on_real_postgres_and_a_tampered_signature_turns_the_audit_red() {
        let Some(c) = pg().await else { eprintln!("name_log: no DESK_TEST_ADMIN_URL, real-PostgreSQL test skipped"); return };
        if one(&c, "select to_jsonb(to_regclass('desk.fadm_name_head_verify') is not null)::text").await.ok() != Some(Value::Bool(true)) { eprintln!("name_log: AD75 is not in the scratch db: skipped"); return; }
        let (e, p) = (ed(), pqs());
        let first = one(&c, "select desk.fadm_photo_names_audit()::text").await.unwrap();   // the audit extends the log: a head exists when the history has events
        if first.get("head").map_or(true, Value::is_null) { eprintln!("name_log: the scratch db has no name history yet: skipped"); return; }
        let r1 = run(&c, &e, &p).await.unwrap();
        assert!(r1.rejected == 0 && !r1.audit.is_empty(), "the first pass rejects nothing: {r1:?}");
        let counts = one(&c, &format!("select jsonb_build_object('att', (select count(*) from desk.fadm_name_head_attest), 'rcpt', (select count(*) from desk.fadm_name_head_verify where result = 'verified' and verifier = 'desk-rust.{}'))::text", e.kid())).await.unwrap();
        assert!(counts["att"].as_i64().unwrap() >= 1 && counts["rcpt"].as_i64().unwrap() >= 1, "every head has its hybrid attestation and a verified receipt: {counts}");
        assert_eq!(r1.sql_rejected, 0, "the database verifier rejects nothing: {r1:?}");
        let sqlr = one(&c, &format!("select to_jsonb((select count(*) from desk.fadm_name_head_verify where result = 'verified' and pq_ok and verifier = 'sql-mldsa65.{}'))::text", p.kid())).await.unwrap();
        assert!(sqlr.as_i64().unwrap() >= 1, "the database wrote its own ML-DSA-65 receipt for a real head: {sqlr}");
        let r2 = run(&c, &e, &p).await.unwrap(); assert_eq!((r2.signed, r2.already, r2.verified, r2.rejected, r2.sql_verified, r2.sql_rejected), (0, 0, 0, 0, 0, 0), "a second pass has nothing to do: {r2:?}");
        // a key this process does not hold is never judged: nothing new is written
        let other = sign::Signer::from_seed_hex(&"07".repeat(32)).unwrap(); let other_pq = pq::PqSigner::from_seed_hex(&"08".repeat(32)).unwrap();
        let r3 = run(&c, &other, &other_pq).await.unwrap(); assert_eq!((r3.signed, r3.verified, r3.rejected), (0, 0, 0), "{r3:?}");
        // an outside verifier that says one half is bad turns the audit red, and the receipt is never written twice
        let at: i64 = one(&c, "select to_jsonb(max(id))::text from desk.fadm_name_head_attest").await.unwrap().as_i64().unwrap();
        let w = one(&c, &format!("select desk.fadm_name_head_verify_put({at}, 'outside-monitor', true, false)::text")).await.unwrap(); assert_eq!(w["result"], "rejected");
        let w2 = one(&c, &format!("select desk.fadm_name_head_verify_put({at}, 'outside-monitor', true, true)::text")).await.unwrap(); assert_eq!(w2["duplicate"], true, "the first receipt stays");
        let a = one(&c, "select desk.fadm_name_head_audit()::text").await.unwrap(); assert_eq!(a["ok"], false); assert_eq!(a["why"], "signature_rejected");
        let r4 = run(&c, &e, &p).await.unwrap(); assert!(matches!(r4.audit.as_str(), "log_broken" | "head_broken"), "the self-audit says red: {r4:?}");
    }
}
