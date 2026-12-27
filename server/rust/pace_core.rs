// pace_core — K11.6 S5 (his bandwidth rule, docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md, and his 27 Dec 2026 21:53 + 23:54 words "SAB KUCH UNFREEZE HAI SAB PE HAAN HAI MERI",
// "3b.6 K11.6: S5 SHURU KERO"): when a company has used 100 percent of its monthly transfer (SQL E245, transfer_state245), LARGE downloads are slowed until the month resets.
// Nothing is refused and nothing is billed. Std only, so the rule and the shaper are tested without the engine.
//
// The shaper is a token bucket per company (rate r bytes a second, depth one second of r), the classic shaper: a slice waits until the bucket holds its bytes, the average
// rate of the whole company never passes r while short bursts stay smooth (Peter Dordal, "Token Bucket Rate Limiting", An Introduction to Computer Networks). One bucket is
// shared by every large download of the company on every road (WebTransport parts, the HTTP/3 parts road and the old single download door), so parallel parts never multiply it.
//
// Rules (closed, proved in the tests):
//   * only level "100" slows; "ok", "70", "85", "unknown" never slow (a meter that cannot be read never slows anybody);
//   * only a file of BIG_BYTES or more is a large transfer; smaller files go at full speed even at 100 percent;
//   * the company rate is SLOW_BPS (10 Mbit/s); a slice never waits longer than MAX_WAIT for one slice, so a stream is never starved past the engine's own time limits.

use std::collections::HashMap;
use std::sync::Mutex;
use std::time::{Duration, Instant};

/// A file of this size or more is a large transfer (the Basic attachment limit of the card, E201: 25 MB, decimal like the card).
pub const BIG_BYTES: u64 = 25_000_000;
/// The company rate once its monthly transfer is used up: 10 Mbit/s = 1,250,000 bytes a second.
pub const SLOW_BPS: u64 = 1_250_000;
/// Bytes sent between two waits (small enough for a smooth stream, large enough to keep the engine cheap).
pub const SLICE: usize = 256 * 1024;
/// The longest one slice may wait; the WebTransport part stream allows 120 s, so one slice must never come near it.
pub const MAX_WAIT: Duration = Duration::from_secs(20);
/// At most this many company buckets are kept in memory; idle buckets are removed first.
pub const MAX_BUCKETS: usize = 4096;
/// How long a read meter level is trusted before it is asked again.
pub const LEVEL_TTL: Duration = Duration::from_secs(60);

/// The one rule: is this transfer slowed?
pub fn slowed(level: &str, total_bytes: u64) -> bool {
    level == "100" && total_bytes >= BIG_BYTES
}

/// The levels E245 answers; anything else is unknown (and unknown never slows).
pub fn level_ok(l: &str) -> &'static str {
    match l {
        "ok" => "ok",
        "70" => "70",
        "85" => "85",
        "100" => "100",
        _ => "unknown",
    }
}

/// The plain sentence added to the meter line at 100 percent (no technology word).
pub fn slow_words(resets_on: &str) -> String {
    let when = if resets_on.len() == 10 && resets_on.as_bytes()[4] == b'-' && resets_on.as_bytes()[7] == b'-' {
        format!(" until {resets_on}")
    } else {
        " until the month resets".to_string()
    };
    format!("Large downloads (25 MB and more) are slower{when}. Smaller files and mail go at full speed.")
}

/// One company bucket. `tokens` may go below zero: a reservation is taken at once and the caller waits for the debt, so slices queue fairly in order.
#[derive(Debug, Clone)]
pub struct Bucket {
    rate: f64,
    depth: f64,
    tokens: f64,
    last: Instant,
}

impl Bucket {
    pub fn new(rate_bps: u64, now: Instant) -> Bucket {
        let r = rate_bps.max(1) as f64;
        Bucket { rate: r, depth: r, tokens: r, last: now }
    }

    fn refill(&mut self, now: Instant) {
        let dt = now.saturating_duration_since(self.last).as_secs_f64();
        self.tokens = (self.tokens + dt * self.rate).min(self.depth);
        self.last = now;
    }

