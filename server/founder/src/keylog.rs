// ANEXOMAIL FOUNDER keylog.rs (phase FV, card B12 = BL-48 KEY TRANSPARENCY, 1 Dec 2026): the doors of the FOUNDER KEY LOG. Rust + Tokio + Axum. The rules live in the database (SQL E204, E205, E206, generated from the Desk files by carbon-copy.py);
// this file moves JSON and signs the head. Every path is under /founder/v1/keys/ and is a SIGNED WRITE (x-fo-sig) behind the founder device token, so the kernel WebTransport RPC reaches it like every founder door.
// THE HEAD: the C2SP tlog-checkpoint body `origin LF size LF base64(root) LF` is signed TWICE: Ed25519 (its own key file, never the response or token key) and ML-DSA-65 (keylog_pq.rs, its own seed file, context anexo-founder-keylog-v1).
// The browser kernel (web-wasm/src/keylog.rs) needs BOTH to verify. The signing happens here, on demand, only over the root the DATABASE just computed; no key ever reaches the browser or the database.
// PUBLISH: a company address gets its PUBLIC certificate in the log only behind a fresh passkey touch (SQL E206); the private key is never seen here (E205 refuses secret packets).
// RULE 52 COMBO: S = x-fo-sig signed requests + signed answers, the head is signed twice; M = no mail path; L = the database writes closed words, ids and counts only (nothing secret is logged here).
use crate::passkey::{self as pk, refuse, sbx};
use crate::S;
use axum::{extract::State, http::{HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use ring::signature::{Ed25519KeyPair, KeyPair};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::sync::OnceLock;

/// The origin line of the founder key log: the same text as public.fkey_origin() (E204) and web-wasm/src/keylog.rs ORIGIN.
pub const ORIGIN: &str = "founderworkspace.anexomail.com/keylog";
pub fn head_body(size: i64, root_b64: &str) -> String { format!("{ORIGIN}\n{size}\n{root_b64}\n") }
const WORDS: [&str; 12] = ["ok", "bad_input", "locked", "not_founder", "no_fresh_touch", "secret_key", "armored", "bad_cert", "not_restricted", "already_published", "duplicate", "refused"];
pub fn word(raw: Option<&str>) -> &'static str { raw.and_then(|w| WORDS.iter().find(|x| **x == w).copied()).unwrap_or("refused") }

static ED: OnceLock<Option<Ed25519KeyPair>> = OnceLock::new();
/// Load the two key-log keys. A missing file is NOT an error: the log then stays unsigned and the screen says so (the browser never believes an unsigned head).
pub fn init() {
    let path = std::env::var("FOUNDER_KEYLOG_KEY_FILE").unwrap_or_else(|_| "/etc/anexomail/founder-keylog.p8".into());
    let k = std::fs::read(&path).ok().and_then(|d| Ed25519KeyPair::from_pkcs8(&d).ok());
    match &k { Some(p) => eprintln!("founder: key log Ed25519 signing key ready (kid {})", kid_of(p.public_key().as_ref())), None => eprintln!("founder: no key log signing key ({path}); key log heads stay unsigned") }
    let _ = ED.set(k);
    crate::keylog_pq::init();
}
fn kid_of(pk: &[u8]) -> String { hex::encode(Sha256::digest(pk))[..16].to_string() }
fn bytea(b: &[u8]) -> String { format!("\\x{}", hex::encode(b)) }
fn out(st: &crate::St, code: StatusCode, v: Value) -> Response { let mut r = crate::signed(st, v); *r.status_mut() = code; r }

/// Sign the newest root the DATABASE computed, unless that size already has a complete (Ed25519 + ML-DSA) head. Returns a closed word.
pub async fn ensure_head(sb: &crate::data::Sb) -> &'static str {
    let Ok(h) = sb.rpc_msg("fkeylog_head", json!({})).await else { return "data_unavailable" };
    if h["state"] != "ok" { return "empty" }
    let (Some(size), Some(root)) = (h["tree_size"].as_i64(), h["root_b64"].as_str()) else { return "data_unavailable" };
    let Some(Some(ed)) = ED.get() else { return "no_key" };
    let kid = kid_of(ed.public_key().as_ref());
    let pq = crate::keylog_pq::signer();
    if let Ok(s) = sb.rpc_msg("fkeylog_signed_head_hybrid", json!({})).await {
        if s["state"] == "ok" && s["tree_size"].as_i64() == Some(size) && s["key_id"] == kid.as_str() && (pq.is_none() || s["pq"].is_object()) { return "ok"; }
    }
    let body = head_body(size, root);
    if sb.rpc_msg("fkey_head_put", json!({"p_size": size, "p_key_id": kid, "p_sig": bytea(ed.sign(body.as_bytes()).as_ref())})).await.is_err() { return "refused"; }
    if let Some(q) = pq {
        if !matches!(sb.rpc_msg("fkey_pq_signer_register", json!({"p_pub": bytea(q.public_bytes())})).await.ok().as_ref().and_then(|v| v.as_str()), Some("recorded" | "already")) { return "refused"; }
        let Ok(sig) = q.sign(body.as_bytes()) else { return "refused" };
        if !crate::keylog_pq::verify(q.public_bytes(), body.as_bytes(), &sig) { return "refused"; }
        if sb.rpc_msg("fkey_head_pq_put", json!({"p_size": size, "p_ed_key_id": kid, "p_pq_key_id": q.kid(), "p_sig": bytea(&sig)})).await.is_err() { return "refused"; }
    }
    "ok"
}

/// POST /founder/v1/keys/state {} -> {head, audit, signed, pub, pq_pub}: everything the browser kernel needs to check the log itself (the public keys are what the browser pins).
pub async fn state(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    if let Err(r) = pk::ctx(&st, &h, "/founder/v1/keys/state", &body, true).await { return r; }
    if body.len() > 64 { return refuse(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let _ = ensure_head(sb).await;
    let (hd, au, sg) = tokio::join!(sb.rpc_msg("fkeylog_head", json!({})), sb.rpc_msg("fkeylog_audit", json!({})), sb.rpc_msg("fkeylog_signed_head_hybrid", json!({})));
    match (hd, au, sg) {
        (Ok(a), Ok(b), Ok(s)) => {
            let ed = ED.get().and_then(|k| k.as_ref()).map(|k| hex::encode(k.public_key().as_ref())).unwrap_or_default();
            let pq = crate::keylog_pq::signer().map(|q| q.public_hex()).unwrap_or_default();
            out(&st, StatusCode::OK, json!({"head": a, "audit": b, "signed": s, "pub": ed, "pq_pub": pq}))
        }
        _ => refuse(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable"),
    }
}
fn two_ints(body: &[u8], a: &str, b: &str) -> Option<(i64, i64)> {
    if body.len() > 128 { return None; }
    let v: Value = serde_json::from_slice(body).ok()?; let o = v.as_object()?; if o.len() != 2 { return None; }
    let (x, y) = (o.get(a)?.as_i64()?, o.get(b)?.as_i64()?);
    if (1..=20000).contains(&x) && (1..=20000).contains(&y) { Some((x, y)) } else { None }
}
/// POST /founder/v1/keys/inclusion {"leaf_no":n,"size":m}
pub async fn inclusion(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    if let Err(r) = pk::ctx(&st, &h, "/founder/v1/keys/inclusion", &body, true).await { return r; }
    let Some((n, m)) = two_ints(&body, "leaf_no", "size") else { return refuse(StatusCode::BAD_REQUEST, "bad_request") };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    match sb.rpc_msg("fkeylog_inclusion", json!({"p_leaf_no": n, "p_size": m})).await { Ok(v) => out(&st, StatusCode::OK, v), Err(e) => pk::sql_err(e) }
}
/// POST /founder/v1/keys/consistency {"old":n,"new":m}
pub async fn consistency(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    if let Err(r) = pk::ctx(&st, &h, "/founder/v1/keys/consistency", &body, true).await { return r; }
    let Some((n, m)) = two_ints(&body, "old", "new") else { return refuse(StatusCode::BAD_REQUEST, "bad_request") };
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    match sb.rpc_msg("fkeylog_consistency", json!({"p_old": n, "p_new": m})).await { Ok(v) => out(&st, StatusCode::OK, v), Err(e) => pk::sql_err(e) }
}
/// POST /founder/v1/vault/publish {touch, local, fingerprint, cert (base64)} (same body as the Desk door): puts the PUBLIC certificate of the sealed vault in the log, behind ONE fresh passkey touch of this founder (SQL E206 decides; E205 refuses secret packets). The head is signed again right after.
pub async fn publish(State(st): State<S>, h: HeaderMap, body: axum::body::Bytes) -> Response {
    let (uid, _e, _d) = match pk::ctx(&st, &h, "/founder/v1/vault/publish", &body, true).await { Ok(x) => x, Err(r) => return r };
    if body.len() > 400 * 1024 { return refuse(StatusCode::PAYLOAD_TOO_LARGE, "too_large"); }
    let sb = match sbx(&st) { Ok(s) => s, Err(r) => return r };
    let Ok(v) = serde_json::from_slice::<Value>(&body) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    let (Some(touch), Some(local), Some(fp), Some(cert)) = (v["touch"].as_i64(), v["local"].as_str(), v["fingerprint"].as_str(), v["cert"].as_str().and_then(|c| { use base64::{engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD}, Engine}; let t: String = c.chars().filter(|x| !x.is_whitespace()).collect(); STANDARD.decode(&t).or_else(|_| URL_SAFE_NO_PAD.decode(&t)).ok() })) else { return refuse(StatusCode::BAD_REQUEST, "bad_body") };
    if local.is_empty() || local.len() > 64 || !local.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(b, b'.' | b'_' | b'-')) || fp.len() != 64 || !fp.bytes().all(|b| b.is_ascii_hexdigit()) { return refuse(StatusCode::BAD_REQUEST, "bad_body"); }
    let w = match sb.rpc_msg("fkey_vault_publish_touch", json!({"p_owner": uid, "p_touch": touch, "p_local": local, "p_fingerprint": fp.to_ascii_lowercase(), "p_cert": bytea(&cert)})).await { Ok(v) => word(v.as_str()), Err(e) => return pk::sql_err(e) };
    if w == "ok" { let _ = ensure_head(sb).await; }
    out(&st, if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, json!({"outcome": w}))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn the_signed_body_is_the_c2sp_checkpoint_of_the_founder_origin() { assert_eq!(head_body(3, "AAAA"), "founderworkspace.anexomail.com/keylog\n3\nAAAA\n"); }
    #[test] fn only_closed_words_reach_the_browser() { assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("select * from secrets")), "refused"); assert_eq!(word(None), "refused"); }
    #[test] fn two_ints_is_strict() {
        assert_eq!(two_ints(br#"{"leaf_no":1,"size":5}"#, "leaf_no", "size"), Some((1, 5)));
        for bad in [&br#"{"leaf_no":0,"size":5}"#[..], br#"{"leaf_no":1,"size":20001}"#, br#"{"leaf_no":1}"#, br#"{"leaf_no":1,"size":5,"x":1}"#, b"junk", br#"{"leaf_no":"1","size":5}"#] { assert_eq!(two_ints(bad, "leaf_no", "size"), None); }
    }
    #[test] fn the_key_id_is_sixteen_hex_of_sha256_of_the_public_key() { let k = kid_of(&[7u8; 32]); assert_eq!(k.len(), 16); assert!(k.bytes().all(|b| b.is_ascii_hexdigit())); }
    /// WIRED (real data): FOUNDER_KEYLOG_DB_JSON = the REAL answers of the database doors (E204 fkeylog_head / inclusion / consistency on a scratch PostgreSQL 16). This test signs the heads with the REAL signing code of this file
    /// (Ed25519 + keylog_pq ML-DSA-65, the same head_body) and writes FOUNDER_KEYLOG_WIRED_OUT, which the founder kernel test `keylog_wired` (web-wasm/src/keylog.rs) then verifies.
    #[test] #[ignore]
    fn keylog_wired_make() {
        use base64::{engine::general_purpose::STANDARD as B, Engine};
        let d: Value = serde_json::from_str(&std::fs::read_to_string(std::env::var("FOUNDER_KEYLOG_DB_JSON").unwrap()).unwrap()).unwrap();
        let ed = Ed25519KeyPair::from_seed_unchecked(&[9u8; 32]).unwrap(); let q = crate::keylog_pq::PqSigner::from_seed_hex(&"0b".repeat(32)).unwrap();
        let kid = kid_of(ed.public_key().as_ref());
        let sign = |h: &Value| -> Value {
            let (size, root) = (h["tree_size"].as_i64().unwrap(), h["root_b64"].as_str().unwrap()); let body = head_body(size, root);
            let sig = ed.sign(body.as_bytes()); let pqs = q.sign(body.as_bytes()).unwrap(); assert!(crate::keylog_pq::verify(q.public_bytes(), body.as_bytes(), &pqs));
            json!({"state": "ok", "tree_size": size, "root_b64": root, "body": body, "key_id": kid, "sig_b64": B.encode(sig.as_ref()), "signed_at": "2026-12-01T00:00:00Z",
                   "pq": {"alg": "ml-dsa-65", "key_id": q.kid(), "ctx": "anexo-founder-keylog-v1", "sig_b64": B.encode(&pqs)}})
        };
        let out = json!({"pub": hex::encode(ed.public_key().as_ref()), "pq_pub": q.public_hex(), "signed": sign(&d["h5"]), "prev_signed": sign(&d["h3"]), "inclusions": d["incs"], "cons": d["cons"]});
        std::fs::write(std::env::var("FOUNDER_KEYLOG_WIRED_OUT").unwrap(), out.to_string()).unwrap();
    }
    #[test] fn bytea_is_lower_hex_only() { assert_eq!(bytea(&[0xab, 0x01]), "\\xab01"); }
}
