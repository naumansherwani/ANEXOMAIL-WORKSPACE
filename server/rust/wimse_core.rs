
// ============================================================================
// wimse_core.rs — WIMSE between our OWN programs (his 22 Dec 2026 09:21 word: "WIMSE ... YEH ABHI KE
// ABHI CODES LIKHO"). One file, byte-equal copies in server/rust/ (awam engine) and
// server/rust/polar-payment/ (Polar engine); a test keeps them equal.
//
// Pinned to: IETF draft-ietf-wimse-http-signature-09 (workload to workload, RFC 9421) and the
// Workload Identity Token of draft-ietf-wimse-workload-creds. Drafts: the covered list and the
// tag below are OUR pinned profile; no byte interop with another product is claimed.
//
//   Workload-Identity-Token: <WIT>      JWS compact, header {"alg":"EdDSA","typ":"wit+jwt","kid"},
//                                       claims {iss, sub, iat, exp, jti, cnf.jwk (OKP Ed25519)}
//   Content-Digest: sha-256=:...:       RFC 9530
//   Signature-Input: wimse=("@method" "@request-target" "content-digest" "workload-identity-token")
//                    ;created;expires;nonce;tag="wimse-workload-to-workload"
//   Signature: wimse=:<Ed25519 by the key in cnf.jwk>:
//
// The issuer signs the WIT with its own Ed25519 key; the receiver trusts ONLY the issuer public key
// it reads from its own file and ONLY the workload names listed for that door.
// ============================================================================
use base64::engine::general_purpose::{STANDARD as B64, URL_SAFE_NO_PAD as B64U};
use base64::Engine as _;
use ed25519_dalek::{Signature, Signer, SigningKey, VerifyingKey};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};

pub const WIT_TYP: &str = "wit+jwt";
pub const ISSUER: &str = "https://anexomail.com/wimse/issuer";
pub const TAG: &str = "wimse-workload-to-workload";
pub const COVERED: &str = "(\"@method\" \"@request-target\" \"content-digest\" \"workload-identity-token\")";
pub const WIT_MAX_LIFE: i64 = 3600;
pub const SIG_MAX_LIFE: i64 = 120;
pub const CLOCK_SKEW: i64 = 60;
pub const AWAM_ENGINE: &str = "wimse://anexomail.com/awam-engine";

#[derive(Debug, PartialEq)]
pub enum Fail {
    NoToken, TokenShape, TokenHeader, TokenSig, TokenTime, Issuer, NotAllowed, Cnf,
    NoDigest, DigestWrong, NoInput, InputShape, SigTime, Nonce, Replay, NoSig, SigBad,
}
impl Fail {
    pub fn code(&self) -> &'static str {
        match self {
            Fail::NoToken => "wimse_no_token", Fail::TokenShape => "wimse_token_shape",
            Fail::TokenHeader => "wimse_token_header", Fail::TokenSig => "wimse_token_signature",
            Fail::TokenTime => "wimse_token_time", Fail::Issuer => "wimse_issuer",
            Fail::NotAllowed => "wimse_workload_not_allowed", Fail::Cnf => "wimse_cnf",
            Fail::NoDigest => "wimse_no_digest", Fail::DigestWrong => "wimse_digest",
            Fail::NoInput => "wimse_no_signature_input", Fail::InputShape => "wimse_signature_input",
            Fail::SigTime => "wimse_signature_time", Fail::Nonce => "wimse_nonce",
            Fail::Replay => "wimse_replay", Fail::NoSig => "wimse_no_signature", Fail::SigBad => "wimse_signature",
        }
    }
}

pub fn kid_of(pk: &VerifyingKey) -> String {
    let h = Sha256::digest(pk.as_bytes());
    h[..8].iter().map(|b| format!("{b:02x}")).collect()
}

/// The workload name: wimse://anexomail.com/<lowercase letters, digits, hyphen>, nothing else.
pub fn workload_ok(sub: &str) -> bool {
    match sub.strip_prefix("wimse://anexomail.com/") {
        Some(n) => !n.is_empty() && n.len() <= 40 && n.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-'),
        None => false,
    }
}

