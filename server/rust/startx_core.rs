// startx_core: AW-SIGNUP-FLOW (his 31 Dec 2026 06:57 words: a price card goes to Create your workspace, then the checkout, then the sign up page, then a
// welcome mail from hello@anexomail.com). The pure rules, std only. The database half is SQL E295; the money half is E250 and the payment engine, untouched.

pub const PUBLIC: [&str; 7] = ["signup.plans", "signup.open", "signup.state", "signup.checkout", "signup.passkey.options", "signup.passkey.verify", "signup.forget"];
pub const JOIN: &str = "signup.join";
/// His first day after the sign-in (SQL E303): what he answered before the payment, and what still stands open in his own account.
pub const FIRST: &str = "signup.first";
/// Ten minutes: how often one network may do each step. Opening a checkout has the same small number as the older visitor door.
pub const WINDOW_MS: u64 = 600_000;
pub const OPEN_NET: usize = 20;
pub const READ_NET: usize = 240;
pub const KEY_NET: usize = 24;
pub const CHECKOUT_NET: usize = 5;
pub const CHECKOUT_ALL: usize = 300;
/// The checkout of a visitor lives two hours in the database; it is given again only while it has time left.
pub const KEEP_MS: u64 = 100 * 60_000;

/// The visitor's key: 32 random bytes of his own browser. It is never written anywhere here; the database gets two hashes of it.
pub fn key_ok(k: &str) -> bool {
    k.len() == 64 && k.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) && k.bytes().any(|b| b != k.as_bytes()[0])
}

/// What the database said, in words a person can use, with the status of the answer.
/// The country is asked before the payment, and a country the sign up refuses is refused here already.
pub fn country_ok(c: &str, blocked: &[&str]) -> Result<(), &'static str> {
    let c = c.trim().to_ascii_uppercase();
    if c.is_empty() { return Err("choose_a_country_from_the_list"); }
    if blocked.contains(&c.as_str()) { return Err("not_available_in_this_country"); }
    Ok(())
}
pub fn words(code: &str) -> (u16, &'static str) {
    match code {
        "this_plan_cannot_be_chosen" => (422, "This plan cannot be chosen right now. Please pick another one."),
        "please_agree" => (422, "Please read the terms and the privacy page and tick the box."),
        "policy_changed" => (409, "Our terms have a newer version. Load the page again, then tick the box."),
        "your_name_is_needed" => (422, "Please write your name."),
        "the_name_of_your_company_is_needed" => (422, "Please write the name of your company, between 2 and 80 letters."),
        "a_working_email_address_is_needed" => (422, "Please write an email address that works."),
        "an_address_you_can_read_today_is_needed" => (422, "Please write an address you can read today. Your new ANEXOMAIL address comes after the payment."),
        "choose_a_country_from_the_list" => (422, "Please choose your country from the list."),
        "not_available_in_this_country" => (403, "ANEXOMAIL is not available in this country yet. Nothing was charged."),
        "too_many_tries_please_wait" => (429, "This address has started several times. Please wait an hour and try again."),
        "this_step_is_over" => (409, "The payment for this workspace has already arrived. Please create your account."),
        "the_payment_is_not_here_yet" => (409, "The payment has not arrived yet."),
        "this_checkout_belongs_to_another_account" => (409, "This payment already belongs to another account."),
        "this_account_has_a_plan_already" => (409, "This account already has a plan, so the new payment was not added to it. Your payment is safe. Please write to resolved@anexomail.com."),
        "not_found" | "bad_key" => (410, "This visit is no longer known. Please choose your plan again."),
        "this_device_has_an_account" => (409, "This device already has an ANEXOMAIL account. Sign in with your passkey. Nothing was charged."),
        "finger_not_checked" | "user_not_verified" => (422, "Your device did not check your finger, your face or your PIN. Please try again."),
        "this_key_is_known" => (409, "This passkey already belongs to an ANEXOMAIL account. Please sign in with it."),
        "too_many_keys" => (429, "You made several passkeys already. Please go on to the payment."),
        "the_question_is_over" | "passkey_challenge_expired" => (409, "That took too long. Please press the button once more."),
        "a_payment_stands_here" => (409, "A payment already stands here, so nothing was removed."),
        "passkey_refused" => (422, "The passkey could not be checked. Please try again."),
        "this_is_not_a_domain" => (422, "That does not look like a domain. Please write it like yourcompany.com, or choose to add it later."),
        "this_is_a_public_mail_company" => (422, "That is a public mail service, not a domain of your own. Please write your company's domain, or choose to add it later."),
        "this_is_our_own_name" => (422, "That name is ours. Please write your company's own domain, or choose to add it later."),
        "too_many_changes" => (429, "Your last answer is kept. You can add the domain or change it later, after your account opens."),
        "this_is_an_example" => (422, "That is only an example. Please write your company's own domain, or choose to add it later."),
        "sign_in_first" => (401, "Please sign in first."),
        _ => (500, "This part is not available right now. Please try again in a few minutes."),
    }
}

