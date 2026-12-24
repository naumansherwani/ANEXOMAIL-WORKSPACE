// mtasts_core — pure rules of the awam mail trust module (SQL E273): MTA-STS for every package, DANE for Business Pro and above. std only; `rustc --test` runs it alone.
//   his 24 Dec 2026 07:39 word: "CODES LIKHO AUR SABIT KER DO"; 07:45: "MTA _STS SAB KO MILE BUSINESS PRO KO AUR IS SE UPER WALON KO MILE GA"
// What is here: the policy host name rule (mta-sts.<domain>), a strict reader of the policy text the database hands over (RFC 8461: version, mode, mx, max_age,
// CRLF), the head text the signer signs (it must equal the database's), a DNS question with the DNSSEC bits set and a reader for the AD flag and TLSA records
// (RFC 6698 type 52), a walker that finds the public key block (SPKI) inside a certificate (for the "3 1 1" TLSA value of RFC 7672 / RFC 7671 5.1), and plain
// words for every refusal. No network, no clock, no outside crate.

pub const PROCS: [&str; 4] = ["mail.trust.state", "mail.trust.set", "mail.trust.receipt", "mail.trust.packages"];
pub const HEAD_PATH: &str = "/mailtrust/head";
pub const POLICY_PATH: &str = "/.well-known/mta-sts.txt";
pub const T_TLSA: u16 = 52;
pub const T_MX: u16 = 15;
pub const MAX_AGE_TOP: i64 = 31_557_600;

pub fn owns_name(proc: &str) -> bool {
    PROCS.contains(&proc)
}

/// A plain lower-case domain: labels of letters, digits and hyphens, at least one dot, never an address or a path.
pub fn domain_norm(s: &str) -> Option<String> {
    let d = s.trim().trim_end_matches('.').to_ascii_lowercase();
    if d.len() < 4 || d.len() > 253 || !d.contains('.') {
        return None;
    }
    for l in d.split('.') {
        if l.is_empty() || l.len() > 63 || l.starts_with('-') || l.ends_with('-') || !l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-') {
            return None;
        }
    }
    if d.rsplit('.').next().map(|t| t.bytes().all(|b| b.is_ascii_digit())).unwrap_or(true) {
        return None; // an IP address is not a domain
    }
    Some(d)
}

/// The domain a policy request is for, from the Host header: exactly "mta-sts.<domain>" (a port is dropped). Anything else => None => 404.
pub fn policy_host_domain(host: &str) -> Option<String> {
    let h = host.trim().to_ascii_lowercase();
    let h = match h.rsplit_once(':') {
        Some((name, port)) if !port.is_empty() && port.bytes().all(|b| b.is_ascii_digit()) => name.to_string(),
        _ => h,
    };
    domain_norm(h.strip_prefix("mta-sts.")?)
}

/// The domain of a certificate question (Caddy on-demand): "mta-sts.<domain>" => Some(domain).
pub fn ask_domain(name: &str) -> Option<String> {
    domain_norm(domain_norm(name)?.strip_prefix("mta-sts.")?)
}

pub fn mode_ok(m: &str) -> bool {
    matches!(m, "testing" | "enforce" | "none")
}

pub fn max_age_ok(n: i64) -> bool {
    (86_400..=MAX_AGE_TOP).contains(&n)
}

pub fn request_id_ok(s: &str) -> bool {
    (16..=64).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
}

/// The policy as a sending server reads it (RFC 8461 3.2). The engine serves a text ONLY when this reader accepts it: version first and STSv1, a known mode,
/// at least one mx (none needed for mode none), max_age a number up to one year, every line ended by CRLF, nothing after the last line.
#[derive(Debug, PartialEq, Eq)]
pub struct Policy {
    pub mode: String,
    pub max_age: i64,
    pub mx: Vec<String>,
}

