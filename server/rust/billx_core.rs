// billx_core — Batch C1: billing ke PADHNE wale / jodne wale chhote raaste (paisa BANANE wale nahi). std-only.
// Bun twin: server/routes/billing-sync.ts (GET /state, GET /state-health, POST /claim-guest, POST /settle).
// B1 (20 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): billing.settle moved here as a READ ONLY door (see settle_view).
// Paisa banane wale (intent, change-plan, guest-intent, cron sync, pull-truth) C2 hain — founder ki ijazat + shadow-mode ke baad.

pub const PROCS: [&str; 9] = ["billing.state", "billing.stateHealth", "billing.claimGuest", "billing.settle", "billing.intent", "billing.changePlan",
    "billing.receipts", "billing.receipt", "billing.rhythm"];

// PAYMENT RECEIPTS (21 Dec 2026, his words "YEH PURI JITNE PACKAGES UN KI RASEED KE LIYE BANAO POLAR SE CONNECTED DIRECTLY RAKHO"; SQL E250 section 7c):
// the customer's own payment receipts, every package. The head the Polar engine signed is statement path POLAR_HEAD_PATH, nonce = the first 32 hex of the
// root, body = "size\nroot\nlast512" (equal to journal.rs sign_db_head and E250 billing_paid_receipt_for250); the browser kernel checks it with Polar's key.
pub const POLAR_HEAD_PATH: &str = "/polar/billing-head";

/// A uuid in its plain 8-4-4-4-12 lowercase/uppercase hex shape (the intent id of a receipt).
pub fn intent_id_ok(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36
        && b.iter().enumerate().all(|(i, c)| if matches!(i, 8 | 13 | 18 | 23) { *c == b'-' } else { c.is_ascii_hexdigit() })
}

/// The receipt line asked for: none (the newest confirm line) or a positive line number below the proof limit.
pub fn receipt_line_ok(seq: Option<i64>) -> bool {
    match seq {
        None => true,
        Some(n) => (1..=100_000).contains(&n),
    }
}

/// The body the Polar engine signs for an E250 head.
pub fn polar_head_body(size: i64, root: &str, last512: &str) -> String {
    format!("{size}\n{root}\n{last512}")
}

/// The answer status of a receipt refusal from E250 (plain words; never a technology word on the screen).
pub fn receipt_refusal(code: &str) -> (u16, &'static str, &'static str) {
    match code {
        "not_signed_yet" => (409, "not_signed_yet", "This receipt is being signed. Please try again in a moment."),
        "key_unknown" => (409, "not_signed_yet", "This receipt is being signed. Please try again in a moment."),
        _ => (404, "not_found", "We could not find this receipt in your account."),
    }
}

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

/// G11 (21 Dec 2026, his word "G11 SHURU KERO ... ONE GO MAIN"): a paid or stuck payment that the engine has not switched on after this many minutes is LATE.
/// It is the same number as the engine alert (billing_paid_verifying250(15), activate.rs) so the customer line and the alert agree.
pub const VERIFYING_LATE_MINUTES: u64 = 15;

