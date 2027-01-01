// ============================================================================
// acctx_core.rs — the rules of the Rust ACCOUNT doors (P7-AUTH AW-SIGNIN, sub-phases S2 and S3, 13 Dec 2026). std only; tested with `rustc --test`.
//
// His 13 Dec 03:30 word: T1 to T6 in one go. These doors replace the last sign-in endpoints of the old code (Lovable, Bun, server/routes/auth.ts):
//
//   BEFORE sign-in (public; signed with Ed25519 AND ML-DSA-65 over the browser's nonce, exact paths in ansign_core.rs):
//     auth.signup          create an account (identity vault, device gate, recovery inbox, hold for review)
//     auth.signup.appeal   ask for a review after a refused sign-up
//     auth.forgot          ask for a password reset link (always the same answer: nothing about any account is revealed)
//     auth.reset           set a new password with the link; every sign-in session of the account ends
//     auth.link.send       e-mail a sign-in link (always the same answer)
//     auth.link.verify     the link's token -> a real session
//   AFTER sign-in (area /rpc/me., WebTransport first with signed HTTP/3 as the fallback, four proofs):
//     me.password.change   current + new password; every OTHER sign-in session ends for real (SQL E233 session_end_others233)
//     me.profile.update    display name, photo
//     me.onboarding.complete
//     me.recovery.get / me.recovery.set   the recovery inbox (only a hint is ever shown)
//     me.address.claim     the @anexomail.com name of a business account
//
// Fixed on purpose against the old code (each is a loophole of the Lovable file):
//   * the reset token came from Math.random; here it is 32 bytes of the system random source;
//   * forgot-password answered differently for a known account (429, 500, "recovery"); here the answer is always the same;
//   * the sign-in link took its return address from the request body; here it is always this site's own callback;
//   * a password change only stamped rows; here the other devices are signed out for real and the change is a ledger line (SHA-256 AND SHA-512).
// ============================================================================

pub const PUBLIC_DOORS: &[&str] = &["auth.signup", "auth.signup.appeal", "auth.forgot", "auth.reset", "auth.link.send", "auth.link.verify"];
/// S4 (16 Dec 2026, his word: the social sign-in callback goes to Rule 52): one more door before sign-in, kept in its own list.
pub const PUBLIC_DOORS_S4: &[&str] = &["auth.oauth.callback"];
pub const ME_DOORS: &[&str] = &["me.password.change", "me.profile.update", "me.onboarding.complete", "me.recovery.get", "me.recovery.set", "me.address.claim"];
/// S5 TWO-ID (SQL E242, 15 Dec 2026): the second sign-in name of an account (a company address), read, added and removed by its owner (signed me. area).
pub const SIGNIN_NAME_DOORS: &[&str] = &["me.signin_names.list", "me.signin_names.add", "me.signin_names.remove"];

pub fn public_name(proc: &str) -> bool {
    PUBLIC_DOORS.contains(&proc) || PUBLIC_DOORS_S4.contains(&proc)
}

pub fn owns_name(proc: &str) -> bool {
    ME_DOORS.contains(&proc) || SIGNIN_NAME_DOORS.contains(&proc)
}

/// S5 TWO-ID: the HTTP status of a refused sign-in name change (the reason comes from SQL E242 as data; the words are E242's plain words).
pub fn signin_name_status(reason: &str) -> u16 {
    match reason {
        "too_many" => 429,
        "unknown_account" => 401,
        "not_found" => 404,
        "address_required" | "bad_address" | "anexomail_address" => 400,
        _ => 409,
    }
}

/// A sign-in name id as the Account page sends it back (a uuid in its text form).
pub fn signin_name_id_ok(id: &str) -> bool {
    let b = id.as_bytes();
    b.len() == 36 && b.iter().enumerate().all(|(i, c)| if matches!(i, 8 | 13 | 18 | 23) { *c == b'-' } else { c.is_ascii_hexdigit() })
}

/// The length rule of a NEW password (the same 6 to 15 characters as the old code; changing it is his product decision, finding A8).
pub fn new_password_ok(p: &str) -> bool {
    // his 1 Jan 2027 05:23 word: letters, numbers and a special character, all three
    let n = p.chars().count();
    (6..=15).contains(&n) && p.chars().any(|c| c.is_alphabetic()) && p.chars().any(|c| c.is_ascii_digit()) && p.chars().any(|c| !c.is_alphanumeric() && !c.is_whitespace() && !c.is_control())
}
pub const PASSWORD_RULE: &str = "Use 6 to 15 characters with letters, numbers and a special character like ! or $.";

