// pkgx_core — pure rules of the package door (SQL E290, AW-PACKAGE-TRUTH, his 29 Dec 2026 08:26 and 09:06 words). std only.
//   workspace.package  AUTH {org_id?} -> what this company has, from the ONE package table of the database.
// The answer carries only what the company has and what is coming to its package. It never lists what it does not have and never says
// "locked": the screens draw what comes back and nothing else (his 07:14 word, no lock sign).

pub const PROCS: [&str; 1] = ["workspace.package"];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

/// Words that may never reach a screen from this door.
pub const NEVER_SHOWN: [&str; 4] = ["locked", "upgrade to unlock", "not included", "unavailable on your plan"];

/// True when nothing in the answer text says that something is closed.
pub fn no_closed_words(text: &str) -> bool {
    let t = text.to_ascii_lowercase();
    !NEVER_SHOWN.iter().any(|w| t.contains(w))
}

/// A feature name as the database writes it: area.name, lower case.
pub fn feat_shape_ok(f: &str) -> bool {
    let Some((a, n)) = f.split_once('.') else { return false };
    (2..=20).contains(&a.len()) && (2..=60).contains(&n.len()) && a.bytes().all(|b| b.is_ascii_lowercase() || b == b'_') && n.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'_')
}

pub fn refusal(reason: &str) -> (u16, &'static str, &'static str) {
    match reason {
        "not_a_member" => (403, "not_allowed", "You are not a member of this company."),
        _ => (502, "package_failed", "Your package could not be read."),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names_and_words() {
        assert!(owns_name("workspace.package") && !owns_name("workspace.personal") && !owns_name("workspace.setActive"));
        assert!(feat_shape_ok("support.access") && feat_shape_ok("calendar.find_a_time_for_everyone"));
        assert!(!feat_shape_ok("Support.access") && !feat_shape_ok("x.y") && !feat_shape_ok("crm.x'); drop") && !feat_shape_ok("nodot"));
        assert!(no_closed_words("Up to 570 users") && !no_closed_words("This is LOCKED") && !no_closed_words("Upgrade to unlock"));
        assert_eq!(refusal("not_a_member").0, 403);
        assert_eq!(refusal("anything").0, 502);
    }
}
