// wallx_glue: the engine signs the list of closed networks and keeps its story (phase AW-CLOSED-COUNTRIES). No browser door.
//   candidate.txt  written by /usr/local/lib/anexomail/country_wall.py (root) out of the public registers  ->  wallx_core::check
//   candidate.sig  written here: the statement with SHA-256 AND SHA-512 of the file, signed Ed25519 AND ML-DSA-65 with the engine's own keys
//   candidate.no   written here: why a list was not signed
//   events.log     lines of that program (loaded, put_back, off): each becomes one line of the chained record closed_seals296 (SQL E296)
// That program checks both signatures and both hashes itself before the kernel gets one address. COUNTRY_WALL=off stops the loop.
use crate::{ansign_glue as sg, billx_core as bx, wallx_core as c};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::{path::{Path, PathBuf}, time::Duration};

// the installer joins the same two lines for every module; this one has no door, so it owns nothing
pub fn owns(_proc: &str) -> bool { false }
pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> axum::response::Response {
    use axum::response::IntoResponse;
    crate::err(axum::http::StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

fn dir() -> PathBuf { PathBuf::from(std::env::var("COUNTRY_WALL_DIR").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "/var/lib/anexomail/country-wall".into())) }
fn small(p: &Path, max: u64) -> Option<String> {
    let m = std::fs::symlink_metadata(p).ok()?;
    if !m.is_file() || m.len() > max { return None; } // never through a link
    std::fs::read_to_string(p).ok()
}
fn put(p: &Path, text: &str) -> std::io::Result<()> {
    let t = p.with_extension("new");
    std::fs::write(&t, text)?;
    #[cfg(unix)] { use std::os::unix::fs::PermissionsExt; std::fs::set_permissions(&t, std::fs::Permissions::from_mode(0o600))?; }
    std::fs::rename(&t, p)
}
fn nonce() -> Option<String> { let mut b = [0u8; 16]; ring::rand::SecureRandom::fill(&ring::rand::SystemRandom::new(), &mut b).ok()?; Some(bx::hex(&b)) }

/// One list: checked, hashed twice, signed twice, and the two signatures looked at again before the file is written. Ok(None) = nothing new.
pub(crate) fn sign_round(d: &Path) -> Result<Option<Value>, String> {
    let Some(text) = small(&d.join("candidate.txt"), c::MOST_BYTES as u64) else { return Ok(None) };
    let (h2, h5) = (bx::hex(&Sha256::digest(text.as_bytes())), bx::hex(&Sha512::digest(text.as_bytes())));
    let old: Value = small(&d.join("candidate.sig"), 65_536).and_then(|s| serde_json::from_str(&s).ok()).unwrap_or(Value::Null);
    let of = |k: &str| old.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    if of("sha256") == h2 && sg::verify_statement(&of("sig"), c::PATH, &of("nonce"), of("statement").as_bytes()) { return Ok(None); }
    if small(&d.join("candidate.no"), 1000).is_some_and(|s| s.starts_with(&h2)) { return Ok(None); }
    let before = small(&d.join("signed.count"), 40).and_then(|s| s.trim().parse().ok()).unwrap_or(0);
    let l = match c::check(&text, before) {
        Ok(l) => l,
        Err(why) => { let _ = put(&d.join("candidate.no"), &format!("{h2} {why}\n")); return Err(why.to_string()); }
    };
    let s = c::statement(&l, &h2, &h5);
    let n = nonce().ok_or("no random numbers")?;
    let sig = sg::sign_statement(c::PATH, &n, s.as_bytes()).ok_or("the engine has no signing keys")?;
    if !sg::verify_statement(&sig, c::PATH, &n, s.as_bytes()) { return Err("the signatures do not check".into()); }
    let v = json!({ "path": c::PATH, "nonce": n, "statement": s, "sig": sig, "sha256": h2, "sha512": h5, "day": l.day, "n4": l.n4, "n6": l.n6, "addresses": l.addresses });
    put(&d.join("signed.count"), &format!("{}\n", l.addresses)).and_then(|_| put(&d.join("candidate.sig"), &v.to_string())).map_err(|e| e.to_string())?;
    Ok(Some(v))
}

/// After a restart the last signed list is told to the record once more (its door writes it only once), so a load is never called unsigned.
pub(crate) fn signed_before(d: &Path) -> Option<Value> {
    let mut v: Value = serde_json::from_str(&small(&d.join("candidate.sig"), 65_536)?).ok()?;
    let of = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    if !sg::verify_statement(&of("sig"), c::PATH, &of("nonce"), of("statement").as_bytes()) { return None; }
    v["event"] = json!("signed");
    Some(v)
}

/// "2027-01-01T00:00:00Z loaded <sha256> <n>": words of our own program, still read like a stranger's.
pub(crate) fn event(line: &str) -> Option<Value> {
    let p: Vec<&str> = line.split(' ').collect();
    let ok = p.len() == 4 && p[0].len() == 20 && matches!(p[1], "loaded" | "put_back" | "off") && p[2].len() == 64 && p[2].bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    let n: i64 = p.get(3)?.parse().ok().filter(|n| *n >= 0)?;
    ok.then(|| json!({ "event": p[1], "sha256": p[2], "n": n, "said_at": p[0] }))
}

pub async fn wall_loop() {
    if crate::env_var("COUNTRY_WALL") == "off" { eprintln!("[wallx] the loop is OFF by COUNTRY_WALL"); return; }
    let d = dir();
    let (mut waiting, mut told): (Vec<Value>, bool) = (signed_before(&d).into_iter().collect(), false);
    loop {
        tokio::time::sleep(Duration::from_secs(15)).await;
        if !d.is_dir() { continue; }
        match sign_round(&d) {
            Ok(Some(v)) => { eprintln!("[wallx] the list of {} is signed: {} networks", v["day"].as_str().unwrap_or(""), v["n4"].as_i64().unwrap_or(0) + v["n6"].as_i64().unwrap_or(0)); let mut v = v; v["event"] = json!("signed"); waiting.push(v); }
            Ok(None) => {}
            Err(why) => eprintln!("[wallx] a list was not signed: {}", why.chars().take(120).collect::<String>()),
        }
        let log = d.join("events.log");
        let mine = d.join("events.read"); // moved first, so a line written in this moment is never lost
        if std::fs::rename(&log, &mine).is_ok() {
            if let Some(t) = small(&mine, 1 << 20) { waiting.extend(t.lines().filter_map(event)); }
            let _ = std::fs::remove_file(&mine);
        }
        waiting.truncate(500);
        while let Some(v) = waiting.first() {
            match crate::sb_rpc("closed_seal296", json!({ "p": v })).await {
                Ok(a) => { if a["ok"] != json!(true) { eprintln!("[wallx] the record refused a line: {}", a["error"].as_str().unwrap_or("?")); } waiting.remove(0); told = false; }
                Err(e) => { if !told { eprintln!("[wallx] the record waits (SQL E296 installed?): {}", e.chars().take(120).collect::<String>()); told = true; } break; }
            }
        }
    }
}

#[cfg(test)]
mod wallx_tests {
    use super::*;
    #[test]
    fn wallx_an_event_is_read_strictly() {
        let h = "a".repeat(64);
        assert!(event(&format!("2027-01-01T00:00:00Z put_back {h} 12")).is_some());
        for bad in [format!("2027-01-01T00:00:00Z gone {h} 12"), format!("2027-01-01T00:00:00Z loaded {h}"), format!("2027-01-01T00:00:00Z loaded {h} -1"), format!("2027-01-01T00:00:00Z loaded {} 1", "A".repeat(64)), String::new(), "a b c d".into()] {
            assert!(event(&bad).is_none(), "{bad}");
        }
    }
}
