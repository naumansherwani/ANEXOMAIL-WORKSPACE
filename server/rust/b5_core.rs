// ============================================================================
// b5_core.rs — B5 (G40): the pure, std-only brain of the founder-page procedures that used to live only on Brain (Bun).
// Tested with plain `rustc --test b5_core.rs` (no crates). The I/O half is b5_glue.rs.
//
// Every rule here is a faithful port of the TypeScript twin it replaces (server/routes/movein.ts, release.ts, revenue.ts),
// which STAYS on Brain as the fallback (Rust 404/501/502/503 -> frontend falls back to the old REST route).
// ============================================================================

use std::collections::HashMap;

// ---------------------------------------------------------------- text helpers

/// JS `String(x).slice(0, n)` — first `n` characters (never splits a UTF-8 char).
pub fn clip(s: &str, n: usize) -> String {
    s.chars().take(n).collect()
}

/// JS `Math.round` for the positive money values used here: floor(x + 0.5).
pub fn js_round(x: f64) -> i64 {
    if !x.is_finite() {
        return 0;
    }
    (x + 0.5).floor() as i64
}

/// Only characters of a UUID. Anything else is refused before it can reach a URL.
pub fn uuid_shape_ok(s: &str) -> bool {
    let l = s.len();
    (8..=40).contains(&l) && s.chars().all(|c| c.is_ascii_hexdigit() || c == '-')
}

/// Percent-encodes a value for a PostgREST filter.
pub fn pct(v: &str) -> String {
    let mut o = String::with_capacity(v.len() + 8);
    for b in v.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'.' | b'_' | b'~') {
            o.push(b as char);
        } else {
            o.push_str(&format!("%{:02X}", b));
        }
    }
    o
}

// ---------------------------------------------------------------- time

/// Epoch milliseconds -> `2026-10-21T07:20:00.123Z` (same shape as JS `toISOString()`), no crates.
pub fn iso_utc(ms: i64) -> String {
    let secs = ms.div_euclid(1000);
    let milli = ms.rem_euclid(1000);
    let days = secs.div_euclid(86_400);
    let rem = secs.rem_euclid(86_400);
    let (y, m, d) = civil_from_days(days);
    format!(
        "{:04}-{:02}-{:02}T{:02}:{:02}:{:02}.{:03}Z",
        y,
        m,
        d,
        rem / 3600,
        (rem % 3600) / 60,
        rem % 60,
        milli
    )
}

/// Howard Hinnant's days -> civil date.
pub fn civil_from_days(z: i64) -> (i64, i64, i64) {
    let z = z + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z.rem_euclid(146_097);
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    (if m <= 2 { y + 1 } else { y }, m, d)
}

/// Days since 1970-01-01 for a civil date (inverse of `civil_from_days`).
pub fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = y.div_euclid(400);
    let yoe = y.rem_euclid(400);
    let mp = if m > 2 { m - 3 } else { m + 9 };
    let doy = (153 * mp + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

/// Parses `2026-10-21T07:54:03(.123)?(Z|+00:00|+hh:mm)?` (and a space instead of `T`) to unix ms. None if it is not that shape.
pub fn parse_iso_ms(s: &str) -> Option<i64> {
    let b = s.as_bytes();
    if b.len() < 19 || !(b[10] == b'T' || b[10] == b' ') || b[4] != b'-' || b[7] != b'-' || b[13] != b':' || b[16] != b':' {
        return None;
    }
    let n = |a: usize, z: usize| -> Option<i64> { s.get(a..z)?.parse::<i64>().ok() };
    let (y, mo, d, h, mi, se) = (n(0, 4)?, n(5, 7)?, n(8, 10)?, n(11, 13)?, n(14, 16)?, n(17, 19)?);
    if !(1..=12).contains(&mo) || !(1..=31).contains(&d) || h > 23 || mi > 59 || se > 60 {
        return None;
    }
    let mut rest = &s[19..];
    let mut ms = 0i64;
    if let Some(r) = rest.strip_prefix('.') {
        let digits: String = r.chars().take_while(|c| c.is_ascii_digit()).collect();
        let frac = format!("{:0<3}", digits);
        ms = frac.get(..3)?.parse().ok()?;
        rest = &r[digits.len()..];
    }
    let mut off_min = 0i64;
    if rest.len() == 6 && (rest.starts_with('+') || rest.starts_with('-')) && rest.as_bytes()[3] == b':' {
        let sign = if rest.starts_with('-') { -1 } else { 1 };
        off_min = sign * (rest[1..3].parse::<i64>().ok()? * 60 + rest[4..6].parse::<i64>().ok()?);
    } else if !(rest.is_empty() || rest == "Z") {
        return None;
    }
    Some(((days_from_civil(y, mo, d) * 86_400 + h * 3600 + mi * 60 + se) - off_min * 60) * 1000 + ms)
}

/// A v4 UUID from 16 random bytes.
pub fn uuid_v4(mut b: [u8; 16]) -> String {
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    let h: Vec<String> = b.iter().map(|x| format!("{:02x}", x)).collect();
    format!(
        "{}-{}-{}-{}-{}",
        h[0..4].concat(),
        h[4..6].concat(),
        h[6..8].concat(),
        h[8..10].concat(),
        h[10..16].concat()
    )
}

// ---------------------------------------------------------------- move-in

/// `Number(mailboxes) || 1` — zero / NaN / missing become 1.
pub fn mailboxes_or_one(n: Option<f64>) -> i64 {
    match n {
        Some(v) if v.is_finite() && v != 0.0 => v.trunc() as i64,
        _ => 1,
    }
}

pub struct MoveInReq {
    pub company: String,
    pub email: String,
    pub mailboxes: i64,
    pub domain: Option<String>,
    pub provider: String,
    pub contact: Option<String>,
    pub month: Option<String>,
}

/// Same trimming/limits as POST /movein/request. Err = the machine code of the 400.
pub fn movein_request(
    company: &str,
    email: &str,
    mailboxes: Option<f64>,
    domain: &str,
    provider: &str,
    contact: &str,
    month: &str,
) -> Result<MoveInReq, &'static str> {
    if company.is_empty() || email.is_empty() {
        return Err("company_and_email_required");
    }
    let some = |s: &str, n: usize| if s.is_empty() { None } else { Some(clip(s, n)) };
    Ok(MoveInReq {
        company: clip(company, 200),
        email: clip(email, 200),
        mailboxes: mailboxes_or_one(mailboxes),
        domain: some(domain, 200),
        provider: if provider.is_empty() { "other".to_string() } else { clip(provider, 40) },
        contact: some(contact, 200),
        month: if month.is_empty() { None } else { Some(month.to_string()) },
    })
}