/// A full e-mail address as the old code accepted it: something@something.something, no spaces, one line, at most 254 characters.
pub fn email_ok(e: &str) -> bool {
    if e.is_empty() || e.len() > 254 || e.chars().any(|c| c.is_whitespace() || c.is_control()) {
        return false;
    }
    let mut parts = e.splitn(2, '@');
    let (Some(local), Some(domain)) = (parts.next(), parts.next()) else { return false };
    if local.is_empty() || domain.contains('@') {
        return false;
    }
    match domain.rfind('.') {
        Some(i) => i > 0 && i + 1 < domain.len(),
        None => false,
    }
}

pub const RECOVERY_KINDS: &[&str] = &["gmail", "apple", "outlook", "other_email"];

pub fn recovery_kind_ok(k: &str) -> bool {
    RECOVERY_KINDS.contains(&k)
}

/// What a person sees of a recovery inbox: the first two characters and the domain. Never the whole address.
pub fn recovery_hint(email: &str) -> String {
    match email.split_once('@') {
        Some((local, domain)) if !local.is_empty() && !domain.is_empty() => format!("{}***@{}", local.chars().take(2).collect::<String>(), domain),
        _ => "***".to_string(),
    }
}

/// A name a person typed: trimmed, one line, no control characters, at most 120 characters. None when nothing is left.
pub fn clean_name(raw: &str) -> Option<String> {
    let t: String = raw.trim().chars().filter(|c| !c.is_control()).take(120).collect();
    let t = t.trim().to_string();
    if t.is_empty() { None } else { Some(t) }
}

/// A profile photo: an https link (at most 500 characters, no spaces) or a small inline jpg, png or webp (at most 180,000 characters).
pub fn avatar_ok(v: &str) -> bool {
    let https = v.len() <= 500 && v.len() > 8 && v[..8].eq_ignore_ascii_case("https://") && !v.chars().any(|c| c.is_whitespace() || c.is_control());
    let data = v.len() <= 180_000
        && ["data:image/jpeg;base64,", "data:image/jpg;base64,", "data:image/png;base64,", "data:image/webp;base64,"].iter().any(|p| v.starts_with(p))
        && v.bytes().skip_while(|b| *b != b',').skip(1).all(|b| b.is_ascii_alphanumeric() || matches!(b, b'+' | b'/' | b'='));
    https || data
}

/// The @anexomail.com name: 3 to 30 characters, a-z 0-9 . -, starting and ending with a letter or digit (the rule of the old identity check).
pub fn handle_ok(h: &str) -> bool {
    let b = h.as_bytes();
    let edge = |c: u8| c.is_ascii_lowercase() || c.is_ascii_digit();
    (3..=30).contains(&b.len()) && edge(b[0]) && edge(b[b.len() - 1]) && b.iter().all(|c| edge(*c) || matches!(c, b'.' | b'-'))
}

/// The weak "shape" signal from the four coarse values the page sends (each cut to 300 characters); None when all four are empty.
pub fn shape_from(ua: &str, tz: &str, screen: &str, lang: &str) -> Option<String> {
    let cut = |s: &str| s.chars().take(300).collect::<String>();
    let parts = [cut(ua), cut(tz), cut(screen), cut(lang)];
    if parts.iter().all(|p| p.is_empty()) { None } else { Some(parts.join("|")) }
}

/// A browser fingerprint group: a 64-hex digest or nothing (a broken client never blocks the other signals).
pub fn fp_canon(v: &str) -> Option<String> {
    let t = v.trim().to_ascii_lowercase();
    if t.len() == 64 && t.bytes().all(|b| b.is_ascii_hexdigit()) { Some(t) } else { None }
}

/// The text the browser's device key signs at sign-up (the same bytes as signupMessage in the old code).
pub fn device_message(email: &str, ts: i64) -> String {
    format!("anexomail/device-key/v1|{}|{}", email.trim().to_lowercase(), ts)
}
pub const PROOF_MAX_AGE_S: i64 = 300;