pub fn policy_read(text: &str) -> Option<Policy> {
    if text.len() > 4096 || !text.ends_with("\r\n") || !text.is_ascii() {
        return None;
    }
    let body = &text[..text.len() - 2];
    let (mut mode, mut max_age, mut mx, mut first) = (None, None, Vec::new(), true);
    for line in body.split("\r\n") {
        if line.contains('\n') || line.contains('\r') {
            return None;
        }
        let (k, v) = line.split_once(':')?;
        let v = v.trim();
        match k {
            "version" if first && v == "STSv1" => {}
            "version" => return None,
            _ if first => return None,
            "mode" if mode.is_none() && mode_ok(v) => mode = Some(v.to_string()),
            "max_age" if max_age.is_none() => max_age = Some(v.parse::<i64>().ok().filter(|n| (0..=MAX_AGE_TOP).contains(n) && v.bytes().all(|b| b.is_ascii_digit()))?),
            "mx" => mx.push(mx_pattern(v)?),
            _ => return None, // the database writes only these four keys; anything else is not our text
        }
        first = false;
    }
    let (mode, max_age) = (mode?, max_age?);
    if mode != "none" && mx.is_empty() {
        return None;
    }
    Some(Policy { mode, max_age, mx })
}

fn mx_pattern(v: &str) -> Option<String> {
    let host = v.strip_prefix("*.").unwrap_or(v);
    domain_norm(host).filter(|d| d == host).map(|_| v.to_string())
}

/// The text of a head (must equal the database's mail_trust_heads273.head_text byte for byte).
pub fn head_text(size: i64, root: &str, last512: &str) -> Option<String> {
    if size < 1 || !hex_n(root, 64) || !hex_n(last512, 128) {
        return None;
    }
    Some(format!("anexo-mail-trust-head-v1\n{size}\n{root}\n{last512}"))
}

pub fn head_nonce(root: &str) -> Option<String> {
    hex_n(root, 64).then(|| root[..32].to_string())
}

pub fn hex_n(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

pub fn hex(b: &[u8]) -> String {
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push_str(&format!("{x:02x}"));
    }
    s
}

// ── DNS with the DNSSEC bits (RFC 4035 3.2: AD in the query asks for the flag; RFC 6891 OPT with DO) ───────────────────────────────────────

/// One question with RD and AD set and an OPT record that says DO (DNSSEC OK), 1232 bytes of room.
pub fn dns_query(id: u16, name: &str, qtype: u16) -> Option<Vec<u8>> {
    let name = domain_name_wire(name)?;
    let mut p = Vec::with_capacity(40 + name.len());
    p.extend_from_slice(&id.to_be_bytes());
    p.extend_from_slice(&[0x01, 0x20]); // RD, AD
    p.extend_from_slice(&[0, 1, 0, 0, 0, 0, 0, 1]); // one question, one additional (OPT)
    p.extend_from_slice(&name);
    p.extend_from_slice(&qtype.to_be_bytes());
    p.extend_from_slice(&[0, 1]); // IN
    p.extend_from_slice(&[0, 0, 41, 0x04, 0xd0, 0, 0, 0x80, 0, 0, 0]); // root, OPT, 1232, ext rcode 0, version 0, DO, no data
    Some(p)
}

fn domain_name_wire(name: &str) -> Option<Vec<u8>> {
    let n = name.trim().trim_end_matches('.').to_ascii_lowercase();
    if n.is_empty() || n.len() > 253 {
        return None;
    }
    let mut out = Vec::new();
    for l in n.split('.') {
        if l.is_empty() || l.len() > 63 || !l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-' || b == b'_') {
            return None;
        }
        out.push(l.len() as u8);
        out.extend_from_slice(l.as_bytes());
    }
    out.push(0);
    Some(out)
}

#[derive(Debug, Default, PartialEq, Eq)]
pub struct DnsAnswer {
    pub id: u16,
    pub rcode: u8,
    /// the resolver validated the answer (AD flag)
    pub ad: bool,
    /// every TLSA record of the answer: usage, selector, matching type, data
    pub tlsa: Vec<(u8, u8, u8, Vec<u8>)>,
    /// how many MX records the answer holds
    pub mx: usize,
}

