// ANEXOMAIL ADMIN DESK bridge_lease.rs (BL-29CC1-D4, 2 Dec 2026): the OWNER doors of the live wire. Rust + Axum + Tokio, HTTP/3 only (the Desk router is served only by h3.rs), Desk code only (Desk Isolation law).
// D4-2: the bridge is switched ON only here, by the OWNER, while the Security Vault is open, with ONE fresh hardware passkey touch (AD50 touch id, burned inside the SQL door); the window length and the registered key
// fingerprint travel in the same call, so what the owner touches is "ON for N minutes for this key". No script, no SQL line, no agent and no founder call can reach this: require_open answers 404 to everyone but the open owner.
// D4-3/D4-4: the window is a LEASE kept in SQL (AD56): 15, 60, 480 or 1440 minutes (24 h is the maximum), closed by the server clock when it ends; renewing = a new touch; OFF = one touch; D4-15 panic = close now.
// D4-17 ONE OS: this phase adds NO screen (UI law: his demo first); the Bridge screens are D5 (Desk) and F4 (founder). Two vaults stay separate (Desk Isolation law); the wire is the signed one-way door.
// Rule 52: the passkey touch is verified by the Desk (WebAuthn, vault.rs touch), the hybrid Ed25519 + ML-DSA-65 unlock of the vault stands in front (vault_gate.rs); every answer is a CLOSED WORD, never a touch, key or hash.
use crate::door::lit;
use axum::{body::Bytes, http::{header, HeaderMap, StatusCode}, response::{IntoResponse, Response}};
use serde::Deserialize;

fn out(status: StatusCode, body: String) -> Response { (status, [(header::CONTENT_TYPE, "application/json"), (header::CACHE_CONTROL, "no-store")], body).into_response() }
fn err(status: StatusCode, e: &str) -> Response { out(status, serde_json::json!({"error": e}).to_string()) }
async fn one(c: &tokio_postgres::Client, q: &str) -> Option<String> { crate::door::rows(c, q).await.ok().and_then(|v| v.first().and_then(|r| r.get(0)).map(str::to_string)) }
fn hex64(s: &str) -> bool { s.len() == 64 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) }
/// The lengths the owner may choose (minutes). 24 hours is the maximum; there is no "forever".
pub const MINUTES: [i64; 4] = [15, 60, 480, 1440];
const WORDS: [&str; 9] = ["ok", "not_owner", "bad_input", "no_live_key", "no_fresh_touch", "touch_reused", "use_lease", "refused", "off"];
pub fn word(w: Option<&str>) -> &'static str { w.and_then(|x| WORDS.iter().find(|k| **k == x).copied()).unwrap_or("refused") }
fn answer(raw: Option<String>) -> Response {
    let v: serde_json::Value = raw.and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default();
    let w = word(v.get("why").and_then(|w| w.as_str()));
    let mut j = serde_json::json!({"why": w});
    if w == "ok" { for k in ["minutes", "until", "enabled"] { if let Some(x) = v.get(k) { j[k] = x.clone(); } } }
    out(if w == "ok" { StatusCode::OK } else { StatusCode::CONFLICT }, j.to_string())
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct OpenIn { touch: i64, minutes: i64, key_fp: String }
/// POST /desk/v1/bridge/lease/open {touch, minutes, key_fp}: the owner opens the window (D4-2, D4-3, D4-4).
pub async fn open(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if let Err(r) = crate::level::require(&c, &o, "bridge.window").await { return r; }   // BL-29CC1-EXECWORD step 2: the hierarchy right bridge.window (AD60)
    let Ok(b) = serde_json::from_slice::<OpenIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 || !MINUTES.contains(&b.minutes) || !hex64(&b.key_fp) { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    answer(one(&c, &format!("select desk.fadm_bridge_lease_open_touch('{o}'::uuid, {}, {}, '\\x{}'::bytea)::text", b.touch, b.minutes, b.key_fp)).await)
}

#[derive(Deserialize)] #[serde(deny_unknown_fields)] struct CloseIn { touch: i64 }
/// POST /desk/v1/bridge/lease/close {touch}: OFF with one touch (D4-4).
pub async fn close(h: HeaderMap, body: Bytes) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if let Err(r) = crate::level::require(&c, &o, "bridge.window").await { return r; }   // BL-29CC1-EXECWORD step 2: the hierarchy right bridge.window (AD60)
    let Ok(b) = serde_json::from_slice::<CloseIn>(&body) else { return err(StatusCode::BAD_REQUEST, "bad_body") };
    if b.touch < 1 { return err(StatusCode::BAD_REQUEST, "bad_body"); }
    answer(one(&c, &format!("select desk.fadm_bridge_lease_close_touch('{o}'::uuid, {})::text", b.touch)).await)
}

/// POST /desk/v1/bridge/lease/panic: close now, no touch (closing is always safe; it can never open anything) (D4-15).
pub async fn panic(h: HeaderMap) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if let Err(r) = crate::level::require(&c, &o, "bridge.window").await { return r; }   // BL-29CC1-EXECWORD step 2: the hierarchy right bridge.window (AD60)
    answer(one(&c, &format!("select desk.fadm_bridge_panic_close('{o}'::uuid)::text")).await)
}

