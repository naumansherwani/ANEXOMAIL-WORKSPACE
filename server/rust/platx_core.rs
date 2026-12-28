// platx_core: pure rules of the platform doors (K11.3.D, his 28 Dec 2026 10:50 word "SHURU KERO"): admin.*, perf.* and the four identity decisions
// that had no engine door. std only: no network, no clock, no database.
// Compared with the Lovable code (server/routes/admin.ts, perf.ts): its ideas are kept (checks, storage forecast, incidents, delivery reasons, log lens,
// reports, proof pack, speed receipts); four of its answers were not true and are not carried: a score of 100 with no check done, a "healed" line
// although nothing was repaired, a delivery rate of 100 with no mail, and counts silently cut at one page of rows.

pub const PROCS: &[&str] = &[
    "admin.health", "admin.heal", "admin.storage", "admin.incidents", "admin.monitoring", "admin.logs", "admin.reports", "admin.generateReport",
    "admin.diagnostics", "admin.runDiagnostics", "perf.dashboard", "perf.budgets", "perf.prefetch", "perf.search", "perf.devices", "perf.regressions",
    "account.integrity.identity.hold", "account.integrity.identity.gate", "account.integrity.identity.evasion", "account.integrity.identity.domain",
];

pub fn owns_name(p: &str) -> bool { PROCS.contains(&p) }
pub fn is_identity(p: &str) -> bool { p.starts_with("account.integrity.identity.") && owns_name(p) }

pub fn uuid_ok(s: &str) -> bool {
    s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_hexdigit() })
}

pub fn enc(v: &str) -> String {
    v.bytes().map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'.' | b'~') { (b as char).to_string() } else { format!("%{b:02X}") }).collect()
}

/// The words of a log search: letters, digits, space and . - _ @ / of any language; every character a filter could read as its own syntax is dropped.
pub fn log_words(q: &str) -> String {
    let t: String = q.chars().map(|c| if c.is_whitespace() { ' ' } else { c }).filter(|c| c.is_alphanumeric() || matches!(c, ' ' | '.' | '-' | '_' | '@' | '/')).take(80).collect();
    t.split(' ').filter(|w| !w.is_empty()).collect::<Vec<_>>().join(" ")
}

/// The filter of the log screen. An unknown level is refused (None), never read as "all".
pub fn log_filter(uid: &str, level: &str, q: &str) -> Option<String> {
    if !uuid_ok(uid) || !matches!(level, "" | "all" | "debug" | "info" | "warn" | "error") { return None; }
    let mut p = format!("admin_logs?select=id,at,level,source,trace_id,route,status,duration_ms,message,plain&user_id=eq.{uid}&order=at.desc&limit=120");
    if !matches!(level, "" | "all") { p.push_str(&format!("&level=eq.{level}")); }
    let w = log_words(q);
    if !w.is_empty() {
        let e = enc(&w.replace('_', "\\_"));
        // quoted values: a space or a dot inside can never start a new condition
        p.push_str(&format!("&or=(message.ilike.%22*{e}*%22,route.ilike.%22*{e}*%22,trace_id.eq.%22{}%22)", enc(&w)));
    }
    Some(p)
}

/// The value at percentile `p` (0..=1) of a sorted list; None on an empty list.
pub fn pct(sorted: &[i64], p: f64) -> Option<i64> {
    if sorted.is_empty() { return None; }
    let i = ((p * sorted.len() as f64).ceil() as usize).saturating_sub(1).min(sorted.len() - 1);
    Some(sorted[i])
}

