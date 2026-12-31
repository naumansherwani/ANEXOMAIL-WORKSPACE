// salesx_core — pure rules of the sales doors (SQL E291, AW-CRM-SALES, his 29 Dec 2026 10:02 word: every line of his CRM list must be code). std only.
// One table says which door asks which database function with which checked values. A name outside the table is never asked.

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum K { Uuid, Text(usize), Int, Bool, Obj, Arr, Uuids, Texts, Time, Body, Yes }
use K::*;

pub struct Door { pub name: &'static str, pub sql: &'static str, pub args: &'static [(&'static str, &'static str, K)] }

macro_rules! d { ($n:literal, $s:literal $(, $p:literal = $k:literal : $t:expr)*) => { Door { name: $n, sql: $s, args: &[$(($p, $k, $t)),*] } } }

/// Doors of a signed-in person: the person always comes from the sign-in, never from the call.
pub const DOORS: &[Door] = &[
    d!("crm.timeline.all", "crm_timeline291", "p_email" = "email": Text(254), "p_kinds" = "kinds": Texts, "p_before" = "before": Time, "p_limit" = "limit": Int),
    d!("crm.looks", "crm_looks_of291", "p_kind" = "kind": Text(40), "p_ref" = "ref": Text(254)),
    d!("crm.notes.list", "crm_notes_list291", "p_email" = "email": Text(254), "p_deal" = "deal_id": Uuid),
    d!("crm.notes.add", "crm_note_add291", "p_note" = "": Body),
    d!("crm.notes.sync", "crm_notes_sync291", "p_notes" = "notes": Arr),
    d!("crm.calls.log", "crm_call_log291", "p" = "": Body),
    d!("crm.calls.list", "crm_calls_list291", "p_email" = "email": Text(254)),
    d!("crm.leadFromMail", "crm_lead_from_mail291", "p_thread" = "thread_id": Uuid),
    d!("crm.segments.list", "crm_segments_list291"),
    d!("crm.segments.save", "crm_segment_save291", "p_id" = "id": Uuid, "p_name" = "name": Text(80), "p_rule" = "rule": Obj, "p_delete" = "delete": Bool),
    d!("crm.segments.people", "crm_segment_people291", "p_id" = "id": Uuid),
    d!("crm.hygiene", "crm_hygiene291"),
    d!("crm.form.embed", "crm_form_embed291", "p_form" = "form_id": Uuid),
    d!("crm.groups.list", "crm_groups_list291"),
    d!("crm.groups.save", "crm_groups_save291", "p" = "": Body),
    d!("crm.assign.next", "crm_assign_next291", "p_group" = "group_id": Uuid, "p_deal" = "deal_id": Uuid, "p_lead" = "lead_id": Uuid),
    d!("crm.inbox.list", "crm_inbox_list291", "p_address" = "address": Text(254)),
    d!("crm.inbox.set", "crm_inbox_set291", "p_address" = "address": Text(254), "p_group" = "group_id": Uuid, "p_remove" = "remove": Bool),
    d!("crm.inbox.assign", "crm_inbox_assign291", "p_thread" = "thread_id": Uuid, "p_owner" = "owner": Text(254), "p_version" = "version": Int),
    d!("crm.sla.state", "crm_sla_list291"),
    d!("crm.sla.save", "crm_sla_save291", "p_kind" = "kind": Text(40), "p_hours" = "hours": Int, "p_warn" = "warn_hours": Int),
    d!("crm.alerts", "crm_alerts_list291", "p_read" = "read": Uuids),
    d!("crm.templates.list", "crm_templates_list291", "p_kind" = "kind": Text(40)),
    d!("crm.templates.save", "crm_template_save291", "p" = "": Body),
    d!("crm.quotes.list", "crm_quotes_list291", "p_id" = "id": Uuid),
    d!("crm.quotes.save", "crm_quote_save291", "p" = "": Body),
    d!("crm.quotes.send", "crm_quote_send291", "p_id" = "id": Uuid, "p_version" = "version": Int),
    d!("crm.renewals", "crm_renewals291", "p_days" = "days": Int),
    d!("crm.invoices.list", "crm_invoices_list291", "p_id" = "id": Uuid),
    d!("crm.invoices.save", "crm_invoice_save291", "p" = "": Body),
    d!("crm.invoices.send", "crm_invoice_send291", "p_id" = "id": Uuid),
    d!("crm.invoices.paid", "crm_invoice_paid291", "p" = "": Body),
    d!("crm.invoices.void", "crm_invoice_void291", "p_id" = "id": Uuid, "p_stop_repeat" = "stop_repeat": Bool),
    d!("crm.tickets.list", "crm_tickets_list291", "p_id" = "id": Uuid),
    d!("crm.tickets.save", "crm_ticket_save291", "p" = "": Body),
    d!("crm.portal.link", "crm_portal_link291", "p_email" = "email": Text(254), "p_stop" = "stop": Bool, "p_document" = "document": Obj),
    d!("crm.consent.set", "crm_consent_set291", "p_email" = "email": Text(254), "p_kind" = "kind": Text(40), "p_given" = "given": Bool, "p_how" = "how": Text(300)),
    d!("crm.sequences.list", "crm_sequences_list291"),
    d!("crm.sequences.save", "crm_sequence_save291", "p" = "": Body),
    d!("crm.sequences.enroll", "crm_sequence_enroll291", "p_seq" = "sequence_id": Uuid, "p_emails" = "emails": Texts, "p_deal" = "deal_id": Uuid, "p_stop" = "stop": Bool),
    d!("crm.campaigns.list", "crm_campaigns_list291"),
    d!("crm.campaigns.save", "crm_campaign_save291", "p" = "": Body),
    d!("crm.campaigns.start", "crm_campaign_start291", "p_id" = "id": Uuid, "p_people" = "people": Int, "p_stop" = "stop": Bool),
    d!("crm.score.rules", "crm_score_save291"),
    d!("crm.score.save", "crm_score_save291", "p_rules" = "rules": Arr),
    d!("crm.rules.list", "crm_rules_list291"),
    d!("crm.rules.save", "crm_rule_save291", "p" = "": Body),
    d!("crm.rules.delete", "crm_rule_save291", "p" = "delete": Yes),
    d!("crm.report.sales", "crm_sales291", "p_days" = "days": Int),
    d!("crm.report.forecast", "crm_forecast291"),
    d!("crm.report.leaders", "crm_leaders291", "p_days" = "days": Int),
    d!("crm.reports.list", "crm_reports_list291"),
    d!("crm.reports.run", "crm_reports_list291", "p_run" = "id": Uuid, "p_def" = "def": Obj),
    d!("crm.reports.save", "crm_report_save291", "p" = "": Body),
    d!("crm.reports.schedule", "crm_report_save291", "p" = "": Body),
];

/// Doors of the customer of a company: no sign-in, the long secret in the link is the only key.
pub const PUBLIC: [&str; 5] = ["crm.portal.open", "crm.portal.ticket", "crm.quote.sign", "crm.visit", "crm.mail.stop"];
/// Answered here and not by one plain database call: the engine reads the company's own website.
pub const COMPANY: &str = "crm.company.details";

pub fn door(p: &str) -> Option<&'static Door> { DOORS.iter().find(|d| d.name == p) }
pub fn owns_name(p: &str) -> bool { p == COMPANY || door(p).is_some() }

pub fn uuid_ok(s: &str) -> bool {
    s.len() == 36 && s.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { b.is_ascii_hexdigit() })
}
pub fn token_ok(s: &str) -> bool { s.len() == 64 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }

