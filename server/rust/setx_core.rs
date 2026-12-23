// setx_core — Batch D: Settings (Time Machine) + Integrations + founder overviews, sirf HISAAB (std-only, serde_json nahi).
// Bun twins: server/routes/settings.ts, integrations.ts, security.ts (founder overview). I/O setx_glue.rs mein.
// Wave B1 (13 Dec 2026, SQL E234): the six Business settings doors (blastRadius, simulate, drift, scheduled, schedule, scheduleCancel) are Rust doors now;
// every write goes through one SQL door. Leo actions (ai_soon) stay out on purpose.

pub const PROCS: [&str; 33] = [
    "settings.list",
    "settings.explain",
    "settings.save",
    "settings.history",
    "settings.revert",
    // wave B1 (13 Dec 2026, SQL E234): the six Business doors that were Bun-only
    "settings.blastRadius",
    "settings.simulate",
    "settings.drift",
    "settings.scheduled",
    "settings.schedule",
    "settings.scheduleCancel",
    // 24 Dec 2026, SQL E270: the Business Max Settings Center (approved demo v4)
    "settings.center",
    "settings.centerSave",
    "settings.centerReset",
    "settings.privacyRecord",
    "settings.privacyTips",
    "settings.tipIgnore",
    "settings.clock",
    "settings.head",
    "settings.receipt",
    "founderSettings.overview",
    "integrations.providers",
    "integrations.connections",
    "integrations.connect",
    "integrations.disconnect",
    "integrations.migrations",
    "integrations.startMigration",
    "integrations.controlMigration",
    "integrations.delivery",
    "integrations.exports",
    "integrations.export",
    "founderIntegrations.overview",
    "founderSecurity.overview",
];

pub const SCOPES: [&str; 6] = ["personal", "workspace", "appearance", "notifications", "privacy", "ai"];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

pub fn founder_only(p: &str) -> bool {
    p.starts_with("founder")
}

pub fn scope_ok(s: &str) -> bool {
    SCOPES.contains(&s)
}

/// Setting key: 1..=120, sirf a-z A-Z 0-9 _ . : -
pub fn key_ok(k: &str) -> bool {
    !k.is_empty() && k.len() <= 120 && k.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '_' | '.' | ':' | '-'))
}

/// The new Business Max settings (SQL E270, scope max) are saved only through settings.centerSave, which asks a reason and checks the value's own rule.
pub fn center_only(k: &str) -> bool {
    k.starts_with("time.") || k.starts_with("notify.") || k.starts_with("privacy.strip_")
}

pub const HEAD_PATH: &str = "/settings/head";

/// The text of a signed head of one person's setting history: the same line the database builds (setting_head_text270).
pub fn head_text(size: i64, root: &str, last512: &str) -> String {
    format!("anexomail-setting-head-v1\n{size}\n{root}\n{last512}")
}

pub fn is_hex(s: &str, n: usize) -> bool {
    s.len() == n && s.chars().all(|c| c.is_ascii_digit() || ('a'..='f').contains(&c))
}

/// The changes the screen sends, before the database is asked: 1..=40, each {key, value: text or null}. None = refuse.
pub fn changes_count_ok(n: usize) -> bool {
    (1..=40).contains(&n)
}

/// uuid shakal (8-4-4-4-12 hex) — PostgREST ko galat id jane se pehle hi rok do.
pub fn uuid_ok(s: &str) -> bool {
    let p: Vec<&str> = s.split('-').collect();
    p.len() == 5
        && [8usize, 4, 4, 4, 12].iter().zip(p.iter()).all(|(n, x)| x.len() == *n && x.chars().all(|c| c.is_ascii_hexdigit()))
}

/// Provider id (gmail, outlook, imap ...): 1..=40, a-z 0-9 _ -
pub fn provider_ok(s: &str) -> bool {
    !s.is_empty() && s.len() <= 40 && s.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, '_' | '-'))
}