/// POST /desk/v1/bridge/lease/status: window state, seconds left, TEST- case count, key age levels 80 / 90 days (D4-11), crossing chain health.
pub async fn status(h: HeaderMap) -> Response {
    let (c, o) = match crate::vault_gate::require_open(&h).await { Ok(x) => x, Err(r) => return r };
    if let Err(r) = crate::level::require(&c, &o, "bridge.window").await { return r; }   // BL-29CC1-EXECWORD step 2: the hierarchy right bridge.window (AD60)
    let (Some(l), Some(k)) = (one(&c, &format!("select desk.fadm_bridge_lease_status('{o}'::uuid)::text")).await, one(&c, &format!("select desk.fadm_bridge_key_age('{o}'::uuid)::text")).await) else { return err(StatusCode::SERVICE_UNAVAILABLE, "data_unavailable") };
    out(StatusCode::OK, format!("{{\"lease\":{l},\"keys\":{k}}}"))
}

// ---- D4-6 NETWORK PIN: the bridge doors (glance, escalate) answer only a request that comes from the configured founder address; any other source is dropped BEFORE any signature work ----
pub const PIN_ENV: &str = "DESK_BRIDGE_PIN";
/// Pure rule, testable: a bridge path is allowed only for an address in the comma list; an empty or missing list refuses every address (fail closed). Other paths are not pinned here.
pub fn pin_allows(path: &str, ip: std::net::IpAddr, list: &str) -> bool {
    if path != crate::bridge_door::PATH && path != crate::bridge_door::PATH_ESC { return true; }
    list.split(',').filter_map(|s| s.trim().parse::<std::net::IpAddr>().ok()).any(|a| a == ip)
}
pub fn pin_ok(path: &str, ip: std::net::IpAddr) -> bool { pin_allows(path, ip, &std::env::var(PIN_ENV).unwrap_or_default()) }
#[allow(dead_code)] fn _lit_is_used() -> String { lit("x") }

