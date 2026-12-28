//! sshwatch_core: the pure rules of the sign-in watch (K11.2 ROOT-15, his 28 Dec 2026 04:32 and 04:36 words: every attack on the server's sign-in door is kept,
//! five layers, a signed alert to security@anexomail.com with the address, country and network). std only, no I/O, so every rule is tested here.
//!
//! What lives here: reading one sshd log line; adding a round of lines up per address; reading a whois answer (country, network, organisation, abuse contact,
//! RFC 3912); reading the addresses of one nftables set listing; turning a database ban target into ONE safe nftables element (the text is rebuilt from the
//! parsed address, so nothing from outside ever reaches a command); reading `sshd -T` into the two facts of layer 4; the header-safe mail subject.
//! The alert TEXT is made by the database (SQL E287, one source); this file never writes it.

use std::collections::{BTreeMap, BTreeSet};
use std::net::IpAddr;

pub const SECURITY_MAILBOX: &str = "security@anexomail.com";
pub const GUARD_TABLE: &str = "anexo_guard";
pub const MAX_NAMES: usize = 20;

/// One line of the sign-in log, as far as the watch needs it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Line {
    /// "Failed password for root from 1.2.3.4 port 5 ssh2" or "... for invalid user admin from ..."
    Failed { user: String, ip: IpAddr },
    /// "Invalid user admin from 1.2.3.4 port 5": only the name is kept (the Failed line of the same try is the one counted)
    Invalid { user: String, ip: IpAddr },
    /// "Accepted password for root from 1.2.3.4 port 61081 ssh2"
    Accepted { method: String, user: String, ip: IpAddr },
    Other,
}

/// Printable ASCII only, at most `max` letters (a log or whois word never carries a line break into a mail or the database).
pub fn clean(s: &str, max: usize) -> String {
    s.chars().filter(|c| c.is_ascii_graphic() || *c == ' ').take(max).collect::<String>().trim().to_string()
}

/// The address of a Failed or Invalid line is read from the END of the line, never from the first "from": a user name that carries
/// " from 1.2.3.4 port 1" can not move it (the 2026 fail2ban log injection, CVE-2026-109786). Three endings exist: "port N", "port N ssh2" and
/// "port N ssh2: TYPE SHA256:FINGERPRINT" (a failed key try). Answers (how many words the ending takes, the address).
fn tail(w: &[&str]) -> Option<(usize, IpAddr)> {
    let n = w.len();
    let cut = if n >= 3 && w[n - 3] == "ssh2:" && w[n - 1].starts_with("SHA256:") {
        3
    } else if n >= 1 && w[n - 1] == "ssh2" {
        1
    } else {
        0
    };
    let end = n - cut;
    if end < 4 || w[end - 2] != "port" || w[end - 4] != "from" || w[end - 1].parse::<u16>().is_err() {
        return None;
    }
    w[end - 3].parse::<IpAddr>().ok().map(|ip| (cut + 4, ip))
}

pub fn parse_line(line: &str) -> Line {
    let w: Vec<&str> = line.split_whitespace().collect();
    if w.len() < 4 {
        return Line::Other;
    }
    // A GOOD sign-in is read from the FRONT: the user is a real account (a Linux account name has no space), so words 3..7 are fixed for every
    // method, a key ("ssh2: ED25519 SHA256:..."), a certificate with its id, or a password. Nothing after the port can move it.
    if w[0] == "Accepted" {
        if w.len() >= 8 && w[2] == "for" && w[4] == "from" && w[6] == "port" && w[7].parse::<u16>().is_ok() {
            if let Ok(ip) = w[5].parse::<IpAddr>() {
                return Line::Accepted { method: clean(w[1], 40), user: clean(w[3], 64), ip };
            }
        }
        return Line::Other;
    }
    if w[0] == "Failed" && matches!(w[1], "password" | "publickey" | "none" | "keyboard-interactive/pam") && w[2] == "for" {
        let start = if w.get(3) == Some(&"invalid") && w.get(4) == Some(&"user") { 5 } else { 3 };
        if let Some((take, ip)) = tail(&w) {
            let stop = w.len() - take;
            let user = if stop > start { w[start..stop].join(" ") } else { String::new() };
            // a failed KEY try only adds its name: guessing a key is impossible, and clients offer several keys before the right one
            if w[1] == "publickey" || w[1] == "none" {
                return Line::Invalid { user: clean(&user, 64), ip };
            }
            return Line::Failed { user: clean(&user, 64), ip };
        }
        return Line::Other;
    }
    if w[0] == "Invalid" && w[1] == "user" {
        if let Some((take, ip)) = tail(&w) {
            let stop = w.len() - take;
            let user = if stop > 2 { w[2..stop].join(" ") } else { String::new() };
            return Line::Invalid { user: clean(&user, 64), ip };
        }
    }
    Line::Other
}

