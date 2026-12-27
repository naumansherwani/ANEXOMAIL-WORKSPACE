// ============================================================================
// wimse2_core.rs — K11.4 (his 28 Dec 2026 00:17 word: "AB NEXT PHASE 3b.4 K11.4: WIMSE ... YEH PHASE KO HIGH LEVEL PE KERO ... DUNIYA KA SAB
// SE ADVANCE WIMSE STACK LIKHO ... ONE GO MAIN"). The WIMSE MESH between our OWN programs: the awam engine (issuer and receiver) and our
// witness programs (server/org-witness) prove WHO calls with a Workload Identity Token and two RFC 9421 signatures, no shared secret.
// std only (no crate), so the engine install runs its tests with plain rustc and the witness program uses the very same file by #[path].
//
// Pinned profile (drafts: OUR pinned profile, no byte interop with another product is claimed):
//   draft-ietf-wimse-http-signature-09 (20 Nov 2026): covered ("@method" "@path" "@query" "content-type" "content-digest"
//     "workload-identity-token"); parameters created, expires, nonce (at least 96 bits), tag="wimse-workload-to-workload", wimse-aud;
//     optional wimse-sign-response; NO keyid and NO alg; the WIMSE signature is found BY ITS TAG, never by its label, and two with that
//     tag = refused. A signed response covers ("@status" "@method";req "@path";req "@query";req "content-type" "content-digest"
//     "workload-identity-token") with wimse-req-nonce = the request nonce.
//   draft-ietf-wimse-workload-creds-03: WIT typ wit+jwt, sub = the workload identifier, exp, jti, cnf.jwk WITH alg; short life (hours).
//   draft-ietf-wimse-identifier-04: absolute URI, authority = trust domain, non-empty path, no "." or ".." segment, no query, fragment,
//     userinfo or port.
//   Post-quantum (his ONE TECHNOLOGY law, Ed25519 AND ML-DSA-65; draft-uppalapati-wimse-pq-agent-identity-00 PQ-R3 and PQ-R5): a second
//     RFC 9421 signature with tag "anexo-wimse-ml-dsa-65" over the SAME base by the workload's ML-DSA-65 key; the receiver demands BOTH,
//     and the algorithm list is OUR policy, never read from the credential.
//   RFC 9530: Content-Digest sha-512 (Active).
// ============================================================================
#![allow(dead_code)]   // the engine uses the receiver half, the witness the sender half; both are tested here

pub const TRUST_DOMAIN: &str = "anexomail.com";
pub const ISSUER: &str = "wimse://anexomail.com/issuer";
pub const ENGINE: &str = "wimse://anexomail.com/awam-engine";
pub const TAG: &str = "wimse-workload-to-workload";
pub const PQ_TAG: &str = "anexo-wimse-ml-dsa-65";
/// WIRE PROFILE FLAG (his 28 Dec 2026 02:00 word). Every call names the profile it speaks. When draft-ietf-wimse-http-signature becomes an
/// RFC and a header name changes, the new name is ADDED to PROFILES on every receiver first, then the senders switch PROFILE: no moment
/// without a working call. No name = a program older than this flag (draft-09). An unknown name is refused.
pub const PROFILE_HEADER: &str = "x-wimse-profile";
pub const PROFILE: &str = "wimse-draft-09";
pub const PROFILES: [&str; 1] = [PROFILE];
pub fn profile_ok(sent: Option<&str>) -> bool { sent.map(|v| PROFILES.contains(&v)).unwrap_or(true) }

/// The workload of our own checkout engine (pm2 polar-rust-payment): the audience of the awam engine's checkout call.
pub const POLAR: &str = "wimse://anexomail.com/polar-engine";
pub const WIT_TYP: &str = "wit+jwt";
pub const WIT_LIFE: i64 = 3600;
pub const WIT_RENEW_BEFORE: i64 = 600;
pub const SIG_LIFE: i64 = 120;
pub const CLOCK_SKEW: i64 = 60;
pub const MAX_HEADER: usize = 8192;
/// The door of a witness call, set ONLY by the engine middleware from the path (a value from the network is removed first).
pub const WITNESS_DOOR: &str = "x-wimse-door";
pub const REQ_COVERED: &str = "(\"@method\" \"@path\" \"@query\" \"content-type\" \"content-digest\" \"workload-identity-token\")";
pub const RESP_COVERED: &str = "(\"@status\" \"@method\";req \"@path\";req \"@query\";req \"content-type\" \"content-digest\" \"workload-identity-token\")";
/// ML-DSA-65 context strings (FIPS 204): one per use, so a signature made for one use is never valid for another.
pub const WIT_REQ_CTX: &[u8] = b"anexo-wimse-wit-request-v1";
pub const PQ_REQ_CTX: &[u8] = b"anexo-wimse-request-pq-v1";
pub const PQ_RESP_CTX: &[u8] = b"anexo-wimse-response-pq-v1";