/// Days since 1970-01-01 of a calendar day (proleptic Gregorian, Howard Hinnant's civil-days algorithm), None for an impossible day.
fn civil_days(y: i64, m: i64, d: i64) -> Option<i64> {
    if !(1970..=9999).contains(&y) || !(1..=12).contains(&m) || d < 1 {
        return None;
    }
    let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    let dim = [31, if leap { 29 } else { 28 }, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][(m - 1) as usize];
    if d > dim {
        return None;
    }
    let y2 = if m <= 2 { y - 1 } else { y };
    let era = y2 / 400;
    let yoe = y2 - era * 400;
    let doy = (153 * (if m > 2 { m - 3 } else { m + 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    Some(era * 146097 + doe - 719468)
}

/// Seconds since 1970 of a database timestamp: "2026-12-21T05:31:02.123456+00:00", "...Z" or "2026-12-21 05:31:02+00". Any other shape is None
/// (a timestamp we cannot read is never taken as "late").
pub fn rfc3339_epoch(t: &str) -> Option<i64> {
    let b = t.trim().as_bytes();
    if b.len() < 20 || !b.iter().all(|c| c.is_ascii()) {
        return None;
    }
    let num = |a: usize, z: usize| -> Option<i64> {
        let s = std::str::from_utf8(&b[a..z]).ok()?;
        if s.bytes().all(|c| c.is_ascii_digit()) { s.parse().ok() } else { None }
    };
    if b[4] != b'-' || b[7] != b'-' || (b[10] != b'T' && b[10] != b' ') || b[13] != b':' || b[16] != b':' {
        return None;
    }
    let (y, mo, d, hh, mi, ss) = (num(0, 4)?, num(5, 7)?, num(8, 10)?, num(11, 13)?, num(14, 16)?, num(17, 19)?);
    if hh > 23 || mi > 59 || ss > 60 {
        return None;
    }
    let mut i = 19;
    if i < b.len() && b[i] == b'.' {
        i += 1;
        let start = i;
        while i < b.len() && b[i].is_ascii_digit() {
            i += 1;
        }
        if i == start {
            return None;
        }
    }
    let off: i64 = match b.get(i) {
        Some(b'Z') | Some(b'z') if i + 1 == b.len() => 0,
        Some(sign @ (b'+' | b'-')) => {
            let rest = &b[i + 1..];
            let (oh, om) = match rest.len() {
                2 => (num(i + 1, i + 3)?, 0),
                4 => (num(i + 1, i + 3)?, num(i + 3, i + 5)?),
                5 if rest[2] == b':' => (num(i + 1, i + 3)?, num(i + 4, i + 6)?),
                _ => return None,
            };
            if oh > 14 || om > 59 {
                return None;
            }
            let v = oh * 3600 + om * 60;
            if *sign == b'+' { v } else { -v }
        }
        _ => return None,
    };
    Some(civil_days(y, mo, d)? * 86400 + hh * 3600 + mi * 60 + ss - off)
}

/// Whole minutes this payment has waited, ONLY while the engine owes the switch-on (state paid or stuck, the same two states as the engine alert in
/// E250 billing_paid_verifying250). An open checkout, an entitled one and an abandoned one never wait (None); a clock that reads before the stamp is 0.
pub fn waiting_minutes(state: &str, updated_at: &str, now_epoch: i64) -> Option<u64> {
    if state != "paid" && state != "stuck" {
        return None;
    }
    let then = rfc3339_epoch(updated_at)?;
    Some(if now_epoch > then { ((now_epoch - then) / 60) as u64 } else { 0 })
}

/// G11 AUDIT (21 Dec 2026): E250 stamps updated_at again every time the engine re-checks a stuck payment (billing_paid_stuck, line "updated_at = now()"),
/// so counting only from updated_at made the wait start again and the customer line vanish and come back. The wait is counted from the EARLIEST
/// readable stamp: the first paid signal of this intent kept in billing_paid_events250 (append-only, never moves), else updated_at.
pub fn waiting_minutes_since(state: &str, updated_at: &str, first_paid_at: &str, now_epoch: i64) -> Option<u64> {
    let a = waiting_minutes(state, updated_at, now_epoch);
    let b = waiting_minutes(state, first_paid_at, now_epoch);
    match (a, b) {
        (Some(x), Some(y)) => Some(x.max(y)),
        (x, None) => x,
        (None, y) => y,
    }
}

/// The customer line is shown from VERIFYING_LATE_MINUTES on, never before.
pub fn is_late(waiting: Option<u64>) -> bool {
    matches!(waiting, Some(m) if m >= VERIFYING_LATE_MINUTES)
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

pub const PRODUCTS: [Product; 18] = [
    p("POLAR_PRODUCT_PLAN_BASIC_MONTHLY", "5e1c7b50-fee5-4214-873c-ad9f350476d9", "plan", Some("basic"), None, Some("monthly"), 40),
    p("POLAR_PRODUCT_PLAN_BASIC_YEARLY", "d3642ce7-a750-484c-940f-eb39039ed9c2", "plan", Some("basic"), None, Some("yearly"), 440),
    p("POLAR_PRODUCT_PLAN_PRO_MONTHLY", "df1aa320-346f-451b-a16a-e737c0703e12", "plan", Some("pro"), None, Some("monthly"), 105),
    p("POLAR_PRODUCT_PLAN_PRO_YEARLY", "7d87a72e-6be6-4aa2-86d6-5eca3d448956", "plan", Some("pro"), None, Some("yearly"), 1155),
    p("POLAR_PRODUCT_PLAN_BUSINESS_MONTHLY", "b12be1b1-a02d-4701-9475-08e796d99b69", "plan", Some("business"), None, Some("monthly"), 360),
    p("POLAR_PRODUCT_PLAN_BUSINESS_YEARLY", "7a1d5445-92c5-4472-81a3-4820b8579854", "plan", Some("business"), None, Some("yearly"), 3600),
    p("POLAR_PRODUCT_PLAN_BUSINESS_PRO_MONTHLY", "3a1e1699-59c0-4334-8be0-d4b08a1202d1", "plan", Some("business_pro"), None, Some("monthly"), 2850),
    p("POLAR_PRODUCT_PLAN_BUSINESS_PRO_YEARLY", "80bca014-b832-474e-bd3e-084a04453de0", "plan", Some("business_pro"), None, Some("yearly"), 28500),
    // 22 Dec 2026 (row 11 P8 AW-BILL, his product ids of 03:46): equal to server/config/billing-products.ts and the E256 price book.
    p("POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY", "44ba4f25-03ae-4993-b446-12a3ca855ea6", "plan", Some("business_premium"), None, Some("monthly"), 21000),
    p("POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY", "49dbf040-e3be-4b12-8ce8-e2dc2ad944e0", "plan", Some("business_premium"), None, Some("yearly"), 210000),
    p("POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY", "ed0708d6-9772-4991-9dce-8f76b01ea237", "plan", Some("business_max"), None, Some("monthly"), 125000),
    p("POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH", "5463349a-5ac6-4f41-8247-6fcba43b75c7", "plan", Some("business_max"), None, Some("six_monthly"), 562500),
    p("POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH", "ca01ff21-45fb-4293-bbbc-0ad8026a9ae4", "plan", Some("business_max"), None, Some("quarterly"), 281250),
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
    /// MAX RHYTHM (his 22 Dec 2026 03:46 word): a Business Max 3-month or 6-month period bought while another rhythm period is active.
    /// It never replaces (the paid period is never cut short); its months start after the paid-until date (E256).
    Stack,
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
                if is_max_rhythm(&cur) && is_max_rhythm(target) {
                    return ChangeStep::Stack;
                }
                return if cur.product_id == target.product_id { ChangeStep::Unchanged(sid) } else { ChangeStep::Replace(sid) };
            }
            _ => continue,
        }
    }
    ChangeStep::First
}

// ---------------------------------------------------------------------------
// MAX RHYTHM (22 Dec 2026, row 11 P8 AW-BILL; his 03:05 and 03:46 words). Business Max can be paid monthly (intact), every 3 months or every
// 6 months. STRICT ALTERNATION, MANDATORY: after a 3-month period the next long period must be 6 months; after a 6-month period it must be
// 3 months. The SAME rule lives in SQL E256 (max_rhythm_next_ok256, the wall on billing_intents and the switch-on); this copy refuses at the
// door before an intent is opened, so a direct call can not pass either.
// ---------------------------------------------------------------------------
pub const RHYTHM_QUARTERLY: &str = "quarterly";
pub const RHYTHM_SIX_MONTHLY: &str = "six_monthly";

/// A Business Max 3-month or 6-month product (Max monthly is not a rhythm product and is never touched).
pub fn is_max_rhythm(p: &Product) -> bool {
    p.kind == "plan" && p.plan == Some("business_max") && matches!(p.cycle, Some(RHYTHM_QUARTERLY) | Some(RHYTHM_SIX_MONTHLY))
}

/// The months a rhythm period gives (0 for anything else).
pub fn rhythm_months(cycle: &str) -> u32 {
    match cycle {
        RHYTHM_QUARTERLY => 3,
        RHYTHM_SIX_MONTHLY => 6,
        _ => 0,
    }
}

/// His alternation rule: no last period = either rhythm; after 3 months only 6; after 6 months only 3. An unknown last value refuses.
pub fn rhythm_next_ok(last: Option<&str>, target: &str) -> bool {
    match (last, target) {
        (_, t) if rhythm_months(t) == 0 => false,
        (None, _) => true,
        (Some(RHYTHM_QUARTERLY), RHYTHM_SIX_MONTHLY) => true,
        (Some(RHYTHM_SIX_MONTHLY), RHYTHM_QUARTERLY) => true,
        _ => false,
    }
}

/// The rhythm that must come next after `last` (None = no rule yet).
pub fn rhythm_next(last: Option<&str>) -> Option<&'static str> {
    match last {
        Some(RHYTHM_QUARTERLY) => Some(RHYTHM_SIX_MONTHLY),
        Some(RHYTHM_SIX_MONTHLY) => Some(RHYTHM_QUARTERLY),
        _ => None,
    }
}

