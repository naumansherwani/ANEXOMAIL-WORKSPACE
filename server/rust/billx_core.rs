// billx_core — Batch C1: billing ke PADHNE wale / jodne wale chhote raaste (paisa BANANE wale nahi). std-only.
// Bun twin: server/routes/billing-sync.ts (GET /state, GET /state-health, POST /claim-guest, POST /settle).
// B1 (20 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): billing.settle moved here as a READ ONLY door (see settle_view).
// Paisa banane wale (intent, change-plan, guest-intent, cron sync, pull-truth) C2 hain — founder ki ijazat + shadow-mode ke baad.

pub const PROCS: [&str; 6] = ["billing.state", "billing.stateHealth", "billing.claimGuest", "billing.settle", "billing.intent", "billing.changePlan"];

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


// ---------------------------------------------------------------------------
// B3 + B4 (20 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): open a checkout.
// The product list is the SAME as server/config/billing-products.ts (personal products retired 2 Nov 2026).
// The price itself is checked again in SQL (billing_price_book inside billing_intent_open) and the product id
// again inside the Polar engine (its own list must equal the intent's product id): three locks, one truth.
// ---------------------------------------------------------------------------
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Product {
    pub key: &'static str,
    pub product_id: &'static str,
    pub kind: &'static str,
    pub plan: Option<&'static str>,
    pub band: Option<&'static str>,
    pub cycle: Option<&'static str>,
    pub amount_gbp: i64,
}

const fn p(key: &'static str, product_id: &'static str, kind: &'static str, plan: Option<&'static str>, band: Option<&'static str>, cycle: Option<&'static str>, amount_gbp: i64) -> Product {
    Product { key, product_id, kind, plan, band, cycle, amount_gbp }
}

pub const PRODUCTS: [Product; 13] = [
    p("POLAR_PRODUCT_PLAN_BASIC_MONTHLY", "5e1c7b50-fee5-4214-873c-ad9f350476d9", "plan", Some("basic"), None, Some("monthly"), 40),
    p("POLAR_PRODUCT_PLAN_BASIC_YEARLY", "d3642ce7-a750-484c-940f-eb39039ed9c2", "plan", Some("basic"), None, Some("yearly"), 440),
    p("POLAR_PRODUCT_PLAN_PRO_MONTHLY", "df1aa320-346f-451b-a16a-e737c0703e12", "plan", Some("pro"), None, Some("monthly"), 105),
    p("POLAR_PRODUCT_PLAN_PRO_YEARLY", "7d87a72e-6be6-4aa2-86d6-5eca3d448956", "plan", Some("pro"), None, Some("yearly"), 1155),
    p("POLAR_PRODUCT_PLAN_BUSINESS_MONTHLY", "b12be1b1-a02d-4701-9475-08e796d99b69", "plan", Some("business"), None, Some("monthly"), 360),
    p("POLAR_PRODUCT_PLAN_BUSINESS_YEARLY", "7a1d5445-92c5-4472-81a3-4820b8579854", "plan", Some("business"), None, Some("yearly"), 3600),
    p("POLAR_PRODUCT_PLAN_BUSINESS_PRO_MONTHLY", "3a1e1699-59c0-4334-8be0-d4b08a1202d1", "plan", Some("business_pro"), None, Some("monthly"), 2850),
    p("POLAR_PRODUCT_PLAN_BUSINESS_PRO_YEARLY", "80bca014-b832-474e-bd3e-084a04453de0", "plan", Some("business_pro"), None, Some("yearly"), 28500),
    p("POLAR_PRODUCT_MOVEIN_1_5", "fdcdabc2-9e50-4e4b-91d4-45e4128ef829", "movein", None, Some("1-5"), None, 568),
    p("POLAR_PRODUCT_MOVEIN_6_15", "a9d1bec3-0d5f-4b9b-ae1c-993efde66da2", "movein", None, Some("6-15"), None, 1670),
    p("POLAR_PRODUCT_MOVEIN_16_29", "c7b502c5-ff75-4138-b34d-25d94878fe79", "movein", None, Some("16-29"), None, 2210),
    p("POLAR_PRODUCT_MOVEIN_30PLUS", "f3ff5002-b55f-45b5-b0b9-d80c1f33d3c8", "movein", None, Some("30plus"), None, 3350),
    p("POLAR_PRODUCT_PRIORITY_SUPPORT", "8f6d7c8e-1722-421f-b28c-2a031f63731d", "support", None, None, Some("monthly"), 790),
];

pub fn product(key: &str) -> Option<Product> {
    let k = key.trim();
    PRODUCTS.iter().copied().find(|p| p.key == k)
}

/// The engine door all checkouts go through (signed, HMAC-SHA256, the same canonical text as pcp.rs).
pub const INTENT_PATH: &str = "/api/v1/checkout/intent";