#[derive(Debug, PartialEq, Clone, Copy)]
pub enum Fail {
    NoToken, TokenShape, TokenHeader, TokenSig, TokenTime, Issuer, Workload, Cnf, Revoked,
    NoDigest, DigestWrong, ContentType, NoInput, InputShape, NoneTagged, TwoTagged, Covered,
    SigTime, Nonce, Audience, Replay, NoSig, SigBad, PqMissing, PqBad, Required, Unavailable,
}
impl Fail {
    pub fn code(self) -> &'static str {
        match self {
            Fail::NoToken => "wimse_no_token", Fail::TokenShape => "wimse_token_shape", Fail::TokenHeader => "wimse_token_header",
            Fail::TokenSig => "wimse_token_signature", Fail::TokenTime => "wimse_token_time", Fail::Issuer => "wimse_issuer",
            Fail::Workload => "wimse_workload", Fail::Cnf => "wimse_cnf", Fail::Revoked => "wimse_revoked",
            Fail::NoDigest => "wimse_no_digest", Fail::DigestWrong => "wimse_digest", Fail::ContentType => "wimse_content_type",
            Fail::NoInput => "wimse_no_signature_input", Fail::InputShape => "wimse_signature_input", Fail::NoneTagged => "wimse_no_tagged_signature",
            Fail::TwoTagged => "wimse_two_tagged_signatures", Fail::Covered => "wimse_covered", Fail::SigTime => "wimse_signature_time",
            Fail::Nonce => "wimse_nonce", Fail::Audience => "wimse_audience", Fail::Replay => "wimse_replay", Fail::NoSig => "wimse_no_signature",
            Fail::SigBad => "wimse_signature", Fail::PqMissing => "wimse_pq_missing", Fail::PqBad => "wimse_pq_signature",
            Fail::Required => "wimse_required", Fail::Unavailable => "wimse_unavailable",
        }
    }
    /// Every code is one of the closed list the database accepts (SQL E286 wimse_outcomes286); a test keeps the two equal.
    pub fn all() -> [Fail; 27] {
        [Fail::NoToken, Fail::TokenShape, Fail::TokenHeader, Fail::TokenSig, Fail::TokenTime, Fail::Issuer, Fail::Workload, Fail::Cnf, Fail::Revoked,
         Fail::NoDigest, Fail::DigestWrong, Fail::ContentType, Fail::NoInput, Fail::InputShape, Fail::NoneTagged, Fail::TwoTagged, Fail::Covered,
         Fail::SigTime, Fail::Nonce, Fail::Audience, Fail::Replay, Fail::NoSig, Fail::SigBad, Fail::PqMissing, Fail::PqBad, Fail::Required, Fail::Unavailable]
    }
}

/* ------------------------------------------------------------------ identifiers (draft-ietf-wimse-identifier-04) */

