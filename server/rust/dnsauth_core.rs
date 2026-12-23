// ============================================================================
// dnsauth_core.rs — D2 "Authoritative-NS live check" ka pure hissa (founder HAAN 20 Oct 2026, Domains list #1).
//
// Google/Zoho domain verify public resolver (8.8.8.8 / 1.1.1.1) ke cache se karte hain — user record lagata hai, phir ghanton
// "Verify" dabata rehta hai. Hum seedha domain ke APNE nameservers (Cloudflare / Namecheap / GoDaddy ke authoritative servers)
// se poochte hain, cache ke baghair (RD=0): jaise hi registrar record publish kare, ANEXOMAIL ko pata chal jata hai.
//
// Yahan sirf DNS ka wire format (RFC 1035 + EDNS0 RFC 6891): query banana, jawab padhna (name compression, TXT ke kai
// tukde, MX, CNAME, NS, A), aur "record theek hai?" ke faisle. Koi network nahi — std-only, `rustc --edition 2024 --test`.
// Network (UDP/TCP, timeouts, kis server se poochhna) `dnsauth_glue.rs` mein.
// ============================================================================

pub const T_A: u16 = 1;
pub const T_NS: u16 = 2;
pub const T_CNAME: u16 = 5;
pub const T_MX: u16 = 15;
pub const T_TXT: u16 = 16;
const T_OPT: u16 = 41;

#[derive(Debug, Clone, PartialEq)]
pub enum Data {
    A([u8; 4]),
    Ns(String),
    Cname(String),
    Mx(u16, String),
    Txt(String),
    Other,
}

#[derive(Debug, Clone, PartialEq)]
pub struct Rr {
    pub name: String,
    pub rtype: u16,
    pub ttl: u32,
    pub data: Data,
}

#[derive(Debug, Clone, PartialEq, Default)]
pub struct Reply {
    pub id: u16,
    pub rcode: u8,
    pub authoritative: bool,
    pub truncated: bool,
    pub answers: Vec<Rr>,
    pub authority: Vec<Rr>,
    pub additional: Vec<Rr>,
}

/// Domain jaisa naam? (sirf a-z 0-9 - . _ ; har label 1..=63; kul <= 253; kam se kam 2 label). Lower-case wapas.
pub fn clean_domain(s: &str) -> Option<String> {
    let d = s.trim().trim_end_matches('.').to_ascii_lowercase();
    if d.is_empty() || d.len() > 253 || !d.contains('.') {
        return None;
    }
    for l in d.split('.') {
        if l.is_empty() || l.len() > 63 || l.starts_with('-') || l.ends_with('-') {
            return None;
        }
        if !l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-' || b == b'_') {
            return None;
        }
    }
    Some(d)
}

/// Query packet. `recurse` = RD bit (resolver ko true, authoritative ko false). EDNS0 OPT (4096 byte UDP) taake lambi DKIM TXT
/// ek hi jawab mein aa jaye.
pub fn build_query(id: u16, name: &str, qtype: u16, recurse: bool) -> Vec<u8> {
    let mut p = Vec::with_capacity(64 + name.len());
    p.extend_from_slice(&id.to_be_bytes());
    p.extend_from_slice(&(if recurse { 0x0100u16 } else { 0 }).to_be_bytes());
    p.extend_from_slice(&1u16.to_be_bytes()); // QDCOUNT
    p.extend_from_slice(&0u16.to_be_bytes()); // ANCOUNT
    p.extend_from_slice(&0u16.to_be_bytes()); // NSCOUNT
    p.extend_from_slice(&1u16.to_be_bytes()); // ARCOUNT (OPT)
    for l in name.trim_end_matches('.').split('.') {
        if l.is_empty() {
            continue;
        }
        p.push(l.len().min(63) as u8);
        p.extend_from_slice(&l.as_bytes()[..l.len().min(63)]);
    }
    p.push(0);
    p.extend_from_slice(&qtype.to_be_bytes());
    p.extend_from_slice(&1u16.to_be_bytes()); // IN
    // OPT: root name, type 41, class = UDP payload size, ttl 0, rdlen 0
    p.push(0);
    p.extend_from_slice(&T_OPT.to_be_bytes());
    p.extend_from_slice(&4096u16.to_be_bytes());
    p.extend_from_slice(&0u32.to_be_bytes());
    p.extend_from_slice(&0u16.to_be_bytes());
    p
}

fn u16_at(b: &[u8], i: usize) -> Option<u16> {
    Some(u16::from_be_bytes([*b.get(i)?, *b.get(i + 1)?]))
}

fn u32_at(b: &[u8], i: usize) -> Option<u32> {
    Some(u32::from_be_bytes([*b.get(i)?, *b.get(i + 1)?, *b.get(i + 2)?, *b.get(i + 3)?]))
}

/// Naam padhna (compression pointers ke saath, loop se mehfooz). Wapas: (naam, agla offset).
fn read_name(b: &[u8], mut i: usize) -> Option<(String, usize)> {
    let mut labels: Vec<String> = Vec::new();
    let mut end: Option<usize> = None;
    let mut jumps = 0;
    loop {
        let len = *b.get(i)? as usize;
        if len & 0xC0 == 0xC0 {
            let ptr = ((len & 0x3F) << 8) | *b.get(i + 1)? as usize;
            if end.is_none() {
                end = Some(i + 2);
            }
            jumps += 1;
            if jumps > 32 || ptr >= b.len() {
                return None;
            }
            i = ptr;
            continue;
        }
        if len & 0xC0 != 0 {
            return None;
        }
        if len == 0 {
            let next = end.unwrap_or(i + 1);
            return Some((labels.join(".").to_ascii_lowercase(), next));
        }
        let lab = b.get(i + 1..i + 1 + len)?;
        labels.push(String::from_utf8_lossy(lab).into_owned());
        if labels.len() > 127 {
            return None;
        }
        i += 1 + len;
    }
}

