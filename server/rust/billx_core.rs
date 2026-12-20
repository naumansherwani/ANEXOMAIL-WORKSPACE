// billx_core — Batch C1: billing ke PADHNE wale / jodne wale chhote raaste (paisa BANANE wale nahi). std-only.
// Bun twin: server/routes/billing-sync.ts (GET /state, GET /state-health, POST /claim-guest, POST /settle).
// B1 (20 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): billing.settle moved here as a READ ONLY door (see settle_view).
// Paisa banane wale (intent, change-plan, guest-intent, cron sync, pull-truth) C2 hain — founder ki ijazat + shadow-mode ke baad.

pub const PROCS: [&str; 4] = ["billing.state", "billing.stateHealth", "billing.claimGuest", "billing.settle"];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

/// Guest token: 8..=200 chars, sirf alnum - _ . (PostgREST/rpc body mein jata hai, phir bhi galat shakal pehle hi rok do).
pub fn guest_token_ok(t: &str) -> Option<String> {
    let s = t.trim();
    if s.len() >= 8 && s.len() <= 200 && s.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_' | '.')) {
        Some(s.to_string())
    } else {
        None
    }
}

/// state-health sirf founder ke liye (Bun mein koi bhi login wala dekh sakta tha — loophole).
pub fn health_allowed(is_founder: bool) -> bool {
    is_founder
}

/// B1 (his 20 Dec 2026 word): the "checkout done?" door is READ ONLY. It never asks Polar and never confirms a payment
/// (the old billing_intent_confirm had none of the E250 checks). Only the Polar engine (P1 signed message, P3 poll) switches an account on.
/// Returns (settled, verifying): verifying = open, paid or stuck, the engine has not switched the account on yet.
pub fn settle_view(state: &str) -> (bool, bool) {
    match state {
        "entitled" => (true, false),
        "open" | "paid" | "stuck" => (false, true),
        _ => (false, false),
    }
}

/// checkout_id: plain id shape only (it goes into a PostgREST filter).
pub fn checkout_id_ok(t: &str) -> Option<String> {
    let s = t.trim();
    if !s.is_empty() && s.len() <= 200 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_') {
        Some(s.to_string())
    } else {
        None
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names() {
        assert!(owns_name("billing.state"));
        assert!(owns_name("billing.stateHealth"));
        assert!(owns_name("billing.claimGuest"));
        assert!(!owns_name("billing.intent"));
        assert!(owns_name("billing.settle"));
    }
    #[test]
    fn settle_is_read_only_view() {
        assert_eq!(settle_view("entitled"), (true, false));
        assert_eq!(settle_view("paid"), (false, true));
        assert_eq!(settle_view("stuck"), (false, true));
        assert_eq!(settle_view("open"), (false, true));
        assert_eq!(settle_view("abandoned"), (false, false));
        assert_eq!(settle_view(""), (false, false));
        assert_eq!(checkout_id_ok(" ch_123-A_b ").as_deref(), Some("ch_123-A_b"));
        assert!(checkout_id_ok("").is_none());
        assert!(checkout_id_ok("a=b&c").is_none());
    }
    #[test]
    fn tokens() {
        assert_eq!(guest_token_ok(" abcdef12-_. ").as_deref(), Some("abcdef12-_."));
        assert!(guest_token_ok("short").is_none());
        assert!(guest_token_ok("bad token with spaces!!").is_none());
        assert!(guest_token_ok(&"a".repeat(201)).is_none());
        assert!(guest_token_ok("").is_none());
    }
    #[test]
    fn health_gate() {
        assert!(health_allowed(true));
        assert!(!health_allowed(false));
    }
}
