// ============================================================================
// ANEXOMAIL - POLAR RUST PAYMENT ENGINE, NEW FILE checks.rs
// Row 11, phase P8 AW-BILL, sub-phases P5 (check before switching on) and P6
// (once only, right order). His 20 Dec 2026 03:22 PKT haan ("YEH SAB MERI HAAN
// HAI") and his 04:12 haan for P5 and P6 ("MERI HAAN HAI").
//
// NO TOUCH LAW: main.rs and pcp.rs are not changed by this file. It is a pure
// module (std only, no database, no network, no new crate). It is joined to
// the engine later by ONE added line in main.rs (mod checks;) and ONE added
// copy line in deploy.sh, at qadam 8 of the order (one engine install).
//
// PARITY WITH THE DATABASE: every rule here is the SAME rule as SQL E250
// (billing_paid_verdict250, billing_to_minor250, billing_marker_ok250,
// billing_env_ok250, billing_id_ok250, billing_currency_units250). The engine
// checks first (fast, no round trip), the database checks again (the wall).
// A test below holds the same table of cases that was run against E250.
//
// P6 facts from Polar's own docs (read 20 Dec 2026): delivery is retried,
// order is not guaranteed and duplicates happen, so the message id is the
// once-only key; subscription.canceled does NOT end access (it ends at the
// end of the paid period), subscription.revoked DOES end access; the docs do
// not say a refund ends access by itself, so a refund is recorded and alerted
// and the account runs to the end of its paid time (G8).
//
// RULE 52 COMBO: S=yes M=N/A L=yes. TECH-LAW CHECKED.
// ============================================================================

#![allow(dead_code)]

/// G2 verdict words, the same closed list as E250.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Verdict {
    Ok,
    ProductMismatch,
    PriceMismatch,
    CurrencyMismatch,
    AmountMissing,
    AmountMismatch,
}

impl Verdict {
    pub fn word(self) -> &'static str {
        match self {
            Verdict::Ok => "ok",
            Verdict::ProductMismatch => "product_mismatch",
            Verdict::PriceMismatch => "price_mismatch",
            Verdict::CurrencyMismatch => "currency_mismatch",
            Verdict::AmountMissing => "amount_missing",
            Verdict::AmountMismatch => "amount_mismatch",
        }
    }
    /// Only ok may switch an account on. Every other word = stuck for review.
    pub fn switches_on(self) -> bool {
        matches!(self, Verdict::Ok)
    }
}

/// What the intent expects (written when the checkout was opened).
pub struct Expected<'a> {
    pub product: Option<&'a str>,
    pub price: Option<&'a str>,
    pub minor: Option<i64>,
    pub currency: Option<&'a str>,
}

/// What Polar says was paid.
pub struct Got<'a> {
    pub product: Option<&'a str>,
    pub price: Option<&'a str>,
    pub minor: Option<i64>,
    pub currency: Option<&'a str>,
}

/// P5 / G2: the one verdict. Order: product, price, currency, amount in
/// minor units. Exactly the CASE of billing_paid_verdict250.
pub fn verdict(e: &Expected, g: &Got) -> Verdict {
    match (e.product, g.product) {
        (Some(a), Some(b)) if a != b => return Verdict::ProductMismatch,
        (Some(_), None) => return Verdict::ProductMismatch,
        _ => {}
    }
    if let Some(p) = e.price {
        if g.price.unwrap_or("") != p {
            return Verdict::PriceMismatch;
        }
    }
    let want = e.currency.unwrap_or("GBP").to_uppercase();
    let have = g.currency.unwrap_or("").to_uppercase();
    if want != have {
        return Verdict::CurrencyMismatch;
    }
    match (e.minor, g.minor) {
        (Some(a), Some(b)) if a == b => Verdict::Ok,
        (Some(_), Some(_)) => Verdict::AmountMismatch,
        _ => Verdict::AmountMissing,
    }
}

/// ISO 4217 minor-unit exponent, the same list as billing_currency_units250.
/// An unknown currency answers None: never a guess, never a fixed 100.
pub fn currency_exponent(currency: &str) -> Option<u32> {
    match currency.to_uppercase().as_str() {
        "GBP" | "USD" | "EUR" | "CHF" | "PKR" | "AED" | "SAR" | "CAD" | "AUD" => Some(2),
        "JPY" | "KRW" => Some(0),
        "BHD" | "KWD" | "OMR" | "JOD" | "TND" => Some(3),
        _ => None,
    }
}

