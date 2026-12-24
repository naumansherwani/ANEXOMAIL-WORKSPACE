// orgexp_core: pure rules of the Org one-click export (P7.2 AW-DX, SQL E277). std only.
// The road is WebTransport primary, HTTP/3 fallback (SQL E275); Rust + Tokio + Axum is only the engine that streams the file.
// Lovable spec lovable-gold/awam/server/routes/org.ts 561-596 (frozen) cut every table at 5000 rows, had a founder branch,
// turned errors into empty lists, wrote a ledger line with no hash and signed nothing. Each of those is closed here or in E277.

pub const KINDS: [&str; 6] = ["members", "mail_threads", "calendar_events", "work_tasks", "crm_leads", "crm_deals"];
pub const PAGE: i64 = 1000;
pub const RECEIPT_PATH: &str = "/org/export/receipt";

pub fn owns_name(proc: &str) -> bool {
    proc == "org.export.ticket"
}

/// A ticket is exactly 64 lowercase hex (two random uuids without dashes, made by the database).
pub fn ticket_ok(t: &str) -> bool {
    t.len() == 64 && t.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

/// One file per kind: JSON lines, one row per line, nothing dropped.
pub fn file_name(kind: &str) -> Option<String> {
    if KINDS.contains(&kind) {
        Some(format!("{kind}.jsonl"))
    } else {
        None
    }
}

/// The text the engine signs (Ed25519 AND ML-DSA-65): job, company, the SHA-256 and SHA-512 of the manifest, the row counts.
pub fn receipt_text(job: &str, org: &str, manifest_sha256: &str, manifest_sha512: &str, counts: &[(String, u64)]) -> String {
    let mut s = format!("anexo-org-export-v1\njob {job}\norg {org}\nmanifest-sha256 {manifest_sha256}\nmanifest-sha512 {manifest_sha512}\n");
    for (k, n) in counts {
        s.push_str(&format!("rows {k} {n}\n"));
    }
    s
}

/// A nonce for the statement: 32 lowercase hex, taken from the first 16 bytes of the manifest SHA-256 (bound to the file).
pub fn nonce_of(manifest_sha256: &str) -> String {
    manifest_sha256.chars().take(32).collect()
}

pub fn zip_name(org_label: &str, unix: i64) -> String {
    let clean: String = org_label.chars().filter(|c| c.is_ascii_alphanumeric() || *c == '-').take(40).collect();
    let clean = if clean.is_empty() { "company".to_string() } else { clean };
    format!("anexomail-org-export-{clean}-{unix}.zip")
}

pub fn words(code: &str) -> &'static str {
    match code {
        "owner_only" => "Only the company owner can export all company data.",
        "plan_refused" => "Full company export is part of Business and above.",
        "too_many_exports" => "Too many exports in a short time. Please try again in an hour.",
        "ticket_invalid" | "ticket_used" | "ticket_expired" => "This download link has ended. Please start the export again.",
        "unauthorized" => "Please sign in again.",
        _ => "The export could not be made right now. Please try again.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn rules_hold() {
        assert!(owns_name("org.export.ticket") && !owns_name("org.export") && !owns_name("org.export.ticketx"));
        assert!(ticket_ok(&"a".repeat(64)) && !ticket_ok(&"A".repeat(64)) && !ticket_ok(&"a".repeat(63)) && !ticket_ok("../etc"));
        assert_eq!(file_name("members").as_deref(), Some("members.jsonl"));
        assert!(file_name("auth.users").is_none() && file_name("crm_deals; drop").is_none());
        let t = receipt_text("j", "o", "aa", "bb", &[("members".into(), 3)]);
        assert!(t.contains("rows members 3") && t.contains("manifest-sha512 bb"));
        assert_eq!(nonce_of(&"f".repeat(64)).len(), 32);
        assert_eq!(zip_name("Acme Ltd/../", 7), "anexomail-org-export-AcmeLtd-7.zip");
        assert!(!words("owner_only").to_lowercase().contains("rust"));
    }
}