fn skip_name(b: &[u8], mut i: usize) -> Option<usize> {
    for _ in 0..128 {
        let l = *b.get(i)? as usize;
        if l == 0 {
            return Some(i + 1);
        }
        if l & 0xc0 == 0xc0 {
            b.get(i + 1)?;
            return Some(i + 2);
        }
        if l > 63 {
            return None;
        }
        i += 1 + l;
    }
    None
}

/// Reads a reply: header flags and the answer section. A truncated or malformed packet => None (never a half answer).
pub fn dns_read(b: &[u8]) -> Option<DnsAnswer> {
    if b.len() < 12 || b[2] & 0x80 == 0 || b[2] & 0x02 != 0 {
        return None; // not a reply, or truncated
    }
    let mut a = DnsAnswer { id: u16::from_be_bytes([b[0], b[1]]), rcode: b[3] & 0x0f, ad: b[3] & 0x20 != 0, ..Default::default() };
    let (qd, an) = (u16::from_be_bytes([b[4], b[5]]) as usize, u16::from_be_bytes([b[6], b[7]]) as usize);
    let mut i = 12;
    for _ in 0..qd {
        i = skip_name(b, i)? + 4;
    }
    for _ in 0..an {
        i = skip_name(b, i)?;
        let h = b.get(i..i + 10)?;
        let (t, len) = (u16::from_be_bytes([h[0], h[1]]), u16::from_be_bytes([h[8], h[9]]) as usize);
        let rd = b.get(i + 10..i + 10 + len)?;
        if t == T_TLSA && rd.len() >= 4 {
            a.tlsa.push((rd[0], rd[1], rd[2], rd[3..].to_vec()));
        } else if t == T_MX {
            a.mx += 1;
        }
        i += 10 + len;
    }
    Some(a)
}

/// The "3 1 1 <64 hex>" values of an answer (DANE-EE, SPKI, SHA-256: RFC 7671 5.1). Other kinds are left out.
pub fn tlsa_311(a: &DnsAnswer) -> Vec<String> {
    let mut v: Vec<String> = a.tlsa.iter().filter(|(u, s, m, d)| *u == 3 && *s == 1 && *m == 1 && d.len() == 32).map(|(_, _, _, d)| format!("3 1 1 {}", hex(d))).collect();
    v.sort();
    v.dedup();
    v
}

// ── The public key block of a certificate (DER): Certificate -> tbsCertificate -> subjectPublicKeyInfo ─────────────────────────────────────

fn der_item(b: &[u8], at: usize) -> Option<(u8, usize, usize)> {
    // (tag, start of content, end of content)
    let tag = *b.get(at)?;
    let l0 = *b.get(at + 1)? as usize;
    let (len, hdr) = if l0 < 0x80 {
        (l0, 2)
    } else {
        let n = l0 & 0x7f;
        if n == 0 || n > 4 {
            return None;
        }
        let mut len = 0usize;
        for k in 0..n {
            len = (len << 8) | *b.get(at + 2 + k)? as usize;
        }
        (len, 2 + n)
    };
    let end = at.checked_add(hdr)?.checked_add(len)?;
    if end > b.len() {
        return None;
    }
    Some((tag, at + hdr, end))
}

/// The whole subjectPublicKeyInfo element (tag, length and content) of an X.509 certificate; its SHA-256 is the "3 1 1" TLSA value.
pub fn spki_der(cert: &[u8]) -> Option<&[u8]> {
    let (t, c0, c1) = der_item(cert, 0)?;
    if t != 0x30 || c1 != cert.len() {
        return None;
    }
    let (t, mut i, tbs_end) = der_item(cert, c0)?;
    if t != 0x30 {
        return None;
    }
    // [0] version (optional), serial, signature algorithm, issuer, validity, subject, then the key block
    if *cert.get(i)? == 0xa0 {
        i = der_item(cert, i)?.2;
    }
    for want in [0x02u8, 0x30, 0x30, 0x30, 0x30] {
        let (t, _, e) = der_item(cert, i)?;
        if t != want {
            return None;
        }
        i = e;
    }
    let (t, _, e) = der_item(cert, i)?;
    if t != 0x30 || e > tbs_end {
        return None;
    }
    Some(&cert[i..e])
}

