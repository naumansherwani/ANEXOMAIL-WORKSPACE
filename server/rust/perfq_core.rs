// perfq_core: pure rules of the query lab (K11.2 K2-13, his 26 Dec 2026 11:17 word "YEH YEHI PE IS KO GREEN KERO"). std only, no network, no clock.

pub const MAX_QUERY: usize = 200;
pub const MAX_TERMS: usize = 8;
pub const MAX_ROWS: usize = 50;
pub const MAX_BODIES_FROM: usize = 10;

pub fn owns_name(proc: &str) -> bool {
    proc == "perf.runQuery"
}

/// The typed text: control and direction-changing characters out, spaces folded, at most MAX_QUERY characters. None = nothing left to search.
pub fn clean_query(raw: &str) -> Option<String> {
    let t: String = raw
        .chars()
        .map(|c| if c.is_whitespace() { ' ' } else { c })
        .filter(|c| !c.is_control() && !matches!(*c, '\u{200b}'..='\u{200f}' | '\u{202a}'..='\u{202e}' | '\u{2060}'..='\u{2069}' | '\u{feff}'))
        .collect();
    let t = t.split(' ').filter(|w| !w.is_empty()).collect::<Vec<_>>().join(" ");
    let t: String = t.chars().take(MAX_QUERY).collect();
    let t = t.trim().to_string();
    if t.is_empty() { None } else { Some(t) }
}

/// Search words: letters and digits of every language plus @ . - _ ; everything a filter could read as its own syntax ( , ( ) * % " \ : ) is dropped.
pub fn terms(q: &str) -> Vec<String> {
    q.split(' ')
        .map(|w| w.chars().filter(|c| c.is_alphanumeric() || matches!(c, '@' | '.' | '-' | '_')).collect::<String>())
        .filter(|w| w.chars().any(|c| c.is_alphanumeric()))
        .take(MAX_TERMS)
        .collect()
}

pub fn enc(v: &str) -> String {
    v.bytes().map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'.' | b'~') { (b as char).to_string() } else { format!("%{b:02X}") }).collect()
}

/// The mail search of ONE company: every word must appear in the subject. `_` is a wildcard of LIKE, so it is escaped.
pub fn search_path(org: &str, words: &[String]) -> Option<String> {
    if !uuid_ok(org) || words.is_empty() { return None; }
    let parts: Vec<String> = words.iter().map(|w| format!("subject.ilike.*{}*", enc(&w.replace('_', "\\_")))).collect();
    Some(format!("mail_threads?select=id,last_message_at&org_id=eq.{org}&and=({})&order=last_message_at.desc&limit={MAX_ROWS}", parts.join(",")))
}

pub fn uuid_ok(s: &str) -> bool {
    s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_hexdigit() })
}

/// The slowest stage by its real time; the first one wins a tie; no stage = None.
pub fn slowest(stages: &[(&'static str, u64)]) -> Option<&'static str> {
    let mut best: Option<(&'static str, u64)> = None;
    for s in stages {
        if best.map(|b| s.1 > b.1).unwrap_or(true) { best = Some(*s); }
    }
    best.map(|b| b.0)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn only_its_own_door() {
        assert!(owns_name("perf.runQuery"));
        for p in ["perf.runquery", "perf.runQueryx", "perf.search", ""] { assert!(!owns_name(p)); }
    }
    #[test]
    fn the_text_is_cleaned_and_capped() {
        assert_eq!(clean_query("  invoice \n\t from\u{202e} last  week "), Some("invoice from last week".into()));
        assert_eq!(clean_query(" \u{200b}\u{feff} "), None);
        assert_eq!(clean_query(&"a".repeat(900)).unwrap().len(), MAX_QUERY);
    }
    #[test]
    fn filter_syntax_never_crosses() {
        let t = terms("a),org_id.eq.x,(b *c* %d% \"e\" \\f رسید");
        assert_eq!(t.last().unwrap(), "رسید");
        let p = search_path("11111111-2222-3333-4444-555555555555", &t).unwrap();
        let inside = p.split("&and=(").nth(1).unwrap().split(")&order").next().unwrap();
        assert!(!inside.contains(['(', ')', '"', '\\', ' ']));
        assert_eq!(inside.matches(',').count(), t.len() - 1);
        assert!(p.contains("org_id=eq.11111111-2222-3333-4444-555555555555&"));
        assert_eq!(terms("a_b"), vec!["a_b"]);
        assert!(search_path("11111111-2222-3333-4444-555555555555", &terms("a_b")).unwrap().contains("a%5C%5Fb"));
        assert_eq!(terms("... -- ()").len(), 0);
        assert_eq!(terms(&"w ".repeat(40)).len(), MAX_TERMS);
    }
    #[test]
    fn a_wrong_company_or_no_word_gives_no_search() {
        assert_eq!(search_path("x", &["a".into()]), None);
        assert_eq!(search_path("11111111-2222-3333-4444-555555555555", &[]), None);
        assert!(!uuid_ok("11111111-2222-3333-4444-55555555555,"));
    }
    #[test]
    fn slowest_is_real() {
        assert_eq!(slowest(&[]), None);
        assert_eq!(slowest(&[("parse", 0), ("index scan", 9), ("fetch", 9)]), Some("index scan"));
    }
}
