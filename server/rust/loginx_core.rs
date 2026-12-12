// ============================================================================
// loginx_core.rs — the rules of the Rust sign-in doors (P7-AUTH AW-SIGNIN, sub-phase S1b, 13 Dec 2026). std only; tested on the server with `rustc --test`.
//
// Doors (loginx_glue.rs), both BEFORE sign-in (public: no session yet):
//   auth.login   { email, password }   -> the session answer of auth.session + token, refresh_token, expires_at
//   auth.refresh { refresh_token }     -> { token, refresh_token, expires_at }
// Their answers are signed with Ed25519 AND ML-DSA-65 over the browser's one-call nonce (exact doors in ansign_core.rs); there is no session key yet,
// so they carry no HMAC and no seal (T4 of docs/claude/AWAM-SIGNIN-S0-AUDIT-13DEC.md). The founder never signs in here (finding A4: no founder branch).
// ============================================================================

pub const ANEXOMAIL_DOMAIN: &str = "anexomail.com";

pub fn public_name(proc: &str) -> bool {
    matches!(proc, "auth.login" | "auth.refresh")
}

/// The awam sign-in name: whatever was typed, the part before @ (lower case, a-z 0-9 . _ -) at anexomail.com. Empty when nothing is left.
/// The same rule as anexomailIdentity in the old sign-in code, so a person signs in with the same words on both roads.
pub fn anexomail_identity(raw: &str) -> String {
    let t = raw.trim().to_lowercase();
    let before = match t.find('@') {
        Some(i) => &t[..i],
        None => t.as_str(),
    };
    let local: String = before.chars().filter(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, '.' | '_' | '-')).collect();
    if local.is_empty() || local.len() > 64 {
        String::new()
    } else {
        format!("{local}@{ANEXOMAIL_DOMAIN}")
    }
}

/// A password is present and not absurd (the length rule of a NEW password is his decision, S3; here only what was typed is passed on).
pub fn password_ok(p: &str) -> bool {
    !p.is_empty() && p.len() <= 1024
}

/// A refresh token as the auth service issues it: 1 to 512 visible characters, no spaces.
pub fn refresh_token_ok(t: &str) -> bool {
    !t.is_empty() && t.len() <= 512 && t.bytes().all(|b| b.is_ascii_graphic())
}

/// The caller's network address from the gateway headers (first x-forwarded-for, else x-real-ip). A local or malformed address is not kept.
pub fn client_ip(forwarded: Option<&str>, real: Option<&str>) -> Option<String> {
    let first = forwarded.and_then(|f| f.split(',').next()).map(str::trim).filter(|s| !s.is_empty());
    let raw = first.or(real.map(str::trim).filter(|s| !s.is_empty()))?;
    let ip = raw.strip_prefix("::ffff:").unwrap_or(raw);
    if ip.len() > 45 || ip == "127.0.0.1" || ip == "::1" || ip.eq_ignore_ascii_case("localhost") {
        return None;
    }
    if !ip.bytes().all(|b| b.is_ascii_hexdigit() || b == b'.' || b == b':') {
        return None;
    }
    Some(ip.to_string())
}

#[derive(Debug, PartialEq)]
pub enum AuthFail {
    /// wrong name or password, unconfirmed, unknown account: one plain sentence, nothing more (no hint which part was wrong)
    Credentials,
    /// a held or rejected sign-up (E70): the auth service says the account is banned
    Pending,
    /// the auth service is busy or down: try again
    Unavailable,
}

/// What a failed answer of the auth service token door means. `error_code` and `message` come from its JSON; never shown as they are.
pub fn classify(status: u16, error_code: &str, message: &str) -> AuthFail {
    let m = message.to_lowercase();
    if error_code == "user_banned" || m.contains("user is banned") || m.contains("user_banned") {
        return AuthFail::Pending;
    }
    if status == 429 || status >= 500 || status == 0 {
        return AuthFail::Unavailable;
    }
    AuthFail::Credentials
}

pub const CREDENTIALS_MESSAGE: &str = "That email and password did not match. Use your @anexomail.com address.";
pub const PENDING_MESSAGE: &str = "This account can't sign in right now. If you recently signed up, it may be waiting for review.";
pub const FOUNDER_MESSAGE: &str = "This account signs in at the founder portal.";
pub const TWO_STEP_MESSAGE: &str = "Two-step sign-in is no longer used on ANEXOMAIL. Contact support to sign in.";

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names() {
        assert!(public_name("auth.login") && public_name("auth.refresh"));
        for p in ["auth.session", "auth.loginx", "auth.Login", "auth.", "session.end"] {
            assert!(!public_name(p), "{p}");
        }
    }

    #[test]
    fn identity_equals_the_old_rule() {
        assert_eq!(anexomail_identity("  Pro.Buyer@AnexoMail.com "), "pro.buyer@anexomail.com");
        assert_eq!(anexomail_identity("pro.buyer"), "pro.buyer@anexomail.com");
        assert_eq!(anexomail_identity("someone@gmail.com"), "someone@anexomail.com");
        assert_eq!(anexomail_identity("a b+c!d@x"), "abcd@anexomail.com");
        assert_eq!(anexomail_identity("@anexomail.com"), "");
        assert_eq!(anexomail_identity("   "), "");
        assert_eq!(anexomail_identity(&"a".repeat(65)), "");
        assert_eq!(anexomail_identity("ünïcode"), "ncode@anexomail.com");
    }

    #[test]
    fn inputs() {
        assert!(password_ok("x") && !password_ok("") && !password_ok(&"x".repeat(1025)));
        assert!(refresh_token_ok("v1.abcDEF-_123") && !refresh_token_ok("") && !refresh_token_ok("a b") && !refresh_token_ok(&"a".repeat(513)) && !refresh_token_ok("a\u{7f}"));
    }

    #[test]
    fn addresses() {
        assert_eq!(client_ip(Some("203.0.113.9, 10.0.0.1"), None).as_deref(), Some("203.0.113.9"));
        assert_eq!(client_ip(None, Some("2001:db8::1")).as_deref(), Some("2001:db8::1"));
        assert_eq!(client_ip(Some("::ffff:198.51.100.7"), None).as_deref(), Some("198.51.100.7"));
        assert_eq!(client_ip(Some("127.0.0.1"), None), None);
        assert_eq!(client_ip(Some("<script>"), None), None);
        assert_eq!(client_ip(Some(""), Some("")), None);
        assert_eq!(client_ip(None, None), None);
    }

    #[test]
    fn failures_say_only_what_they_may() {
        assert_eq!(classify(400, "invalid_credentials", "Invalid login credentials"), AuthFail::Credentials);
        assert_eq!(classify(400, "email_not_confirmed", "Email not confirmed"), AuthFail::Credentials);
        assert_eq!(classify(400, "user_banned", "User is banned"), AuthFail::Pending);
        assert_eq!(classify(403, "", "user_banned until 2099"), AuthFail::Pending);
        assert_eq!(classify(429, "over_request_rate_limit", ""), AuthFail::Unavailable);
        assert_eq!(classify(503, "", ""), AuthFail::Unavailable);
        assert_eq!(classify(0, "", "transport"), AuthFail::Unavailable);
        assert!(!CREDENTIALS_MESSAGE.to_lowercase().contains("password is wrong"), "never says which part was wrong");
    }
}