/// A workload identifier of OUR trust domain: wimse://anexomail.com/<segments of a-z 0-9 ->, at most 128 bytes, no dot segment,
/// no query, fragment, userinfo or port. Anything else is refused.
pub fn workload_ok(id: &str) -> bool {
    if id.len() > 128 { return false; }
    let Some(path) = id.strip_prefix("wimse://anexomail.com/") else { return false };
    if path.is_empty() || path.ends_with('/') { return false; }
    path.split('/').all(|s| !s.is_empty() && s != "." && s != ".." && s.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-'))
}

/// The workload identifier of a registered witness (SQL E224 name such as w-a.anexomail.com): dots, colons and underscores become hyphens.
pub fn witness_workload(name: &str) -> Option<String> {
    if name.is_empty() || name.len() > 80 { return None; }
    let mut s = String::from("witness-");
    for b in name.bytes() {
        match b {
            b'a'..=b'z' | b'0'..=b'9' | b'-' => s.push(b as char),
            b'.' | b':' | b'_' => s.push('-'),
            _ => return None,
        }
    }
    let id = format!("wimse://anexomail.com/{s}");
    if workload_ok(&id) { Some(id) } else { None }
}

/// A nonce of at least 96 bits as base64url (16 characters carry 96 bits; we ask 22 or more, at most 86).
pub fn nonce_ok(n: &str) -> bool {
    (22..=86).contains(&n.len()) && n.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

/* ------------------------------------------------------------------ base64 (RFC 4648), std only */

const B64S: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const B64U: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

fn enc(b: &[u8], t: &[u8; 64], pad: bool) -> String {
    let mut o = String::with_capacity(b.len().div_ceil(3) * 4);
    for c in b.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        o.push(t[(n >> 18) as usize & 63] as char);
        o.push(t[(n >> 12) as usize & 63] as char);
        if c.len() > 1 { o.push(t[(n >> 6) as usize & 63] as char); } else if pad { o.push('='); }
        if c.len() > 2 { o.push(t[n as usize & 63] as char); } else if pad { o.push('='); }
    }
    o
}
fn dec(s: &str, t: &[u8; 64], pad: bool) -> Option<Vec<u8>> {
    let s = if pad { s.trim_end_matches('=') } else { if s.contains('=') { return None; } s };
    if s.len() % 4 == 1 { return None; }
    let mut out = Vec::with_capacity(s.len() * 3 / 4);
    let (mut acc, mut bits) = (0u32, 0u32);
    for c in s.bytes() {
        let v = t.iter().position(|&x| x == c)? as u32;
        acc = acc << 6 | v; bits += 6;
        if bits >= 8 { bits -= 8; out.push((acc >> bits) as u8); acc &= (1 << bits) - 1; }
    }
    if acc != 0 { return None; }   // non-canonical trailing bits are refused
    Some(out)
}
pub fn b64(b: &[u8]) -> String { enc(b, B64S, true) }
pub fn b64_dec(s: &str) -> Option<Vec<u8>> { dec(s, B64S, true) }
pub fn b64u(b: &[u8]) -> String { enc(b, B64U, false) }
pub fn b64u_dec(s: &str) -> Option<Vec<u8>> { dec(s, B64U, false) }

pub fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
pub fn hex_dec(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 || !s.bytes().all(|b| b.is_ascii_hexdigit()) { return None; }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).ok()).collect()
}

/* ------------------------------------------------------------------ the texts that get signed */

/// The text a witness signs with its REGISTERED cosign keys (E224) to ask for a WIT for its WIMSE keys (key-bound bootstrap,
/// draft-ietf-wimse-arch-08 direct provisioning: the identity it already has vouches for the new workload key).
pub fn wit_request_text(witness: &str, workload: &str, ed_pub_hex: &str, pq_sha256: &str, created: i64, nonce: &str) -> String {
    format!("anexo-wimse-wit-request-v1\n{witness}\n{workload}\n{ed_pub_hex}\n{pq_sha256}\n{created}\n{nonce}")
}

/// JWS header and claims of a WIT as fixed-order JSON text (the order never changes, so the same token is made byte for byte).
pub fn wit_header(kid: &str) -> String { format!("{{\"alg\":\"EdDSA\",\"typ\":\"{WIT_TYP}\",\"kid\":\"{kid}\"}}") }
pub fn wit_claims(sub: &str, iat: i64, exp: i64, jti: &str, ed_x_b64u: &str, pq_sha256: &str) -> String {
    format!("{{\"iss\":\"{ISSUER}\",\"sub\":\"{sub}\",\"aud\":\"{TRUST_DOMAIN}\",\"iat\":{iat},\"exp\":{exp},\"jti\":\"{jti}\",\"cnf\":{{\"jwk\":{{\"kty\":\"OKP\",\"crv\":\"Ed25519\",\"alg\":\"EdDSA\",\"x\":\"{ed_x_b64u}\"}},\"pq\":{{\"alg\":\"ML-DSA-65\",\"sha256\":\"{pq_sha256}\"}}}}}}")
}
pub fn signing_input(header: &str, claims: &str) -> String { format!("{}.{}", b64u(header.as_bytes()), b64u(claims.as_bytes())) }