/// One address in one round.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Item {
    pub failed: u64,
    pub good: u64,
    pub names: BTreeSet<String>,
    pub good_user: String,
    pub good_method: String,
}

/// Adds a round of log lines up per address; a Failed line counts, an Invalid line only adds its name, an Accepted line is a good sign-in.
pub fn add_up<'a, I: IntoIterator<Item = &'a str>>(lines: I) -> BTreeMap<IpAddr, Item> {
    let mut m: BTreeMap<IpAddr, Item> = BTreeMap::new();
    for l in lines {
        match parse_line(l) {
            Line::Failed { user, ip } => {
                let it = m.entry(ip).or_default();
                it.failed = it.failed.saturating_add(1);
                if !user.is_empty() && it.names.len() < MAX_NAMES {
                    it.names.insert(user);
                }
            }
            Line::Invalid { user, ip } => {
                let it = m.entry(ip).or_default();
                if !user.is_empty() && it.names.len() < MAX_NAMES {
                    it.names.insert(user);
                }
            }
            Line::Accepted { method, user, ip } => {
                let it = m.entry(ip).or_default();
                it.good = it.good.saturating_add(1);
                it.good_user = user;
                it.good_method = method;
            }
            Line::Other => {}
        }
    }
    m.retain(|_, it| it.failed > 0 || it.good > 0);
    m
}

/// The facts of a whois answer that an alert needs.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Place {
    pub country: Option<String>,
    pub netname: Option<String>,
    pub org: Option<String>,
    pub abuse: Option<String>,
}

fn field<'a>(line: &'a str, keys: &[&str]) -> Option<&'a str> {
    let (k, v) = line.split_once(':')?;
    let k = k.trim().to_ascii_lowercase();
    if keys.iter().any(|x| *x == k) {
        let v = v.trim();
        if !v.is_empty() {
            return Some(v);
        }
    }
    None
}

/// Reads a whois answer of RIPE, APNIC, ARIN, LACNIC or AFRINIC (the first value of each field wins; comments are skipped except the RIPE abuse line).
pub fn parse_whois(text: &str) -> Place {
    let mut p = Place::default();
    for raw in text.lines() {
        let line = raw.trim();
        if line.starts_with('%') || line.starts_with('#') {
            // "% Abuse contact for '2.57.121.0 - 2.57.121.255' is 'abuse@unmanaged.uk'"
            if p.abuse.is_none() && line.contains("Abuse contact for") {
                if let Some(i) = line.rfind(" is '") {
                    let rest = &line[i + 5..];
                    if let Some(j) = rest.find('\'') {
                        let a = clean(&rest[..j], 120);
                        if a.contains('@') {
                            p.abuse = Some(a);
                        }
                    }
                }
            }
            continue;
        }
        if p.country.is_none() {
            if let Some(v) = field(line, &["country"]) {
                let c = v.chars().take(2).collect::<String>().to_ascii_uppercase();
                if c.len() == 2 && c.chars().all(|x| x.is_ascii_uppercase()) {
                    p.country = Some(c);
                }
            }
        }
        if p.netname.is_none() {
            if let Some(v) = field(line, &["netname", "net-name"]) {
                p.netname = Some(clean(v, 120));
            }
        }
        if p.org.is_none() {
            if let Some(v) = field(line, &["org-name", "orgname", "owner", "descr"]) {
                p.org = Some(clean(v, 120));
            }
        }
        if p.abuse.is_none() {
            if let Some(v) = field(line, &["abuse-mailbox", "orgabuseemail"]) {
                p.abuse = Some(clean(v, 120));
            }
        }
    }
    p
}