fn read_rr(b: &[u8], i: usize) -> Option<(Rr, usize)> {
    let (name, j) = read_name(b, i)?;
    let rtype = u16_at(b, j)?;
    let ttl = u32_at(b, j + 4)?;
    let rdlen = u16_at(b, j + 8)? as usize;
    let rd = j + 10;
    let rd_end = rd.checked_add(rdlen)?;
    if rd_end > b.len() {
        return None;
    }
    let data = match rtype {
        T_A if rdlen == 4 => Data::A([b[rd], b[rd + 1], b[rd + 2], b[rd + 3]]),
        T_NS => Data::Ns(read_name(b, rd)?.0),
        T_CNAME => Data::Cname(read_name(b, rd)?.0),
        T_MX => Data::Mx(u16_at(b, rd)?, read_name(b, rd + 2)?.0),
        T_TXT => {
            // TXT = kai <len><bytes> tukde; DKIM ki lambi key 255 se bade hisson mein aati hai — jod kar ek string.
            let mut s = String::new();
            let mut k = rd;
            while k < rd_end {
                let l = b[k] as usize;
                let part = b.get(k + 1..(k + 1 + l).min(rd_end))?;
                s.push_str(&String::from_utf8_lossy(part));
                k += 1 + l;
            }
            Data::Txt(s)
        }
        _ => Data::Other,
    };
    Some((Rr { name, rtype, ttl, data }, rd_end))
}

/// Jawab padhna. Kharab / chhota packet => None (kabhi panic nahi).
pub fn parse_reply(b: &[u8]) -> Option<Reply> {
    if b.len() < 12 {
        return None;
    }
    let id = u16_at(b, 0)?;
    let flags = u16_at(b, 2)?;
    let qd = u16_at(b, 4)? as usize;
    let an = u16_at(b, 6)? as usize;
    let ns = u16_at(b, 8)? as usize;
    let ar = u16_at(b, 10)? as usize;
    if flags & 0x8000 == 0 {
        return None; // QR=0: yeh jawab nahi
    }
    let mut i = 12;
    for _ in 0..qd {
        let (_, j) = read_name(b, i)?;
        i = j + 4;
    }
    let mut out = Reply {
        id,
        rcode: (flags & 0x000F) as u8,
        authoritative: flags & 0x0400 != 0,
        truncated: flags & 0x0200 != 0,
        ..Default::default()
    };
    for (count, which) in [(an, 0), (ns, 1), (ar, 2)] {
        for _ in 0..count.min(512) {
            let Some((rr, j)) = read_rr(b, i) else { return Some(out) };
            i = j;
            match which {
                0 => out.answers.push(rr),
                1 => out.authority.push(rr),
                _ => out.additional.push(rr),
            }
        }
    }
    Some(out)
}

/// `a.b.example.co.uk` -> ["a.b.example.co.uk", "b.example.co.uk", "example.co.uk", "co.uk"] — zone dhoondne ke liye
/// (har ek par NS poochho, pehla jis par NS mile wahi zone; TLD tak nahi jaate).
pub fn zone_candidates(domain: &str) -> Vec<String> {
    let labels: Vec<&str> = domain.split('.').collect();
    (0..labels.len().saturating_sub(1)).map(|i| labels[i..].join(".")).collect()
}

pub fn txts(r: &Reply, name: &str) -> Vec<String> {
    r.answers
        .iter()
        .filter(|x| x.name == name)
        .filter_map(|x| match &x.data {
            Data::Txt(t) => Some(t.clone()),
            _ => None,
        })
        .collect()
}

pub fn mxs(r: &Reply) -> Vec<(u16, String)> {
    r.answers
        .iter()
        .filter_map(|x| match &x.data {
            Data::Mx(p, h) => Some((*p, h.clone())),
            _ => None,
        })
        .collect()
}

#[allow(dead_code)] // tests + aage (NS badla? health guard #6)
pub fn ns_names(r: &Reply) -> Vec<String> {
    r.answers
        .iter()
        .chain(r.authority.iter())
        .filter_map(|x| match &x.data {
            Data::Ns(h) => Some(h.trim_end_matches('.').to_string()),
            _ => None,
        })
        .collect()
}

pub fn a_records(r: &Reply, name: &str) -> Vec<[u8; 4]> {
    r.answers
        .iter()
        .chain(r.additional.iter())
        .filter(|x| x.name == name)
        .filter_map(|x| match &x.data {
            Data::A(a) => Some(*a),
            _ => None,
        })
        .collect()
}

/* ---- faisle: wohi qawaid jo `mail_domain_verify` (main.rs) public DoH ke saath lagata tha ---- */

pub fn txt_ok(values: &[String], token: &str) -> bool {
    !token.is_empty() && values.iter().any(|t| t.trim() == token)
}

pub fn mx_ok(values: &[(u16, String)], mail_host: &str) -> bool {
    values.iter().any(|(_, h)| h.trim().trim_end_matches('.').to_ascii_lowercase().ends_with(mail_host))
}

pub fn spf_ok(values: &[String], mail_host: &str) -> bool {
    values.iter().any(|t| {
        let l = t.to_ascii_lowercase();
        l.starts_with("v=spf1") && l.contains(mail_host)
    })
}

pub fn dkim_ok(values: &[String], dkim_pub: &str) -> bool {
    let key: String = dkim_pub.split_whitespace().collect();
    key.len() >= 40
        && key.is_ascii()
        && values.iter().any(|t| {
            let c: String = t.split_whitespace().collect();
            c.contains("p=") && c.contains(&key[..40])
        })
}

pub fn dmarc_ok(values: &[String]) -> bool {
    values.iter().any(|t| t.trim().to_ascii_uppercase().starts_with("V=DMARC1"))
}

// ============================================================================
// 22 Dec 2026 (SQL E257, P9 AW-ONB S1): "Create your company account". Pure helpers of the mail.company.* doors (std only, tested below).
// Web finding applied (IETF draft-ietf-httpapi-idempotency-key-header-09): one unique key per request that changes something; the key is a
// String item (RFC 9651), so a value that arrives in double quotes is unwrapped; the database answers a finished retry with the first answer,
// refuses the same key with other details (422) and a retry that arrives while the first call still runs (409).
// ============================================================================

/// The request key (Idempotency-Key) in the one shape the database accepts: 16 to 128 characters of a closed alphabet. A value wrapped in
/// double quotes (the RFC 9651 String form) is unwrapped first. Anything else is None.
pub fn idem_key(raw: &str) -> Option<String> {
    let t = raw.trim();
    let t = if t.len() >= 2 && t.starts_with('"') && t.ends_with('"') { &t[1..t.len() - 1] } else { t };
    let ok = (16..=128).contains(&t.len()) && t.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'.' | b'_' | b':' | b'-'));
    if ok {
        Some(t.to_string())
    } else {
        None
    }
}