/// The refusal in plain words (409, never a status the browser would send on to Bun).
pub fn rhythm_refusal(next: Option<&str>) -> (u16, &'static str, &'static str) {
    match next {
        Some(RHYTHM_SIX_MONTHLY) => (409, "rhythm_blocked", "Your last Business Max period was 3 months, so your next period is 6 months. You can pay it now in advance."),
        Some(RHYTHM_QUARTERLY) => (409, "rhythm_blocked", "Your last Business Max period was 6 months, so your next period is 3 months. You can pay it now in advance."),
        _ => (409, "rhythm_blocked", "This billing period can not be bought right now. Please contact resolved@anexomail.com."),
    }
}

/// The next rhythm named in the database's own refusal ("rhythm_blocked next six_monthly").
pub fn rhythm_next_in(e: &str) -> Option<&'static str> {
    if e.contains("next six_monthly") {
        Some(RHYTHM_SIX_MONTHLY)
    } else if e.contains("next quarterly") {
        Some(RHYTHM_QUARTERLY)
    } else {
        None
    }
}

/// A browser's time zone name ("Asia/Karachi"); anything that is not in that shape counts as UTC (the database checks the name again).
pub fn zone_ok(z: &str) -> &str {
    let ok = !z.is_empty() && z.len() <= 64 && z.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'/' | b'_' | b'-' | b'+'));
    if ok { z } else { "UTC" }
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

    #[test]
    fn g11_audit_wait_counts_from_the_first_paid_signal() {
        let t0 = 1_797_831_000; // 2026-12-21T05:30:00Z
        // re-checked 2 minutes ago, first paid signal 40 minutes ago: the wait is 40, not 2
        assert_eq!(waiting_minutes_since("stuck", "2026-12-21T06:08:00Z", "2026-12-21T05:30:00Z", t0 + 40 * 60), Some(40));
        assert!(is_late(waiting_minutes_since("stuck", "2026-12-21T06:08:00Z", "2026-12-21T05:30:00Z", t0 + 40 * 60)));
        // no paid signal kept: updated_at alone, as before
        assert_eq!(waiting_minutes_since("paid", "2026-12-21T05:30:00Z", "", t0 + 20 * 60), Some(20));
        // unreadable updated_at but a good signal stamp still counts
        assert_eq!(waiting_minutes_since("paid", "junk", "2026-12-21T05:30:00Z", t0 + 16 * 60), Some(16));
        // an entitled or open intent never waits, whatever the stamps say
        assert_eq!(waiting_minutes_since("entitled", "2026-12-21T05:30:00Z", "2026-12-21T05:30:00Z", t0 + 9999), None);
        assert_eq!(waiting_minutes_since("open", "", "2026-12-21T05:30:00Z", t0 + 9999), None);
    }

    #[test]
    fn g11_late_rule() {
        // epoch checks against known instants
        assert_eq!(rfc3339_epoch("1970-01-01T00:00:00Z"), Some(0));
        assert_eq!(rfc3339_epoch("2026-12-21T05:30:00+00:00"), Some(1_797_831_000));
        assert_eq!(rfc3339_epoch("2026-12-21 05:30:00+00"), Some(1_797_831_000));
        assert_eq!(rfc3339_epoch("2026-12-21T10:30:00.123456+05:00"), Some(1_797_831_000));
        assert_eq!(rfc3339_epoch("2026-12-21T00:30:00-05:00"), Some(1_797_831_000));
        assert_eq!(rfc3339_epoch("2028-02-29T00:00:00Z"), Some(1_835_395_200));
        // refusals: never read a bad stamp as late
        for bad in ["", "yesterday", "2026-13-01T00:00:00Z", "2026-02-30T00:00:00Z", "2027-02-29T00:00:00Z", "2026-12-21T24:00:00Z", "2026-12-21T05:30:00",
                    "2026-12-21T05:30:00+25:00", "2026-12-21T05:30:00.Z", "2026-12-21T05:30:00+0", "1969-12-31T23:59:59Z"] {
            assert_eq!(rfc3339_epoch(bad), None, "{bad}");
        }
        let t0 = 1_797_831_000;
        // only paid and stuck wait
        assert_eq!(waiting_minutes("paid", "2026-12-21T05:30:00Z", t0 + 14 * 60 + 59), Some(14));
        assert_eq!(waiting_minutes("paid", "2026-12-21T05:30:00Z", t0 + 15 * 60), Some(15));
        assert_eq!(waiting_minutes("stuck", "2026-12-21T05:30:00Z", t0 + 3 * 3600), Some(180));
        for s in ["open", "entitled", "abandoned", ""] {
            assert_eq!(waiting_minutes(s, "2026-12-21T05:30:00Z", t0 + 9999), None, "{s}");
        }
        assert_eq!(waiting_minutes("paid", "not a time", t0), None);
        assert_eq!(waiting_minutes("paid", "2026-12-21T05:30:00Z", t0 - 500), Some(0)); // clock before the stamp
        // the line: 14 no, 15 yes, nothing no
        assert!(!is_late(Some(14)) && is_late(Some(15)) && is_late(Some(900)) && !is_late(None));
        assert_eq!(VERIFYING_LATE_MINUTES, 15); // equal to billing_paid_verifying250(15) in activate.rs
    }
    use super::*;
    #[test]
    fn receipts_shapes_and_words() {
        assert!(owns_name("billing.receipts") && owns_name("billing.receipt") && !owns_name("billing.receipt.x"));
        assert!(intent_id_ok("e2500000-0000-4000-8000-0000000000a1") && !intent_id_ok("e2500000-0000-4000-8000-0000000000a") && !intent_id_ok("x' or 1=1"));
        assert!(receipt_line_ok(None) && receipt_line_ok(Some(3)) && !receipt_line_ok(Some(0)) && !receipt_line_ok(Some(100_001)));
        assert_eq!(polar_head_body(3, "ab", "cd"), "3\nab\ncd");
        assert_eq!(receipt_refusal("not_signed_yet").0, 409);
        assert_eq!(receipt_refusal("key_unknown").1, "not_signed_yet");
        assert_eq!(receipt_refusal("not_found").0, 404);
        assert_eq!(receipt_refusal("anything").0, 404);
        for (_, _, w) in [receipt_refusal("not_signed_yet"), receipt_refusal("x")] {
            for bad in ["SHA", "Ed25519", "Merkle", "kernel", "RFC", "Polar"] { assert!(!w.contains(bad)); }
        }
    }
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
    fn max_rhythm_rule() {
        assert!(owns_name("billing.rhythm"));
        let m3 = product("POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH").unwrap();
        let m6 = product("POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH").unwrap();
        let mm = product("POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY").unwrap();
        assert_eq!((m3.amount_gbp, m6.amount_gbp, mm.amount_gbp), (281250, 562500, 125000));
        assert!(is_max_rhythm(&m3) && is_max_rhythm(&m6) && !is_max_rhythm(&mm));
        assert!(!is_max_rhythm(&product("POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY").unwrap()));
        // the yearly total of his promise: 6 + 3 + 3 = 4 x 3-month prices = 1,125,000 = 9 monthly prices (3 months free)
        assert_eq!(m6.amount_gbp + 2 * m3.amount_gbp, 9 * mm.amount_gbp);
        assert_eq!(m3.amount_gbp * 4, 75 * mm.amount_gbp * 12 / 100);
        assert!(rhythm_next_ok(None, RHYTHM_QUARTERLY) && rhythm_next_ok(None, RHYTHM_SIX_MONTHLY));
        assert!(rhythm_next_ok(Some(RHYTHM_QUARTERLY), RHYTHM_SIX_MONTHLY));
        assert!(!rhythm_next_ok(Some(RHYTHM_QUARTERLY), RHYTHM_QUARTERLY));
        assert!(rhythm_next_ok(Some(RHYTHM_SIX_MONTHLY), RHYTHM_QUARTERLY));
        assert!(!rhythm_next_ok(Some(RHYTHM_SIX_MONTHLY), RHYTHM_SIX_MONTHLY));
        assert!(!rhythm_next_ok(Some("weird"), RHYTHM_QUARTERLY));
        assert!(!rhythm_next_ok(None, "monthly"));
        assert_eq!(rhythm_next(Some(RHYTHM_QUARTERLY)), Some(RHYTHM_SIX_MONTHLY));
        let (st, code, msg) = rhythm_refusal(Some(RHYTHM_SIX_MONTHLY));
        assert_eq!((never_fallback(st), code), (409, "rhythm_blocked"));
        assert!(!msg.to_ascii_lowercase().contains("refund"));
        assert_eq!(rhythm_next_in("{\"message\":\"rhythm_blocked next six_monthly\"}"), Some(RHYTHM_SIX_MONTHLY));
        assert_eq!((rhythm_next_in("rhythm_blocked next quarterly"), rhythm_next_in("rhythm_blocked: x")), (Some(RHYTHM_QUARTERLY), None));
        assert_eq!((zone_ok("Asia/Karachi"), zone_ok("a'; drop"), zone_ok("")), ("Asia/Karachi", "UTC", "UTC"));
        // rhythm to rhythm never replaces; monthly to a rhythm keeps his old replace rule
        assert_eq!(change_step(&m3, &[("sub_m6".into(), m6.product_id.to_string())]), ChangeStep::Stack);
        assert_eq!(change_step(&m6, &[("sub_m6".into(), m6.product_id.to_string())]), ChangeStep::Stack);
        assert_eq!(change_step(&m3, &[("sub_mm".into(), mm.product_id.to_string())]), ChangeStep::Replace("sub_mm".into()));
        // every product id is unique and every key appears once
        for (i, a) in PRODUCTS.iter().enumerate() {
            for b in &PRODUCTS[i + 1..] {
                assert!(a.key != b.key && a.product_id != b.product_id);
            }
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