    /// Reserve `n` bytes and say how long the caller must wait before sending them (capped by MAX_WAIT).
    pub fn take(&mut self, n: usize, now: Instant) -> Duration {
        self.refill(now);
        self.tokens -= n as f64;
        if self.tokens >= 0.0 {
            return Duration::ZERO;
        }
        let wait = Duration::from_secs_f64(-self.tokens / self.rate);
        wait.min(MAX_WAIT)
    }

    pub fn idle_since(&self) -> Instant {
        self.last
    }
}

/// Every company bucket of this engine, keyed by the company id (or "u:" + the person when the door does not name the company).
pub struct Buckets {
    map: Mutex<HashMap<String, Bucket>>,
}

impl Buckets {
    pub fn new() -> Buckets {
        Buckets { map: Mutex::new(HashMap::new()) }
    }

    /// Reserve `n` bytes for `key` at `rate`; returns the wait. Never panics, a poisoned lock is taken over.
    pub fn take(&self, key: &str, rate_bps: u64, n: usize, now: Instant) -> Duration {
        let mut m = self.map.lock().unwrap_or_else(|p| p.into_inner());
        if !m.contains_key(key) && m.len() >= MAX_BUCKETS {
            // remove the bucket that has been idle the longest
            if let Some(old) = m.iter().min_by_key(|(_, b)| b.idle_since()).map(|(k, _)| k.clone()) {
                m.remove(&old);
            }
        }
        m.entry(key.to_string()).or_insert_with(|| Bucket::new(rate_bps, now)).take(n, now)
    }

    pub fn len(&self) -> usize {
        self.map.lock().unwrap_or_else(|p| p.into_inner()).len()
    }
}

/// A company id or a person id is a lowercase uuid; anything else never becomes a bucket key.
pub fn key_of(org: &str, uid: &str) -> Option<String> {
    fn uuid(s: &str) -> bool {
        s.len() == 36
            && s.bytes().enumerate().all(|(i, c)| if [8, 13, 18, 23].contains(&i) { c == b'-' } else { c.is_ascii_hexdigit() })
    }
    if uuid(org) {
        Some(org.to_ascii_lowercase())
    } else if uuid(uid) {
        Some(format!("u:{}", uid.to_ascii_lowercase()))
    } else {
        None
    }
}

