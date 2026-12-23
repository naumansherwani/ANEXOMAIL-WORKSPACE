// maxday_core — the top of the Business Max dashboard (SQL E267 maxday_state267), std only. One read-only door of the signed dashboard area:
//   dashboard.max.day   AUTH {tz, org_id?}  -> {company, day, meetings, mail, work}
// The answer travels the footer road like every dashboard.* door: WebTransport first, signed HTTP/3 fallback, Ed25519 AND ML-DSA-65 plus the HMAC and the SHA-512 seal,
// checked by the Rust WASM kernel in the browser before a mark or a number is shown. Only Business Max; the database decides (E263 rules), this file only shapes.

pub const PROCS: [&str; 1] = ["dashboard.max.day"];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

/// The shape of an IANA zone name; whether the zone exists is decided by the database (maxday_tz_ok267).
pub fn tz_shape_ok(z: &str) -> bool {
    !z.is_empty() && z.len() <= 64 && z.is_ascii() && z.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'/' | b'_' | b'+' | b'-')) && !z.starts_with('/') && !z.ends_with('/')
}

/// A refusal of the database as (status, code, plain words). The words never name a package or a technology.
pub fn refusal(reason: &str) -> (u16, &'static str, &'static str) {
    match reason {
        "bad_request" => (400, "bad_request", "The request could not be read."),
        "bad_time_zone" => (400, "bad_time_zone", "Your time zone could not be read."),
        "not_allowed" => (403, "not_allowed", "You are not a member of this company."),
        "not_business_max" => (403, "not_in_plan", "This is not part of your plan."),
        _ => (502, "day_failed", "Your day could not be read."),
    }
}

/// One mark of the line (seconds since 1970).
#[derive(Debug, Clone, PartialEq)]
pub struct Mark {
    pub id: String,
    pub title: String,
    pub from: i64,
    pub to: i64,
    pub all_day: bool,
    pub repeats: bool,
}

/// Every occurrence of a repeating meeting that touches the day, as marks (the start times come from the calendar's own expansion).
pub fn marks_of(id: &str, title: &str, all_day: bool, starts: &[i64], dur: i64, day_from: i64, day_to: i64) -> Vec<Mark> {
    let dur = dur.max(60);
    starts
        .iter()
        .filter(|s| **s < day_to && **s + dur > day_from)
        .map(|s| Mark { id: id.to_string(), title: title.to_string(), from: *s, to: *s + dur, all_day, repeats: true })
        .collect()
}

/// The marks that are drawn: in time order, at most `cap`. The number that is shown is counted before the cut, so it never changes with the cap.
pub fn order_and_cap(mut m: Vec<Mark>, cap: usize) -> Vec<Mark> {
    m.sort_by(|a, b| (a.from, a.to, &a.id).cmp(&(b.from, b.to, &b.id)));
    m.truncate(cap.clamp(1, 500));
    m
}

#[cfg(test)]
mod tests {
    use super::*;
    fn mk(id: &str, from: i64) -> Mark {
        Mark { id: id.into(), title: String::new(), from, to: from + 60, all_day: false, repeats: false }
    }
    #[test]
    fn names() {
        assert!(owns_name("dashboard.max.day"));
        assert!(!owns_name("dashboard.max.days"));
        assert!(!owns_name("dashboard.summary"));
    }
    #[test]
    fn zones() {
        for z in ["Asia/Karachi", "UTC", "America/Argentina/Buenos_Aires", "Etc/GMT+5"] {
            assert!(tz_shape_ok(z), "{z}");
        }
        for z in ["", "Asia/Karachi'", "a b", "/x", "x/", "کراچی", &"a".repeat(65)] {
            assert!(!tz_shape_ok(z), "{z}");
        }
    }
    #[test]
    fn refusals_are_plain() {
        assert_eq!(refusal("not_business_max").0, 403);
        assert_eq!(refusal("not_allowed").0, 403);
        assert_eq!(refusal("bad_time_zone").0, 400);
        assert_eq!(refusal("anything else").0, 502);
        for r in ["bad_request", "bad_time_zone", "not_allowed", "not_business_max", "x"] {
            let w = refusal(r).2.to_lowercase();
            assert!(!w.contains("max") && !w.contains("sql") && !w.contains("server"), "{w}");
        }
    }
    #[test]
    fn occurrences_touch_the_day() {
        let m = marks_of("a", "t", false, &[-100, -30, 0, 50, 100], 60, 0, 100);
        assert_eq!(m.iter().map(|x| x.from).collect::<Vec<_>>(), vec![-30, 0, 50]);
        assert!(m.iter().all(|x| x.repeats && x.to == x.from + 60));
        assert_eq!(marks_of("a", "t", false, &[0], 0, 0, 100)[0].to, 60);
    }
    #[test]
    fn order_then_cap() {
        let v = order_and_cap(vec![mk("c", 30), mk("a", 10), mk("b", 20)], 2);
        assert_eq!(v.iter().map(|m| m.id.as_str()).collect::<Vec<_>>(), vec!["a", "b"]);
        assert_eq!(order_and_cap(vec![mk("a", 1)], 0).len(), 1);
    }
}
