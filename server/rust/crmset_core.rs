// crmset_core: the settings of the CRM and the daily bank rate (SQL E293, E294; plan CEN-1 to CEN-6). std only, tested alone by the installer.
// Which name asks which database door, the plain words of a refusal, and the reading of the rate file of the European Central Bank.

pub const PROCS: [&str; 5] = ["crm.settings.view", "crm.settings.save", "crm.money.save", "crm.rates.set", "crm.currency.find"];
pub fn owns_name(p: &str) -> bool { PROCS.contains(&p) }
pub fn writes(p: &str) -> bool { matches!(p, "crm.settings.save" | "crm.money.save" | "crm.rates.set") }

/// The parts each writing door takes; anything else in the call is refused before the database is asked.
pub fn parts(p: &str) -> &'static [&'static str] {
    match p {
        "crm.settings.save" => &["money_seen", "daily_rates", "zone", "work_days", "stage_days", "quiet_days", "wait_hours", "big_deal", "holidays", "limits", "reasons"],
        "crm.money.save" => &["report_currency", "currency", "bank_words"],
        "crm.rates.set" => &["currency", "per_usd"],
        _ => &[],
    }
}

/// The refusals of E293 and E294 in plain words. None = a word this table does not know.
pub fn refusal(why: &str) -> Option<(u16, &'static str)> {
    Some(match why {
        "managers_only" => (403, "Only an owner or an admin can change this."),
        "owner_only" => (403, "Only the owner of the company can change this."),
        "nothing_to_save" | "part_not_known" => (400, "Something in this request has the wrong form."),
        "choice_not_known" => (400, "Please choose one of the answers in the list."),
        "time_zone_not_known" => (400, "Please choose a time zone from the list."),
        "days_not_understood" => (400, "Please check the days. Each day needs a date and a name, and stands in the list once."),
        "one_work_day_is_needed" => (400, "Please keep at least one work day."),
        "number_not_possible" => (400, "Please check the number of days or hours."),
        "limit_not_understood" => (400, "Please check the days for each stage. They go from 1 to 365."),
        "reason_not_understood" => (400, "Please check the reasons. Each one needs 2 to 60 letters and stands in the list once."),
        "currency_not_known" => (400, "Please choose a currency from the list."),
        "words_too_long_or_not_readable" => (400, "These words are too long or can not be read."),
        "usd_is_always_one" => (400, "Rates are written against the US dollar, so the US dollar itself needs none."),
        "amount_not_possible" => (400, "Please check the number. It must be more than zero."),
        "too_many_changes_wait" => (429, "Many rates were changed in this hour. Please wait a little."),
        _ => return None,
    })
}

/// One bank day out of the file: the day and every currency for one euro. Strict: a second day, a doubled currency or a number of another form makes the whole file unreadable.
pub fn bank_day(x: &str) -> Result<(String, Vec<(String, String)>), &'static str> {
    if x.len() > 200_000 { return Err("too large"); }
    let (mut day, mut out): (Option<String>, Vec<(String, String)>) = (None, vec![]);
    for tag in x.split('<').skip(1).filter_map(|t| t.strip_prefix("Cube")) {
        if !tag.starts_with([' ', '\t', '\r', '\n']) { continue; }
        let Some(tag) = tag.split('>').next() else { continue };
        if let Some(d) = attr(tag, "time") {
            if day.is_some() { return Err("more than one day"); }
            if !day_ok(&d) { return Err("day not readable"); }
            day = Some(d);
        }
        if let (Some(c), Some(r)) = (attr(tag, "currency"), attr(tag, "rate")) {
            if day.is_none() || !(c.len() == 3 && c.bytes().all(|b| b.is_ascii_uppercase())) || !rate_ok(&r) || out.iter().any(|o| o.0 == c) || out.len() > 200 { return Err("rates not readable"); }
            out.push((c, r));
        }
    }
    let day = day.ok_or("no day")?;
    if !out.iter().any(|o| o.0 == "USD") { return Err("no dollar"); }
    Ok((day, out))
}
fn attr(tag: &str, name: &str) -> Option<String> {
    let at = tag.match_indices(name).find(|(i, _)| *i > 0 && tag.as_bytes()[i - 1].is_ascii_whitespace())?.0 + name.len();
    let rest = tag[at..].trim_start().strip_prefix('=')?.trim_start();
    let q = rest.chars().next().filter(|c| matches!(c, '\'' | '"'))?;
    rest[1..].split_once(q).map(|(v, _)| v.to_string())
}
fn day_ok(d: &str) -> bool { d.len() == 10 && d.bytes().enumerate().all(|(i, b)| if matches!(i, 4 | 7) { b == b'-' } else { b.is_ascii_digit() }) }
fn rate_ok(r: &str) -> bool {
    let (a, b) = r.split_once('.').unwrap_or((r, "0"));
    (1..=9).contains(&a.len()) && (1..=8).contains(&b.len()) && a.bytes().chain(b.bytes()).all(|c| c.is_ascii_digit()) && r.bytes().any(|c| (b'1'..=b'9').contains(&c))
}