/// RFC 7638 canonical text of an EC P-256 public key (its SHA-256, base64url, is the key's thumbprint).
pub fn jwk_canon(x: &str, y: &str) -> String {
    format!("{{\"crv\":\"P-256\",\"kty\":\"EC\",\"x\":\"{x}\",\"y\":\"{y}\"}}")
}

/// A base64url field of the device key proof: 20 to 200 characters of the base64url alphabet.
pub fn b64url_field_ok(s: &str) -> bool {
    (20..=200).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_'))
}

/// base64url (no padding) -> bytes. None on any character outside the alphabet or an impossible length.
pub fn b64url_decode(s: &str) -> Option<Vec<u8>> {
    let val = |c: u8| -> Option<u32> {
        Some(match c {
            b'A'..=b'Z' => (c - b'A') as u32,
            b'a'..=b'z' => (c - b'a') as u32 + 26,
            b'0'..=b'9' => (c - b'0') as u32 + 52,
            b'-' => 62,
            b'_' => 63,
            _ => return None,
        })
    };
    let b = s.as_bytes();
    if b.len() % 4 == 1 {
        return None;
    }
    let mut out = Vec::with_capacity(b.len() * 3 / 4);
    for chunk in b.chunks(4) {
        let mut acc: u32 = 0;
        for c in chunk {
            acc = (acc << 6) | val(*c)?;
        }
        match chunk.len() {
            4 => out.extend_from_slice(&[(acc >> 16) as u8, (acc >> 8) as u8, acc as u8]),
            3 => out.extend_from_slice(&[(acc >> 10) as u8, (acc >> 2) as u8]),
            2 => out.push((acc >> 4) as u8),
            _ => return None,
        }
    }
    Some(out)
}

pub fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

/// A reset token as this engine issues it: exactly 64 lowercase hex characters. (The old code issued 64 hex too, so its links still work.)
pub fn reset_token_ok(t: &str) -> bool {
    t.len() == 64 && t.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// The token of a sign-in link: 1 to 512 visible characters.
/// auth.oauth.callback (his 16 Dec 2026 05:45 word: the social sign-in callback goes to Rule 52): the PKCE code the auth service hands back on
/// /auth/callback?code=... is a uuid; the code verifier (RFC 7636 section 4.1) is 43 to 128 characters of [A-Z a-z 0-9 - . _ ~]. Anything else is
/// refused before the auth service is asked. The old Bun route asked the auth service with NO verifier (it can never succeed server side); the twin
/// asks only when the browser sends its own verifier, otherwise it answers exactly what the old route answered in practice: verification failed.
pub fn pkce_code_ok(c: &str) -> bool {
    c.len() == 36 && c.bytes().enumerate().all(|(i, b)| if [8, 13, 18, 23].contains(&i) { b == b'-' } else { b.is_ascii_hexdigit() })
}
pub fn pkce_verifier_ok(v: &str) -> bool {
    (43..=128).contains(&v.len()) && v.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'-' | b'.' | b'_' | b'~'))
}

pub fn link_token_ok(t: &str) -> bool {
    !t.is_empty() && t.len() <= 512 && t.bytes().all(|b| b.is_ascii_graphic())
}

// ---- the sign-up decision (identity vault answer -> what the door does) ---------------------------------------------------------------------------------

#[derive(Debug, PartialEq)]
pub enum Gate {
    Allow,
    /// the account is created but a person decides; no session is handed out
    Hold,
    /// a throw-away recovery inbox: plain words, no appeal
    Disposable,
    Deny { appealable: bool },
    /// the vault is installed but could not be asked: sign-up waits (fail closed)
    Closed,
}

/// `answer` = Some((decision, reason, appealable)) when the database answered; `not_installed` = the vault SQL is not there (the guard stays out of the way).
pub fn gate(answer: Option<(&str, Option<&str>, bool)>, not_installed: bool) -> Gate {
    match answer {
        Some(("deny", Some("disposable_email"), _)) => Gate::Disposable,
        Some(("deny", _, appealable)) => Gate::Deny { appealable },
        Some(("hold", _, _)) => Gate::Hold,
        Some(_) => Gate::Allow,
        None if not_installed => Gate::Allow,
        None => Gate::Closed,
    }
}