/// A plain time from a browser: digits, T, Z, colon, dot, plus, minus only. The database reads it; nothing else passes.
pub fn time_ok(s: &str) -> bool { (10..=40).contains(&s.len()) && s.as_bytes()[..4].iter().all(|b| b.is_ascii_digit()) && s.bytes().all(|b| b.is_ascii_digit() || matches!(b, b'T' | b'Z' | b':' | b'.' | b'+' | b'-')) }

/// One line, no control and no direction-changing character, at most `max` characters.
pub fn clean(s: &str, max: usize) -> String {
    s.chars().filter(|c| !c.is_control() && !matches!(*c, '\u{200B}'..='\u{200F}' | '\u{202A}'..='\u{202E}' | '\u{2066}'..='\u{2069}' | '\u{FEFF}')).take(max).collect::<String>().trim().to_string()
}

/// The refusal of the database in plain words. An unknown word never reaches a screen as it is.
pub fn refusal(why: &str) -> (u16, &'static str) {
    match why {
        "not_in_this_package" => (403, "This is not part of your package."),
        "managers_only" => (403, "Only an owner or an admin can do this."),
        "viewer_only_reads" => (403, "Your role can only read."),
        "no_workspace" | "no_company" | "not_a_member" | "no_org" => (403, "No company is linked to this account yet."),
        "not_found" | "deal_not_found" | "mail_not_found" => (404, "Not found."),
        "link_ended" => (410, "This link has ended. Please ask for a new one."),
        "someone_changed_it" => (409, "Someone else changed this. Please open it again."),
        "someone_was_faster" => (409, "Someone else took this first."),
        "name_is_used" => (409, "That name is already used."),
        "used_by_a_campaign" => (409, "A campaign still uses this."),
        "already_sent" => (409, "This was already sent."),
        "already_signed" => (409, "This is already signed."),
        "the_quote_changed" => (409, "The quote changed. Please read it again before you sign."),
        "the_number_changed" => (409, "The number of people changed. Please check it again."),
        "not_waiting_for_money" => (409, "This invoice is not waiting for a payment."),
        "not_open_for_signing" => (409, "This quote is not open for signing."),
        "cannot_be_void" => (409, "This invoice can no longer be cancelled."),
        "quote_is_not_signed" => (409, "This quote is not signed yet."),
        "date_is_over" => (409, "The last day of this has passed."),
        "please_wait" | "too_many_links" => (429, "Please wait a little and try again."),
        "no_more_rules_in_this_package" => (403, "You have all the rules of your package in use."),
        "name_needed" => (400, "Please write a name."),
        "name_and_text_needed" => (400, "Please write a name and a text."),
        "note_is_empty_or_too_long" => (400, "Please write a note of up to 5,000 letters."),
        "contact_or_deal_needed" => (400, "Please choose a contact or a deal."),
        "one_deal_or_one_lead" => (400, "Please choose one deal or one lead."),
        "person_not_in_company" => (400, "That person is not in your company."),
        "nobody_in_this_group" => (400, "Nobody is in this group."),
        "address_not_in_company" => (400, "That address is not one of your company's mailboxes."),
        "that_is_the_mailbox_of_a_person" => (400, "That is the mailbox of a person, not a shared one."),
        "not_a_customer_address" => (400, "That address belongs to your own company."),
        "no_contact_of_this_company" => (400, "You have no contact of that company yet."),
        "title_customer_and_currency_needed" => (400, "Please write a title, the customer's address and the currency."),
        "customer_subject_and_text_needed" => (400, "Please write the customer's address, a subject and a text."),
        "lines_not_possible" => (400, "Please check the lines: a text, a number and a price."),
        "amount_not_possible" => (400, "Please check the amount."),
        "due_date_needed" => (400, "Please choose the last day for the payment."),
        "hours_not_possible" => (400, "Please check the hours."),
        "rule_not_understood" => (400, "Please check the rule."),
        "steps_not_understood" => (400, "Please check the steps."),
        "report_not_understood" => (400, "Please check the report."),
        "page_not_understood" => (400, "A page starts with / and has no spaces or ? marks. For example /pricing or /price_list.html."),
        "segment_needed" => (400, "Please choose who gets this."),
        "at_most_20000_people" => (400, "One campaign goes to at most 20,000 people."),
        "between_1_and_200_people" => (400, "Please choose 1 to 200 people."),
        "between_1_and_100_notes" => (400, "Please send 1 to 100 notes at a time."),
        "the_person_said_no" => (409, "This person asked not to get such mail."),
        "say_how_the_yes_was_given" => (400, "Please write how the person said yes."),
        "time_zone_not_known" => (400, "Please choose a time zone."),
        "owner_only" => (403, "Only the owner of the company can do this."),
        "you_would_lock_yourself_out" => (409, "Your own address is not in this list. You would lock yourself out."),
        "network_not_understood" => (400, "Please check the network. It looks like 203.0.113.0/24."),
        "network_not_allowed" => (403, "Your company allows access from its own offices only."),
        "key_not_known" => (401, "This key is not known."),
        "too_many_keys" => (409, "You have reached the limit. Please remove one first."),
        "unknown_kind" => (400, "Please choose what you need from the list."),
        "address_not_understood" => (400, "Please write a full address that starts with https://"),
        "colour_not_understood" => (400, "Please choose a colour."),
        "picture_not_possible" => (400, "Please choose a PNG, JPEG or WebP picture of up to 145 KB."),
        "reason_needed" => (400, "Please write a reason."),
        "field_is_hidden" => (403, "This contains a field that your role can not see."),
        "write_two_letters" => (400, "Please write at least two letters."),
        "nothing_was_stored" => (403, "Nothing was stored."),
        _ => (400, "The request could not be completed."),
    }
}