/// RFC 9421 @query: the query with its "?" or a lone "?" when there is none.
pub fn query_value(q: Option<&str>) -> String { match q { Some(q) if !q.is_empty() => format!("?{q}"), _ => "?".into() } }

pub fn req_params(created: i64, nonce: &str, aud: &str, sign_response: bool) -> String {
    let sr = if sign_response { ";wimse-sign-response=?1" } else { "" };
    format!("{REQ_COVERED};created={created};expires={};nonce=\"{nonce}\";tag=\"{TAG}\";wimse-aud=\"{aud}\"{sr}", created + SIG_LIFE)
}
pub fn req_params_pq(created: i64, nonce: &str, aud: &str) -> String {
    format!("{REQ_COVERED};created={created};expires={};nonce=\"{nonce}\";tag=\"{PQ_TAG}\";wimse-aud=\"{aud}\"", created + SIG_LIFE)
}
pub fn resp_params(created: i64, nonce: &str, req_nonce: &str, tag: &str) -> String {
    format!("{RESP_COVERED};created={created};expires={};nonce=\"{nonce}\";tag=\"{tag}\";wimse-req-nonce=\"{req_nonce}\"", created + SIG_LIFE)
}

#[allow(clippy::too_many_arguments)]
pub fn req_base(method: &str, path: &str, query: &str, ctype: &str, digest: &str, wit: &str, params: &str) -> String {
    format!("\"@method\": {method}\n\"@path\": {path}\n\"@query\": {query}\n\"content-type\": {ctype}\n\"content-digest\": {digest}\n\"workload-identity-token\": {wit}\n\"@signature-params\": {params}")
}
#[allow(clippy::too_many_arguments)]
pub fn resp_base(status: u16, method: &str, path: &str, query: &str, ctype: &str, digest: &str, wit: &str, params: &str) -> String {
    format!("\"@status\": {status}\n\"@method\";req: {method}\n\"@path\";req: {path}\n\"@query\";req: {query}\n\"content-type\": {ctype}\n\"content-digest\": {digest}\n\"workload-identity-token\": {wit}\n\"@signature-params\": {params}")
}

/// Content-Digest with sha-512 (RFC 9530): the caller hashes, this only shapes and checks.
pub fn digest_header(sha512: &[u8]) -> String { format!("sha-512=:{}:", b64(sha512)) }
pub fn digest_ok_shape(h: &str) -> bool {
    h.strip_prefix("sha-512=:").and_then(|r| r.strip_suffix(':')).and_then(b64_dec).map(|b| b.len() == 64).unwrap_or(false)
}

/* ------------------------------------------------------------------ reading Signature-Input and Signature (RFC 9421 dictionaries) */

#[derive(Debug, Clone, PartialEq)]
pub struct Params {
    pub label: String,
    pub raw: String,          // everything after "label=", exactly as signed in @signature-params
    pub covered: String,
    pub created: i64,
    pub expires: i64,
    pub nonce: String,
    pub tag: String,
    pub aud: Option<String>,
    pub req_nonce: Option<String>,
    pub sign_response: bool,
    pub has_keyid_or_alg: bool,
}

/// Split a structured-field dictionary at top-level commas (not inside quotes or parentheses).
fn split_dict(h: &str) -> Vec<&str> {
    let (mut out, mut start, mut q, mut depth) = (vec![], 0usize, false, 0i32);
    let b = h.as_bytes();
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'\\' if q => { i += 1; }
            b'"' => q = !q,
            b'(' if !q => depth += 1,
            b')' if !q => depth -= 1,
            b',' if !q && depth == 0 => { out.push(h[start..i].trim()); start = i + 1; }
            _ => {}
        }
        i += 1;
    }
    out.push(h[start..].trim());
    out.into_iter().filter(|s| !s.is_empty()).collect()
}