/// A database error that means "this function is not installed" (PostgREST PGRST202, PostgreSQL 42883).
pub fn not_installed(code: &str, message: &str) -> bool {
    let m = message.to_lowercase();
    code == "PGRST202" || code == "42883" || m.contains("could not find the function") || m.contains("does not exist")
}

#[derive(Debug, PartialEq)]
pub enum SignupFail {
    Taken,
    WeakPassword,
    Pending,
    Busy,
    Refused,
}

/// What a failed answer of the auth service sign-up door means; its own words are never shown as they are.
pub fn classify_signup(status: u16, code: &str, message: &str) -> SignupFail {
    let m = message.to_lowercase();
    if code == "user_banned" || m.contains("user is banned") {
        return SignupFail::Pending;
    }
    if code == "user_already_exists" || code == "email_exists" || m.contains("already registered") || m.contains("already been registered") {
        return SignupFail::Taken;
    }
    if code == "weak_password" || m.contains("password should") || m.contains("weak password") {
        return SignupFail::WeakPassword;
    }
    if status == 0 || status == 429 || status >= 500 {
        return SignupFail::Busy;
    }
    SignupFail::Refused
}

pub const TAKEN_MESSAGE: &str = "That ANEXOMAIL name is already taken. Pick another name.";
pub const BUSY_MESSAGE: &str = "Sign-up is busy. Try again in a moment.";
pub const REFUSED_MESSAGE: &str = "We could not create this account. Check the details and try again.";
pub const PENDING_MESSAGE: &str = "Thanks — your account is created and waiting for a quick review. You'll be able to sign in once it is approved.";
pub const RECOVERY_NEEDED: &str = "Add a recovery email you can open (Gmail, iCloud/Apple, Outlook, or any inbox).";
pub const RECOVERY_SAME: &str = "Recovery must be a different inbox — not the same as this ANEXOMAIL login.";
pub const RECOVERY_SMS: &str = "Email recovery is live. SMS recovery is not — choose Gmail, Apple, Outlook or another email.";
pub const DISPOSABLE_MESSAGE: &str = "Please use a permanent email address for recovery — temporary inbox services are not accepted.";
pub const IDENTITY_BLOCKED: &str = "This identity cannot create a new account. If you think this is a mistake you can ask for a review.";
pub const IDENTITY_UNAVAILABLE: &str = "Sign-up is paused for a minute while we double-check our safety records. Please try again shortly.";
pub const RESET_INVALID: &str = "Reset link is invalid or expired.";
pub const CURRENT_WRONG: &str = "Current password is incorrect.";

// ---- the reset mail (plain text, local Postfix signs and delivers it) ---------------------------------------------------------------------------------------

const DAYS: [&str; 7] = ["Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed"];
const MONTHS: [&str; 12] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

/// Days since 1970-01-01 -> (year, month 1..12, day). Howard Hinnant's civil-from-days.
fn civil(days: i64) -> (i64, u32, u32) {
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z.rem_euclid(146_097);
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = (doy - (153 * mp + 2) / 5 + 1) as u32;
    let m = if mp < 10 { mp + 3 } else { mp - 9 } as u32;
    (yoe + era * 400 + if m <= 2 { 1 } else { 0 }, m, d)
}

/// RFC 5322 date in UTC, e.g. "Sun, 13 Dec 2026 03:30:00 +0000".
pub fn mail_date(epoch: i64) -> String {
    let days = epoch.div_euclid(86_400);
    let secs = epoch.rem_euclid(86_400);
    let (y, m, d) = civil(days);
    format!("{}, {:02} {} {} {:02}:{:02}:{:02} +0000", DAYS[days.rem_euclid(7) as usize], d, MONTHS[(m - 1) as usize], y, secs / 3600, (secs % 3600) / 60, secs % 60)
}

/// ISO time in UTC for a database column, e.g. "2026-12-13T03:30:00Z".
pub fn iso_utc(epoch: i64) -> String {
    let days = epoch.div_euclid(86_400);
    let secs = epoch.rem_euclid(86_400);
    let (y, m, d) = civil(days);
    format!("{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z", secs / 3600, (secs % 3600) / 60, secs % 60)
}