/// The welcome mail: his name, his company, his plan, where to sign in, who to write to. Nothing is promised in it.
pub fn welcome(person: &str, company: &str, label: &str) -> (String, String) {
    let line = |s: &str, n: usize| s.chars().filter(|c| !c.is_control()).take(n).collect::<String>().trim().to_string();
    let (p, c, l) = (line(person, 80), line(company, 80), line(label, 40));
    let hello = if p.is_empty() { "Hello,".to_string() } else { format!("Hello {p},") };
    let place = if c.is_empty() { "Your ANEXOMAIL workspace is open.".to_string() } else { format!("The ANEXOMAIL workspace of {c} is open.") };
    let plan = if l.is_empty() { String::new() } else { format!(" Your plan is {l}.") };
    (
        "Welcome to ANEXOMAIL".to_string(),
        format!("{hello}\r\n\r\n{place}{plan}\r\n\r\nSign in here: https://anexomail.com/auth\r\n\r\nA good first hour:\r\n1. Connect your company domain, so mail comes from your own name.\r\n2. Invite your colleagues.\r\n3. Bring in your clients.\r\n\r\nIf something does not work, write to resolved@anexomail.com and a person will answer.\r\n\r\nANEXOMAIL\r\n"),
    )
}

/// The two mails of billing@ (his 1 Jan 2027 word: within a second after the payment): "paid" goes to the address he wrote, "active" to his recovery inbox and his new address.
pub fn billing_mail(kind: &str, person: &str, company: &str, plan: &str, mail: &str) -> (String, String) {
    let line = |s: &str, n: usize| s.chars().filter(|c| !c.is_control()).take(n).collect::<String>().trim().to_string();
    let (p, c, l, m) = (line(person, 80), line(company, 80), line(plan, 40), line(mail, 120));
    let hello = if p.is_empty() { "Hello,".to_string() } else { format!("Hello {p},") };
    let of = if c.is_empty() { String::new() } else { format!(" for {c}") };
    let end = "If something is wrong, write to resolved@anexomail.com and a person will answer.\r\n\r\nANEXOMAIL\r\n";
    if kind == "active" {
        (format!("Your {l} account is active"), format!("{hello}\r\n\r\nYour account is active: {l}{of}.\r\nYour address: {m}\r\n\r\nSign in with your passkey: https://anexomail.com/auth\r\n\r\n{end}"))
    } else {
        (format!("Your payment has arrived: {l} is activated"), format!("{hello}\r\n\r\nYour payment has arrived. {l} is activated{of}.\r\n\r\nOne step is left: choose your ANEXOMAIL address, in the same browser: https://anexomail.com/signup\r\n\r\nYour receipt comes in a mail of its own. {end}"))
    }
}