/// The text of one waiting mail: the customer page link and the stop line are written here, so a secret never stands in a saved text.
pub fn mail_text(body: &str, link: &str, stop: &str) -> Option<String> {
    let page = if token_ok(link) { format!("https://anexomail.com/c/{link}") } else { String::new() };
    if body.contains("{{link}}") && page.is_empty() { return None; } // a mail that promises a link and has none never leaves
    let mut t = body.replace("{{link}}", &page).replace("\r\n", "\n").replace('\r', "\n");
    t.retain(|c| c == '\n' || c == '\t' || !c.is_control());
    if token_ok(stop) { t.push_str(&format!("\n\n--\nDo you not want these mails? Stop them here:\n{}", stop_url(stop))); }
    Some(t.replace('\n', "\r\n"))
}
/// A readable sender name from the address when the person has none: dots, dashes and underscores become spaces, each word starts with a capital.
pub fn name_from_address(addr: &str) -> String {
    let local = addr.split('@').next().unwrap_or("");
    let words: Vec<String> = local.split(|ch: char| ch == '.' || ch == '_' || ch == '-' || ch == '+').filter(|w| !w.is_empty() && w.chars().all(|ch| ch.is_alphanumeric()))
        .map(|w| { let mut it = w.chars(); match it.next() { Some(f) => f.to_uppercase().collect::<String>() + &it.as_str().to_lowercase(), None => String::new() } }).collect();
    clean(&words.join(" "), 60)
}
pub fn stop_url(t: &str) -> String { format!("https://anexomail.com/rpc/crm.mail.stop?t={t}") }
/// RFC 2369 and RFC 8058: the one-click stop of the person's own mail program.
pub fn stop_headers(stop: &str) -> String {
    if token_ok(stop) { format!("List-Unsubscribe: <{}>\r\nList-Unsubscribe-Post: List-Unsubscribe=One-Click\r\n", stop_url(stop)) } else { String::new() }
}