// ---------------------------------------------------------------- revenue lead

pub fn lead_kind_ok(k: &str) -> bool {
    matches!(k, "migration" | "partner" | "sla" | "plan")
}

/// `/^[^@\s]+@[^@\s]+\.[^@\s]+$/`
pub fn valid_email(e: &str) -> bool {
    if e.is_empty() || e.chars().any(|c| c.is_whitespace()) {
        return false;
    }
    let mut parts = e.splitn(2, '@');
    let local = parts.next().unwrap_or("");
    let rest = parts.next().unwrap_or("");
    if local.is_empty() || rest.is_empty() || rest.contains('@') {
        return false;
    }
    // need `x.y` with non-empty x and y somewhere in `rest`
    let b: Vec<char> = rest.chars().collect();
    (1..b.len().saturating_sub(1)).any(|i| b[i] == '.')
}

pub fn lead_prefix(kind: &str) -> &'static str {
    match kind {
        "migration" => "MIG",
        "partner" => "PTR",
        "sla" => "SLA",
        _ => "LED",
    }
}

/// Four base-36 characters (A-Z0-9) from a number.
pub fn rand4(mut n: u64) -> String {
    const A: &[u8] = b"0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    let mut o = [b'0'; 4];
    for i in (0..4).rev() {
        o[i] = A[(n % 36) as usize];
        n /= 36;
    }
    String::from_utf8_lossy(&o).to_string()
}

/// `MIG-202610-AB12`
pub fn reference(kind: &str, ms: i64, r: u64) -> String {
    let (y, m, _d) = civil_from_days(ms.div_euclid(1000).div_euclid(86_400));
    format!("{}-{:04}{:02}-{}", lead_prefix(kind), y, m, rand4(r))
}

/// 5 leads / 10 minutes / IP, in memory (same as Brain).
#[derive(Default)]
pub struct Throttle {
    hits: HashMap<String, Vec<i64>>,
}

impl Throttle {
    pub const WINDOW_MS: i64 = 10 * 60_000;
    pub const MAX: usize = 5;
    /// true = this request is TOO MANY (blocked).
    pub fn throttled(&mut self, ip: &str, now_ms: i64) -> bool {
        let mut win: Vec<i64> = self
            .hits
            .get(ip)
            .map(|v| v.iter().copied().filter(|t| now_ms - *t < Self::WINDOW_MS).collect())
            .unwrap_or_default();
        if win.len() >= Self::MAX {
            self.hits.insert(ip.to_string(), win);
            return true;
        }
        win.push(now_ms);
        self.hits.insert(ip.to_string(), win);
        if self.hits.len() > 5000 {
            // a flood of new addresses must not free an address that is already stopped (before, the whole book was emptied)
            self.hits.retain(|_, v| v.iter().any(|t| now_ms - *t < Self::WINDOW_MS));
            if self.hits.len() > 5000 {
                self.hits.retain(|k, v| v.len() > 1 || k == ip);
            }
        }
        false
    }
}

/// Migration lead: deposit is half of the quote, rounded.
pub fn deposit(quote: f64) -> i64 {
    js_round(quote * 0.5)
}

pub fn partner_tier(t: &str) -> &'static str {
    match t {
        "gold" => "gold",
        "platinum" => "platinum",
        _ => "reseller",
    }
}

/// Commission rate: (0, 0.30] is honoured, anything else is 20 %.
pub fn partner_rate(r: Option<f64>) -> f64 {
    match r {
        Some(v) if v > 0.0 && v <= 0.3 => v,
        _ => 0.2,
    }
}

// ---------------------------------------------------------------- release gate

pub fn verdict(failed: i64, warned: i64) -> &'static str {
    if failed > 0 {
        "red"
    } else if warned > 0 {
        "watch"
    } else {
        "green"
    }
}

/// HTTP probe: ok code -> pass (warn if slower than 1.5 s), otherwise fail.
pub fn http_probe_status(code_ok: bool, ms: i64) -> &'static str {
    if code_ok {
        if ms > 1500 {
            "warn"
        } else {
            "pass"
        }
    } else {
        "fail"
    }
}

/// 95th percentile of an ascending list (nearest-rank). Empty -> 0.
pub fn p95(sorted: &[f64]) -> f64 {
    if sorted.is_empty() {
        return 0.0;
    }
    let n = sorted.len() as f64;
    let i = ((0.95 * n).ceil() as i64 - 1).clamp(0, sorted.len() as i64 - 1) as usize;
    sorted[i]
}

pub fn speed_status(p: f64, budget_ms: f64) -> &'static str {
    if p <= budget_ms {
        "pass"
    } else if p <= budget_ms * 1.5 {
        "warn"
    } else {
        "fail"
    }
}

/// Held outbox mail: 0 pass, <25 warn, else fail.
pub fn backlog_status(held: i64) -> &'static str {
    if held == 0 {
        "pass"
    } else if held < 25 {
        "warn"
    } else {
        "fail"
    }
}

/// A DNS verdict is fine when empty, "pass", "green" or `true`.
pub fn dns_value_ok(v: Option<&str>, is_true: bool) -> bool {
    if is_true {
        return true;
    }
    match v {
        None => true,
        Some(s) => s.is_empty() || s == "pass" || s == "green",
    }
}

