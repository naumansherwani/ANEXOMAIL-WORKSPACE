// consentx_core (K11.3.E, his 29 Dec 2026 02:18 word): the pure rules of the four consent doors. std only, so the installer can test it alone.
//   consent.inbox {} | consent.issue {consent, purpose, nonce} | consent.decide {stepup, decision, assertion} | consent.revoke {stepup, decision, assertion}
// The engine only checks shapes and carries the call to the customer relay on this machine; the relay checks the session, the company and the passkey, the database decides.

pub const DOORS: &[&str] = &["consent.inbox", "consent.issue", "consent.decide", "consent.revoke", "consent.receipts"];
/// The words the decision may carry back. Anything else is shown as "unknown" (nothing was decided), never as raw text of an inner program.
pub const OUTCOMES: &[&str] = &["ok", "expired", "replayed", "mismatch", "wrong_user", "wrong_purpose", "not_waiting", "bad_shape", "unknown", "refused", "passkey_unknown", "passkey_refused", "origin"];
// his 29 Dec 2026 04:17 word, the biggest law: what a message says is never opened on our server. "content" is no scope at all (SA-2; SQL E290 support_content_never290).
pub const SCOPES: &[&str] = &["metadata", "headers"];
pub const STATES: &[&str] = &["requested", "approved", "denied", "cancelled", "revoked", "expired"];
/// Our own two addresses. A passkey answer made on any other page is refused here, before the relay is even asked.
pub const ORIGINS: &[&str] = &["https://anexomail.com", "https://www.anexomail.com"];
pub const MAX_ASSERTION: usize = 12 * 1024;
pub const MAX_ANSWER: usize = 64 * 1024;

pub fn owns_name(p: &str) -> bool { DOORS.contains(&p) }
/// The last word of the door name, only for a door of the closed list (it becomes a part of the inner address).
pub fn method(p: &str) -> Option<&'static str> { DOORS.iter().find(|d| **d == p).and_then(|d| d.split_once('.')).map(|x| x.1) }

