// wkd_core (AW-PQC N5, his 23 Dec 2026 08:35 word "N5 PEHLE TARTEEB KE LEHZ SE"): the pure rules of the public key directory for Business Max.
// Web Key Directory, draft-koch-openpgp-webkey-service-22 (22 Jul 2026, read 23 Dec 2026):
//   direct   https://<domain>/.well-known/openpgpkey/hu/<hu>?l=<local>        and  /.well-known/openpgpkey/policy
//   advanced https://openpgpkey.<domain>/.well-known/openpgpkey/<domain>/hu/<hu>?l=<local>  and  .../<domain>/policy
//   hu = z-base-32 of SHA-1 of the local part with ASCII letters lowered (32 characters). The key is binary, not armored.
// std only (the installer tests every *_core.rs alone with rustc --test). The database (SQL E266) decides who is listed; this file only reads the request.

#[derive(Debug, PartialEq, Eq)]
pub enum Ask {
    Key { domain: String, hu: String },
    Receipt { domain: String, hu: String },
    Policy { domain: String },
}

pub const HEAD_PATH: &str = "/receipt/wkd.head";
pub const ZB32: &[u8; 32] = b"ybndrfg8ejkmcpqxot1uwisza345h769";
/// A revoked Max key must stop being handed out within 30 seconds (his 19:40 word on 22 Dec), so caches may keep an answer 30 s at most.
pub const MAX_AGE_S: u32 = 30;
pub const POLICY_TEXT: &str = "mailbox-only\nprotocol-version: 22\n";

pub fn domain_norm(h: &str) -> Option<String> {
    let d = h.trim().trim_end_matches('.').to_ascii_lowercase();
    let d = d.split(':').next().unwrap_or("").to_string();
    if d.is_empty() || d.len() > 253 || !d.contains('.') {
        return None;
    }
    for label in d.split('.') {
        let b = label.as_bytes();
        if b.is_empty() || b.len() > 63 || b[0] == b'-' || b[b.len() - 1] == b'-' || !b.iter().all(|c| c.is_ascii_alphanumeric() || *c == b'-') {
            return None;
        }
    }
    let tld = d.rsplit('.').next().unwrap_or("");
    if tld.len() < 2 || !tld.bytes().all(|c| c.is_ascii_alphabetic()) {
        return None;
    }
    Some(d)
}

pub fn hu_ok(hu: &str) -> bool {
    hu.len() == 32 && hu.bytes().all(|b| ZB32.contains(&b))
}

pub fn local_ok(l: &str) -> bool {
    !l.is_empty() && l.len() <= 64 && l.bytes().all(|b| b.is_ascii_alphanumeric() || b"._%+-".contains(&b))
}

/// Reads the request: Host header + the path after /.well-known/openpgpkey/. The advanced host openpgpkey.<domain> must name the same domain in the path.
pub fn parse(host: &str, rest: &str) -> Option<Ask> {
    let host = domain_norm(host)?;
    let parts: Vec<&str> = rest.trim_start_matches('/').split('/').collect();
    let (domain, tail): (String, &[&str]) = match host.strip_prefix("openpgpkey.") {
        Some(base) => {
            let first = domain_norm(parts.first()?)?;
            if first != base {
                return None;
            }
            (first, &parts[1..])
        }
        None => (host, &parts[..]),
    };
    match tail {
        ["policy"] => Some(Ask::Policy { domain }),
        ["hu", h] if hu_ok(h) => Some(Ask::Key { domain, hu: h.to_string() }),
        ["hu", h, "receipt"] if hu_ok(h) => Some(Ask::Receipt { domain, hu: h.to_string() }),
        _ => None,
    }
}

