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
    matches!(proc, "auth.login" | "auth.refresh" | "auth.recovery.password" | "auth.recovery.link")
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

/// S5 TWO-ID (SQL E242, 15 Dec 2026): what was typed is a COMPANY address when it is a whole address on a domain that is not anexomail.com.
/// The same shape rule as sign_in_name_shape242: local a-z 0-9 . _ - (first and last a letter or digit, at most 64), a dotted domain of plain labels, at most 254 characters.
/// A bare name, an @anexomail.com address or anything malformed is NOT a company address (the old rule then decides).
pub fn company_address(raw: &str) -> Option<String> {
    let t = raw.trim().to_lowercase();
    if t.len() > 254 || t.matches('@').count() != 1 {
        return None;
    }
    let (local, domain) = t.split_once('@')?;
    let edge = |s: &str| s.chars().next().map(|c| c.is_ascii_lowercase() || c.is_ascii_digit()).unwrap_or(false) && s.chars().last().map(|c| c.is_ascii_lowercase() || c.is_ascii_digit()).unwrap_or(false);
    if local.is_empty() || local.len() > 64 || !edge(local) || !local.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, '.' | '_' | '-')) {
        return None;
    }
    let labels: Vec<&str> = domain.split('.').collect();
    if labels.len() < 2 || labels.iter().any(|l| l.is_empty() || l.len() > 63 || !edge(l) || !l.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '-')) {
        return None;
    }
    if domain == ANEXOMAIL_DOMAIN || domain.ends_with(&format!(".{ANEXOMAIL_DOMAIN}")) {
        return None;
    }
    Some(t)
}

/// What the sign-in doors do with the typed name (S5 TWO-ID).
#[derive(Debug, PartialEq, Eq)]
pub enum Identity {
    /// the account's own @anexomail.com address: go on
    Email(String),
    /// a company address that is not a living sign-in name: the same answer as a wrong password, nothing is told
    NoSuchName,
    /// nothing usable was typed
    Empty,
}

/// The answer of sign_in_name_resolve242 becomes an identity: only an @anexomail.com account address is accepted (an awam account has no other).
pub fn resolved_identity(answer: Option<&str>) -> Identity {
    match answer.map(|s| s.trim().to_lowercase()) {
        Some(e) if e.ends_with(&format!("@{ANEXOMAIL_DOMAIN}")) && anexomail_identity(&e) == e => Identity::Email(e),
        _ => Identity::NoSuchName,
    }
}

/// The old rule as an identity (a bare name or an @anexomail.com address).
pub fn plain_identity(raw: &str) -> Identity {
    let e = anexomail_identity(raw);
    if e.is_empty() { Identity::Empty } else { Identity::Email(e) }
}

/// A password is present and not absurd (the length rule of a NEW password is his decision, S3; here only what was typed is passed on).
pub fn password_ok(p: &str) -> bool {
    !p.is_empty() && p.len() <= 1024
}

/// A refresh token as the auth service issues it: 1 to 512 visible characters, no spaces.
pub fn refresh_token_ok(t: &str) -> bool {
    !t.is_empty() && t.len() <= 512 && t.bytes().all(|b| b.is_ascii_graphic())
}

