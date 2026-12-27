//! orgx_core — the RULES of the Organisation area (P7 AW-MIGRATE, 11 Dec 2026). Std only, no I/O, so the installer can unit-test it on the server before anything is changed.
//!
//! Spec = the frozen Lovable file (lovable-gold/awam/server/routes/org.ts + server/lib/org-authz.ts). Every rule below equals the Bun rule, except where a line says FIXED:
//!   * FIXED: the policy simulator looked a policy up by id only (any organisation's policy); the Rust twin always scopes it to the caller's organisation.
//!   * FIXED: break-glass allowed any number of active grants for one person; the SQL door (E224) refuses a second active grant.
//!   * FIXED: the old "no membership: show the first organisation" fallback is NOT carried over (it was founder-only in Bun; the founder god view is founder code and never lives here).
//! The I/O half is orgx_glue.rs. The audit-chain hash rule lives in SQL (phase64 org_chain_hash); Rust adds the RFC 9162 Merkle root through merkle_core.rs in the glue.

/// The five roles, highest first.
pub const ROLES: [&str; 5] = ["owner", "admin", "manager", "member", "viewer"];

/// Capability -> roles that may use it (same table as CAP_ROLES in org-authz.ts).
pub const CAP_ROLES: [(&str, &[&str]); 6] = [
    ("org.members.revoke", &["owner", "admin"]),
    ("org.policies.write", &["owner", "admin"]),
    ("org.sessions.kill", &["owner", "admin"]),
    ("org.break_glass", &["owner", "admin"]),
    ("org.audit.read", &["owner", "admin"]),
    ("org.export", &["owner"]),
];

/// The table the Roles page shows (key, label, roles) — CAPS in org.ts, word for word.
pub const CAPS: [(&str, &str, &[&str]); 10] = [
    ("mail.read.own", "Read own mail", &["owner", "admin", "manager", "member", "viewer"]),
    ("mail.send", "Send mail", &["owner", "admin", "manager", "member"]),
    ("mail.shared.assign", "Assign shared inbox", &["owner", "admin", "manager"]),
    ("org.members.invite", "Invite members", &["owner", "admin"]),
    ("org.members.revoke", "Revoke members", &["owner", "admin"]),
    ("org.policies.write", "Change policies", &["owner", "admin"]),
    ("org.audit.read", "Read audit ledger", &["owner", "admin"]),
    ("org.billing", "Billing & seats", &["owner"]),
    ("org.domain", "Domain & DNS proof", &["owner"]),
    ("org.export", "Export all data", &["owner"]),
];

/// (role, label, description) for the Roles page.
pub const ROLE_CARDS: [(&str, &str, &str); 5] = [
    ("owner", "Owner", "Domain, billing, kill switch."),
    ("admin", "Admin", "Members, policies, audit."),
    ("manager", "Manager", "Department + shared inbox."),
    ("member", "Member", "Own mail, send, collaborate."),
    ("viewer", "Viewer", "Read-only access."),
];

pub fn norm_role(r: &str) -> Option<&'static str> {
    let v = r.trim().to_ascii_lowercase();
    ROLES.iter().copied().find(|x| *x == v)
}

/// A role string from a row: unknown or empty = "member" (same as `normaliseRole(row.role) ?? "member"`).
pub fn role_or_member(r: &str) -> &'static str {
    norm_role(r).unwrap_or("member")
}

pub fn can(role: &str, cap: &str) -> bool {
    CAP_ROLES.iter().any(|(c, rs)| *c == cap && rs.iter().any(|x| *x == role))
}

pub fn needs(cap: &str) -> Vec<&'static str> {
    CAP_ROLES.iter().find(|(c, _)| *c == cap).map(|(_, rs)| rs.to_vec()).unwrap_or_default()
}

/// Who may revoke whom (org-authz.ts revokeVerdict, no founder): nobody revokes themselves or the owner; only an owner revokes an admin.
pub fn revoke_verdict(actor_role: &str, actor: &str, target_role: Option<&str>, target: &str) -> &'static str {
    let tr = match target_role {
        None => return "not_a_member",
        Some(t) => t,
    };
    if actor == target {
        return "self";
    }
    if !can(actor_role, "org.members.revoke") {
        return "forbidden";
    }
    if tr == "owner" {
        return "owner_protected";
    }
    if tr == "admin" && actor_role != "owner" {
        return "admin_needs_owner";
    }
    "ok"
}

