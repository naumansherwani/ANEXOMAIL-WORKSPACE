// ============================================================================
// secpx_core.rs — wave B2 (13 Dec 2026, his word: every finding fixed, D4 = only a domain the company verified): the pure half of the
// Security ownership proof (Rust twin of the Lovable /api/security/proof and /proof/run, SQL E235).
//
// Findings closed here and in secpx_glue.rs:
//   S1 any domain was "proven"       -> the SQL door security_proof_begin235 accepts only a verified domain of the caller's own company (or the platform's own);
//   S2 TLS probed OUR mail host      -> the probe goes to the host the domain's OWN MX record names (lowest preference), STARTTLS on port 25,
//                                       the certificate checked for that host name, and the answer says which host was probed;
//   S3, S5 lock and one transaction   -> security_proof_record235 (proof + checks + both ledger lines in one statement);
//   S4 no brake                       -> security_proof_begin235 (ten runs per company, five per person in ten minutes);
//   S6 the company could not see it  -> security_proof_list235.
// Checks: SPF, DKIM, DMARC policy, DMARC enforced, MX, TLS on the domain's mail server, MTA-STS (RFC 8461), TLS reporting (RFC 8460).
// std-only: `rustc --edition 2024 --test secpx_core.rs`.
// ============================================================================

pub const PROCS: &[&str] = &["security.proof", "security.runProof"];

pub fn owns_name(proc: &str) -> bool {
    PROCS.contains(&proc)
}

/// The platform's own domain: the old default when no domain is given (the SQL table security_platform_domains235 decides who may check it).
pub const DEFAULT_DOMAIN: &str = "anexomail.com";

/// A domain as a person types it -> lower case, no spaces, no trailing dot; None when it is not a domain.
pub fn domain_norm(s: &str) -> Option<String> {
    let d = s.trim().trim_end_matches('.').to_ascii_lowercase();
    if d.is_empty() || d.len() > 253 || !d.contains('.') {
        return None;
    }
    let labels: Vec<&str> = d.split('.').collect();
    for l in &labels {
        if l.is_empty() || l.len() > 63 || l.starts_with('-') || l.ends_with('-') || !l.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-') {
            return None;
        }
    }
    let tld = labels.last().unwrap();
    if tld.len() < 2 || !tld.bytes().all(|b| b.is_ascii_alphabetic()) {
        return None;
    }
    Some(d)
}

/// The mail server to probe: the MX with the lowest preference ("." = the domain says it takes no mail).
pub fn best_mx(mx: &[(u16, String)]) -> Option<String> {
    let mut v: Vec<(u16, String)> = mx.iter().map(|(p, h)| (*p, h.trim().trim_end_matches('.').to_ascii_lowercase())).filter(|(_, h)| !h.is_empty()).collect();
    v.sort();
    v.into_iter().next().map(|(_, h)| h).and_then(|h| domain_norm(&h))
}

fn cut(s: &str, n: usize) -> String {
    if s.chars().count() <= n { s.to_string() } else { format!("{}…", s.chars().take(n).collect::<String>()) }
}

fn spf_of(txt: &[String]) -> Option<String> {
    txt.iter().find(|t| t.trim_start().to_ascii_lowercase().starts_with("v=spf1")).cloned()
}

fn find_prefix(txt: &[String], prefix: &str) -> Option<String> {
    txt.iter().find(|t| t.trim_start().to_ascii_lowercase().starts_with(prefix)).cloned()
}

/// p= of a DMARC record (lower case), if there is one.
pub fn dmarc_policy(rec: &str) -> Option<String> {
    rec.split(';').map(|p| p.trim()).find_map(|p| p.strip_prefix("p=").or_else(|| p.strip_prefix("P=")).map(|v| v.trim().to_ascii_lowercase()))
}

/// The outcome of the STARTTLS probe of the domain's mail server.
#[derive(Debug, Clone, PartialEq)]
pub enum Tls {
    NoMx,
    Ok { host: String, version: String, suite: String },
    Failed { host: String, why: String },
}

pub struct Inputs<'a> {
    pub domain: &'a str,
    pub selector: &'a str,
    pub spf_txt: &'a [String],
    pub dkim_txt: &'a [String],
    pub dmarc_txt: &'a [String],
    pub mx: &'a [(u16, String)],
    pub mta_sts_txt: &'a [String],
    pub tls_rpt_txt: &'a [String],
    pub tls: &'a Tls,
}

fn check(name: &str, pass: bool, observed: Option<String>, expected: &str, fix: Option<String>) -> serde_like::Check {
    serde_like::Check { check: name.to_string(), result: if pass { "pass" } else { "fail" }.to_string(), observed: observed.map(|o| cut(&o, 480)), expected: expected.to_string(), fix: if pass { None } else { fix } }
}