/// Account/target (email jaisa): trimmed, 3..=254, ek '@', koi space/control/quote/comma nahi.
pub fn email_ok(s: &str) -> bool {
    let t = s.trim();
    t.len() >= 3
        && t.len() <= 254
        && t.matches('@').count() == 1
        && !t.starts_with('@')
        && !t.ends_with('@')
        && t.chars().all(|c| c.is_ascii_graphic() && !matches!(c, '"' | ',' | '(' | ')' | '<' | '>' | '\\' | '*' | '&' | '#' | '%'))
}

/// Connection account (IMAP user/email): 1..=254, control character nahi (body JSON mein jata hai, URL mein nahi).
pub fn account_ok(s: &str) -> bool {
    let t = s.trim();
    !t.is_empty() && t.len() <= 254 && t.chars().all(|c| !c.is_control())
}

/// Hostname: 1..=253, a-z 0-9 . - (label 1..=63, '-' se shuru/khatam nahi).
pub fn host_ok(s: &str) -> bool {
    let t = s.trim();
    t.len() <= 253
        && !t.is_empty()
        && t.split('.').all(|l| {
            !l.is_empty() && l.len() <= 63 && !l.starts_with('-') && !l.ends_with('-') && l.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
        })
}

pub fn port_ok(p: i64) -> bool {
    (1..=65535).contains(&p)
}

pub fn export_scope_ok(s: &str) -> bool {
    matches!(s, "mail" | "calendar" | "contacts" | "everything")
}

pub fn export_format_ok(s: &str) -> bool {
    matches!(s, "mbox" | "eml" | "ics" | "csv" | "json")
}

/// Migration control: (nayi state, last_error saaf karna?, finished_at lagana?, last_error text)
pub fn control_action(a: &str) -> Option<(&'static str, bool, bool, Option<&'static str>)> {
    match a {
        "pause" => Some(("paused", false, false, None)),
        "resume" => Some(("queued", false, false, None)),
        "retry" => Some(("queued", true, false, None)),
        "cancel" => Some(("failed", false, true, Some("cancelled by user"))),
        _ => None,
    }
}

/// Drift: recommended None => None (score nahi). current = value ya default ya "null" (JS String(null) jaisa).
/// Barabar => aligned; warna recommended "true" thi aur user ne hataya => risky; baaqi loose.
pub fn drift_of(recommended: Option<&str>, default: Option<&str>, value: Option<&str>) -> Option<&'static str> {
    let rec = recommended?;
    let cur = value.or(default).unwrap_or("null");
    if cur == rec {
        Some("aligned")
    } else if rec == "true" {
        Some("risky")
    } else {
        Some("loose")
    }
}

/// (key, count) — count ghatte, phir key barhte; sirf pehle `n`.
pub fn top_keys(keys: &[String], n: usize) -> Vec<(String, usize)> {
    let mut m: Vec<(String, usize)> = Vec::new();
    for k in keys {
        match m.iter_mut().find(|(x, _)| x == k) {
            Some(e) => e.1 += 1,
            None => m.push((k.clone(), 1)),
        }
    }
    m.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    m.truncate(n);
    m
}

/// Epoch seconds => "YYYY-MM-DDTHH:MM:SSZ" (PostgREST gte filter ke liye; chrono crate nahi).
pub fn iso_utc(epoch: i64) -> String {
    let (days, secs) = (epoch.div_euclid(86400), epoch.rem_euclid(86400));
    let z = days + 719468;
    let era = z.div_euclid(146097);
    let doe = z.rem_euclid(146097);
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = if m <= 2 { y + 1 } else { y };
    format!("{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z", secs / 3600, (secs % 3600) / 60, secs % 60)
}

/// Wave B1 (SQL E234): the HTTP status of a refusal the SQL door answers as data. `write` = save and revert keep the 422 the Rust twin always used for an unknown setting.
pub fn door_status(error: &str, write: bool) -> u16 {
    match error {
        "unauthorized" => 401,
        "key_required" | "id_required" | "value_required" | "key_to_value_apply_at_required" | "bad_request" => 400,
        "unknown_setting" => {
            if write {
                422
            } else {
                404
            }
        }
        "not_scheduled" => 404,
        "too_many_scheduled" | "too_many_tries" => 429,
        "not_in_plan" | "owner_only" => 403,
        "not_signed_yet" => 409,
        _ => 422,
    }
}

