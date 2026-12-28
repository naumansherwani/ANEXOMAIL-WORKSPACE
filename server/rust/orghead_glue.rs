// ============================================================================
// orghead_glue.rs — ORG-S2 (phase BL-AWAM-ORG, 11 Dec 2026): the Rust HEAD SIGNER of the company audit chains and the doors the WITNESSES use. Rust only; the SQL half is E225.
//
// THE SIGNER (a background task of this engine, started by one hook in main.rs):
//   every minute it asks the database which companies have unsigned chain lines (E225 org_head_due225: enough lines, or the oldest unsigned line is old enough; oldest first),
//   fetches the chain hashes, builds the RFC 9162 Merkle root ITSELF (merkle_core) and refuses to sign if its root differs from the database root (journal line root_mismatch),
//   signs the head text with Ed25519 AND ML-DSA-65 (orghead_core::head_message, context anexo-awam-orghead-v1), VERIFIES BOTH SIGNATURES AGAIN with the public keys before it publishes
//   (a fault in the CPU, the memory or a library cannot then produce a head that does not verify), and publishes through ONE door (org_head_publish225).
//   The two seeds live only in files (mode 600) in ORG_HEAD_KEY_DIR (default /var/lib/anexomail/org-head-keys), made from /dev/urandom at the first start, never printed, never in the repo.
//   The public keys are registered in the database (org_head_key_register225: the id and the SHA-512 fingerprint are derived by the database) and served at POST /rpc/org.head.keys.
//   Every published head, every refusal and every alarm is also appended to an off-database SHA-512 journal (ORG_HEAD_JOURNAL, default /var/lib/anexomail/org-head-journal.jsonl).
//   A damaged journal file is moved aside (never silently continued) and a new one is started with a line that says so.
//   Settings (env, all optional): ORG_HEAD_SIGNING=off switches the signer off; ORG_HEAD_EVERY_S (60), ORG_HEAD_MIN_AGE_S (120), ORG_HEAD_MAX_LINES (50).
// THE WITNESS DOORS (public procedures, the caller is a witness program, not a person; login = the witness name and a random token, only the SHA-512 of the token is stored):
//   org.head.keys       the public head keys (all, with their SHA-512 fingerprints), cached 30 seconds
//   org.witness.feed    the heads this witness has not cosigned yet, with the head it cosigned before, the RFC 9162 consistency proof between them, the seal and the keys
//   org.witness.cosign  one cosignature (Ed25519 AND ML-DSA-65 over orghead_core::cosig_message). Before the database is asked, THIS engine verifies both signatures with the
//                       public keys that the witness registered (defence in depth: a stolen token alone is not enough to store a forged cosignature), checks the time and the shapes.
//   A failed login always costs 250 ms and the same "denied"; more than 60 failed logins in one minute are answered without asking the database at all.
// Honest limits: the database cannot check a signature, so a witness that was registered with a wrong public key can only hurt itself (its cosignatures fail here); the signer cannot protect a company
// against an owner of the server who reads the seed files (that is what the witnesses on other keys and the Storage Box copy are for); one engine instance signs (the database lock would stop a second one).
// Pure rules: orghead_core.rs. Signatures, keys and the Merkle root: orghead_sig.rs (shared with the witness program). Journal: orghead_journal.rs. Child module of the crate root (main.rs): uses crate::sb_rpc and crate::ok / crate::err.
// ============================================================================

use crate::orghead_core as oc;
use crate::orghead_journal as oj;
use axum::{http::{HeaderMap, StatusCode}, response::IntoResponse};
use serde_json::{json, Value};
use sha2::{Digest, Sha512};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

type Resp = axum::response::Response;

pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    crate::err(StatusCode::NOT_FOUND, "not_found", "unknown procedure").into_response()
}

pub fn public_owns(proc: &str) -> bool {
    matches!(proc, "org.head.keys" | "org.witness.feed" | "org.witness.cosign")
}

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

fn num(v: &Value, k: &str) -> Option<u64> {
    v.get(k).and_then(|x| x.as_u64())
}