/// The addresses of one `nft list set` answer (prefixes are skipped; only single addresses are compared).
pub fn parse_set(text: &str) -> BTreeSet<IpAddr> {
    let mut out = BTreeSet::new();
    let Some(i) = text.find("elements") else { return out };
    for tok in text[i..].split(|c: char| c == ',' || c == '{' || c == '}' || c == '=' || c.is_whitespace()) {
        if let Ok(ip) = tok.parse::<IpAddr>() {
            out.insert(ip);
        }
    }
    out
}

/// A database ban target ("1.2.3.4/32", "2.57.121.0/24", "2001:db8::/64") as ONE safe nftables element: (set name, element text).
/// Only the shapes the database itself allows are accepted; the text is rebuilt from the parsed address, never copied.
pub fn ban_element(target: &str) -> Option<(&'static str, String)> {
    let (a, m) = target.split_once('/')?;
    let ip: IpAddr = a.parse().ok()?;
    let m: u8 = m.parse().ok()?;
    match (ip, m) {
        (IpAddr::V4(v), 32) => Some(("ban4", v.to_string())),
        (IpAddr::V4(v), 24) => {
            let o = v.octets();
            if o[3] != 0 {
                return None;
            }
            Some(("netban4", format!("{}.{}.{}.0/24", o[0], o[1], o[2])))
        }
        (IpAddr::V6(v), 128) => Some(("ban6", v.to_string())),
        (IpAddr::V6(v), 64) => {
            let s = v.segments();
            if s[4] != 0 || s[5] != 0 || s[6] != 0 || s[7] != 0 {
                return None;
            }
            Some(("netban6", format!("{}/64", std::net::Ipv6Addr::new(s[0], s[1], s[2], s[3], 0, 0, 0, 0))))
        }
        _ => None,
    }
}

/// The nftables element with its timeout, as one argument: "{ 1.2.3.4 timeout 2592000s }". Seconds are kept between 60 and ten years.
pub fn element_arg(elem: &str, seconds: u64) -> String {
    format!("{{ {elem} timeout {}s }}", seconds.clamp(60, 315_360_000))
}

/// Layer 4 from `sshd -T`: the password brake (no empty passwords, a short grace time) and key only (no password, no keyboard-interactive, root by key only).
pub fn sshd_facts(conf: &str) -> (bool, bool) {
    let get = |k: &str| conf.lines().find_map(|l| l.split_once(' ').filter(|(a, _)| *a == k).map(|(_, v)| v.trim().to_string()));
    let grace = get("logingracetime").and_then(|v| v.parse::<u32>().ok()).unwrap_or(120);
    let brake = get("permitemptypasswords").as_deref() == Some("no") && grace <= 30;
    let root = get("permitrootlogin").unwrap_or_default();
    let key_only = matches!(root.as_str(), "prohibit-password" | "without-password" | "no")
        && get("passwordauthentication").as_deref() == Some("no")
        && get("kbdinteractiveauthentication").as_deref() != Some("yes");
    (brake, key_only)
}

