// ansign_glue — P4 AW-R52-A (Rule 52): ONE axum middleware that signs the answers of the verified awam doors with Ed25519 AND ML-DSA-65 (FIPS 204).
// Rust only, no database, no SQL, ONE hook in main.rs (the layer, put in by the installer like latency_glue). Pure rules: ansign_core.rs.
// How it works: the browser sends a one-call nonce (x-ax-nonce) on a signed door; the answer carries ONE header x-ax-sig = v1.<kid>.<ts>.<ed sig>.<ml-dsa sig>
// over "anexo-awam-answer-v1 / METHOD / PATH / NONCE / TS / sha256(body)". The Rust WASM kernel in the browser checks BOTH signatures; one alone is never enough.
// The public keys are served at GET /rpc/answer-keys (public by design). The two seeds live only in files on the server (chmod 600), made from /dev/urandom at first
// start, never printed, never in the repo. If the key folder cannot be used, signing is OFF: answers go out unsigned and the verified screens say "Data unavailable".
// P4-4 (his word 11 Dec 2026): when the browser also sends its E90 session ticket (x-ax-ticket), the answer carries a THIRD proof, x-ax-mac = HMAC-SHA256 over the same
// lines plus the whole x-ax-sig header, made with the session key of that ticket (SQL E91 kernel_session_key, cached by wtrpc_glue). No ticket, a bad ticket or no key = no MAC,
// and the browser then refuses the answer ("Data unavailable", never the old Bun path).
// Honest limits: only the doors listed in ansign_core are signed; /wt/rpc (WebTransport) answers are not covered (P5); the browser gets the keys over TLS on first use
// (no pinned awam key inside the kernel yet).
use crate::ansign_core as c;
use axum::{
    body::{to_bytes, Body},
    extract::Request,
    http::{header, HeaderValue, Method, StatusCode},
    middleware::Next,
    response::{IntoResponse, Response},
};
use ed25519_dalek::{Signer as _, SigningKey};
use fips204::ml_dsa_65 as m;
use fips204::traits::{KeyGen, SerDes, Signer as _};
use hmac::{Hmac, Mac};
use sha2::{Digest, Sha256, Sha512};
use std::io::Read;
use std::sync::OnceLock;

pub struct Keys {
    ed: SigningKey,
    ed_pub: [u8; 32],
    pq: m::PrivateKey,
    pq_pub: [u8; m::PK_LEN],
    kid: String,
}

static KEYS: OnceLock<Option<Keys>> = OnceLock::new();

/// K11.2 E284 writer (his 28 Dec 2026 02:54 word "3b.2 E284 Rust writer ... ONE GO MAIN"): every signed answer of a signed-in caller is OFFERED to the
/// receipt writer (trustx_glue) through this hook. The hook only tries to put the offer in a bounded queue and returns at once, so an answer is never
/// slowed or changed; no hook set (module not installed, TRUST_WRITER=off) = nothing happens. The writer itself decides the company and the package.
pub struct ReceiptOffer {
    pub token: String,
    pub path: String,
    pub nonce: String,
    pub ts: i64,
    pub status: u16,
    pub body: axum::body::Bytes,
}
pub(crate) static RECEIPT_HOOK: OnceLock<fn(ReceiptOffer)> = OnceLock::new();

pub(crate) fn offer_receipt(token: Option<&str>, path: &str, nonce: &str, status: u16, body: &axum::body::Bytes) {
    let (Some(hook), Some(t)) = (RECEIPT_HOOK.get(), token.filter(|t| !t.is_empty() && t.len() <= 8192)) else { return };
    hook(ReceiptOffer { token: t.to_string(), path: path.to_string(), nonce: nonce.to_string(), ts: now_s(), status, body: body.clone() });
}

fn key_dir() -> std::path::PathBuf {
    std::env::var("ANEXO_ANSWER_KEY_DIR").ok().filter(|s| !s.is_empty()).map(Into::into).unwrap_or_else(|| "/var/lib/anexomail/answer-keys".into())
}

/// The id of the key pair: first 8 bytes of SHA-256 over the Ed25519 key followed by the ML-DSA-65 key (16 hex). The browser recomputes it from the keys it fetched.
pub fn kid_of(ed_pub: &[u8], pq_pub: &[u8]) -> String {
    let mut h = Sha256::new();
    h.update(ed_pub);
    h.update(pq_pub);
    c::hex_encode(&h.finalize()[..8])
}

/// 32 bytes from a seed file (64 hex characters); a missing file is made from /dev/urandom with mode 600. Any problem => None (signing off), never a guess.
fn seed_from(path: &std::path::Path) -> Option<[u8; 32]> {
    if let Ok(txt) = std::fs::read_to_string(path) {
        let t = txt.trim();
        if t.len() != 64 || !t.bytes().all(|b| b.is_ascii_hexdigit()) { return None; }
        let mut out = [0u8; 32];
        for (i, o) in out.iter_mut().enumerate() { *o = u8::from_str_radix(&t[i * 2..i * 2 + 2], 16).ok()?; }
        return Some(out);
    }
    let mut out = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut out).ok()?;
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(path).ok()?;
    f.write_all(format!("{}\n", c::hex_encode(&out)).as_bytes()).ok()?;
    Some(out)
}

pub fn keys_from_seeds(ed_seed: &[u8; 32], pq_seed: &[u8; 32]) -> Keys {
    let ed = SigningKey::from_bytes(ed_seed);
    let ed_pub = ed.verifying_key().to_bytes();
    let (pk, pq) = m::KG::keygen_from_seed(pq_seed);
    let pq_pub = pk.into_bytes();
    let kid = kid_of(&ed_pub, &pq_pub);
    Keys { ed, ed_pub, pq, pq_pub, kid }
}

fn load_keys() -> Option<Keys> {
    let dir = key_dir();
    std::fs::create_dir_all(&dir).ok()?;
    let ed = seed_from(&dir.join("ed.seed"))?;
    let pq = seed_from(&dir.join("pq.seed"))?;
    Some(keys_from_seeds(&ed, &pq))
}

fn keys() -> Option<&'static Keys> {
    KEYS.get_or_init(load_keys).as_ref()
}

pub fn owns(_proc: &str) -> bool {
    false
}
pub async fn dispatch(proc: &str, _token: &str, _input: &serde_json::Value) -> Response {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", proc).into_response()
}

/// The whole signed header for one answer. `rnd` = None gives the normal HEDGED ML-DSA signature (fresh randomness); Some(seed) is for tests only (repeatable).
pub fn sign_header(k: &Keys, method: &str, path: &str, nonce: &str, ts: i64, body: &[u8], rnd: Option<[u8; 32]>) -> Option<String> {
    let msg = c::message(method, path, nonce, ts, &c::hex_encode(&Sha256::digest(body)));
    let ed_sig = k.ed.sign(msg.as_bytes()).to_bytes();
    let pq_sig: [u8; m::SIG_LEN] = match rnd {
        None => k.pq.try_sign(msg.as_bytes(), c::PQ_CTX).ok()?,
        Some(r) => k.pq.try_sign_with_seed(&r, msg.as_bytes(), c::PQ_CTX).ok()?,
    };
    Some(c::format_header(&k.kid, ts, &ed_sig, &pq_sig))
}

