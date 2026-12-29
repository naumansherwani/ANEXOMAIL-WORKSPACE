// toolx_core — pure rules of the company tools (SQL E292, AW-COMPANY-TOOLS, his 29 Dec 2026 10:18 word: every line of his list must be code). std only.
// The table of doors uses the same checked shapes as salesx_core; a name outside the table is never asked.
// The installer tests this file alone, so under test the door shapes are pulled in by path (the same way book_core pulls cal_core).
#[cfg(test)]
#[path = "salesx_core.rs"]
#[allow(dead_code)]
mod salesx_core;
#[cfg(not(test))]
use crate::salesx_core;
use salesx_core::{Door, K::*};

macro_rules! d { ($n:literal, $s:literal $(, $p:literal = $k:literal : $t:expr)*) => { Door { name: $n, sql: $s, args: &[$(($p, $k, $t)),*] } } }

pub const DOORS: &[Door] = &[
    d!("org.data.place", "ent_place292"),
    d!("org.brand.get", "ent_brand292", "p" = "nothing": Obj),
    d!("org.brand.set", "ent_brand292", "p" = "": Body),
    d!("org.companies", "ent_companies292", "p" = "": Body),
    d!("org.uptime", "ent_uptime292", "p_days" = "days": Int),
    d!("org.hold", "ent_hold292", "p" = "": Body),
    d!("org.keep", "ent_keep292", "p" = "": Body),
    d!("crm.views", "ent_views292", "p" = "": Body),
    d!("crm.reminders", "ent_reminders292", "p" = "": Body),
    d!("crm.digest", "ent_digest292", "p" = "": Body),
    d!("crm.search", "ent_search292", "p_q" = "q": Text(100)),
    d!("crm.form.answer", "ent_form292", "p" = "": Body),
    d!("crm.rights", "ent_rights292", "p" = "": Body),
    d!("crm.objects", "ent_objects292", "p" = "": Body),
    d!("crm.center", "ent_center292", "p" = "": Body),
];
/// Doors that need more than one plain database call: the address of the caller, a new secret, a seal, a file.
pub const OWN: [&str; 10] = ["org.networks.list", "org.networks.save", "org.api.keys", "org.api.keyMake", "org.api.keyStop", "org.events.list", "org.events.save", "crm.sealed.set", "crm.sealed.get", "crm.export"];
pub const PUBLIC: [&str; 1] = ["crm.portal.brand"];

pub fn door(p: &str) -> Option<&'static Door> { DOORS.iter().find(|d| d.name == p) }
pub fn owns_name(p: &str) -> bool { OWN.contains(&p) || door(p).is_some() }

/// The office networks close every door of a signed-in person except signing in, signing out and repairing the list itself.
pub fn network_free(p: &str) -> bool { p.starts_with("auth.") || p.starts_with("session.") || p.starts_with("signx.") || p.starts_with("account.delete") || p == "whoami" || p == "org.networks.list" }

/// One cell of a file for a table program. A cell that starts like a formula gets a quote in front, so opening the file starts nothing.
pub fn csv_cell(s: &str) -> String {
    let s: String = s.chars().filter(|c| !c.is_control() || *c == '\n').collect();
    let number = s.parse::<f64>().is_ok();
    let s = if !number && s.trim_start().starts_with(['=', '+', '-', '@', '\t']) { format!("'{s}") } else { s };
    if s.contains([',', '"', '\n', ';']) { format!("\"{}\"", s.replace('"', "\"\"")) } else { s }
}
/// The API key of a company: axk_ and 48 letters. Only its hash is kept.
pub fn key_ok(s: &str) -> bool { s.len() == 52 && s.starts_with("axk_") && s[4..].bytes().all(|b| b.is_ascii_hexdigit()) }
/// What is signed for an event call: the time and the body together, so an old call can not be sent again as a new one.
pub fn signed_text(unix: i64, id: &str, body: &str) -> String { format!("{unix}.{id}.{body}") }
/// The host of an address that E292 accepted. A port, a name with a sign-in or a bare number is refused here a second time.
pub fn host_of(url: &str) -> Option<&str> {
    let h = url.strip_prefix("https://")?.split(['/', '?', '#']).next()?;
    if h.is_empty() || h.len() > 253 || !h.contains('.') || h.contains([':', '@']) || h.bytes().all(|b| b.is_ascii_digit() || b == b'.') || !h.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'.' || b == b'-') { None } else { Some(h) }
}
/// What a seal belongs to: moved to another company, person or field it does not open.
pub fn seal_place(kind: &str, a: &str, b: &str, c: &str) -> String { format!("anexo292|{kind}|{}:{a}|{}:{b}|{}:{c}", a.len(), b.len(), c.len()) }

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn doors_are_named_once() {
        let all: Vec<&str> = DOORS.iter().map(|d| d.name).chain(OWN).chain(PUBLIC).collect();
        for (i, a) in all.iter().enumerate() { assert!(!all[..i].contains(a), "{a}"); assert!(!salesx_core::owns_name(a), "{a}"); }
        assert!(DOORS.iter().all(|d| d.sql.starts_with("ent_") && d.sql.ends_with("292")));
        assert!(network_free("auth.refresh") && !network_free("crm.board") && !network_free("mail.threads") && !network_free("org.networks.save"));
    }
    #[test]
    fn a_file_starts_no_formula() {
        assert_eq!(csv_cell("=HYPERLINK(\"x\")"), "\"'=HYPERLINK(\"\"x\"\")\"");
        assert_eq!((csv_cell("-5"), csv_cell("+44 20"), csv_cell(" @x")), ("-5".into(), "'+44 20".into(), "' @x".into()));
        assert_eq!(csv_cell("a,b"), "\"a,b\"");
    }
    #[test]
    fn addresses_and_places() {
        for bad in ["http://a.co", "https://1.2.3.4/x", "https://a.co:8080/", "https://u@a.co/", "https://localhost/", "https://A.co/", "https://"] { assert!(host_of(bad).is_none(), "{bad}"); }
        assert_eq!(host_of("https://in.a.co/x?y=1"), Some("in.a.co"));
        assert_ne!(seal_place("f", "a", "bc", "d"), seal_place("f", "ab", "c", "d"));
        assert!(key_ok(&format!("axk_{}", "a".repeat(48))) && !key_ok("axk_'"));
    }
}