pub fn uuid_ok(s: &str) -> bool {
    s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_digit() || (b'a'..=b'f').contains(&b) })
}
pub fn hex_ok(s: &str, min: usize, max: usize) -> bool { (min..=max).contains(&s.len()) && s.len() % 2 == 0 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
pub fn purpose_ok(s: &str) -> bool { matches!(s, "approve" | "deny" | "revoke") }
/// End access is its own door: a decision may never travel under the wrong name.
pub fn decision_ok(method: &str, d: &str) -> bool { match method { "decide" => matches!(d, "approve" | "deny"), "revoke" => d == "revoke", _ => false } }
pub fn origin_ok(o: &str) -> bool { ORIGINS.contains(&o) }
pub fn outcome(o: &str) -> &'static str { OUTCOMES.iter().find(|x| **x == o).copied().unwrap_or("unknown") }
pub fn token_ok(t: &str) -> bool { (20..=4096).contains(&t.len()) && t.bytes().all(|c| c.is_ascii_alphanumeric() || b"-._~+/=".contains(&c)) }

/// The nonce of the signature of one line: the same line always gets the same one, another line never.
pub fn line_place(org: &str, line: i64) -> String { format!("support-line|{org}|{line}") }
/// The mail an owner or admin gets the moment support asks. It says what may be seen and where to answer; it carries no link with a secret.
pub fn asked_mail(case: &str, words: &str) -> (String, String) {
    let (c, w) = (plain(case, 60), plain(words, 200));
    (format!("Support asks to look at case {c}"), format!("Hello,\r\n\r\nAnexomail support asks for your permission to look at case {c}.\r\n\r\nWhat support would see: {w}\r\n\r\nNothing opens until you say yes with your passkey. If you do nothing, nothing opens and the request ends by itself.\r\n\r\nTo answer, sign in at https://anexomail.com and open Support access.\r\n\r\nWe never ask for your password or your passkey in a mail."))
}

/// Text a staff member typed, before a customer reads it: no control or direction-changing character, at most `max` letters.
pub fn plain(s: &str, max: usize) -> String {
    s.chars().filter(|c| !c.is_control() && !matches!(*c as u32, 0x200b..=0x200f | 0x202a..=0x202e | 0x2060..=0x2069 | 0xfeff)).take(max).collect::<String>().trim().to_string()
}

/// How an answer of the relay is said to the browser: (http status, code, plain words). None = the answer itself is read.
pub fn refusal(code: u16) -> Option<(u16, &'static str, &'static str)> {
    match code {
        200 => None,
        400 | 413 => Some((400, "bad_shape", "Nothing was decided. Please try again.")),
        401 => Some((401, "unauthorized", "Please sign in again.")),
        403 => Some((403, "no_company", "No company is linked to this account yet.")),
        429 => Some((429, "slow_down", "Too many tries. Please wait a minute and try again.")),
        _ => Some((502, "not_reachable", "This is not available right now. Nothing was decided.")),
    }
}

/// Support access comes only with Business Pro, Business Premium and Business Max (his 29 Dec 2026 04:17 word,
/// also on those three package cards). Any other plan, or a plan that could not be read, is refused.
pub const SUPPORT_PLANS: [&str; 3] = ["business_pro", "business_premium", "business_max"];
pub fn plan_allows(plan: &str) -> bool { SUPPORT_PLANS.contains(&plan) }
pub const PLAN_REFUSED: &str = "Support access comes with Business Pro, Business Premium and Business Max.";

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn only_the_five_doors_and_never_a_look_alike() {
        assert_eq!(DOORS.iter().filter_map(|d| method(d)).collect::<Vec<_>>(), ["inbox", "issue", "decide", "revoke", "receipts"]);
        for p in ["consent.", "consent.inbox/../x", "consent.Inbox", "consent.inbox ", "inbox", ""] { assert!(!owns_name(p) && method(p).is_none(), "{p}"); }
    }
    #[test]
    fn only_the_three_big_packages_get_support_access() {
        for p in SUPPORT_PLANS { assert!(plan_allows(p), "{p}"); }
        for p in ["basic", "pro", "business", "Business_Max", "business_max ", "trial", "", "founder"] { assert!(!plan_allows(p), "{p}"); }
    }
    #[test]
    fn shapes() {
        assert!(uuid_ok("11111111-2222-4333-8444-555555555555"));
        for s in ["11111111-2222-4333-8444-55555555555", "11111111-2222-4333-8444-55555555555G", "111111111222-4333-8444-555555555555x", "11111111-2222-4333-8444-55555555555A", ""] { assert!(!uuid_ok(s), "{s}"); }
        assert!(hex_ok(&"ab".repeat(16), 32, 128) && !hex_ok(&"AB".repeat(16), 32, 128) && !hex_ok("abc", 2, 9) && !hex_ok(&"ab".repeat(65), 32, 128));
        assert!(token_ok(&"a".repeat(20)) && !token_ok("short") && !token_ok("aaaaaaaaaaaaaaaaaaaaaaa\r\nX: 1") && !token_ok(&"a".repeat(5000)));
    }
    #[test]
    fn a_decision_never_travels_under_the_wrong_door() {
        assert!(decision_ok("decide", "approve") && decision_ok("decide", "deny") && decision_ok("revoke", "revoke"));
        assert!(!decision_ok("decide", "revoke") && !decision_ok("revoke", "approve") && !decision_ok("issue", "approve") && !decision_ok("decide", "APPROVE"));
    }
    #[test]
    fn a_passkey_answer_from_another_page_is_refused() {
        assert!(origin_ok("https://anexomail.com") && origin_ok("https://www.anexomail.com"));
        for o in ["http://anexomail.com", "https://anexomail.com.evil.test", "https://anexomail.com/", "https://evil.test", "https://ANEXOMAIL.com", "null", ""] { assert!(!origin_ok(o), "{o}"); }
    }
    #[test]
    fn inner_words_never_reach_the_screen() {
        assert_eq!((outcome("ok"), outcome("passkey_refused"), outcome("PANIC at line 3"), outcome("")), ("ok", "passkey_refused", "unknown", "unknown"));
        assert_eq!(refusal(200), None);
        assert_eq!((refusal(401).unwrap().0, refusal(403).unwrap().0, refusal(429).unwrap().0, refusal(500).unwrap().0, refusal(302).unwrap().0), (401, 403, 429, 502, 502));
        assert_eq!(plain("  see \u{202e}liam\u{0007}\n now ", 40), "see liam now");
        assert_eq!(plain(&"x".repeat(900), 500).len(), 500);
    }
}
