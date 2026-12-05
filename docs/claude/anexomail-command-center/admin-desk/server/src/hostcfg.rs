// BL-R3A0-MIGRATE MIG-1 (SIDE: ADMIN DESK (RESOLUTION HUB), 5 Dec 2026): ONE place in the Hub server for the Hub host name.
// Before this file the name was written in main.rs, dbsc.rs and passkey.rs (and the CSP line); a future name change is now ONE setting.
// The setting is DESK_HOST (systemd drop-in written by the installer). It is CHECKED at start: only a name on the closed list below is accepted,
// anything else stops the program (fail closed), so a typo can never open the Hub on a strange name.
// DEFAULT = today's live name, so installing this file alone changes NOTHING on the live Hub; the switch to the new name is a separate,
// proven step (cert + DNS ready first), done by setting DESK_HOST, with a one-line rollback (unset it).
// Log origins (wkd.rs keylog, ledger_cp.rs ledger, kernel keylog.rs) are log IDENTITIES baked into signed heads, not addresses; they stay as they are.
// RULE 52 COMBO: S = untouched (every answer still signed Ed25519 AND ML-DSA-65); M = no mail path; L = one start line names the host, never a secret.
use std::sync::OnceLock;

/// Today's live name (default while DESK_HOST is unset).
pub const DEFAULT_HOST: &str = "admindesk.anexomail.com";
/// The new name, full and final by his word (5 Dec 2026).
pub const NEW_HOST: &str = "commandcenteros.anexomail.com";
/// The closed list of names the Hub may ever serve.
pub const KNOWN: [&str; 2] = [NEW_HOST, DEFAULT_HOST];

static HOST: OnceLock<String> = OnceLock::new();

/// Pure check, used by `host()` and by the tests: lower-case, on the closed list.
pub fn check(raw: Option<&str>) -> Result<String, String> {
    let v = match raw.map(str::trim) { None | Some("") => return Ok(DEFAULT_HOST.to_string()), Some(s) => s.to_ascii_lowercase() };
    if KNOWN.contains(&v.as_str()) { Ok(v) } else { Err(format!("DESK_HOST={v} is not a Hub name (allowed: {})", KNOWN.join(", "))) }
}

/// The one Hub host name for this process (read once, checked once; a bad value stops the program).
pub fn host() -> &'static str {
    HOST.get_or_init(|| match check(std::env::var("DESK_HOST").ok().as_deref()) {
        Ok(h) => h,
        Err(e) => { eprintln!("desk: {e}"); std::process::exit(78) }
    })
}

/// https://<host>, the WebAuthn origin and the DBSC scope origin.
pub fn origin() -> String { format!("https://{}", host()) }

/// WebAuthn RP ID = the host name itself.
pub fn rp_id() -> &'static str { host() }

#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn unset_or_empty_keeps_todays_live_name() { assert_eq!(check(None).unwrap(), DEFAULT_HOST); assert_eq!(check(Some("  ")).unwrap(), DEFAULT_HOST); }
    #[test] fn the_new_name_is_accepted_any_case() { assert_eq!(check(Some("CommandCenterOS.anexomail.com")).unwrap(), NEW_HOST); assert_eq!(check(Some(DEFAULT_HOST)).unwrap(), DEFAULT_HOST); }
    #[test] fn any_other_name_is_refused() {
        for bad in ["founderworkspace.anexomail.com", "anexomail.com", "commandcenteros.anexomail.com.evil.com", "evil.com", "commandcenteros.anexomail.com:4400"] { assert!(check(Some(bad)).is_err(), "{bad}"); }
    }
    #[test] fn origin_and_rp_id_follow_the_host_while_unset() {
        if std::env::var("DESK_HOST").is_ok() { return; }
        assert_eq!(origin(), "https://admindesk.anexomail.com"); assert_eq!(rp_id(), DEFAULT_HOST);
    }
    #[test] fn new_name_is_on_the_list_and_differs() { assert!(KNOWN.contains(&NEW_HOST)); assert_ne!(NEW_HOST, DEFAULT_HOST); }
}