/// A server STATEMENT signed with BOTH keys (Ed25519 AND ML-DSA-65), in the shape of a signed answer header (v1.kid.ts.ed.pq). Used for the receipt of a device
/// binding (dbscx_glue, SQL E239): anyone who holds the public answer keys can check it with the same rule as an answer. None when signing is off.
pub(crate) fn sign_statement(path: &str, nonce: &str, body: &[u8]) -> Option<String> {
    if !c::valid_nonce(nonce) {
        return None;
    }
    sign_header(keys()?, "STATEMENT", path, nonce, now_s(), body, None)
}

/// Checks a statement of THIS server: the key id must be ours and BOTH signatures must verify (Ed25519 strict AND ML-DSA-65). Used by the tests and the receipt look.
pub(crate) fn verify_statement(sig: &str, path: &str, nonce: &str, body: &[u8]) -> bool {
    use ed25519_dalek::{Signature, VerifyingKey};
    use fips204::traits::Verifier;
    let Some(k) = keys() else { return false };
    let Some((kid, ts, ed, pq)) = c::parse_header(sig) else { return false };
    if kid != k.kid {
        return false;
    }
    let msg = c::message("STATEMENT", path, nonce, ts, &c::hex_encode(&Sha256::digest(body)));
    let ed_ok = <[u8; 64]>::try_from(ed.as_slice()).ok().is_some_and(|s| VerifyingKey::from_bytes(&k.ed_pub).is_ok_and(|vk| vk.verify_strict(msg.as_bytes(), &Signature::from_bytes(&s)).is_ok()));
    let pq_ok = <[u8; m::SIG_LEN]>::try_from(pq.as_slice()).ok().is_some_and(|s| m::PublicKey::try_from_bytes(k.pq_pub).is_ok_and(|pk| pk.verify(msg.as_bytes(), &s, c::PQ_CTX)));
    ed_ok && pq_ok
}

/// HMAC-SHA256 of `msg` with `key` (the E90 session key bytes: the hex text as UTF-8, exactly what the browser kernel uses). None only if the key is unusable.
pub fn mac_hex(key: &[u8], msg: &str) -> Option<String> {
    let mut m = <Hmac<Sha256> as Mac>::new_from_slice(key).ok()?;
    m.update(msg.as_bytes());
    Some(c::hex_encode(&m.finalize().into_bytes()))
}

/// THE SEAL: HMAC-SHA512 with the session key over SHA-256 AND SHA-512 of the answer bytes plus the signature text and the mac text ("v2.<128 hex>").
/// None only if the key is unusable. Made only when the mac exists (same session key), so an answer never carries a seal without its mac.
pub fn seal_text(key: &[u8], method: &str, path: &str, nonce: &str, ts: i64, body: &[u8], sig_header: &str, mac_header: &str) -> Option<String> {
    let msg = c::seal_message(method, path, nonce, ts, &c::hex_encode(&Sha256::digest(body)), &c::hex_encode(&Sha512::digest(body)), sig_header, mac_header);
    let mut m = <Hmac<Sha512> as Mac>::new_from_slice(key).ok()?;
    m.update(msg.as_bytes());
    Some(c::format_seal(&c::hex_encode(&m.finalize().into_bytes())))
}

#[cfg(test)]
pub const TEST_TICKET: &str = "v1.11111111-2222-3333-4444-555555555555.4102444800.00112233aabbccdd.kid1.deadbeef";
#[cfg(test)]
pub const TEST_SESSION_KEY: &[u8] = b"0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";

/// The session key of a ticket: the database checks the ticket (E91), wtrpc_glue keeps the answer in memory until the ticket ends. Anything wrong => None (no MAC).
async fn resolve_key(ticket: &str, host: &str) -> Option<Vec<u8>> {
    #[cfg(test)]
    {
        if ticket == TEST_TICKET && host == "anexomail.com" {
            return Some(TEST_SESSION_KEY.to_vec());
        }
        if ticket.starts_with("v1.test-") {
            return None;
        }
    }
    crate::wtrpc_glue::session_key(ticket, host).await
}

/// AW-HTTPSIG (22 Dec 2026): the three RFC 9421 / RFC 9530 fields of one answer (Content-Digest, Signature-Input, Signature).
pub struct H9421 {
    pub digest: String,
    pub input: String,
    pub signature: String,
}

/// LITERAL RFC 9421 response signature of one answer, twice: label ax = Ed25519, label axpq = ML-DSA-65 (FIPS 204, hedged, own context), both over the RFC 9421
/// signature base of ansign_core::h9421_base (status, content type, RFC 9530 digest with SHA-256 AND SHA-512 of the exact bytes, and the request line of the call).
/// `rnd` = None gives the normal hedged ML-DSA signature; Some(seed) is for tests only. None = anything not in its exact shape: the answer then carries none of the fields.
pub fn sign_9421(k: &Keys, status: u16, path: &str, nonce: &str, created: i64, body: &[u8], rnd: Option<[u8; 32]>) -> Option<H9421> {
    let digest = c::h9421_content_digest(&Sha256::digest(body), &Sha512::digest(body))?;
    let (ed_params, pq_params) = (c::h9421_params(false, created, nonce, &k.kid)?, c::h9421_params(true, created, nonce, &k.kid)?);
    let (ed_base, pq_base) = (c::h9421_base(status, &digest, path, &ed_params)?, c::h9421_base(status, &digest, path, &pq_params)?);
    let ed_sig = k.ed.sign(ed_base.as_bytes()).to_bytes();
    let pq_sig: [u8; m::SIG_LEN] = match rnd {
        None => k.pq.try_sign(pq_base.as_bytes(), c::H9421_PQ_CTX).ok()?,
        Some(r) => k.pq.try_sign_with_seed(&r, pq_base.as_bytes(), c::H9421_PQ_CTX).ok()?,
    };
    Some(H9421 { digest, input: c::h9421_signature_input(&ed_params, &pq_params), signature: c::h9421_signature(&ed_sig, &pq_sig)? })
}

/// K11.2 E284 writer: the key id of the answer keys (the receipt names it in its RFC 9421 keyid). None = signing off.
pub(crate) fn answer_kid() -> Option<String> {
    keys().map(|k| k.kid.clone())
}

