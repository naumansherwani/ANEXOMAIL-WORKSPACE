//! K11.2 K2-24 + K2-17 (his 27 Dec 2026 01:24 and 11:29 words): the technology watch of Anexomail, pure rules, std only.
//! FIRST ADOPTER LAW: "her new world main jo bhi naya aye ga seedha security@anexomail.com pe alert aye ga".
//! The glue reads the outside facts (the Let's Encrypt production directory, the CAA of anexomail.com through the server's own resolver,
//! the IETF state of the Merkle Tree Certificates draft, the served certificate chains); this file turns them into one canonical text
//! and into named conditions, and says which condition is new. Nothing here touches the network, a key or a secret.

pub const LE_DIRECTORY: &str = "https://acme-v02.api.letsencrypt.org/directory";
pub const MTC_DRAFT: &str = "draft-ietf-plants-merkle-tree-certs";
/// Our own programs speak this draft (wimse2_core PROFILE). A newer revision or the RFC is news for security@ (his 28 Dec 2026 02:00 word).
pub const WIMSE_DRAFT: &str = "draft-ietf-wimse-http-signature";
pub const WIMSE_PINNED_REV: &str = "09";
pub const APEX: &str = "anexomail.com";
/// Chrome stops trusting chains that include a CA with an ECDSA P-256 key from 15 March 2027 00:00 UTC (Chrome root policy, Dec 2026).
pub const P256_CUTOFF: i64 = 1_805_068_800;
/// DNS type CAA (RFC 8659).
pub const T_CAA: u16 = 257;
/// The names whose served chains are read over TLS to this machine (the founder name answers only over QUIC, its key is read by its own checker).
pub const CHAIN_NAMES: [&str; 4] = ["anexomail.com", "www.anexomail.com", "anexochat.anexomail.com", "commandcenteros.anexomail.com"];
pub const SECURITY_MAILBOX: &str = "security@anexomail.com";

// ── Profiles of the Let's Encrypt production directory ──────────────────────────────────────────────────────────────────────────────────────

/// A profile name as Let's Encrypt writes it: 1 to 40 of a-z, 0-9 and the hyphen. Anything else is left out, never shown or mailed.
pub fn profile_name_ok(s: &str) -> bool {
    !s.is_empty() && s.len() <= 40 && s.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-') && !s.starts_with('-')
}

pub fn profiles<I: IntoIterator<Item = String>>(names: I) -> Vec<String> {
    let mut v: Vec<String> = names.into_iter().filter(|n| profile_name_ok(n)).collect();
    v.sort();
    v.dedup();
    v.truncate(64);
    v
}

/// Merkle Tree Certificates arrive at Let's Encrypt as a profile whose name starts with mtc (mtcshortlived on Staging today).
pub fn is_mtc_profile(p: &str) -> bool {
    p.starts_with("mtc")
}

// ── DNS: one CAA question and its answer ────────────────────────────────────────────────────────────────────────────────────────────────────

fn name_wire(name: &str) -> Option<Vec<u8>> {
    let n = name.trim().trim_end_matches('.').to_ascii_lowercase();
    if n.is_empty() || n.len() > 253 {
        return None;
    }
    let mut out = Vec::new();
    for l in n.split('.') {
        if l.is_empty() || l.len() > 63 || !l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-') {
            return None;
        }
        out.push(l.len() as u8);
        out.extend_from_slice(l.as_bytes());
    }
    out.push(0);
    Some(out)
}

/// One question with RD and AD set and an OPT record with DO (RFC 4035 3.2, RFC 6891), 1232 bytes of room.
pub fn dns_query(id: u16, name: &str, qtype: u16) -> Option<Vec<u8>> {
    let name = name_wire(name)?;
    let mut p = Vec::with_capacity(40 + name.len());
    p.extend_from_slice(&id.to_be_bytes());
    p.extend_from_slice(&[0x01, 0x20, 0, 1, 0, 0, 0, 0, 0, 1]);
    p.extend_from_slice(&name);
    p.extend_from_slice(&qtype.to_be_bytes());
    p.extend_from_slice(&[0, 1]);
    p.extend_from_slice(&[0, 0, 41, 0x04, 0xd0, 0, 0, 0x80, 0, 0, 0]);
    Some(p)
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

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Caa {
    pub flags: u8,
    pub tag: String,
    pub value: String,
}

#[derive(Debug, Default, PartialEq, Eq)]
pub struct CaaAnswer {
    pub id: u16,
    pub rcode: u8,
    /// the resolver validated the answer (DNSSEC, AD flag)
    pub ad: bool,
    pub records: Vec<Caa>,
}

/// Reads a reply. A truncated or malformed packet => None, never half an answer. Only CAA records of the answer section are kept;
/// a tag must be 1 to 15 of a-z and 0-9 (RFC 8659 4.1), a value must be printable ASCII without a line break.
pub fn caa_read(b: &[u8]) -> Option<CaaAnswer> {
    if b.len() < 12 || b[2] & 0x80 == 0 || b[2] & 0x02 != 0 {
        return None;
    }
    let mut a = CaaAnswer { id: u16::from_be_bytes([b[0], b[1]]), rcode: b[3] & 0x0f, ad: b[3] & 0x20 != 0, records: Vec::new() };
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
        if t == T_CAA {
            let tl = *rd.get(1)? as usize;
            let tag = rd.get(2..2 + tl)?;
            let val = rd.get(2 + tl..)?;
            if tl == 0 || tl > 15 || !tag.iter().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c.is_ascii_uppercase()) {
                return None;
            }
            if !val.iter().all(|c| (0x20..0x7f).contains(c)) {
                return None;
            }
            a.records.push(Caa { flags: rd[0], tag: String::from_utf8_lossy(tag).to_ascii_lowercase(), value: String::from_utf8_lossy(val).into_owned() });
        }
        i += 10 + len;
    }
    a.records.sort_by(|x, y| (x.tag.as_str(), x.value.as_str(), x.flags).cmp(&(y.tag.as_str(), y.value.as_str(), y.flags)));
    a.records.dedup();
    Some(a)
}