/// HTTP status of one answer code of SQL E257 (the draft's codes for the key; the rest are plain refusals).
pub fn company_status(reason: &str) -> u16 {
    match reason {
        "ok" => 200,
        "key_required" | "key_bad" => 400,
        "not_allowed" => 403,
        "not_found" => 404,
        "key_in_use" => 409,
        "key_reused" | "key_expired" => 422,
        "too_many" | "too_soon" => 429,
        "switched_off" => 503,
        _ => 200, // a refusal about what was typed is an answer the form shows (ok false + plain words)
    }
}

/// One address in the only shape a mail header may carry here (no space, no control character, no angle bracket, exactly one @).
pub fn header_addr_ok(a: &str) -> bool {
    !a.is_empty()
        && a.len() <= 254
        && a.matches('@').count() == 1
        && !a.starts_with('@')
        && !a.ends_with('@')
        && a.bytes().all(|b| b > 0x20 && b < 0x7f && !matches!(b, b'<' | b'>' | b'"' | b'\\' | b',' | b';' | b'(' | b')'))
}

/// The display name as it may stand in the BODY of the welcome mail: one line, no control character, at most 80 characters.
pub fn one_line(s: &str, max: usize) -> String {
    s.chars().filter(|c| !c.is_control()).take(max).collect::<String>().trim().to_string()
}

/// RFC 5322 date of a Unix time (UTC), no outside crate.
pub fn rfc5322_date(epoch: i64) -> String {
    let days = epoch.div_euclid(86400);
    let secs = epoch.rem_euclid(86400);
    let z = days + 719468;
    let era = z.div_euclid(146097);
    let doe = z.rem_euclid(146097);
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + if m <= 2 { 1 } else { 0 };
    let wd = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"][(days.rem_euclid(7)) as usize];
    let mn = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][(m - 1) as usize];
    format!("{}, {:02} {} {} {:02}:{:02}:{:02} +0000", wd, d, mn, y, secs / 3600, (secs % 3600) / 60, secs % 60)
}

/// The welcome mail of a new company mailbox. It is ALSO the delivery test: SQL E257 ticks "mail delivered" only when the mail with THIS
/// message id is found in the new mailbox. Headers are ASCII only and built from checked values (no header can be injected); the display name
/// stands only in the body. None when an address or the message id has a wrong shape.
pub fn welcome_mail(from: &str, to: &str, display: &str, message_id: &str, epoch: i64, signin_on: bool) -> Option<String> {
    if !header_addr_ok(from) || !header_addr_ok(to) || !header_addr_ok(message_id) {
        return None;
    }
    let name = one_line(display, 80);
    let mut m = String::new();
    m.push_str(&format!("From: ANEXOMAIL <{}>\r\n", from));
    m.push_str(&format!("To: <{}>\r\n", to));
    m.push_str("Subject: Welcome to your company mailbox\r\n");
    m.push_str(&format!("Message-ID: <{}>\r\n", message_id));
    m.push_str(&format!("Date: {}\r\n", rfc5322_date(epoch)));
    m.push_str("MIME-Version: 1.0\r\n");
    m.push_str("Auto-Submitted: auto-generated\r\n");
    m.push_str("X-ANEXOMAIL-Mail: company-welcome\r\n");
    m.push_str("Content-Type: text/plain; charset=\"UTF-8\"\r\n");
    m.push_str("Content-Transfer-Encoding: 8bit\r\n\r\n");
    m.push_str(&format!("Hello {},\r\n\r\n", if name.is_empty() { "there".to_string() } else { name }));
    m.push_str(&format!("Your company address {} is ready.\r\n\r\n", to));
    m.push_str("This mail is also the delivery test of your new mailbox: you are reading it, so your mailbox receives mail.\r\n\r\n");
    if signin_on {
        m.push_str("You can now sign in with this address or with your Anexomail name. Both open the same account.\r\n\r\n");
    }
    m.push_str("Next: invite your team from the Domains page. Each person gets an invitation and sets up their own passkey.\r\n\r\n");
    m.push_str("Questions: resolved@anexomail.com\r\n\r\nANEXOMAIL\r\n");
    Some(m)
}

/// E271 (24 Dec 2026): a read receipt (RFC 8098 Message Disposition Notification, multipart/report). Sent ONLY when the sender asked for it and the
/// reader turned Read receipts on (SQL mail_receipt_due271 decides both). Headers ASCII only from checked values; the subject is cleaned to one line.
/// None when an address or a message id has a wrong shape.
pub fn read_receipt_mail(from: &str, to: &str, orig_msgid: &str, subject: &str, new_msgid: &str, epoch: i64) -> Option<String> {
    let orig = orig_msgid.trim().trim_start_matches('<').trim_end_matches('>');
    if !header_addr_ok(from) || !header_addr_ok(to) || !header_addr_ok(new_msgid) || !header_addr_ok(orig) {
        return None;
    }
    let subj: String = one_line(subject, 160).chars().filter(|c| c.is_ascii() && !c.is_ascii_control()).collect();
    let b = format!("anx-mdn-{}", &new_msgid.split('@').next().unwrap_or("x").chars().filter(|c| c.is_ascii_alphanumeric()).collect::<String>());
    let mut m = String::new();
    m.push_str(&format!("From: <{}>\r\n", from));
    m.push_str(&format!("To: <{}>\r\n", to));
    m.push_str(&format!("Subject: Read: {}\r\n", if subj.is_empty() { "your message".to_string() } else { subj }));
    m.push_str(&format!("Message-ID: <{}>\r\n", new_msgid));
    m.push_str(&format!("In-Reply-To: <{}>\r\nReferences: <{}>\r\n", orig, orig));
    m.push_str(&format!("Date: {}\r\n", rfc5322_date(epoch)));
    m.push_str("MIME-Version: 1.0\r\nAuto-Submitted: auto-replied\r\n");
    m.push_str(&format!("Content-Type: multipart/report; report-type=disposition-notification; boundary=\"{}\"\r\n\r\n", b));
    m.push_str(&format!("--{}\r\nContent-Type: text/plain; charset=\"UTF-8\"\r\n\r\nYour message was opened by {}.\r\n\r\n", b, from));
    m.push_str(&format!("--{}\r\nContent-Type: message/disposition-notification\r\n\r\n", b));
    m.push_str("Reporting-UA: anexomail.com; ANEXOMAIL\r\n");
    m.push_str(&format!("Final-Recipient: rfc822; {}\r\n", from));
    m.push_str(&format!("Original-Message-ID: <{}>\r\n", orig));
    m.push_str("Disposition: manual-action/MDN-sent-manually; displayed\r\n\r\n");
    m.push_str(&format!("--{}--\r\n", b));
    Some(m)
}