/// The same three fields for an answer that travels over WebTransport (the frame carries them as text). None = not a signed door, a malformed nonce, a too large
/// answer or signing off: the frame then goes without them and a browser that asked refuses the answer.
pub(crate) fn sign_9421_for_wt(proc_name: &str, nonce: &str, status: u16, body: &[u8]) -> Option<H9421> {
    let path = format!("/rpc/{proc_name}");
    if !c::is_signed_path(&path) || !c::valid_nonce(nonce) || body.len() > c::MAX_BODY {
        return None;
    }
    sign_9421(keys()?, status, &path, nonce, now_s(), body, None)
}

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn keys_page() -> Response {
    let Some(k) = keys() else {
        return (StatusCode::SERVICE_UNAVAILABLE, [(header::CACHE_CONTROL, "no-store")], "{\"error\":\"answer_signing_off\"}").into_response();
    };
    let body = format!(
        "{{\"alg\":\"{}\",\"kid\":\"{}\",\"ed25519\":\"{}\",\"ml_dsa_65\":\"{}\",\"ctx\":\"{}\",\"header\":\"{}\",\"wt\":1,\"pre\":1,\"acct\":1,\"price\":1,\"movein\":1,\"k2\":1,\"k3\":1,\"k4\":1,\"seal\":\"{}\",\"h9421\":1}}",
        c::ALG, k.kid, c::b64url_encode(&k.ed_pub), c::b64url_encode(&k.pq_pub), c::DOMAIN, c::SIG_HEADER, c::SEAL_ALG
    );
    ([(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response()
}

async fn sign_response(res: Response, path: &str, nonce: &str, key: Option<Vec<u8>>, want_9421: bool, token: Option<String>) -> Response {
    let Some(k) = keys() else { return res };
    let (mut parts, body) = res.into_parts();
    let Ok(bytes) = to_bytes(body, c::MAX_BODY).await else {
        return (StatusCode::BAD_GATEWAY, [(header::CACHE_CONTROL, "no-store")], "{\"error\":{\"code\":\"answer_too_large\"}}").into_response();
    };
    let ts = now_s();
    if let Some(h) = sign_header(k, "POST", path, nonce, ts, &bytes, None) {
        if let Some(key) = key.as_deref() {
            let msg = c::mac_message("POST", path, nonce, ts, &c::hex_encode(&Sha256::digest(&bytes)), &h);
            if let Some(mac) = mac_hex(key, &msg) {
                let mac_text = c::format_mac(&mac);
                // the seal (SHA-256 AND SHA-512 under HMAC-SHA512) rides beside the mac
                if let Some(seal) = seal_text(key, "POST", path, nonce, ts, &bytes, &h, &mac_text) {
                    if let Ok(v) = HeaderValue::from_str(&seal) {
                        parts.headers.insert(c::SEAL_HEADER, v);
                    }
                }
                if let Ok(v) = HeaderValue::from_str(&mac_text) {
                    parts.headers.insert(c::MAC_HEADER, v);
                }
            }
        }
        if let Ok(v) = HeaderValue::from_str(&h) {
            parts.headers.insert(c::SIG_HEADER, v);
        }
        offer_receipt(token.as_deref(), path, nonce, parts.status.as_u16(), &bytes);
    }
    // AW-HTTPSIG: the browser asked with Accept-Signature (RFC 9421 section 5.1): the answer also carries Content-Digest, Signature-Input and Signature.
    // Only a JSON answer is signed this way (the covered content type is fixed); a missing content type is the JSON one every door sends.
    // REVIEW FIX: an answer that carries a Content-Digest must reach the browser as the same bytes, so it also says no-transform (RFC 9111);
    // the front server then does not compress it (RFC 9530: the digest covers the content as it is sent).
    let mut signed_9421 = false;
    if want_9421 {
        let ct_ok = match parts.headers.get(header::CONTENT_TYPE).map(|v| v.to_str().unwrap_or("")) {
            None => {
                parts.headers.insert(header::CONTENT_TYPE, HeaderValue::from_static(c::H9421_CT));
                true
            }
            Some(v) => v == c::H9421_CT,
        };
        if ct_ok {
            if let Some(h) = sign_9421(k, parts.status.as_u16(), path, nonce, ts, &bytes, None) {
                if let (Ok(d), Ok(i), Ok(s)) = (HeaderValue::from_str(&h.digest), HeaderValue::from_str(&h.input), HeaderValue::from_str(&h.signature)) {
                    parts.headers.insert(c::H9421_DIGEST_HEADER, d);
                    parts.headers.insert(c::H9421_INPUT_HEADER, i);
                    parts.headers.insert(c::H9421_SIG_HEADER, s);
                    signed_9421 = true;
                }
            }
        }
    }
    parts.headers.insert(header::CACHE_CONTROL, HeaderValue::from_static(if signed_9421 { "no-store, no-transform" } else { "no-store" }));
    Response::from_parts(parts, Body::from(bytes))
}

/// ORG-S3W (13 Dec 2026, his word: the footer promise is WebTransport, join it with HTTP/3): the SAME signature and the SAME HMAC for an answer that travels over
/// WebTransport. The signed text is the one of the HTTP road (door path, the call's nonce, time, SHA-256 of the answer bytes), so the browser kernel checks one thing
/// whatever the road. None = this door is not a signed door, the nonce is malformed, the answer is too large or signing is off: the caller then sends the plain frame
/// and the browser asks again over the signed HTTP/3 call. The second value is the mac text (None when the ticket is missing or unknown: the browser refuses that answer).
pub(crate) async fn sign_for_wt(proc_name: &str, nonce: &str, ticket: Option<&str>, host: &str, body: &[u8]) -> Option<(String, Option<String>, Option<String>)> {
    let path = format!("/rpc/{proc_name}");
    if !c::is_signed_path(&path) || !c::valid_nonce(nonce) || body.len() > c::MAX_BODY {
        return None;
    }
    let k = keys()?;
    let key = match ticket.filter(|t| c::valid_ticket(t)) {
        Some(t) if c::valid_host(host) => resolve_key(t, host).await,
        _ => None,
    };
    let ts = now_s();
    let (sig, mac) = wt_sign_with(k, &path, nonce, ts, body, key.as_deref(), None)?;
    // the seal exists only together with the mac (same session key)
    let seal = match (key.as_deref(), mac.as_deref()) {
        (Some(key), Some(mac)) => seal_text(key, "POST", &path, nonce, ts, body, &sig, mac),
        _ => None,
    };
    Some((sig, mac, seal))
}

/// The pure part of sign_for_wt (tests call it with fixed keys and a fixed time).
pub fn wt_sign_with(k: &Keys, path: &str, nonce: &str, ts: i64, body: &[u8], key: Option<&[u8]>, rnd: Option<[u8; 32]>) -> Option<(String, Option<String>)> {
    let h = sign_header(k, "POST", path, nonce, ts, body, rnd)?;
    let mac = key.and_then(|key| {
        let msg = c::mac_message("POST", path, nonce, ts, &c::hex_encode(&Sha256::digest(body)), &h);
        mac_hex(key, &msg).map(|m| c::format_mac(&m))
    });
    Some((h, mac))
}

/// The layer. GET /rpc/answer-keys answers by itself; a POST on a signed door that carries a valid one-call nonce gets its answer signed; everything else passes untouched.
pub async fn mw(req: Request, next: Next) -> Response {
    let path = req.uri().path().to_string();
    if req.method() == Method::GET && path == c::KEYS_PATH {
        return keys_page();
    }
    let nonce = if req.method() == Method::POST && c::is_signed_path(&path) {
        req.headers().get(c::NONCE_HEADER).and_then(|v| v.to_str().ok()).filter(|n| c::valid_nonce(n)).map(str::to_string)
    } else {
        None
    };
    // The session key is looked up only for a call that asks for a signature AND carries a well-formed ticket; the host is the one the browser asked the ticket for.
    let key = match nonce {
        Some(_) => {
            let ticket = req.headers().get(c::TICKET_HEADER).and_then(|v| v.to_str().ok()).filter(|t| c::valid_ticket(t)).map(str::to_string);
            let origin = req.headers().get(header::ORIGIN).and_then(|v| v.to_str().ok());
            let authority = req.headers().get(header::HOST).and_then(|v| v.to_str().ok()).unwrap_or("");
            let host = crate::wtrpc_glue::host_of(origin, authority);
            match ticket {
                Some(t) if c::valid_host(&host) => resolve_key(&t, &host).await,
                _ => None,
            }
        }
        None => None,
    };
    // AW-HTTPSIG: the exact Accept-Signature ask (anything else is not an ask).
    let want_9421 = nonce.is_some() && req.headers().get(c::H9421_ACCEPT_HEADER).and_then(|v| v.to_str().ok()).is_some_and(c::h9421_asked);
    // K11.2 E284 writer: the caller's bearer token is handed on only when a receipt hook exists and the answer is signed
    let token = match (nonce.is_some(), RECEIPT_HOOK.get()) {
        (true, Some(_)) => req.headers().get(header::AUTHORIZATION).and_then(|v| v.to_str().ok()).and_then(|v| v.strip_prefix("Bearer ")).map(str::to_string),
        _ => None,
    };
    let res = next.run(req).await;
    match nonce {
        Some(n) => sign_response(res, &path, &n, key, want_9421, token).await,
        None => res,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use ed25519_dalek::{Signature, VerifyingKey};
    use fips204::traits::Verifier;

    const NONCE: &str = "00112233445566778899aabbccddeeff";

    /// True when a signed door answers WITHOUT a mac header (and still with a signature) for this ticket header.
    async fn r_no_mac(cli: &reqwest::Client, base: &str, ticket: Option<&str>) -> bool {
        let mut rq = cli.post(format!("{base}/rpc/dashboard.summary")).header(c::NONCE_HEADER, NONCE).header("origin", "https://anexomail.com").body("{}");
        if let Some(t) = ticket { rq = rq.header(c::TICKET_HEADER, t); }
        let r = rq.send().await.unwrap();
        r.headers().get(c::MAC_HEADER).is_none() && r.headers().get(c::SEAL_HEADER).is_none() && r.headers().get(c::SIG_HEADER).is_some()
    }

    fn fixed() -> Keys {
        keys_from_seeds(&[7u8; 32], &[9u8; 32])
    }

    fn check(k: &Keys, method: &str, path: &str, nonce: &str, now: i64, body: &[u8], header: &str) -> bool {
        let Some((kid, ts, ed, pq)) = c::parse_header(header) else { return false };
        if kid != kid_of(&k.ed_pub, &k.pq_pub) || !c::within_window(now, ts) { return false; }
        let msg = c::message(method, path, nonce, ts, &c::hex_encode(&Sha256::digest(body)));
        let ed_ok = <[u8; 64]>::try_from(ed.as_slice()).ok().is_some_and(|s| VerifyingKey::from_bytes(&k.ed_pub).unwrap().verify_strict(msg.as_bytes(), &Signature::from_bytes(&s)).is_ok());
        let pq_ok = <[u8; m::SIG_LEN]>::try_from(pq.as_slice()).ok().is_some_and(|s| m::PublicKey::try_from_bytes(k.pq_pub).unwrap().verify(msg.as_bytes(), &s, c::PQ_CTX));
        ed_ok && pq_ok
    }

    #[test]
    fn both_signatures_verify_and_one_changed_byte_breaks_them() {
        let k = fixed();
        let body = b"{\"result\":{\"data\":{\"unread\":3}}}";
        let h = sign_header(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, None).unwrap();
        assert!(check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_010, body, &h));
        assert!(!check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_010, b"{\"result\":{\"data\":{\"unread\":4}}}", &h), "a changed body");
        assert!(!check(&k, "POST", "/rpc/dashboard.activity", NONCE, 1_700_000_010, body, &h), "another door");
        assert!(!check(&k, "POST", "/rpc/dashboard.summary", "ffeeddccbbaa99887766554433221100", 1_700_000_010, body, &h), "another call's nonce");
        assert!(!check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000 + c::SKEW_S + 1, body, &h), "too old");
    }

    #[test]
    fn stripping_or_damaging_either_half_refuses() {
        let k = fixed();
        let body = b"x";
        let h = sign_header(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, None).unwrap();
        let p: Vec<&str> = h.split('.').collect();
        let bad_ed = format!("{}.{}.{}.{}.{}", p[0], p[1], p[2], c::b64url_encode(&[0u8; 64]), p[4]);
        assert!(!check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, &bad_ed), "ed half forged");
        let bad_pq = format!("{}.{}.{}.{}.{}", p[0], p[1], p[2], p[3], c::b64url_encode(&[0u8; m::SIG_LEN]));
        assert!(!check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, &bad_pq), "pq half forged");
        let only_ed = format!("{}.{}.{}.{}.", p[0], p[1], p[2], p[3]);
        assert!(!check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, &only_ed), "pq half stripped");
    }

    #[test]
    fn the_key_id_follows_both_keys() {
        let a = keys_from_seeds(&[7u8; 32], &[9u8; 32]);
        let b = keys_from_seeds(&[7u8; 32], &[10u8; 32]);
        let d = keys_from_seeds(&[8u8; 32], &[9u8; 32]);
        assert!(c::valid_kid(&a.kid));
        assert_ne!(a.kid, b.kid);
        assert_ne!(a.kid, d.kid);
    }

    #[test]
    fn seed_files_are_made_once_with_mode_600_and_read_back() {
        use std::os::unix::fs::PermissionsExt;
        let dir = std::env::temp_dir().join(format!("ansign-t-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let f = dir.join("x.seed");
        let a = seed_from(&f).unwrap();
        assert_eq!(std::fs::metadata(&f).unwrap().permissions().mode() & 0o777, 0o600);
        assert_eq!(seed_from(&f).unwrap(), a, "second start reads the same seed");
        std::fs::write(&f, "not hex\n").unwrap();
        assert!(seed_from(&f).is_none(), "a damaged seed switches signing off, never a guess");
        let _ = std::fs::remove_dir_all(&dir);
    }

    /// Prints the cross-implementation vector the browser kernel test embeds (repeatable: fixed seeds and a fixed ML-DSA signing seed).
    #[test]
    fn print_vector_for_the_kernel() {
        let k = fixed();
        let body = b"{\"result\":{\"data\":{\"ok\":true}}}";
        let h = sign_header(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, Some([3u8; 32])).unwrap();
        println!("VECTOR_ED_PUB={}", c::b64url_encode(&k.ed_pub));
        println!("VECTOR_PQ_PUB={}", c::b64url_encode(&k.pq_pub));
        println!("VECTOR_NONCE={NONCE}");
        println!("VECTOR_BODY={}", String::from_utf8_lossy(body));
        println!("VECTOR_HEADER={h}");
        // P4-4: the browser kernel checks the HMAC the server made with the session key of a ticket (key text = hex string, used as UTF-8 bytes like the E90 request tag).
        let mac = mac_hex(TEST_SESSION_KEY, &c::mac_message("POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, &c::hex_encode(&Sha256::digest(body)), &h)).unwrap();
        println!("VECTOR_SESSION_KEY={}", std::str::from_utf8(TEST_SESSION_KEY).unwrap());
        println!("VECTOR_MAC={}", c::format_mac(&mac));
        println!("VECTOR_SEAL={}", seal_text(TEST_SESSION_KEY, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, &h, &c::format_mac(&mac)).unwrap());
        assert!(check(&k, "POST", "/rpc/dashboard.summary", NONCE, 1_700_000_000, body, &h));
    }

    /// ORG-S1 review: the same cross-implementation vector for an Org door whose name has capital letters (the screens call org.members.blastRadius, org.breakGlass.grant, org.privilegeRadar):
    /// the server code signs it, the browser kernel must accept it. Printed for web-wasm/src/answer_vector_org.txt (fixed seeds, so repeatable).
    #[test]
    fn print_org_vector_for_the_kernel() {
        let k = fixed();
        let path = "/rpc/org.members.blastRadius";
        let body = b"{\"result\":{\"data\":{\"ok\":true,\"org\":1}}}";
        let h = sign_header(&k, "POST", path, NONCE, 1_700_000_000, body, Some([5u8; 32])).unwrap();
        println!("VECTOR_ED_PUB={}", c::b64url_encode(&k.ed_pub));
        println!("VECTOR_PQ_PUB={}", c::b64url_encode(&k.pq_pub));
        println!("VECTOR_PATH={path}");
        println!("VECTOR_NONCE={NONCE}");
        println!("VECTOR_BODY={}", String::from_utf8_lossy(body));
        println!("VECTOR_HEADER={h}");
        let mac = mac_hex(TEST_SESSION_KEY, &c::mac_message("POST", path, NONCE, 1_700_000_000, &c::hex_encode(&Sha256::digest(body)), &h)).unwrap();
        println!("VECTOR_SESSION_KEY={}", std::str::from_utf8(TEST_SESSION_KEY).unwrap());
        println!("VECTOR_MAC={}", c::format_mac(&mac));
        println!("VECTOR_SEAL={}", seal_text(TEST_SESSION_KEY, "POST", path, NONCE, 1_700_000_000, body, &h, &c::format_mac(&mac)).unwrap());
        assert!(c::is_signed_path(path), "the Org door is a signed door");
        assert!(check(&k, "POST", path, NONCE, 1_700_000_000, body, &h));
    }

    /// S1b: the cross vector for a sign-in door (no session key: two signatures only), written to web-wasm/src/answer_vector_signin.txt.
    #[test]
    fn print_signin_vector_for_the_kernel() {
        let k = fixed();
        let path = "/rpc/auth.login";
        let body = b"{\"result\":{\"data\":{\"token\":\"h.e30.sig\",\"refresh_token\":\"r1\",\"expires_at\":1800000000,\"user\":{\"id\":\"u1\"}}}}";
        let h = sign_header(&k, "POST", path, NONCE, 1_700_000_000, body, Some([6u8; 32])).unwrap();
        println!("VECTOR_ED_PUB={}", c::b64url_encode(&k.ed_pub));
        println!("VECTOR_PQ_PUB={}", c::b64url_encode(&k.pq_pub));
        println!("VECTOR_PATH={path}");
        println!("VECTOR_NONCE={NONCE}");
        println!("VECTOR_BODY={}", String::from_utf8_lossy(body));
        println!("VECTOR_HEADER={h}");
        assert!(c::is_signed_path(path), "the sign-in door is a signed door");
        assert!(check(&k, "POST", path, NONCE, 1_700_000_000, body, &h));
    }

    /// The real layer on a real HTTP server: keys page, a signed door with a nonce, a door without a nonce, a door that is not signed, and a bad nonce.
    #[tokio::test]
    async fn the_layer_signs_only_signed_doors_that_carry_a_nonce() {
        let dir = std::env::temp_dir().join(format!("ansign-mw-{}", std::process::id()));
        // SAFETY: this is the only test that touches the key folder and it runs before the keys are first loaded in this process.
        unsafe { std::env::set_var("ANEXO_ANSWER_KEY_DIR", &dir) };
        let app = axum::Router::new()
            .route("/rpc/{proc}", axum::routing::post(|| async { "{\"result\":{\"data\":{\"n\":1}}}" }))
            .layer(axum::middleware::from_fn(mw));
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = l.local_addr().unwrap();
        tokio::spawn(async move { axum::serve(l, app).await.unwrap() });
        let cli = reqwest::Client::new();
        let base = format!("http://{addr}");

        let keys: serde_json::Value = cli.get(format!("{base}/rpc/answer-keys")).send().await.unwrap().json().await.unwrap();
        assert_eq!(keys["alg"], "ed25519+ml-dsa-65");
        let kid = keys["kid"].as_str().unwrap().to_string();
        assert!(c::valid_kid(&kid));
        let ed_pub = c::b64url_decode(keys["ed25519"].as_str().unwrap()).unwrap();
        let pq_pub = c::b64url_decode(keys["ml_dsa_65"].as_str().unwrap()).unwrap();
        assert_eq!(kid_of(&ed_pub, &pq_pub), kid, "the browser can recompute the key id from the keys");

        let r = cli.post(format!("{base}/rpc/dashboard.summary")).header(c::NONCE_HEADER, NONCE).body("{}").send().await.unwrap();
        let hdr = r.headers().get(c::SIG_HEADER).expect("signed").to_str().unwrap().to_string();
        let body = r.bytes().await.unwrap();
        let (hk, ts, ed, pq) = c::parse_header(&hdr).unwrap();
        assert_eq!(hk, kid);
        let msg = c::message("POST", "/rpc/dashboard.summary", NONCE, ts, &c::hex_encode(&Sha256::digest(&body)));
        let vk = VerifyingKey::from_bytes(&<[u8; 32]>::try_from(ed_pub.as_slice()).unwrap()).unwrap();
        assert!(vk.verify_strict(msg.as_bytes(), &Signature::from_bytes(&<[u8; 64]>::try_from(ed.as_slice()).unwrap())).is_ok());
        let pk = m::PublicKey::try_from_bytes(<[u8; m::PK_LEN]>::try_from(pq_pub.as_slice()).unwrap()).unwrap();
        assert!(pk.verify(msg.as_bytes(), &<[u8; m::SIG_LEN]>::try_from(pq.as_slice()).unwrap(), c::PQ_CTX));

        // P4-4: no ticket => signed but NO mac (the browser refuses it); a bad ticket => no mac; the good ticket => a mac that verifies and breaks with any change.
        assert!(r_no_mac(&cli, &base, None).await, "no ticket, no mac");
        assert!(r_no_mac(&cli, &base, Some("v1.test-a.b.c.d.e")).await, "a ticket the database does not know, no mac");
        assert!(r_no_mac(&cli, &base, Some("not a ticket")).await, "a malformed ticket, no mac");
        let r = cli.post(format!("{base}/rpc/dashboard.summary")).header(c::NONCE_HEADER, NONCE).header(c::TICKET_HEADER, TEST_TICKET).header("origin", "https://anexomail.com").body("{}").send().await.unwrap();
        let sig = r.headers().get(c::SIG_HEADER).unwrap().to_str().unwrap().to_string();
        let mac_h = r.headers().get(c::MAC_HEADER).expect("a mac for a good ticket").to_str().unwrap().to_string();
        // THE SEAL rides with the mac on the HTTP road, and the key page says so
        let seal_h = r.headers().get(c::SEAL_HEADER).expect("a seal beside the mac").to_str().unwrap().to_string();
        assert!(c::parse_seal(&seal_h).is_some(), "v2 and 128 hex");
        assert_eq!(keys["seal"].as_str(), Some(c::SEAL_ALG));
        assert_eq!(keys["pre"].as_i64(), Some(1), "the key page says the sign-in doors are signed (S1b)");
        assert_eq!(keys["acct"].as_i64(), Some(1), "the key page says the account doors of S2 and S3 are here");
        assert_eq!(keys["price"].as_i64(), Some(1), "F6: the key page says the plan and price answer is signed");
        assert_eq!(keys["movein"].as_i64(), Some(1), "M3: the key page says the customer Move-In doors are signed");
        assert_eq!(keys["k2"].as_i64(), Some(1), "K11.2: the key page says every remaining awam door is signed (SIGNED_EXACT_K2 and SIGNED_EXACT_K2P)");
        assert_eq!(keys["k4"].as_i64(), Some(1), "1 Jan 2027: the checkout, invoice and integration doors are signed");
        assert_eq!(keys["k3"].as_i64(), Some(1), "K11.3.D: the key page says the last moved doors are signed (SIGNED_EXACT_K3 and SIGNED_EXACT_K3P)");
        assert!(r_no_mac(&cli, &base, None).await, "no ticket: no mac");
        let body2 = r.bytes().await.unwrap();
        let (_, ts2, _, _) = c::parse_header(&sig).unwrap();
        let want = mac_hex(TEST_SESSION_KEY, &c::mac_message("POST", "/rpc/dashboard.summary", NONCE, ts2, &c::hex_encode(&Sha256::digest(&body2)), &sig)).unwrap();
        assert_eq!(c::parse_mac(&mac_h), Some(want.as_str()), "the mac verifies with the session key");
        let other_body = mac_hex(TEST_SESSION_KEY, &c::mac_message("POST", "/rpc/dashboard.summary", NONCE, ts2, &c::hex_encode(&Sha256::digest(b"{}")), &sig)).unwrap();
        let other_sig = mac_hex(TEST_SESSION_KEY, &c::mac_message("POST", "/rpc/dashboard.summary", NONCE, ts2, &c::hex_encode(&Sha256::digest(&body2)), "v1.x.1.a.b")).unwrap();
        let other_key = mac_hex(b"another session key", &c::mac_message("POST", "/rpc/dashboard.summary", NONCE, ts2, &c::hex_encode(&Sha256::digest(&body2)), &sig)).unwrap();
        for (what, bad) in [("another body", other_body), ("another signature header", other_sig), ("another session key", other_key)] {
            assert_ne!(c::parse_mac(&mac_h), Some(bad.as_str()), "{what} must break the mac");
        }
        // a door that is not signed never gets a mac, even with a good ticket
        let r = cli.post(format!("{base}/rpc/chat.unread")).header(c::NONCE_HEADER, NONCE).header(c::TICKET_HEADER, TEST_TICKET).header("origin", "https://anexomail.com").body("{}").send().await.unwrap();
        assert!(r.headers().get(c::MAC_HEADER).is_none() && r.headers().get(c::SIG_HEADER).is_none());

        // ORG-S1: an Org door with a good nonce is signed and carries the mac with a ticket; a look-alike door is not
        let r = cli.post(format!("{base}/rpc/org.overview")).header(c::NONCE_HEADER, NONCE).header(c::TICKET_HEADER, TEST_TICKET).header("origin", "https://anexomail.com").body("{}").send().await.unwrap();
        assert!(r.headers().get(c::SIG_HEADER).is_some() && r.headers().get(c::MAC_HEADER).is_some(), "an Org door must be signed and carry the mac");
        assert_eq!(r.text().await.unwrap(), "{\"result\":{\"data\":{\"n\":1}}}", "the Org body is never changed");
        let r = cli.post(format!("{base}/rpc/organisation.list")).header(c::NONCE_HEADER, NONCE).header(c::TICKET_HEADER, TEST_TICKET).header("origin", "https://anexomail.com").body("{}").send().await.unwrap();
        assert!(r.headers().get(c::SIG_HEADER).is_none() && r.headers().get(c::MAC_HEADER).is_none(), "organisation.* is not an Org door");

        for (path, nonce) in [("/rpc/dashboard.summary", None), ("/rpc/chat.unread", Some(NONCE)), ("/rpc/dashboard.summary", Some("BAD")), ("/rpc/org.overview", None), ("/rpc/org.overview", Some("BAD"))] {
            let mut rq = cli.post(format!("{base}{path}")).body("{}");
            if let Some(n) = nonce { rq = rq.header(c::NONCE_HEADER, n); }
            let r = rq.send().await.unwrap();
            assert!(r.headers().get(c::SIG_HEADER).is_none(), "{path} {nonce:?} must go out unsigned");
            assert_eq!(r.text().await.unwrap(), "{\"result\":{\"data\":{\"n\":1}}}", "the body is never changed");
        }
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn orgs3w_the_webtransport_answer_carries_the_same_proofs_as_the_http_answer() {
        let k = fixed();
        let body = b"{\"result\":{\"data\":{\"seats\":1}}}";
        let (sig, mac) = wt_sign_with(&k, "/rpc/org.overview", NONCE, 1_700_000_000, body, Some(TEST_SESSION_KEY), Some([3u8; 32])).unwrap();
        assert!(check(&k, "POST", "/rpc/org.overview", NONCE, 1_700_000_005, body, &sig), "both signatures verify");
        assert!(!check(&k, "POST", "/rpc/org.roles", NONCE, 1_700_000_005, body, &sig), "another door");
        assert!(!check(&k, "POST", "/rpc/org.overview", NONCE, 1_700_000_005, b"{\"result\":{\"data\":{\"seats\":2}}}", &sig), "a changed number");
        // the mac equals the one the HTTP road would send for the same answer
        let want = c::format_mac(&mac_hex(TEST_SESSION_KEY, &c::mac_message("POST", "/rpc/org.overview", NONCE, 1_700_000_000, &c::hex_encode(&Sha256::digest(body)), &sig)).unwrap());
        assert_eq!(mac.as_deref(), Some(want.as_str()));
        let (_, no_mac) = wt_sign_with(&k, "/rpc/org.overview", NONCE, 1_700_000_000, body, None, Some([3u8; 32])).unwrap();
        assert!(no_mac.is_none(), "no session key, no mac (the browser refuses such an answer)");
        // the frame the browser gets is well formed and carries exactly the signed bytes
        let f = crate::wtrpc_core::signed_frame(200, &c::b64url_encode(body), &sig, mac.as_deref()).unwrap();
        let v: serde_json::Value = serde_json::from_str(&f).unwrap();
        assert_eq!(v["status"], 200);
        assert_eq!(c::b64url_decode(v["raw"].as_str().unwrap()).unwrap(), body);
        assert_eq!(v["sig"].as_str().unwrap(), sig);
    }

    #[tokio::test]
    async fn orgs3w_only_a_signed_door_with_a_good_nonce_is_signed_over_webtransport() {
        assert!(sign_for_wt("chat.unread", NONCE, Some(TEST_TICKET), "anexomail.com", b"{}").await.is_none(), "not a signed door");
        assert!(sign_for_wt("organisation.overview", NONCE, Some(TEST_TICKET), "anexomail.com", b"{}").await.is_none(), "a look-alike name");
        assert!(sign_for_wt("org.overview", "0011", Some(TEST_TICKET), "anexomail.com", b"{}").await.is_none(), "a malformed nonce");
        assert!(sign_for_wt("org.overview", NONCE, Some(TEST_TICKET), "anexomail.com", &vec![b'x'; c::MAX_BODY + 1]).await.is_none(), "too large");
    }

    #[test]
    fn the_seal_binds_sha256_and_sha512_of_the_answer_to_the_other_proofs() {
        let k = fixed();
        let path = "/rpc/mail.counts";
        let body = b"{\"result\":{\"data\":{\"unread\":3}}}";
        let ts = 1_700_000_000;
        let (sig, mac) = wt_sign_with(&k, path, NONCE, ts, body, Some(TEST_SESSION_KEY), Some([3u8; 32])).unwrap();
        let mac = mac.unwrap();
        let seal = seal_text(TEST_SESSION_KEY, "POST", path, NONCE, ts, body, &sig, &mac).unwrap();
        let hex = c::parse_seal(&seal).expect("v2 and 128 hex");
        // recompute by hand: HMAC-SHA512 over the text with BOTH digests
        let msg = c::seal_message("POST", path, NONCE, ts, &c::hex_encode(&Sha256::digest(body)), &c::hex_encode(&Sha512::digest(body)), &sig, &mac);
        let mut m = <Hmac<Sha512> as Mac>::new_from_slice(TEST_SESSION_KEY).unwrap();
        m.update(msg.as_bytes());
        assert_eq!(hex, c::hex_encode(&m.finalize().into_bytes()));
        // every input changes the seal
        let other = |b: &[u8], p: &str, n: &str, t: i64, s: &str, mc: &str, key: &[u8]| seal_text(key, "POST", p, n, t, b, s, mc).unwrap();
        assert_ne!(seal, other(b"{\"result\":{\"data\":{\"unread\":4}}}", path, NONCE, ts, &sig, &mac, TEST_SESSION_KEY), "a changed answer");
        assert_ne!(seal, other(body, "/rpc/mail.labels", NONCE, ts, &sig, &mac, TEST_SESSION_KEY), "another door");
        assert_ne!(seal, other(body, path, "ffeeddccbbaa99887766554433221100", ts, &sig, &mac, TEST_SESSION_KEY), "another call");
        assert_ne!(seal, other(body, path, NONCE, ts + 1, &sig, &mac, TEST_SESSION_KEY), "another time");
        assert_ne!(seal, other(body, path, NONCE, ts, "v1.x.1.a.b", &mac, TEST_SESSION_KEY), "another signature text");
        assert_ne!(seal, other(body, path, NONCE, ts, &sig, "v1.00", TEST_SESSION_KEY), "another mac text");
        assert_ne!(seal, other(body, path, NONCE, ts, &sig, &mac, b"another-session-key"), "another session key");
    }

    #[tokio::test]
    async fn the_webtransport_answer_carries_the_seal_only_with_its_mac() {
        // a signed door whose ticket is unknown: signature yes, mac no, seal no (the browser refuses such an answer)
        if keys().is_none() { return; }
        let (sig, mac, seal) = sign_for_wt("org.overview", NONCE, Some("v1.test-unknown"), "anexomail.com", b"{}").await.unwrap();
        assert!(!sig.is_empty() && mac.is_none() && seal.is_none());
        let (_, mac, seal) = sign_for_wt("org.overview", NONCE, Some(TEST_TICKET), "anexomail.com", b"{}").await.unwrap();
        assert!(mac.is_some() && seal.as_deref().and_then(c::parse_seal).is_some());
    }

    /// AW-HTTPSIG: an independent check of the three RFC 9421 fields (rebuilds the base from the fields, verifies BOTH members). Used by the tests below.
    fn check_9421(k: &Keys, status: u16, path: &str, nonce: &str, body: &[u8], h: &H9421) -> bool {
        let want = c::h9421_content_digest(&Sha256::digest(body), &Sha512::digest(body)).unwrap();
        if h.digest != want { return false; }
        let Some((ed_m, pq_m)) = h.input.split_once(", axpq=") else { return false };
        let Some(ed_params) = ed_m.strip_prefix("ax=") else { return false };
        let created: i64 = match ed_params.split(";created=").nth(1).and_then(|r| r.split(';').next()).and_then(|v| v.parse().ok()) { Some(v) => v, None => return false };
        if ed_params != c::h9421_params(false, created, nonce, &k.kid).unwrap() || pq_m != c::h9421_params(true, created, nonce, &k.kid).unwrap() { return false; }
        let Some((ed_s, pq_s)) = h.signature.split_once(", axpq=:") else { return false };
        let (Some(ed_b), Some(pq_b)) = (ed_s.strip_prefix("ax=:").and_then(|x| x.strip_suffix(':')), pq_s.strip_suffix(':')) else { return false };
        let std = |t: &str| c::b64url_decode(&t.trim_end_matches('=').replace('+', "-").replace('/', "_"));
        let (Some(ed), Some(pq)) = (std(ed_b), std(pq_b)) else { return false };
        let (eb, pb) = (c::h9421_base(status, &h.digest, path, ed_params).unwrap(), c::h9421_base(status, &h.digest, path, pq_m).unwrap());
        let ed_ok = <[u8; 64]>::try_from(ed.as_slice()).ok().is_some_and(|s| VerifyingKey::from_bytes(&k.ed_pub).unwrap().verify_strict(eb.as_bytes(), &Signature::from_bytes(&s)).is_ok());
        let pq_ok = <[u8; m::SIG_LEN]>::try_from(pq.as_slice()).ok().is_some_and(|s| m::PublicKey::try_from_bytes(k.pq_pub).unwrap().verify(pb.as_bytes(), &s, c::H9421_PQ_CTX));
        ed_ok && pq_ok
    }

    /// AW-HTTPSIG: the cross vector for the browser kernel (web-wasm/src/answer9421_vector.txt), made by THIS server code with fixed seeds.
    #[test]
    fn print_9421_vector_for_the_kernel() {
        let k = fixed();
        let path = "/rpc/org.members.blastRadius";
        let body = b"{\"result\":{\"data\":{\"ok\":true,\"org\":1}}}";
        let h = sign_9421(&k, 200, path, NONCE, 1_700_000_000, body, Some([11u8; 32])).unwrap();
        println!("VECTOR_ED_PUB={}", c::b64url_encode(&k.ed_pub));
        println!("VECTOR_PQ_PUB={}", c::b64url_encode(&k.pq_pub));
        println!("VECTOR_PATH={path}");
        println!("VECTOR_NONCE={NONCE}");
        println!("VECTOR_BODY={}", String::from_utf8_lossy(body));
        println!("VECTOR_DIGEST={}", h.digest);
        println!("VECTOR_INPUT={}", h.input);
        println!("VECTOR_SIGNATURE={}", h.signature);
        assert!(check_9421(&k, 200, path, NONCE, body, &h));
    }

    #[test]
    fn rfc9421_members_verify_and_every_change_is_refused() {
        let k = fixed();
        let (path, body) = ("/rpc/dashboard.summary", b"{\"result\":{\"data\":{\"n\":7}}}".as_slice());
        let h = sign_9421(&k, 200, path, NONCE, 1_800_000_000, body, Some([1u8; 32])).unwrap();
        assert!(check_9421(&k, 200, path, NONCE, body, &h), "the genuine answer");
        assert!(h.input.contains("alg=\"ed25519\"") && h.input.matches("alg=").count() == 1, "only the registered algorithm is named");
        assert!(h.digest.starts_with("sha-256=:") && h.digest.contains(", sha-512=:"));
        assert!(!check_9421(&k, 200, path, NONCE, b"{\"result\":{\"data\":{\"n\":8}}}", &h), "a changed number");
        assert!(!check_9421(&k, 409, path, NONCE, body, &h), "another status");
        assert!(!check_9421(&k, 200, "/rpc/dashboard.calendar", NONCE, body, &h), "another door");
        assert!(!check_9421(&k, 200, path, "ffeeddccbbaa99887766554433221100", body, &h), "another call");
        let other = keys_from_seeds(&[8u8; 32], &[9u8; 32]);
        assert!(!check_9421(&other, 200, path, NONCE, body, &h), "another key");
        // one member alone is never enough: swap each half with a signature made for another answer
        let h2 = sign_9421(&k, 200, path, NONCE, 1_800_000_000, b"{}", Some([1u8; 32])).unwrap();
        let (a_ed, a_pq) = h.signature.split_once(", ").unwrap();
        let (b_ed, b_pq) = h2.signature.split_once(", ").unwrap();
        for sig in [format!("{b_ed}, {a_pq}"), format!("{a_ed}, {b_pq}")] {
            assert!(!check_9421(&k, 200, path, NONCE, body, &H9421 { digest: h.digest.clone(), input: h.input.clone(), signature: sig }), "one forged member");
        }
        // the x-ax-sig ML-DSA signature can not stand in for the RFC 9421 member (own FIPS 204 context)
        assert_ne!(c::H9421_PQ_CTX, c::PQ_CTX);
        // not a signed door, a bad nonce, a bad status: nothing is made
        assert!(sign_9421(&k, 200, "/rpc/organisation.x", NONCE, 5, body, None).is_none());
        assert!(sign_9421(&k, 200, path, "short", 5, body, None).is_none() && sign_9421(&k, 42, path, NONCE, 5, body, None).is_none());
    }

    #[tokio::test]
    async fn rfc9421_fields_ride_only_when_asked_with_the_exact_accept_signature() {
        // the same key folder as the layer test (same process id), set before the keys are first loaded whichever test runs first
        let dir = std::env::temp_dir().join(format!("ansign-mw-{}", std::process::id()));
        unsafe { std::env::set_var("ANEXO_ANSWER_KEY_DIR", &dir) };
        let app = axum::Router::new()
            .route("/rpc/{proc}", axum::routing::post(|| async { ([(header::CONTENT_TYPE, "application/json")], "{\"result\":{\"data\":{\"n\":1}}}") }))
            .layer(axum::middleware::from_fn(mw));
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let base = format!("http://{}", l.local_addr().unwrap());
        tokio::spawn(async move { axum::serve(l, app).await.unwrap() });
        let cli = reqwest::Client::new();
        let ask = c::h9421_accept();
        let k = keys().expect("keys");
        let r = cli.post(format!("{base}/rpc/dashboard.summary")).header(c::NONCE_HEADER, NONCE).header(c::H9421_ACCEPT_HEADER, &ask).body("{}").send().await.unwrap();
        let status = r.status().as_u16();
        assert_eq!(r.headers().get(header::CACHE_CONTROL).unwrap(), "no-store, no-transform", "the front server must not compress what a digest covers");
        let g = |n: &str| r.headers().get(n).map(|v| v.to_str().unwrap().to_string());
        let (d, i, s) = (g("content-digest").expect("digest"), g("signature-input").expect("input"), g("signature").expect("signature"));
        assert!(r.headers().get(c::SIG_HEADER).is_some(), "the older proof stays beside it");
        let body = r.bytes().await.unwrap();
        assert!(check_9421(k, status, "/rpc/dashboard.summary", NONCE, &body, &H9421 { digest: d, input: i, signature: s }), "both members verify over the bytes that arrived");
        // not asked, asked with another text, or no nonce: none of the three fields
        for (nonce, accept) in [(Some(NONCE), None), (Some(NONCE), Some("ax=()")), (None, Some(ask.as_str()))] {
            let mut rq = cli.post(format!("{base}/rpc/dashboard.summary")).body("{}");
            if let Some(n) = nonce { rq = rq.header(c::NONCE_HEADER, n); }
            if let Some(a) = accept { rq = rq.header(c::H9421_ACCEPT_HEADER, a); }
            let r = rq.send().await.unwrap();
            assert!(r.headers().get("signature-input").is_none() && r.headers().get("signature").is_none() && r.headers().get("content-digest").is_none(), "{nonce:?} {accept:?}");
        }
        // a door that is not signed never gets them, even when asked
        let r = cli.post(format!("{base}/rpc/organisation.overview")).header(c::NONCE_HEADER, NONCE).header(c::H9421_ACCEPT_HEADER, &ask).body("{}").send().await.unwrap();
        assert!(r.headers().get("signature").is_none());
    }
}