pub fn reset_mail_text(link: &str) -> String {
    format!("Use this link once in the next 15 minutes:\n{link}\n\nIf you did not ask for this, ignore the email.")
}
pub const RESET_SUBJECT: &str = "Reset your ANEXOMAIL password";
pub const MAIL_FROM: &str = "noreply@anexomail.com";

/// One plain-text message, CRLF lines, ASCII headers (the subject and names used here are ASCII). A header value never carries a line break.
pub fn build_mail(from: &str, from_name: &str, to: &str, subject: &str, text: &str, message_id: &str, epoch: i64) -> String {
    let one = |s: &str| s.chars().filter(|c| !c.is_control()).collect::<String>();
    let mut m = String::new();
    m.push_str(&format!("From: {} <{}>\r\n", one(from_name), one(from)));
    m.push_str(&format!("To: <{}>\r\n", one(to)));
    m.push_str(&format!("Subject: {}\r\n", one(subject)));
    m.push_str(&format!("Date: {}\r\n", mail_date(epoch)));
    m.push_str(&format!("Message-ID: <{}>\r\n", one(message_id)));
    m.push_str("MIME-Version: 1.0\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Transfer-Encoding: 8bit\r\nAuto-Submitted: auto-generated\r\n\r\n");
    for line in text.split('\n') {
        m.push_str(line.trim_end_matches('\r'));
        m.push_str("\r\n");
    }
    m
}