pub fn budget_state(p95: Option<i64>, budget: i64) -> &'static str {
    match p95 {
        None => "no_data",
        Some(v) if v <= budget => "pass",
        Some(v) if v * 2 <= budget * 3 => "warn",
        Some(_) => "fail",
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Sample { pub action: String, pub surface: Option<String>, pub ms: i64, pub device: Option<String> }

/// p95 of every surface, the slowest first (the name decides a tie, so the answer is always the same).
pub fn surfaces(list: &[&Sample]) -> Vec<(String, i64)> {
    let mut m: std::collections::BTreeMap<&str, Vec<i64>> = Default::default();
    for s in list { if let Some(n) = s.surface.as_deref() { m.entry(n).or_default().push(s.ms); } }
    let mut v: Vec<(String, i64)> = m.into_iter().map(|(k, mut l)| { l.sort_unstable(); (k.to_string(), pct(&l, 0.95).unwrap_or(0)) }).collect();
    v.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    v
}

/// The whole number percent of `part` in `all`; None when there is nothing to measure.
pub fn percent(part: i64, all: i64) -> Option<i64> { if all <= 0 { None } else { Some((part * 100 + all / 2) / all) } }

/// Health score from the checks that really ran: a fail costs 12, a warning 4. No check = None, never 100.
pub fn score(states: &[&str]) -> Option<i64> {
    let real: Vec<&&str> = states.iter().filter(|s| **s != "unknown").collect();
    if real.is_empty() { return None; }
    Some((100 - real.iter().map(|s| match **s { "fail" => 12, "warn" => 4, _ => 0 }).sum::<i64>()).max(0))
}

/// Days until a mailbox is full; None = it is not growing.
pub fn days_until_full(used: i64, quota: i64, per_day: i64) -> Option<i64> {
    if per_day <= 0 || quota <= 0 { None } else { Some(((quota - used).max(0)) / per_day) }
}

/// Bytes a day between two snapshots `days` apart.
pub fn growth(newest: i64, oldest: i64, days: i64) -> i64 { ((newest - oldest) / days.max(1)).max(0) }

/// Day number of a date text "YYYY-MM-DD..." (days since 1970-01-01).
pub fn day_no(t: &str) -> Option<i64> {
    let b = t.get(..10)?;
    let (y, m, d) = (b.get(..4)?.parse::<i64>().ok()?, b.get(5..7)?.parse::<i64>().ok()?, b.get(8..10)?.parse::<i64>().ok()?);
    if b.as_bytes()[4] != b'-' || b.as_bytes()[7] != b'-' || !(1..=12).contains(&m) || !(1..=31).contains(&d) { return None; }
    let y2 = if m <= 2 { y - 1 } else { y };
    let era = y2.div_euclid(400);
    let yoe = y2 - era * 400;
    let doy = (153 * (if m > 2 { m - 3 } else { m + 9 }) + 2) / 5 + d - 1;
    Some(era * 146_097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719_468)
}

/// Unix seconds of a UTC time text "YYYY-MM-DDTHH:MM:SS".
pub fn unix_s(t: &str) -> Option<i64> {
    let g = |a: usize| t.get(a..a + 2)?.parse::<i64>().ok();
    Some(day_no(t)? * 86_400 + g(11)? * 3600 + g(14)? * 60 + g(17)?)
}

/// "YYYY-MM" -> the first day of the month and of the next one. The next month closes the report: the old code counted everything after the start.
pub fn month(p: &str) -> Option<(String, String)> {
    let (y, m) = p.split_once('-')?;
    if p.len() != 7 || y.len() != 4 || !p.bytes().enumerate().all(|(i, b)| i == 4 || b.is_ascii_digit()) { return None; }
    let (y, m): (i32, u32) = (y.parse().ok()?, m.parse().ok()?);
    if !(2020..=2099).contains(&y) || !(1..=12).contains(&m) { return None; }
    let (ny, nm) = if m == 12 { (y + 1, 1) } else { (y, m + 1) };
    Some((format!("{y:04}-{m:02}-01T00:00:00Z"), format!("{ny:04}-{nm:02}-01T00:00:00Z")))
}

/// Certificate days left -> check state: ended = fail, 14 days or less = warn.
pub fn cert_state(days: i64) -> &'static str { if days <= 0 { "fail" } else if days <= 14 { "warn" } else { "ok" } }

/// The four identity decisions: the database function and the values it may get. Authority is decided by the database, not here.
pub fn identity_check(kind: &str, a: &str) -> bool {
    match kind {
        "hold" => matches!(a, "approve" | "reject"),
        "gate" => matches!(a, "open" | "hold_matches" | "approval_all"),
        "evasion" => matches!(a, "allow" | "review" | "hold"),
        "domain" => {
            a.len() <= 120 && a.contains('.') && !a.contains("..")
                && a.split('.').all(|l| !l.is_empty() && l.len() <= 63 && !l.starts_with('-') && !l.ends_with('-') && l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-'))
        }
        _ => false,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const U: &str = "0f0f0f0f-1111-4222-8333-444444444444";

    #[test]
    fn names_are_exact() {
        assert_eq!(PROCS.len(), 20);
        for p in PROCS { assert!(owns_name(p) && !owns_name(&format!("{p}x"))); }
        assert!(!owns_name("perf.runQuery") && !owns_name("account.integrity.identity") && !owns_name("account.integrity.identity.decide"));
        assert_eq!(PROCS.iter().filter(|p| is_identity(p)).count(), 4);
    }

    #[test]
    fn a_log_search_cannot_add_a_condition() {
        let p = log_filter(U, "error", "x,user_id.neq.0)\"%&select=*").unwrap();
        assert!(p.contains("level=eq.error") && p.contains(&format!("user_id=eq.{U}")));
        let or = p.split("&or=").nth(1).unwrap();
        assert_eq!(or.matches(',').count(), 2, "{or}");
        assert_eq!(or.matches(')').count(), 1);
        assert_eq!(p.matches("select=").count(), 1, "{p}");
        assert!(log_filter(U, "warn&x", "").is_none() && log_filter("1", "all", "").is_none());
        assert!(!log_filter(U, "all", " ,() ").unwrap().contains("&or="));
    }

    #[test]
    fn nothing_measured_is_never_a_good_number() {
        assert_eq!(score(&[]), None);
        assert_eq!(score(&["unknown", "unknown"]), None);
        assert_eq!(score(&["ok", "warn", "fail"]), Some(84));
        assert_eq!(score(&["fail"; 12]), Some(0));
        assert_eq!(percent(0, 0), None);
        assert_eq!(percent(2, 3), Some(67));
        assert_eq!(pct(&[], 0.95), None);
        assert_eq!(budget_state(None, 80), "no_data");
    }

    #[test]
    fn percentiles_and_budgets() {
        let v: Vec<i64> = (1..=100).collect();
        assert_eq!((pct(&v, 0.5), pct(&v, 0.95), pct(&v, 0.99), pct(&[7], 0.5)), (Some(50), Some(95), Some(99), Some(7)));
        assert_eq!((budget_state(Some(80), 80), budget_state(Some(120), 80), budget_state(Some(121), 80)), ("pass", "warn", "fail"));
        let s = |n: &str, ms| Sample { action: "a".into(), surface: Some(n.into()), ms, device: None };
        let (a, b, c) = (s("x", 5), s("y", 9), s("w", 9));
        assert_eq!(surfaces(&[&a, &b, &c]), vec![("w".to_string(), 9), ("y".to_string(), 9), ("x".to_string(), 5)]);
    }

    #[test]
    fn dates_and_forecast() {
        assert_eq!(day_no("1970-01-01"), Some(0));
        assert_eq!(day_no("2026-12-28"), Some(20_815));
        assert_eq!(day_no("2024-03-01").unwrap() - day_no("2024-02-28").unwrap(), 2);
        assert_eq!(day_no("2026-13-01"), None);
        assert_eq!(unix_s("1970-01-02T01:02:03Z"), Some(90_123));
        assert_eq!(month("2026-12"), Some(("2026-12-01T00:00:00Z".into(), "2027-01-01T00:00:00Z".into())));
        for bad in ["2026-00", "2026-13", "26-12", "2026-1", "2026/12", "2026-1a", "9999-01"] { assert_eq!(month(bad), None, "{bad}"); }
        assert_eq!((days_until_full(50, 100, 10), days_until_full(120, 100, 10), days_until_full(5, 100, 0)), (Some(5), Some(0), None));
        assert_eq!((growth(100, 40, 6), growth(10, 40, 6), growth(10, 4, 0)), (10, 0, 6));
        assert_eq!((cert_state(0), cert_state(14), cert_state(15)), ("fail", "warn", "ok"));
    }

    #[test]
    fn identity_values_are_closed() {
        assert!(identity_check("hold", "approve") && identity_check("gate", "open") && identity_check("evasion", "review") && identity_check("domain", "mail-inator.com"));
        for (k, v) in [("hold", "ban"), ("gate", ""), ("evasion", "OPEN"), ("domain", "a"), ("domain", "a..b"), ("domain", "x y.com"), ("domain", "-a.com"), ("other", "open")] { assert!(!identity_check(k, v), "{k} {v}"); }
    }
}
