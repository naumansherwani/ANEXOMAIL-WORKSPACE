// calrec_core — the pure rules of the meeting record (C4) and the company meeting cost report (C5). std only (the installer runs these tests alone).
//
// His words, 17 Dec 2026 01:33 and 02:34 PKT: C4 = the signed record of every meeting change (a Receipt with four ticks: Ed25519, ML-DSA-65, SHA-256 + SHA-512,
// Checked on this device; a failed check shows no tick), C5 = the meeting cost of the whole company (hours, cost, recurring meetings, by department, Export CSV).
// BOTH ONLY for Business Premium and Business Max (strict tier isolation, his 00:38 word: no other package sees them, not even as a locked button).
// SQL: docs/cursor-work/sql/E249_meeting_record_and_cost.sql (the chain per company, the RFC 9162 tree, the signed heads, the doors).

/// The doors of this module (all inside the signed calendar. area: every answer carries Ed25519 AND ML-DSA-65, the HMAC and the SHA-256 + SHA-512 seal).
pub const PROCS: [&str; 5] = ["calendar.record.list", "calendar.record.receipt", "calendar.record.consistency", "calendar.record.verify", "calendar.cost.report"];

pub fn owns_name(proc: &str) -> bool {
    PROCS.contains(&proc)
}

/// The statement path of a signed head (the browser kernel checks the head with the same rule as an answer: method STATEMENT, this path, the nonce below).
pub const HEAD_PATH: &str = "/receipt/calendar.head";

/// C4 and C5 only on Business Premium and Business Max. An unknown or empty plan never opens them.
pub fn plan_allows_record(plan: &str) -> bool {
    let p = plan.trim().to_lowercase().replace([' ', '-'], "_");
    matches!(p.as_str(), "business_premium" | "businesspremium" | "business_max" | "businessmax")
}

pub fn valid_uuid(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36
        && b.iter().enumerate().all(|(i, c)| match i {
            8 | 13 | 18 | 23 => *c == b'-',
            _ => c.is_ascii_hexdigit(),
        })
}