pub fn html(s: &str) -> String { s.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;").replace('"', "&quot;").replace('\'', "&#39;") }
pub fn page(title: &str, inner: &str) -> String {
    format!("<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><meta name=\"robots\" content=\"noindex\"><title>{0}</title><style>body{{font:16px/1.5 system-ui,sans-serif;margin:0;padding:20px;color:#14213d;background:#fff}}main{{max-width:520px;margin:auto}}h1{{font-size:20px}}label{{display:block;margin:14px 0 4px}}input,select,textarea,button{{font:inherit;box-sizing:border-box;width:100%;min-height:44px;padding:10px;border:1px solid #aab4c5;border-radius:8px}}button{{margin-top:18px;background:#1b2f66;color:#fff;border:0;cursor:pointer}}.hp{{position:absolute;left:-9999px}}</style></head><body><main><h1>{0}</h1>{1}</main></body></html>", html(title), inner)
}
/// The lines a company puts on its own website: a plain frame, no script of ours on their page.
pub fn embed_code(slug: &str, name: &str) -> String {
    format!("<iframe src=\"https://anexomail.com/rpc/crm.form.page?f={slug}\" title=\"{}\" style=\"width:100%;min-height:560px;border:0\" loading=\"lazy\"></iframe>", html(&clean(name, 60)))
}
pub fn slug_ok(s: &str) -> bool { s.len() == 16 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }

/// A sent form (a=b&c=d), at most 40 values of at most 2,000 letters.
pub fn form_values(b: &str) -> Vec<(String, String)> {
    fn un(s: &str) -> String {
        let b = s.as_bytes(); let (mut o, mut i) = (Vec::with_capacity(b.len()), 0);
        while i < b.len() {
            match b[i] {
                b'+' => o.push(b' '),
                b'%' if i + 2 < b.len() && b[i + 1].is_ascii_hexdigit() && b[i + 2].is_ascii_hexdigit() => {
                    let h = |c: u8| (c as char).to_digit(16).unwrap_or(0) as u8;
                    o.push(h(b[i + 1]) * 16 + h(b[i + 2])); i += 2;
                }
                c => o.push(c),
            }
            i += 1;
        }
        String::from_utf8_lossy(&o).chars().take(2000).collect()
    }
    b.split('&').filter(|p| !p.is_empty()).take(40).map(|p| { let (k, v) = p.split_once('=').unwrap_or((p, "")); (un(k), un(v)) }).collect()
}

