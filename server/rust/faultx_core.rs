// faultx_core: pure rules of the page fault reporter (K11.3.D, 28 Dec 2026). std only.
// Before, src/lib/telemetry.ts sent every fault to the old server at `${API}/api/public/glitch/...`: the census missed it because the path stands after a
// variable. Two faults of that road are closed here: the whole page address went out (an invitation or reset link carries its secret there), and any
// stranger could write any kind, any severity and any size into the record.

pub const KINDS: &[&str] = &["js_error", "unhandled_rejection", "console_error", "api_error", "checkout_error", "render_error"];
pub const TRIGGERS: &[&str] = &["rage_click", "dead_click", "repeat_error", "checkout_stuck"];
pub const PER_IP_MINUTE: usize = 20;
pub const ALL_MINUTE: usize = 300;

pub fn owns_name(p: &str) -> bool { matches!(p, "fault.report" | "fault.trigger") }

/// A stranger may not raise the highest alarm: critical is read as error.
pub fn severity(s: &str) -> &'static str { match s { "info" => "info", "warning" => "warning", _ => "error" } }

fn secret_like(w: &str) -> bool {
    let n = w.chars().filter(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_')).count();
    n >= 20 && n == w.chars().count() && w.bytes().any(|b| b.is_ascii_digit()) && w.bytes().any(|b| b.is_ascii_alphabetic())
}

/// The path of a page without what follows ? or #, a long mixed part (token, id) shown as ":id".
pub fn clean_route(r: &str) -> String {
    let p = r.split(['?', '#']).next().unwrap_or("");
    let p = match p.find("://") { Some(i) => p[i + 3..].find('/').map(|j| &p[i + 3 + j..]).unwrap_or("/"), None => p };
    if !p.starts_with('/') { return "/".into(); }
    let v: Vec<String> = p.split('/').map(|s| if secret_like(s) || s.contains('@') || s.contains('%') { ":id".into() } else { s.chars().filter(|c| c.is_alphanumeric() || matches!(c, '-' | '_' | '.' | '$')).take(40).collect() }).collect();
    v.join("/").chars().take(160).collect()
}

/// Free text: control and direction characters out; a mail address, a token and everything after a ? in an address are taken out.
pub fn clean_text(t: &str, max: usize) -> String {
    let mut out = String::new();
    for (i, line) in t.lines().take(60).enumerate() {
        if i > 0 { out.push('\n'); }
        let words: Vec<String> = line.split(' ').map(|w| {
            let w: String = w.chars().filter(|c| !c.is_control() && !matches!(*c, '\u{200b}'..='\u{200f}' | '\u{202a}'..='\u{202e}' | '\u{2060}'..='\u{2069}' | '\u{feff}')).collect();
            if let Some(at) = w.find('@') { if w[at + 1..].contains('.') && at > 0 && !w.contains("://") { return "[address]".into(); } }
            let cut = match w.find(['?', '#']) { Some(q) if w.contains('/') => format!("{}?", &w[..q]), _ => w };
            cut.split('/').map(|p| { let core = p.trim_matches(|c: char| !c.is_ascii_alphanumeric()); if secret_like(core) || (core.len() > 40 && core.matches('.').count() == 2) { p.replace(core, "[hidden]") } else { p.to_string() } }).collect::<Vec<_>>().join("/")
        }).collect();
        out.push_str(&words.join(" "));
        if out.len() > max * 4 { break; }
    }
    out.chars().take(max).collect::<String>().trim().to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_page_address_never_carries_a_secret() {
        assert_eq!(clean_route("/join?token=abc"), "/join");
        assert_eq!(clean_route("https://anexomail.com/reset#access_token=x"), "/reset");
        assert_eq!(clean_route("/book/9f8e7d6c5b4a39281706f5e4d3c2b1a0/x"), "/book/:id/x");
        assert_eq!(clean_route("/app/mail/0f0f0f0f-1111-4222-8333-444444444444"), "/app/mail/:id");
        assert_eq!(clean_route("/u/me@x.com"), "/u/:id");
        assert_eq!(clean_route("javascript:alert(1)"), "/");
        assert_eq!(clean_route("/app/settings"), "/app/settings");
    }

    #[test]
    fn text_is_cleaned_and_short() {
        let t = clean_text("Failed for ali@acme.com at https://anexomail.com/join/9f8e7d6c5b4a39281706f5e4?t=1 now", 1000);
        assert_eq!(t, "Failed for [address] at https://anexomail.com/join/[hidden]? now");
        assert!(!clean_text("Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N", 1000).contains("eyJ"));
        assert_eq!(clean_text("a\u{202e}b\u{0}c", 1000), "abc");
        assert_eq!(clean_text(&"x ".repeat(5000), 100).chars().count(), 99);
        assert_eq!(clean_text("TypeError: a.b is not a function\n    at f (index.js:1:2)", 1000), "TypeError: a.b is not a function\n    at f (index.js:1:2)");
    }

    #[test]
    fn a_stranger_cannot_raise_a_critical_alarm() {
        assert_eq!((severity("critical"), severity("info"), severity("x")), ("error", "info", "error"));
        assert!(!KINDS.contains(&"rage_click") && !TRIGGERS.contains(&"manual_feedback"));
        assert!(owns_name("fault.report") && !owns_name("fault.sweep"));
    }
}