fn label_ok(l: &str) -> bool { !l.is_empty() && l.len() <= 32 && l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-' || b == b'_') }

/// One member "label=(covered);k=v;..." of Signature-Input. Unknown parameters make it refused (closed profile).
pub fn parse_member(m: &str) -> Option<Params> {
    let (label, raw) = m.split_once('=')?;
    if !label_ok(label) || !raw.starts_with('(') { return None; }
    let close = raw.find(')')?;
    let covered = raw[..=close].to_string();
    let mut p = Params { label: label.into(), raw: raw.into(), covered, created: 0, expires: 0, nonce: String::new(), tag: String::new(),
        aud: None, req_nonce: None, sign_response: false, has_keyid_or_alg: false };
    let (mut c, mut e) = (None, None);
    for kv in raw[close + 1..].split(';').skip(1) {
        let (k, v) = kv.split_once('=')?;
        let unq = || v.strip_prefix('"').and_then(|x| x.strip_suffix('"')).filter(|x| !x.contains('"') && !x.contains('\\')).map(str::to_string);
        match k {
            "created" if v.bytes().all(|b| b.is_ascii_digit()) && !v.is_empty() && v.len() <= 12 => c = v.parse().ok(),
            "expires" if v.bytes().all(|b| b.is_ascii_digit()) && !v.is_empty() && v.len() <= 12 => e = v.parse().ok(),
            "nonce" => p.nonce = unq()?,
            "tag" => p.tag = unq()?,
            "wimse-aud" => p.aud = Some(unq()?),
            "wimse-req-nonce" => p.req_nonce = Some(unq()?),
            "wimse-sign-response" => p.sign_response = match v { "?1" => true, "?0" => false, _ => return None },
            "keyid" | "alg" => p.has_keyid_or_alg = true,
            _ => return None,
        }
    }
    p.created = c?; p.expires = e?;
    Some(p)
}

/// All members of Signature-Input; a malformed member makes the whole header refused.
pub fn parse_inputs(h: &str) -> Option<Vec<Params>> {
    if h.len() > MAX_HEADER { return None; }
    let v: Option<Vec<Params>> = split_dict(h).into_iter().map(parse_member).collect();
    let v = v?;
    let mut labels: Vec<&str> = v.iter().map(|p| p.label.as_str()).collect();
    labels.sort(); labels.dedup();
    if labels.len() != v.len() { return None; }   // a label used twice
    Some(v)
}

/// draft-09: the WIMSE signature is found by its tag; none = no WIMSE signature, two = refused.
pub fn find_by_tag<'a>(all: &'a [Params], tag: &str) -> Result<&'a Params, Fail> {
    let mut hit = all.iter().filter(|p| p.tag == tag);
    let first = hit.next().ok_or(if tag == TAG { Fail::NoneTagged } else { Fail::PqMissing })?;
    if hit.next().is_some() { return Err(Fail::TwoTagged); }
    Ok(first)
}

/// Signature dictionary: label=:base64:. Returns the bytes of one label.
pub fn signature_of(h: &str, label: &str) -> Option<Vec<u8>> {
    if h.len() > MAX_HEADER * 2 { return None; }
    for m in split_dict(h) {
        let (l, v) = m.split_once('=')?;
        if l == label { return v.strip_prefix(':').and_then(|x| x.strip_suffix(':')).and_then(b64_dec); }
    }
    None
}

/// The checks of one request parameter set (time, nonce, tag, audience, covered list, no keyid or alg).
pub fn check_req_params(p: &Params, want_tag: &str, now: i64, aud: &str) -> Result<(), Fail> {
    if p.covered != REQ_COVERED { return Err(Fail::Covered); }
    if p.has_keyid_or_alg { return Err(Fail::InputShape); }
    if p.tag != want_tag { return Err(Fail::InputShape); }
    if p.expires - p.created != SIG_LIFE || p.created > now + CLOCK_SKEW || p.expires <= now - CLOCK_SKEW { return Err(Fail::SigTime); }
    if !nonce_ok(&p.nonce) { return Err(Fail::Nonce); }
    if p.aud.as_deref() != Some(aud) { return Err(Fail::Audience); }
    if p.req_nonce.is_some() { return Err(Fail::InputShape); }
    Ok(())
}

