// billpub_core — B4 (20 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): checkout for a VISITOR (no sign-in), std-only rules.
// Bun twin: POST /api/public/billing/guest-intent (server/routes/billing-sync.ts). The product list, the signed engine call
// and the plain refusals are billx's (billx_core / billx_glue): one truth for both doors.
use std::collections::HashMap;

pub const PROCS: [&str; 1] = ["billing.guestIntent"];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

/// A visitor may open at most PER_ADDR checkouts in WINDOW_MS from one network address and the whole site at most
/// GLOBAL in the same window (the Bun route had no brake at all: every click wrote a guest intent row).
pub const WINDOW_MS: u64 = 10 * 60 * 1000;
pub const PER_ADDR: usize = 5;
pub const GLOBAL: usize = 300;

#[derive(Default)]
pub struct Brake {
    seen: HashMap<String, Vec<u64>>,
    all: Vec<u64>,
}

impl Brake {
    /// true = refused. A refused try is not counted (it writes nothing).
    pub fn refused(&mut self, addr: &str, now: u64) -> bool {
        let from = now.saturating_sub(WINDOW_MS);
        self.all.retain(|t| *t > from);
        if self.seen.len() > 50_000 {
            self.seen.retain(|_, v| v.iter().any(|t| *t > from));
        }
        let v = self.seen.entry(if addr.is_empty() { "unknown".into() } else { addr.to_string() }).or_default();
        v.retain(|t| *t > from);
        if v.len() >= PER_ADDR || self.all.len() >= GLOBAL {
            return true;
        }
        v.push(now);
        self.all.push(now);
        false
    }
}

/// The first forwarded hop Caddy wrote, only if it looks like an address (never trusted for anything but the brake).
pub fn client_addr(xff: &str) -> String {
    let a = xff.split(',').next().unwrap_or("").trim();
    if !a.is_empty() && a.len() <= 45 && a.bytes().all(|b| b.is_ascii_hexdigit() || b == b'.' || b == b':') {
        a.to_string()
    } else {
        String::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names() {
        assert!(owns_name("billing.guestIntent"));
        assert!(!owns_name("billing.intent"));
    }
    #[test]
    fn brake_per_address_and_site() {
        let mut b = Brake::default();
        for i in 0..PER_ADDR as u64 {
            assert!(!b.refused("1.2.3.4", 1000 + i));
        }
        assert!(b.refused("1.2.3.4", 2000));
        assert!(!b.refused("5.6.7.8", 2000));
        assert!(!b.refused("1.2.3.4", 2000 + WINDOW_MS));
        let mut g = Brake::default();
        for i in 0..GLOBAL as u64 {
            assert!(!g.refused(&format!("10.0.{}.{}", i / 200, i % 200), 5000));
        }
        assert!(g.refused("9.9.9.9", 5001));
    }
    #[test]
    fn addresses() {
        assert_eq!(client_addr("203.0.113.7, 10.0.0.1"), "203.0.113.7");
        assert_eq!(client_addr("2001:db8::1"), "2001:db8::1");
        assert_eq!(client_addr("evil<script>"), "");
    }
}