pub fn canonical(method: &str, path: &str, ts: i64, nonce: &str, body_sha256_hex: &str) -> String {
    format!("v1\n{}\n{}\n{}\n{}\n{}", method.to_ascii_uppercase(), path, ts, nonce, body_sha256_hex)
}

pub fn hex(bytes: &[u8]) -> String {
    const H: &[u8; 16] = b"0123456789abcdef";
    let mut s = String::with_capacity(bytes.len() * 2);
    for b in bytes {
        s.push(H[(b >> 4) as usize] as char);
        s.push(H[(b & 15) as usize] as char);
    }
    s
}

/// 32 hex characters, unique per call (time + counter + process id), inside pcp's 16..64 window.
pub fn nonce(nanos: u128, counter: u64) -> String {
    format!("{:016x}{:08x}{:08x}", (nanos as u64) ^ ((nanos >> 64) as u64), counter as u32, std::process::id())
}

/// Only Polar's own checkout page goes back to the browser (the screen also accepts only https://polar.sh/).
pub fn checkout_url_ok(url: &str) -> bool {
    let Some(rest) = url.strip_prefix("https://") else { return false };
    let host = rest.split(['/', '?', '#']).next().unwrap_or("");
    !host.contains('@') && !host.contains(':') && (host == "polar.sh" || host.ends_with(".polar.sh"))
}

/// The engine's refusal in plain words. After the intent is opened NO answer may be one the browser
/// would send on to the old Bun route (404, 501, 502, 503): that would open a second checkout.
/// So everything here is 409, 422, 429 or 500.
pub fn engine_refusal(code: &str) -> (u16, &'static str, &'static str) {
    match code {
        "checkout_paused" => (409, "checkout_paused", "Checkout is paused for a moment. Please try again shortly."),
        "intent_not_open" | "intent_expired" | "checkout_expired" => (409, "checkout_expired", "This checkout has expired. Please choose your plan again."),
        "checkout_already_used" => (409, "checkout_already_used", "This checkout has already been used. Please check Billing."),
        "product_mismatch" => (422, "product_mismatch", "This plan cannot be bought right now. Please contact resolved@anexomail.com."),
        "env_mismatch" | "polar_token_missing" => (500, "checkout_unavailable", "Checkout is not available right now. Please try again later."),
        _ => (500, "checkout_unavailable", "Checkout is not available right now. Please try again later."),
    }
}

/// A status the browser must never pass on to Bun once an intent exists.
pub fn never_fallback(status: u16) -> u16 {
    if matches!(status, 404 | 501 | 502 | 503) || status == 0 { 500 } else { status }
}

// ---------------------------------------------------------------------------
// B5 (21 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): change plan (upgrade or downgrade). Bun twin POST /api/billing/change-plan.
// HIS RULE (13 Oct 2026, E22): the new package is paid in FULL from the start, no credit for the old one, the old subscription
// is closed by the Polar engine's replace loop ONLY after the new one is active. Checkout left = old plan untouched.
// NO REFUND is offered anywhere in this door.
// ---------------------------------------------------------------------------

/// A plan product only (Move-In and Priority Support are never a "plan change").
pub fn plan_product(key: &str) -> Option<Product> {
    product(key).filter(|p| p.kind == "plan")
}

/// The product of a Polar product id, from the same list.
pub fn product_by_id(id: &str) -> Option<Product> {
    let k = id.trim();
    PRODUCTS.iter().copied().find(|p| p.product_id == k)
}

/// A Polar subscription id: plain id shape only (it goes into a PostgREST filter).
pub fn sub_id_ok(t: &str) -> Option<String> {
    checkout_id_ok(t)
}

#[derive(Debug, Clone, PartialEq)]
pub enum ChangeStep {
    /// No active PLAN subscription: an ordinary first checkout, nothing to replace.
    First,
    /// Already on exactly this product: nothing to buy.
    Unchanged(String),
    /// A full-price checkout that replaces this subscription after the new one is active.
    Replace(String),
}

/// `active` = (subscription id, product id) of the account's ACTIVE subscriptions, newest first.
/// LOOPHOLE CLOSED (Bun read only the newest active subscription of ANY kind: an active Priority Support subscription newer
/// than the plan made Bun think there was no plan, so it opened a first checkout and the old plan kept billing too).
/// Here only PLAN subscriptions count, the newest one wins; a malformed id counts as no subscription for that row.
pub fn change_step(target: &Product, active: &[(String, String)]) -> ChangeStep {
    for (sid, pid) in active {
        let Some(sid) = sub_id_ok(sid) else { continue };
        match product_by_id(pid) {
            Some(cur) if cur.kind == "plan" => {
                return if cur.product_id == target.product_id { ChangeStep::Unchanged(sid) } else { ChangeStep::Replace(sid) };
            }
            _ => continue,
        }
    }
    ChangeStep::First
}