/// HTTP status of a door error (the codes of the SQL doors and of the checks before them).
pub fn error_status(code: &str) -> u16 {
    match code {
        "not_a_member" | "policy_not_found" | "session_not_found" | "grant_not_found" | "entry_not_found" => 404,
        "self" | "user_id_required" | "policy_id_required" | "session_id_required" | "reason_too_short" | "bad_input" | "bad_scope" | "bad_seq" | "bad_size" => 400,
        "forbidden" => 403,
        "owner_protected" | "admin_needs_owner" | "grant_already_active" | "grant_not_active" | "no_active_grant" => 409,
        "org_writes_disabled" => 423,
        "revoke_burst" | "export_burst" => 429,
        // ORG-S3 (12 Dec 2026): the export doors of SQL E231
        "bad_format" => 400,
        "export_not_found" => 404,
        "nothing_to_export" | "export_changed" | "too_many_lines" => 409,
        "expired" => 410,
        _ => 500,
    }
}

pub fn is_uuid(s: &str) -> bool {
    let b = s.as_bytes();
    if b.len() != 36 {
        return false;
    }
    b.iter().enumerate().all(|(i, c)| match i {
        8 | 13 | 18 | 23 => *c == b'-',
        _ => c.is_ascii_hexdigit(),
    })
}

/// Percent-encode a value for a PostgREST filter.
pub fn pct(v: &str) -> String {
    let mut o = String::with_capacity(v.len() + 8);
    for b in v.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'.' | b'_' | b'~' | b'@') {
            o.push(b as char);
        } else {
            o.push_str(&format!("%{:02X}", b));
        }
    }
    o
}

/// JavaScript Math.round: halves go UP (also for negatives toward +infinity).
pub fn js_round(x: f64) -> i64 {
    (x + 0.5).floor() as i64
}

/// Overview security score: passkey share x 55 (was a second-factor share, which awam never offers; closed 27 Dec 2026) + DNS (30 green, 5 not green, 15 unknown) + 15 when no open risk. None when nobody is active.
pub fn overview_score(active: usize, passkey_on: usize, dns_green: Option<bool>, open_risks: usize) -> Option<i64> {
    if active == 0 {
        return None;
    }
    // BASE-15 (his 13 Dec 2026 word: a company where nothing was measured shows ZERO, never a made-up 30): a domain nobody measured earns
    // nothing (the old formula gave 15), and "no open risks" earns nothing until something real has been measured.
    if passkey_on == 0 && dns_green.is_none() {
        return Some(0);
    }
    let dns = match dns_green {
        Some(true) => 30.0,
        Some(false) => 5.0,
        None => 0.0,
    };
    let risk = if open_risks > 0 { 0.0 } else { 15.0 };
    Some(js_round((passkey_on as f64 / active as f64) * 55.0 + dns + risk))
}

/// Days since an admin power was last used; 9999 = never.
pub fn days_unused(last_used_epoch: Option<i64>, now: i64) -> i64 {
    match last_used_epoch {
        None => 9999,
        Some(t) => ((now - t) as f64 / 86400.0).floor() as i64,
    }
}

pub fn is_radar_role(role: &str) -> bool {
    role == "admin" || role == "manager"
}

pub fn radar_recommendation(role: &str, days: i64) -> String {
    if days >= 30 {
        let when = if days == 9999 { "ever".to_string() } else { format!("{}d", days) };
        format!("Downgrade to member \u{2014} {} powers unused {}.", role, when)
    } else {
        "Keep \u{2014} actively used.".to_string()
    }
}

/// Which members/sessions a policy simulation counts.
#[derive(Debug, PartialEq, Clone, Copy)]
pub enum SimKind {
    NoPasskey, // kind "device": members without a passkey (awam has no second factor)
    Country,  // kind "access": sessions outside the allowed country
    Viewers,  // kind "sending": viewers cannot send
    Nothing,  // every other kind
}

pub fn sim_kind(kind: &str) -> SimKind {
    match kind {
        "device" => SimKind::NoPasskey,
        "access" => SimKind::Country,
        "sending" => SimKind::Viewers,
        _ => SimKind::Nothing,
    }
}