/// The response checks the caller makes (draft-09 section on signed responses).
pub fn check_resp_params(p: &Params, want_tag: &str, now: i64, req_nonce: &str) -> Result<(), Fail> {
    if p.covered != RESP_COVERED || p.has_keyid_or_alg || p.tag != want_tag || p.aud.is_some() || p.sign_response { return Err(Fail::InputShape); }
    if p.expires - p.created != SIG_LIFE || p.created > now + CLOCK_SKEW || p.expires <= now - CLOCK_SKEW { return Err(Fail::SigTime); }
    if !nonce_ok(&p.nonce) { return Err(Fail::Nonce); }
    if p.req_nonce.as_deref() != Some(req_nonce) { return Err(Fail::Replay); }
    Ok(())
}

/// WIT claim times: iat not in the future past the skew, exp in the future, life never longer than WIT_LIFE.
pub fn wit_time_ok(iat: i64, exp: i64, now: i64) -> bool { exp > now && iat <= now + CLOCK_SKEW && exp > iat && exp - iat <= WIT_LIFE }

/// True when a held WIT should be renewed now.
pub fn renew_due(exp: i64, now: i64) -> bool { exp - now <= WIT_RENEW_BEFORE }

/* ------------------------------------------------------------------ the decision at a door (the RATCHET) */

#[derive(Debug, PartialEq)]
pub enum Decision { ByWimse, ByToken, Refuse(Fail) }

/// One rule for every witness door: a WIMSE proof that is present must verify (a failed proof is NEVER rescued by the old token);
/// once a workload proved itself with WIMSE the door is enforced for it for ever (the database ratchet), and only before that the old
/// token still opens the door. `wimse` = None (no WIT header), Some(Ok) or Some(Err(fail)).
pub fn decide(enforced: bool, wimse: Option<Result<(), Fail>>, token_ok: bool) -> Decision {
    match wimse {
        Some(Ok(())) => Decision::ByWimse,
        Some(Err(f)) => Decision::Refuse(f),
        None if enforced => Decision::Refuse(Fail::Required),
        None if token_ok => Decision::ByToken,
        None => Decision::Refuse(Fail::NoToken),
    }
}