/// The l=... value of the query, percent decoded and checked; None when absent, Err when malformed.
pub fn local_from_query(q: Option<&str>) -> Result<Option<String>, ()> {
    let Some(q) = q else { return Ok(None) };
    for pair in q.split('&') {
        if let Some(v) = pair.strip_prefix("l=") {
            let d = pct_decode(v).ok_or(())?;
            return if local_ok(&d) { Ok(Some(d)) } else { Err(()) };
        }
    }
    Ok(None)
}

fn pct_decode(s: &str) -> Option<String> {
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        match b[i] {
            b'%' => {
                let h = std::str::from_utf8(b.get(i + 1..i + 3)?).ok()?;
                out.push(u8::from_str_radix(h, 16).ok()?);
                i += 3;
            }
            b'+' => {
                out.push(b'+');
                i += 1;
            }
            c => {
                out.push(c);
                i += 1;
            }
        }
    }
    String::from_utf8(out).ok()
}

/// z-base-32 (RFC 6189 5.1.6), the encoding of the hu.
pub fn zbase32(data: &[u8]) -> String {
    let mut out = String::new();
    let (mut buf, mut bits) = (0u32, 0u32);
    for &b in data {
        buf = ((buf & 0xff) << 8) | b as u32;
        bits += 8;
        while bits >= 5 {
            out.push(ZB32[((buf >> (bits - 5)) & 31) as usize] as char);
            bits -= 5;
        }
    }
    if bits > 0 {
        out.push(ZB32[((buf << (5 - bits)) & 31) as usize] as char);
    }
    out
}

/// SHA-1 (FIPS 180-4), std only, used ONLY to name a directory entry the way the WKD draft says (not for security).
pub fn sha1(msg: &[u8]) -> [u8; 20] {
    let mut h: [u32; 5] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0];
    let mut m = msg.to_vec();
    let bl = (msg.len() as u64).wrapping_mul(8);
    m.push(0x80);
    while m.len() % 64 != 56 {
        m.push(0);
    }
    m.extend_from_slice(&bl.to_be_bytes());
    for c in m.chunks(64) {
        let mut w = [0u32; 80];
        for i in 0..16 {
            w[i] = u32::from_be_bytes([c[4 * i], c[4 * i + 1], c[4 * i + 2], c[4 * i + 3]]);
        }
        for i in 16..80 {
            w[i] = (w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16]).rotate_left(1);
        }
        let (mut a, mut b, mut cc, mut d, mut e) = (h[0], h[1], h[2], h[3], h[4]);
        for (i, wi) in w.iter().enumerate() {
            let (f, k) = match i {
                0..=19 => ((b & cc) | (!b & d), 0x5A827999),
                20..=39 => (b ^ cc ^ d, 0x6ED9EBA1),
                40..=59 => ((b & cc) | (b & d) | (cc & d), 0x8F1BBCDC),
                _ => (b ^ cc ^ d, 0xCA62C1D6),
            };
            let t = a.rotate_left(5).wrapping_add(f).wrapping_add(e).wrapping_add(k).wrapping_add(*wi);
            e = d;
            d = cc;
            cc = b.rotate_left(30);
            b = a;
            a = t;
        }
        h[0] = h[0].wrapping_add(a);
        h[1] = h[1].wrapping_add(b);
        h[2] = h[2].wrapping_add(cc);
        h[3] = h[3].wrapping_add(d);
        h[4] = h[4].wrapping_add(e);
    }
    let mut out = [0u8; 20];
    for (i, v) in h.iter().enumerate() {
        out[4 * i..4 * i + 4].copy_from_slice(&v.to_be_bytes());
    }
    out
}

pub fn hu_of(local: &str) -> Option<String> {
    if !local_ok(local) {
        return None;
    }
    Some(zbase32(&sha1(local.to_ascii_lowercase().as_bytes())))
}

/// The text the engine signs for a company directory head; MUST equal public.wkd_head_text266 (the org only as SHA-256 hex, computed by the glue).
pub fn head_text(org256: &str, size: i64, root: &str, ts: i64) -> String {
    format!("anexomail.com/wkd/v1\n{org256}\n{size}\n{root}\n{ts}")
}