/// "GBP 1200", "stage, GBP 1200": a sentence that tells an amount, cut before the amount.
pub fn without_amount(s: &str) -> String {
    let b = s.split_once(", ").filter(|(_, r)| r.len() > 4 && r.is_char_boundary(3) && r[..3].bytes().all(|c| c.is_ascii_uppercase()) && r.as_bytes()[3] == b' ');
    b.map(|x| x.0.to_string()).unwrap_or_else(|| s.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    const F: &str = "<?xml version=\"1.0\"?><gesmes:Envelope><gesmes:subject>Reference rates</gesmes:subject><Cube><Cube time='2026-12-31'><Cube currency='USD' rate='1.1750'/><Cube currency=\"PKR\" rate=\"329.5\"/></Cube></Cube></gesmes:Envelope>";
    #[test]
    fn crmset_reads_one_bank_day() {
        let (d, r) = bank_day(F).unwrap();
        assert_eq!((d.as_str(), r.len(), r[1].0.as_str(), r[1].1.as_str()), ("2026-12-31", 2, "PKR", "329.5"));
    }
    #[test]
    fn crmset_a_broken_file_gives_no_rate() {
        for (a, b) in [("'1.1750'", "'1,175'"), ("'1.1750'", "'-1'"), ("'1.1750'", "'0'"), ("'1.1750'", "'1e9'"), ("'1.1750'", "''"), ("'USD'", "'US'"), ("'USD'", "'usd'"), ("\"PKR\"", "'USD'"), ("time='2026-12-31'", ""), ("2026-12-31", "31-12-2026"), ("<Cube currency='USD' rate='1.1750'/>", ""), ("<Cube currency='USD'", "<Cube time='2026-12-30'/><Cube currency='USD'")] {
            assert!(bank_day(&F.replace(a, b)).is_err(), "{a} -> {b}");
        }
        for bad in ["", "<html>busy</html>", "<Cube", "<Cube time='", "é<Cube time='é"] { assert!(bank_day(bad).is_err()); }
        assert!(bank_day(&F.replace("Reference", &"x".repeat(200_001))).is_err());
    }
    #[test]
    fn crmset_words_and_doors() {
        assert!(owns_name("crm.settings.save") && !owns_name("crm.settings") && !writes("crm.settings.view"));
        for p in PROCS { assert_eq!(writes(p), !parts(p).is_empty()); }
        assert!(refusal("owner_only").unwrap().0 == 403 && refusal("relation x").is_none());
        assert_eq!(without_amount("new, GBP 1200"), "new");
        for s in ["new", "Called, no answer", "", "a, éé 5"] { assert_eq!(without_amount(s), s); }
    }
}