/// Plain words for the Hub (no technology word).
pub fn plain(code: &str) -> &'static str {
    match code {
        "ok" => "Proven program",
        "wimse_required" => "A program tried the old way after it had moved to the new one",
        "wimse_replay" => "The same request was sent twice",
        "wimse_revoked" => "A program used an identity that was withdrawn",
        "wimse_unavailable" => "The check could not run; nothing was let in",
        c if c.starts_with("wimse_") => "A request from a program did not prove itself",
        _ => "Unknown",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn identifiers_follow_the_draft_and_our_trust_domain() {
        assert!(workload_ok(ENGINE));
        assert!(workload_ok("wimse://anexomail.com/witness-w-a-anexomail-com"));
        for bad in ["wimse://evil.com/x", "wimse://anexomail.com/", "wimse://anexomail.com/a/../b", "wimse://anexomail.com/a/./b", "wimse://anexomail.com/A",
                    "wimse://anexomail.com:443/a", "wimse://u@anexomail.com/a", "wimse://anexomail.com/a?x=1", "wimse://anexomail.com/a#f", "spiffe://anexomail.com/a",
                    "wimse://anexomail.com/a/"] {
            assert!(!workload_ok(bad), "{bad}");
        }
        assert_eq!(witness_workload("w-a.anexomail.com").unwrap(), "wimse://anexomail.com/witness-w-a-anexomail-com");
        assert!(witness_workload("bad name").is_none());
        assert!(witness_workload("").is_none());
    }

    #[test]
    fn base64_both_alphabets_round_trip_and_refuse_odd_input() {
        for n in 0..70u8 {
            let b: Vec<u8> = (0..n).map(|i| i.wrapping_mul(37).wrapping_add(n)).collect();
            assert_eq!(b64_dec(&b64(&b)).unwrap(), b);
            assert_eq!(b64u_dec(&b64u(&b)).unwrap(), b);
        }
        assert_eq!(b64(b"foobar"), "Zm9vYmFy"); assert_eq!(b64(b"fo"), "Zm8="); assert_eq!(b64u(&[0xfb, 0xff]), "-_8");
        assert!(b64u_dec("ab=").is_none()); assert!(b64_dec("Zm9=").is_none()); assert!(b64u_dec("a").is_none()); assert!(b64u_dec("ab+c").is_none());
        assert_eq!(hex_dec(&hex(&[0, 255, 16])).unwrap(), vec![0, 255, 16]); assert!(hex_dec("abc").is_none());
    }

    fn sample_inputs(now: i64) -> String {
        format!("wimse={}, pq={}", req_params(now, "n0123456789abcdefghijk", ENGINE, true), req_params_pq(now, "p0123456789abcdefghijk", ENGINE))
    }

    #[test]
    fn signature_input_is_read_strictly_and_found_by_tag() {
        let now = 1_800_000_000;
        let all = parse_inputs(&sample_inputs(now)).unwrap();
        let w = find_by_tag(&all, TAG).unwrap();
        assert_eq!(w.label, "wimse"); assert!(w.sign_response); assert_eq!(w.aud.as_deref(), Some(ENGINE));
        assert_eq!(check_req_params(w, TAG, now + 5, ENGINE), Ok(()));
        assert_eq!(find_by_tag(&all, PQ_TAG).unwrap().label, "pq");
        // the label is NOT what finds it: renamed labels still work
        let renamed = sample_inputs(now).replace("wimse=", "sig1=").replace("pq=", "sig2=");
        assert_eq!(find_by_tag(&parse_inputs(&renamed).unwrap(), TAG).unwrap().label, "sig1");
        // two signatures with the WIMSE tag = refused
        let two = format!("a={}, b={}", req_params(now, "n0123456789abcdefghijk", ENGINE, false), req_params(now, "m0123456789abcdefghijk", ENGINE, false));
        assert_eq!(find_by_tag(&parse_inputs(&two).unwrap(), TAG), Err(Fail::TwoTagged));
        // none tagged
        let none = parse_inputs(&format!("a={}", req_params_pq(now, "p0123456789abcdefghijk", ENGINE))).unwrap();
        assert_eq!(find_by_tag(&none, TAG), Err(Fail::NoneTagged));
        // unknown parameter, keyid, alg, repeated label, bad boolean
        assert!(parse_inputs(&format!("wimse={};extra=1", req_params(now, "n0123456789abcdefghijk", ENGINE, false))).is_none());
        let kid = parse_inputs(&format!("wimse={};keyid=\"k\"", req_params(now, "n0123456789abcdefghijk", ENGINE, false))).unwrap();
        assert_eq!(check_req_params(&kid[0], TAG, now, ENGINE), Err(Fail::InputShape));
        assert!(parse_inputs(&format!("a={0}, a={0}", req_params(now, "n0123456789abcdefghijk", ENGINE, false))).is_none());
        assert!(parse_member("wimse=(\"@method\");created=1;expires=121;nonce=\"x\";tag=\"t\";wimse-sign-response=yes").is_none());
    }

    #[test]
    fn time_nonce_audience_and_covered_list_are_closed() {
        let now = 1_800_000_000;
        let p = parse_member(&format!("wimse={}", req_params(now, "n0123456789abcdefghijk", ENGINE, false))).unwrap();
        assert_eq!(check_req_params(&p, TAG, now + SIG_LIFE + CLOCK_SKEW + 1, ENGINE), Err(Fail::SigTime));
        assert_eq!(check_req_params(&p, TAG, now - CLOCK_SKEW - 1, ENGINE), Err(Fail::SigTime));
        assert_eq!(check_req_params(&p, TAG, now, "wimse://anexomail.com/other"), Err(Fail::Audience));
        let short = parse_member(&format!("wimse={}", req_params(now, "short", ENGINE, false))).unwrap();
        assert_eq!(check_req_params(&short, TAG, now, ENGINE), Err(Fail::Nonce));
        let cov = parse_member(&format!("wimse=(\"@method\");created={now};expires={};nonce=\"n0123456789abcdefghijk\";tag=\"{TAG}\";wimse-aud=\"{ENGINE}\"", now + SIG_LIFE)).unwrap();
        assert_eq!(check_req_params(&cov, TAG, now, ENGINE), Err(Fail::Covered));
        let long = parse_member(&format!("wimse={REQ_COVERED};created={now};expires={};nonce=\"n0123456789abcdefghijk\";tag=\"{TAG}\";wimse-aud=\"{ENGINE}\"", now + 999)).unwrap();
        assert_eq!(check_req_params(&long, TAG, now, ENGINE), Err(Fail::SigTime));
        assert!(wit_time_ok(now, now + WIT_LIFE, now + 1)); assert!(!wit_time_ok(now, now + WIT_LIFE + 1, now)); assert!(!wit_time_ok(now + 120, now + 600, now));
        assert!(renew_due(now + 500, now)); assert!(!renew_due(now + 3000, now));
    }

    #[test]
    fn responses_must_echo_the_request_nonce() {
        let now = 1_800_000_000;
        let p = parse_member(&format!("wimse={}", resp_params(now, "r0123456789abcdefghijk", "n0123456789abcdefghijk", TAG))).unwrap();
        assert_eq!(check_resp_params(&p, TAG, now, "n0123456789abcdefghijk"), Ok(()));
        assert_eq!(check_resp_params(&p, TAG, now, "other0123456789abcdefg"), Err(Fail::Replay));
        let b = resp_base(200, "POST", "/rpc/org.witness.feed", "?", "application/json", "sha-512=:x:", "w.t.s", &p.raw);
        assert!(b.starts_with("\"@status\": 200\n\"@method\";req: POST\n")); assert!(b.ends_with(&format!("\"@signature-params\": {}", p.raw)));
    }

    #[test]
    fn signature_dictionary_and_digest_shape() {
        let h = format!("wimse=:{}:, pq=:{}:", b64(&[1u8; 64]), b64(&[2u8; 10]));
        assert_eq!(signature_of(&h, "wimse").unwrap(), vec![1u8; 64]);
        assert_eq!(signature_of(&h, "pq").unwrap(), vec![2u8; 10]);
        assert!(signature_of(&h, "none").is_none());
        assert!(digest_ok_shape(&digest_header(&[7u8; 64]))); assert!(!digest_ok_shape("sha-256=:AAAA:")); assert!(!digest_ok_shape(&digest_header(&[7u8; 32])));
        assert_eq!(query_value(None), "?"); assert_eq!(query_value(Some("")), "?"); assert_eq!(query_value(Some("a=1")), "?a=1");
    }

    #[test]
    fn the_wit_texts_are_fixed_and_parse_as_json_shape() {
        let c = wit_claims(ENGINE, 10, 3610, "j0123456789abcdefghijk", "eA", "ab");
        assert!(c.starts_with("{\"iss\":\"wimse://anexomail.com/issuer\",\"sub\":\"wimse://anexomail.com/awam-engine\""));
        assert!(c.contains("\"alg\":\"EdDSA\"")); assert!(c.contains("\"ML-DSA-65\""));
        assert_eq!(c.matches('{').count(), c.matches('}').count());
        let si = signing_input(&wit_header("k"), &c);
        assert_eq!(si.split('.').count(), 2);
        assert!(wit_request_text("w-a.anexomail.com", "wimse://anexomail.com/witness-w-a-anexomail-com", "ee", "pp", 5, "n").starts_with("anexo-wimse-wit-request-v1\n"));
    }

    #[test]
    fn the_ratchet_never_lets_a_failed_or_missing_proof_through_after_the_move() {
        assert_eq!(decide(false, Some(Ok(())), false), Decision::ByWimse);
        assert_eq!(decide(true, Some(Ok(())), false), Decision::ByWimse);
        assert_eq!(decide(false, Some(Err(Fail::SigBad)), true), Decision::Refuse(Fail::SigBad));
        assert_eq!(decide(true, None, true), Decision::Refuse(Fail::Required));
        assert_eq!(decide(false, None, true), Decision::ByToken);
        assert_eq!(decide(false, None, false), Decision::Refuse(Fail::NoToken));
    }

    #[test]
    fn every_code_has_plain_words_and_codes_are_unique() {
        let mut v: Vec<&str> = Fail::all().iter().map(|f| f.code()).collect();
        for c in &v { assert!(c.starts_with("wimse_")); assert_ne!(plain(c), "Unknown"); assert!(!plain(c).contains("WIMSE")); }
        let n = v.len(); v.sort(); v.dedup(); assert_eq!(v.len(), n);
    }
}