fn fail(status: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(status, code, msg).into_response()
}

fn env_i64(name: &str, default: i64) -> i64 {
    std::env::var(name).ok().and_then(|s| s.trim().parse::<i64>().ok()).filter(|n| *n >= 0).unwrap_or(default)
}

/* ---------------------------------------------------------------- keys (shared code: orghead_sig.rs) */

use crate::orghead_sig::{keys_from_seeds, load_keys_from, sign_pair, verify_pair, root_from_hashes, Keys};

fn load_keys() -> Option<Keys> {
    let dir: std::path::PathBuf = std::env::var("ORG_HEAD_KEY_DIR").ok().filter(|s| !s.is_empty()).map(Into::into).unwrap_or_else(|| "/var/lib/anexomail/org-head-keys".into());
    load_keys_from(&dir)
}

/* ---------------------------------------------------------------- journal */

fn open_journal() -> Option<oj::Journal> {
    let path: std::path::PathBuf = std::env::var("ORG_HEAD_JOURNAL").ok().filter(|s| !s.is_empty()).map(Into::into).unwrap_or_else(|| "/var/lib/anexomail/org-head-journal.jsonl".into());
    match oj::Journal::open(&path) {
        Ok(j) => Some(j),
        Err(why) => {
            eprintln!("orghead: the journal {} is damaged ({why}); it is moved aside and a new one is started", path.display());
            let aside = format!("{}.damaged.{}", path.display(), now_s());
            if std::fs::rename(&path, &aside).is_err() { return None; }
            let mut j = oj::Journal::open(&path).ok()?;
            let _ = j.append(now_s(), "journal_restarted", &format!("the old journal was damaged and is kept as {}", aside.rsplit('/').next().unwrap_or("")));
            Some(j)
        }
    }
}

/* ---------------------------------------------------------------- the signer */

#[derive(Debug, PartialEq, Eq)]
pub enum Outcome {
    Published,
    Skipped(&'static str),
}

/// One company, one head. Everything that can be checked is checked before a signature leaves this function.
async fn sign_one(k: &Keys, jr: &mut Option<oj::Journal>, e: &Value) -> Result<Outcome, String> {
    let org = st(e, "org");
    let size = num(e, "size").unwrap_or(0);
    let db_root = st(e, "root");
    let last = st(e, "last_hash");
    let jl = |jr: &mut Option<oj::Journal>, kind: &str, body: String| {
        if let Some(j) = jr.as_mut() { if let Err(w) = j.append(now_s(), kind, &body) { eprintln!("orghead: journal write failed: {w}"); } }
    };
    if !oc::is_uuid(&org) || !oc::is_hex_len(&db_root, 64) || !oc::is_hex_len(&last, 64) || size == 0 { return Ok(Outcome::Skipped("bad_due_row")); }
    if size > oc::MAX_CHAIN {
        jl(jr, "skipped_too_large", format!("org={org} size={size}"));
        return Ok(Outcome::Skipped("too_large"));
    }
    let res = crate::sb_rpc("org_chain_hashes225", json!({ "p_org": org, "p_size": size })).await?;
    if res.get("ok").and_then(|x| x.as_bool()) != Some(true) { return Ok(Outcome::Skipped("no_hashes")); }
    let hashes: Vec<String> = res.get("hashes").and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|h| h.as_str().map(String::from)).collect()).unwrap_or_default();
    if hashes.len() as u64 != size { return Ok(Outcome::Skipped("short_hashes")); }
    let Some(my_root) = root_from_hashes(&hashes) else { return Ok(Outcome::Skipped("bad_hashes")) };
    if my_root != db_root || hashes.last().map(String::as_str) != Some(last.as_str()) {
        jl(jr, "root_mismatch", format!("org={org} size={size} mine={my_root} database={db_root}"));
        eprintln!("orghead: ALARM root_mismatch org={org} size={size}: the engine and the database compute different Merkle roots, NOT signing");
        return Ok(Outcome::Skipped("root_mismatch"));
    }
    let msg = oc::head_message(&org, size, &my_root, &last, &k.kid).ok_or("head text refused")?;
    let (ed_sig, pq_sig) = sign_pair(k, &msg, oc::HEAD_CTX).ok_or("signing failed")?;
    // verify AGAIN before anything leaves: a head that does not verify is never published
    if !verify_pair(&oc::hex_encode(&k.ed_pub), &oc::hex_encode(&k.pq_pub), &msg, &ed_sig, &pq_sig, oc::HEAD_CTX) {
        jl(jr, "self_check_failed", format!("org={org} size={size}"));
        eprintln!("orghead: ALARM self_check_failed org={org} size={size}: the fresh signatures do not verify, NOT publishing");
        return Ok(Outcome::Skipped("self_check_failed"));
    }
    let r = crate::sb_rpc("org_head_publish225", json!({ "p_org": org, "p_tree_size": size, "p_root": my_root, "p_kid": k.kid, "p_ed_sig": ed_sig, "p_pq_sig": pq_sig })).await?;
    if r.get("ok").and_then(|x| x.as_bool()) == Some(true) {
        jl(jr, "head_published", format!("org={org} size={size} root={my_root} kid={} head_hash={}", k.kid, st(&r, "head_hash")));
        return Ok(Outcome::Published);
    }
    let code = st(&r, "error");
    match code.as_str() {
        "already_published" | "head_shrinks" => Ok(Outcome::Skipped("already_there")),
        _ => {
            jl(jr, "publish_refused", format!("org={org} size={size} error={}", if code.is_empty() { "unknown" } else { &code }));
            Ok(Outcome::Skipped("publish_refused"))
        }
    }
}