/// The issuer domain of an issue or issuewild value: the text before the first ';', trimmed and lower case (RFC 8659 4.2). ";" alone = nobody.
fn issuer(v: &str) -> String {
    v.split(';').next().unwrap_or("").trim().to_ascii_lowercase()
}

/// TW-3: the CAA rule of anexomail.com. Only letsencrypt.org may issue, an iodef to security@ must stand, an unknown critical flag is refused.
/// The accounturi and validationmethods parameters (RFC 8657, K2-22) are allowed as long as the issuer stays letsencrypt.org.
pub fn caa_verdict(rs: &[Caa]) -> Result<(), &'static str> {
    if rs.is_empty() {
        return Err("no CAA record, so every certificate authority may issue");
    }
    let mut le = false;
    let mut iodef = false;
    for r in rs {
        match r.tag.as_str() {
            "issue" | "issuewild" => {
                let who = issuer(&r.value);
                if who == "letsencrypt.org" {
                    if r.tag == "issue" {
                        le = true;
                    }
                } else if !who.is_empty() {
                    return Err("another certificate authority is allowed to issue");
                }
            }
            "iodef" => {
                if r.value.trim().eq_ignore_ascii_case("mailto:security@anexomail.com") {
                    iodef = true;
                }
            }
            "issuemail" | "issuevmc" | "contactemail" | "contactphone" => {}
            _ => {
                if r.flags & 0x80 != 0 {
                    return Err("a record with an unknown critical tag stops every issuance");
                }
            }
        }
    }
    if !le {
        return Err("Let's Encrypt is not allowed to issue");
    }
    if !iodef {
        return Err("refused requests are not reported to security@anexomail.com");
    }
    Ok(())
}

/// One canonical line per record: `0 issue "letsencrypt.org"`.
pub fn caa_lines(rs: &[Caa]) -> Vec<String> {
    rs.iter().map(|r| format!("{} {} \"{}\"", r.flags, r.tag, r.value)).collect()
}

// ── Certificates: the key of each certificate, read from its own key block ──────────────────────────────────────────────────────────────────

fn der_item(b: &[u8], at: usize) -> Option<(u8, usize, usize)> {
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

/// Certificate -> tbsCertificate -> subjectPublicKeyInfo (the whole element).
pub fn spki_der(cert: &[u8]) -> Option<&[u8]> {
    let (t, c0, c1) = der_item(cert, 0)?;
    if t != 0x30 || c1 != cert.len() {
        return None;
    }
    let (t, mut i, tbs_end) = der_item(cert, c0)?;
    if t != 0x30 {
        return None;
    }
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

const OID_EC: &[u8] = &[0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01];
const OID_P256: &[u8] = &[0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07];
const OID_P384: &[u8] = &[0x2b, 0x81, 0x04, 0x00, 0x22];
const OID_P521: &[u8] = &[0x2b, 0x81, 0x04, 0x00, 0x23];
const OID_RSA: &[u8] = &[0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01];
const OID_ED25519: &[u8] = &[0x2b, 0x65, 0x70];
const OID_MLDSA_PREFIX: &[u8] = &[0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x03];

/// TW-5: the kind of key in a certificate, from the algorithm of its subjectPublicKeyInfo (RFC 5480, RFC 8410, FIPS 204 OIDs).
pub fn key_kind(cert: &[u8]) -> &'static str {
    let Some(spki) = spki_der(cert) else { return "unreadable" };
    let Some((_, s0, _)) = der_item(spki, 0) else { return "unreadable" };
    let Some((t, a0, a1)) = der_item(spki, s0) else { return "unreadable" };
    if t != 0x30 {
        return "unreadable";
    }
    let Some((t, o0, o1)) = der_item(spki, a0) else { return "unreadable" };
    if t != 0x06 {
        return "unreadable";
    }
    let alg = &spki[o0..o1];
    if alg == OID_EC {
        let Some((t, p0, p1)) = der_item(spki, o1).filter(|x| x.2 <= a1) else { return "EC unknown" };
        if t != 0x06 {
            return "EC unknown";
        }
        return match &spki[p0..p1] {
            x if x == OID_P256 => "P-256",
            x if x == OID_P384 => "P-384",
            x if x == OID_P521 => "P-521",
            _ => "EC other",
        };
    }
    if alg == OID_RSA {
        return "RSA";
    }
    if alg == OID_ED25519 {
        return "Ed25519";
    }
    if alg.len() == OID_MLDSA_PREFIX.len() + 1 && alg.starts_with(OID_MLDSA_PREFIX) {
        return match alg[alg.len() - 1] {
            0x11 => "ML-DSA-44",
            0x12 => "ML-DSA-65",
            0x13 => "ML-DSA-87",
            _ => "ML-DSA other",
        };
    }
    "other"
}

/// One served chain: the leaf key and the keys of every certificate authority the server sends after it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Chain {
    pub name: String,
    pub leaf: String,
    pub cas: Vec<String>,
}

pub fn chain_of(name: &str, ders: &[Vec<u8>]) -> Option<Chain> {
    let leaf = ders.first()?;
    Some(Chain { name: name.to_string(), leaf: key_kind(leaf).to_string(), cas: ders.iter().skip(1).take(8).map(|d| key_kind(d).to_string()).collect() })
}

pub fn chain_has_p256_ca(c: &Chain) -> bool {
    c.cas.iter().any(|k| k == "P-256")
}

/// TW-6: before 15 March 2027 a P-256 CA in a served chain is high (there is still time to change it); from that day Chrome refuses the chain.
pub fn p256_level(now: i64) -> &'static str {
    if now >= P256_CUTOFF { "critical" } else { "high" }
}

// ── The facts, their canonical text, and the conditions ─────────────────────────────────────────────────────────────────────────────────────

#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct Draft {
    pub rev: String,
    pub rfc: bool,
}