/// Plain English for every refusal of the settings doors (no other language in a customer sentence).
pub fn door_words(error: &str) -> &'static str {
    match error {
        "unauthorized" => "Please sign in again.",
        "key_required" => "Choose a setting first.",
        "id_required" => "Choose a scheduled change first.",
        "value_required" => "A value is needed.",
        "key_to_value_apply_at_required" => "A setting, a value and a time are needed.",
        "unknown_setting" => "This setting does not exist.",
        "use_the_settings_center" => "Please change this on its own Settings page.",
        "not_signed_yet" => "The receipt is not ready yet. Please try again in a moment.",
        "toggle_needs_true_or_false" => "A switch takes only on or off.",
        "number_required" => "A number is needed.",
        "value_not_allowed" => "This value is not one of the allowed choices.",
        "value_too_long" => "This value is too long.",
        "bad_time" => "This is not a valid date and time.",
        "time_in_the_past" => "Choose a time in the future.",
        "time_too_far" => "Choose a time within one year.",
        "rollback_minutes_out_of_range" => "The automatic rollback can be between 5 minutes and 7 days.",
        "not_reversible" => "This change cannot be undone, so it cannot have an automatic rollback.",
        "too_many_scheduled" => "You already have 50 scheduled changes. Cancel one first.",
        "not_scheduled" => "This change is not waiting any more.",
        _ => "This change could not be made.",
    }
}

