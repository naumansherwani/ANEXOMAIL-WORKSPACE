// ============================================================================
// crmw_core.rs — wave B3 (13 Dec 2026, his word: every finding fixed; D2 no founder branch; D3 four eyes): the pure half of the nine CRM
// doors the Lovable crm.ts still served from Bun (evidence, activities, shared, assignShared, mentions, approvals, decideApproval, audit, permissions).
// Every read is filtered by the caller's company INSIDE the database (SQL E236, finding C1); an error stays an error (C7); the approvals
// decision is one door with the four-eyes rule (C3); assign is one door with the audit and ledger line (C4); no founder branch (C2).
// std-only: `rustc --edition 2024 --test crmw_core.rs`.
// ============================================================================

pub const PROCS: &[&str] = &[
    "crm.evidence",
    "crm.activities",
    "crm.shared",
    "crm.assignShared",
    "crm.mentions",
    "crm.approvals",
    "crm.decideApproval",
    "crm.audit",
    "crm.permissions",
];

pub fn owns_name(proc: &str) -> bool {
    PROCS.contains(&proc)
}

/// A uuid in its plain 36-character form (nothing else ever reaches a SQL argument as an id).
pub fn uuid_ok(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36 && b.iter().enumerate().all(|(i, c)| if matches!(i, 8 | 13 | 18 | 23) { *c == b'-' } else { c.is_ascii_hexdigit() })
}

/// The first non-empty text of several input names (the screen sends {id, assignee}; the old route read item_id and assigned_to: both work).
pub fn first_text<'a>(vals: &[Option<&'a str>]) -> &'a str {
    vals.iter().flatten().map(|s| s.trim()).find(|s| !s.is_empty()).unwrap_or("")
}

pub fn decision_ok(d: &str) -> bool {
    matches!(d, "approved" | "rejected")
}

/// HTTP status of a refusal the SQL door answered as data.
pub fn door_status(error: &str) -> u16 {
    match error {
        "unauthorized" => 401,
        "no_workspace" => 409,
        "item_id_and_assignee_required" | "approval_id_and_decision_required" | "bad_kind" | "bad_request" => 400,
        "approval_not_found" | "item_not_found" => 404,
        "requester_cannot_decide" | "not_allowed_to_approve" => 403,
        "already_decided" | "item_closed" => 409,
        "assignee_not_in_workspace" => 422,
        _ => 422,
    }
}

/// Plain English for every refusal.
pub fn door_words(error: &str) -> &'static str {
    match error {
        "unauthorized" => "Please sign in again.",
        "no_workspace" => "You are not part of a company workspace yet.",
        "item_id_and_assignee_required" => "Choose an item and a teammate.",
        "approval_id_and_decision_required" => "Choose an approval and approve or reject it.",
        "bad_kind" => "Choose the inbox or the drafts.",
        "approval_not_found" => "This approval does not exist in your company.",
        "item_not_found" => "This item does not exist in your company.",
        "requester_cannot_decide" => "You asked for this approval, so somebody else must decide it.",
        "not_allowed_to_approve" => "You are not allowed to approve. An owner, an admin or a person with approval rights can.",
        "already_decided" => "This approval has already been decided. A decision is final.",
        "item_closed" => "This item is done and cannot be assigned again.",
        "assignee_not_in_workspace" => "This person is not a member of your company.",
        _ => "This could not be done right now.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names_and_ids() {
        assert_eq!(PROCS.len(), 9);
        assert!(owns_name("crm.decideApproval") && !owns_name("crm.deals") && !owns_name("crm.founder"));
        assert!(uuid_ok("123e4567-e89b-12d3-a456-426614174000"));
        for bad in ["", "123e4567e89b12d3a456426614174000", "123e4567-e89b-12d3-a456-42661417400z", "x'or'1=1"] {
            assert!(!uuid_ok(bad), "{bad}");
        }
        assert_eq!(first_text(&[None, Some("  "), Some(" a@b.c ")]), "a@b.c");
        assert!(decision_ok("approved") && decision_ok("rejected") && !decision_ok("Approved") && !decision_ok("maybe"));
    }
    #[test]
    fn four_eyes_refusals_are_plain_and_have_their_status() {
        assert_eq!(door_status("requester_cannot_decide"), 403);
        assert_eq!(door_status("not_allowed_to_approve"), 403);
        assert_eq!(door_status("already_decided"), 409);
        assert_eq!(door_status("no_workspace"), 409);
        for e in ["unauthorized", "no_workspace", "requester_cannot_decide", "not_allowed_to_approve", "already_decided", "item_closed", "assignee_not_in_workspace", "zzz"] {
            let w = door_words(e);
            assert!(w.ends_with('.') && w.is_ascii(), "{e}");
        }
    }
}