/// Every check in plain English, the same names a person reads on the Security page.
pub fn checks(i: &Inputs) -> Vec<serde_like::Check> {
    let d = i.domain;
    let mut out = Vec::new();
    let spf = spf_of(i.spf_txt);
    let spf_strict = spf.as_deref().map(|s| { let l = s.to_ascii_lowercase(); l.contains("-all") || l.contains("~all") }).unwrap_or(false);
    out.push(check("SPF record", spf_strict, spf.clone(), "v=spf1 ... -all", Some(if spf.is_some() { format!("End the SPF record of {d} with -all (or ~all) so other servers know who may send for it.") } else { format!("Publish a TXT record on {d} that starts with v=spf1.") })));
    let dkim = i.dkim_txt.iter().find(|t| t.contains("p=") && !t.contains("p=;") && !t.trim_end().ends_with("p=")).cloned();
    out.push(check("DKIM key", dkim.is_some(), dkim.clone().or_else(|| i.dkim_txt.first().cloned()), &format!("{}._domainkey.{d} with p=", i.selector), Some(format!("Publish the DKIM public key at {}._domainkey.{d}.", i.selector))));
    let dmarc = find_prefix(i.dmarc_txt, "v=dmarc1");
    out.push(check("DMARC policy", dmarc.is_some(), dmarc.clone(), "v=DMARC1; p=quarantine or p=reject", Some(format!("Publish a TXT record at _dmarc.{d} that starts with v=DMARC1."))));
    let pol = dmarc.as_deref().and_then(dmarc_policy);
    let enforced = matches!(pol.as_deref(), Some("quarantine") | Some("reject"));
    out.push(check("DMARC enforced", enforced, dmarc.clone(), "p=quarantine or p=reject", Some("Move the DMARC policy from p=none to p=quarantine, then p=reject.".to_string())));
    let mx = best_mx(i.mx);
    out.push(check("MX record", mx.is_some(), if i.mx.is_empty() { None } else { Some(i.mx.iter().map(|(p, h)| format!("{p} {}", h.trim_end_matches('.'))).collect::<Vec<_>>().join(", ")) }, "at least one mail server", Some(format!("Publish an MX record on {d} that names your mail server."))));
    match i.tls {
        Tls::NoMx => out.push(check("TLS on the domain's mail server", false, None, "STARTTLS with TLS 1.3 or 1.2 and a valid certificate", Some(format!("{d} has no mail server to check: publish an MX record first.")))),
        Tls::Ok { host, version, suite } => {
            let modern = { let v = version.to_ascii_lowercase().replace(['_', ' '], "."); v.contains("1.3") || v.contains("1.2") };
            out.push(check("TLS on the domain's mail server", modern, Some(format!("{host}:25 {version} {suite}, certificate valid for {host}")), "STARTTLS with TLS 1.3 or 1.2 and a valid certificate", Some(format!("Turn on TLS 1.3 or 1.2 on {host}."))))
        }
        Tls::Failed { host, why } => out.push(check("TLS on the domain's mail server", false, Some(format!("{host}:25 {why}")), "STARTTLS with TLS 1.3 or 1.2 and a valid certificate", Some(format!("Check STARTTLS and the certificate of {host} on port 25.")))),
    }
    let sts = find_prefix(i.mta_sts_txt, "v=stsv1");
    out.push(check("MTA-STS policy", sts.is_some(), sts, "v=STSv1; id=...", Some(format!("Publish a TXT record at _mta-sts.{d} (v=STSv1) and the policy file, so mail to you is always sent encrypted."))));
    let rpt = find_prefix(i.tls_rpt_txt, "v=tlsrptv1");
    out.push(check("TLS reports", rpt.is_some(), rpt, "v=TLSRPTv1; rua=...", Some(format!("Publish a TXT record at _smtp._tls.{d} (v=TLSRPTv1; rua=mailto:...) to receive reports of failed encrypted delivery."))));
    out
}

/// A tiny check type (the glue turns it into JSON); kept std-only here so the file tests with rustc alone.
pub mod serde_like {
    #[derive(Debug, Clone, PartialEq)]
    pub struct Check {
        pub check: String,
        pub result: String,
        pub observed: Option<String>,
        pub expected: String,
        pub fix: Option<String>,
    }
}

/// HTTP status of a refusal the SQL door answered as data.
pub fn door_status(error: &str) -> u16 {
    match error {
        "unauthorized" => 401,
        "bad_domain" | "bad_checks" | "bad_host" => 400,
        "domain_not_verified" => 403,
        "too_many_runs" => 429,
        _ => 422,
    }
}