/// UTC time as an ISO 8601 text (for done_at), from seconds since 1970. No outside crate.
pub fn iso_utc(secs: i64) -> String {
    let days = secs.div_euclid(86_400);
    let rem = secs.rem_euclid(86_400);
    let (h, m, s) = (rem / 3600, (rem % 3600) / 60, rem % 60);
    // civil from days (Howard Hinnant)
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let mut y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let mo = if mp < 10 { mp + 3 } else { mp - 9 };
    if mo <= 2 {
        y += 1;
    }
    format!("{y:04}-{mo:02}-{d:02}T{h:02}:{m:02}:{s:02}Z")
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names() {
        assert!(owns_name("billing.state"));
        assert!(owns_name("billing.stateHealth"));
        assert!(owns_name("billing.claimGuest"));
        assert!(owns_name("billing.intent"));
        assert!(!owns_name("billing.guestIntent"));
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

    #[test]
    fn product_lookup() {
        assert!(product(" POLAR_PRODUCT_PLAN_PRO_MONTHLY ").is_some());
        assert!(product("POLAR_PRODUCT_PLAN_PERSONAL").is_none());
        assert_eq!(product("POLAR_PRODUCT_PLAN_BUSINESS_PRO_YEARLY").map(|p| p.amount_gbp), Some(28500));
    }
    #[test]
    fn signing_text_equals_the_engine_rule() {
        assert_eq!(canonical("post", INTENT_PATH, 7, "n", "h"), "v1\nPOST\n/api/v1/checkout/intent\n7\nn\nh");
        assert_eq!(hex(&[0, 255, 16]), "00ff10");
        let n = nonce(123456789, 9);
        assert_eq!(n.len(), 32);
        assert_ne!(n, nonce(123456789, 10));
    }
    #[test]
    fn only_polar_pages_and_no_fallback_after_the_intent() {
        assert!(checkout_url_ok("https://polar.sh/checkout/x") && checkout_url_ok("https://sandbox.polar.sh/c"));
        for bad in ["http://polar.sh/x", "https://polar.sh.evil.com/x", "https://evil.com/polar.sh", "https://a@polar.sh/", "https://polar.sh:444/"] {
            assert!(!checkout_url_ok(bad), "{bad}");
        }
        for s in [0u16, 404, 501, 502, 503] {
            assert_eq!(never_fallback(s), 500);
        }
        assert_eq!(never_fallback(409), 409);
        for code in ["checkout_paused", "intent_not_open", "checkout_already_used", "product_mismatch", "env_mismatch", "polar_unreachable", "x"] {
            let (st, _, msg) = engine_refusal(code);
            assert_eq!(never_fallback(st), st, "{code}");
            assert!(!msg.to_ascii_lowercase().contains("refund"), "no refund is offered");
        }
    }
    #[test]
    fn b5_change_plan() {
        assert!(owns_name("billing.changePlan"));
        let pro = plan_product("POLAR_PRODUCT_PLAN_PRO_MONTHLY").unwrap();
        assert!(plan_product("POLAR_PRODUCT_PRIORITY_SUPPORT").is_none());
        assert!(plan_product("POLAR_PRODUCT_MOVEIN_1_5").is_none());
        let basic_id = "5e1c7b50-fee5-4214-873c-ad9f350476d9".to_string();
        let support_id = "8f6d7c8e-1722-421f-b28c-2a031f63731d".to_string();
        assert_eq!(change_step(&pro, &[]), ChangeStep::First);
        // newest active is Priority Support: Bun missed the plan, here the plan still counts
        let subs = vec![("sub_support".to_string(), support_id.clone()), ("sub_basic".to_string(), basic_id.clone())];
        assert_eq!(change_step(&pro, &subs), ChangeStep::Replace("sub_basic".into()));
        assert_eq!(change_step(&pro, &[("sub_pro".into(), pro.product_id.to_string())]), ChangeStep::Unchanged("sub_pro".into()));
        assert_eq!(change_step(&pro, &[("bad id&x".into(), basic_id.clone())]), ChangeStep::First);
        assert_eq!(change_step(&pro, &[("sub_s".into(), support_id)]), ChangeStep::First);
        assert_eq!(change_step(&pro, &[("sub_u".into(), "unknown".into())]), ChangeStep::First);
        assert_eq!(iso_utc(0), "1970-01-01T00:00:00Z");
        assert_eq!(iso_utc(1_797_811_200), "2026-12-21T00:00:00Z");
        assert_eq!(iso_utc(951_782_400), "2000-02-29T00:00:00Z");
    }
}