/// SMTP dot-stuffing: a line that begins with a dot gets a second one.
pub fn dot_stuff(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len() + 8);
    for (i, line) in raw.split("\r\n").enumerate() {
        if i > 0 {
            out.push_str("\r\n");
        }
        if line.starts_with('.') {
            out.push('.');
        }
        out.push_str(line);
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn signin_name_rules() {
        assert_eq!(signin_name_status("too_many"), 429);
        assert_eq!(signin_name_status("unknown_account"), 401);
        assert_eq!(signin_name_status("not_found"), 404);
        assert_eq!(signin_name_status("bad_address"), 400);
        for r in ["domain_not_verified", "package_not_business", "first_sign_in_needed", "taken", "class_mismatch", "already_has_one", "not_your_mailbox", "whatever"] {
            assert_eq!(signin_name_status(r), 409, "{r}");
        }
        assert!(signin_name_id_ok("0f8fad5b-d9cb-469f-a165-70867728950e"));
        for bad in ["", "0f8fad5b-d9cb-469f-a165-70867728950", "0f8fad5bd9cb469fa16570867728950e0000", "zf8fad5b-d9cb-469f-a165-70867728950e", "0f8fad5b-d9cb-469f-a165-70867728950e "] {
            assert!(!signin_name_id_ok(bad), "{bad}");
        }
        for p in ["me.signin_names.list", "me.signin_names.add", "me.signin_names.remove"] {
            assert!(owns_name(p) && !public_name(p));
        }
        assert!(!owns_name("me.signin_names") && !owns_name("me.signin_names.resolve"));
    }

    #[test]
    fn door_names_are_exact() {
        for p in PUBLIC_DOORS {
            assert!(public_name(p) && !owns_name(p));
        }
        for p in ME_DOORS {
            assert!(owns_name(p) && !public_name(p));
        }
        for p in ["auth.login", "auth.session", "auth.signup.", "me.", "me.password", "me.password.change2", "ME.PASSWORD.CHANGE", "auth.reset.x"] {
            assert!(!public_name(p) && !owns_name(p), "{p}");
        }
    }

    #[test]
    fn password_rule_counts_characters() {
        assert!(!new_password_ok("ab1!x") && new_password_ok("abc12!") && new_password_ok("abcdefghij1234!") && !new_password_ok("abcdefghij12345!"));
        for p in ["123456", "abcdef", "abc123", "abc!!!", "123!!!", "abc 123", "abc12\n"] { assert!(!new_password_ok(p), "{p:?} lacks one of the three"); }
        assert!(new_password_ok("پاسورڈ1!"), "characters, not bytes");
        assert!(!new_password_ok(""));
    }

    #[test]
    fn email_shape() {
        for ok in ["a@b.c", "first.last@gmail.com", "x@sub.domain.org"] {
            assert!(email_ok(ok), "{ok}");
        }
        for bad in ["", "a", "a@b", "@b.c", "a@.c", "a@b.", "a b@c.d", "a@b@c.d", "a@b.c\n", "a@b.c\r\nBcc: x@y.z"] {
            assert!(!email_ok(bad), "{bad:?}");
        }
        assert!(!email_ok(&format!("{}@b.c", "a".repeat(260))));
    }

    #[test]
    fn recovery_rules() {
        assert!(recovery_kind_ok("gmail") && recovery_kind_ok("other_email") && !recovery_kind_ok("phone") && !recovery_kind_ok(""));
        assert_eq!(recovery_hint("nauman@gmail.com"), "na***@gmail.com");
        assert_eq!(recovery_hint("a@b.c"), "a***@b.c");
        assert_eq!(recovery_hint("nothing"), "***");
        assert!(!recovery_hint("nauman@gmail.com").contains("nauman"));
    }

    #[test]
    fn names_and_photos() {
        assert_eq!(clean_name("  Nauman \u{0007}Sherwani  ").as_deref(), Some("Nauman Sherwani"));
        assert_eq!(clean_name(" \n\t "), None);
        assert_eq!(clean_name(&"x".repeat(500)).unwrap().len(), 120);
        assert!(avatar_ok("https://example.com/a.png") && avatar_ok("data:image/png;base64,AAAA") && avatar_ok("data:image/webp;base64,ab+/="));
        for bad in ["http://example.com/a.png", "javascript:alert(1)", "https://a b", "data:image/svg+xml;base64,AAAA", "data:text/html;base64,AAAA", "data:image/png;base64,<script>", ""] {
            assert!(!avatar_ok(bad), "{bad}");
        }
        assert!(!avatar_ok(&format!("https://{}", "a".repeat(600))));
    }

    #[test]
    fn handle_rule() {
        for ok in ["abc", "a.b", "nauman-sherwani", "a1b2c3", &"a".repeat(30)] {
            assert!(handle_ok(ok), "{ok}");
        }
        for bad in ["", "ab", ".ab", "ab.", "-abc", "Abc", "a_b", "a b", &"a".repeat(31), "abc@x"] {
            assert!(!handle_ok(bad), "{bad}");
        }
    }

    #[test]
    fn device_signals() {
        assert_eq!(shape_from("", "", "", ""), None);
        assert_eq!(shape_from("ua", "-300", "", "en").as_deref(), Some("ua|-300||en"));
        assert_eq!(fp_canon(&"A".repeat(64)).as_deref(), Some("a".repeat(64).as_str()));
        assert_eq!(fp_canon("abc"), None);
        assert_eq!(fp_canon(&"g".repeat(64)), None);
        assert_eq!(device_message(" Nauman@Anexomail.com ", 1800000000), "anexomail/device-key/v1|nauman@anexomail.com|1800000000");
        assert_eq!(jwk_canon("X", "Y"), "{\"crv\":\"P-256\",\"kty\":\"EC\",\"x\":\"X\",\"y\":\"Y\"}");
        assert!(b64url_field_ok(&"A".repeat(43)) && !b64url_field_ok("short") && !b64url_field_ok(&"A+".repeat(20)));
    }

    #[test]
    fn base64url_decodes() {
        assert_eq!(b64url_decode("aGVsbG8").unwrap(), b"hello");
        assert_eq!(b64url_decode("aGVsbG8h").unwrap(), b"hello!");
        assert_eq!(b64url_decode("aGk").unwrap(), b"hi");
        assert_eq!(b64url_decode("_-8").unwrap(), vec![0xff, 0xef]);
        assert!(b64url_decode("a").is_none() && b64url_decode("a+b/").is_none() && b64url_decode("aGk=").is_none());
        assert_eq!(hex(&[0, 255, 16]), "00ff10");
    }

    #[test]
    fn tokens() {
        assert!(reset_token_ok(&"a1".repeat(32)) && !reset_token_ok(&"A1".repeat(32)) && !reset_token_ok("abc") && !reset_token_ok(&"g".repeat(64)));
        assert!(link_token_ok("pkce_abc123") && !link_token_ok("") && !link_token_ok("a b") && !link_token_ok(&"a".repeat(513)));
        assert!(pkce_code_ok("3f2504e0-4f89-11d3-9a0c-0305e82c3301") && !pkce_code_ok("3f2504e0-4f89-11d3-9a0c-0305e82c330") && !pkce_code_ok("3f2504e0x4f89-11d3-9a0c-0305e82c3301") && !pkce_code_ok("zz2504e0-4f89-11d3-9a0c-0305e82c3301"));
        assert!(pkce_verifier_ok(&"a".repeat(43)) && pkce_verifier_ok(&"A-._~9".repeat(20)) && !pkce_verifier_ok(&"a".repeat(42)) && !pkce_verifier_ok(&"a".repeat(129)) && !pkce_verifier_ok(&format!("{}+", "a".repeat(43))));
    }

    #[test]
    fn the_sign_up_gate() {
        assert_eq!(gate(Some(("allow", None, true)), false), Gate::Allow);
        assert_eq!(gate(Some(("review", None, true)), false), Gate::Allow);
        assert_eq!(gate(Some(("hold", Some("gate"), true)), false), Gate::Hold);
        assert_eq!(gate(Some(("deny", Some("disposable_email"), true)), false), Gate::Disposable);
        assert_eq!(gate(Some(("deny", None, true)), false), Gate::Deny { appealable: true });
        assert_eq!(gate(Some(("deny", Some("ban"), false)), false), Gate::Deny { appealable: false });
        assert_eq!(gate(None, true), Gate::Allow, "vault SQL not installed: out of the way");
        assert_eq!(gate(None, false), Gate::Closed, "vault installed but silent: fail closed");
        assert!(not_installed("PGRST202", "") && not_installed("42883", "") && not_installed("", "Could not find the function public.x") && !not_installed("42501", "permission denied"));
    }

    #[test]
    fn sign_up_failures_are_plain_words() {
        assert_eq!(classify_signup(422, "user_already_exists", "User already registered"), SignupFail::Taken);
        assert_eq!(classify_signup(400, "", "User already registered"), SignupFail::Taken);
        assert_eq!(classify_signup(422, "weak_password", "Password should be at least 6 characters"), SignupFail::WeakPassword);
        assert_eq!(classify_signup(400, "user_banned", ""), SignupFail::Pending);
        assert_eq!(classify_signup(429, "", ""), SignupFail::Busy);
        assert_eq!(classify_signup(0, "", "transport"), SignupFail::Busy);
        assert_eq!(classify_signup(503, "", ""), SignupFail::Busy);
        assert_eq!(classify_signup(400, "validation_failed", "x"), SignupFail::Refused);
    }

    #[test]
    fn dates() {
        assert_eq!(mail_date(0), "Thu, 01 Jan 1970 00:00:00 +0000");
        assert_eq!(mail_date(1_797_114_600), "Sat, 12 Dec 2026 22:30:00 +0000");
        assert_eq!(iso_utc(1_797_114_600), "2026-12-12T22:30:00Z");
        assert_eq!(iso_utc(951_782_400), "2000-02-29T00:00:00Z", "leap day");
        assert_eq!(mail_date(951_782_400), "Tue, 29 Feb 2000 00:00:00 +0000");
    }

    #[test]
    fn the_reset_mail() {
        let m = build_mail(MAIL_FROM, "ANEXOMAIL", "x@y.z", RESET_SUBJECT, &reset_mail_text("https://anexomail.com/auth?mode=reset&recovery=abc"), "id@anexomail.com", 0);
        assert!(m.starts_with("From: ANEXOMAIL <noreply@anexomail.com>\r\nTo: <x@y.z>\r\nSubject: Reset your ANEXOMAIL password\r\n"));
        assert!(m.contains("\r\n\r\nUse this link once in the next 15 minutes:\r\nhttps://anexomail.com/auth?mode=reset&recovery=abc\r\n"));
        assert!(!m.contains("\n\n") && !m.replace("\r\n", "").contains('\n'), "only CRLF line ends");
        // a header can not be split by a crafted value
        let evil = build_mail(MAIL_FROM, "A", "x@y.z\r\nBcc: e@e.e", "S\r\nX: y", "t", "i", 0);
        assert!(!evil.contains("\r\nBcc:") && !evil.contains("\r\nX: y"));
        assert_eq!(dot_stuff("a\r\n.b\r\n..c\r\n"), "a\r\n..b\r\n...c\r\n");
    }
}