/// Public mail services: an address there belongs to a person, not to a company, so no company is looked up for it.
pub fn shared_mail(d: &str) -> bool {
    matches!(d, "gmail.com" | "googlemail.com" | "outlook.com" | "hotmail.com" | "live.com" | "msn.com" | "yahoo.com" | "yahoo.co.uk" | "ymail.com" | "icloud.com" | "me.com" | "mac.com" | "aol.com" | "gmx.com" | "gmx.de" | "web.de" | "proton.me" | "protonmail.com" | "tuta.com" | "tutanota.com" | "zoho.com" | "mail.com" | "yandex.com" | "yandex.ru" | "mail.ru" | "qq.com" | "163.com")
}
/// What a company says about itself on its own first page. Nothing is guessed; a missing part stays empty.
#[derive(Debug, Default, PartialEq)]
pub struct Page { pub title: String, pub about: String, pub phone: String, pub place: String, pub name: String, pub industry: String, pub size: String }
pub fn read_page(t: &str) -> Page {
    let low = t.to_ascii_lowercase(); // same byte positions as t
    let title = low.find("<title").and_then(|a| low[a..].find('>').map(|b| a + b + 1)).and_then(|a| low[a..].find("</title").map(|b| t[a..a + b].to_string())).unwrap_or_default();
    let attr = |tag: &str, name: &str| -> String {
        let l = tag.to_ascii_lowercase();
        for q in ['"', '\''] { if let Some(a) = l.find(&format!("{name}={q}")) { let a = a + name.len() + 2; if let Some(b) = tag[a..].find(q) { return tag[a..a + b].to_string(); } } }
        String::new()
    };
    let (mut about, mut name, mut i) = (String::new(), String::new(), 0);
    while let Some(a) = low[i..].find("<meta") {
        let s = i + a; let e = low[s..].find('>').map(|b| s + b).unwrap_or(t.len()); let tag = &t[s..e];
        if matches!(attr(tag, "name").to_ascii_lowercase().as_str(), "description") || attr(tag, "property").eq_ignore_ascii_case("og:description") { let c = attr(tag, "content"); if about.is_empty() { about = c; } }
        else if attr(tag, "property").eq_ignore_ascii_case("og:site_name") && name.is_empty() { name = attr(tag, "content"); }
        i = e.max(s + 5); if i >= t.len() { break; }
    }
    let phone = low.find("href=\"tel:").map(|a| a + 10).and_then(|a| t[a..].find('"').map(|b| t[a..a + b].to_string())).unwrap_or_default();
    let js = |k: &str| low.find(&format!("\"{k}\"")).and_then(|a| { let r = &t[a + k.len() + 2..]; let r = r.trim_start().strip_prefix(':')?.trim_start().strip_prefix('"')?; r.find('"').map(|b| r[..b].to_string()) }).unwrap_or_default();
    let place = ["streetaddress", "addresslocality", "addresscountry"].iter().map(|k| js(k)).filter(|x| !x.is_empty()).collect::<Vec<_>>().join(", ");
    // the public company facts a site writes for search engines (schema.org Organization): legal name, industry, people
    if name.is_empty() { name = js("legalname"); }
    let industry = js("industry");
    let size = low.find("\"numberofemployees\"").map(|a| {
        let r = &low[a + 19..]; let mut end = r.len().min(200); while !r.is_char_boundary(end) { end -= 1; }
        let r = r[..end].trim_start_matches([' ', ':', '\n', '\r', '\t']); let r = if r.starts_with('{') { r.split('}').next().unwrap_or("") } else { r.split([',', '}', '\n']).next().unwrap_or("") };
        let ns: Vec<u64> = r.split(|c: char| !c.is_ascii_digit()).filter_map(|x| x.parse::<u64>().ok()).filter(|x| (1..=10_000_000).contains(x)).take(2).collect();
        match ns.as_slice() { [a] => a.to_string(), [a, b] if a <= b => format!("{a} to {b}"), _ => String::new() }
    }).unwrap_or_default();
    let un = |s: String, n: usize| clean(&s.replace("&amp;", "&").replace("&quot;", "\"").replace("&#39;", "'").replace("&nbsp;", " ").replace("&ndash;", "-").replace(['\n', '\r', '\t'], " "), n);
    let phone: String = phone.replace("%20", " ").chars().filter(|c| c.is_ascii_digit() || matches!(c, '+' | ' ' | '-' | '(' | ')')).take(40).collect();
    Page { title: un(title, 200), about: un(about, 1000), phone: phone.trim().to_string(), place: un(place, 300), name: un(name, 120), industry: un(industry, 120), size }
}