/// The mail subject (header safe, plain words, the address when there is one).
pub fn subject(level: &str, kind: &str, ip: Option<&str>) -> String {
    let l = match level {
        "critical" => "CRITICAL",
        "high" => "HIGH",
        _ => "Info",
    };
    let what = match kind {
        "signin_new_place" => "sign-in to the server from a new place",
        "signin_known" => "sign-in to the server from your own network",
        "guard_off" => "the sign-in guard is off",
        "ban_storm" => "a storm of attacks on the sign-in door",
        "digest" => "daily summary of the sign-in door",
        "brute_success" => "a good sign-in right after many failed tries",
        "integrity_change" => "a sign-in key or root account file changed",
        _ => "sign-in watch",
    };
    let ip = ip.map(|s| clean(s, 45)).filter(|s| !s.is_empty() && s.parse::<IpAddr>().is_ok());
    clean(&match ip {
        Some(a) => format!("[Anexomail security] {l}: {what} ({a})"),
        None => format!("[Anexomail security] {l}: {what}"),
    }, 160)
}

/// The only programs a sign-in line is believed from. EXACT paths, never a folder: "/usr/lib/.../ld-linux-x86-64.so.2 /usr/bin/python3" runs any
/// script with a program path under /usr/lib, and a program can rename itself "sshd".
pub const SSHD_PROGRAMS: [&str; 7] = [
    "/usr/sbin/sshd",
    "/usr/lib/openssh/sshd-session",
    "/usr/lib/openssh/sshd-auth",
    "/usr/libexec/openssh/sshd-session",
    "/usr/libexec/openssh/sshd-auth",
    "/usr/libexec/sshd-session",
    "/usr/libexec/sshd-auth",
];

/// journalctl writes a MESSAGE with unprintable bytes as a list of numbers; such a line is still read (it must not hide a try).
fn bytes_message(json_line: &str) -> Option<String> {
    let i = json_line.find("\"MESSAGE\":[")? + 11;
    let end = json_line[i..].find(']')? + i;
    let bytes: Option<Vec<u8>> = json_line[i..end].split(',').map(|n| n.trim().parse::<u8>().ok()).collect();
    Some(String::from_utf8_lossy(&bytes?).chars().map(|c| if c.is_control() { ' ' } else { c }).collect())
}

/// One journal entry in `journalctl -o json`, kept ONLY when journald's own trusted fields say it came from the real sshd: _COMM is sshd, sshd-session
/// or sshd-auth AND _EXE is a program in /usr/sbin or /usr/lib (folders only root can write). SYSLOG_IDENTIFIER is NOT trusted (any local program can
/// write "logger -t sshd ..."), so a forged "Accepted password ... from <attacker>" line can never make an attacker look like his own address.
/// An Accepted line must also come from a root process (_UID 0, the sshd monitor). Answers (message, cursor).
pub fn trusted_entry(json_line: &str) -> (Option<String>, Option<String>) {
    let get = |k: &str| -> Option<String> {
        let key = format!("\"{k}\":\"");
        let i = json_line.find(&key)? + key.len();
        let mut out = String::new();
        let mut esc = false;
        for ch in json_line[i..].chars() {
            if esc {
                match ch {
                    'n' | 'r' | 't' => out.push(' '),
                    _ => out.push(ch),
                }
                esc = false;
            } else if ch == '\\' {
                esc = true;
            } else if ch == '"' {
                return Some(out);
            } else {
                out.push(ch);
            }
        }
        None
    };
    let cursor = get("__CURSOR").map(|c| clean(&c, 400)).filter(|c| !c.is_empty());
    let comm = get("_COMM").unwrap_or_default();
    let exe = get("_EXE").unwrap_or_default();
    let uid = get("_UID").unwrap_or_default();
    let ok_comm = matches!(comm.as_str(), "sshd" | "sshd-session" | "sshd-auth");
    let ok_exe = SSHD_PROGRAMS.contains(&exe.strip_suffix(" (deleted)").unwrap_or(&exe));
    let Some(msg) = get("MESSAGE").or_else(|| bytes_message(json_line)) else { return (None, cursor) };
    if !ok_comm || !ok_exe {
        return (None, cursor);
    }
    if msg.starts_with("Accepted ") && uid != "0" {
        return (None, cursor);
    }
    (Some(msg), cursor)
}