pub fn head_nonce(root: &str) -> Option<String> {
    if root.len() == 64 && root.bytes().all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase()) {
        Some(root[..32].to_string())
    } else {
        None
    }
}

/// A request brake per network address: at most this many directory answers per minute.
pub const BRAKE_PER_MIN: u32 = 120;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_wkd_vector_and_sha1() {
        assert_eq!(hu_of("Joe.Doe").as_deref(), Some("iy9q119eutrkn8s1mk4r39qejnbu3n5q"));
        assert_eq!(hu_of("joe.doe"), hu_of("JOE.DOE"));
        let hex: String = sha1(b"abc").iter().map(|b| format!("{b:02x}")).collect();
        assert_eq!(hex, "a9993e364706816aba3e25717850c26c9cd0d89d");
        let hex: String = sha1(b"").iter().map(|b| format!("{b:02x}")).collect();
        assert_eq!(hex, "da39a3ee5e6b4b0d3255bfef95601890afd80709");
        assert_eq!(zbase32(&[0x00]), "yy");
        assert_eq!(zbase32(&[0xff]), "9h");
        assert!(hu_of("a b").is_none() && hu_of("").is_none() && hu_of(&"a".repeat(65)).is_none());
    }

    #[test]
    fn direct_and_advanced_requests() {
        let hu = hu_of("nauman").unwrap();
        assert_eq!(parse("Example.COM", &format!("hu/{hu}")), Some(Ask::Key { domain: "example.com".into(), hu: hu.clone() }));
        assert_eq!(parse("example.com:443", "policy"), Some(Ask::Policy { domain: "example.com".into() }));
        assert_eq!(parse("openpgpkey.example.com", &format!("example.com/hu/{hu}")), Some(Ask::Key { domain: "example.com".into(), hu: hu.clone() }));
        assert_eq!(parse("openpgpkey.example.com", "example.com/policy"), Some(Ask::Policy { domain: "example.com".into() }));
        assert_eq!(parse("example.com", &format!("hu/{hu}/receipt")), Some(Ask::Receipt { domain: "example.com".into(), hu: hu.clone() }));
        // refusals: another domain in the advanced path, a bad hu, extra parts, a host without a dot, a path trick
        assert_eq!(parse("openpgpkey.example.com", &format!("other.com/hu/{hu}")), None);
        assert_eq!(parse("example.com", "hu/NOT-A-HU"), None);
        assert_eq!(parse("example.com", &format!("hu/{hu}/x/y")), None);
        assert_eq!(parse("localhost", &format!("hu/{hu}")), None);
        assert_eq!(parse("example.com", &format!("../hu/{hu}")), None);
        assert_eq!(parse("ex_ample.com", "policy"), None);
    }

    #[test]
    fn the_local_part_from_the_query() {
        assert_eq!(local_from_query(Some("l=Joe.Doe")), Ok(Some("Joe.Doe".into())));
        assert_eq!(local_from_query(Some("x=1&l=joe%2Bwork")), Ok(Some("joe+work".into())));
        assert_eq!(local_from_query(None), Ok(None));
        assert_eq!(local_from_query(Some("other=1")), Ok(None));
        assert!(local_from_query(Some("l=a%20b")).is_err());
        assert!(local_from_query(Some("l=%zz")).is_err());
        assert!(local_from_query(Some("l=")).is_err());
    }

    #[test]
    fn head_text_and_policy() {
        assert_eq!(head_text("ab", 2, "cd", 9), "anexomail.com/wkd/v1\nab\n2\ncd\n9");
        assert_eq!(head_nonce(&"a".repeat(64)).as_deref(), Some(&"a".repeat(32)[..]));
        assert!(head_nonce("AB").is_none());
        assert!(POLICY_TEXT.starts_with("mailbox-only") && MAX_AGE_S <= 30);
    }
}