#[cfg(test)]
mod tests {
    use super::*;
    const T: &str = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";
    #[test]
    fn every_door_is_named_once_and_asks_only_its_own_file() {
        for (i, a) in DOORS.iter().enumerate() {
            assert!(DOORS[..i].iter().all(|b| b.name != a.name), "{}", a.name);
            assert!(a.name.starts_with("crm.") && a.sql.starts_with("crm_") && a.sql.ends_with("291"));
            assert!(!PUBLIC.contains(&a.name), "a customer door is never a door of a person: {}", a.name);
        }
        assert!(owns_name("crm.company.details") && !owns_name("crm.tick") && !owns_name("crm.portal.open") && !owns_name("crm.board") && !owns_name("crm.timeline"));
    }
    #[test]
    fn mail_never_leaves_with_a_broken_link_and_carries_the_stop_line() {
        assert!(mail_text("open {{link}}", "", "").is_none() && mail_text("open {{link}}", "x\r\nBcc: a@b.c", "").is_none());
        let m = mail_text("open {{link}}\n", T, T).unwrap();
        assert!(m.contains(&format!("/c/{T}")) && m.contains("crm.mail.stop?t=") && !m.replace("\r\n", "").contains('\n'));
        assert_eq!(name_from_address("business.max.test@anexomail.com"), "Business Max Test");
        assert_eq!(name_from_address("sara_KHAN-2@x.com"), "Sara Khan 2");
        assert_eq!(name_from_address("<x>\"@a.com"), "");
        assert!(stop_headers("a\r\nBcc: x").is_empty() && stop_headers(T).contains("One-Click"));
    }
    #[test]
    fn a_page_can_not_carry_a_script_and_a_form_is_read_whole() {
        assert!(!page("<script>x</script>", "").contains("<script>"));
        assert!(!embed_code("0123456789abcdef", "\"><script>").contains("<script>"));
        assert_eq!(form_values("a=1+2&b=%C3%A9&c=%zz&d=%4"), vec![("a".into(), "1 2".into()), ("b".into(), "é".into()), ("c".into(), "%zz".into()), ("d".into(), "%4".into())]);
        assert_eq!(form_values(&"x=1&".repeat(500)).len(), 40);
    }
    #[test]
    fn a_company_page_is_read_and_never_guessed() {
        let r = read_page("<TITLE>Acme &amp; Co\n</TITLE><meta name='description' content='We make things'><a href=\"tel:+44%2020 1\">x</a>{\"addressLocality\": \"Leeds\"}");
        assert_eq!((r.title.as_str(), r.about.as_str(), r.place.as_str()), ("Acme & Co", "We make things", "Leeds"));
        assert_eq!(read_page(""), Page::default());
        let r = read_page("<meta property=\"og:site_name\" content=\"Acme Works\"><script>{\"@type\":\"Organization\",\"industry\":\"Roofing\",\"numberOfEmployees\": {\"@type\":\"QuantitativeValue\",\"minValue\":11,\"maxValue\":50}}</script>");
        assert_eq!((r.name.as_str(), r.industry.as_str(), r.size.as_str()), ("Acme Works", "Roofing", "11 to 50"));
        assert_eq!(read_page("{\"numberOfEmployees\":\"250\"}").size, "250");
        assert_eq!(read_page("{\"numberOfEmployees\":\"many\"}").size, "");
        let _ = read_page("\"numberOfEmployees\":é"); let _ = read_page("\"numberOfEmployees\"");
        for bad in ["<title", "<meta", "<title>é", "<meta content=\"é", "\"addressLocality\":", "href=\"tel:"] { let _ = read_page(bad); let _ = read_page(&format!("İ{bad}İ")); }
        assert!(!clean("a\u{202E}b\r\nc", 50).contains(['\r', '\n', '\u{202E}']));
    }
    #[test]
    fn shapes() {
        assert!(time_ok("2026-12-29T10:00:00.000Z") && !time_ok("now()") && !time_ok("2026'; drop") && token_ok(T) && !token_ok("A"));
        assert_eq!(refusal("link_ended").0, 410);
        assert!(!refusal("PGRST: relation").1.contains("PGRST"));
    }
}