/// From the IETF datatracker document answer: the revision is two digits; the document counts as published when its state
/// or its IESG state says RFC (an RFC Editor state alone is not publication).
pub fn draft_of(rev: &str, state: &str, iesg: &str) -> Option<Draft> {
    if rev.len() != 2 || !rev.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    let s = state.trim().to_ascii_lowercase();
    let g = iesg.trim().to_ascii_lowercase();
    Some(Draft { rev: rev.to_string(), rfc: s == "rfc" || s.starts_with("rfc ") || g.contains("rfc published") })
}

#[derive(Debug, Default, Clone)]
pub struct Facts {
    /// None = the directory could not be read this round
    pub profiles: Option<Vec<String>>,
    pub caa: Option<Vec<Caa>>,
    pub caa_dnssec: bool,
    pub draft: Option<Draft>,
    /// the WIMSE HTTP signature draft (None = not read this round)
    pub wimse: Option<Draft>,
    /// E302 (his 1 Jan 2027 11:20 word): what is soft at the doors of the database now; None = not read this round, empty = iron
    pub iron: Option<Vec<String>>,
    /// (name, Ok(chain) or Err(plain reason))
    pub chains: Vec<(String, Result<Chain, String>)>,
}

/// ID-11: what is soft is believed only when two readings a minute and a half apart both show it, so an SQL file that is just running is no alarm.
pub fn soft_twice(one: &[String], two: &[String]) -> Vec<String> {
    two.iter().filter(|w| one.contains(w)).cloned().collect()
}

/// ID-12: whoever takes the watch of the doors away must not get silence for it: three hourly passes without an answer are a finding.
pub const DOORS_SILENT: &str = "the watch of the doors gave no answer three times in a row";
pub fn doors_silent(missed: u64) -> bool {
    missed >= 3
}

/// TW-7: one canonical text, the same bytes for the same facts; its SHA-256 AND SHA-512 are kept by the glue.
pub fn facts_text(f: &Facts) -> String {
    let mut s = String::from("anexomail technology watch v1\n");
    match &f.profiles {
        Some(p) => s.push_str(&format!("profiles: {}\n", p.join(","))),
        None => s.push_str("profiles: unread\n"),
    }
    match &f.caa {
        Some(c) => s.push_str(&format!("caa ({}): {}\n", if f.caa_dnssec { "dnssec" } else { "no dnssec" }, caa_lines(c).join(" | "))),
        None => s.push_str("caa: unread\n"),
    }
    match &f.draft {
        Some(d) => s.push_str(&format!("mtc draft: {} {}\n", d.rev, if d.rfc { "rfc" } else { "draft" })),
        None => s.push_str("mtc draft: unread\n"),
    }
    match &f.wimse {
        Some(d) => s.push_str(&format!("wimse draft: {} {}\n", d.rev, if d.rfc { "rfc" } else { "draft" })),
        None => s.push_str("wimse draft: unread\n"),
    }
    match &f.iron {
        Some(w) if w.is_empty() => s.push_str("database doors: iron\n"),
        Some(w) => s.push_str(&format!("database doors: {}\n", w.join(" | "))),
        None => s.push_str("database doors: unread\n"),
    }
    let mut ch = f.chains.clone();
    ch.sort_by(|a, b| a.0.cmp(&b.0));
    for (n, r) in &ch {
        match r {
            Ok(c) => s.push_str(&format!("chain {n}: leaf {} cas {}\n", c.leaf, if c.cas.is_empty() { "-".to_string() } else { c.cas.join(",") })),
            Err(e) => s.push_str(&format!("chain {n}: unread ({e})\n")),
        }
    }
    s
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Cond {
    pub key: String,
    pub level: &'static str,
    pub words: String,
    /// a fact that is simply true today (a profile, a draft revision): the first round takes it as the base without a mail
    pub base: bool,
}

/// Every condition the facts show now. A part that could not be read gives no condition (never a false alarm); the glue tells it in its log.
pub fn conditions(f: &Facts, now: i64) -> Vec<Cond> {
    let mut v = Vec::new();
    if let Some(ps) = &f.profiles {
        for p in ps {
            let mtc = is_mtc_profile(p);
            v.push(Cond {
                key: format!("profile:{p}"),
                level: if mtc { "high" } else { "info" },
                words: if mtc {
                    format!("Let's Encrypt now offers the certificate profile {p} in production. These are Merkle Tree Certificates. By the first adopter law Anexomail takes them for every name the day they are ready.")
                } else {
                    format!("Let's Encrypt now offers a new certificate profile in production: {p}. Check whether it is newer than the one Anexomail uses.")
                },
                base: true,
            });
        }
    }
    if let Some(rs) = &f.caa {
        match caa_verdict(rs) {
            Ok(()) => v.push(Cond { key: "caa:safe".into(), level: "info", words: format!("The CAA of anexomail.com is safe again: {}.", caa_lines(rs).join(", ")), base: true }),
            Err(why) => {
                let lines = caa_lines(rs).join(", ");
                v.push(Cond {
                    key: format!("caa:bad:{}", short_key(&lines)),
                    level: "critical",
                    words: format!("The CAA of anexomail.com has drifted: {why}. Records seen now: {}.", if lines.is_empty() { "none".to_string() } else { lines }),
                    base: false,
                });
            }
        }
    }
    if let Some(d) = &f.draft {
        v.push(Cond { key: format!("mtcdraft:{}", d.rev), level: "info", words: format!("The Merkle Tree Certificates draft ({MTC_DRAFT}) has a new revision: {}.", d.rev), base: true });
        if d.rfc {
            v.push(Cond { key: "mtcrfc".into(), level: "high", words: format!("The Merkle Tree Certificates draft ({MTC_DRAFT}) is now published as an RFC. By the first adopter law Anexomail takes it first."), base: true });
        }
    }
    // quiet while the revision is the one we built to: only a change is news
    if let Some(d) = &f.wimse {
        if d.rfc {
            v.push(Cond { key: "wimserfc".into(), level: "high", words: format!("The WIMSE HTTP signature draft ({WIMSE_DRAFT}) is now published as an RFC. Add its profile to wimse2_core PROFILES, receivers first, then the senders."), base: false });
        } else if d.rev != WIMSE_PINNED_REV {
            v.push(Cond { key: format!("wimsedraft:{}", d.rev), level: "high", words: format!("The WIMSE HTTP signature draft ({WIMSE_DRAFT}) has revision {}; our programs are built to revision {WIMSE_PINNED_REV}. Check the header names and the covered parts.", d.rev), base: false });
        }
    }
    for w in f.iron.iter().flatten() {
        v.push(Cond { key: format!("iron:{}", short_key(w)), level: "critical", words: format!("A door of the database is not as it was sealed: {w}. If nobody of Anexomail did this, treat it as a break-in."), base: false });
    }
    for (n, r) in &f.chains {
        if let Ok(c) = r {
            if chain_has_p256_ca(c) {
                v.push(Cond {
                    key: format!("p256:{n}"),
                    level: p256_level(now),
                    words: format!("The certificate chain of {n} includes a certificate authority with an ECDSA P-256 key. Chrome stops trusting such chains on 15 March 2027. The chain must move to a P-384 or RSA authority before that day."),
                    base: false,
                });
            }
        }
    }
    v
}

/// The first 16 hex of a small FNV-1a over a text: a stable short key, not a security hash (the facts hash is SHA-256 AND SHA-512 in the glue).
pub fn short_key(s: &str) -> String {
    let mut h: u64 = 0xcbf29ce484222325;
    for b in s.bytes() {
        h ^= b as u64;
        h = h.wrapping_mul(0x100000001b3);
    }
    format!("{h:016x}")
}

/// The conditions to mail: those not open before. In the first round a base fact is taken quietly; a bad condition is mailed even then.
pub fn to_alert<'a>(now: &'a [Cond], open: &[String], first: bool) -> Vec<&'a Cond> {
    now.iter().filter(|c| !open.iter().any(|k| k == &c.key)).filter(|c| !(first && c.base)).collect()
}