async fn register_key(k: &Keys) -> Result<(), String> {
    let r = crate::sb_rpc("org_head_key_register225", json!({ "p_kid": k.kid, "p_ed_pub": oc::hex_encode(&k.ed_pub), "p_pq_pub": oc::hex_encode(&k.pq_pub), "p_note": "head signer of the awam engine" })).await?;
    if r.get("ok").and_then(|x| x.as_bool()) == Some(true) { Ok(()) } else { Err(format!("the database refused the key: {}", st(&r, "error"))) }
}

/// Started once by main(). Never returns while the engine runs; a problem is logged and retried, never a reason to stop the engine.
pub async fn signer_loop() {
    if std::env::var("ORG_HEAD_SIGNING").map(|v| v.eq_ignore_ascii_case("off")).unwrap_or(false) {
        eprintln!("orghead: head signing is OFF (ORG_HEAD_SIGNING=off)");
        return;
    }
    tokio::time::sleep(Duration::from_secs(20)).await;   // let the engine finish starting
    let Some(keys) = load_keys() else {
        eprintln!("orghead: the key folder cannot be used, head signing is OFF (nothing is guessed)");
        return;
    };
    let mut jr = open_journal();
    let every = env_i64("ORG_HEAD_EVERY_S", 60).max(5) as u64;
    let min_age = env_i64("ORG_HEAD_MIN_AGE_S", 120);
    let max_lines = env_i64("ORG_HEAD_MAX_LINES", 50).max(1);
    let mut fails: u32 = 0;
    let mut registered = false;
    eprintln!("orghead: head signer ON, key id {}, every {every}s, min age {min_age}s, max {max_lines} lines", keys.kid);
    loop {
        let step: Result<usize, String> = async {
            if !registered {
                register_key(&keys).await?;
                registered = true;
                if let Some(j) = jr.as_mut() { let _ = j.append(now_s(), "key_registered", &format!("kid={}", keys.kid)); }
            }
            let due = crate::sb_rpc("org_head_due225", json!({ "p_min_age_s": min_age, "p_max_lines": max_lines, "p_limit": 20 })).await?;
            let mut done = 0usize;
            for e in due.as_array().cloned().unwrap_or_default() {
                if sign_one(&keys, &mut jr, &e).await? == Outcome::Published { done += 1; }
            }
            Ok(done)
        }
        .await;
        match step {
            Ok(_) => fails = 0,
            Err(why) => {
                fails = fails.saturating_add(1);
                if fails == 1 || fails % 10 == 0 { eprintln!("orghead: round failed ({fails} in a row): {why}"); }
            }
        }
        tokio::time::sleep(Duration::from_secs(oc::poll_delay_s(every, fails))).await;
    }
}