pub fn ownership_status(result: &str) -> &'static str {
    match result {
        "pass" => "pass",
        "fail" => "fail",
        _ => "warn",
    }
}

/// gate = locked | unknown | blocked | ready
pub fn gate(locked: bool, has_run: bool, blockers: usize) -> &'static str {
    if locked {
        "locked"
    } else if !has_run {
        "unknown"
    } else if blockers > 0 {
        "blocked"
    } else {
        "ready"
    }
}

/// The exact string that is SHA-256 hashed into a version-lock signature (field order is part of the contract).
pub fn lock_signature_payload(
    version: &str,
    email: &str,
    frozen_at: &str,
    run_id: &str,
    verdict: &str,
    passed: i64,
    failed: i64,
    override_reason: &str,
) -> String {
    [
        version,
        email,
        frozen_at,
        run_id,
        verdict,
        &passed.to_string(),
        &failed.to_string(),
        override_reason,
    ]
    .join("|")
}

pub fn checklist_state_ok(s: &str) -> bool {
    matches!(s, "open" | "done" | "blocker")
}

pub fn roadmap_state(s: &str) -> &'static str {
    match s {
        "next" => "next",
        "building" => "building",
        "shipped" => "shipped",
        _ => "idea",
    }
}

/// `Math.min(5, Math.max(1, Number(v ?? 3)))` — missing / NaN -> 3.
pub fn clamp_1_5(v: Option<f64>) -> i64 {
    match v {
        Some(x) if x.is_finite() => (x.max(1.0).min(5.0)) as i64,
        _ => 3,
    }
}

// ---------------------------------------------------------------- public status page

/// down if anything failed, degraded if anything warned, else operational.
/// The public status page: one part of the service, asked just now. No answer is "down"; an answer that took too long is "degraded".
/// There is no fourth case: a part that was not asked is never called operational (31 Dec 2026: the page had said "operational" with no check behind it).
pub fn probe_state(answered: bool, ms: u64, slow_ms: u64) -> &'static str {
    if !answered {
        "down"
    } else if ms > slow_ms {
        "degraded"
    } else {
        "operational"
    }
}

/// How much of the server is free, in steps of five (a visitor sees the reserve, never an exact picture of the machine). None = the machine did not say.
pub fn free_share(used: f64, whole: f64) -> Option<u8> {
    if !(used.is_finite() && whole.is_finite()) || whole <= 0.0 || used < 0.0 {
        return None;
    }
    Some(((1.0 - (used / whole).min(1.0)) * 20.0).round() as u8 * 5)
}

/// The work waiting for the processors (the first number of /proc/loadavg).
pub fn load_now(text: &str) -> Option<f64> {
    text.split_whitespace().next()?.parse().ok()
}

/// (memory in use, whole memory) from /proc/meminfo.
pub fn memory_now(text: &str) -> Option<(f64, f64)> {
    let get = |k: &str| text.lines().find_map(|l| l.strip_prefix(k)?.split_whitespace().next()?.parse::<f64>().ok());
    let (all, free) = (get("MemTotal:")?, get("MemAvailable:")?);
    Some((all - free, all))
}

/// The time that `share` per cent of the readings stayed under (nearest rank). None while there are too few readings to say it honestly: a 95 needs twenty.
pub fn percentile(readings: &[u64], share: u8) -> Option<u64> {
    let need = if share > 50 { 20 } else { 5 };
    if readings.len() < need || share == 0 || share > 100 {
        return None;
    }
    let mut s = readings.to_vec();
    s.sort_unstable();
    Some(s[(s.len() * share as usize).div_ceil(100) - 1])
}

/// How long it took, in words a visitor understands.
pub fn probe_words(answered: bool, ms: u64) -> String {
    if answered { format!("Answered in {ms} ms") } else { "Did not answer".to_string() }
}

pub fn worst_state(states: &[&str]) -> &'static str {
    if states.iter().any(|s| *s == "down") {
        "down"
    } else if states.iter().any(|s| *s == "degraded") {
        "degraded"
    } else {
        "operational"
    }
}

// ---------------------------------------------------------------- revenue pipeline truth

pub fn stage_weight(stage: &str) -> f64 {
    match stage {
        "new" => 0.1,
        "contacted" => 0.2,
        "qualified" => 0.4,
        "quoted" => 0.5,
        "proposal" => 0.6,
        "won" => 1.0,
        "lost" => 0.0,
        _ => 0.1,
    }
}

pub fn offer_label(kind: &str) -> &'static str {
    match kind {
        "migration" => "Managed Move-In",
        "sla" => "Priority Support",
        "partner" => "Partner commission",
        "subscription" => "Workspace subscription",
        _ => "Workspace subscription",
    }
}

/// Weighted expected MRR of one open lead: linked pipeline row wins, else seats * Pro list price (£46).
pub fn expected_mrr(linked_expected: Option<f64>, seats: f64, weight: f64) -> i64 {
    let base = linked_expected.unwrap_or(seats * SEAT_PRICE_DEFAULT);
    js_round(base * weight)
}

/// Priority-support retainer: £790/mo per live SLA account (locked list price; the old 500 was stale).
pub const SLA_MRR_PER_ACCOUNT: i64 = 790;

/// Per-seat price used when a lead has no linked pipeline row: Pro list price £46 (the old 40 was stale).
pub const SEAT_PRICE_DEFAULT: f64 = 46.0;

pub fn gap(target: f64, committed: f64) -> i64 {
    js_round(target - committed).max(0)
}

// ---------------------------------------------------------------- founder command brain (rules -> "needs you" list)