/// SMTP dot-stuffing (RFC 5321 4.5.2): a body line that starts with a dot gets one more dot; the end mark is added by the sender.
pub fn dot_stuffed(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len() + 16);
    for line in raw.replace("\r\n", "\n").split('\n') {
        if line.starts_with('.') {
            out.push('.');
        }
        out.push_str(line);
        out.push_str("\r\n");
    }
    if raw.ends_with('\n') && out.ends_with("\r\n\r\n") {
        out.truncate(out.len() - 2);
    }
    out
}

/// How long a client should wait before the same request again (seconds), for the answers that mean "not now": 409 (the first call still runs) and 429 (too many).
/// Sent as the Retry-After header (RFC 9110 10.2.3), so a client backs off instead of hammering.
pub fn company_retry_after(status: u16, reason: &str) -> Option<u32> {
    match (status, reason) {
        (409, _) => Some(2),
        (429, "too_soon") => Some(20),
        (429, _) => Some(60),
        (503, _) => Some(5),
        _ => None,
    }
}

/// PRIVACY: a text that goes into a log line or a stored note never carries a mail address. Every token with an @ (with or without angle brackets) becomes "[address]".
pub fn no_address(s: &str) -> String {
    s.split_whitespace().map(|w| if w.contains('@') { "[address]" } else { w }).collect::<Vec<_>>().join(" ")
}

/// The witness door takes one number: the size of the head this device saw before. Canonical decimal only (no sign, no leading zero, at most 15 digits).
pub fn company_seen_size(s: &str) -> Option<i64> {
    if s.is_empty() || s.len() > 15 || s.starts_with('0') || !s.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    s.parse().ok()
}

/// SQL E258: the text the engine signs for a head of a company's account chain (equal to SQL company_head_text258 and src/lib/company-receipt.ts). The engine builds it
/// itself from checked parts and never signs a free text of the database. None = nothing is signed.
pub fn company_head_text(org: &str, size: i64, root: &str, last512: &str) -> Option<String> {
    let hex = |s: &str, n: usize| s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    let org_ok = org.len() == 36 && org.bytes().all(|b| b.is_ascii_hexdigit() || b == b'-');
    if !org_ok || size < 1 || !hex(root, 64) || !hex(last512, 128) {
        return None;
    }
    Some(format!("anexo-company-account-head-v1\n{org}\n{size}\n{root}\n{last512}"))
}

/// SQL E261: the text the engine signs for a head of the mail key log (equal to SQL pqc_head_text261 and src/lib/mail-key-watch.ts). Built only from checked parts;
/// None = nothing is signed.
pub fn pqc_log_head_text(size: i64, root: &str, last512: &str) -> Option<String> {
    let hex = |s: &str, n: usize| s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    if size < 1 || !hex(root, 64) || !hex(last512, 128) {
        return None;
    }
    Some(format!("anexo-mail-key-log-head-v1\n{size}\n{root}\n{last512}"))
}

/// SQL E259: the SEAL statement the engine signs (equal to SQL company_seal_text259 and src/lib/company-receipt.ts companySealText). It binds one signed head to its
/// line on the E225 system ledger (number, SHA-256, SHA-512), so a NEW device can start from the second chain. Built only from checked parts; None = nothing is signed.
pub fn company_seal_text(org: &str, size: i64, root: &str, head512: &str, seq: i64, hash: &str, hash512: &str) -> Option<String> {
    let hex = |s: &str, n: usize| s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    let org_ok = org.len() == 36 && org.bytes().all(|b| b.is_ascii_hexdigit() || b == b'-');
    if !org_ok || size < 1 || seq < 1 || !hex(root, 64) || !hex(head512, 128) || !hex(hash, 64) || !hex(hash512, 128) {
        return None;
    }
    Some(format!("anexo-company-head-seal-v1\n{org}\n{size}\n{root}\n{head512}\n{seq}\n{hash}\n{hash512}"))
}

// ── Business Max mailbox (his 23 Dec 2026 00:05 word: demo v3 APPROVED; every older package feature stays intact) ─────────
// Pure rules of the Max-only mail views and label doors. Every other folder keeps the old road (mailx) word for word.

/// The Max-only views. None = not a Max view, the old road answers.
pub fn max_view_filter(view: &str) -> Option<&'static str> {
    match view {
        "starred" => Some("&starred=is.true&folder=not.in.(trash,spam)"),
        "allmail" => Some("&folder=not.in.(trash,spam,drafts)"),
        "scheduled" => Some(""),
        // E263 (approved demo v3, 23 Dec 2026): Important and Purchases, never Trash or Spam.
        "important" => Some("&max_important=is.true&folder=not.in.(trash,spam)"),
        "purchases" => Some("&max_purchase=is.true&folder=not.in.(trash,spam)"),
        _ => None,
    }
}

/// Only Business Max opens the Max views and doors (Premium and the other packages keep their own mailbox).
pub fn max_plan_ok(plan: &str) -> bool {
    plan.trim().eq_ignore_ascii_case("business_max")
}

/// Search text, the same safe letters the old thread search allows.
pub fn max_q_safe(raw: &str) -> String {
    raw.chars().filter(|c| c.is_ascii_alphanumeric() || matches!(c, ' ' | '@' | '.' | '-' | '_')).take(80).collect()
}

/// Only the four categories the mailbox knows; anything else is ignored.
pub fn max_category_ok(c: &str) -> bool {
    matches!(c, "primary" | "updates" | "people" | "promotions")
}