/// billing_to_minor250 without floating point: "40.00" GBP -> 4000.
/// None when the currency is unknown, the text is not a plain non-negative
/// decimal, or it has more decimals than the currency allows (a fraction of
/// the smallest unit is refused, exactly as the SQL m <> trunc(m) rule).
pub fn to_minor(amount: &str, currency: &str) -> Option<i64> {
    let exp = currency_exponent(currency)?;
    let s = amount.trim();
    if s.is_empty() || s.starts_with('-') || s.starts_with('+') {
        return None;
    }
    let (int_part, frac_part) = match s.split_once('.') {
        Some((i, f)) => (i, f),
        None => (s, ""),
    };
    if int_part.is_empty() && frac_part.is_empty() {
        return None;
    }
    if !int_part.chars().all(|c| c.is_ascii_digit()) || !frac_part.chars().all(|c| c.is_ascii_digit()) {
        return None;
    }
    // Trailing zeros beyond the exponent are allowed (40.000 GBP = 4000),
    // a non-zero digit beyond the exponent is a fraction of a penny: refused.
    let frac_trim = frac_part.trim_end_matches('0');
    if frac_trim.len() > exp as usize {
        return None;
    }
    let mut frac = frac_trim.to_string();
    while frac.len() < exp as usize {
        frac.push('0');
    }
    let digits = format!("{}{}", if int_part.is_empty() { "0" } else { int_part }, frac);
    digits.parse::<i64>().ok()
}

/// G5 markers, the same closed list as billing_marker_ok250.
pub fn marker_ok(m: &str) -> bool {
    matches!(m, "arrived_via_event" | "recovered_via_poll" | "recovered_from_dead")
}

/// G10: sandbox and live, never anything else, never mixed.
pub fn env_ok(e: &str) -> bool {
    matches!(e, "live" | "sandbox")
}

/// G10: the engine's environment and the intent's environment must be equal.
pub fn env_same(engine: &str, intent: Option<&str>) -> bool {
    env_ok(engine) && intent.map(|i| i == engine).unwrap_or(true)
}

/// billing_id_ok250: ^[A-Za-z0-9_.:-]{1,120}$
pub fn id_ok(id: &str) -> bool {
    let n = id.len();
    (1..=120).contains(&n)
        && id.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'.' | b':' | b'-'))
}

// ---------------------------------------------------------------------------
// P6: once only, right order.
// ---------------------------------------------------------------------------

/// The Polar event kinds the engine acts on. Anything else is Other: kept in
/// the inbox as today, never switches an account on or off.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    OrderPaid,
    OrderRefunded,
    SubCreated,
    SubActive,
    SubUpdated,
    SubCanceled,
    SubUncanceled,
    SubRevoked,
    Other,
}

pub fn kind_of(event_type: &str) -> Kind {
    match event_type {
        "order.paid" => Kind::OrderPaid,
        "order.refunded" => Kind::OrderRefunded,
        "subscription.created" => Kind::SubCreated,
        "subscription.active" => Kind::SubActive,
        "subscription.updated" => Kind::SubUpdated,
        "subscription.canceled" => Kind::SubCanceled,
        "subscription.uncanceled" => Kind::SubUncanceled,
        "subscription.revoked" => Kind::SubRevoked,
        _ => Kind::Other,
    }
}

/// What the account's access becomes after this event.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Access {
    /// Switch on (through the database door, after the verdict is ok).
    On,
    /// Stays on until the end of the paid period (canceled, refund: G8).
    OnUntilPeriodEnd,
    /// Ends now (revoked).
    Off,
    /// Nothing changes for access.
    Unchanged,
}

pub fn access_after(k: Kind) -> Access {
    match k {
        Kind::OrderPaid | Kind::SubActive | Kind::SubUncanceled => Access::On,
        Kind::SubCanceled | Kind::OrderRefunded => Access::OnUntilPeriodEnd,
        Kind::SubRevoked => Access::Off,
        Kind::SubCreated | Kind::SubUpdated | Kind::Other => Access::Unchanged,
    }
}

/// What the engine already saw for ONE Polar subscription or order id
/// (G1: per object, never per account, so a customer who cancels and
/// subscribes again gets a new subscription id and is switched on).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Seen {
    /// Polar's own modified time of the last accepted event, in ms (G7).
    pub modified_ms: i64,
    pub kind: Kind,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Order {
    /// New or newer: act on it.
    Accept,
    /// The same object, same time, same kind: a retry. Nothing changes.
    Duplicate,
    /// Older than what was already seen: ignored (one chain line in E250).
    IgnoredOlder,
    /// The object was revoked: it never comes back (no paid after revoked).
    AfterFinal,
}