/// Everything the Founder Command Center knows at one instant. `None` = could not be read (a blind spot, never a guess).
#[derive(Default, Clone, Debug)]
pub struct Signals {
    pub brain_up: Option<bool>,
    pub gate: Option<&'static str>,
    pub blockers: Option<usize>,
    pub checklist_open: Option<usize>,
    pub last_run_age_h: Option<i64>,
    pub last_run_failed: Option<i64>,
    pub movein_blocked: Option<i64>,
    pub movein_exceptions: Option<i64>,
    pub movein_overdue_gbp: Option<f64>,
    pub movein_waitlisted: Option<i64>,
    pub cutovers_tonight: Option<i64>,
    pub outbox_held: Option<i64>,
    pub new_leads: Option<i64>,
    pub oldest_new_lead_h: Option<i64>,
    pub revenue_gap_gbp: Option<i64>,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    /// 0 critical · 1 high · 2 normal · 3 info
    pub severity: u8,
    pub id: &'static str,
    pub title: String,
    pub detail: String,
    pub href: &'static str,
}

pub fn severity_label(s: u8) -> &'static str {
    match s {
        0 => "critical",
        1 => "high",
        2 => "normal",
        _ => "info",
    }
}

fn plural(n: i64, one: &str, many: &str) -> String {
    format!("{} {}", n, if n == 1 { one } else { many })
}

/// The whole decision table. Pure and deterministic: same signals in, same ordered list out.
pub fn attention(s: &Signals) -> Vec<Item> {
    let mut v: Vec<Item> = vec![];
    let mut add = |severity: u8, id: &'static str, title: String, detail: &str, href: &'static str| {
        v.push(Item { severity, id, title, detail: detail.to_string(), href });
    };
    if s.brain_up == Some(false) {
        add(0, "brain_down", "Brain (API) is not answering".into(), "The Bun brain failed its health probe. Mail, billing and every Bun-only route are affected.", "/app/founder/launch/qa");
    }
    if let Some(n) = s.blockers.filter(|n| *n > 0) {
        add(1, "release_blockers", format!("{} blocking the release", plural(n as i64, "blocker", "blockers")), "The release gate is closed until these are cleared or accepted.", "/app/founder/launch");
    }
    if let Some(n) = s.last_run_failed.filter(|n| *n > 0) {
        add(1, "qa_failed", format!("Last QA run has {}", plural(n, "failed check", "failed checks")), "Open the run and read which checks failed.", "/app/founder/launch/qa");
    }
    match s.last_run_age_h {
        Some(h) if h > 48 => add(2, "qa_stale", format!("QA has not run for {} days", h / 24), "Run it again before trusting the green status.", "/app/founder/launch/qa"),
        _ => {}
    }
    if let Some(n) = s.movein_blocked.filter(|n| *n > 0) {
        add(1, "movein_blocked", format!("{} blocked", plural(n, "move-in", "move-ins")), "A customer move is stuck and cannot continue on its own.", "/app/founder/movein");
    }
    if let Some(n) = s.movein_exceptions.filter(|n| *n > 0) {
        add(1, "movein_exceptions", format!("{} open", plural(n, "move-in exception", "move-in exceptions")), "Review the evidence and decide: retry, hold or roll back.", "/app/founder/movein");
    }
    if let Some(g) = s.movein_overdue_gbp.filter(|g| *g > 0.0) {
        add(1, "movein_overdue", format!("£{} of move-in payments overdue", js_round(g)), "Chase before the next cutover window.", "/app/founder/movein");
    }
    if let Some(n) = s.movein_waitlisted.filter(|n| *n > 0) {
        add(2, "movein_waitlist", format!("{} on the waitlist", plural(n, "customer", "customers")), "Open a slot or tell them a date.", "/app/founder/movein");
    }
    if let Some(n) = s.outbox_held.filter(|n| *n > 0) {
        let sev = if n >= 25 { 1 } else { 2 };
        add(sev, "outbox_held", format!("{} held in the outbox", plural(n, "mail", "mails")), "Queued or failed sends that have not left yet.", "/app/founder/launch/qa");
    }
    if let Some(n) = s.new_leads.filter(|n| *n > 0) {
        let late = s.oldest_new_lead_h.map(|h| h >= 24).unwrap_or(false);
        add(if late { 1 } else { 2 }, "new_leads", format!("{} waiting for a reply", plural(n, "new lead", "new leads")), if late { "The oldest has waited more than a day." } else { "Reply while they are still warm." }, "/app/founder/revenue/pipeline");
    }
    if let Some(n) = s.checklist_open.filter(|n| *n > 0) {
        add(3, "checklist_open", format!("{} open on the launch checklist", plural(n as i64, "item", "items")), "Not blocking, but not done.", "/app/founder/launch/checklist");
    }
    if let Some(n) = s.cutovers_tonight.filter(|n| *n > 0) {
        add(3, "cutovers_tonight", format!("{} tonight", plural(n, "cutover", "cutovers")), "Be reachable during the window.", "/app/founder/movein");
    }
    if let Some(g) = s.revenue_gap_gbp.filter(|g| *g > 0) {
        add(3, "revenue_gap", format!("£{} a month short of target", g), "See which leads close the gap.", "/app/founder/revenue/pipeline");
    }
    v.sort_by(|a, b| a.severity.cmp(&b.severity).then(a.id.cmp(b.id)));
    v
}

/// Overall light: red if anything critical, amber if anything high, else green.
pub fn overall(items: &[Item]) -> &'static str {
    if items.iter().any(|i| i.severity == 0) {
        "red"
    } else if items.iter().any(|i| i.severity == 1) {
        "amber"
    } else {
        "green"
    }
}

/// Names of signals that could not be read, so the screen can say "not measured" instead of showing a false calm.
pub fn blind_spots(s: &Signals) -> Vec<&'static str> {
    let mut b = vec![];
    if s.brain_up.is_none() { b.push("brain health"); }
    if s.gate.is_none() { b.push("release gate"); }
    if s.movein_blocked.is_none() { b.push("move-in"); }
    if s.outbox_held.is_none() { b.push("outbox"); }
    if s.new_leads.is_none() { b.push("leads"); }
    if s.revenue_gap_gbp.is_none() { b.push("revenue"); }
    b
}