/* ---------------------------------------------------------------- the doors */

static KEYS_CACHE: OnceLock<Mutex<Option<(Instant, Value)>>> = OnceLock::new();
static LOGIN_FAILS: OnceLock<Mutex<std::collections::HashMap<String, (Instant, u32)>>> = OnceLock::new();

/// Who is knocking: the LAST address of x-forwarded-for (our own front writes it; an earlier one can be typed by the visitor), one IPv6 home counted as one visitor, or "local" for the witness on this machine. A stranger who fails 60 logins a minute is cut off
/// for HIS address only: he can never lock our own witness out. The table is small and is emptied when it grows (a flood of addresses cannot eat memory).
fn client_key(h: &HeaderMap) -> String {
    h.get("x-forwarded-for").and_then(|v| v.to_str().ok()).and_then(|v| v.rsplit(',').next()).map(|s| s.trim().chars().take(64).collect::<String>()).filter(|s| !s.is_empty()).map(|s| crate::signx_core::net_key(&s)).unwrap_or_else(|| "local".to_string())
}

fn too_many_failed_logins(who: &str) -> bool {
    // a broken lock never opens the brake: the book is taken as it is
    LOGIN_FAILS.get_or_init(|| Mutex::new(Default::default())).lock().unwrap_or_else(|p| p.into_inner()).get(who).is_some_and(|(at, n)| at.elapsed() <= Duration::from_secs(60) && *n > 60)
}

fn note_failed_login(who: &str) {
    let mut g = LOGIN_FAILS.get_or_init(|| Mutex::new(Default::default())).lock().unwrap_or_else(|p| p.into_inner());
    if g.len() > 2048 {
        // a flood of new addresses never sets a stopped one free: old lines go first, then those that are not stopped
        g.retain(|_, (at, _)| at.elapsed() <= Duration::from_secs(60));
        if g.len() > 2048 { g.retain(|_, (_, n)| *n > 60); }
        if g.len() > 8192 { g.clear(); }
    }
    let e = g.entry(who.to_string()).or_insert((Instant::now(), 0));
    if e.0.elapsed() > Duration::from_secs(60) { *e = (Instant::now(), 0); }
    e.1 = e.1.saturating_add(1);
}

fn header(h: &HeaderMap, name: &str) -> String {
    h.get(name).and_then(|v| v.to_str().ok()).unwrap_or("").trim().to_string()
}