/// G1 + G7: only forward, by Polar's time, per object. Revoked is final.
pub fn only_forward(prev: Option<Seen>, modified_ms: i64, k: Kind) -> Order {
    let Some(p) = prev else { return Order::Accept };
    if p.modified_ms == modified_ms && p.kind == k {
        return Order::Duplicate;
    }
    if p.kind == Kind::SubRevoked {
        return Order::AfterFinal;
    }
    if modified_ms < p.modified_ms {
        return Order::IgnoredOlder;
    }
    Order::Accept
}

/// G6: the once-only key of one message. The message id Polar sends is the
/// same on every retry; the order id (when there is one) is kept for ever.
/// None when an id does not have the shape the database accepts, so a bad
/// message is refused before it reaches the door.
pub fn once_key<'a>(message_id: &'a str, order_id: Option<&'a str>) -> Option<(&'a str, Option<&'a str>)> {
    if !id_ok(message_id) {
        return None;
    }
    if let Some(o) = order_id {
        if !id_ok(o) {
            return None;
        }
    }
    Some((message_id, order_id))
}

// ---------------------------------------------------------------------------
// Tests. Run: rustc --edition 2024 --test checks.rs -o /tmp/checks && /tmp/checks
// ---------------------------------------------------------------------------
#[cfg(test)]
mod tests {
    use super::*;

