// trustx_core: the pure rules of the E284 writer (K11.2, his 28 Dec 2026 02:54 word "3b.2 E284 Rust writer ... ONE GO MAIN"). std only, no network,
// no database: the glue (trustx_glue.rs) calls these and the tests below prove them.
//
// What lives here:
//   * the key name of a certificate in the words SQL E284 trust_key_verdict284 knows (ecdsa-p384 ... ml-dsa-87); an RSA key has no size here, so it is "unknown"
//     rather than a guessed size
//   * the validity of a certificate read from its own DER (RFC 5280 4.1.2.5: UTCTime or GeneralizedTime), and the Let's Encrypt profile seen from the lifetime
//     (shortlived 160 hours, tlsserver 45 days, classic 90 days); a lifetime outside those bands is "unknown", never a guess
//   * the signed head text, byte for byte the same as SQL trust_head_text284, and the head nonce
//   * the receipt request id: 40 hex of a hash the glue makes from the server's own values (never the browser's nonce alone, so a browser can not
//     choose an id that collides with another receipt of its company)

pub const HEAD_PATH: &str = "/trust/head";
pub const RECEIPT_PATH: &str = "/trust/receipt";
pub const RECEIPT_LABEL: &str = "axr";
pub const RECEIPT_TAG: &str = "anexo-trust-receipt";
pub const QUEUE: usize = 8192;
pub const HEAD_EVERY_S: u64 = 300;
pub const DOMAIN_EVERY_S: u64 = 1800;
pub const PLAN_CACHE_S: u64 = 600;
pub const ORG_CACHE_S: u64 = 60;

/// The key kind techwatch_core::key_kind prints -> the SQL E284 name. None = a kind SQL E284 can not judge honestly.
pub fn key_alg(kind: &str) -> Option<&'static str> {
    match kind {
        "P-384" => Some("ecdsa-p384"),
        "P-256" => Some("ecdsa-p256"),
        "P-521" => Some("ecdsa-p521"),
        "ML-DSA-44" => Some("ml-dsa-44"),
        "ML-DSA-65" => Some("ml-dsa-65"),
        "ML-DSA-87" => Some("ml-dsa-87"),
        _ => None,
    }
}

fn der_item(b: &[u8], at: usize) -> Option<(u8, usize, usize)> {
    let tag = *b.get(at)?;
    let l0 = *b.get(at + 1)? as usize;
    let (len, start) = if l0 < 0x80 {
        (l0, at + 2)
    } else {
        let n = l0 & 0x7f;
        if n == 0 || n > 4 {
            return None;
        }
        let mut len = 0usize;
        for i in 0..n {
            len = (len << 8) | *b.get(at + 2 + i)? as usize;
        }
        (len, at + 2 + n)
    };
    let end = start.checked_add(len)?;
    (end <= b.len()).then_some((tag, start, end))
}

fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = y - era * 400;
    let doy = (153 * (if m > 2 { m - 3 } else { m + 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

fn num(s: &[u8]) -> Option<i64> {
    if s.is_empty() || !s.iter().all(u8::is_ascii_digit) {
        return None;
    }
    std::str::from_utf8(s).ok()?.parse().ok()
}

/// RFC 5280 4.1.2.5: UTCTime YYMMDDHHMMSSZ (YY >= 50 = 19YY) or GeneralizedTime YYYYMMDDHHMMSSZ, always Z, no fractions.
pub fn der_time(tag: u8, v: &[u8]) -> Option<i64> {
    let (y, rest) = match (tag, v.len()) {
        (0x17, 13) => {
            let yy = num(&v[0..2])?;
            (if yy >= 50 { 1900 + yy } else { 2000 + yy }, &v[2..])
        }
        (0x18, 15) => (num(&v[0..4])?, &v[4..]),
        _ => return None,
    };
    if rest.last() != Some(&b'Z') {
        return None;
    }
    let (mo, d, h, mi, s) = (num(&rest[0..2])?, num(&rest[2..4])?, num(&rest[4..6])?, num(&rest[6..8])?, num(&rest[8..10])?);
    if !(1..=12).contains(&mo) || !(1..=31).contains(&d) || h > 23 || mi > 59 || s > 60 {
        return None;
    }
    Some(days_from_civil(y, mo, d) * 86_400 + h * 3600 + mi * 60 + s)
}

/// (notBefore, notAfter) of a DER certificate. Certificate = SEQUENCE { tbs SEQUENCE { [0] version?, serial, sigAlg, issuer, validity, ... }, ... }
pub fn validity(cert: &[u8]) -> Option<(i64, i64)> {
    let (t, c0, _) = der_item(cert, 0)?;
    if t != 0x30 {
        return None;
    }
    let (t, s0, s1) = der_item(cert, c0)?;
    if t != 0x30 {
        return None;
    }
    let mut at = s0;
    let first = der_item(cert, at)?;
    if first.0 == 0xa0 {
        at = first.2;
    }
    for _ in 0..3 {
        at = der_item(cert, at)?.2; // serial, signature algorithm, issuer
    }
    let (t, v0, v1) = der_item(cert, at)?;
    if t != 0x30 || v1 > s1 {
        return None;
    }
    let (t1, a0, a1) = der_item(cert, v0)?;
    let (t2, b0, b1) = der_item(cert, a1)?;
    if b1 > v1 {
        return None;
    }
    let (nb, na) = (der_time(t1, &cert[a0..a1])?, der_time(t2, &cert[b0..b1])?);
    (na > nb).then_some((nb, na))
}

/// The Let's Encrypt profile seen from the lifetime of the certificate (notAfter - notBefore). Inference only, said so on the screen words of E284.
pub fn profile_of(lifetime_s: i64) -> Option<&'static str> {
    const DAY: i64 = 86_400;
    match lifetime_s {
        x if x > 0 && x <= 7 * DAY => Some("shortlived"),
        x if (30 * DAY..=50 * DAY).contains(&x) => Some("tlsserver"),
        x if (80 * DAY..=100 * DAY).contains(&x) => Some("classic"),
        _ => None,
    }
}

pub fn hex_n(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

pub fn uuid_ok(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36
        && b.iter().enumerate().all(|(i, &c)| if [8, 13, 18, 23].contains(&i) { c == b'-' } else { c.is_ascii_hexdigit() && !c.is_ascii_uppercase() })
}

/// Byte for byte SQL trust_head_text284(org, size, root, last512).
pub fn head_text(org: &str, size: i64, root: &str, last512: &str) -> Option<String> {
    (uuid_ok(org) && size >= 1 && hex_n(root, 64) && hex_n(last512, 128))
        .then(|| format!("anexo-trust-head-v1\n{org}\n{size}\n{root}\n{last512}"))
}

pub fn head_nonce(root: &str) -> Option<String> {
    hex_n(root, 64).then(|| root[..32].to_string())
}

/// SQL trust_request_ok284: ^[A-Za-z0-9_-]{16,64}$. The glue passes 40 hex of SHA-256 over server values.
pub fn request_id_ok(s: &str) -> bool {
    (16..=64).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
}

/// The text hashed for the request id: the path, the call nonce, the server time and the SHA-512 of the answer (all server side).
pub fn request_seed(path: &str, nonce: &str, ts: i64, body512: &str) -> String {
    format!("anexo-trust-request-v1\n{path}\n{nonce}\n{ts}\n{body512}")
}

/// The ONE-member RFC 9421 Signature-Input of a receipt (section 4.1): it covers "@status" and "content-digest", carries created, keyid, the call nonce and
/// a tag. SQL trust_sig_input_ok284 accepts exactly this shape. The answer's own two-member input covers "@method";req, which that rule does not take, so the
/// receipt is signed again over its own base and never claims a signature it does not carry.
pub fn receipt_params(created: i64, nonce: &str, kid: &str) -> Option<String> {
    let ok_nonce = nonce.len() == 32 && hex_n(nonce, 32);
    let ok_kid = (1..=64).contains(&kid.len()) && kid.bytes().all(|b| b.is_ascii_alphanumeric());
    (created >= 100_000_000 && created <= 999_999_999_999 && ok_nonce && ok_kid)
        .then(|| format!("(\"@status\" \"content-digest\");created={created};keyid=\"{kid}\";nonce=\"{nonce}\";tag=\"{RECEIPT_TAG}\""))
}

pub fn receipt_input(params: &str) -> String {
    format!("{RECEIPT_LABEL}={params}")
}

/// The RFC 9421 signature base (section 2.5) of the receipt member.
pub fn receipt_base(status: u16, digest: &str, params: &str) -> Option<String> {
    ((100..=599).contains(&status) && !digest.contains('\n') && !params.contains('\n') && !digest.is_empty())
        .then(|| format!("\"@status\": {status}\n\"content-digest\": {digest}\n\"@signature-params\": {params}"))
}

/// The certificate name this server serves for a company domain (Caddy asks for it on demand under the mail trust rule of E273).
pub fn mta_sts_name(domain: &str) -> Option<String> {
    let d = domain.trim().trim_end_matches('.').to_ascii_lowercase();
    let ok = !d.is_empty()
        && d.len() <= 240
        && d.contains('.')
        && d.split('.').all(|l| !l.is_empty() && l.len() <= 63 && !l.starts_with('-') && !l.ends_with('-') && l.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-'));
    ok.then(|| format!("mta-sts.{d}"))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tlv(tag: u8, v: &[u8]) -> Vec<u8> {
        let mut o = vec![tag];
        if v.len() < 128 {
            o.push(v.len() as u8);
        } else {
            o.push(0x82);
            o.push((v.len() >> 8) as u8);
            o.push(v.len() as u8);
        }
        o.extend_from_slice(v);
        o
    }

    fn cert(nb: (u8, &str), na: (u8, &str), with_version: bool) -> Vec<u8> {
        let mut tbs = Vec::new();
        if with_version {
            tbs.extend(tlv(0xa0, &tlv(0x02, &[2])));
        }
        tbs.extend(tlv(0x02, &[1, 2, 3]));
        tbs.extend(tlv(0x30, &tlv(0x06, &[0x2a, 0x86, 0x48])));
        tbs.extend(tlv(0x30, &tlv(0x31, b"issuer")));
        let mut val = tlv(nb.0, nb.1.as_bytes());
        val.extend(tlv(na.0, na.1.as_bytes()));
        tbs.extend(tlv(0x30, &val));
        tbs.extend(tlv(0x30, b"subject"));
        let mut body = tlv(0x30, &tbs);
        body.extend(tlv(0x30, b"alg"));
        tlv(0x30, &body)
    }

    #[test]
    fn times_are_read_like_rfc5280() {
        assert_eq!(der_time(0x17, b"700101000000Z"), Some(0));
        assert_eq!(der_time(0x18, b"20270315000000Z"), Some(1_805_068_800)); // the P-256 cut-off of techwatch_core
        assert_eq!(der_time(0x17, b"491231235959Z"), Some(der_time(0x18, b"20491231235959Z").unwrap()));
        assert_eq!(der_time(0x17, b"700101000000+"), None);
        assert_eq!(der_time(0x17, b"701301000000Z"), None);
        assert_eq!(der_time(0x18, b"2027031500000Z"), None);
    }

    #[test]
    fn validity_and_profile_from_a_certificate() {
        let c = cert((0x17, "261201000000Z"), (0x17, "270115000000Z"), true); // 45 days
        let (nb, na) = validity(&c).unwrap();
        assert_eq!(na - nb, 45 * 86_400);
        assert_eq!(profile_of(na - nb), Some("tlsserver"));
        let c = cert((0x18, "20261201000000Z"), (0x18, "20270301000000Z"), false); // 90 days
        let (nb, na) = validity(&c).unwrap();
        assert_eq!(profile_of(na - nb), Some("classic"));
        assert_eq!(profile_of(160 * 3600), Some("shortlived"));
        assert_eq!(profile_of(60 * 86_400), None);
        assert_eq!(profile_of(0), None);
        // notAfter before notBefore, a cut certificate, garbage: refused, never half a reading
        assert_eq!(validity(&cert((0x17, "270115000000Z"), (0x17, "261201000000Z"), true)), None);
        assert_eq!(validity(&c[..c.len() - 9]), None);
        assert_eq!(validity(b"\x30\x03abc"), None);
    }

    #[test]
    fn head_text_is_the_sql_text() {
        let org = "0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0";
        let (root, last) = ("a".repeat(64), "b".repeat(128));
        assert_eq!(head_text(org, 3, &root, &last).unwrap(), format!("anexo-trust-head-v1\n{org}\n3\n{root}\n{last}"));
        assert_eq!(head_text(org, 0, &root, &last), None);
        assert_eq!(head_text("0F1E2D3C-4B5A-6978-8796-A5B4C3D2E1F0", 3, &root, &last), None);
        assert_eq!(head_text(org, 3, "A".repeat(64).as_str(), &last), None);
        assert_eq!(head_nonce(&root).unwrap().len(), 32);
        assert_eq!(head_nonce("xyz"), None);
    }

    #[test]
    fn names_and_ids() {
        assert_eq!(key_alg("P-384"), Some("ecdsa-p384"));
        assert_eq!(key_alg("ML-DSA-65"), Some("ml-dsa-65"));
        assert_eq!(key_alg("RSA"), None);
        assert_eq!(key_alg("unreadable"), None);
        assert!(request_id_ok(&"c".repeat(40)));
        assert!(!request_id_ok("short"));
        assert!(!request_id_ok("has space in it ok"));
        assert_eq!(mta_sts_name("Acme.Example."), Some("mta-sts.acme.example".into()));
        assert_eq!(mta_sts_name("bad..example"), None);
        assert_eq!(mta_sts_name("evil.example/x"), None);
        assert_eq!(mta_sts_name("localhost"), None);
        assert!(request_seed("/rpc/x", "n", 7, "h").starts_with("anexo-trust-request-v1\n/rpc/x\n"));
    }

    #[test]
    fn receipt_member_has_the_shape_sql_e284_accepts() {
        let p = receipt_params(1_798_400_000, &"0a".repeat(16), "2fea2f25ccc4c27c").unwrap();
        let i = receipt_input(&p);
        assert_eq!(i, format!("axr=(\"@status\" \"content-digest\");created=1798400000;keyid=\"2fea2f25ccc4c27c\";nonce=\"{}\";tag=\"anexo-trust-receipt\"", "0a".repeat(16)));
        assert!(i.len() <= 1024 && !i.contains(", "));
        let b = receipt_base(200, "sha-512=:x:", &p).unwrap();
        assert!(b.starts_with("\"@status\": 200\n\"content-digest\": sha-512=:x:\n\"@signature-params\": (\"@status\""));
        assert_eq!(receipt_params(1_798_400_000, "short", "k"), None);
        assert_eq!(receipt_params(1_798_400_000, &"0a".repeat(16), "bad kid"), None);
        assert_eq!(receipt_base(99, "d", &p), None);
        assert_eq!(receipt_base(200, "a\nb", &p), None);
    }
}