/// The rollback minutes of a schedule request given as text: empty = none, otherwise a whole number (the SQL door checks the range).
pub fn rollback_minutes_text(s: &str) -> Result<Option<i64>, ()> {
    let s = s.trim();
    if s.is_empty() {
        return Ok(None);
    }
    s.parse::<i64>().map(Some).map_err(|_| ())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names() {
        assert_eq!(PROCS.len(), 33);
        assert!(owns_name("settings.save"));
        assert!(owns_name("integrations.delivery"));
        assert!(owns_name("settings.drift"));
        assert!(owns_name("settings.simulate"));
        assert!(owns_name("settings.blastRadius") && owns_name("settings.scheduled") && owns_name("settings.schedule") && owns_name("settings.scheduleCancel"));
        assert!(!owns_name("integrations.leoActions"));
        assert!(founder_only("founderSettings.overview"));
        assert!(founder_only("founderSecurity.overview"));
        assert!(!founder_only("settings.list"));
    }
    #[test]
    fn wave_b1_door_rules() {
        assert_eq!(door_status("unknown_setting", true), 422);
        assert_eq!(door_status("unknown_setting", false), 404);
        assert_eq!(door_status("too_many_scheduled", false), 429);
        assert_eq!(door_status("time_in_the_past", false), 422);
        assert_eq!(door_status("unauthorized", false), 401);
        assert_eq!(door_status("id_required", false), 400);
        for e in ["unknown_setting", "bad_time", "time_in_the_past", "not_reversible", "too_many_scheduled", "not_scheduled", "anything_else"] {
            let w = door_words(e);
            assert!(w.is_ascii() && w.ends_with('.'), "plain English sentence for {e}");
        }
        assert_eq!(rollback_minutes_text(""), Ok(None));
        assert_eq!(rollback_minutes_text(" 45 "), Ok(Some(45)));
        assert!(rollback_minutes_text("soon").is_err());
        assert!(rollback_minutes_text("1.5").is_err());
    }
    #[test]
    fn scopes_and_keys() {
        assert!(scope_ok("privacy"));
        assert!(!scope_ok("admin"));
        assert!(!scope_ok(""));
        assert!(key_ok("notifications.digest:daily-1"));
        assert!(!key_ok(""));
        assert!(!key_ok("a b"));
        assert!(!key_ok("a&b=1"));
        assert!(!key_ok(&"k".repeat(121)));
    }
    #[test]
    fn ids() {
        assert!(uuid_ok("123e4567-e89b-12d3-a456-426614174000"));
        assert!(!uuid_ok("123e4567e89b12d3a456426614174000"));
        assert!(!uuid_ok("123e4567-e89b-12d3-a456-42661417400g"));
        assert!(!uuid_ok("1 or true"));
        assert!(provider_ok("imap"));
        assert!(provider_ok("google-oauth"));
        assert!(!provider_ok("Gmail"));
        assert!(!provider_ok(""));
    }
    #[test]
    fn emails_hosts_ports() {
        assert!(email_ok("ali@gmail.com"));
        assert!(email_ok(" ali@gmail.com "));
        assert!(!email_ok("ali"));
        assert!(!email_ok("a@b@c.com"));
        assert!(!email_ok("a b@c.com"));
        assert!(!email_ok("a,b@c.com"));
        assert!(!email_ok("x*@c.com"));
        assert!(account_ok("user name") && !account_ok("") && !account_ok("a\nb"));
        assert!(host_ok("imap.gmail.com"));
        assert!(!host_ok("-bad.com"));
        assert!(!host_ok("a..com"));
        assert!(!host_ok("a b.com"));
        assert!(!host_ok(""));
        assert!(port_ok(993));
        assert!(!port_ok(0));
        assert!(!port_ok(70000));
    }
    #[test]
    fn exports_and_control() {
        assert!(export_scope_ok("everything") && !export_scope_ok("all"));
        assert!(export_format_ok("mbox") && !export_format_ok("pdf"));
        assert_eq!(control_action("pause"), Some(("paused", false, false, None)));
        assert_eq!(control_action("resume"), Some(("queued", false, false, None)));
        assert_eq!(control_action("retry"), Some(("queued", true, false, None)));
        assert_eq!(control_action("cancel"), Some(("failed", false, true, Some("cancelled by user"))));
        assert_eq!(control_action("delete"), None);
    }
    #[test]
    fn drift() {
        assert_eq!(drift_of(None, Some("a"), Some("b")), None);
        assert_eq!(drift_of(Some("true"), Some("true"), None), Some("aligned"));
        assert_eq!(drift_of(Some("true"), None, Some("false")), Some("risky"));
        assert_eq!(drift_of(Some("daily"), None, Some("weekly")), Some("loose"));
        assert_eq!(drift_of(Some("null"), None, None), Some("aligned"));
        assert_eq!(drift_of(Some("x"), Some("x"), Some("y")), Some("loose"));
    }
    #[test]
    fn top() {
        let k: Vec<String> = ["b", "a", "b", "c", "a", "b"].iter().map(|s| s.to_string()).collect();
        assert_eq!(top_keys(&k, 2), vec![("b".to_string(), 3), ("a".to_string(), 2)]);
        let tie: Vec<String> = ["z", "y"].iter().map(|s| s.to_string()).collect();
        assert_eq!(top_keys(&tie, 8), vec![("y".to_string(), 1), ("z".to_string(), 1)]);
        assert!(top_keys(&[], 8).is_empty());
    }
    #[test]
    fn iso() {
        assert_eq!(iso_utc(0), "1970-01-01T00:00:00Z");
        assert_eq!(iso_utc(1_700_000_000), "2023-11-14T22:13:20Z");
        assert_eq!(iso_utc(951_782_400), "2000-02-29T00:00:00Z");
    }

    #[test]
    fn e270_center_rules() {
        for k in ["time.zone", "notify.focus", "privacy.strip_location"] {
            assert!(center_only(k) && key_ok(k));
        }
        for k in ["notifications.quiet_hours", "privacy.read_receipts", "personal.display_name", "timezone", "workspace.time."] {
            assert!(!center_only(k));
        }
        assert_eq!(head_text(3, "aa", "bb"), "anexomail-setting-head-v1\n3\naa\nbb");
        assert!(is_hex("0af", 3) && !is_hex("0AF", 3) && !is_hex("0a", 3));
        assert!(!changes_count_ok(0) && changes_count_ok(1) && changes_count_ok(40) && !changes_count_ok(41));
        assert_eq!(door_status("not_in_plan", true), 403);
        assert_eq!(door_status("too_many_tries", true), 429);
        for p in ["settings.center", "settings.centerSave", "settings.centerReset", "settings.privacyRecord", "settings.privacyTips", "settings.tipIgnore", "settings.clock", "settings.head", "settings.receipt"] {
            assert!(owns_name(p) && !founder_only(p));
        }
    }
}