/// Plain English for every refusal.
pub fn door_words(error: &str) -> &'static str {
    match error {
        "unauthorized" => "Please sign in again.",
        "bad_domain" => "This is not a valid domain name.",
        "domain_not_verified" => "Only a domain your company has verified on the Domains page can be checked.",
        "too_many_runs" => "Too many checks in a short time. Please try again in ten minutes.",
        "bad_checks" | "bad_host" => "The check could not be saved. Please run it again.",
        _ => "The check could not be done right now.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn s(v: &[&str]) -> Vec<String> {
        v.iter().map(|x| x.to_string()).collect()
    }
    #[test]
    fn domain_rules() {
        assert_eq!(domain_norm(" Acme.CO.uk. ").as_deref(), Some("acme.co.uk"));
        for bad in ["", "localhost", "a..b.com", "-a.com", "a-.com", "a b.com", "a.c0m", "a.c", "x;rm.com"] {
            assert_eq!(domain_norm(bad), None, "{bad}");
        }
    }
    #[test]
    fn mx_lowest_preference_and_null_mx() {
        assert_eq!(best_mx(&[(20, "b.acme.com.".into()), (10, "A.acme.com".into())]).as_deref(), Some("a.acme.com"));
        assert_eq!(best_mx(&[(0, ".".into())]), None);
        assert_eq!(best_mx(&[]), None);
    }
    #[test]
    fn checks_all_pass_and_name_the_probed_host() {
        let tls = Tls::Ok { host: "mx.acme.com".into(), version: "TLSv1_3".into(), suite: "TLS13_AES_256_GCM_SHA384".into() };
        let spf = s(&["v=spf1 mx -all"]);
        let dkim = s(&["v=DKIM1; k=rsa; p=MIIB"]);
        let dmarc = s(&["v=DMARC1; p=reject; rua=mailto:x@acme.com"]);
        let mx = vec![(10u16, "mx.acme.com".to_string())];
        let sts = s(&["v=STSv1; id=1"]);
        let rpt = s(&["v=TLSRPTv1; rua=mailto:t@acme.com"]);
        let c = checks(&Inputs { domain: "acme.com", selector: "anexo1", spf_txt: &spf, dkim_txt: &dkim, dmarc_txt: &dmarc, mx: &mx, mta_sts_txt: &sts, tls_rpt_txt: &rpt, tls: &tls });
        assert_eq!(c.len(), 8);
        assert!(c.iter().all(|x| x.result == "pass" && x.fix.is_none()), "{c:?}");
        assert!(c[5].observed.as_deref().unwrap().starts_with("mx.acme.com:25"), "the answer says which host was probed (S2)");
    }
    #[test]
    fn checks_fail_with_plain_fixes() {
        let tls = Tls::NoMx;
        let spf = s(&["v=spf1 mx ?all"]);
        let dmarc = s(&["v=DMARC1; p=none"]);
        let e: Vec<String> = vec![];
        let c = checks(&Inputs { domain: "acme.com", selector: "anexo1", spf_txt: &spf, dkim_txt: &e, dmarc_txt: &dmarc, mx: &[], mta_sts_txt: &e, tls_rpt_txt: &e, tls: &tls });
        let r: Vec<&str> = c.iter().map(|x| x.result.as_str()).collect();
        assert_eq!(r, vec!["fail", "fail", "pass", "fail", "fail", "fail", "fail", "fail"]);
        assert!(c.iter().filter(|x| x.result == "fail").all(|x| x.fix.as_deref().map(|f| f.ends_with('.')).unwrap_or(false)));
        assert!(c[5].fix.as_deref().unwrap().contains("no mail server"));
    }
    #[test]
    fn old_tls_versions_fail() {
        let tls = Tls::Ok { host: "mx.acme.com".into(), version: "TLSv1_0".into(), suite: "x".into() };
        let e: Vec<String> = vec![];
        let c = checks(&Inputs { domain: "acme.com", selector: "s", spf_txt: &e, dkim_txt: &e, dmarc_txt: &e, mx: &[(1, "mx.acme.com".into())], mta_sts_txt: &e, tls_rpt_txt: &e, tls: &tls });
        assert_eq!(c[5].result, "fail");
    }
    #[test]
    fn refusals_in_plain_english() {
        assert_eq!(door_status("domain_not_verified"), 403);
        assert_eq!(door_status("too_many_runs"), 429);
        for e in ["unauthorized", "bad_domain", "domain_not_verified", "too_many_runs", "bad_checks", "anything"] {
            let w = door_words(e);
            assert!(w.ends_with('.') && w.is_ascii(), "{e}");
        }
        assert!(owns_name("security.runProof") && !owns_name("security.dashboard"));
        assert_eq!(dmarc_policy("v=DMARC1; p=Quarantine").as_deref(), Some("quarantine"));
    }
}