pub fn max_uuid_ok(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36
        && b.iter().enumerate().all(|(i, ch)| if matches!(i, 8 | 13 | 18 | 23) { *ch == b'-' } else { ch.is_ascii_hexdigit() })
}

/// A list of thread ids (already read as text by the glue): every one a uuid, no doubles, 1..=max of them.
pub fn max_ids(raw: &[String], max: usize) -> Option<Vec<String>> {
    if raw.is_empty() || raw.len() > max {
        return None;
    }
    let mut out: Vec<String> = Vec::new();
    for x in raw {
        let s = x.to_ascii_lowercase();
        if !max_uuid_ok(&s) {
            return None;
        }
        if !out.contains(&s) {
            out.push(s);
        }
    }
    Some(out)
}

/// A label name: trimmed, 1..=40 characters, no control character and none of the characters a filter could misread.
pub fn max_label_name(raw: &str) -> Result<String, &'static str> {
    let n: String = raw.trim().split_whitespace().collect::<Vec<_>>().join(" ");
    if n.is_empty() {
        return Err("Please type a label name.");
    }
    if n.chars().count() > 40 {
        return Err("A label name can be up to 40 characters.");
    }
    if n.chars().any(|c| c.is_control() || matches!(c, ',' | '(' | ')' | '*' | '"' | '\\' | '<' | '>')) {
        return Err("A label name can use letters, numbers, spaces and - _ . & only.");
    }
    Ok(n)
}

/// Percent-encode a value for one PostgREST eq filter.
pub fn max_pct(s: &str) -> String {
    let mut o = String::new();
    for b in s.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') {
            o.push(b as char);
        } else {
            o.push_str(&format!("%{b:02X}"));
        }
    }
    o
}

/// The thread query of one Max view (pure, tested). The organisation is always in it.
/// Plain words for an E263 refusal (pure, tested): (HTTP status, sentence). No technology word.
pub fn max_door_refusal(reason: &str) -> (u16, &'static str) {
    match reason {
        "not_business_max" => (403, "This part of the mailbox is included in Business Max."),
        "not_allowed" => (403, "You are not a member of this company mailbox."),
        "ids_1_to_200" => (400, "Select between 1 and 200 messages."),
        "bad_flag" => (400, "This mark is not known."),
        "not_found" => (404, "This sender was not found."),
        _ => (400, "This could not be done. Please try again."),
    }
}

/// SENT for every package (his 23 Dec 2026 06:30 word, the Gmail way): every conversation the company wrote in, also after a reply moved it back to the
/// Inbox (SQL E263 6l keeps mail_threads.has_sent), never Spam, Trash or Drafts. Filters are ANDed in one and=(...) so a search never replaces the Sent rule.
pub fn sent_view_path(org: &str, account: &str, category: &str, q: &str) -> Option<String> {
    if !max_uuid_ok(org) {
        return None;
    }
    let mut parts: Vec<String> = vec!["or(folder.eq.sent,and(has_sent.is.true,folder.not.in.(trash,spam,drafts)))".to_string()];
    let q = max_q_safe(q);
    if !q.trim().is_empty() {
        let enc = q.trim().replace(' ', "%20");
        parts.push(format!("or(subject.ilike.*{enc}*,snippet.ilike.*{enc}*,from_address.ilike.*{enc}*)"));
    }
    let mut p = format!("mail_threads?select=*&org_id=eq.{org}&order=last_message_at.desc&limit=100&and=({})", parts.join(","));
    if max_uuid_ok(account) {
        p.push_str(&format!("&account_id=eq.{account}"));
    }
    if max_category_ok(category) {
        p.push_str(&format!("&category=eq.{category}"));
    }
    Some(p)
}

/// DRAFTS for every package (found live 23 Dec 2026 as a buyer: a saved draft never showed in Drafts, because drafts are kept in
/// mail_drafts_versions while the folder listed mail_threads). Only the caller's own drafts in his own company; newest versions first.
pub fn drafts_view_path(org: &str, user: &str) -> Option<String> {
    if !max_uuid_ok(org) || !max_uuid_ok(user) {
        return None;
    }
    Some(format!(
        "mail_drafts_versions?select=draft_id,version,saved_at,to,cc,subject,body,thread_id&org_id=eq.{org}&user_id=eq.{user}&order=saved_at.desc,version.desc&limit=600"
    ))
}

pub fn max_view_path(org: &str, view: &str, account: &str, category: &str, q: &str, only_ids: Option<&[String]>) -> Option<String> {
    let f = max_view_filter(view)?;
    if !max_uuid_ok(org) {
        return None;
    }
    let mut p = format!("mail_threads?select=*&org_id=eq.{org}&order=last_message_at.desc&limit=100{f}");
    if let Some(ids) = only_ids {
        if ids.is_empty() || ids.iter().any(|i| !max_uuid_ok(i)) {
            return None;
        }
        p.push_str(&format!("&id=in.({})", ids.join(",")));
    }
    if max_uuid_ok(account) {
        p.push_str(&format!("&account_id=eq.{account}"));
    }
    if max_category_ok(category) {
        p.push_str(&format!("&category=eq.{category}"));
    }
    let q = max_q_safe(q);
    if !q.trim().is_empty() {
        let enc = q.trim().replace(' ', "%20");
        p.push_str(&format!("&or=(subject.ilike.*{enc}*,snippet.ilike.*{enc}*,from_address.ilike.*{enc}*)"));
    }
    Some(p)
}