// ── Words ───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────

pub fn door_status(why: &str) -> u16 {
    match why {
        "bad_input" | "idempotency_conflict" => 400,
        "not_manager" | "not_in_plan" => 403,
        "not_verified" | "not_found" => 404,
        "slow_down" => 429,
        "no_head_yet" => 409,
        _ => 422,
    }
}

/// Plain words for a customer. No technology word.
pub fn door_words(why: &str) -> &'static str {
    match why {
        "bad_input" => "Something in the request was not right. Please try again.",
        "not_verified" => "Verify this domain first. Then you can protect its mail delivery here.",
        "not_manager" => "Only the owner or an admin of your company can change this.",
        "not_in_plan" => "This is not part of your plan.",
        "slow_down" => "This was changed many times today. Please try again tomorrow.",
        "idempotency_conflict" => "This change was already sent with other values. Please try again.",
        "no_head_yet" => "The record of this change is being prepared. Please try again in a minute.",
        "not_found" => "This could not be found.",
        _ => "This could not be done. Please try again.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names() {
        assert!(owns_name("mail.trust.state") && owns_name("mail.trust.set") && owns_name("mail.trust.receipt") && owns_name("mail.trust.packages"));
        assert!(!owns_name("mail.trust") && !owns_name("mail.trust.state2") && !owns_name("mail.wkd.state"));
        assert_eq!(policy_host_domain("mta-sts.Example.com").as_deref(), Some("example.com"));
        assert_eq!(policy_host_domain("mta-sts.example.com:443").as_deref(), Some("example.com"));
        assert_eq!(policy_host_domain("mta-sts.anexomail.com").as_deref(), Some("anexomail.com"));
        for bad in ["example.com", "mta-sts.", "mta-sts.localhost", "xmta-sts.example.com", "mta-sts.exa mple.com", "mta-sts.example.com/x", "mta-sts.-a.com", "mta-sts.1.2.3.4", "", "mta-sts.example.com:abc"] {
            assert_eq!(policy_host_domain(bad), None, "{bad}");
        }
        assert_eq!(ask_domain("mta-sts.acme.co.uk").as_deref(), Some("acme.co.uk"));
        assert_eq!(ask_domain("openpgpkey.acme.co.uk"), None);
        assert_eq!(ask_domain("acme.co.uk"), None);
        assert!(domain_norm("a.b").is_none() && domain_norm("ab.cd").is_some() && domain_norm("a_b.com").is_none());
    }

    #[test]
    fn policy_reader_is_strict() {
        let good = "version: STSv1\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\n";
        assert_eq!(policy_read(good), Some(Policy { mode: "testing".into(), max_age: 86400, mx: vec!["mail.anexomail.com".into()] }));
        assert!(policy_read("version: STSv1\r\nmode: enforce\r\nmx: mail.anexomail.com\r\nmx: *.anexomail.com\r\nmax_age: 31557600\r\n").is_some());
        assert!(policy_read("version: STSv1\r\nmode: none\r\nmax_age: 86400\r\n").is_some(), "mode none needs no mx");
        for bad in [
            "version: STSv1\nmode: testing\nmx: mail.anexomail.com\nmax_age: 86400\n",                   // bare LF
            "mode: testing\r\nversion: STSv1\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\n",           // version not first
            "version: STSv2\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\n",
            "version: STSv1\r\nmode: strict\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\n",
            "version: STSv1\r\nmode: enforce\r\nmax_age: 86400\r\n",                                     // enforce with no mx
            "version: STSv1\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: 31557601\r\n",        // above one year
            "version: STSv1\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: -1\r\n",
            "version: STSv1\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: 86400",               // no final CRLF
            "version: STSv1\r\nmode: testing\r\nmode: enforce\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\n",
            "version: STSv1\r\nmode: testing\r\nmx: mail.*.com\r\nmax_age: 86400\r\n",                   // a wildcard that is not the first label
            "version: STSv1\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\nextra: 1\r\n",
            "version: STSv1\r\nmode: testing\r\nmx: mail.anexomail.com\r\nmax_age: 86400\r\n\r\n",
            "",
        ] {
            assert_eq!(policy_read(bad), None, "{bad:?}");
        }
        assert!(mode_ok("enforce") && !mode_ok("Enforce") && max_age_ok(86400) && !max_age_ok(86399) && !max_age_ok(MAX_AGE_TOP + 1));
        assert!(request_id_ok("req-0123456789abcdef") && !request_id_ok("short") && !request_id_ok("has space 0123456789"));
    }

    #[test]
    fn head_text_is_the_database_text() {
        let root = "a".repeat(64);
        let l = "b".repeat(128);
        assert_eq!(head_text(3, &root, &l).unwrap(), format!("anexo-mail-trust-head-v1\n3\n{root}\n{l}"));
        assert!(head_text(0, &root, &l).is_none() && head_text(1, "zz", &l).is_none() && head_text(1, &root, "b").is_none());
        assert!(head_text(1, &root.to_uppercase(), &l).is_none());
        assert_eq!(head_nonce(&root).unwrap().len(), 32);
        assert!(head_nonce("x").is_none());
    }

    fn reply(id: u16, flags3: u8, answers: &[(u16, Vec<u8>)]) -> Vec<u8> {
        let mut p = dns_query(id, "_25._tcp.mail.anexomail.com", T_TLSA).unwrap();
        p.truncate(p.len() - 11); // drop OPT
        p[2] = 0x81;
        p[3] = flags3;
        p[6..8].copy_from_slice(&(answers.len() as u16).to_be_bytes());
        p[10..12].copy_from_slice(&[0, 0]);
        for (t, rd) in answers {
            p.extend_from_slice(&[0xc0, 12]);
            p.extend_from_slice(&t.to_be_bytes());
            p.extend_from_slice(&[0, 1, 0, 0, 1, 0x2c]);
            p.extend_from_slice(&(rd.len() as u16).to_be_bytes());
            p.extend_from_slice(rd);
        }
        p
    }

    #[test]
    fn dns_question_and_answer() {
        let q = dns_query(0x1234, "_25._tcp.mail.anexomail.com", T_TLSA).unwrap();
        assert_eq!(&q[..4], &[0x12, 0x34, 0x01, 0x20], "RD and AD are set");
        assert_eq!(&q[q.len() - 11..q.len() - 8], &[0, 0, 41], "an OPT record follows the question");
        assert_eq!(q[q.len() - 4], 0x80, "DO is set");
        assert!(dns_query(1, "bad name.com", T_TLSA).is_none() && dns_query(1, "", T_MX).is_none());
        let mut k = vec![3u8, 1, 1];
        k.extend_from_slice(&[0xab; 32]);
        let mut other = vec![2u8, 0, 1];
        other.extend_from_slice(&[0xcd; 32]);
        let a = dns_read(&reply(0x1234, 0xa0, &[(T_TLSA, k.clone()), (T_TLSA, other), (T_TLSA, k)])).unwrap();
        assert!(a.ad && a.rcode == 0 && a.id == 0x1234 && a.tlsa.len() == 3);
        assert_eq!(tlsa_311(&a), vec![format!("3 1 1 {}", "ab".repeat(32))], "only 3 1 1 values, once");
        let b = dns_read(&reply(7, 0x80, &[(T_MX, vec![0, 10, 4, b'm', b'a', b'i', b'l', 0])])).unwrap();
        assert!(!b.ad && b.mx == 1 && tlsa_311(&b).is_empty(), "no AD flag = not validated");
        let nx = dns_read(&reply(7, 0x83, &[])).unwrap();
        assert_eq!(nx.rcode, 3);
        // malformed or truncated packets are never half read
        let full = reply(1, 0xa0, &[(T_TLSA, vec![3, 1, 1, 9, 9, 9, 9])]);
        assert!(dns_read(&full[..full.len() - 3]).is_none());
        assert!(dns_read(&q).is_none(), "a question is not a reply");
        let mut tc = full.clone();
        tc[2] |= 0x02;
        assert!(dns_read(&tc).is_none(), "a truncated reply is refused");
        assert!(dns_read(&[0u8; 5]).is_none());
    }

    fn der(tag: u8, content: &[u8]) -> Vec<u8> {
        let mut o = vec![tag];
        if content.len() < 0x80 {
            o.push(content.len() as u8);
        } else if content.len() < 0x100 {
            o.extend_from_slice(&[0x81, content.len() as u8]);
        } else {
            o.extend_from_slice(&[0x82, (content.len() >> 8) as u8, content.len() as u8]);
        }
        o.extend_from_slice(content);
        o
    }

    #[test]
    fn the_key_block_of_a_certificate() {
        let spki = der(0x30, &[der(0x30, &[6, 3, 0x2b, 0x65, 0x70]).as_slice(), der(0x03, &[0u8; 33]).as_slice()].concat());
        let tbs_parts = [
            der(0xa0, &der(0x02, &[2])),
            der(0x02, &[1, 2, 3]),
            der(0x30, &[6, 3, 0x2b, 0x65, 0x70]),
            der(0x30, &[0x31, 0]),
            der(0x30, &[0x17, 0, 0x17, 0]),
            der(0x30, &[0x31, 0]),
            spki.clone(),
            der(0xa3, &vec![0u8; 200]),
        ];
        let tbs = der(0x30, &tbs_parts.concat());
        let cert = der(0x30, &[tbs.as_slice(), der(0x30, &[6, 3, 0x2b, 0x65, 0x70]).as_slice(), der(0x03, &[0u8; 65]).as_slice()].concat());
        assert_eq!(spki_der(&cert), Some(spki.as_slice()));
        // a version-less (v1) certificate
        let tbs1 = der(0x30, &tbs_parts[1..7].concat());
        let cert1 = der(0x30, &[tbs1.as_slice(), der(0x30, &[0]).as_slice(), der(0x03, &[0]).as_slice()].concat());
        assert_eq!(spki_der(&cert1), Some(spki.as_slice()));
        // cut, padded or reordered input is refused
        assert!(spki_der(&cert[..cert.len() - 1]).is_none());
        let mut padded = cert.clone();
        padded.push(0);
        assert!(spki_der(&padded).is_none());
        assert!(spki_der(&[]).is_none() && spki_der(&[0x30, 0x84, 0xff, 0xff, 0xff, 0xff]).is_none());
        let wrong = der(0x30, &[der(0x30, &[der(0x02, &[1]).as_slice(), spki.as_slice()].concat()).as_slice(), &[][..]].concat());
        assert!(spki_der(&wrong).is_none());
    }

    #[test]
    fn words_are_plain() {
        for w in ["bad_input", "not_verified", "not_manager", "not_in_plan", "slow_down", "idempotency_conflict", "no_head_yet", "not_found", "anything"] {
            let t = door_words(w).to_lowercase();
            for tech in ["mta-sts", "dane", "tlsa", "dnssec", "sql", "rust", "hash", "merkle", "rfc"] {
                assert!(!t.contains(tech), "{w}: {tech}");
            }
            assert!((400..=429).contains(&door_status(w)));
        }
        assert_eq!(door_status("not_manager"), 403);
        assert_eq!(door_status("slow_down"), 429);
    }
}