pub fn nonce_ok(n: &str) -> bool {
    (16..=64).contains(&n.len()) && n.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

/// Issue a WIT for `sub` with the workload public key `wl`, signed by the issuer key.
pub fn issue_wit(issuer: &SigningKey, sub: &str, wl: &VerifyingKey, now: i64, life: i64, jti: &str) -> Result<String, Fail> {
    if !workload_ok(sub) || !nonce_ok(jti) || life <= 0 || life > WIT_MAX_LIFE { return Err(Fail::TokenShape); }
    let h = json!({"alg":"EdDSA","typ":WIT_TYP,"kid":kid_of(&issuer.verifying_key())});
    let c = json!({"iss":ISSUER,"sub":sub,"iat":now,"exp":now+life,"jti":jti,
        "cnf":{"jwk":{"kty":"OKP","crv":"Ed25519","x":B64U.encode(wl.as_bytes())}}});
    let si = format!("{}.{}", B64U.encode(h.to_string()), B64U.encode(c.to_string()));
    let sig = issuer.sign(si.as_bytes());
    Ok(format!("{si}.{}", B64U.encode(sig.to_bytes())))
}

pub fn content_digest(body: &[u8]) -> String { format!("sha-256=:{}:", B64.encode(Sha256::digest(body))) }

pub fn params(created: i64, nonce: &str) -> String {
    format!("{COVERED};created={created};expires={};nonce=\"{nonce}\";tag=\"{TAG}\"", created + SIG_MAX_LIFE)
}

/// RFC 9421 signature base for our pinned covered list.
pub fn base(method: &str, target: &str, digest: &str, wit: &str, params: &str) -> String {
    format!("\"@method\": {method}\n\"@request-target\": {target}\n\"content-digest\": {digest}\n\"workload-identity-token\": {wit}\n\"@signature-params\": {params}")
}

pub struct Headers { pub wit: String, pub digest: String, pub input: String, pub signature: String }

/// The sender's four headers for one request.
pub fn sign_request(wl: &SigningKey, wit: &str, method: &str, target: &str, body: &[u8], now: i64, nonce: &str) -> Result<Headers, Fail> {
    if !nonce_ok(nonce) { return Err(Fail::Nonce); }
    let digest = content_digest(body);
    let p = params(now, nonce);
    let sig = wl.sign(base(method, target, &digest, wit, &p).as_bytes());
    Ok(Headers { wit: wit.to_string(), digest, input: format!("wimse={p}"), signature: format!("wimse=:{}:", B64.encode(sig.to_bytes())) })
}

fn b64u_json(s: &str) -> Option<Value> { serde_json::from_slice(&B64U.decode(s).ok()?).ok() }

/// Read our exact Signature-Input: wimse=<COVERED>;created=N;expires=N;nonce="..";tag="..". Nothing else.
pub fn parse_input(v: &str) -> Option<(i64, i64, String)> {
    let rest = v.strip_prefix("wimse=")?.strip_prefix(COVERED)?;
    let rest = rest.strip_prefix(";created=")?;
    let (c, rest) = rest.split_once(";expires=")?;
    let (e, rest) = rest.split_once(";nonce=\"")?;
    let (n, rest) = rest.split_once('"')?;
    if rest != format!(";tag=\"{TAG}\"") { return None; }
    if c.is_empty() || e.is_empty() || !c.bytes().all(|b| b.is_ascii_digit()) || !e.bytes().all(|b| b.is_ascii_digit()) { return None; }
    Some((c.parse().ok()?, e.parse().ok()?, n.to_string()))
}

/// Verify one request. `allowed` = workload names this door accepts; `claim` = one-time nonce store.
#[allow(clippy::too_many_arguments)]
pub fn verify_request(
    issuer_pub: &VerifyingKey, allowed: &[&str], method: &str, target: &str, body: &[u8],
    wit: Option<&str>, digest: Option<&str>, input: Option<&str>, signature: Option<&str>,
    now: i64, claim: &mut dyn FnMut(&str, i64) -> bool,
) -> Result<String, Fail> {
    let wit = wit.ok_or(Fail::NoToken)?;
    let parts: Vec<&str> = wit.split('.').collect();
    if parts.len() != 3 || wit.len() > 4096 { return Err(Fail::TokenShape); }
    let h = b64u_json(parts[0]).ok_or(Fail::TokenShape)?;
    if h.get("alg").and_then(Value::as_str) != Some("EdDSA") || h.get("typ").and_then(Value::as_str) != Some(WIT_TYP)
        || h.get("kid").and_then(Value::as_str) != Some(kid_of(issuer_pub).as_str()) { return Err(Fail::TokenHeader); }
    let tsig = B64U.decode(parts[2]).ok().and_then(|b| Signature::from_slice(&b).ok()).ok_or(Fail::TokenSig)?;
    issuer_pub.verify_strict(format!("{}.{}", parts[0], parts[1]).as_bytes(), &tsig).map_err(|_| Fail::TokenSig)?;
    let c = b64u_json(parts[1]).ok_or(Fail::TokenShape)?;
    if c.get("iss").and_then(Value::as_str) != Some(ISSUER) { return Err(Fail::Issuer); }
    let sub = c.get("sub").and_then(Value::as_str).unwrap_or("");
    if !workload_ok(sub) || !allowed.contains(&sub) { return Err(Fail::NotAllowed); }
    let (iat, exp) = (c.get("iat").and_then(Value::as_i64).ok_or(Fail::TokenTime)?, c.get("exp").and_then(Value::as_i64).ok_or(Fail::TokenTime)?);
    if exp <= now || iat > now + CLOCK_SKEW || exp - iat > WIT_MAX_LIFE || exp <= iat { return Err(Fail::TokenTime); }
    let jwk = c.pointer("/cnf/jwk").ok_or(Fail::Cnf)?;
    if jwk.get("kty").and_then(Value::as_str) != Some("OKP") || jwk.get("crv").and_then(Value::as_str) != Some("Ed25519") { return Err(Fail::Cnf); }
    let x: [u8; 32] = jwk.get("x").and_then(Value::as_str).and_then(|s| B64U.decode(s).ok()).and_then(|b| b.try_into().ok()).ok_or(Fail::Cnf)?;
    let wl = VerifyingKey::from_bytes(&x).map_err(|_| Fail::Cnf)?;
    let digest = digest.ok_or(Fail::NoDigest)?;
    if digest != content_digest(body) { return Err(Fail::DigestWrong); }
    let input = input.ok_or(Fail::NoInput)?;
    let (created, expires, nonce) = parse_input(input).ok_or(Fail::InputShape)?;
    if expires - created != SIG_MAX_LIFE || created > now + CLOCK_SKEW || expires <= now { return Err(Fail::SigTime); }
    if !nonce_ok(&nonce) { return Err(Fail::Nonce); }
    let sv = signature.ok_or(Fail::NoSig)?.strip_prefix("wimse=:").and_then(|s| s.strip_suffix(':')).ok_or(Fail::SigBad)?;
    let s = B64.decode(sv).ok().and_then(|b| Signature::from_slice(&b).ok()).ok_or(Fail::SigBad)?;
    let p = input.strip_prefix("wimse=").unwrap_or("");
    wl.verify_strict(base(method, target, digest, wit, p).as_bytes(), &s).map_err(|_| Fail::SigBad)?;
    if !claim(&nonce, expires) { return Err(Fail::Replay); }
    Ok(sub.to_string())
}

#[cfg(test)]
mod wimse_tests {
    use super::*;
    fn k(b: u8) -> SigningKey { SigningKey::from_bytes(&[b; 32]) }
    const T: &str = "/api/v1/checkout/intent";
    fn setup(now: i64) -> (SigningKey, SigningKey, String) {
        let (iss, wl) = (k(1), k(2));
        let wit = issue_wit(&iss, AWAM_ENGINE, &wl.verifying_key(), now, 600, "jti-0123456789abcdef").unwrap();
        (iss, wl, wit)
    }
    fn run(iss: &SigningKey, h: &Headers, body: &[u8], now: i64, seen: &mut Vec<String>) -> Result<String, Fail> {
        verify_request(&iss.verifying_key(), &[AWAM_ENGINE], "POST", T, body, Some(&h.wit), Some(&h.digest), Some(&h.input), Some(&h.signature), now,
            &mut |n, _| { if seen.iter().any(|x| x == n) { false } else { seen.push(n.into()); true } })
    }
    #[test]
    fn a_genuine_call_passes_once_and_a_replay_is_refused() {
        let now = 1_700_000_000;
        let (iss, wl, wit) = setup(now);
        let h = sign_request(&wl, &wit, "POST", T, b"{\"a\":1}", now, "nonce-0123456789ab").unwrap();
        let mut seen = vec![];
        assert_eq!(run(&iss, &h, b"{\"a\":1}", now + 5, &mut seen).unwrap(), AWAM_ENGINE);
        assert_eq!(run(&iss, &h, b"{\"a\":1}", now + 6, &mut seen), Err(Fail::Replay));
    }
    #[test]
    fn every_tamper_is_refused_with_its_own_reason() {
        let now = 1_700_000_000;
        let (iss, wl, wit) = setup(now);
        let body = b"{\"intent_id\":\"x\"}";
        let h = sign_request(&wl, &wit, "POST", T, body, now, "nonce-0123456789ab").unwrap();
        let mut s = vec![];
        assert_eq!(run(&iss, &h, b"{\"intent_id\":\"y\"}", now, &mut s), Err(Fail::DigestWrong));
        let other_iss = k(9);
        assert_eq!(run(&other_iss, &h, body, now, &mut s), Err(Fail::TokenHeader));
        assert_eq!(run(&iss, &h, body, now + 700, &mut s), Err(Fail::TokenTime));
        assert_eq!(run(&iss, &h, body, now + 200, &mut s), Err(Fail::SigTime));
        let thief = k(3);
        let h2 = sign_request(&thief, &wit, "POST", T, body, now, "nonce-thief0123456789").unwrap();
        assert_eq!(run(&iss, &h2, body, now, &mut s), Err(Fail::SigBad));
        let mut h3 = sign_request(&wl, &wit, "POST", T, body, now, "nonce-0123456789cd").unwrap();
        h3.input = h3.input.replace(TAG, "other-tag");
        assert_eq!(run(&iss, &h3, body, now, &mut s), Err(Fail::InputShape));
        let r = verify_request(&iss.verifying_key(), &["wimse://anexomail.com/witness"], "POST", T, body, Some(&h.wit), Some(&h.digest), Some(&h.input), Some(&h.signature), now, &mut |_, _| true);
        assert_eq!(r, Err(Fail::NotAllowed));
        let r = verify_request(&iss.verifying_key(), &[AWAM_ENGINE], "POST", "/api/v1/other", body, Some(&h.wit), Some(&h.digest), Some(&h.input), Some(&h.signature), now, &mut |_, _| true);
        assert_eq!(r, Err(Fail::SigBad));
        let mut bad = wit.clone(); bad.push('A');
        let r = verify_request(&iss.verifying_key(), &[AWAM_ENGINE], "POST", T, body, Some(&bad), Some(&h.digest), Some(&h.input), Some(&h.signature), now, &mut |_, _| true);
        assert!(matches!(r, Err(Fail::TokenSig) | Err(Fail::TokenShape)));
        assert_eq!(verify_request(&iss.verifying_key(), &[AWAM_ENGINE], "POST", T, body, None, None, None, None, now, &mut |_, _| true), Err(Fail::NoToken));
    }
    #[test]
    fn names_nonces_and_lifetimes_are_closed() {
        assert!(workload_ok(AWAM_ENGINE));
        for bad in ["wimse://evil.com/awam-engine", "wimse://anexomail.com/", "wimse://anexomail.com/A", "wimse://anexomail.com/a/b"] { assert!(!workload_ok(bad)); }
        assert!(!nonce_ok("short")); assert!(!nonce_ok("bad nonce with spaces!!"));
        assert!(issue_wit(&k(1), AWAM_ENGINE, &k(2).verifying_key(), 0, WIT_MAX_LIFE + 1, "jti-0123456789abcdef").is_err());
    }
}