#[cfg(test)]
mod max_mailbox_tests {
    use super::*;
    const ORG: &str = "11111111-2222-3333-4444-555555555555";
    #[test]
    fn max_views_and_old_folders() {
        assert!(max_view_filter("starred").is_some() && max_view_filter("allmail").is_some() && max_view_filter("scheduled").is_some());
        assert!(max_view_filter("important").unwrap().contains("max_important=is.true") && max_view_filter("purchases").unwrap().contains("max_purchase=is.true"));
        assert!(max_view_filter("important").unwrap().contains("not.in.(trash,spam)"));
        for old in ["inbox", "snoozed", "assigned", "waiting", "sent", "drafts", "archive", "spam", "trash", "", "x"] {
            assert!(max_view_filter(old).is_none(), "{old} must keep the old road");
        }
        assert!(max_plan_ok("business_max") && !max_plan_ok("business_premium") && !max_plan_ok("business_pro") && !max_plan_ok("basic"));
    }
    #[test]
    fn sent_view_keeps_replied_conversations_and_one_org() {
        let p = sent_view_path(ORG, "", "", "a b").unwrap();
        assert!(p.contains(&format!("org_id=eq.{ORG}")) && p.contains("has_sent.is.true") && p.contains("folder.eq.sent") && p.contains("folder.not.in.(trash,spam,drafts)") && p.contains("a%20b"));
        assert_eq!(p.matches("org_id=eq.").count(), 1);
        assert!(sent_view_path("x&org_id=eq.y", "", "", "").is_none());
        let bad = sent_view_path(ORG, "x&y", "evil", "x)&org_id=eq.z").unwrap();
        assert!(!bad.contains("evil") && !bad.contains("x)") && bad.matches("org_id=eq.").count() == 1);
    }
    #[test]
    fn max_view_paths_are_bound_to_the_org() {
        let p = max_view_path(ORG, "starred", "", "promotions", "a b", None).unwrap();
        assert!(p.contains(&format!("org_id=eq.{ORG}")) && p.contains("starred=is.true") && p.contains("category=eq.promotions") && p.contains("a%20b"));
        assert!(max_view_path(ORG, "allmail", "", "evil", "", None).unwrap().contains("folder=not.in.(trash,spam,drafts)"));
        assert!(!max_view_path(ORG, "allmail", "", "evil", "", None).unwrap().contains("evil"));
        assert!(max_view_path("x&org_id=eq.y", "starred", "", "", "", None).is_none());
        assert!(max_view_path(ORG, "inbox", "", "", "", None).is_none());
        assert!(max_view_path(ORG, "scheduled", "", "", "", Some(&[])).is_none());
        let bad = max_view_path(ORG, "starred", "", "", "x)&org_id=eq.z", None).unwrap();
        assert!(!bad.contains("x)") && !bad.contains("org_id=eq.z") && bad.matches("org_id=eq.").count() == 1);
    }
    #[test]
    fn max_door_refusals_are_plain_words() {
        assert_eq!(max_door_refusal("not_business_max").0, 403);
        assert_eq!(max_door_refusal("not_found").0, 404);
        for r in ["not_business_max", "not_allowed", "ids_1_to_200", "bad_flag", "not_found", "x"] {
            let w = max_door_refusal(r).1.to_lowercase();
            assert!(!w.contains("sql") && !w.contains("rpc") && !w.contains("e263"));
        }
    }
    #[test]
    fn max_label_names_and_ids() {
        assert_eq!(max_label_name("  Big   Clients ").unwrap(), "Big Clients");
        assert!(max_label_name("").is_err() && max_label_name("a,b").is_err() && max_label_name("x)").is_err() && max_label_name(&"a".repeat(41)).is_err());
        assert!(max_label_name("Contracts & Legal").is_ok() && max_label_name("فروخت").is_ok());
        assert_eq!(max_ids(&[ORG.to_string(), ORG.to_uppercase()], 200).unwrap().len(), 1);
        assert!(max_ids(&["x".to_string()], 200).is_none());
        assert!(max_ids(&[], 200).is_none());
        assert_eq!(max_pct("a b&c"), "a%20b%26c");
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn drafts_path_is_own_company_and_own_user() {
        let org = "11111111-1111-1111-1111-111111111111"; let me = "22222222-2222-2222-2222-222222222222";
        let p = drafts_view_path(org, me).unwrap();
        assert!(p.contains("org_id=eq.11111111") && p.contains("user_id=eq.22222222"));
        assert!(drafts_view_path("x", me).is_none() && drafts_view_path(org, "x").is_none());
    }

    use super::*;

    /// test ke liye jawab banana (asli server jaisa: question + answers, compression pointer ke saath)
    fn reply_with(id: u16, qname: &str, qtype: u16, answers: &[(u16, Vec<u8>)], aa: bool) -> Vec<u8> {
        let mut p = Vec::new();
        p.extend_from_slice(&id.to_be_bytes());
        p.extend_from_slice(&(0x8000u16 | if aa { 0x0400 } else { 0 }).to_be_bytes());
        p.extend_from_slice(&1u16.to_be_bytes());
        p.extend_from_slice(&(answers.len() as u16).to_be_bytes());
        p.extend_from_slice(&0u16.to_be_bytes());
        p.extend_from_slice(&0u16.to_be_bytes());
        for l in qname.split('.') {
            p.push(l.len() as u8);
            p.extend_from_slice(l.as_bytes());
        }
        p.push(0);
        p.extend_from_slice(&qtype.to_be_bytes());
        p.extend_from_slice(&1u16.to_be_bytes());
        for (t, rdata) in answers {
            p.extend_from_slice(&[0xC0, 12]); // pointer -> question name
            p.extend_from_slice(&t.to_be_bytes());
            p.extend_from_slice(&1u16.to_be_bytes());
            p.extend_from_slice(&300u32.to_be_bytes());
            p.extend_from_slice(&(rdata.len() as u16).to_be_bytes());
            p.extend_from_slice(rdata);
        }
        p
    }

    fn name_wire(n: &str) -> Vec<u8> {
        let mut v = Vec::new();
        for l in n.split('.') {
            v.push(l.len() as u8);
            v.extend_from_slice(l.as_bytes());
        }
        v.push(0);
        v
    }

    #[test]
    fn query_shape() {
        let q = build_query(0xBEEF, "_dmarc.Acme.co.uk", T_TXT, false);
        assert_eq!(&q[0..2], &[0xBE, 0xEF]);
        assert_eq!(&q[2..4], &[0, 0]); // RD=0 (authoritative)
        assert_eq!(&q[4..6], &[0, 1]);
        assert_eq!(&q[10..12], &[0, 1]); // OPT
        let q2 = build_query(1, "x.com", T_NS, true);
        assert_eq!(&q2[2..4], &[1, 0]); // RD=1
        assert!(q.ends_with(&[0, 0, 41, 0x10, 0, 0, 0, 0, 0, 0, 0]));
    }

    #[test]
    fn txt_split_strings_join() {
        let mut rd = Vec::new();
        let a = "v=DKIM1; k=rsa; p=".to_string() + &"A".repeat(230); // har TXT tukda <= 255 byte
        let b = "B".repeat(150);
        rd.push(a.len() as u8);
        rd.extend_from_slice(a.as_bytes());
        rd.push(b.len() as u8);
        rd.extend_from_slice(b.as_bytes());
        let pkt = reply_with(7, "anexo1._domainkey.acme.co.uk", T_TXT, &[(T_TXT, rd)], true);
        let r = parse_reply(&pkt).unwrap();
        assert!(r.authoritative && !r.truncated && r.rcode == 0 && r.id == 7);
        let t = txts(&r, "anexo1._domainkey.acme.co.uk");
        assert_eq!(t.len(), 1);
        assert_eq!(t[0], format!("{a}{b}"));
        assert!(dkim_ok(&t, &("A".repeat(60))));
        assert!(!dkim_ok(&t, &("C".repeat(60))));
    }

    #[test]
    fn mx_and_ns_with_compression() {
        let mut mx = vec![0, 10];
        mx.extend_from_slice(&name_wire("mail.anexomail.com"));
        let pkt = reply_with(9, "acme.co.uk", T_MX, &[(T_MX, mx)], true);
        let r = parse_reply(&pkt).unwrap();
        let m = mxs(&r);
        assert_eq!(m, vec![(10, "mail.anexomail.com".to_string())]);
        assert!(mx_ok(&m, "mail.anexomail.com"));
        assert!(!mx_ok(&[(10, "aspmx.l.google.com".into())], "mail.anexomail.com"));
        // NS rdata that points back into the packet (compression)
        let ns_rd = vec![3, b'n', b's', b'1', 0xC0, 12];
        let pkt = reply_with(3, "acme.co.uk", T_NS, &[(T_NS, ns_rd)], false);
        let r = parse_reply(&pkt).unwrap();
        assert_eq!(ns_names(&r), vec!["ns1.acme.co.uk".to_string()]);
    }

    #[test]
    fn hostile_packets_never_panic() {
        assert!(parse_reply(&[]).is_none());
        assert!(parse_reply(&[0; 11]).is_none());
        let mut loopy = reply_with(1, "a.com", T_A, &[], false);
        loopy[12] = 0xC0;
        loopy[13] = 12; // name points to itself
        assert!(parse_reply(&loopy).is_none());
        // answer count says 5 but nothing there
        let mut short = reply_with(1, "a.com", T_A, &[], false);
        short[7] = 5;
        let r = parse_reply(&short).unwrap();
        assert!(r.answers.is_empty());
        // random bytes
        for seed in 0..200u32 {
            let v: Vec<u8> = (0..(seed % 97 + 12)).map(|i| ((i * 31 + seed * 17) % 251) as u8 | 0x80).collect();
            let _ = parse_reply(&v);
        }
    }

    #[test]
    fn domain_rules_and_zones() {
        assert_eq!(clean_domain(" Acme.CO.uk. ").as_deref(), Some("acme.co.uk"));
        assert!(clean_domain("localhost").is_none());
        assert!(clean_domain("a..b.com").is_none());
        assert!(clean_domain("-a.com").is_none());
        assert!(clean_domain("a b.com").is_none());
        assert_eq!(zone_candidates("mail.acme.co.uk"), vec!["mail.acme.co.uk", "acme.co.uk", "co.uk"]);
        assert_eq!(zone_candidates("acme.com"), vec!["acme.com"]);
    }

    #[test]
    fn decision_rules_match_public_check() {
        assert!(txt_ok(&["tok123".into()], "tok123"));
        assert!(!txt_ok(&["tok123".into()], ""));
        assert!(spf_ok(&["v=spf1 a:mail.anexomail.com ~all".into()], "mail.anexomail.com"));
        assert!(!spf_ok(&["v=spf1 include:_spf.google.com ~all".into()], "mail.anexomail.com"));
        assert!(dmarc_ok(&[" v=DMARC1; p=none".into()]));
        assert!(!dmarc_ok(&["v=spf1".into()]));
    }
    // ---- 22 Dec 2026, SQL E257: company account helpers ----
    #[test]
    fn e257_request_key_shape() {
        assert_eq!(idem_key("abcdefghijklmnop").as_deref(), Some("abcdefghijklmnop"));
        assert_eq!(idem_key("  \"key-1234567890abcdef\" ").as_deref(), Some("key-1234567890abcdef"), "the RFC 9651 String form is unwrapped");
        assert!(idem_key("short").is_none() && idem_key("").is_none() && idem_key(&"a".repeat(129)).is_none());
        assert!(idem_key("has a space 1234567").is_none() && idem_key("semi;colon1234567890").is_none() && idem_key("new\nline1234567890ab").is_none());
        assert!(idem_key(&"a".repeat(128)).is_some() && idem_key(&"a".repeat(16)).is_some());
    }

    #[test]
    fn e257_status_of_every_answer() {
        assert_eq!(company_status("ok"), 200);
        assert_eq!(company_status("key_in_use"), 409, "a retry while the first call runs is a conflict");
        assert_eq!(company_status("key_reused"), 422, "the same key with other details is refused");
        assert_eq!(company_status("key_bad"), 400);
        assert_eq!(company_status("key_required"), 400);
        assert_eq!(company_status("not_allowed"), 403);
        assert_eq!(company_status("not_found"), 404);
        assert_eq!(company_status("too_many"), 429);
        assert_eq!(company_status("address_taken"), 200, "a refusal about what was typed is shown by the form");
        // none of the statuses is one the browser would hand to another road (404, 501, 502 are never produced for a refusal of the form)
        for r in ["address_taken", "role_name", "domain_not_verified", "signin_refused", "mailbox_limit", "address_too_similar"] {
            assert_eq!(company_status(r), 200);
        }
    }

    #[test]
    fn e257_welcome_mail_is_safe_and_carries_its_id() {
        let m = welcome_mail("no-reply@anexomail.com", "nauman@company.example", "Nauman Sherwani", "setup.0123456789abcdef0123456789abcdef@anexomail.com", 1_797_900_000, true).unwrap();
        assert!(m.contains("Message-ID: <setup.0123456789abcdef0123456789abcdef@anexomail.com>\r\n"));
        assert!(m.contains("To: <nauman@company.example>\r\n") && m.contains("Hello Nauman Sherwani,"));
        assert!(m.contains("Both open the same account."));
        assert!(m.contains("resolved@anexomail.com"));
        let head = m.split("\r\n\r\n").next().unwrap();
        assert!(head.is_ascii(), "headers are ASCII only");
        assert!(!head.contains("Nauman"), "the display name never stands in a header");
        // a display name that tries to add a header stays one body line
        let evil = welcome_mail("no-reply@anexomail.com", "a@b.example", "X\r\nBcc: thief@evil.example", "setup.0123456789abcdef0123456789abcdef@anexomail.com", 0, false).unwrap();
        assert!(!evil.contains("\r\nBcc:"), "no header can be injected through the display name");
        assert!(!evil.contains("Both open the same account."), "without the switch the sign-in sentence is not written");
        // refusals: an address with a line break, a space or a second @
        assert!(welcome_mail("no-reply@anexomail.com", "a@b.example\r\nBcc: x@y.z", "N", "setup.x@anexomail.com", 0, false).is_none());
        assert!(welcome_mail("no-reply@anexomail.com", "a b@c.example", "N", "setup.x@anexomail.com", 0, false).is_none());
        assert!(welcome_mail("no-reply@anexomail.com", "a@b@c.example", "N", "setup.x@anexomail.com", 0, false).is_none());
        assert!(welcome_mail("no-reply@anexomail.com", "a@b.example", "N", "bad id", 0, false).is_none());
        // no technology word in the mail
        for w in ["Rust", "SQL", "hash", "SHA", "WebTransport", "kernel", "Postfix"] {
            assert!(!m.contains(w), "technology word {w} in the welcome mail");
        }
    }

    #[test]
    fn e257_date_and_dot_stuffing() {
        assert_eq!(rfc5322_date(0), "Thu, 01 Jan 1970 00:00:00 +0000");
        assert_eq!(rfc5322_date(951_782_400), "Tue, 29 Feb 2000 00:00:00 +0000");
        assert_eq!(rfc5322_date(1_798_000_496), "Wed, 23 Dec 2026 04:34:56 +0000");
        assert_eq!(dot_stuffed("a\r\n.b\r\n"), "a\r\n..b\r\n");
        assert_eq!(dot_stuffed(".\r\n"), "..\r\n", "a lone dot can never end the mail early");
        assert_eq!(one_line("  A\tB\r\nC  ", 80), "ABC");
    }

    #[test]
    fn retry_after_no_address_and_seen_size() {
        assert_eq!(company_status("key_expired"), 422);
        assert_eq!(company_retry_after(409, "key_in_use"), Some(2));
        assert_eq!(company_retry_after(429, "too_soon"), Some(20));
        assert_eq!(company_retry_after(429, "too_many"), Some(60));
        assert_eq!(company_retry_after(200, "ok"), None);
        assert_eq!(company_retry_after(422, "key_reused"), None);
        assert_eq!(no_address("550 5.1.1 <nauman@axonetis.com>: rejected by nauman@axonetis.com"), "550 5.1.1 [address] rejected by [address]");
        assert_eq!(no_address("connect refused"), "connect refused");
        assert!(!no_address("to:a@b.com,c@d.com x").contains('@'));
        assert_eq!(company_seen_size("12"), Some(12));
        for bad in ["", "0", "012", "-1", "1.5", "1e3", " 1", "9999999999999999"] {
            assert_eq!(company_seen_size(bad), None, "{bad}");
        }
    }

    #[test]
    fn company_head_text_is_built_from_checked_parts_only() {
        let org = "11111111-2222-3333-4444-555555555555";
        let (r, h) = ("a".repeat(64), "b".repeat(128));
        assert_eq!(company_head_text(org, 3, &r, &h).unwrap(), format!("anexo-company-account-head-v1\n{org}\n3\n{r}\n{h}"));
        assert!(company_head_text("x", 3, &r, &h).is_none());
        assert!(company_head_text(org, 0, &r, &h).is_none());
        assert!(company_head_text(org, 3, "a", &h).is_none());
        assert!(company_head_text(org, 3, &r, &"B".repeat(128)).is_none());
    }

    #[test]
    fn e259_company_seal_text_is_built_from_checked_parts_only() {
        let org = "11111111-2222-3333-4444-555555555555";
        let (r, h, l, l5) = ("a".repeat(64), "b".repeat(128), "c".repeat(64), "d".repeat(128));
        assert_eq!(company_seal_text(org, 3, &r, &h, 9, &l, &l5).unwrap(), format!("anexo-company-head-seal-v1\n{org}\n3\n{r}\n{h}\n9\n{l}\n{l5}"));
        assert!(company_seal_text(org, 3, &r, &h, 0, &l, &l5).is_none());
        assert!(company_seal_text(org, 0, &r, &h, 9, &l, &l5).is_none());
        assert!(company_seal_text(org, 3, &r, &h, 9, "C", &l5).is_none());
        assert!(company_seal_text(org, 3, &r, &h, 9, &l, &"D".repeat(128)).is_none());
        assert!(company_seal_text("x", 3, &r, &h, 9, &l, &l5).is_none());
    }
}

#[cfg(test)]
mod e271_receipt_tests {
    use super::*;
    #[test]
    fn read_receipt_is_an_rfc8098_report_and_refuses_bad_shapes() {
        let m = read_receipt_mail("me@co.com", "a@b.com", "<orig1@b.com>", "Hello\r\nBcc: x@y.z", "r1@anexomail.com", 0).unwrap();
        assert!(m.contains("report-type=disposition-notification"));
        assert!(m.contains("Original-Message-ID: <orig1@b.com>"));
        assert!(m.contains("Disposition: manual-action/MDN-sent-manually; displayed"));
        assert!(!m.contains("\r\nBcc:"), "a header can not be injected through the subject");
        assert!(read_receipt_mail("me@co.com", "a@b.com", "", "s", "r1@anexomail.com", 0).is_none());
        assert!(read_receipt_mail("me@co.com", "a<b>@b.com", "o@b.com", "s", "r1@anexomail.com", 0).is_none());
    }
}