/// The open keys after a round. A part that could not be read this round keeps its keys from before, so a short outage of the
/// directory, the resolver or one chain never makes the same news look new again on the next round.
pub fn next_open(prev: &[String], now: &[Cond], f: &Facts) -> Vec<String> {
    let mut v: Vec<String> = now.iter().map(|c| c.key.clone()).collect();
    let keep = |k: &String| -> bool {
        (f.profiles.is_none() && k.starts_with("profile:"))
            || (f.caa.is_none() && k.starts_with("caa:"))
            || (f.draft.is_none() && (k.starts_with("mtcdraft:") || k == "mtcrfc"))
            || (f.iron.is_none() && k.starts_with("iron:"))
            || (f.wimse.is_none() && (k.starts_with("wimsedraft:") || k == "wimserfc"))
            || k.strip_prefix("p256:").map(|n| f.chains.iter().any(|(m, r)| m == n && r.is_err()) || !f.chains.iter().any(|(m, _)| m == n)).unwrap_or(false)
    };
    v.extend(prev.iter().filter(|k| keep(k)).cloned());
    v.sort();
    v.dedup();
    v.truncate(512);
    v
}

// ── TW-11: technology that is a draft or about to arrive: a reminder three times a month until it is applied (his 30 Dec 2026 21:06 law) ───────────

/// One technology Anexomail will take first. `live` turns true in the same commit that applies it (the gate TECH REMINDER wants its proof);
/// two of them are also read from the outside facts, so their reminder stops by itself. The same list stands in docs/claude/state/TECH-COMING.json.
pub struct Coming {
    pub key: &'static str,
    pub words: &'static str,
    pub live: bool,
}
pub const COMING: [Coming; 4] = [
    Coming { key: "mtc", words: "Post-quantum website certificates (Merkle Tree Certificates, ML-DSA). Let's Encrypt aims at early February 2027, a goal and not a promise. Needs Caddy with ML-DSA and certificate profiles.", live: false },
    Coming { key: "p384", words: "The website key as ECDSA P-384. The setting is applied; it shows when Caddy renews the certificate.", live: false },
    Coming { key: "caa-account", words: "The CAA record tied to our own certificate account (RFC 8657). Certificate authorities must honour it from March 2027.", live: false },
    Coming { key: "moq", words: "Media over QUIC for ANEXOChat calls. Still an IETF draft.", live: false },
];
/// The first day of each of the three reminders of a month.
pub const REMIND_DAYS: [u32; 3] = [1, 11, 21];

/// The reminder slot of a moment, as 2027-01-11: one mail for each slot.
pub fn remind_slot(now: i64) -> String {
    let d = utc(now);
    let day: u32 = d[8..10].parse().unwrap_or(1);
    let from = REMIND_DAYS.iter().rev().find(|x| **x <= day).copied().unwrap_or(1);
    format!("{}{from:02}", &d[..8])
}

/// True when the outside world already shows it. An unread fact is no proof, so the reminder stays.
pub fn seen_live(key: &str, f: &Facts) -> bool {
    match key {
        "p384" => f.chains.iter().any(|(n, r)| n == APEX && r.as_ref().map(|c| c.leaf == "P-384").unwrap_or(false)),
        "caa-account" => f.caa.as_ref().map(|v| v.iter().any(|c| c.tag == "issue" && c.value.contains("accounturi="))).unwrap_or(false),
        _ => false,
    }
}

/// What still waits, as one notice; None = everything is applied, so no mail goes out any more.
pub fn reminder(f: &Facts, now: i64) -> Option<Cond> {
    let left: Vec<String> = COMING.iter().filter(|c| !c.live && !seen_live(c.key, f)).map(|c| format!("- {}", c.words)).collect();
    if left.is_empty() {
        return None;
    }
    Some(Cond { key: format!("remind:{}", remind_slot(now)), level: "info", words: format!("New technology still to be applied: {}.\n{}\nEach line leaves this reminder when it is live.", left.len(), left.join("\n")), base: false })
}

// ── TW-7: the root only state file, written by rename ───────────────────────────────────────────────────────────────────────────────────────