/// Whole hours between two unix-ms instants, never negative.
pub fn age_hours(now_ms: i64, then_ms: i64) -> i64 {
    ((now_ms - then_ms).max(0)) / 3_600_000
}


// ---------------------------------------------------------------- M2: Step N of 11 (Move-In customer page)
// The 11 steps live as DATA in E251 (movein_stage_map251). Here only the SHAPE is checked and the plain words for "who is waited on"
// are fixed, so a wrong or missing row can never put a made-up step in front of a customer. Nothing here knows an address or a person.

pub const MOVEIN_STEPS: i64 = 11;

/// A step number is shown to the customer only when it is 0 (on hold or cancelled) or 1..=11 and the total says 11.
pub fn stage_shape_ok(step: i64, of: i64) -> bool {
    of == MOVEIN_STEPS && (0..=MOVEIN_STEPS).contains(&step)
}

/// Plain words for who the next action belongs to. An unknown value says nothing rather than guess.
pub fn waiting_text(waiting_on: &str) -> &'static str {
    match waiting_on {
        "customer" => "Waiting for you",
        "anexomail" => "We are working on this",
        "nobody" => "Nothing is waiting",
        _ => "",
    }
}

/// How many of the 11 steps are finished, for the progress bar: step N means steps 1..N-1 are done; step 11 is complete when nobody is waited on.
pub fn steps_done(step: i64, waiting_on: &str) -> i64 {
    if !(1..=MOVEIN_STEPS).contains(&step) {
        return 0;
    }
    if step == MOVEIN_STEPS && waiting_on == "nobody" {
        MOVEIN_STEPS
    } else {
        step - 1
    }
}

// ================================================================== tests
// ------------------------------------------------------------------ M3 (21 Dec 2026): the customer's answers and the plan reply
// Pure shape rules for the two doors movein.answers.set and movein.plan.reply. The database (SQL E252) is the judge of every rule
// (band, date window, owner); these only stop a malformed request before the database is asked.

/// The two M3 doors of the customer (names the screens call).
pub const M3_PROCS: [&str; 2] = ["movein.answers.set", "movein.plan.reply"];

/// A calendar day as the browser's date field sends it: YYYY-MM-DD, a real month and day number.
pub fn day_shape_ok(s: &str) -> bool {
    let b = s.as_bytes();
    if b.len() != 10 || b[4] != b'-' || b[7] != b'-' {
        return false;
    }
    if !b.iter().enumerate().all(|(i, c)| i == 4 || i == 7 || c.is_ascii_digit()) {
        return false;
    }
    let m: u32 = s[5..7].parse().unwrap_or(0);
    let d: u32 = s[8..10].parse().unwrap_or(0);
    (1..=12).contains(&m) && (1..=31).contains(&d)
}

/// A mailbox count as a whole number the database can take (its own rule decides the band).
pub fn mailbox_count_ok(n: i64) -> bool {
    (0..=100_000).contains(&n)
}

/// A note: at most 1000 characters (the SQL door checks the rest).
pub fn note_len_ok(s: &str) -> bool {
    s.chars().count() <= 1000
}

/// The reply to the written plan: exactly these two words.
pub fn plan_reply_ok(s: &str) -> bool {
    s == "accept" || s == "change"
}

/// HTTP status for a refusal the SQL door answered as data.
pub fn m3_refusal_status(code: &str) -> u16 {
    match code {
        "not_found" => 404,
        "too_many" => 429,
        "paused" => 503,
        "not_now" => 409,
        _ => 422,
    }
}

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
// M4 (21 Dec 2026, his blueprint line "Har stage badalne par customer ko Ed25519 aur ML-DSA-65 se sign ki hui raseed"): pure rules of the signed receipts.
// SQL E253 keeps the chain of every step and the heads; the engine signs a head (Ed25519 AND ML-DSA-65, ansign_glue::sign_statement) and the browser checks it.
// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

/// The two M4 doors of the customer.
pub const M4_PROCS: [&str; 2] = ["movein.receipts", "movein.receipt"];

/// The path a head statement is signed for (the browser checks the same path).
pub const MOVEIN_HEAD_PATH: &str = "/receipt/movein.head";

/// Only the two customer chains have heads: the steps ("stage", E253) and the answers ("m3", E252).
pub fn movein_chain_ok(chain: &str) -> bool {
    chain == "stage" || chain == "m3"
}