/// The caller's network address from the gateway headers (the LAST x-forwarded-for entry, the one our own front wrote; an earlier one can be typed by the visitor; else x-real-ip). A local or malformed address is not kept.
pub fn client_ip(forwarded: Option<&str>, real: Option<&str>) -> Option<String> {
    let first = forwarded.and_then(|f| f.rsplit(',').next()).map(str::trim).filter(|s| !s.is_empty());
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

// E269 (his 24 Dec 2026 02:17 word, three Golden Rules): once a person has a passkey and has signed in once, the password opens only the recovery road.
pub const PASSKEY_ONLY_MESSAGE: &str = "This account signs in with its passkey. Lost your device? Use \"Recover my account\" with your password.";
pub const TOO_MANY_RECOVERIES_MESSAGE: &str = "This account was recovered too often today. Try again tomorrow, or write to resolved@anexomail.com.";
pub const RECOVERY_ALERT_SUBJECT: &str = "Security alert: your Anexomail account was recovered";

// E298 (his 1 Jan 2027 05:23 word): the password alone recovers nothing; a link goes to his recovery inbox and the two together open the account.
pub const LINK_OVER_MESSAGE: &str = "This link does not work any more. Write your password again and we send a new one.";
pub const OTHER_BROWSER_MESSAGE: &str = "You opened the link in another browser. Write your email and your password here as well.";
pub const TOO_MANY_LINKS_MESSAGE: &str = "We have sent several links already. Use the newest one, or try again in an hour.";
pub const RECOVER_SUBJECT: &str = "Recover your ANEXOMAIL account";
/// 32 random bytes in small hex letters: the form of a link and of the secret of the browser that asked.
pub fn hex64(t: &str) -> bool {
    t.len() == 64 && t.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}
pub fn recover_mail(link: &str, account: &str) -> String {
    format!("Hello,\r\n\r\nYour password was written correctly and somebody asked to recover {account}.\r\n\r\nIf this was you, open this link within 15 minutes, in the same browser:\r\n{link}\r\n\r\nYour account opens, your old passkeys stop working and you make a new one.\r\n\r\nIf this was not you, do not open the link. Your account stays closed. Sign in with your passkey and change your password, or write to resolved@anexomail.com.\r\n\r\nANEXOMAIL\r\n")
}

/// The sign-in mode answered by SQL E269 signin_mode269. Only the exact word passkey_only locks the password; anything else (unknown, missing) keeps the old way.
pub fn passkey_only(mode: Option<&str>) -> bool {
    mode == Some("passkey_only")
}

/// The same closed list of recovery roads as SQL recovery_road_ok269.
pub fn recovery_road_ok(road: &str) -> bool {
    matches!(road, "password" | "link" | "oauth" | "reset" | "code")
}

/// The plain mail that tells the person about a recovery (no backend word). The signed alert text is attached below the sentences.
pub fn recovery_alert_mail(road: &str, cooldown_until: &str, alert_text: &str, key_id: Option<&str>, sha256: &str) -> String {
    let how = match road {
        "password" => "with your password on the recovery form",
        "link" => "with a sign-in link",
        "oauth" => "with a social sign-in",
        "reset" => "with a password reset link",
        _ => "with a recovery code",
    };
    let mut t = String::new();
    t.push_str("Your Anexomail account was just recovered ");
    t.push_str(how);
    t.push_str(".\r\n\r\nWhat happened, for your safety:\r\n");
    t.push_str("- Every other device was signed out.\r\n- Your old passkeys were removed. Add a new passkey on this device now.\r\n");
    t.push_str("- Company settings, keys, roles and recovery codes are paused until ");
    t.push_str(cooldown_until);
    t.push_str(" (UTC).\r\n\r\nIf this was not you, write to resolved@anexomail.com at once.\r\n\r\n-- Signed record --\r\n");
    t.push_str(&alert_text.replace('\n', "\r\n"));
    t.push_str("\r\nsha256 ");
    t.push_str(sha256);
    if let Some(k) = key_id {
        t.push_str("\r\nsigned by key ");
        t.push_str(k);
        t.push_str(" (Ed25519 and ML-DSA-65)");
    }
    t.push_str("\r\n");
    t
}

#[cfg(test)]
mod tests {

    #[test]
    fn e269_rules() {
        assert!(public_name("auth.recovery.link") && hex64(&"0a".repeat(32)) && !hex64(&"0A".repeat(32)) && !hex64("0a") && !hex64(&"0g".repeat(32)));
        let m = recover_mail("https://x/auth?mode=recover#link=1", "a@anexomail.com");
        assert!(m.contains("#link=1") && m.contains("15 minutes") && !m.contains('_'));
        assert!(public_name("auth.recovery.password") && !public_name("auth.recovery.passwordx"));
        assert!(passkey_only(Some("passkey_only")) && !passkey_only(Some("password_ok")) && !passkey_only(Some("exempt")) && !passkey_only(None));
        for r in ["password", "link", "oauth", "reset", "code"] { assert!(recovery_road_ok(r)); }
        assert!(!recovery_road_ok("normal") && !recovery_road_ok(""));
        let m = recovery_alert_mail("password", "2026-12-25 03:00", "anexo-recovery-alert-v1\nroad password", Some("0123456789abcdef"), "ab12");
        assert!(m.contains("recovery form") && m.contains("signed out") && m.contains("2026-12-25 03:00") && m.contains("road password") && m.contains("ML-DSA-65"));
        assert!(!m.contains('@') || m.contains("resolved@anexomail.com"));
        assert!(!m.to_lowercase().contains("sql") && !m.contains("E269"));
    }

    use super::*;

    #[test]
    fn company_address_shape_equals_the_sql_rule() {
        assert_eq!(company_address("  Ali@Example.COM "), Some("ali@example.com".into()));
        assert_eq!(company_address("a.b-c_d@mail.example.co.uk"), Some("a.b-c_d@mail.example.co.uk".into()));
        for bad in ["ali", "ali@anexomail.com", "ali@mail.anexomail.com", "a@b@c.com", "-ali@example.com", "ali-@example.com", "ali@localhost", "ali@-x.com", "ali@x-.com", "a li@example.com",
                    "ali@exa_mple.com", "@example.com", "ali@", "", "ali@example..com", "ünï@example.com"] {
            assert_eq!(company_address(bad), None, "{bad}");
        }
        assert_eq!(company_address(&format!("{}@example.com", "a".repeat(65))), None);
        assert_eq!(company_address(&format!("a@{}.com", "b".repeat(64))), None);
        assert_eq!(company_address(&format!("{}@{}.{}.{}.{}.com", "a".repeat(60), "b".repeat(60), "c".repeat(60), "d".repeat(60), "e".repeat(10))), None);
    }

    #[test]
    fn identity_rules() {
        assert_eq!(resolved_identity(Some("Ali@AnexoMail.com")), Identity::Email("ali@anexomail.com".into()));
        assert_eq!(resolved_identity(Some("someone@gmail.com")), Identity::NoSuchName);
        assert_eq!(resolved_identity(Some("")), Identity::NoSuchName);
        assert_eq!(resolved_identity(None), Identity::NoSuchName);
        assert_eq!(plain_identity("pro.buyer"), Identity::Email("pro.buyer@anexomail.com".into()));
        assert_eq!(plain_identity("   "), Identity::Empty);
    }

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
        assert_eq!(client_ip(Some("6.6.6.6, 203.0.113.9"), None).as_deref(), Some("203.0.113.9"));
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
