// skyx_core (std only): the live weather of a visitor's city for the clock and the picture of the public pages (his 31 Dec 2026 05:45 word:
// "CLOCK KA SYSTEM BANAO HER COUNTRY KO AUTO DETECT KARAY USE KE HISAB SE MAUSAM CHANGE HO JAYE ... MAUSAM KHUDI LIVE HO JAYE").
// The browser sends only its time zone. The engine knows the city of that zone from its own closed list (the 121 places of src/lib/places.ts), so no
// address and no exact position is used, and nobody can make the engine ask for a place outside the list.

/// (time zone, latitude, longitude): one row for each time zone of src/lib/places.ts, the first place of that zone. src/lib/landing-world.test.ts keeps them equal.
pub const ZONES: &[(&str, f64, f64)] = &[
    ("Asia/Karachi", 24.86, 67.01),
    ("Asia/Kolkata", 28.61, 77.21),
    ("Asia/Dhaka", 23.81, 90.41),
    ("Asia/Colombo", 6.93, 79.86),
    ("Asia/Kathmandu", 27.72, 85.32),
    ("Asia/Kabul", 34.53, 69.17),
    ("Asia/Tashkent", 41.3, 69.24),
    ("Asia/Dubai", 25.2, 55.27),
    ("Asia/Riyadh", 24.71, 46.68),
    ("Asia/Qatar", 25.29, 51.53),
    ("Asia/Kuwait", 29.38, 47.99),
    ("Asia/Muscat", 23.59, 58.41),
    ("Asia/Bahrain", 26.23, 50.59),
    ("Asia/Baghdad", 33.31, 44.37),
    ("Asia/Tehran", 35.69, 51.39),
    ("Asia/Jerusalem", 32.09, 34.78),
    ("Asia/Amman", 31.95, 35.93),
    ("Asia/Beirut", 33.89, 35.5),
    ("Europe/Istanbul", 41.01, 28.98),
    ("Asia/Singapore", 1.35, 103.82),
    ("Asia/Kuala_Lumpur", 3.14, 101.69),
    ("Asia/Jakarta", -6.21, 106.85),
    ("Asia/Bangkok", 13.76, 100.5),
    ("Asia/Ho_Chi_Minh", 10.82, 106.63),
    ("Asia/Manila", 14.6, 120.98),
    ("Asia/Hong_Kong", 22.32, 114.17),
    ("Asia/Shanghai", 31.23, 121.47),
    ("Asia/Taipei", 25.03, 121.57),
    ("Asia/Seoul", 37.57, 126.98),
    ("Asia/Tokyo", 35.68, 139.69),
    ("Europe/London", 51.51, -0.13),
    ("Europe/Dublin", 53.35, -6.26),
    ("Europe/Lisbon", 38.72, -9.14),
    ("Europe/Madrid", 40.42, -3.7),
    ("Europe/Paris", 48.86, 2.35),
    ("Europe/Brussels", 50.85, 4.35),
    ("Europe/Amsterdam", 52.37, 4.9),
    ("Europe/Berlin", 52.52, 13.4),
    ("Europe/Zurich", 47.37, 8.54),
    ("Europe/Vienna", 48.21, 16.37),
    ("Europe/Rome", 41.9, 12.5),
    ("Europe/Copenhagen", 55.68, 12.57),
    ("Europe/Stockholm", 59.33, 18.07),
    ("Europe/Oslo", 59.91, 10.75),
    ("Europe/Helsinki", 60.17, 24.94),
    ("Europe/Warsaw", 52.23, 21.01),
    ("Europe/Prague", 50.08, 14.44),
    ("Europe/Budapest", 47.5, 19.04),
    ("Europe/Athens", 37.98, 23.73),
    ("Europe/Bucharest", 44.43, 26.1),
    ("Europe/Kyiv", 50.45, 30.52),
    ("Europe/Moscow", 55.76, 37.62),
    ("Africa/Cairo", 30.04, 31.24),
    ("Africa/Lagos", 6.52, 3.38),
    ("Africa/Nairobi", -1.29, 36.82),
    ("Africa/Addis_Ababa", 9.03, 38.74),
    ("Africa/Johannesburg", -26.2, 28.05),
    ("Africa/Casablanca", 33.57, -7.59),
    ("Africa/Accra", 5.6, -0.19),
    ("America/New_York", 40.71, -74.01),
    ("America/Chicago", 41.88, -87.63),
    ("America/Denver", 39.74, -104.99),
    ("America/Phoenix", 33.45, -112.07),
    ("America/Los_Angeles", 34.05, -118.24),
    ("America/Toronto", 43.65, -79.38),
    ("America/Vancouver", 49.28, -123.12),
    ("America/Mexico_City", 19.43, -99.13),
    ("America/Bogota", 4.71, -74.07),
    ("America/Lima", -12.05, -77.04),
    ("America/Sao_Paulo", -23.55, -46.63),
    ("America/Argentina/Buenos_Aires", -34.6, -58.38),
    ("America/Santiago", -33.45, -70.67),
    ("Australia/Sydney", -33.87, 151.21),
    ("Australia/Melbourne", -37.81, 144.96),
    ("Australia/Brisbane", -27.47, 153.03),
    ("Australia/Perth", -31.95, 115.86),
    ("Pacific/Auckland", -36.85, 174.76),
];