#[cfg(test)]
mod tests {
    use super::*;
    use std::net::IpAddr;
    /// D4-12 ONE WAY: no Desk source file may name a founder door or call the founder; the Desk only ANSWERS a signed request (the answer carries everything). Dev-time test over the real sources.
    #[test] fn no_desk_calls_other_side_anywhere() {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("src");
        for e in std::fs::read_dir(dir).unwrap().flatten() {
            let p = e.path(); if p.extension().map(|x| x != "rs").unwrap_or(true) { continue; }
            if p.file_name().map(|n| n == "bridge_lease.rs").unwrap_or(false) { continue; }   // this file only names the words in its own test
            let t = std::fs::read_to_string(&p).unwrap();
            assert!(!t.contains(concat!("/found", "er/v1")), "{} names a founder door", p.display());
        }
    }
    /// walk up from the Desk server folder to the repo root (the folder that holds docs/claude/tech-contracts); None on a server install tree, where the tests below skip.
    fn repo_root() -> Option<std::path::PathBuf> {
        let mut d = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).to_path_buf();
        loop { if d.join("docs/claude/tech-contracts/CURRENT.md").exists() { return Some(d); } if !d.pop() { return None; } }
    }
    /// D4-17 ONE OS, no screen in D4 (UI law, his demo first): no Desk screen source calls a lease door; the screen is phase D5.
    #[test] fn d4_adds_no_screen() {
        let Some(r) = repo_root() else { return };
        let dir = r.join("founder-web/src/desk"); if !dir.exists() { return; }
        let mut stack = vec![dir];
        while let Some(d) = stack.pop() { for e in std::fs::read_dir(&d).unwrap().flatten() { let p = e.path();
            if p.is_dir() { stack.push(p); continue; }
            if let Ok(t) = std::fs::read_to_string(&p) { assert!(!t.contains("/bridge/lease/") || p.file_name().map(|n| n == "DeskBridge.tsx" || n == "desk_bridge_screen_pure.ts" || n == "desk_bridge_screen_pure.test.ts").unwrap_or(false), "{} calls a lease door outside the D5 Bridge screen", p.display()); } } }
    }
    /// D4-18 the contract carries the D4 checklist and the Rule 52 COMBO line.
    #[test] fn contract_carries_rule52_combo_for_d4() {
        let Some(r) = repo_root() else { return };
        let t = std::fs::read_to_string(r.join("docs/claude/tech-contracts/CURRENT.md")).unwrap();
        assert!(t.contains("BL-29CC1-D4 (SIDE: ADMIN DESK) FULL CHECKLIST"), "contract lacks the D4 checklist line");
        assert!(t.contains("RULE 52 COMBO: S=yes M=N/A L=yes"), "contract lacks the Rule 52 COMBO line");
    }
    /// D4-21 records kept in step: blueprint, working-now and the gate ledger all name the D4 order.
    #[test] fn blueprint_and_working_now_carry_d4() {
        let Some(r) = repo_root() else { return };
        for f in ["docs/claude/BLUEPRINT-ABC-01NOV.md", "docs/claude/anexomail-command-center/admin-desk/WORKING-NOW.md", "docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md"] {
            let t = std::fs::read_to_string(r.join(f)).unwrap();
            assert!(t.contains("BL-29CC1-D4") && t.contains("BL-29CC1-D5") && t.contains("BL-29CC1-F4"), "{f} lacks the D4 D5 F4 order");
        }
    }
    #[test] fn only_four_lengths_and_24_hours_is_the_maximum() { assert_eq!(MINUTES, [15, 60, 480, 1440]); assert_eq!(*MINUTES.iter().max().unwrap(), 24 * 60); assert!(!MINUTES.contains(&1441)); }
    #[test] fn answer_words_are_closed() { assert_eq!(word(Some("ok")), "ok"); assert_eq!(word(Some("no_fresh_touch")), "no_fresh_touch"); assert_eq!(word(Some("select 1")), "refused"); assert_eq!(word(None), "refused"); }
    #[test] fn open_body_refuses_unknown_fields() {
        assert!(serde_json::from_str::<OpenIn>(r#"{"touch":1,"minutes":60,"key_fp":"a","x":1}"#).is_err());
        assert!(serde_json::from_str::<OpenIn>(r#"{"touch":1,"minutes":60,"key_fp":"a"}"#).is_ok());
        assert!(serde_json::from_str::<CloseIn>(r#"{"touch":1,"x":2}"#).is_err());
    }
    #[test] fn fingerprint_must_be_64_lowercase_hex() { assert!(hex64(&"a".repeat(64))); assert!(!hex64(&"A".repeat(64))); assert!(!hex64("abc")); }
    #[test] fn pin_drops_every_other_address_and_fails_closed() {
        let f: IpAddr = "10.0.0.5".parse().unwrap(); let x: IpAddr = "10.0.0.6".parse().unwrap();
        assert!(pin_allows(crate::bridge_door::PATH, f, "10.0.0.5"));
        assert!(pin_allows(crate::bridge_door::PATH_ESC, f, "192.0.2.1, 10.0.0.5"));
        assert!(!pin_allows(crate::bridge_door::PATH, x, "10.0.0.5"));
        assert!(!pin_allows(crate::bridge_door::PATH_ESC, f, ""));        // unset = closed
        assert!(!pin_allows(crate::bridge_door::PATH, f, "not an address"));
        assert!(pin_allows("/desk/v1/health", x, ""));                   // only the bridge doors are pinned
    }
}