/// The slices of a buffer that is sent with pacing (each at most SLICE bytes, in order, nothing lost).
pub fn slices(len: usize) -> Vec<(usize, usize)> {
    let mut v = Vec::new();
    let mut a = 0;
    while a < len {
        let b = (a + SLICE).min(len);
        v.push((a, b));
        a = b;
    }
    v
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_a_large_file_at_100_percent_is_slowed() {
        for l in ["ok", "70", "85", "unknown", "", "1000", "100 "] {
            assert!(!slowed(l, 10_000_000_000), "{l} must never slow");
        }
        assert!(!slowed("100", BIG_BYTES - 1));
        assert!(slowed("100", BIG_BYTES));
        assert!(slowed("100", 5_000_000_000));
        assert_eq!(level_ok("weird"), "unknown");
        assert_eq!(level_ok("100"), "100");
    }

    #[test]
    fn the_bucket_keeps_the_company_rate_over_time() {
        let t0 = Instant::now();
        let mut b = Bucket::new(SLOW_BPS, t0);
        // first second: the full depth goes at once
        assert_eq!(b.take(SLOW_BPS as usize, t0), Duration::ZERO);
        // the next 4 MB must wait about 3.2 s (capped by MAX_WAIT only when larger)
        let w = b.take(4_000_000, t0);
        assert!((w.as_secs_f64() - 3.2).abs() < 0.01, "{w:?}");
        // send 100 slices back to back with the waits honoured: the average stays at the rate
        let mut now = t0 + w;
        let mut sent = 0u64;
        for _ in 0..100 {
            let w = b.take(SLICE, now);
            now += w;
            sent += SLICE as u64;
        }
        let secs = now.duration_since(t0 + Duration::from_secs_f64(3.2)).as_secs_f64();
        let rate = sent as f64 / secs;
        assert!(rate <= SLOW_BPS as f64 * 1.01, "rate {rate}");
        assert!(rate >= SLOW_BPS as f64 * 0.95, "rate {rate}");
    }

    #[test]
    fn idle_time_never_builds_more_than_one_second() {
        let t0 = Instant::now();
        let mut b = Bucket::new(SLOW_BPS, t0);
        let _ = b.take(SLOW_BPS as usize, t0);
        let later = t0 + Duration::from_secs(3600);
        assert_eq!(b.take(SLOW_BPS as usize, later), Duration::ZERO);
        assert!(b.take(SLOW_BPS as usize, later) > Duration::from_millis(900));
    }

    #[test]
    fn one_slice_never_waits_past_the_cap() {
        let t0 = Instant::now();
        let mut b = Bucket::new(SLOW_BPS, t0);
        let w = b.take(500_000_000, t0);
        assert_eq!(w, MAX_WAIT);
        assert!(MAX_WAIT < Duration::from_secs(120));
    }

    #[test]
    fn parallel_parts_of_one_company_share_one_bucket() {
        let all = Buckets::new();
        let t0 = Instant::now();
        let org = "0b8e1c2a-1111-4222-8333-444455556666";
        let mut total = Duration::ZERO;
        for _ in 0..4 {
            total = all.take(org, SLOW_BPS, 2_500_000, t0);
        }
        // 10 MB reserved at once by four parts: the last waits for 9 MB beyond the first second's 1.25 MB
        assert!((total.as_secs_f64() - 7.0).abs() < 0.01, "{total:?}");
        // another company is not slowed by the first
        assert_eq!(all.take("9b8e1c2a-1111-4222-8333-444455556666", SLOW_BPS, 1_000_000, t0), Duration::ZERO);
        assert_eq!(all.len(), 2);
    }

    #[test]
    fn the_bucket_list_never_grows_past_its_cap() {
        let all = Buckets::new();
        let t0 = Instant::now();
        for i in 0..(MAX_BUCKETS + 10) {
            let k = format!("{:08x}-0000-4000-8000-000000000000", i);
            let _ = all.take(&k, SLOW_BPS, 1, t0 + Duration::from_millis(i as u64));
        }
        assert_eq!(all.len(), MAX_BUCKETS);
    }

    #[test]
    fn keys_are_only_uuids() {
        assert_eq!(key_of("0B8E1C2A-1111-4222-8333-444455556666", "").as_deref(), Some("0b8e1c2a-1111-4222-8333-444455556666"));
        assert_eq!(key_of("", "0b8e1c2a-1111-4222-8333-444455556666").as_deref(), Some("u:0b8e1c2a-1111-4222-8333-444455556666"));
        assert_eq!(key_of("x", "y"), None);
        assert_eq!(key_of("0b8e1c2a-1111-4222-8333-44445555666g", ""), None);
    }

    #[test]
    fn slices_cover_every_byte_once() {
        for len in [0usize, 1, SLICE - 1, SLICE, SLICE + 1, 8 * 1024 * 1024 + 5] {
            let s = slices(len);
            let sum: usize = s.iter().map(|(a, b)| b - a).sum();
            assert_eq!(sum, len);
            assert!(s.windows(2).all(|w| w[0].1 == w[1].0));
            assert!(s.iter().all(|(a, b)| b - a <= SLICE && b > a));
        }
    }

    #[test]
    fn words_are_plain() {
        let w = slow_words("2027-01-01");
        assert!(w.contains("until 2027-01-01"));
        assert!(slow_words("bad").contains("until the month resets"));
        let l = w.to_lowercase();
        for bad in ["quic", "rust", "sql", "http", "token", "bucket", "webtransport", "blocked", "billed"] {
            assert!(!l.contains(bad), "{bad}");
        }
    }
}