pub fn place(zone: &str) -> Option<(usize, f64, f64)> {
    ZONES.iter().position(|z| z.0 == zone).map(|i| (i, ZONES[i].1, ZONES[i].2))
}

/// The weather word of the open data set ("lightrainshowers_day") as one of the six pictures of the site; an unknown word is no weather.
pub fn kind(code: &str) -> Option<&'static str> {
    let c = code.split('_').next().unwrap_or("");
    if c.is_empty() || c.len() > 40 || !c.bytes().all(|b| b.is_ascii_lowercase()) { return None; }
    if c.contains("thunder") { return Some("storm"); }
    if c.contains("snow") { return Some("snow"); }
    if c.contains("rain") || c.contains("sleet") { return Some("rain"); }
    match c { "clearsky" | "fair" => Some("clear"), "partlycloudy" | "cloudy" => Some("cloud"), "fog" => Some("mist"), _ => None }
}

/// A temperature that can be true on this earth, as a whole number of degrees.
pub fn degrees(t: f64) -> Option<i64> { if t.is_finite() && (-90.0..=60.0).contains(&t) { Some(t.round() as i64) } else { None } }

fn seconds(y: i64, m: i64, d: i64, t: &str) -> Option<u64> {
    let b = t.as_bytes();
    if b.len() != 8 || b[2] != b':' || b[5] != b':' || !(1970..=2200).contains(&y) || !(1..=12).contains(&m) || !(1..=31).contains(&d) { return None; }
    let n = |r: std::ops::Range<usize>| t.get(r)?.parse::<i64>().ok().filter(|x| *x >= 0);
    let (h, i, s) = (n(0..2)?, n(3..5)?, n(6..8)?);
    if h > 23 || i > 59 || s > 60 { return None; }
    // days since 1970 in the calendar of today (March is month 0, so a leap day is the last day of its year)
    let (yy, mm) = if m > 2 { (y, m - 3) } else { (y - 1, m + 9) };
    let days = 365 * yy + yy / 4 - yy / 100 + yy / 400 + (153 * mm + 2) / 5 + d - 1 - 719_468;
    u64::try_from(days * 86_400 + h * 3_600 + i * 60 + s).ok()
}
/// "2026-12-31T01:00:00Z" as seconds; any other shape is refused.
pub fn utc(t: &str) -> Option<u64> {
    if !t.is_ascii() || t.len() != 20 || !t.ends_with('Z') || &t[4..5] != "-" || &t[7..8] != "-" || &t[10..11] != "T" { return None; }
    seconds(t[..4].parse().ok()?, t[5..7].parse().ok()?, t[8..10].parse().ok()?, &t[11..19])
}
/// "Thu, 31 Dec 2026 01:00:00 GMT" (the date of an HTTP header) as seconds.
pub fn http_date(t: &str) -> Option<u64> {
    let p: Vec<&str> = t.split(' ').collect();
    if p.len() != 6 || p[5] != "GMT" { return None; }
    let m = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].iter().position(|x| *x == p[2])? as i64 + 1;
    seconds(p[3].parse().ok()?, m, p[1].parse().ok()?, p[4])
}