/// Writes the bytes to `<path>.tmp` with mode 0600, syncs, then renames over the path: a crash never leaves half a file.
pub fn write_private(path: &str, body: &[u8]) -> bool {
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    if !path.starts_with('/') {
        return false;
    }
    let tmp = format!("{path}.tmp");
    let ok = std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&tmp).and_then(|mut f| {
        f.write_all(body)?;
        f.sync_all()
    });
    if ok.is_err() {
        let _ = std::fs::remove_file(&tmp);
        return false;
    }
    std::fs::rename(&tmp, path).is_ok()
}

/// Reads the state file; a missing file or one larger than 4 MiB is a fresh start.
pub fn read_private(path: &str) -> Option<String> {
    let m = std::fs::metadata(path).ok()?;
    if m.len() > 4 << 20 {
        return None;
    }
    std::fs::read_to_string(path).ok()
}

// ── The mail ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────

/// TW-10: a text that goes into a mail header: no line break, no control character, at most 180 characters.
pub fn header_safe(s: &str) -> Option<String> {
    if s.is_empty() || s.chars().any(|c| c.is_control()) {
        return None;
    }
    Some(s.chars().take(180).collect())
}

pub fn level_ok(l: &str) -> bool {
    matches!(l, "info" | "high" | "critical")
}

pub fn alert_subject(level: &str, n: u64) -> Option<String> {
    if !level_ok(level) {
        return None;
    }
    header_safe(&format!("Anexomail technology watch {n}: {level}"))
}

/// The text that is signed: the same bytes whose SHA-256 sits in the signature block of the mail.
pub fn alert_text(c: &Cond, n: u64, facts256: &str, when_utc: &str) -> Option<String> {
    if !level_ok(c.level) || !hex_n(facts256, 64) || c.words.contains(['\r']) || when_utc.contains(['\n', '\r']) {
        return None;
    }
    Some(format!(
        "Anexomail technology watch, notice {n}\nLevel: {}\nWhat: {}\nCondition: {}\nFacts fingerprint (SHA-256): {facts256}\nTime (UTC): {when_utc}\n",
        c.level, c.words, c.key
    ))
}