/// How many accounts have user number 0 (root) in an /etc/passwd text; more than one is a back door (MITRE ATT&CK T1136).
pub fn uid0_count(passwd: &str) -> usize {
    passwd.lines().filter(|l| !l.starts_with('#') && l.split(':').nth(2) == Some("0")).count()
}

/// The cursor line journalctl prints at the end with --show-cursor ("-- cursor: s=...").
pub fn cursor_of(out: &str) -> Option<String> {
    out.lines().rev().find_map(|l| l.strip_prefix("-- cursor: ")).map(|c| clean(c, 400)).filter(|c| !c.is_empty())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_the_lines_of_his_server() {
        assert_eq!(parse_line("Failed password for root from 2.57.121.25 port 51234 ssh2"), Line::Failed { user: "root".into(), ip: "2.57.121.25".parse().unwrap() });
        assert_eq!(parse_line("Failed password for invalid user admin from 193.46.255.86 port 4 ssh2"), Line::Failed { user: "admin".into(), ip: "193.46.255.86".parse().unwrap() });
        assert_eq!(parse_line("Invalid user oracle from 2001:db8::5 port 9"), Line::Invalid { user: "oracle".into(), ip: "2001:db8::5".parse().unwrap() });
        assert_eq!(parse_line("Accepted password for root from 182.185.150.190 port 61081 ssh2"),
                   Line::Accepted { method: "password".into(), user: "root".into(), ip: "182.185.150.190".parse().unwrap() });
        assert_eq!(parse_line("Failed password for root from not-an-ip port 1 ssh2"), Line::Other);
        assert_eq!(parse_line("Connection closed by 1.2.3.4 port 5 [preauth]"), Line::Other);
        assert_eq!(parse_line(""), Line::Other);
    }

    #[test]
    fn adds_a_round_up_once_per_try() {
        let lines = ["Invalid user admin from 1.2.3.4 port 1", "Failed password for invalid user admin from 1.2.3.4 port 1 ssh2",
                     "Failed password for root from 1.2.3.4 port 2 ssh2", "Accepted publickey for root from 5.6.7.8 port 3 ssh2", "noise"];
        let m = add_up(lines.iter().copied());
        let a = &m[&"1.2.3.4".parse::<IpAddr>().unwrap()];
        assert_eq!(a.failed, 2);
        assert_eq!(a.names.iter().cloned().collect::<Vec<_>>(), vec!["admin".to_string(), "root".to_string()]);
        let g = &m[&"5.6.7.8".parse::<IpAddr>().unwrap()];
        assert_eq!((g.good, g.good_method.as_str()), (1, "publickey"));
        assert_eq!(m.len(), 2);
    }

    #[test]
    fn reads_his_whois_answer() {
        let t = "% Abuse contact for '2.57.121.0 - 2.57.121.255' is 'abuse@unmanaged.uk'\nnetname:        UNMANAGED-LTD\norg:            ORG-UMNG1-RIPE\ncountry:        GB\norg-name:       UNMANAGED LTD\ncountry: GB\n";
        let p = parse_whois(t);
        assert_eq!(p.country.as_deref(), Some("GB"));
        assert_eq!(p.netname.as_deref(), Some("UNMANAGED-LTD"));
        assert_eq!(p.org.as_deref(), Some("UNMANAGED LTD"));
        assert_eq!(p.abuse.as_deref(), Some("abuse@unmanaged.uk"));
        let q = parse_whois("netname: PTCL\ncountry: pk\ndescr: Pakistan Telecommunication\x07\nabuse-mailbox: abuse@ptcl.net.pk\n");
        assert_eq!((q.country.as_deref(), q.org.as_deref()), (Some("PK"), Some("Pakistan Telecommunication")));
        assert_eq!(parse_whois("country: 12\n").country, None);
    }

    #[test]
    fn turns_a_ban_into_one_safe_element() {
        assert_eq!(ban_element("2.57.121.25/32"), Some(("ban4", "2.57.121.25".to_string())));
        assert_eq!(ban_element("2.57.121.0/24"), Some(("netban4", "2.57.121.0/24".to_string())));
        assert_eq!(ban_element("2001:db8:1:2::/64"), Some(("netban6", "2001:db8:1:2::/64".to_string())));
        assert_eq!(ban_element("2001:db8::5/128"), Some(("ban6", "2001:db8::5".to_string())));
        assert_eq!(ban_element("2.57.121.7/24"), None);
        assert_eq!(ban_element("10.0.0.0/8"), None);
        assert_eq!(ban_element("1.2.3.4/32; flush ruleset"), None);
        assert_eq!(ban_element("1.2.3.4 }"), None);
        assert_eq!(element_arg("1.2.3.4", 10), "{ 1.2.3.4 timeout 60s }");
        assert_eq!(element_arg("1.2.3.4", u64::MAX), "{ 1.2.3.4 timeout 315360000s }");
    }

    #[test]
    fn reads_a_set_and_sshd_and_the_cursor() {
        let s = "table inet anexo_guard {\n set ban4 {\n  type ipv4_addr\n  flags timeout\n  elements = { 2.57.121.25 timeout 30d expires 29d, 193.46.255.86 timeout 30d }\n }\n}";
        assert_eq!(parse_set(s).len(), 2);
        assert!(parse_set("set ban4 { type ipv4_addr }").is_empty());
        assert_eq!(sshd_facts("permitemptypasswords no\nlogingracetime 30\npermitrootlogin yes\npasswordauthentication yes\n"), (true, false));
        assert_eq!(sshd_facts("permitemptypasswords no\nlogingracetime 30\npermitrootlogin prohibit-password\npasswordauthentication no\nkbdinteractiveauthentication no\n"), (true, true));
        assert_eq!(cursor_of("a\nb\n-- cursor: s=abc;i=1\n").as_deref(), Some("s=abc;i=1"));
        assert_eq!(cursor_of("no cursor"), None);
    }

    #[test]
    fn a_crafted_user_name_can_not_move_the_address() {
        assert_eq!(parse_line("Failed password for invalid user x from 182.185.150.190 port 1 from 2.57.121.25 port 51234 ssh2"),
                   Line::Failed { user: "x from 182.185.150.190 port 1".into(), ip: "2.57.121.25".parse().unwrap() });
        assert_eq!(parse_line("Failed password for root from 1.2.3.4 port 99999 ssh2"), Line::Other);
        assert_eq!(parse_line("Accepted password for root from 1.2.3.4 port 22 ssh2 from 9.9.9.9"),
                   Line::Accepted { method: "password".into(), user: "root".into(), ip: "1.2.3.4".parse().unwrap() });
    }

    #[test]
    fn a_key_sign_in_is_never_invisible() {
        let ip: IpAddr = "2.57.121.25".parse().unwrap();
        assert_eq!(parse_line("Accepted publickey for root from 2.57.121.25 port 5 ssh2: ED25519 SHA256:AbC+/12"),
                   Line::Accepted { method: "publickey".into(), user: "root".into(), ip });
        assert_eq!(parse_line("Accepted publickey for root from 2.57.121.25 port 5 ssh2: ED25519-CERT SHA256:x ID from 182.185.150.190 port 1 ssh2: (serial 0) CA ED25519 SHA256:y"),
                   Line::Accepted { method: "publickey".into(), user: "root".into(), ip });
        assert_eq!(parse_line("Failed publickey for root from 2.57.121.25 port 5 ssh2: RSA SHA256:q"), Line::Invalid { user: "root".into(), ip });
        assert_eq!(parse_line("Failed publickey for invalid user a from 1.1.1.1 port 1 ssh2 from 2.57.121.25 port 5 ssh2: RSA SHA256:q"),
                   Line::Invalid { user: "a from 1.1.1.1 port 1 ssh2".into(), ip });
        assert_eq!(parse_line("Failed password for invalid user Accepted password for root from 182.185.150.190 port 1 from 2.57.121.25 port 5 ssh2"),
                   Line::Failed { user: "Accepted password for root from 182.185.150.190 port 1".into(), ip });
    }

    #[test]
    fn a_loader_or_a_renamed_program_is_not_believed() {
        let line = |exe: &str| format!(r#"{{"__CURSOR":"c","_COMM":"sshd","_EXE":"{exe}","_UID":"0","MESSAGE":"Accepted password for root from 2.57.121.25 port 1 ssh2"}}"#);
        assert_eq!(trusted_entry(&line("/usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2")).0, None);
        assert_eq!(trusted_entry(&line("/usr/lib/openssh/../../bin/python3")).0, None);
        assert!(trusted_entry(&line("/usr/sbin/sshd (deleted)")).0.is_some());
        let bytes = r#"{"__CURSOR":"c","_COMM":"sshd","_EXE":"/usr/sbin/sshd","_UID":"0","MESSAGE":[65,99,99,1,101]}"#;
        assert_eq!(trusted_entry(bytes).0, Some("Acc e".into()));
    }

    #[test]
    fn only_the_real_sshd_is_believed() {
        let real = r#"{"__CURSOR":"s=1;i=2","_COMM":"sshd-session","_EXE":"/usr/lib/openssh/sshd-session","_UID":"0","MESSAGE":"Accepted password for root from 182.185.150.190 port 61081 ssh2"}"#;
        assert_eq!(trusted_entry(real), (Some("Accepted password for root from 182.185.150.190 port 61081 ssh2".into()), Some("s=1;i=2".into())));
        let forged = r#"{"__CURSOR":"s=1;i=3","SYSLOG_IDENTIFIER":"sshd","_COMM":"logger","_EXE":"/usr/bin/logger","_UID":"1000","MESSAGE":"Accepted password for root from 2.57.121.25 port 1 ssh2"}"#;
        assert_eq!(trusted_entry(forged), (None, Some("s=1;i=3".into())));
        let copied = r#"{"__CURSOR":"c","_COMM":"sshd","_EXE":"/tmp/sshd","_UID":"0","MESSAGE":"Accepted password for root from 2.57.121.25 port 1 ssh2"}"#;
        assert_eq!(trusted_entry(copied).0, None);
        let unpriv = r#"{"__CURSOR":"c","_COMM":"sshd-auth","_EXE":"/usr/lib/openssh/sshd-auth","_UID":"105","MESSAGE":"Accepted password for root from 2.57.121.25 port 1 ssh2"}"#;
        assert_eq!(trusted_entry(unpriv).0, None);
        let fail = r#"{"__CURSOR":"c","_COMM":"sshd-auth","_EXE":"/usr/lib/openssh/sshd-auth","_UID":"105","MESSAGE":"Failed password for root from 2.57.121.25 port 1 ssh2"}"#;
        assert!(trusted_entry(fail).0.is_some());
        assert_eq!(uid0_count("root:x:0:0::/root:/bin/bash\ndaemon:x:1:1::/:/usr/sbin/nologin\n"), 1);
        assert_eq!(uid0_count("root:x:0:0::/root:/bin/bash\nevil:x:0:0::/:/bin/sh\n"), 2);
    }

    #[test]
    fn the_subject_is_header_safe() {
        assert_eq!(subject("critical", "signin_new_place", Some("2.57.121.25")), "[Anexomail security] CRITICAL: sign-in to the server from a new place (2.57.121.25)");
        assert_eq!(subject("info", "digest", None), "[Anexomail security] Info: daily summary of the sign-in door");
        assert!(!subject("critical", "guard_off", Some("x\r\nBcc: a@b")).contains('\n'));
        assert_eq!(clean("a\r\nb\tc", 10), "abc");
    }
}