/// witness name + token (headers x-witness, x-witness-token). Same "denied" and the same 250 ms for every failure.
pub(crate) async fn witness_login(headers: &HeaderMap) -> Result<(String, Value), Resp> {
    let denied = || fail(StatusCode::UNAUTHORIZED, "denied", "denied");
    // K11.4 (his 28 Dec 2026 word): a call this process already proved by WIMSE (wimse2_glue::mw: identity token, both request signatures,
    // one-time nonce, registry record) needs no shared token; its cosign-key record is read again for the doors that use it.
    if let Some(name) = crate::wimse2_glue::proven_name(headers) {
        return match crate::sb_rpc("org_witness_keys225", json!({ "p_witness": name })).await {
            Ok(v) if v.is_object() && v.get("retired").and_then(|x| x.as_bool()) == Some(false) => Ok((name, v)),
            Ok(_) => Err(denied()),
            Err(_) => Err(fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again")),
        };
    }
    let who = client_key(headers);
    if too_many_failed_logins(&who) { return Err(fail(StatusCode::TOO_MANY_REQUESTS, "slow_down", "too many failed logins, wait a minute")); }
    let name = header(headers, "x-witness").to_ascii_lowercase();
    let tok = header(headers, "x-witness-token");
    if !oc::witness_name_ok(&name) || !oc::token_ok(&tok) {
        note_failed_login(&who);
        tokio::time::sleep(Duration::from_millis(250)).await;
        return Err(denied());
    }
    let hash = oc::hex_encode(&Sha512::digest(tok.as_bytes()));
    match crate::sb_rpc("org_witness_authenticate225", json!({ "p_witness": name, "p_token_hash": hash })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {
            // the ratchet: once this witness moved to WIMSE, the shared token never opens a door for it again (SQL E286 also refuses it)
            let Some(workload) = crate::wimse2_core::witness_workload(&name) else { return Err(denied()) };
            let door = headers.get(crate::wimse2_core::WITNESS_DOOR).and_then(|x| x.to_str().ok()).unwrap_or("org.witness.feed").to_string();
            match crate::wimse2_glue::required(&name, &door).await {
                Ok(false) => {}
                Ok(true) => {
                    let _ = crate::wimse2_glue::prove(&workload, &door, "wimse_required", "none", 0).await;
                    return Err(denied());
                }
                Err(()) => return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again")),
            }
            if crate::wimse2_glue::prove(&workload, &door, "ok", "token", 0).await.is_err() {
                return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again"));
            }
            Ok((name, v))
        }
        Ok(_) => {
            note_failed_login(&who);
            tokio::time::sleep(Duration::from_millis(250)).await;
            Err(denied())
        }
        Err(_) => Err(fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again")),
    }
}

fn cosign_status(code: &str) -> StatusCode {
    match code {
        "split_view" | "witness_already_signed" | "witness_size_decreases" | "head_not_found" => StatusCode::CONFLICT,
        "bad_time" | "bad_signature_shape" | "witness_key_mismatch" | "bad_input" => StatusCode::BAD_REQUEST,
        "witness_not_allowed" | "witness_retired" => StatusCode::FORBIDDEN,
        _ => StatusCode::INTERNAL_SERVER_ERROR,
    }
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    match proc {
        "org.head.keys" => {
            let cache = KEYS_CACHE.get_or_init(|| Mutex::new(None));
            if let Ok(g) = cache.lock() {
                if let Some((at, v)) = g.as_ref() { if at.elapsed() < Duration::from_secs(30) { return crate::ok(v.clone()).into_response(); } }
            }
            match crate::sb_rpc("org_head_keys_list225", json!({})).await {
                Ok(list) => {
                    let v = json!({ "alg": ["ed25519", "ml-dsa-65"], "head_ctx": String::from_utf8_lossy(oc::HEAD_CTX), "cosig_ctx": String::from_utf8_lossy(oc::COSIG_CTX), "keys": list });
                    if let Ok(mut g) = cache.lock() { *g = Some((Instant::now(), v.clone())); }
                    crate::ok(v).into_response()
                }
                Err(_) => fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "head keys are not available yet"),
            }
        }
        "org.witness.feed" => {
            let (name, _) = match witness_login(headers).await { Ok(x) => x, Err(r) => return r };
            let limit = num(input, "limit").unwrap_or(20).clamp(1, 50);
            match crate::sb_rpc("org_witness_feed225", json!({ "p_witness": name, "p_limit": limit })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
                Ok(_) => fail(StatusCode::UNAUTHORIZED, "denied", "denied"),
                Err(_) => fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again"),
            }
        }
        "org.witness.cosign" => {
            let (name, info) = match witness_login(headers).await { Ok(x) => x, Err(r) => return r };
            let org = st(input, "org");
            let root = st(input, "root");
            let ed_sig = st(input, "ed_sig");
            let pq_sig = st(input, "pq_sig");
            let (Some(size), Some(time)) = (num(input, "size"), input.get("time").and_then(|x| x.as_i64())) else { return fail(StatusCode::BAD_REQUEST, "bad_input", "size and time are needed") };
            let Some(msg) = oc::cosig_message(&name, time, &org, size, &root) else { return fail(StatusCode::BAD_REQUEST, "bad_input", "a value has the wrong shape") };
            if !oc::within_skew(now_s(), time) { return fail(StatusCode::BAD_REQUEST, "bad_time", "the time is more than ten minutes off"); }
            if !oc::is_hex_len(&ed_sig, oc::ED_SIG_HEX) || !oc::is_hex_len(&pq_sig, oc::PQ_SIG_HEX) { return fail(StatusCode::BAD_REQUEST, "bad_signature_shape", "a signature has the wrong size"); }
            // defence in depth: both signatures must verify with the keys this witness registered
            let keys = match crate::sb_rpc("org_witness_keys225", json!({ "p_witness": name })).await {
                Ok(k) if k.is_object() => k,
                Ok(_) => return fail(StatusCode::FORBIDDEN, "witness_not_allowed", "unknown witness"),
                Err(_) => return fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again"),
            };
            if !verify_pair(&st(&keys, "ed_pub"), &st(&keys, "pq_pub"), &msg, &ed_sig, &pq_sig, oc::COSIG_CTX) {
                return fail(StatusCode::BAD_REQUEST, "bad_signature", "the cosignature does not verify with the registered keys");
            }
            let fp = st(&info, "key_fp");
            match crate::sb_rpc("org_head_cosign225", json!({ "p_org": org, "p_tree_size": size, "p_witness": name, "p_key_fp": fp, "p_signed_at": time, "p_root": root, "p_ed_sig": ed_sig, "p_pq_sig": pq_sig })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
                Ok(v) => {
                    let code = st(&v, "error");
                    let body = json!({ "error": { "code": code, "message": code }, "detail": v });
                    (cosign_status(&code), axum::Json(body)).into_response()
                }
                Err(_) => fail(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again"),
            }
        }
        _ => fail(StatusCode::NOT_FOUND, "not_found", "unknown procedure"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const ORG: &str = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

    fn fixed() -> Keys {
        keys_from_seeds(&[7u8; 32], &[9u8; 32])
    }

    fn hexs(n: usize, c: char) -> String {
        std::iter::repeat(c).take(n).collect()
    }

    #[test]
    fn the_public_doors_are_exactly_these_three_and_the_user_dispatch_owns_nothing() {
        for p in ["org.head.keys", "org.witness.feed", "org.witness.cosign"] { assert!(public_owns(p), "{p}"); }
        for p in ["org.overview", "org.witness", "org.head.keys.x", "org.witness.feed2", ""] { assert!(!public_owns(p), "{p}"); }
        assert!(!owns("org.head.keys"), "a public door is never reached by the logged-in dispatch");
    }

    #[test]
    fn cosign_errors_map_to_plain_statuses() {
        assert_eq!(cosign_status("split_view"), StatusCode::CONFLICT);
        assert_eq!(cosign_status("witness_size_decreases"), StatusCode::CONFLICT);
        assert_eq!(cosign_status("bad_time"), StatusCode::BAD_REQUEST);
        assert_eq!(cosign_status("witness_retired"), StatusCode::FORBIDDEN);
        assert_eq!(cosign_status("something_new"), StatusCode::INTERNAL_SERVER_ERROR);
    }

    #[test]
    fn failed_logins_are_counted_and_cut_off_per_address_without_the_database() {
        let stranger = "203.0.113.77";
        assert!(!too_many_failed_logins(stranger));
        for _ in 0..61 { note_failed_login(stranger); }
        assert!(too_many_failed_logins(stranger));
        assert!(!too_many_failed_logins("local"), "a stranger's flood never locks our own witness out");
        assert!(!too_many_failed_logins("203.0.113.78"), "another address is not affected");
        let mut h = HeaderMap::new();
        assert_eq!(client_key(&h), "local");
        h.insert("x-forwarded-for", "6.6.6.6, 198.51.100.9".parse().unwrap());
        assert_eq!(client_key(&h), "198.51.100.9");
        h.insert("x-forwarded-for", " ".parse().unwrap());
        assert_eq!(client_key(&h), "local");
    }
}