    fn e<'a>(p: Option<&'a str>, pr: Option<&'a str>, m: Option<i64>, c: Option<&'a str>) -> Expected<'a> {
        Expected { product: p, price: pr, minor: m, currency: c }
    }
    fn g<'a>(p: Option<&'a str>, pr: Option<&'a str>, m: Option<i64>, c: Option<&'a str>) -> Got<'a> {
        Got { product: p, price: pr, minor: m, currency: c }
    }

    // The SAME table that was run against billing_paid_verdict250 (E250).
    #[test]
    fn verdict_equals_e250_table() {
        let cases: Vec<(Expected, Got, &str)> = vec![
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), None, Some(4000), Some("GBP")), "ok"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), None, Some(3999), Some("GBP")), "amount_mismatch"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p2"), None, Some(4000), Some("GBP")), "product_mismatch"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(None, None, Some(4000), Some("GBP")), "product_mismatch"),
            (e(None, None, Some(4000), Some("GBP")), g(Some("px"), None, Some(4000), Some("GBP")), "ok"),
            (e(Some("p1"), Some("pr1"), Some(4000), Some("GBP")), g(Some("p1"), Some("pr2"), Some(4000), Some("GBP")), "price_mismatch"),
            (e(Some("p1"), Some("pr1"), Some(4000), Some("GBP")), g(Some("p1"), None, Some(4000), Some("GBP")), "price_mismatch"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), Some("anything"), Some(4000), Some("GBP")), "ok"),
            (e(Some("p1"), None, Some(4000), None), g(Some("p1"), None, Some(4000), Some("gbp")), "ok"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), None, Some(4000), Some("USD")), "currency_mismatch"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), None, Some(4000), None), "currency_mismatch"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), None, None, Some("GBP")), "amount_missing"),
            (e(Some("p1"), None, None, Some("GBP")), g(Some("p1"), None, Some(4000), Some("GBP")), "amount_missing"),
            // the order: product is judged before price, currency, amount
            (e(Some("p1"), Some("pr1"), Some(4000), Some("GBP")), g(Some("p2"), Some("pr2"), Some(1), Some("USD")), "product_mismatch"),
            (e(Some("p1"), Some("pr1"), Some(4000), Some("GBP")), g(Some("p1"), Some("pr2"), Some(1), Some("USD")), "price_mismatch"),
            (e(Some("p1"), None, Some(4000), Some("GBP")), g(Some("p1"), None, Some(1), Some("USD")), "currency_mismatch"),
        ];
        for (i, (ex, gt, want)) in cases.iter().enumerate() {
            assert_eq!(verdict(ex, gt).word(), *want, "case {i}");
        }
    }

    #[test]
    fn only_ok_switches_on() {
        for v in [Verdict::ProductMismatch, Verdict::PriceMismatch, Verdict::CurrencyMismatch, Verdict::AmountMissing, Verdict::AmountMismatch] {
            assert!(!v.switches_on());
        }
        assert!(Verdict::Ok.switches_on());
    }

    #[test]
    fn minor_units_follow_iso_4217() {
        assert_eq!(to_minor("40.00", "GBP"), Some(4000));
        assert_eq!(to_minor("40", "gbp"), Some(4000));
        assert_eq!(to_minor("125000", "GBP"), Some(12_500_000));
        assert_eq!(to_minor("40.000", "GBP"), Some(4000));
        assert_eq!(to_minor("40.001", "GBP"), None); // a fraction of a penny
        assert_eq!(to_minor("500", "JPY"), Some(500));
        assert_eq!(to_minor("500.5", "JPY"), None);
        assert_eq!(to_minor("1.234", "KWD"), Some(1234));
        assert_eq!(to_minor("0.5", "GBP"), Some(50));
        assert_eq!(to_minor(".5", "GBP"), Some(50));
        assert_eq!(to_minor("40.00", "XYZ"), None); // unknown currency, never a guess
        assert_eq!(to_minor("-1", "GBP"), None);
        assert_eq!(to_minor("1e3", "GBP"), None);
        assert_eq!(to_minor("", "GBP"), None);
        assert_eq!(to_minor(".", "GBP"), None);
    }

    #[test]
    fn exponent_list_is_the_e250_list() {
        let two = ["GBP", "USD", "EUR", "CHF", "PKR", "AED", "SAR", "CAD", "AUD"];
        let zero = ["JPY", "KRW"];
        let three = ["BHD", "KWD", "OMR", "JOD", "TND"];
        for c in two { assert_eq!(currency_exponent(c), Some(2)); }
        for c in zero { assert_eq!(currency_exponent(c), Some(0)); }
        for c in three { assert_eq!(currency_exponent(c), Some(3)); }
        assert_eq!(currency_exponent("BTC"), None);
    }

    #[test]
    fn markers_env_and_ids() {
        assert!(marker_ok("arrived_via_event") && marker_ok("recovered_via_poll") && marker_ok("recovered_from_dead"));
        assert!(!marker_ok("manual"));
        assert!(env_ok("live") && env_ok("sandbox") && !env_ok("test"));
        assert!(env_same("live", Some("live")) && env_same("live", None));
        assert!(!env_same("live", Some("sandbox")));
        assert!(!env_same("prod", None));
        assert!(id_ok("msg_01HZ.ab:c-d"));
        assert!(!id_ok(""));
        assert!(!id_ok("a b"));
        assert!(!id_ok("x'; drop"));
        assert!(!id_ok(&"a".repeat(121)));
        assert!(id_ok(&"a".repeat(120)));
    }

    #[test]
    fn once_key_refuses_bad_shapes() {
        assert_eq!(once_key("m1", Some("o1")), Some(("m1", Some("o1"))));
        assert_eq!(once_key("m1", None), Some(("m1", None)));
        assert_eq!(once_key("bad id", None), None);
        assert_eq!(once_key("m1", Some("bad id")), None);
    }

    #[test]
    fn canceled_keeps_access_revoked_ends_it() {
        assert_eq!(access_after(kind_of("subscription.canceled")), Access::OnUntilPeriodEnd);
        assert_eq!(access_after(kind_of("subscription.revoked")), Access::Off);
        assert_eq!(access_after(kind_of("order.paid")), Access::On);
        assert_eq!(access_after(kind_of("subscription.active")), Access::On);
        assert_eq!(access_after(kind_of("subscription.uncanceled")), Access::On);
        assert_eq!(access_after(kind_of("order.refunded")), Access::OnUntilPeriodEnd);
        assert_eq!(access_after(kind_of("subscription.updated")), Access::Unchanged);
        assert_eq!(access_after(kind_of("checkout.updated")), Access::Unchanged);
    }

    #[test]
    fn only_forward_per_object() {
        let seen = Some(Seen { modified_ms: 1000, kind: Kind::SubActive });
        assert_eq!(only_forward(None, 5, Kind::SubActive), Order::Accept);
        assert_eq!(only_forward(seen, 1000, Kind::SubActive), Order::Duplicate);
        assert_eq!(only_forward(seen, 999, Kind::SubCanceled), Order::IgnoredOlder);
        assert_eq!(only_forward(seen, 2000, Kind::SubCanceled), Order::Accept);
        // the same time but another kind is not a duplicate: it is accepted
        assert_eq!(only_forward(seen, 1000, Kind::SubCanceled), Order::Accept);
        // G1: no paid after revoked, even with a newer time
        let gone = Some(Seen { modified_ms: 3000, kind: Kind::SubRevoked });
        assert_eq!(only_forward(gone, 9000, Kind::SubActive), Order::AfterFinal);
        assert_eq!(only_forward(gone, 3000, Kind::SubRevoked), Order::Duplicate);
    }
}