pub fn is_hex(s: &str, len: usize) -> bool {
    s.len() == len && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// The text the engine signs for a head. Equal, byte for byte, to SQL calendar_record_head_text249.
pub fn head_text(org: &str, size: i64, root: &str, last512: &str) -> String {
    format!("anexo-cal-head-v1\n{org}\n{size}\n{root}\n{last512}")
}

/// The statement nonce of a head: the first 32 hex characters of its root (a nonce is exactly 32 lowercase hex). None when the root is not a root.
pub fn head_nonce(root: &str) -> Option<String> {
    if is_hex(root, 64) {
        Some(root[..32].to_string())
    } else {
        None
    }
}

/// A head the browser may check must name a real size, a root, the last SHA-512 and both signatures in shape (v1.kid.ts.ed.pq).
pub fn sig_shape_ok(sig: &str) -> bool {
    let p: Vec<&str> = sig.split('.').collect();
    p.len() == 5
        && p[0] == "v1"
        && is_hex(p[1], 16)
        && (9..=12).contains(&p[2].len())
        && p[2].bytes().all(|b| b.is_ascii_digit())
        && (80..=100).contains(&p[3].len())
        && (4000..=4500).contains(&p[4].len())
        && p[3].bytes().chain(p[4].bytes()).all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

/// (HTTP status, plain words). No technology word reaches a customer.
pub fn error_text(code: &str) -> (u16, &'static str) {
    match code {
        "not_in_plan" => (403, "This page is not part of your plan"),
        "forbidden" => (403, "You are not allowed to see this."),
        "bad_input" => (400, "Something is missing from this request."),
        "bad_range" => (400, "The end of the range is before its start."),
        "range_too_wide" => (400, "Choose a range of at most one year."),
        "bad_size" => (400, "That point of the record does not exist."),
        "too_large" => (413, "This record is too long to check in one go. Please contact support."),
        "no_workspace" => (404, "No company is linked to this account yet."),
        "record_not_ready" => (503, "The meeting record is not ready yet. Please try again a little later."),
        _ => (500, "This could not be read. Please try again."),
    }
}

// ---------------------------------------------------------------------------------------------------------------------------------------------------------
// C5: the cost of the company's meetings (pure arithmetic over the rows SQL hands over; nothing is ever estimated)
// ---------------------------------------------------------------------------------------------------------------------------------------------------------

#[derive(Clone, Debug, PartialEq)]
pub struct Person {
    /// the hourly rate the company saved for this person on this meeting, or the person's own rate; None when nothing is saved
    pub rate: Option<f64>,
    /// "meeting" (a rate on the guest row), "person" (a member of the company), "guest" (somebody outside it)
    pub source: String,
    pub dept: Option<String>,
    pub owner: bool,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Meeting {
    /// the length of ONE occurrence, minutes
    pub minutes: i64,
    /// how many times it happens inside the range (1 for a single meeting)
    pub occurrences: i64,
    pub recurring: bool,
    pub people: Vec<Person>,
    /// the organiser's saved rate for guests (None = nothing saved)
    pub guest_rate: Option<f64>,
    pub owner_rate: Option<f64>,
    pub owner_dept: Option<String>,
}

#[derive(Clone, Debug, PartialEq)]
pub struct DeptRow {
    pub name: String,
    pub hours: f64,
    pub cost: f64,
    /// person-hours of this department for which no rate is saved (so no price was added)
    pub unpriced_hours: f64,
}

#[derive(Clone, Debug, PartialEq, Default)]
pub struct Report {
    pub meetings: i64,
    pub hours: f64,
    pub cost: f64,
    pub unpriced_hours: f64,
    pub recurring_series: i64,
    pub recurring_meetings: i64,
    pub recurring_hours: f64,
    pub recurring_cost: f64,
    pub departments: Vec<DeptRow>,
}

pub const NO_DEPARTMENT: &str = "No department";
pub const GUESTS: &str = "Guests";

fn good_rate(r: Option<f64>) -> Option<f64> {
    r.filter(|x| x.is_finite() && *x > 0.0 && *x <= 10_000.0)
}

pub fn round2(v: f64) -> f64 {
    (v * 100.0).round() / 100.0
}

/// The people who are counted for one meeting: every guest who did not decline, plus the organiser when he is not among them.
pub fn people_of(m: &Meeting) -> Vec<Person> {
    let mut v = m.people.clone();
    if !v.iter().any(|p| p.owner) {
        v.push(Person { rate: m.owner_rate, source: "person".into(), dept: m.owner_dept.clone(), owner: true });
    }
    v
}

/// The rate used for one person: his own saved rate; a guest from outside takes the organiser's saved guest rate; nothing saved = None (never a made-up price).
pub fn rate_of(p: &Person, m: &Meeting) -> Option<f64> {
    good_rate(p.rate).or_else(|| if p.source == "guest" { good_rate(m.guest_rate) } else { None })
}

pub fn dept_of(p: &Person) -> String {
    match (&p.dept, p.source.as_str()) {
        (Some(d), _) if !d.trim().is_empty() => d.trim().chars().take(80).collect(),
        (_, "guest") => GUESTS.to_string(),
        _ => NO_DEPARTMENT.to_string(),
    }
}

/// The whole report. Hours are person-hours (a one hour meeting of four people = four hours). Meetings with no occurrence in the range are left out.
pub fn report(meetings: &[Meeting]) -> Report {
    let mut r = Report::default();
    let mut depts: Vec<DeptRow> = Vec::new();
    for m in meetings {
        if m.occurrences <= 0 || m.minutes <= 0 {
            continue;
        }
        let each = (m.minutes as f64) / 60.0 * (m.occurrences as f64);
        let mut m_hours = 0.0;
        let mut m_cost = 0.0;
        for p in people_of(m) {
            let name = dept_of(&p);
            let i = match depts.iter().position(|d| d.name == name) {
                Some(i) => i,
                None => {
                    depts.push(DeptRow { name, hours: 0.0, cost: 0.0, unpriced_hours: 0.0 });
                    depts.len() - 1
                }
            };
            depts[i].hours += each;
            m_hours += each;
            match rate_of(&p, m) {
                Some(rate) => {
                    depts[i].cost += each * rate;
                    m_cost += each * rate;
                }
                None => {
                    depts[i].unpriced_hours += each;
                    r.unpriced_hours += each;
                }
            }
        }
        r.meetings += m.occurrences;
        r.hours += m_hours;
        r.cost += m_cost;
        if m.recurring {
            r.recurring_series += 1;
            r.recurring_meetings += m.occurrences;
            r.recurring_hours += m_hours;
            r.recurring_cost += m_cost;
        }
    }
    for d in depts.iter_mut() {
        d.hours = round2(d.hours);
        d.cost = round2(d.cost);
        d.unpriced_hours = round2(d.unpriced_hours);
    }
    depts.sort_by(|a, b| b.cost.partial_cmp(&a.cost).unwrap_or(std::cmp::Ordering::Equal).then_with(|| a.name.cmp(&b.name)));
    r.hours = round2(r.hours);
    r.cost = round2(r.cost);
    r.unpriced_hours = round2(r.unpriced_hours);
    r.recurring_hours = round2(r.recurring_hours);
    r.recurring_cost = round2(r.recurring_cost);
    r.departments = depts;
    r
}

/// A report range: at most 366 days, the end after the start (seconds since the epoch).
pub fn range_ok(from: i64, to: i64) -> Result<(), &'static str> {
    if to <= from {
        return Err("bad_range");
    }
    if to - from > 366 * 86_400 {
        return Err("range_too_wide");
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn p(rate: Option<f64>, source: &str, dept: Option<&str>, owner: bool) -> Person {
        Person { rate, source: source.into(), dept: dept.map(|s| s.to_string()), owner }
    }
    fn m(minutes: i64, occ: i64, rec: bool, people: Vec<Person>) -> Meeting {
        Meeting { minutes, occurrences: occ, recurring: rec, people, guest_rate: Some(40.0), owner_rate: Some(120.0), owner_dept: Some("Board".into()) }
    }

    #[test]
    fn only_premium_and_max() {
        for ok in ["business_premium", "Business Premium", "business-max", "BUSINESS_MAX", "businessmax"] {
            assert!(plan_allows_record(ok), "{ok}");
        }
        for no in ["", "basic", "pro", "business", "business_pro", "enterprise", "ai_executive", "business_premium_x", "max"] {
            assert!(!plan_allows_record(no), "{no}");
        }
    }

    #[test]
    fn names_and_shapes() {
        assert!(owns_name("calendar.record.list") && owns_name("calendar.cost.report"));
        assert!(!owns_name("calendar.record") && !owns_name("calendar.events") && !owns_name("calendar.record.list.x"));
        assert!(valid_uuid("e2490000-0000-4000-8000-0000000000a1"));
        assert!(!valid_uuid("e2490000000040008000-0000000000a1") && !valid_uuid("x' or 1=1") && !valid_uuid(""));
        assert!(is_hex(&"ab".repeat(32), 64) && !is_hex(&"AB".repeat(32), 64) && !is_hex("ab", 64));
    }

    #[test]
    fn head_text_and_nonce_are_fixed() {
        let root = "ab".repeat(32);
        let l512 = "cd".repeat(64);
        let t = head_text("e2490000-0000-4000-8000-0000000000a1", 5, &root, &l512);
        assert_eq!(t, format!("anexo-cal-head-v1\ne2490000-0000-4000-8000-0000000000a1\n5\n{root}\n{l512}"));
        assert_eq!(t.lines().count(), 5);
        assert_eq!(head_nonce(&root).as_deref(), Some(&root[..32]));
        assert_eq!(head_nonce("not a root"), None);
        assert_eq!(head_nonce(&"AB".repeat(32)), None);
    }

    #[test]
    fn a_head_needs_both_signatures_in_shape() {
        let good = format!("v1.{}.1797000000.{}.{}", "a".repeat(16), "A".repeat(86), "B".repeat(4412));
        assert!(sig_shape_ok(&good));
        assert!(!sig_shape_ok(&format!("v1.{}.1797000000.{}", "a".repeat(16), "A".repeat(86))), "one signature only");
        assert!(!sig_shape_ok(&format!("v1.{}.1797000000..{}", "a".repeat(16), "B".repeat(4412))), "empty Ed25519 part");
        assert!(!sig_shape_ok(&format!("v2.{}.1797000000.{}.{}", "a".repeat(16), "A".repeat(86), "B".repeat(4412))));
        assert!(!sig_shape_ok(&format!("v1.{}.1797000000.{}.{}", "a".repeat(16), "A".repeat(86), "B=".repeat(2206))), "padding is not base64url");
        assert!(!sig_shape_ok(""));
    }

    #[test]
    fn words_are_plain() {
        for code in ["not_in_plan", "forbidden", "bad_input", "bad_range", "range_too_wide", "bad_size", "too_large", "no_workspace", "record_not_ready", "anything_else"] {
            let (s, w) = error_text(code);
            assert!((400..=599).contains(&s));
            let lw = w.to_lowercase();
            for banned in ["sql", "rust", "hash", "sha", "merkle", "ed25519", "ml-dsa", "kernel", "rpc", "postgres", "upgrade", "premium", "max"] {
                assert!(!lw.contains(banned), "{code}: {w}");
            }
        }
        assert_eq!(error_text("not_in_plan").1, "This page is not part of your plan");
    }

    #[test]
    fn one_meeting_adds_up() {
        // 90 minutes, the organiser (120) is not on the guest list, one member (80, Sales), one outside guest (organiser's guest rate 40)
        let r = report(&[m(90, 1, false, vec![p(Some(80.0), "person", Some("Sales"), false), p(None, "guest", None, false)])]);
        assert_eq!(r.meetings, 1);
        assert_eq!(r.hours, 4.5);
        assert_eq!(r.cost, round2(1.5 * (80.0 + 40.0 + 120.0)));
        assert_eq!(r.unpriced_hours, 0.0);
        assert_eq!(r.recurring_series, 0);
        let names: Vec<&str> = r.departments.iter().map(|d| d.name.as_str()).collect();
        assert_eq!(names, vec!["Board", "Sales", GUESTS]);
    }

    #[test]
    fn nothing_saved_means_no_price_never_a_made_up_one() {
        let mut one = m(60, 1, false, vec![p(None, "person", None, false), p(None, "guest", None, false)]);
        one.guest_rate = None;
        one.owner_rate = None;
        one.owner_dept = None;
        let r = report(&[one]);
        assert_eq!(r.cost, 0.0);
        assert_eq!(r.hours, 3.0);
        assert_eq!(r.unpriced_hours, 3.0);
        assert!(r.departments.iter().all(|d| d.cost == 0.0));
        assert!(r.departments.iter().any(|d| d.name == NO_DEPARTMENT && d.unpriced_hours == 2.0));
    }

    #[test]
    fn a_bad_rate_is_not_a_rate() {
        for bad in [f64::NAN, f64::INFINITY, -5.0, 0.0, 10_000.01] {
            let mut one = m(60, 1, false, vec![p(Some(bad), "person", Some("Ops"), true)]);
            one.owner_rate = Some(bad);
            let r = report(&[one]);
            assert_eq!(r.cost, 0.0, "{bad}");
            assert_eq!(r.unpriced_hours, 1.0, "{bad}");
        }
    }

    #[test]
    fn the_organiser_is_counted_once() {
        // the organiser IS on the guest list: he is not added a second time
        let r = report(&[m(60, 1, false, vec![p(Some(100.0), "person", Some("Board"), true)])]);
        assert_eq!(r.hours, 1.0);
        assert_eq!(r.cost, 100.0);
        assert_eq!(people_of(&m(60, 1, false, vec![])).len(), 1, "an empty list still has its organiser");
    }

    #[test]
    fn repeating_meetings_count_every_time_they_happen() {
        let weekly = m(30, 5, true, vec![p(Some(60.0), "person", Some("Ops"), false)]);
        let single = m(60, 1, false, vec![p(Some(60.0), "person", Some("Ops"), false)]);
        let outside = m(30, 0, true, vec![p(Some(60.0), "person", Some("Ops"), false)]);
        let r = report(&[weekly, single, outside]);
        assert_eq!(r.meetings, 6);
        assert_eq!(r.recurring_series, 1, "a series with no occurrence in the range is not counted");
        assert_eq!(r.recurring_meetings, 5);
        assert_eq!(r.recurring_hours, 5.0);
        assert_eq!(r.recurring_cost, round2(2.5 * 60.0 + 2.5 * 120.0));
        assert_eq!(r.hours, 7.0);
    }

    #[test]
    fn departments_add_up_to_the_total_and_are_sorted_by_cost() {
        let r = report(&[
            m(60, 2, false, vec![p(Some(10.0), "person", Some("A"), false), p(Some(300.0), "person", Some("B"), false)]),
            m(45, 1, false, vec![p(Some(50.0), "meeting", Some("A"), false)]),
        ]);
        let sum_cost: f64 = r.departments.iter().map(|d| d.cost).sum::<f64>() + 0.0;
        let sum_hours: f64 = r.departments.iter().map(|d| d.hours).sum::<f64>() + 0.0;
        assert!((sum_cost - r.cost).abs() < 0.011, "{sum_cost} {}", r.cost);
        assert!((sum_hours - r.hours).abs() < 0.011);
        assert!(r.departments.windows(2).all(|w| w[0].cost >= w[1].cost));
        assert_eq!(r.departments[0].name, "B");
    }

    #[test]
    fn ranges() {
        assert_eq!(range_ok(100, 100), Err("bad_range"));
        assert_eq!(range_ok(100, 50), Err("bad_range"));
        assert_eq!(range_ok(0, 366 * 86_400), Ok(()));
        assert_eq!(range_ok(0, 366 * 86_400 + 1), Err("range_too_wide"));
    }

    #[test]
    fn a_long_department_name_is_cut_and_a_blank_one_is_no_department() {
        assert_eq!(dept_of(&p(None, "person", Some("   "), false)), NO_DEPARTMENT);
        assert_eq!(dept_of(&p(None, "guest", Some(""), false)), GUESTS);
        assert_eq!(dept_of(&p(None, "person", Some(&"x".repeat(200)), false)).chars().count(), 80);
    }
}