/// The two mails of a hold (SQL E299): to us while a new account waits for a person, and to the person when his hold ended and nobody had looked.
/// No name and no address of anybody stands in the mail to us; the list stands in the review page.
pub fn hold_mail(kind: &str, step: i64, left: i64, waiting: i64, reason: &str) -> (&'static str, String, String) {
    if kind == "review_yes" {
        return ("resolved@anexomail.com", "Your review was accepted".to_string(), "Hello,\r\n\r\nA person has read your request, and the block is lifted. You can create your account now: https://anexomail.com/plans\r\n\r\nANEXOMAIL\r\n".to_string());
    }
    if kind == "review_no" {
        let why: String = reason.chars().map(|c| if c.is_control() { ' ' } else { c }).take(1000).collect();
        return ("resolved@anexomail.com", "Your review: the decision".to_string(), format!("Hello,\r\n\r\nA person has read your request. The decision stays as it was.\r\n\r\nThe reason: {}\r\n\r\nIf you have something new to tell us, ask once more or answer this mail.\r\n\r\nANEXOMAIL\r\n", why.trim()));
    }
    if kind == "hold_waits" {
        let days = if left == 1 { "1 day is".to_string() } else { format!("{left} days are") };
        return (
            "security@anexomail.com",
            format!("A new account waits for a review since {step} days"),
            format!("An account on hold has waited {step} days for a person. {days} left before it closes by itself.\r\n\r\nAccounts waiting now: {waiting}\r\n\r\nANEXOMAIL\r\n"),
        );
    }
    (
        "resolved@anexomail.com",
        "Your ANEXOMAIL account was not opened".to_string(),
        "Hello,\r\n\r\nYour new ANEXOMAIL account was waiting for a review, and 30 days have passed without a decision. That was not your fault. The account stays locked until a person has looked at it.\r\n\r\nYou can ask for a review now:\r\n1. Open https://anexomail.com/auth and choose Recover my account.\r\n2. Write your ANEXOMAIL address and your password.\r\n3. Choose Ask for a review and write this address as your recovery address.\r\n\r\nOr answer this mail; a person reads it.\r\n\r\nANEXOMAIL\r\n".to_string(),
    )
}

#[cfg(test)]
mod tests {
    #[test]
    fn the_mails_of_a_hold_name_nobody_and_tell_the_way() {
        let (f, s, t) = super::hold_mail("hold_waits", 25, 5, 3, "");
        assert!(f == "security@anexomail.com" && s.contains("25 days") && t.contains("5 days are left") && t.contains("waiting now: 3") && !t.contains('@'));
        assert!(super::hold_mail("hold_waits", 29, 1, 1, "").2.contains("1 day is left"));
        let (f, _, t) = super::hold_mail("hold_closed", 1, 0, 0, "");
        assert!(super::hold_mail("review_no", 1, 0, 0, "twice\r\nBcc: x@y.example").2.contains("The reason: twice  Bcc: x@y.example\r\n"));
        assert!(f == "resolved@anexomail.com" && t.contains("Ask for a review") && t.contains("not your fault"));
    }

    use super::*;
    #[test]
    fn a_key_is_random_and_whole() {
        assert!(key_ok(&"0123456789abcdef".repeat(4)));
        for bad in ["", "abc", &"a".repeat(64), &"0123456789ABCDEF".repeat(4), &"0123456789abcdeg".repeat(4), &"0123456789abcdef".repeat(5)] { assert!(!key_ok(bad), "{bad}"); }
    }
    #[test]
    fn a_country_that_cannot_sign_up_cannot_pay() {
        let b = ["AF", "IL", "KP", "SY"];
        assert_eq!(country_ok("PK", &b), Ok(()));
        for c in ["KP", " kp ", "sy"] { assert_eq!(country_ok(c, &b), Err("not_available_in_this_country")); }
        for c in ["", "  "] { assert_eq!(country_ok(c, &b), Err("choose_a_country_from_the_list")); }
        assert_eq!(words("not_available_in_this_country").0, 403);
    }
    #[test]
    fn every_refusal_has_plain_words() {
        for c in ["this_plan_cannot_be_chosen", "your_name_is_needed", "not_found", "bad_key", "anything else", ""] {
            let (s, w) = words(c);
            assert!(s >= 400 && !w.contains('_') && w.ends_with('.'));
        }
        assert!(![404u16, 501, 502, 503].contains(&words("x").0), "never a status that sends the page to another road");
    }
    #[test]
    fn the_two_mails_of_billing() {
        let (s, t) = billing_mail("paid", "Al\r\nBcc: x@y.zz", "Roof Ltd", "Basic\r\nX: y", "");
        assert!(s == "Your payment has arrived: BasicX: y is activated" && t.contains("for Roof Ltd") && !t.contains("\nBcc") && !s.contains('\n'));
        let (s, t) = billing_mail("active", "", "", "Basic", "sara@anexomail.com");
        assert!(s == "Your Basic account is active" && t.contains("sara@anexomail.com") && t.contains("/auth") && t.starts_with("Hello,"));
    }
    #[test]
    fn nobody_writes_a_head_line_through_his_name() {
        let (s, t) = welcome("Al\r\nBcc: x@y.zz", "", "Business");
        assert_eq!(s, "Welcome to ANEXOMAIL");
        assert!(t.starts_with("Hello AlBcc: x@y.zz,\r\n") && t.contains("Your plan is Business.") && !t.contains("\nBcc"));
    }
}