pub fn alert_body(text: &str, kid: &str, text256: &str, sig: &str) -> Option<String> {
    if text.trim().is_empty() || !hex_n(kid, 16) || !hex_n(text256, 64) || sig.is_empty() || sig.contains(['\n', '\r']) {
        return None;
    }
    Some(format!("{text}\n-- \nSigned by Anexomail (key {kid}), Ed25519 and ML-DSA-65. Text fingerprint: {text256}\nSignature: {sig}\n"))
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

/// A UTC time as 2026-12-27T06:30:00Z from Unix seconds (civil from days, H. Hinnant).
pub fn utc(t: i64) -> String {
    let days = t.div_euclid(86_400);
    let secs = t.rem_euclid(86_400);
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = if m <= 2 { y + 1 } else { y };
    format!("{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z", secs / 3600, secs % 3600 / 60, secs % 60)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rr(flags: u8, tag: &str, val: &str) -> Vec<u8> {
        let mut rd = vec![flags, tag.len() as u8];
        rd.extend_from_slice(tag.as_bytes());
        rd.extend_from_slice(val.as_bytes());
        let mut r = vec![0xc0, 0x0c, 0x01, 0x01, 0, 1, 0, 0, 0x0e, 0x10];
        r.extend_from_slice(&(rd.len() as u16).to_be_bytes());
        r.extend_from_slice(&rd);
        r
    }

    fn reply(records: &[Vec<u8>], ad: bool) -> Vec<u8> {
        let q = dns_query(7, APEX, T_CAA).unwrap();
        let mut b = q[..12].to_vec();
        b[2] = 0x81;
        b[3] = if ad { 0xa0 } else { 0x80 };
        b[6..8].copy_from_slice(&(records.len() as u16).to_be_bytes());
        b[10..12].copy_from_slice(&[0, 0]);
        b.extend_from_slice(&q[12..q.len() - 11]);
        for r in records {
            b.extend_from_slice(r);
        }
        b
    }

    #[test]
    fn doors_are_believed_twice_and_silence_is_told() {
        let (a, b) = ("a door changed: x".to_string(), "a login: y".to_string());
        assert_eq!(soft_twice(&[a.clone(), b.clone()], &[b.clone()]), vec![b.clone()]);
        assert!(soft_twice(&[a.clone()], &[]).is_empty() && soft_twice(&[], &[a]).is_empty());
        assert!(!doors_silent(0) && !doors_silent(2) && doors_silent(3) && doors_silent(9));
        // a pass that reads only the doors closes no other news and opens the silence once
        let open = vec!["p256:anexomail.com".to_string(), "caa:safe".to_string()];
        let f = Facts { iron: Some(vec![DOORS_SILENT.to_string()]), ..Default::default() };
        let c = conditions(&f, 0);
        assert_eq!(to_alert(&c, &open, false).len(), 1);
        let after = next_open(&open, &c, &f);
        assert!(after.contains(&open[0]) && after.contains(&open[1]) && after.len() == 3);
        assert!(to_alert(&c, &after, false).is_empty());
    }

    #[test]
    fn a_soft_door_is_told_once_and_a_quiet_round_forgets_nothing() {
        let w = "a door changed and no SQL file wrote its line: x()".to_string();
        let f = Facts { iron: Some(vec![w.clone()]), ..Default::default() };
        let c = conditions(&f, 0);
        assert!(c.len() == 1 && c[0].level == "critical" && c[0].words.contains(&w));
        let open = next_open(&[], &c, &f);
        assert!(to_alert(&c, &open, false).is_empty() && to_alert(&c, &[], true).len() == 1);
        let unread = Facts::default();
        assert_eq!(next_open(&open, &conditions(&unread, 0), &unread), open);
        let iron = Facts { iron: Some(vec![]), ..Default::default() };
        assert!(next_open(&open, &conditions(&iron, 0), &iron).is_empty() && facts_text(&iron).contains("database doors: iron"));
    }

    #[test]
    fn the_live_caa_of_anexomail_is_safe() {
        let a = caa_read(&reply(&[rr(0, "issue", "letsencrypt.org"), rr(0, "iodef", "mailto:security@anexomail.com")], true)).unwrap();
        assert_eq!(a.id, 7);
        assert!(a.ad);
        assert_eq!(a.records.len(), 2);
        assert_eq!(caa_verdict(&a.records), Ok(()));
        assert_eq!(caa_lines(&a.records), vec!["0 iodef \"mailto:security@anexomail.com\"".to_string(), "0 issue \"letsencrypt.org\"".to_string()]);
        // RFC 8657 account binding (K2-22) keeps it safe
        let b = caa_read(&reply(&[rr(0, "issue", "letsencrypt.org; accounturi=https://acme-v02.api.letsencrypt.org/acme/acct/1; validationmethods=http-01"), rr(0, "iodef", "mailto:security@anexomail.com")], true)).unwrap();
        assert_eq!(caa_verdict(&b.records), Ok(()));
    }

    #[test]
    fn every_drift_of_the_caa_is_refused() {
        let iod = Caa { flags: 0, tag: "iodef".into(), value: "mailto:security@anexomail.com".into() };
        let le = Caa { flags: 0, tag: "issue".into(), value: "letsencrypt.org".into() };
        assert!(caa_verdict(&[]).is_err());
        assert!(caa_verdict(&[iod.clone()]).is_err());
        assert!(caa_verdict(&[le.clone()]).is_err(), "no iodef");
        assert!(caa_verdict(&[le.clone(), iod.clone(), Caa { flags: 0, tag: "issue".into(), value: "sectigo.com".into() }]).is_err());
        assert!(caa_verdict(&[le.clone(), iod.clone(), Caa { flags: 0, tag: "issuewild".into(), value: "digicert.com".into() }]).is_err());
        assert!(caa_verdict(&[le.clone(), iod.clone(), Caa { flags: 128, tag: "tbs".into(), value: "x".into() }]).is_err());
        assert_eq!(caa_verdict(&[le.clone(), iod.clone(), Caa { flags: 0, tag: "issuewild".into(), value: ";".into() }]), Ok(()));
        assert_eq!(caa_verdict(&[le, iod, Caa { flags: 0, tag: "tbs".into(), value: "x".into() }]), Ok(()));
    }

    #[test]
    fn a_broken_reply_is_never_half_an_answer() {
        let good = reply(&[rr(0, "issue", "letsencrypt.org")], false);
        for cut in 12..good.len() {
            assert!(caa_read(&good[..cut]).map(|a| a.records.len() <= 1).unwrap_or(true));
        }
        let mut trunc = good.clone();
        trunc[2] |= 0x02;
        assert!(caa_read(&trunc).is_none());
        assert!(caa_read(&reply(&[rr(0, "issue", "lets\nencrypt.org")], false)).is_none(), "a line break in a value");
        assert!(dns_query(1, "bad name!", T_CAA).is_none());
    }

    // real certificates made with openssl for this test (self-signed, the key kind is what matters)
    fn der(b64: &str) -> Vec<u8> {
        const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        let mut out = Vec::new();
        let (mut acc, mut n) = (0u32, 0);
        for c in b64.bytes().filter(|c| !c.is_ascii_whitespace() && *c != b'=') {
            acc = (acc << 6) | T.iter().position(|x| *x == c).unwrap() as u32;
            n += 6;
            if n >= 8 {
                n -= 8;
                out.push((acc >> n) as u8);
            }
        }
        out
    }

    const P256: &str = "MIIBdDCCARmgAwIBAgIUM3lSVQ6ZG8yd7abaWQmb8mU3aNYwCgYIKoZIzj0EAwIwDzENMAsGA1UEAwwEcDI1NjAeFw0yNjEyMjcwNjM1NTRaFw0yNjEyMjgwNjM1NTRaMA8xDTALBgNVBAMMBHAyNTYwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQTHY5n++q/Vtm9gZqrx+XE64Kh5qov83BFBuFzBoBGOy9KAmKMLiO4PZ1xkP2wGyTGLtEg1/M5mYpqmusgaL6Yo1MwUTAdBgNVHQ4EFgQUnJoO5ZJqxdrck6KdUolVuPr0qKkwHwYDVR0jBBgwFoAUnJoO5ZJqxdrck6KdUolVuPr0qKkwDwYDVR0TAQH/BAUwAwEB/zAKBggqhkjOPQQDAgNJADBGAiEA5Qo2NS9ITEtQ0xoxQLC8ez9L16z/ac95S5zWdLqVUEsCIQCV4AQnWUdaAY2FB9gPeR2XHyyiWeo6mOWd4Vcs+mViYg==";
    const P384: &str = "MIIBsDCCATagAwIBAgIUFLGBql4AJkcbnzo4PYZdx/oIwj0wCgYIKoZIzj0EAwIwDzENMAsGA1UEAwwEcDM4NDAeFw0yNjEyMjcwNjM1NTRaFw0yNjEyMjgwNjM1NTRaMA8xDTALBgNVBAMMBHAzODQwdjAQBgcqhkjOPQIBBgUrgQQAIgNiAARKkgO1sGTv3tfXHdBLc92cOG3fvRzaZYTpA+pWWGhzilDSTDB1+Mm0DM7LpDrUEeH+qARy3v7+QY84hSjNlFcYWCfoS4Z93+CjddzBkEosS9T1znG1RWINbT6drcZSyuyjUzBRMB0GA1UdDgQWBBRMAHI8au4bXkIgg2gkACyWfplRFTAfBgNVHSMEGDAWgBRMAHI8au4bXkIgg2gkACyWfplRFTAPBgNVHRMBAf8EBTADAQH/MAoGCCqGSM49BAMCA2gAMGUCMQCr/Hl/AL4wWgrRnw4UhOm2CBDoCL6c/FolN04m/+jsfV2OOnO0xh6178TxHIjY5QMCMFGaf2q7346CgEQ6CSPY+GQExOwcAIUOnH+wQFsNf7kErYZssS8Az3y/KXbo/XTjdA==";
    const RSA: &str = "MIIB+DCCAWGgAwIBAgIUCCjJcpIySGdN0hEeStgb9MjH12EwDQYJKoZIhvcNAQELBQAwDjEMMAoGA1UEAwwDcnNhMB4XDTI2MTIyNzA2MzU1NFoXDTI2MTIyODA2MzU1NFowDjEMMAoGA1UEAwwDcnNhMIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDJ/k8fgzWZMK8ueD8fYweuBc55e3xj9zgs2EI7fypDIvttQCfrh779BnwyhGY/cjYb+floT+IbrLxr5EyT6NkU/yAUJSNcOqTjt9Kww4lXjO67Sag5vAdCni85pAPBA+zLqa9E1SaP4kmnVASR7ER6fC+ImvkIs/a07KTzf3cW9QIDAQABo1MwUTAdBgNVHQ4EFgQUSKZgLZmB/mJXlusHyZEvDBqr/tEwHwYDVR0jBBgwFoAUSKZgLZmB/mJXlusHyZEvDBqr/tEwDwYDVR0TAQH/BAUwAwEB/zANBgkqhkiG9w0BAQsFAAOBgQCeOV1kNT3Ez9h+xEn24OV24abUDHKDTKfGbUCuL/MpKBQ2ADvgYfcc1ATa8ExRCX3RPjoOtF/nybbo21d407u1fGyppHJFhVPdrjjB55prBJsC/d0b0+G68ALKZzEjI2FgDWOBgZFZjHokF80A8lT4lLkQBL0dM8dSNCQ4g+CUHQ==";
    const ED: &str = "MIIBLjCB4aADAgECAhQYadBsiFuZEDNnq9xo+sxOU59nWzAFBgMrZXAwDTELMAkGA1UEAwwCZWQwHhcNMjYxMjI3MDYzNTU0WhcNMjYxMjI4MDYzNTU0WjANMQswCQYDVQQDDAJlZDAqMAUGAytlcAMhAOEAH9qpfAjI6TZBhfzJSeNxuqR2zrKYdQBymSfgoKw9o1MwUTAdBgNVHQ4EFgQUSh/oJh26vgT88X8iW0+Q5MhhfpUwHwYDVR0jBBgwFoAUSh/oJh26vgT88X8iW0+Q5MhhfpUwDwYDVR0TAQH/BAUwAwEB/zAFBgMrZXADQQABFGg5vbedtOknr7VORxQLWISsvcgm2ocf/HZq+lrxfW03ZhfkUeS87bm5UuTDLcVtTAVHfxfx9R/7HYLGiEMO";

    #[test]
    fn the_key_of_each_certificate_is_named_from_its_key_block() {
        assert_eq!(key_kind(&der(P256)), "P-256");
        assert_eq!(key_kind(&der(P384)), "P-384");
        assert_eq!(key_kind(&der(RSA)), "RSA");
        assert_eq!(key_kind(&der(ED)), "Ed25519");
        assert_eq!(key_kind(b"not a certificate"), "unreadable");
        let c = chain_of("anexomail.com", &[der(P384), der(P256)]).unwrap();
        assert!(chain_has_p256_ca(&c));
        let leaf_only_p256 = chain_of("anexomail.com", &[der(P256), der(RSA)]).unwrap();
        assert!(!chain_has_p256_ca(&leaf_only_p256), "a P-256 leaf is not a P-256 authority");
    }

    #[test]
    fn the_p256_rule_turns_critical_on_15_march_2027() {
        assert_eq!(utc(P256_CUTOFF), "2027-03-15T00:00:00Z");
        assert_eq!(p256_level(P256_CUTOFF - 1), "high");
        assert_eq!(p256_level(P256_CUTOFF), "critical");
    }

    #[test]
    fn the_first_round_is_a_quiet_base_and_news_is_told_once() {
        let mut f = Facts {
            iron: Some(vec![]),
            profiles: Some(profiles(vec!["classic".into(), "shortlived".into(), "tlsserver".into(), "Bad Name".into()])),
            caa: Some(vec![Caa { flags: 0, tag: "issue".into(), value: "letsencrypt.org".into() }, Caa { flags: 0, tag: "iodef".into(), value: "mailto:security@anexomail.com".into() }]),
            caa_dnssec: true,
            draft: draft_of("09", "Active", "I-D Exists"),
            wimse: draft_of(WIMSE_PINNED_REV, "Active", "I-D Exists"),
            chains: vec![],
        };
        assert_eq!(f.profiles.as_ref().unwrap().len(), 3);
        let now = conditions(&f, 0);
        assert!(to_alert(&now, &[], true).is_empty());
        let open: Vec<String> = now.iter().map(|c| c.key.clone()).collect();
        // Let's Encrypt brings Merkle Tree Certificates to production
        f.profiles = Some(profiles(vec!["classic".into(), "mtcshortlived".into(), "shortlived".into(), "tlsserver".into()]));
        f.draft = draft_of("10", "RFC", "RFC Published");
        let now2 = conditions(&f, 0);
        let news: Vec<&str> = to_alert(&now2, &open, false).iter().map(|c| c.key.as_str()).collect();
        assert_eq!(news, vec!["profile:mtcshortlived", "mtcdraft:10", "mtcrfc"]);
        assert_eq!(now2.iter().find(|c| c.key == "profile:mtcshortlived").unwrap().level, "high");
        // the CAA drifts: critical even in a first round
        f.caa = Some(vec![Caa { flags: 0, tag: "issue".into(), value: "sectigo.com".into() }]);
        let bad = conditions(&f, 0);
        let first = to_alert(&bad, &[], true);
        assert!(first.iter().any(|c| c.level == "critical" && c.key.starts_with("caa:bad:")));
    }

    #[test]
    fn the_wimse_draft_is_quiet_at_our_revision_and_news_when_it_moves() {
        let mut f = Facts::default();
        f.wimse = draft_of(WIMSE_PINNED_REV, "Active", "I-D Exists");
        assert!(conditions(&f, 0).is_empty());
        f.wimse = draft_of("10", "Active", "I-D Exists");
        let c = conditions(&f, 0);
        assert_eq!(c.iter().map(|x| x.key.as_str()).collect::<Vec<_>>(), vec!["wimsedraft:10"]);
        assert_eq!(to_alert(&c, &[], true).len(), 1);   // told even in a first round
        f.wimse = draft_of("12", "RFC", "RFC Published");
        assert_eq!(conditions(&f, 0).iter().map(|x| x.key.as_str()).collect::<Vec<_>>(), vec!["wimserfc"]);
        f.wimse = None;
        assert_eq!(next_open(&["wimsedraft:10".to_string()], &[], &f), vec!["wimsedraft:10".to_string()]);
    }

    #[test]
    fn the_reminder_comes_three_times_a_month_and_stops_when_applied() {
        let day = |d: i64| 1_798_761_600 + (d - 1) * 86_400; // 1 January 2027
        assert_eq!(utc(day(1)), "2027-01-01T00:00:00Z");
        let mut slots: Vec<String> = (0..31 * 4).map(|q| remind_slot(day(1) + q * 21_600)).collect();
        slots.dedup();
        assert_eq!(slots, vec!["2027-01-01", "2027-01-11", "2027-01-21"]);
        assert_eq!(remind_slot(day(1) - 1), "2026-12-21");
        assert_eq!(remind_slot(day(60)), "2027-03-01");
        let mut f = Facts::default();
        let all = reminder(&f, day(5)).unwrap();
        assert!(all.key == "remind:2027-01-01" && all.words.contains("P-384") && all.words.contains("RFC 8657"));
        assert!(alert_text(&all, 1, &"a".repeat(64), "2027-01-05T00:00:00Z").is_some());
        // an unread chain is no proof; a served P-384 leaf and a bound CAA end their own lines
        f.chains = vec![(APEX.into(), Err("timeout".into())), ("mail.anexomail.com".into(), Ok(Chain { name: "mail.anexomail.com".into(), leaf: "P-384".into(), cas: vec![] }))];
        assert!(reminder(&f, 0).unwrap().words.contains("P-384"));
        f.chains = vec![(APEX.into(), Ok(Chain { name: APEX.into(), leaf: "P-384".into(), cas: vec![] }))];
        f.caa = Some(vec![Caa { flags: 0, tag: "issue".into(), value: "letsencrypt.org; accounturi=https://x/1".into() }]);
        let left = reminder(&f, 0).unwrap().words;
        assert!(!left.contains("P-384") && !left.contains("RFC 8657") && left.contains("Media over QUIC"));
    }

    #[test]
    fn an_unread_part_keeps_its_open_keys() {
        let prev = vec!["profile:classic".to_string(), "caa:safe".to_string(), "p256:anexomail.com".to_string(), "mtcdraft:09".to_string()];
        let f = Facts { profiles: None, caa: None, draft: None, chains: vec![("anexomail.com".into(), Err("timeout".into()))], ..Default::default() };
        let open = next_open(&prev, &conditions(&f, 0), &f);
        assert_eq!(open, { let mut p = prev.clone(); p.sort(); p });
        let f2 = Facts { profiles: Some(vec![]), caa: None, draft: None, chains: vec![("anexomail.com".into(), Ok(Chain { name: "anexomail.com".into(), leaf: "P-384".into(), cas: vec!["RSA".into()] }))], ..Default::default() };
        let open2 = next_open(&prev, &conditions(&f2, 0), &f2);
        assert!(!open2.iter().any(|k| k.starts_with("profile:") || k.starts_with("p256:")), "a read part that no longer shows the fact closes it");
        assert!(open2.contains(&"caa:safe".to_string()));
    }

    #[test]
    fn the_state_file_is_written_by_rename_and_root_only() {
        use std::os::unix::fs::PermissionsExt;
        let dir = std::env::temp_dir().join(format!("tw-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let p = dir.join("s.json");
        let ps = p.to_str().unwrap();
        assert!(write_private(ps, b"{\"open\":[\"caa:safe\"]}"));
        assert_eq!(std::fs::metadata(&p).unwrap().permissions().mode() & 0o777, 0o600);
        assert_eq!(read_private(ps).as_deref(), Some("{\"open\":[\"caa:safe\"]}"));
        assert!(!dir.join("s.json.tmp").exists());
        assert!(!write_private("relative.json", b"x"));
        assert!(read_private(dir.join("none").to_str().unwrap()).is_none());
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn the_facts_text_is_canonical() {
        let mut a = Facts::default();
        a.chains = vec![("b.x".into(), Err("closed".into())), ("a.x".into(), Ok(Chain { name: "a.x".into(), leaf: "P-384".into(), cas: vec!["RSA".into()] }))];
        let mut b = a.clone();
        b.chains.reverse();
        assert_eq!(facts_text(&a), facts_text(&b));
        assert!(facts_text(&a).contains("chain a.x: leaf P-384 cas RSA\nchain b.x: unread (closed)\n"));
    }

    #[test]
    fn the_mail_has_no_header_injection() {
        assert!(header_safe("a\r\nBcc: x").is_none());
        assert!(alert_subject("loud", 1).is_none());
        assert_eq!(alert_subject("high", 3).unwrap(), "Anexomail technology watch 3: high");
        let c = Cond { key: "mtcrfc".into(), level: "high", words: "x".into(), base: true };
        let f = "a".repeat(64);
        let t = alert_text(&c, 3, &f, "2027-01-01T00:00:00Z").unwrap();
        assert!(alert_text(&c, 3, "nothex", "2027").is_none());
        assert!(alert_body(&t, "0123456789abcdef", &f, "a.b.c").unwrap().contains("Ed25519 and ML-DSA-65"));
        assert!(alert_body(&t, "0123456789abcdef", &f, "a\nb").is_none());
        assert!(draft_of("9", "Active", "").is_none());
        assert!(!draft_of("09", "Active", "RFC Ed Queue").unwrap().rfc);
    }
}