/// When the engine may ask again: never before the time the source named, at least 30 minutes, at most 3 hours after the last answer.
pub fn next_ask(now: u64, expires: Option<u64>) -> u64 { expires.unwrap_or(0).clamp(now + 1_800, now + 10_800) }

/// An answer older than this is not the weather of now and is never shown.
pub const TOO_OLD: u64 = 4 * 3_600;
/// After a failed question the source is left alone for this long.
pub const PAUSE: u64 = 600;
pub const PER_NET_MINUTE: usize = 20;
pub const ALL_MINUTE: usize = 1_200;

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn skyx_only_places_of_the_list() {
        assert!(place("Asia/Karachi").is_some() && ZONES.len() > 60);
        for z in ["", "Mars/Base", "asia/karachi", "Asia/Karachi&lat=1", "../x"] { assert!(place(z).is_none(), "{z}"); }
        for (i, z) in ZONES.iter().enumerate() {
            assert!(z.1.abs() <= 90.0 && z.2.abs() <= 180.0);
            assert_eq!(ZONES.iter().position(|y| y.0 == z.0), Some(i), "one row for a zone");
            // the source refuses more than four decimals
            assert!(format!("{:.4}", z.1).parse::<f64>().unwrap() == z.1 && format!("{:.4}", z.2).parse::<f64>().unwrap() == z.2);
        }
    }
    #[test]
    fn skyx_weather_words() {
        for (c, k) in [("clearsky_night", "clear"), ("fair_day", "clear"), ("partlycloudy_polartwilight", "cloud"), ("cloudy", "cloud"), ("fog", "mist"), ("rain", "rain"), ("lightrainshowersandthunder_day", "storm"), ("heavysleet", "rain"), ("lightsnowshowers_day", "snow"), ("heavysnowandthunder", "storm")] { assert_eq!(kind(c), Some(k), "{c}"); }
        for c in ["", "_day", "sunny", "<b>rain</b>", "RAIN"] { assert_eq!(kind(c), None, "{c}"); }
        assert_eq!((degrees(14.5), degrees(-0.2), degrees(f64::NAN), degrees(900.0)), (Some(15), Some(0), None, None));
    }
    #[test]
    fn skyx_dates() {
        assert_eq!(utc("2026-12-31T00:00:00Z"), Some(1_798_675_200));
        assert_eq!(http_date("Thu, 31 Dec 2026 00:00:00 GMT"), Some(1_798_675_200));
        assert_eq!((utc("1970-01-01T00:00:00Z"), utc("2028-02-29T12:00:00Z")), (Some(0), Some(1_835_438_400)));
        for x in ["", "2026-12-31", "2026-12-31T00:00:00+05", "2026-13-01T00:00:00Z", "2026-12-31T0+:00:00Z", "\u{665}026-12-31T00:00:0Z"] { assert_eq!(utc(x), None, "{x}"); }
        for x in ["", "0", "Thu, 31 Foo 2026 00:00:00 GMT", "Thu, 31 Dec 2026 00:00:00 PKT"] { assert_eq!(http_date(x), None, "{x}"); }
    }
    #[test]
    fn skyx_never_asks_too_often() {
        assert_eq!(next_ask(1000, None), 2800);
        assert_eq!(next_ask(1000, Some(500)), 2800);
        assert_eq!(next_ask(1000, Some(5000)), 5000);
        assert_eq!(next_ask(1000, Some(u64::MAX)), 11_800);
    }
}
