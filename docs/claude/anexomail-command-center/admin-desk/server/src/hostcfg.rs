// BL-R3A0-MIGRATE MIG-1 (SIDE: ADMIN DESK (RESOLUTION HUB), 5 Dec 2026): ONE place in the Hub server for the Hub host name.
// Before this file the name was written in main.rs, dbsc.rs and passkey.rs (and the CSP line); a future name change is now ONE setting.
// The setting is DESK_HOST (systemd drop-in written by the installer). It is CHECKED at start: only a name on the closed list below is accepted,
// anything else stops the program (fail closed), so a typo can never open the Hub on a strange name.
// DEFAULT = today's live name, so installing this file alone changes NOTHING on the live Hub; the switch to the new name is a separate,
// proven step (cert + DNS ready first), done by setting DESK_HOST, with a one-line rollback (unset it).
// Log origins (wkd.rs keylog, ledger_cp.rs ledger, kernel keylog.rs) are log IDENTITIES baked into signed heads, not addresses; they stay as they are.
// RULE 52 COMBO: S = untouched (every answer still signed Ed25519 AND ML-DSA-65); M = no mail path; L = one start line names the host, never a secret.
use std::sync::OnceLock;

/// The Hub name, full and final by his word (5 Dec 2026). MIG-23 REMOVAL FINAL PROCESS FR-8 (6 Dec 2026): the old name is ended for ever, so it is no longer
/// written in this file (outside the tests) and the closed list holds ONE name; the default while DESK_HOST is unset is this name.
pub const NEW_HOST: &str = "commandcenteros.anexomail.com";
/// Default while DESK_HOST is unset = the one Hub name.
pub const DEFAULT_HOST: &str = NEW_HOST;
/// The closed list of names the Hub may ever serve (ONE name since FR-8).
pub const KNOWN: [&str; 1] = [NEW_HOST];
/// Test only: the retired name, used to prove that it is refused everywhere.
#[cfg(test)] pub const RETIRED_TEST_HOST: &str = "admindesk.anexomail.com";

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

static LEGACY: OnceLock<Option<String>> = OnceLock::new();

/// MIG-2 pure check: the legacy name must be on the closed list and must differ from the served name; unset = no legacy name.
pub fn check_legacy(raw: Option<&str>, served: &str) -> Result<Option<String>, String> {
    let v = match raw.map(str::trim) { None | Some("") => return Ok(None), Some(s) => s.to_ascii_lowercase() };
    if !KNOWN.contains(&v.as_str()) { return Err(format!("DESK_LEGACY_HOST={v} is not a Hub name")); }
    if v == served { return Err("DESK_LEGACY_HOST equals DESK_HOST (a name cannot redirect to itself)".into()); }
    Ok(Some(v))
}

/// MIG-2: the old name that answers ONLY with a 308 to the served name (DESK_LEGACY_HOST; unset = none, so nothing changes).
pub fn legacy() -> Option<&'static str> {
    LEGACY.get_or_init(|| match check_legacy(std::env::var("DESK_LEGACY_HOST").ok().as_deref(), host()) {
        Ok(v) => v,
        Err(e) => { eprintln!("desk: {e}"); std::process::exit(78) }
    }).as_deref()
}

/// MIG-2 pure: where a request for the legacy name goes: same path and query on the served name (308 keeps the method). None = not a legacy request.
pub fn legacy_target(req_host: &str, path_and_query: &str, legacy: Option<&str>, served: &str) -> Option<String> {
    let h = req_host.split(':').next().unwrap_or("");
    let l = legacy?;
    if !h.eq_ignore_ascii_case(l) { return None; }
    let pq = if path_and_query.starts_with('/') && !path_and_query.starts_with("//") && !path_and_query.contains(['\r', '\n']) { path_and_query } else { "/" };
    Some(format!("https://{served}{pq}"))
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
    #[test] fn fr8_the_retired_name_is_refused_as_host_and_as_legacy() {
        assert!(check(Some(RETIRED_TEST_HOST)).is_err()); assert!(check(Some("AdminDesk.anexomail.com")).is_err());
        assert!(check_legacy(Some(RETIRED_TEST_HOST), NEW_HOST).is_err()); assert!(!KNOWN.contains(&RETIRED_TEST_HOST));
    }
    #[test] fn any_other_name_is_refused() {
        for bad in ["founderworkspace.anexomail.com", "anexomail.com", "commandcenteros.anexomail.com.evil.com", "evil.com", "commandcenteros.anexomail.com:4400"] { assert!(check(Some(bad)).is_err(), "{bad}"); }
    }
    #[test] fn origin_and_rp_id_follow_the_host_while_unset() {
        if std::env::var("DESK_HOST").is_ok() { return; }
        assert_eq!(origin(), "https://commandcenteros.anexomail.com"); assert_eq!(rp_id(), DEFAULT_HOST);
    }
    #[test] fn mig2_legacy_setting_is_checked() {
        assert_eq!(check_legacy(None, NEW_HOST).unwrap(), None); assert_eq!(check_legacy(Some(""), NEW_HOST).unwrap(), None);
        assert!(check_legacy(Some(NEW_HOST), NEW_HOST).is_err()); assert!(check_legacy(Some("evil.com"), NEW_HOST).is_err());
    }
    #[test] fn mig2_old_name_goes_to_the_same_path_on_the_new_name() {
        let l = Some(RETIRED_TEST_HOST);
        assert_eq!(legacy_target("admindesk.anexomail.com", "/dashboard/bridge?x=1", l, NEW_HOST).as_deref(), Some("https://commandcenteros.anexomail.com/dashboard/bridge?x=1"));
        assert_eq!(legacy_target("AdminDesk.anexomail.com:443", "/", l, NEW_HOST).as_deref(), Some("https://commandcenteros.anexomail.com/"));
        assert_eq!(legacy_target(NEW_HOST, "/x", l, NEW_HOST), None);            // the served name is never redirected
        assert_eq!(legacy_target("evil.com", "/x", l, NEW_HOST), None);          // strangers still get the 404 of the host gate
        assert_eq!(legacy_target(RETIRED_TEST_HOST, "/x", None, NEW_HOST), None); // no legacy setting = nothing changes
        assert_eq!(legacy_target(RETIRED_TEST_HOST, "//evil.com/x", l, NEW_HOST).as_deref(), Some("https://commandcenteros.anexomail.com/")); // never an open redirect
    }
    /// MIG-3: the RP ID is the exact host, never the parent anexomail.com: a parent RP ID would let one passkey scope cover the founder host too (isolation law).
    #[test] fn mig3_rp_id_is_the_exact_host_never_the_parent() {
        for h in KNOWN { assert_eq!(check(Some(h)).unwrap(), h); assert!(h.ends_with(".anexomail.com") && h != "anexomail.com"); }
        if std::env::var("DESK_HOST").is_ok() { return; }
        assert_eq!(rp_id(), host()); assert_eq!(origin(), format!("https://{}", rp_id()));
    }
    #[test] fn the_one_name_is_on_the_list_and_is_the_default_and_differs_from_the_retired_one() { assert!(KNOWN.contains(&NEW_HOST)); assert_eq!(NEW_HOST, DEFAULT_HOST); assert_ne!(NEW_HOST, RETIRED_TEST_HOST); }
}