pub fn movein_is_hex(s: &str, len: usize) -> bool {
    s.len() == len && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// The text the engine signs for a head. Equal, byte for byte, to SQL movein_head_text253 and to the browser (movein-receipt.ts headText).
pub fn movein_head_text(chain: &str, size: i64, root: &str, last512: &str) -> String {
    format!("anexo-movein-head-v1\n{chain}\n{size}\n{root}\n{last512}")
}

/// The statement nonce of a head: the first 32 hex characters of its root. None when the root is not a root.
pub fn movein_head_nonce(root: &str) -> Option<String> {
    if movein_is_hex(root, 64) {
        Some(root[..32].to_string())
    } else {
        None
    }
}

/// A head the browser may check carries BOTH signatures in shape (v1.kid.ts.ed.pq), the same shape SQL keeps (calendar_record_sig_shape249).
pub fn movein_sig_shape_ok(sig: &str) -> bool {
    let p: Vec<&str> = sig.split('.').collect();
    p.len() == 5
        && p[0] == "v1"
        && movein_is_hex(p[1], 16)
        && (9..=12).contains(&p[2].len())
        && p[2].bytes().all(|b| b.is_ascii_digit())
        && (80..=100).contains(&p[3].len())
        && (4000..=4500).contains(&p[4].len())
        && p[3].bytes().chain(p[4].bytes()).all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

/// A line number of a receipt: a whole number from 1.
pub fn receipt_seq_ok(n: i64) -> bool {
    (1..=10_000_000).contains(&n)
}


#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn clip_is_char_safe() {
        assert_eq!(clip("abcdef", 3), "abc");
        assert_eq!(clip("شہزاد", 2), "شہ");
    }

    #[test]
    fn js_round_matches_math_round() {
        assert_eq!(js_round(2.5), 3);
        assert_eq!(js_round(2.4), 2);
        assert_eq!(js_round(0.0), 0);
        assert_eq!(deposit(1001.0), 501);
    }

    #[test]
    fn uuid_shape() {
        assert!(uuid_shape_ok("3f2a9c10-0000-4000-8000-0123456789ab"));
        assert!(!uuid_shape_ok("x'; drop"));
        assert!(!uuid_shape_ok(""));
        assert!(!uuid_shape_ok("12-34"));
    }

    #[test]
    fn iso_matches_js() {
        assert_eq!(iso_utc(0), "1970-01-01T00:00:00.000Z");
        assert_eq!(iso_utc(1_700_000_000_123), "2023-11-14T22:13:20.123Z");
        assert_eq!(iso_utc(1_782_000_000_000), "2026-06-21T00:00:00.000Z");
        assert_eq!(iso_utc(951_782_400_000), "2000-02-29T00:00:00.000Z"); // leap day
    }

    #[test]
    fn uuid_v4_shape() {
        let u = uuid_v4([255; 16]);
        assert_eq!(u.len(), 36);
        assert_eq!(&u[14..15], "4");
        assert!(matches!(&u[19..20], "8" | "9" | "a" | "b"));
        assert!(uuid_shape_ok(&u));
    }

    #[test]
    fn movein_request_rules() {
        assert_eq!(movein_request("", "a@b.co", None, "", "", "", "").err(), Some("company_and_email_required"));
        assert_eq!(movein_request("Acme", "", None, "", "", "", "").err(), Some("company_and_email_required"));
        let r = movein_request("Acme", "a@b.co", Some(0.0), "", "", "", "").unwrap();
        assert_eq!(r.mailboxes, 1);
        assert_eq!(r.provider, "other");
        assert!(r.domain.is_none() && r.contact.is_none() && r.month.is_none());
        let r = movein_request("Acme", "a@b.co", Some(12.0), "acme.com", "google", "Ali", "2026-11").unwrap();
        assert_eq!((r.mailboxes, r.domain.as_deref(), r.provider.as_str(), r.month.as_deref()), (12, Some("acme.com"), "google", Some("2026-11")));
        let long = "x".repeat(500);
        assert_eq!(movein_request(&long, "a@b.co", None, "", &long, "", "").unwrap().company.len(), 200);
        assert_eq!(movein_request("A", "a@b.co", None, "", &long, "", "").unwrap().provider.len(), 40);
        assert_eq!(mailboxes_or_one(Some(f64::NAN)), 1);
        assert_eq!(mailboxes_or_one(Some(-2.0)), -2);
    }

    #[test]
    fn email_shape_like_the_regex() {
        for ok in ["a@b.co", "ali.khan@sub.example.com", "a+b@c.d.e"] {
            assert!(valid_email(ok), "{ok}");
        }
        for bad in ["", "a", "a@b", "@b.co", "a@.co", "a@b.", "a b@c.co", "a@b@c.co", "a@b .co"] {
            assert!(!valid_email(bad), "{bad}");
        }
    }

    #[test]
    fn lead_reference_and_kinds() {
        assert!(lead_kind_ok("migration") && lead_kind_ok("plan") && !lead_kind_ok("x") && !lead_kind_ok(""));
        let r = reference("migration", 1_782_000_000_000, 123_456);
        assert!(r.starts_with("MIG-202606-"), "{r}");
        assert_eq!(r.len(), "MIG-202606-".len() + 4);
        assert!(reference("partner", 0, 0).starts_with("PTR-197001-"));
        assert!(reference("sla", 0, 0).starts_with("SLA-"));
        assert!(reference("plan", 0, 0).starts_with("LED-"));
        assert_eq!(rand4(0), "0000");
        assert_eq!(rand4(35), "000Z");
    }

    #[test]
    fn throttle_five_per_ten_minutes() {
        let mut t = Throttle::default();
        for i in 0..5 {
            assert!(!t.throttled("1.2.3.4", 1000 + i), "request {i}");
        }
        assert!(t.throttled("1.2.3.4", 2000)); // 6th
        assert!(!t.throttled("9.9.9.9", 2000)); // another IP is free
        assert!(!t.throttled("1.2.3.4", 1000 + Throttle::WINDOW_MS + 10)); // window passed
    }

    #[test]
    fn partner_rules() {
        assert_eq!(partner_tier("gold"), "gold");
        assert_eq!(partner_tier("platinum"), "platinum");
        assert_eq!(partner_tier("bogus"), "reseller");
        assert_eq!(partner_rate(Some(0.25)), 0.25);
        assert_eq!(partner_rate(Some(0.31)), 0.2);
        assert_eq!(partner_rate(Some(0.0)), 0.2);
        assert_eq!(partner_rate(None), 0.2);
    }

    #[test]
    fn verdicts_and_probe_status() {
        assert_eq!(verdict(1, 5), "red");
        assert_eq!(verdict(0, 1), "watch");
        assert_eq!(verdict(0, 0), "green");
        assert_eq!(http_probe_status(true, 100), "pass");
        assert_eq!(http_probe_status(true, 1501), "warn");
        assert_eq!(http_probe_status(true, 1500), "pass");
        assert_eq!(http_probe_status(false, 1), "fail");
    }

    #[test]
    fn p95_nearest_rank_and_budgets() {
        let v: Vec<f64> = (1..=100).map(|x| x as f64).collect();
        assert_eq!(p95(&v), 95.0);
        assert_eq!(p95(&[7.0]), 7.0);
        assert_eq!(p95(&[]), 0.0);
        let v: Vec<f64> = (1..=20).map(|x| x as f64).collect();
        assert_eq!(p95(&v), 19.0);
        assert_eq!(speed_status(100.0, 100.0), "pass");
        assert_eq!(speed_status(150.0, 100.0), "warn");
        assert_eq!(speed_status(151.0, 100.0), "fail");
    }

    #[test]
    fn backlog_dns_ownership() {
        assert_eq!(backlog_status(0), "pass");
        assert_eq!(backlog_status(24), "warn");
        assert_eq!(backlog_status(25), "fail");
        assert!(dns_value_ok(None, false) && dns_value_ok(Some("pass"), false) && dns_value_ok(Some("green"), false));
        assert!(dns_value_ok(None, true));
        assert!(!dns_value_ok(Some("fail"), false) && !dns_value_ok(Some("pending"), false));
        assert_eq!(ownership_status("pass"), "pass");
        assert_eq!(ownership_status("fail"), "fail");
        assert_eq!(ownership_status("anything"), "warn");
    }

    #[test]
    fn gate_order() {
        assert_eq!(gate(true, true, 9), "locked");
        assert_eq!(gate(false, false, 9), "unknown");
        assert_eq!(gate(false, true, 1), "blocked");
        assert_eq!(gate(false, true, 0), "ready");
    }

    #[test]
    fn signature_payload_order_is_the_contract() {
        let p = lock_signature_payload("1.0.0", "f@x.com", "2026-10-21T00:00:00.000Z", "run1", "green", 40, 0, "");
        assert_eq!(p, "1.0.0|f@x.com|2026-10-21T00:00:00.000Z|run1|green|40|0|");
        let p = lock_signature_payload("1.0.0", "f@x.com", "t", "r", "red", 1, 2, "why");
        assert_eq!(p, "1.0.0|f@x.com|t|r|red|1|2|why");
    }

    #[test]
    fn checklist_roadmap_clamps() {
        assert!(checklist_state_ok("open") && checklist_state_ok("done") && checklist_state_ok("blocker"));
        assert!(!checklist_state_ok("x") && !checklist_state_ok(""));
        assert_eq!(roadmap_state("next"), "next");
        assert_eq!(roadmap_state("zzz"), "idea");
        assert_eq!(clamp_1_5(None), 3);
        assert_eq!(clamp_1_5(Some(99.0)), 5);
        assert_eq!(clamp_1_5(Some(-4.0)), 1);
        assert_eq!(clamp_1_5(Some(f64::NAN)), 3);
        assert_eq!(clamp_1_5(Some(2.0)), 2);
    }

    #[test]
    fn status_page_states() {
        assert_eq!(probe_state(false, 3, 1000), "down");
        assert_eq!(probe_state(true, 1001, 1000), "degraded");
        assert_eq!(probe_state(true, 3, 1000), "operational");
        assert_eq!(probe_words(true, 12), "Answered in 12 ms");
        assert_eq!(probe_words(false, 0), "Did not answer");
        assert_eq!([free_share(0.5, 8.0), free_share(9.0, 8.0), free_share(0.0, 8.0), free_share(1.0, 0.0), free_share(f64::NAN, 1.0)], [Some(95), Some(0), Some(100), None, None]);
        assert_eq!(load_now("0.42 0.30 0.25 1/900 77"), Some(0.42));
        assert_eq!(load_now(""), None);
        let hundred: Vec<u64> = (1..=100).rev().collect();
        assert_eq!([percentile(&hundred, 50), percentile(&hundred, 95), percentile(&hundred, 100), percentile(&hundred, 0)], [Some(50), Some(95), Some(100), None]);
        assert_eq!([percentile(&[9, 1, 5, 3, 7], 50), percentile(&[9, 1, 5, 3, 7], 95), percentile(&[1, 2], 50), percentile(&[], 50)], [Some(5), None, None, None]);
        assert_eq!(memory_now("MemTotal: 1000 kB\nMemFree: 1 kB\nMemAvailable:    400 kB\n"), Some((600.0, 1000.0)));
        assert_eq!(memory_now("MemTotal: 1000 kB"), None);
        assert_eq!(worst_state(&["operational", "degraded"]), "degraded");
        assert_eq!(worst_state(&["operational", "down", "degraded"]), "down");
        assert_eq!(worst_state(&[]), "operational");
    }

    #[test]
    fn pipeline_maths() {
        assert_eq!(stage_weight("won"), 1.0);
        assert_eq!(stage_weight("lost"), 0.0);
        assert_eq!(stage_weight("???"), 0.1);
        assert_eq!(offer_label("migration"), "Managed Move-In");
        assert_eq!(offer_label("nope"), "Workspace subscription");
        // 3 seats, no link, stage "qualified" (0.4): 3*46*0.4 = 55.2 -> 55
        assert_eq!(expected_mrr(None, 3.0, 0.4), 55);
        // linked 1000, "quoted" (0.5)
        assert_eq!(expected_mrr(Some(1000.0), 9.0, 0.5), 500);
        assert_eq!(gap(500.0, 120.4), 380);
        assert_eq!(gap(100.0, 900.0), 0);
        assert_eq!(SLA_MRR_PER_ACCOUNT * 2, 1580);
    }

    #[test]
    fn pct_encoding() {
        assert_eq!(pct("a b+c@d"), "a%20b%2Bc%40d");
        assert_eq!(pct("2026-10"), "2026-10");
    }

    #[test]
    fn brain_orders_by_severity_and_lights() {
        let mut s = Signals::default();
        s.brain_up = Some(true);
        s.gate = Some("ready");
        s.movein_blocked = Some(0);
        s.outbox_held = Some(0);
        s.new_leads = Some(0);
        s.revenue_gap_gbp = Some(0);
        assert!(attention(&s).is_empty());
        assert_eq!(overall(&attention(&s)), "green");
        assert!(blind_spots(&s).is_empty());

        s.new_leads = Some(2);
        s.oldest_new_lead_h = Some(30);
        s.blockers = Some(1);
        s.checklist_open = Some(4);
        s.revenue_gap_gbp = Some(380);
        let a = attention(&s);
        assert_eq!(a[0].id, "new_leads"); // high, alphabetical before release_blockers
        assert_eq!(a[1].id, "release_blockers");
        assert_eq!(a.last().unwrap().id, "revenue_gap");
        assert_eq!(overall(&a), "amber");
        assert_eq!(a[1].title, "1 blocker blocking the release");

        s.brain_up = Some(false);
        let a = attention(&s);
        assert_eq!(a[0].id, "brain_down");
        assert_eq!(overall(&a), "red");
    }

    #[test]
    fn brain_never_invents_calm() {
        let s = Signals::default();
        assert!(attention(&s).is_empty());
        assert_eq!(blind_spots(&s).len(), 6);
        let mut s = Signals::default();
        s.outbox_held = Some(25);
        assert_eq!(attention(&s)[0].severity, 1);
        s.outbox_held = Some(3);
        assert_eq!(attention(&s)[0].severity, 2);
        s.last_run_age_h = Some(72);
        assert!(attention(&s).iter().any(|i| i.id == "qa_stale" && i.title == "QA has not run for 3 days"));
        s.movein_overdue_gbp = Some(1234.6);
        assert!(attention(&s).iter().any(|i| i.title == "£1235 of move-in payments overdue"));
    }

    #[test]
    fn age_hours_is_floor_and_non_negative() {
        assert_eq!(age_hours(10_000_000, 0), 2);
        assert_eq!(age_hours(0, 10_000_000), 0);
        assert_eq!(severity_label(0), "critical");
        assert_eq!(severity_label(9), "info");
    }

    #[test]
    fn iso_parse_roundtrips() {
        let ms = 1_792_569_243_123i64;
        assert_eq!(parse_iso_ms(&iso_utc(ms)), Some(ms));
        assert_eq!(parse_iso_ms("1970-01-01T00:00:00Z"), Some(0));
        assert_eq!(parse_iso_ms("2026-10-21T12:00:00+05:00"), parse_iso_ms("2026-10-21T07:00:00Z"));
        assert_eq!(parse_iso_ms("2026-10-21 07:00:00.5+00:00"), Some(parse_iso_ms("2026-10-21T07:00:00Z").unwrap() + 500));
        assert_eq!(parse_iso_ms("nonsense"), None);
        assert_eq!(parse_iso_ms("2026-13-21T07:00:00Z"), None);
        assert_eq!(days_from_civil(2024, 2, 29), 19_782);
    }

    #[test]
    fn m3_shapes_and_statuses() {
        assert!(day_shape_ok("2027-01-31") && day_shape_ok("2027-12-01"));
        for bad in ["", "2027-1-31", "2027-13-01", "2027-00-10", "2027-01-32", "2027/01/31", "20270131xx", "2027-01-3a", "2027-01-31 "] {
            assert!(!day_shape_ok(bad), "{bad}");
        }
        assert!(mailbox_count_ok(0) && mailbox_count_ok(5000) && !mailbox_count_ok(-1) && !mailbox_count_ok(100_001));
        assert!(note_len_ok("") && note_len_ok(&"x".repeat(1000)) && !note_len_ok(&"x".repeat(1001)));
        assert!(plan_reply_ok("accept") && plan_reply_ok("change") && !plan_reply_ok("Accept") && !plan_reply_ok("") && !plan_reply_ok("maybe"));
        assert_eq!(m3_refusal_status("not_found"), 404);
        assert_eq!(m3_refusal_status("too_many"), 429);
        assert_eq!(m3_refusal_status("paused"), 503);
        assert_eq!(m3_refusal_status("not_now"), 409);
        assert_eq!(m3_refusal_status("mailboxes_over_band"), 422);
        assert_eq!(M3_PROCS, ["movein.answers.set", "movein.plan.reply"]);
    }

    #[test]
    fn m2_stage_shape_words_and_progress() {
        assert!(stage_shape_ok(1, 11) && stage_shape_ok(11, 11) && stage_shape_ok(0, 11));
        assert!(!stage_shape_ok(12, 11) && !stage_shape_ok(-1, 11) && !stage_shape_ok(5, 10));
        assert_eq!(waiting_text("customer"), "Waiting for you");
        assert_eq!(waiting_text("anexomail"), "We are working on this");
        assert_eq!(waiting_text("nobody"), "Nothing is waiting");
        assert_eq!(waiting_text("someone else"), "");
        assert_eq!(steps_done(1, "anexomail"), 0);
        assert_eq!(steps_done(4, "anexomail"), 3);
        assert_eq!(steps_done(11, "nobody"), 11);
        assert_eq!(steps_done(0, "nobody"), 0);
        assert_eq!(steps_done(99, "nobody"), 0);
    }

    #[test]
    fn m4_head_text_nonce_and_shapes() {
        assert_eq!(M4_PROCS, ["movein.receipts", "movein.receipt"]);
        assert!(movein_chain_ok("stage") && movein_chain_ok("m3") && !movein_chain_ok("x") && !movein_chain_ok(""));
        let root = "a".repeat(64);
        let l512 = "b".repeat(128);
        assert_eq!(movein_head_text("stage", 3, &root, &l512), format!("anexo-movein-head-v1\nstage\n3\n{root}\n{l512}"));
        assert_eq!(movein_head_nonce(&root).unwrap(), "a".repeat(32));
        assert!(movein_head_nonce("xyz").is_none());
        let good = format!("v1.{}.1797800000.{}.{}", "a".repeat(16), "E".repeat(86), "Q".repeat(4412));
        assert!(movein_sig_shape_ok(&good));
        assert!(!movein_sig_shape_ok(&format!("v1.{}.1797800000.{}.", "a".repeat(16), "E".repeat(86))));
        assert!(receipt_seq_ok(1) && !receipt_seq_ok(0) && !receipt_seq_ok(-3));
        assert_eq!(MOVEIN_HEAD_PATH, "/receipt/movein.head");
    }
}