/// `country && country !== (allowed ?? "PK")`
pub fn country_blocked(session_country: &str, allowed: &str) -> bool {
    let allowed = if allowed.is_empty() { "PK" } else { allowed };
    !session_country.is_empty() && session_country != allowed
}

/// Graph: how central a person is (0..100) and whether that is a bottleneck (80 and up).
pub fn centrality(weight: f64, max: f64) -> Option<i64> {
    if weight > 0.0 {
        Some(js_round(weight / max * 100.0))
    } else {
        None
    }
}

pub fn bottleneck(c: Option<i64>) -> bool {
    c.unwrap_or(0) >= 80
}

/// `Math.max(1, Math.min(180, Number(x) || 30))`
pub fn clamp_days(raw: i64) -> i64 {
    let v = if raw == 0 { 30 } else { raw };
    v.clamp(1, 180)
}

/// `Math.max(5, Math.min(240, Number(x) || 30))`
pub fn clamp_minutes(raw: i64) -> i64 {
    let v = if raw == 0 { 30 } else { raw };
    v.clamp(5, 240)
}

/// "revoked" stays revoked; otherwise expired once the end time has passed.
pub fn grant_state(state: &str, expires_epoch: Option<i64>, now: i64) -> &'static str {
    if state == "revoked" {
        return "revoked";
    }
    match expires_epoch {
        Some(e) if e < now => "expired",
        _ => "active",
    }
}

fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = y - era * 400;
    let doy = (153 * (if m > 2 { m - 3 } else { m + 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146097 + doe - 719468
}

fn civil_from_days(z: i64) -> (i64, i64, i64) {
    let z = z + 719468;
    let era = if z >= 0 { z } else { z - 146096 } / 146097;
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    (if m <= 2 { y + 1 } else { y }, m, d)
}

/// "2026-12-11T10:00:00.123456+00:00" / "...Z" / "2026-12-11 10:00:00+05:00" -> epoch seconds. Anything else = None.
pub fn parse_iso_epoch(s: &str) -> Option<i64> {
    let b = s.trim().as_bytes();
    if b.len() < 19 {
        return None;
    }
    let num = |a: usize, z: usize| -> Option<i64> {
        let t = std::str::from_utf8(b.get(a..z)?).ok()?;
        if t.bytes().all(|c| c.is_ascii_digit()) { t.parse::<i64>().ok() } else { None }
    };
    if b[4] != b'-' || b[7] != b'-' || !(b[10] == b'T' || b[10] == b' ') || b[13] != b':' || b[16] != b':' {
        return None;
    }
    let (y, mo, d, h, mi, se) = (num(0, 4)?, num(5, 7)?, num(8, 10)?, num(11, 13)?, num(14, 16)?, num(17, 19)?);
    if !(1..=12).contains(&mo) || !(1..=31).contains(&d) || h > 23 || mi > 59 || se > 60 {
        return None;
    }
    let mut i = 19;
    if i < b.len() && b[i] == b'.' {
        i += 1;
        while i < b.len() && b[i].is_ascii_digit() {
            i += 1;
        }
    }
    let mut off = 0i64;
    if i < b.len() {
        match b[i] {
            b'Z' | b'z' => {}
            b'+' | b'-' => {
                let sign = if b[i] == b'-' { -1 } else { 1 };
                let oh = num(i + 1, i + 3)?;
                let om = if b.get(i + 3) == Some(&b':') { num(i + 4, i + 6)? } else { num(i + 3, i + 5).unwrap_or(0) };
                off = sign * (oh * 3600 + om * 60);
            }
            _ => return None,
        }
    }
    Some(days_from_civil(y, mo, d) * 86400 + h * 3600 + mi * 60 + se - off)
}

/// Epoch milliseconds -> "2026-12-11T10:00:00.123Z" (what JavaScript toISOString prints).
pub fn iso_utc_ms(ms: i64) -> String {
    let secs = ms.div_euclid(1000);
    let milli = ms.rem_euclid(1000);
    let days = secs.div_euclid(86400);
    let rem = secs.rem_euclid(86400);
    let (y, m, d) = civil_from_days(days);
    format!("{:04}-{:02}-{:02}T{:02}:{:02}:{:02}.{:03}Z", y, m, d, rem / 3600, (rem % 3600) / 60, rem % 60, milli)
}

/// `Number(v)` for a JSON value that may be a number or a numeric string; anything else = 0.
pub fn num_of(v: Option<&str>) -> i64 {
    v.and_then(|t| t.trim().parse::<f64>().ok()).map(|f| f as i64).unwrap_or(0)
}

/* ------------------------------------------------------------------ ORG-S3 export (12 Dec 2026) */

/// The two formats of an export (a closed list; the SQL door checks it again).
pub fn export_format_ok(f: &str) -> bool {
    f == "csv" || f == "json"
}

/// The columns of the CSV export, in the words of the ledger screen.
pub const EXPORT_COLUMNS: [&str; 9] = ["Line", "Time (UTC)", "Person", "Action", "Target", "Network address", "Result", "Kind", "Hash"];

/// One CSV cell. Every cell is quoted and a quote is doubled, so a comma, a quote or a line break can never move a value into another column.
/// CSV INJECTION: a cell that begins with = + - @ or a tab or a carriage return can be run as a formula by a spreadsheet, so it gets a leading apostrophe (the OWASP rule).
/// A character that is not text (NUL and the other control characters except tab, line feed and carriage return) is dropped.
pub fn csv_cell(s: &str) -> String {
    let clean: String = s.chars().filter(|c| !c.is_control() || matches!(c, '\t' | '\n' | '\r')).collect();
    let danger = matches!(clean.chars().next(), Some('=' | '+' | '-' | '@' | '\t' | '\r'));
    let mut t = String::with_capacity(clean.len() + 3);
    if danger {
        t.push('\'');
    }
    t.push_str(&clean);
    format!("\"{}\"", t.replace('"', "\"\""))
}

/// One CSV line (no line end).
pub fn csv_line(cells: &[&str]) -> String {
    cells.iter().map(|c| csv_cell(c)).collect::<Vec<_>>().join(",")
}

/// The file name of an export: only the first eight characters of its id (a uuid, checked) and a closed extension.
pub fn export_filename(format: &str, id: &str) -> Option<String> {
    if !export_format_ok(format) || !is_uuid(id) {
        return None;
    }
    Some(format!("anexomail-ledger-{}.{}", &id[..8].to_ascii_lowercase(), format))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roles_and_caps_follow_the_bun_table() {
        assert_eq!(norm_role(" Admin "), Some("admin"));
        assert_eq!(norm_role("root"), None);
        assert_eq!(role_or_member(""), "member");
        assert_eq!(role_or_member("Owner"), "owner");
        assert!(can("owner", "org.export") && !can("admin", "org.export"));
        assert!(can("admin", "org.break_glass") && !can("manager", "org.break_glass"));
        assert!(!can("viewer", "org.audit.read") && can("admin", "org.audit.read"));
        assert!(!can("owner", "no.such.cap"));
        assert_eq!(needs("org.policies.write"), vec!["owner", "admin"]);
    }

    #[test]
    fn revoke_rules_equal_org_authz() {
        assert_eq!(revoke_verdict("admin", "a", None, "b"), "not_a_member");
        assert_eq!(revoke_verdict("admin", "a", Some("member"), "a"), "self");
        assert_eq!(revoke_verdict("member", "a", Some("viewer"), "b"), "forbidden");
        assert_eq!(revoke_verdict("admin", "a", Some("owner"), "b"), "owner_protected");
        assert_eq!(revoke_verdict("admin", "a", Some("admin"), "b"), "admin_needs_owner");
        assert_eq!(revoke_verdict("owner", "a", Some("admin"), "b"), "ok");
        assert_eq!(revoke_verdict("admin", "a", Some("manager"), "b"), "ok");
        // an owner never revokes the owner either
        assert_eq!(revoke_verdict("owner", "a", Some("owner"), "b"), "owner_protected");
    }

    #[test]
    fn error_codes_map_to_the_bun_status() {
        for (c, s) in [("not_a_member", 404), ("self", 400), ("forbidden", 403), ("owner_protected", 409), ("admin_needs_owner", 409),
                       ("org_writes_disabled", 423), ("policy_not_found", 404), ("session_not_found", 404), ("reason_too_short", 400), ("grant_already_active", 409),
                       ("revoke_burst", 429), ("entry_not_found", 404), ("bad_seq", 400), ("bad_size", 400), ("grant_not_found", 404), ("grant_not_active", 409), ("no_active_grant", 409), ("bad_scope", 400), ("whatever", 500)] {
            assert_eq!(error_status(c), s, "{c}");
        }
    }

    #[test]
    fn overview_score_matches_the_formula() {
        assert_eq!(overview_score(0, 0, None, 0), None);
        assert_eq!(overview_score(4, 4, Some(true), 0), Some(100));
        assert_eq!(overview_score(4, 2, Some(true), 0), Some(73)); // 27.5 + 30 + 15 = 72.5 -> 73 (JS rounds halves up)
        assert_eq!(overview_score(2, 0, Some(false), 3), Some(5));
        assert_eq!(overview_score(3, 1, None, 0), Some(33)); // 18.33 + 0 + 15: an unmeasured domain earns nothing
        assert_eq!(overview_score(1, 0, None, 0), Some(0)); // a new company, nothing measured: ZERO (was a made-up 30)
        assert_eq!(overview_score(5, 0, None, 4), Some(0));
        assert_eq!(js_round(-0.5), 0);
        assert_eq!(js_round(2.5), 3);
    }

    #[test]
    fn privilege_radar_rules() {
        assert_eq!(days_unused(None, 1000), 9999);
        assert_eq!(days_unused(Some(0), 86400 * 31 + 5), 31);
        assert_eq!(days_unused(Some(0), 86400 * 29), 29);
        assert!(is_radar_role("admin") && is_radar_role("manager") && !is_radar_role("owner") && !is_radar_role("member"));
        assert_eq!(radar_recommendation("admin", 9999), "Downgrade to member \u{2014} admin powers unused ever.");
        assert_eq!(radar_recommendation("manager", 45), "Downgrade to member \u{2014} manager powers unused 45d.");
        assert_eq!(radar_recommendation("admin", 3), "Keep \u{2014} actively used.");
    }

    #[test]
    fn policy_simulation_rules() {
        assert_eq!(sim_kind("device"), SimKind::NoPasskey);
        assert_eq!(sim_kind("access"), SimKind::Country);
        assert_eq!(sim_kind("sending"), SimKind::Viewers);
        assert_eq!(sim_kind("retention"), SimKind::Nothing);
        assert_eq!(sim_kind("sharing"), SimKind::Nothing);
        assert!(!country_blocked("PK", ""));
        assert!(country_blocked("GB", ""));
        assert!(!country_blocked("GB", "GB"));
        assert!(!country_blocked("", "GB")); // a session with no country is never counted
    }

    #[test]
    fn graph_rules() {
        assert_eq!(centrality(0.0, 10.0), None);
        assert_eq!(centrality(10.0, 10.0), Some(100));
        assert_eq!(centrality(5.0, 10.0), Some(50));
        assert!(bottleneck(Some(80)) && bottleneck(Some(100)) && !bottleneck(Some(79)) && !bottleneck(None));
        assert_eq!(clamp_days(0), 30);
        assert_eq!(clamp_days(-4), 1);
        assert_eq!(clamp_days(999), 180);
        assert_eq!(clamp_days(7), 7);
    }

    #[test]
    fn break_glass_rules() {
        assert_eq!(clamp_minutes(0), 30);
        assert_eq!(clamp_minutes(1), 5);
        assert_eq!(clamp_minutes(999), 240);
        assert_eq!(clamp_minutes(60), 60);
        assert_eq!(grant_state("revoked", Some(i64::MAX), 10), "revoked");
        assert_eq!(grant_state("active", Some(5), 10), "expired");
        assert_eq!(grant_state("active", Some(50), 10), "active");
        assert_eq!(grant_state("active", None, 10), "active");
    }

    #[test]
    fn time_parsing_and_printing() {
        assert_eq!(parse_iso_epoch("1970-01-01T00:00:00+00:00"), Some(0));
        assert_eq!(parse_iso_epoch("1970-01-02T00:00:00Z"), Some(86400));
        assert_eq!(parse_iso_epoch("2026-12-11T10:00:00.123456+00:00"), Some(1796983200));
        assert_eq!(parse_iso_epoch("2026-12-11 15:00:00+05:00"), Some(1796983200));
        assert_eq!(parse_iso_epoch("2024-02-29T12:00:00Z"), Some(1709208000));
        assert_eq!(parse_iso_epoch("nonsense"), None);
        assert_eq!(parse_iso_epoch("2026-13-01T00:00:00Z"), None);
        assert_eq!(parse_iso_epoch("2026-12-11T10:00:00+xx"), None);
        assert_eq!(iso_utc_ms(0), "1970-01-01T00:00:00.000Z");
        assert_eq!(iso_utc_ms(1796983200123), "2026-12-11T10:00:00.123Z");
        // round trip across a leap day
        let t = parse_iso_epoch("2024-03-01T00:00:00Z").unwrap();
        assert_eq!(iso_utc_ms(t * 1000), "2024-03-01T00:00:00.000Z");
        assert_eq!(parse_iso_epoch(&iso_utc_ms(1796983200123)), Some(1796983200));
    }

    #[test]
    fn small_helpers() {
        assert!(is_uuid("123e4567-e89b-12d3-a456-426614174000"));
        assert!(!is_uuid("123e4567-e89b-12d3-a456-42661417400"));
        assert!(!is_uuid("zzze4567-e89b-12d3-a456-426614174000"));
        assert_eq!(pct("a b&c=d"), "a%20b%26c%3Dd");
        assert_eq!(num_of(Some("45")), 45);
        assert_eq!(num_of(Some("abc")), 0);
        assert_eq!(num_of(None), 0);
        assert_eq!(CAPS.len(), 10);
        assert_eq!(ROLE_CARDS[0].0, "owner");
    }
    #[test]
    fn export_csv_cells_are_safe_in_a_spreadsheet() {
        // plain text passes, quoted
        assert_eq!(csv_cell("member.revoke"), "\"member.revoke\"");
        // a quote is doubled, a comma and a line break stay inside the cell
        assert_eq!(csv_cell("a\"b,c\nd"), "\"a\"\"b,c\nd\"");
        // CSV injection: each dangerous first character gets an apostrophe
        for bad in ["=1+1", "+1", "-1", "@SUM(A1)", "\tcmd", "\rcmd"] {
            assert!(csv_cell(bad).starts_with("\"'"), "{bad:?} must be neutralised: {}", csv_cell(bad));
        }
        // a dangerous character in the middle is harmless
        assert_eq!(csv_cell("a=b"), "\"a=b\"");
        // control characters other than tab, line feed and carriage return are dropped
        assert_eq!(csv_cell("a\u{0}b\u{7}c"), "\"abc\"");
        // unicode and the empty cell
        assert_eq!(csv_cell("é 日本語"), "\"é 日本語\"");
        assert_eq!(csv_cell(""), "\"\"");
        // a line is the cells joined by commas
        assert_eq!(csv_line(&["1", "=x"]), "\"1\",\"'=x\"");
        assert_eq!(EXPORT_COLUMNS.len(), 9);
    }

    #[test]
    fn export_format_name_and_codes_are_closed() {
        assert!(export_format_ok("csv") && export_format_ok("json"));
        assert!(!export_format_ok("xlsx") && !export_format_ok("CSV") && !export_format_ok(""));
        let id = "123E4567-e89b-12d3-a456-426614174000";
        assert_eq!(export_filename("csv", id).as_deref(), Some("anexomail-ledger-123e4567.csv"));
        assert_eq!(export_filename("json", id).as_deref(), Some("anexomail-ledger-123e4567.json"));
        assert_eq!(export_filename("exe", id), None);
        assert_eq!(export_filename("csv", "../../etc/passwd"), None);
        assert_eq!(error_status("export_burst"), 429);
        assert_eq!(error_status("revoke_burst"), 429);
        assert_eq!(error_status("expired"), 410);
        assert_eq!(error_status("export_not_found"), 404);
        assert_eq!(error_status("nothing_to_export"), 409);
        assert_eq!(error_status("export_changed"), 409);
        assert_eq!(error_status("too_many_lines"), 409);
        assert_eq!(error_status("bad_format"), 400);
    }
}
