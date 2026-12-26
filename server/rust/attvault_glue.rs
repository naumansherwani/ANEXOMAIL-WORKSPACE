// attvault_glue.rs — K11.1 LV-14 (his 26 Dec 2026 03:15 word: "GATES NEXT CHAIMRAN KA HUKAM SHURU KERO HUB KA KAAM"), ATT-56, V14-2..V14-7.
// The engine loop of the automatic key copy (SQL E281). Nothing is kept in his hands: the vault key lives on this server (root only, 0600),
// a sealed copy lives on the backup storage (the mounted Storage Box), and only the lock of that copy lives in the lock store of the database,
// reached through the E281 doors with a fresh machine proof (HMAC-SHA512 over a one-time challenge, the DBSC idea on the server).
//   V14-3  the vault key is made ONCE (never replaced), the machine secret is made once, the machine enrolls, the copy is put, written to the
//          backup storage, read back, opened in memory and only then marked proven (the old lock goes only after the new copy is proven: E281).
//   V14-4  B-7 daily check: the copy is read from the backup storage and its SHA-256 AND SHA-512 and the key id go through the check door.
//   V14-5  B-7 and B-8 monthly open test: a test read through the one door, the copy opened in memory, the result written by the test door;
//          the clocks door turns a late check or test into a Hub alert.
//   V14-6  B-13 the random source passes its health tests before anything is made; if it fails, this part of the engine stops.
//   V14-7  automatic recovery: the key file is gone and a proven copy exists: the recovery read opens the copy and writes the key back 0600.
//   V14-9  B-20 every alert is mailed (signed, local mail server) with the head number and mark of the card (SQL E282 attach_vault_mail_due282).
// Pure rules (crypto, format, health tests, the decision of a round): attvault_core.rs. ATTACH_VAULT_ENGINE=off stops the loop.
// Nothing here ever prints a key, a lock or a secret; the log carries plain words and short ids only.

use crate::attroad_core as rc;
use crate::attvault_core as vc;
use crate::vaultmove_core as mc;
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::io::Write;
use std::os::unix::fs::OpenOptionsExt;
use std::time::Duration;

type Resp = axum::response::Response;

/// The key copy engine has NO browser or caller door: the installer joins every module to the procedure dispatcher, so this answers
/// "not here" for everything (the lock is reached only by this loop, never by a request).
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    use axum::response::IntoResponse;
    crate::err(axum::http::StatusCode::NOT_FOUND, "procedure_not_in_rust", "Unknown procedure").into_response()
}

fn key_path() -> String {
    let v = crate::env_var("ATTACH_VAULT_KEY_FILE");
    if v.starts_with('/') { v } else { "/etc/anexomail/attach-vault.key".to_string() }
}

fn machine_path() -> String {
    let v = crate::env_var("ATTACH_VAULT_MACHINE_FILE");
    if v.starts_with('/') { v } else { "/etc/anexomail/attach-vault-machine.json".to_string() }
}

fn pending_path() -> String {
    let v = crate::env_var("ATTACH_VAULT_PENDING_FILE");
    if v.starts_with('/') { v } else { "/etc/anexomail/attach-vault-pending.json".to_string() }
}

/// The backup storage root (the Storage Box mount). The default is checked to be a real mount point: if the mount falls away, the empty
/// local folder underneath is NEVER written (the same rule as the attachment store).
fn box_root() -> (String, bool) {
    let v = crate::env_var("ATTACH_VAULT_BOX_ROOT");
    if v.starts_with('/') { (v.trim_end_matches('/').to_string(), false) } else { ("/mnt/anexomail-box".to_string(), true) }
}

fn is_mountpoint(p: &str) -> bool {
    use std::os::unix::fs::MetadataExt;
    let path = std::path::Path::new(p);
    let (Ok(a), Some(parent)) = (std::fs::metadata(path), path.parent()) else { return false };
    let Ok(b) = std::fs::metadata(parent) else { return false };
    a.dev() != b.dev()
}

fn box_ready() -> bool {
    let (root, must_mount) = box_root();
    if must_mount && !is_mountpoint(&root) {
        return false;
    }
    std::fs::metadata(&root).map(|m| m.is_dir()).unwrap_or(false)
}

fn wipe(b: &mut [u8]) {
    for x in b.iter_mut() {
        unsafe { std::ptr::write_volatile(x, 0) };
    }
}

/// V14-6 / B-13: 32 bytes from the operating system source, but only after a fresh 1024-byte sample of the SAME source passed the health tests;
/// the made material itself must not be one repeated byte. None = the source is not trusted; nothing is made.
fn fresh32() -> Option<[u8; 32]> {
    use ring::rand::SecureRandom;
    let rng = ring::rand::SystemRandom::new();
    let mut sample = vec![0u8; 1024];
    rng.fill(&mut sample).ok()?;
    if !vc::random_health_ok(&sample) {
        eprintln!("[attvault] the random source failed its health tests; nothing is made");
        return None;
    }
    let mut k = [0u8; 32];
    rng.fill(&mut k).ok()?;
    if !vc::material_ok(&k) {
        return None;
    }
    Some(k)
}

/// B-13 for every round: a fresh sample of the operating system source must pass the health tests, or the round stops
fn random_ok() -> bool {
    use ring::rand::SecureRandom;
    let mut sample = vec![0u8; 1024];
    ring::rand::SystemRandom::new().fill(&mut sample).is_ok() && vc::random_health_ok(&sample)
}

fn fresh12() -> Option<[u8; 12]> {
    use ring::rand::SecureRandom;
    let mut n = [0u8; 12];
    ring::rand::SystemRandom::new().fill(&mut n).ok()?;
    Some(n)
}

/// Write a root-only (0600) file that must NOT exist yet: written to a temporary name, flushed to disk, then linked to its place (a link
/// fails when the place is taken, so an existing key is never replaced), then the temporary name is removed.
fn write_new_secret(path: &str, body: &[u8]) -> Result<(), &'static str> {
    if std::path::Path::new(path).exists() {
        return Err("exists");
    }
    if let Some(d) = std::path::Path::new(path).parent() {
        let _ = std::fs::create_dir_all(d);
    }
    let tmp = format!("{path}.tmp-{}", std::process::id());
    let _ = std::fs::remove_file(&tmp);
    let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(&tmp).map_err(|_| "write")?;
    f.write_all(body).map_err(|_| "write")?;
    f.sync_all().map_err(|_| "write")?;
    drop(f);
    let r = std::fs::hard_link(&tmp, path).map_err(|_| "exists");
    let _ = std::fs::remove_file(&tmp);
    r
}

fn read_key() -> Option<[u8; 32]> {
    let t = std::fs::read_to_string(key_path()).ok()?;
    let b = rc::unhex(t.trim())?;
    b.try_into().ok()
}

#[derive(Clone)]
struct Machine {
    id: String,
    secret_hex: String,
}

fn read_machine() -> Option<Machine> {
    let v: Value = serde_json::from_str(&std::fs::read_to_string(machine_path()).ok()?).ok()?;
    let id = v.get("machine")?.as_str()?.to_string();
    let secret_hex = v.get("secret")?.as_str()?.to_string();
    if id.len() != 36 || !vc::hex_shape(&secret_hex, 64) {
        return None;
    }
    Some(Machine { id, secret_hex })
}

async fn door(f: &str, args: Value) -> Result<Value, &'static str> {
    // V14-11: the direct PostgreSQL road first (own login, TLS 1.3, pinned trust anchor); the HTTPS road only when the direct one is not set up or failed.
    // Once the database closed the HTTPS road for the three lock doors (SQL E283), those doors simply answer "no right" there.
    if crate::attvault_pg::configured() {
        match crate::attvault_pg::call(f, &args).await {
            Ok(v) => return Ok(v),
            Err(e) => eprintln!("[attvault] direct road: {e}"),
        }
    }
    match crate::sb_rpc(f, args).await {
        Ok(v) => Ok(v),
        Err(e) => {
            eprintln!("[attvault] {f} not reachable: {}", e.chars().take(80).collect::<String>());
            Err("busy")
        }
    }
}

fn ok(v: &Value) -> bool {
    v.get("ok").and_then(|x| x.as_bool()) == Some(true)
}

fn sv<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn err_word(v: &Value) -> String {
    sv(v, "error").chars().filter(|c| c.is_ascii_alphanumeric() || *c == '_').take(40).collect()
}

/// a fresh one-time challenge for one purpose and the machine proof over it
async fn proof(m: &Machine, purpose: &'static str) -> Result<(String, String), &'static str> {
    if !vc::purpose_ok(purpose) {
        return Err("purpose");
    }
    let c = door("attach_vault_challenge_new281", json!({ "p_machine": m.id, "p_purpose": purpose })).await?;
    if !ok(&c) {
        eprintln!("[attvault] no challenge for {purpose}: {}", err_word(&c));
        return Err("challenge");
    }
    let nonce = sv(&c, "nonce").to_string();
    if !vc::hex_shape(&nonce, 64) {
        return Err("challenge");
    }
    let p = vc::pop512(&m.secret_hex, &m.id, purpose, &nonce).ok_or("challenge")?;
    Ok((nonce, p))
}

/// both hashes of a box; SHA-512 is worked out twice (the engine's own std code and the sha2 crate) and must agree
fn box_hashes(b: &[u8]) -> Option<(String, String)> {
    let a256 = rc::hex(&Sha256::digest(b));
    let a512 = rc::hex(&Sha512::digest(b));
    if a512 != vc::hex(&vc::sha512(b)) {
        eprintln!("[attvault] the two SHA-512 workings disagree; nothing is sent");
        return None;
    }
    Some((a256, a512))
}

/// V14-2: seal the vault key into one box with AES-256-GCM; the whole header is the associated data.
fn seal_box(vault: &[u8; 32], lock: &[u8; 32], version: u32, salt: [u8; 32]) -> Option<Vec<u8>> {
    let nonce = fresh12()?;
    let h = vc::BoxHeader { version, key_id: rc::vault_id(vault), salt, nonce };
    let header = vc::box_header(&h)?;
    let key = ring::aead::LessSafeKey::new(ring::aead::UnboundKey::new(&ring::aead::AES_256_GCM, lock).ok()?);
    let mut body = vault.to_vec();
    key.seal_in_place_append_tag(ring::aead::Nonce::assume_unique_for_key(nonce), ring::aead::Aad::from(header.as_slice()), &mut body).ok()?;
    let mut out = header;
    out.extend_from_slice(&body);
    wipe(&mut body);
    (out.len() == vc::BOX_LEN).then_some(out)
}

/// V14-2: open a box in memory with its lock; a changed byte anywhere (header or body) fails the tag.
fn open_box(b: &[u8], lock: &[u8]) -> Result<(vc::BoxHeader, [u8; 32]), &'static str> {
    let (h, aad, body) = vc::box_parse(b)?;
    let key = ring::aead::LessSafeKey::new(ring::aead::UnboundKey::new(&ring::aead::AES_256_GCM, lock).map_err(|_| "lock_shape")?);
    let mut buf = body.to_vec();
    let plain = key.open_in_place(ring::aead::Nonce::assume_unique_for_key(h.nonce), ring::aead::Aad::from(aad), &mut buf).map_err(|_| "tag_failed")?;
    let k: [u8; 32] = plain.try_into().map_err(|_| "box_length")?;
    wipe(&mut buf);
    if rc::vault_id(&k) != h.key_id {
        return Err("key_id_mismatch");
    }
    Ok((h, k))
}

async fn write_box(rel: &str, b: &[u8]) -> Result<(), &'static str> {
    write_box_at(&box_root().0, rel, b).await
}

/// V14-17: the same sealed box written under another storage root (the next backup storage during a move)
async fn write_box_at(root: &str, rel: &str, b: &[u8]) -> Result<(), &'static str> {
    let path = format!("{root}/{rel}");
    if let Some(d) = std::path::Path::new(&path).parent() {
        tokio::fs::create_dir_all(d).await.map_err(|_| "box_write")?;
    }
    let tmp = format!("{path}.tmp");
    let mut f = tokio::fs::OpenOptions::new().write(true).create(true).truncate(true).open(&tmp).await.map_err(|_| "box_write")?;
    use tokio::io::AsyncWriteExt;
    f.write_all(b).await.map_err(|_| "box_write")?;
    f.sync_all().await.map_err(|_| "box_write")?;
    drop(f);
    tokio::fs::rename(&tmp, &path).await.map_err(|_| "box_write")
}

async fn read_box(rel: &str) -> Result<Vec<u8>, &'static str> {
    read_box_at(&box_root().0, rel).await
}

async fn read_box_at(root: &str, rel: &str) -> Result<Vec<u8>, &'static str> {
    let b = tokio::fs::read(format!("{root}/{rel}")).await.map_err(|_| "box_missing")?;
    if b.len() != vc::BOX_LEN {
        return Err("box_length");
    }
    Ok(b)
}

/// V14-3: make the machine secret once and enroll this machine (the database keeps the secret in its lock store, only its SHA-512 here)
async fn enroll() -> Result<(), &'static str> {
    let mut sec = fresh32().ok_or("random")?;
    let secret_hex = vc::hex(&sec);
    wipe(&mut sec);
    let r = door("attach_vault_enroll281", json!({ "p_secret_hex": secret_hex, "p_reason": "engine machine enrolled by itself (LV-14)" })).await?;
    if !ok(&r) {
        eprintln!("[attvault] enroll refused: {}", err_word(&r));
        return Err("enroll");
    }
    let body = json!({ "machine": sv(&r, "machine"), "secret": secret_hex }).to_string();
    write_new_secret(&machine_path(), body.as_bytes())?;
    eprintln!("[attvault] this machine is enrolled; usable from {}", sv(&r, "usable_from"));
    Ok(())
}

/// V14-3: the vault key, made once; refused when a key already exists (a new key would make every sealed file unreadable)
fn make_key() -> Result<(), &'static str> {
    let mut k = fresh32().ok_or("random")?;
    let r = write_new_secret(&key_path(), vc::hex(&k).as_bytes());
    let id = rc::vault_id(&k);
    wipe(&mut k);
    r?;
    eprintln!("[attvault] the vault key was made once (id {})", &id[..8]);
    Ok(())
}

/// V14-3: make a sealed copy, put its lock through the door, write it to the backup storage, read it back, open it, then prove it.
/// The lock is kept in a root-only file only between put and proven (a crash in between is finished by Resume, never left pending for ever).
async fn put_copy(m: &Machine, vault: &[u8; 32], version: u32, current: Option<u32>) -> Result<(), &'static str> {
    put_copy_also(m, vault, version, current, None).await
}

/// `also` = a second storage root (V14-17, the next backup storage): the box is written there too and the proof reads it back FROM there
async fn put_copy_also(m: &Machine, vault: &[u8; 32], version: u32, current: Option<u32>, also: Option<&str>) -> Result<(), &'static str> {
    // a new copy is always a NEW version: the box of the current copy is never written over
    if version == 0 || current.map(|c| version <= c).unwrap_or(false) {
        return Err("version");
    }
    let mut lock = fresh32().ok_or("random")?;
    let salt = fresh32().ok_or("random")?;
    let b = seal_box(vault, &lock, version, salt).ok_or("seal")?;
    let (b256, b512) = box_hashes(&b).ok_or("hash")?;
    let key_id = rc::vault_id(vault);
    let lock_hex = vc::hex(&lock);
    let salt_hex = vc::hex(&salt);
    wipe(&mut lock);
    let commit = vc::commit512(&lock_hex, &salt_hex, &key_id, &b512).ok_or("commit")?;
    let rel = vc::box_rel_path(version);
    write_box(&rel, &b).await?;
    if let Some(r) = also {
        write_box_at(r, &rel, &b).await?;
    }
    let pend = json!({ "version": version, "lock": lock_hex, "box_sha256": b256, "box_sha512": b512, "key_id": key_id, "root": also }).to_string();
    let _ = std::fs::remove_file(pending_path());
    write_new_secret(&pending_path(), pend.as_bytes())?;
    let (nonce, p) = proof(m, "put").await?;
    let r = door("attach_vault_put281", json!({
        "p_machine": m.id, "p_nonce": nonce, "p_proof": p, "p_version": version, "p_key_id": key_id, "p_box_bytes": b.len(),
        "p_box_sha256": b256, "p_box_sha512": b512, "p_salt_hex": salt_hex, "p_commit512": commit, "p_lock_hex": lock_hex })).await?;
    if !ok(&r) || !vc::box_path_ok(sv(&r, "box_path"), version) {
        eprintln!("[attvault] put refused: {}", err_word(&r));
        let _ = std::fs::remove_file(pending_path());
        return Err("put");
    }
    resume(m, version).await
}

/// V14-3: read the box back from the backup storage, open it in memory with the saved lock, compare with the key on this server, then prove it
async fn resume(m: &Machine, version: u32) -> Result<(), &'static str> {
    let pend: Value = serde_json::from_str(&std::fs::read_to_string(pending_path()).map_err(|_| "pending")?).map_err(|_| "pending")?;
    if pend.get("version").and_then(|x| x.as_u64()) != Some(version as u64) {
        return Err("pending");
    }
    let mut lock = rc::unhex(sv(&pend, "lock")).ok_or("pending")?;
    // a copy put for the next storage is read back from THAT storage (V14-17)
    let from = pend.get("root").and_then(|x| x.as_str()).filter(|r| r.starts_with('/')).map(str::to_string).unwrap_or_else(|| box_root().0);
    let b = read_box_at(&from, &vc::box_rel_path(version)).await?;
    let (b256, b512) = box_hashes(&b).ok_or("hash")?;
    if b256 != sv(&pend, "box_sha256") || b512 != sv(&pend, "box_sha512") {
        wipe(&mut lock);
        return Err("box_changed");
    }
    let opened = open_box(&b, &lock);
    wipe(&mut lock);
    let (h, mut k) = opened?;
    let local = read_key().ok_or("no_key")?;
    let same = vc::same(&k, &local);
    wipe(&mut k);
    if !same || h.version != version {
        return Err("not_the_same_key");
    }
    let (nonce, p) = proof(m, "proven").await?;
    let r = door("attach_vault_proven281", json!({
        "p_machine": m.id, "p_nonce": nonce, "p_proof": p, "p_version": version, "p_box_sha256": b256, "p_box_sha512": b512, "p_key_id": h.key_id })).await?;
    if !ok(&r) {
        eprintln!("[attvault] proven refused: {}", err_word(&r));
        return Err("proven");
    }
    let _ = std::fs::remove_file(pending_path());
    eprintln!("[attvault] copy {version} is proven and current");
    Ok(())
}

/// V14-4 / B-7: the daily check of the copy on the backup storage
async fn daily_check(m: &Machine, rel: &str, version: u32) -> Result<(), &'static str> {
    if !vc::box_path_ok(rel, version) {
        return Err("box_path");
    }
    let vault = read_key().ok_or("no_key")?;
    let (b256, b512) = match read_box(rel).await {
        Ok(b) => box_hashes(&b).ok_or("hash")?,
        // a missing box is reported as different, so the Hub sees it at once
        Err(_) => ("0".repeat(64), "0".repeat(128)),
    };
    let (nonce, p) = proof(m, "heartbeat").await?;
    let r = door("attach_vault_check281", json!({
        "p_machine": m.id, "p_nonce": nonce, "p_proof": p, "p_server_key_id": rc::vault_id(&vault), "p_box_sha256": b256, "p_box_sha512": b512 })).await?;
    eprintln!("[attvault] daily check: {}", sv(&r, "result"));
    Ok(())
}

/// V14-5 / B-7 + B-8: the monthly open test. The lock is read through the one door (a ledger line and a Hub notice), the copy is opened in
/// memory and compared with the key on this server, and the result is written by the test door. Nothing is written to disk.
async fn monthly_test(m: &Machine) -> Result<(), &'static str> {
    let (nonce, p) = proof(m, "test").await?;
    let r = door("attach_vault_read281", json!({ "p_machine": m.id, "p_nonce": nonce, "p_proof": p, "p_purpose": "test" })).await?;
    if !ok(&r) {
        eprintln!("[attvault] test read refused: {}", err_word(&r));
        return Err("read");
    }
    let version = r.get("version").and_then(|x| x.as_u64()).unwrap_or(0) as u32;
    let mut opened = false;
    let mut key_id = sv(&r, "key_id").to_string();
    if vc::box_path_ok(sv(&r, "box_path"), version) {
        if let (Ok(b), Some(mut lock)) = (read_box(sv(&r, "box_path")).await, rc::unhex(sv(&r, "lock"))) {
            if let Some((b256, b512)) = box_hashes(&b) {
                if b256 == sv(&r, "box_sha256") && b512 == sv(&r, "box_sha512") {
                    if let Ok((h, mut k)) = open_box(&b, &lock) {
                        opened = read_key().map(|local| vc::same(&k, &local)).unwrap_or(false);
                        key_id = h.key_id;
                        wipe(&mut k);
                    }
                }
            }
            wipe(&mut lock);
        }
    }
    let t = door("attach_vault_test_done281", json!({ "p_machine": m.id, "p_version": version, "p_opened": opened, "p_key_id": key_id })).await?;
    eprintln!("[attvault] monthly open test: {}", if t.get("passed").and_then(|x| x.as_bool()) == Some(true) { "passed" } else { "FAILED" });
    Ok(())
}

/// V14-7: the key file is gone; the recovery read hands the lock (a high Hub notice), the copy is opened and the key written back 0600
async fn recover(m: &Machine) -> Result<(), &'static str> {
    let (nonce, p) = proof(m, "recovery").await?;
    let r = door("attach_vault_read281", json!({ "p_machine": m.id, "p_nonce": nonce, "p_proof": p, "p_purpose": "recovery" })).await?;
    if !ok(&r) {
        eprintln!("[attvault] recovery read refused: {}", err_word(&r));
        return Err("read");
    }
    let version = r.get("version").and_then(|x| x.as_u64()).unwrap_or(0) as u32;
    if !vc::box_path_ok(sv(&r, "box_path"), version) {
        return Err("box_path");
    }
    let b = read_box(sv(&r, "box_path")).await?;
    let (b256, b512) = box_hashes(&b).ok_or("hash")?;
    if b256 != sv(&r, "box_sha256") || b512 != sv(&r, "box_sha512") {
        return Err("box_changed");
    }
    let mut lock = rc::unhex(sv(&r, "lock")).ok_or("lock_shape")?;
    let opened = open_box(&b, &lock);
    wipe(&mut lock);
    let (h, mut k) = opened?;
    if h.key_id != sv(&r, "key_id") {
        wipe(&mut k);
        return Err("key_id_mismatch");
    }
    let w = write_new_secret(&key_path(), vc::hex(&k).as_bytes());
    wipe(&mut k);
    w?;
    eprintln!("[attvault] the vault key was recovered from copy {version}");
    Ok(())
}

/// V14-3: one round of the loop: gather the facts, let the pure rule decide, do that one step
async fn round() -> vc::Step {
    let st = match door("attach_vault_state281", json!({})).await {
        Ok(v) => v,
        Err(_) => return vc::Step::WaitStore,
    };
    let m = read_machine();
    let live = sv(&st, "machine").to_string();
    let pending_saved = std::fs::read_to_string(pending_path()).ok().and_then(|t| serde_json::from_str::<Value>(&t).ok())
        .and_then(|v| v.get("version").and_then(|x| x.as_u64())).map(|x| x as u32);
    let f = vc::Facts {
        random_ok: random_ok(),
        vault_present: st.get("vault_present").and_then(|x| x.as_bool()) == Some(true),
        box_mounted: box_ready(),
        machine_saved: m.is_some(),
        // another machine being live (or none yet) means this one waits; the database decides who is live
        machine_usable: m.as_ref().map(|m| m.id == live).unwrap_or(false) && st.get("machine_usable").and_then(|x| x.as_bool()) == Some(true),
        key_on_disk: read_key().is_some(),
        copy_version: st.get("copy_version").and_then(|x| x.as_u64()).map(|x| x as u32),
        pending_version: st.get("pending").and_then(|x| x.as_u64()).map(|x| x as u32),
        resume_saved: pending_saved,
        check_due: st.get("check_due").and_then(|x| x.as_bool()) == Some(true),
        test_due: st.get("test_due").and_then(|x| x.as_bool()) == Some(true),
        rotate_due: st.get("rotate_due").and_then(|x| x.as_bool()) == Some(true),
    };
    let step = vc::decide(&f);
    let res: Result<(), &'static str> = match (&step, m.as_ref()) {
        (vc::Step::Enroll, _) => enroll().await,
        (vc::Step::MakeKey, _) => make_key(),
        (vc::Step::Recover, Some(m)) => recover(m).await,
        (vc::Step::Resume(v), Some(m)) => resume(m, *v).await,
        (vc::Step::Put, Some(m)) => match read_key() {
            Some(k) => {
                let next = st.get("next_version").and_then(|x| x.as_u64()).unwrap_or(1) as u32;
                put_copy(m, &k, next, f.copy_version).await
            }
            None => Err("no_key"),
        },
        (vc::Step::Check, Some(m)) => {
            let v = f.copy_version.unwrap_or(0);
            daily_check(m, sv(&st, "copy_box_path"), v).await
        }
        (vc::Step::Test, Some(m)) => monthly_test(m).await,
        _ => Ok(()),
    };
    if let Err(e) = res {
        eprintln!("[attvault] {}: stopped ({e})", vc::step_words(&step));
    }
    // B-8: a late check or test becomes a Hub alert (the clocks door writes only when something is late)
    let _ = door("attach_vault_clocks281", json!({})).await;
    // V14-9 / B-20: every alert goes out by mail with the head number and the mark of the card (SQL E282)
    alert_mail().await;
    // V14-11: one hello over the direct road per round (the database reads the TLS facts itself and closes the HTTPS road for the lock doors by itself)
    if crate::attvault_pg::configured() {
        match crate::attvault_pg::call("attach_vault_direct_hello283", &json!({})).await {
            Ok(v) if ok(&v) => {}
            Ok(v) => eprintln!("[attvault] direct road hello refused: {}", sv(&v, "refused")),
            Err(e) => eprintln!("[attvault] direct road hello: {e}"),
        }
    }
    // V14-16: the size of this server and of the backup storage, once an hour, to the rescale rule of the Hub (AD86)
    size_reports().await;
    // V14-17: a new backup storage mounted next to the current one: every stored file copied, proven and reported
    move_round().await;
    step
}

static ROUNDS: std::sync::atomic::AtomicU32 = std::sync::atomic::AtomicU32::new(0);

async fn run_out(cmd: &str, args: &[&str]) -> Option<String> {
    let o = tokio::time::timeout(Duration::from_secs(20), tokio::process::Command::new(cmd).args(args).output()).await.ok()?.ok()?;
    o.status.success().then(|| String::from_utf8_lossy(&o.stdout).to_string())
}

/// the size of the file system at a path (df -B1): (size, used) in bytes
async fn df(path: &str) -> Option<(u64, u64)> {
    mc::df_sizes(&run_out("df", &["-B1", "--output=size,used", path]).await?)
}

/// the block device size under "/" (the disk a rescale grows), from /sys; a partition reads its parent disk
fn root_disk_bytes() -> Option<u64> {
    let mounts = std::fs::read_to_string("/proc/self/mounts").ok()?;
    let dev = mc::root_device(&mounts)?;
    let p = std::fs::canonicalize(format!("/sys/class/block/{dev}")).ok()?;
    let dir = if p.join("partition").exists() { p.parent()?.to_path_buf() } else { p };
    let sectors: u64 = std::fs::read_to_string(dir.join("size")).ok()?.trim().parse().ok()?;
    Some(sectors * 512)
}

async fn hetzner_instance_id() -> Option<String> {
    let c = reqwest::Client::builder().timeout(Duration::from_secs(2)).redirect(reqwest::redirect::Policy::none()).build().ok()?;
    let r = c.get("http://169.254.169.254/hetzner/v1/metadata/instance-id").send().await.ok()?;
    if !r.status().is_success() {
        return None;
    }
    r.text().await.ok()
}

fn sha256_hex(t: &str) -> String {
    rc::hex(&Sha256::digest(t.as_bytes()))
}

/// the identity (SHA-256 of a plain text, never the text) of a mounted storage
fn storage_identity(root: &str) -> Option<String> {
    let mounts = std::fs::read_to_string("/proc/self/mounts").ok()?;
    let src = mc::mount_source(&mounts, root)?;
    Some(sha256_hex(&mc::storage_identity_text(&src)?))
}

async fn report_storage(root: &str) -> Option<String> {
    let id = storage_identity(root)?;
    let (size, used) = df(root).await?;
    let r = door("attach_vault_size_report283", json!({ "p_place": "storage", "p_identity256": id, "p_cores": null, "p_memory_gb": null,
                                                         "p_disk_gb": mc::gb_ceil(size), "p_used_gb": mc::gb_floor(used) })).await.ok()?;
    eprintln!("[attvault] storage size report: {}", sv(&r, "verdict"));
    Some(id)
}

/// V14-16: this server and the backup storage (and a next storage when one is mounted) report their size to AD86 once an hour
async fn size_reports() {
    if ROUNDS.fetch_add(1, std::sync::atomic::Ordering::Relaxed) % 6 != 0 {
        return;
    }
    let inst = hetzner_instance_id().await;
    let mid = std::fs::read_to_string("/etc/machine-id").ok();
    if let (Some(idt), Some(mem), Some((fs, used))) = (mc::server_identity_text(inst.as_deref(), mid.as_deref()),
                                                       std::fs::read_to_string("/proc/meminfo").ok().and_then(|t| mc::meminfo_total(&t)), df("/").await) {
        let cores = std::thread::available_parallelism().map(|n| n.get() as i64).unwrap_or(1);
        let disk = root_disk_bytes().unwrap_or(fs).max(fs);
        match door("attach_vault_size_report283", json!({ "p_place": "server", "p_identity256": sha256_hex(&idt), "p_cores": cores, "p_memory_gb": mc::gb_ceil(mem),
                                                          "p_disk_gb": mc::gb_ceil(disk), "p_used_gb": mc::gb_floor(used), "p_fs_gb": mc::gb_ceil(fs).min(mc::gb_ceil(disk)) })).await {
            Ok(r) => eprintln!("[attvault] server size report: {}", sv(&r, "verdict")),
            Err(_) => eprintln!("[attvault] server size report not sent"),
        }
    }
    if box_ready() {
        let _ = report_storage(&box_root().0).await;
    }
}

fn next_root() -> String {
    let v = crate::env_var("ATTACH_MOVE_TO");
    if v.starts_with('/') { v.trim_end_matches('/').to_string() } else { "/mnt/anexomail-box-next".to_string() }
}

/// the plain SHA-256 of a stored file, read ONLY through the shared opener (sealed parts opened, every tag checked; a failed tag is an error)
async fn opens256(path: String, plain_len: u64) -> Option<String> {
    let mut rx = crate::attroad_glue::open_stream(path, plain_len);
    let mut h = Sha256::new();
    let mut n: u64 = 0;
    while let Some(part) = rx.recv().await {
        let p = part.ok()?;
        n += p.len() as u64;
        h.update(&p);
    }
    (n == plain_len).then(|| rc::hex(&h.finalize()))
}

/// SHA-256 and length of the stored bytes as they lie on a storage (a sealed file stays sealed: a move never opens and seals again)
async fn raw256(path: &str) -> Option<(String, u64)> {
    use tokio::io::AsyncReadExt;
    let mut f = tokio::fs::File::open(path).await.ok()?;
    let mut h = Sha256::new();
    let mut buf = vec![0u8; 1 << 20];
    let mut n: u64 = 0;
    loop {
        let k = f.read(&mut buf).await.ok()?;
        if k == 0 {
            break;
        }
        h.update(&buf[..k]);
        n += k as u64;
    }
    Some((rc::hex(&h.finalize()), n))
}

/// V14-17 one stored file: (1) the source is opened through the shared opener and must be the registered file; (2) the stored bytes are copied as they
/// are (a sealed file stays sealed) to a .part file, synced, renamed; (3) the copy is read back FROM the new storage and hashed; (4) the copy is opened
/// through the shared opener and its plain SHA-256 goes to the database, which refuses a copy that does not open to the registered file.
async fn copy_one(rel: &str, sha: &str, plain_len: u64, target_root: &str) -> Value {
    let (Some(src), true) = (crate::attroad_glue::store_path(rel), mc::rel_path_ok(rel)) else { return json!({ "error": "source_unreadable" }) };
    match opens256(src.clone(), plain_len).await {
        Some(h) if h.eq_ignore_ascii_case(sha) => {}
        _ => return json!({ "error": "source_unreadable" }),
    }
    let dst = format!("{target_root}/attachments/{rel}");
    if let Some(d) = std::path::Path::new(&dst).parent() {
        if tokio::fs::create_dir_all(d).await.is_err() {
            return json!({ "error": "target_unwritable" });
        }
    }
    let Some((stored, n_src)) = raw256(&src).await else { return json!({ "error": "source_unreadable" }) };
    let tmp = format!("{dst}.part");
    if tokio::fs::copy(&src, &tmp).await.is_err() {
        return json!({ "error": "target_unwritable" });
    }
    let synced = match tokio::fs::OpenOptions::new().write(true).open(&tmp).await { Ok(f) => f.sync_all().await.is_ok(), Err(_) => false };
    if !synced || tokio::fs::rename(&tmp, &dst).await.is_err() {
        let _ = tokio::fs::remove_file(&tmp).await;
        return json!({ "error": "target_unwritable" });
    }
    let Some((copied, n_dst)) = raw256(&dst).await else { return json!({ "error": "target_unwritable" }) };
    let opened = opens256(dst, plain_len).await.unwrap_or_default();
    json!({ "stored256": stored, "copied256": copied, "bytes_source": n_src, "bytes_target": n_dst, "opens256": opened })
}

/// V14-17: when a next storage is mounted, copy every stored file (at most 2000 a round), report each batch, then let the database close the copy
/// (coverage, RFC 9162 root over the manifest, AD86). When the copy is complete the key copy box of the current version goes onto the next storage too.
async fn move_round() {
    let next = next_root();
    if !is_mountpoint(&next) || !box_ready() {
        return;
    }
    let Some(to) = report_storage(&next).await else { return };
    let mut after: Option<(String, String)> = None;
    let mut copied = 0usize;
    while copied < 2000 {
        let list = match door("attach_vault_move_list283", json!({ "p_to256": to, "p_after_org": after.as_ref().map(|a| a.0.clone()),
                                                                     "p_after_sha": after.as_ref().map(|a| a.1.clone()), "p_limit": 200 })).await {
            Ok(v) if ok(&v) => v,
            _ => return,
        };
        let files = list.get("files").and_then(|x| x.as_array()).cloned().unwrap_or_default();
        if files.is_empty() {
            break;
        }
        let mut rows = Vec::new();
        for f in &files {
            let size = f.get("size").and_then(|x| x.as_u64()).unwrap_or(0);
            let mut r = copy_one(sv(f, "rel_path"), sv(f, "sha256"), size, &next).await;
            r["org"] = json!(sv(f, "org"));
            r["sha256"] = json!(sv(f, "sha256"));
            rows.push(r);
            after = Some((sv(f, "org").to_string(), sv(f, "sha256").to_string()));
        }
        copied += rows.len();
        match door("attach_vault_move_put283", json!({ "p_to256": to, "p_rows": rows })).await {
            Ok(v) => eprintln!("[attvault] copy to the next storage: {} proven, {} exceptions", v.get("proven").and_then(|x| x.as_i64()).unwrap_or(0),
                               v.get("exceptions").and_then(|x| x.as_i64()).unwrap_or(0)),
            Err(_) => return,
        }
    }
    // nothing new copied and the key copy already proven on this storage: no close call (no repeat report to the rescale rule every round)
    let mark = format!("/etc/anexomail/attach-vault-move-{}.done", &to[..12]);
    if copied == 0 && std::path::Path::new(&mark).exists() {
        return;
    }
    if let Ok(c) = door("attach_vault_move_close283", json!({ "p_to256": to })).await {
        let complete = c.get("complete").and_then(|x| x.as_bool()) == Some(true);
        eprintln!("[attvault] copy to the next storage: {} of {} files, complete {complete}", c.get("done").and_then(|x| x.as_i64()).unwrap_or(0),
                  c.get("total").and_then(|x| x.as_i64()).unwrap_or(0));
        // the next storage must hold the SAME key: once, a new sealed copy is written to both storages and proven by reading it back from the NEXT one
        // (a new E281 copy.proven line after the new storage was seen: AD86 accepts the move only from that record)
        if complete && !std::path::Path::new(&mark).exists() {
            if let (Some(m), Some(k), Ok(st)) = (read_machine(), read_key(), door("attach_vault_state281", json!({})).await) {
                let next_v = st.get("next_version").and_then(|x| x.as_u64()).unwrap_or(1) as u32;
                let cur = st.get("copy_version").and_then(|x| x.as_u64()).map(|x| x as u32);
                match put_copy_also(&m, &k, next_v, cur, Some(&next)).await {
                    Ok(()) => {
                        let _ = std::fs::write(&mark, b"proven\n");
                        eprintln!("[attvault] the next storage holds the same key (copy {next_v} proven from it)");
                    }
                    Err(e) => eprintln!("[attvault] key copy onto the next storage: stopped ({e})"),
                }
            }
        }
    }
}

/// V14-9 / B-20 (his 26 Dec 2026 05:36 word): the alerts E281 opened are mailed with the SAME head number and mark as the Hub card, the look line and the
/// witness b cosignature. The text comes from SQL E282 (plain words, no key, no address), is signed here with Ed25519 AND ML-DSA-65 (the answer keys,
/// a STATEMENT), and handed to the local mail server. A mail that can not leave is counted 0, never faked; with no recipient yet it stays on the list.
async fn alert_mail() {
    let due = match door("attach_vault_mail_due282", json!({ "p_limit": 10 })).await {
        Ok(v) if ok(&v) => v,
        Ok(v) => { eprintln!("[attvault] key copy notices: the list was refused ({})", sv(&v, "refused")); return; }
        Err(e) => { eprintln!("[attvault] key copy notices: the list did not answer ({e})"); return; }
    };
    let to: Vec<String> = due.get("to").and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|v| v.as_str()).filter(|a| crate::mail_core::valid_addr(a))
        .map(str::to_lowercase).take(5).collect()).unwrap_or_default();
    for m in due.get("mails").and_then(|x| x.as_array()).cloned().unwrap_or_default() {
        let id = m.get("id").and_then(|x| x.as_i64()).unwrap_or(0);
        let text = sv(&m, "text").to_string();
        if id <= 0 || text.is_empty() {
            continue;
        }
        let t256 = rc::hex(&Sha256::digest(text.as_bytes()));
        let t512 = rc::hex(&Sha512::digest(text.as_bytes()));
        if to.is_empty() {
            let _ = door("attach_vault_mail_done282", json!({ "p_id": id, "p_sent_to": 0, "p_msg256": null, "p_msg512": null, "p_why": "no recipient yet" })).await;
            continue;
        }
        let nonce: String = rc::hex(&Sha256::digest(format!("keycopy-mail|{id}").as_bytes())).chars().take(32).collect();
        let Some(sig) = crate::ansign_glue::sign_statement("/hub/keycopy-alert", &nonce, text.as_bytes()) else {
            let _ = door("attach_vault_mail_done282", json!({ "p_id": id, "p_sent_to": 0, "p_msg256": null, "p_msg512": null, "p_why": "not signed" })).await;
            continue;
        };
        let kid = sig.split('.').nth(1).unwrap_or("-").to_string();
        let subject = vc::alert_subject(id, m.get("size").and_then(|x| x.as_i64()).unwrap_or(-1), sv(&m, "mark"));
        let (Some(body), Some(subject)) = (vc::alert_body(&text, &kid, &t256, &sig), subject) else {
            let _ = door("attach_vault_mail_done282", json!({ "p_id": id, "p_sent_to": 0, "p_msg256": null, "p_msg512": null, "p_why": "text shape" })).await;
            continue;
        };
        let mut sent = 0;
        let mut unknown = 0;
        for rcpt in &to {
            let one = vec![rcpt.clone()];
            let message_id = format!("{nonce}@{}", crate::mail_core::DOMAIN);
            let date = crate::mail_core::rfc_date(std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0));
            let boundary = format!("ax_{nonce}");
            let msg = crate::mail_core::Msg { from: "security@anexomail.com", from_name: Some("Anexomail Security"), to: &one, cc: &[], reply_to: None,
                                              subject: &subject, text: &body, html: None, message_id: &message_id, date: &date, boundary: &boundary };
            let data = crate::mail_core::build_message(&msg);
            let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
            let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
            let res = tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&host, port, "security@anexomail.com", &one, &data)).await;
            match res {
                Ok(Ok(_)) => sent += 1,
                Ok(Err(e)) => {
                    if vc::rcpt_unknown(&e) {
                        unknown += 1;
                    }
                    eprintln!("[attvault] key copy notice {id}: the mail server said: {}", e.chars().take(160).collect::<String>());
                }
                Err(_) => {}
            }
        }
        // every recipient refused for good = the mailbox is not made yet: no try is counted, the notice stays queued for the day it exists
        if sent == 0 && unknown == to.len() {
            eprintln!("[attvault] key copy notice {id}: waits, the mailbox {} does not exist on the mail server yet", to.join(", "));
            continue;
        }
        let r = door("attach_vault_mail_done282", json!({ "p_id": id, "p_sent_to": sent, "p_msg256": if sent > 0 { json!(t256) } else { Value::Null },
                                                          "p_msg512": if sent > 0 { json!(t512) } else { Value::Null }, "p_why": if sent > 0 { "sent" } else { "the mail server did not take it" } })).await;
        eprintln!("[attvault] key copy notice {id}: mailed to {sent} of {} ({})", to.len(), r.as_ref().map(|v| sv(v, "state").to_string()).unwrap_or_else(|_| "not recorded".into()));
    }
}

/// V14-3: the loop. Every 10 minutes one round; a failed random source stops this part of the engine for good (B-13).
pub async fn vault_loop() {
    if crate::env_var("ATTACH_VAULT_ENGINE").eq_ignore_ascii_case("off") {
        eprintln!("[attvault] key copy engine OFF (ATTACH_VAULT_ENGINE=off)");
        return;
    }
    if fresh32().is_none() {
        eprintln!("[attvault] the random source is not trusted; the key copy engine does not start");
        return;
    }
    tokio::time::sleep(Duration::from_secs(45)).await;
    loop {
        if round().await == vc::Step::StopBadRandom {
            eprintln!("[attvault] the random source failed; the key copy engine stops");
            return;
        }
        tokio::time::sleep(Duration::from_secs(600)).await;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn seal_open_round_trip_and_every_tamper_fails() {
        let vault = [0x5au8; 32];
        let mut vault2 = vault;
        vault2[3] = 1;
        let lock = fresh32().unwrap();
        let b = seal_box(&vault2, &lock, 2, [7; 32]).unwrap();
        assert_eq!(b.len(), vc::BOX_LEN);
        let (h, k) = open_box(&b, &lock).unwrap();
        assert_eq!(k, vault2);
        assert_eq!(h.version, 2);
        assert_eq!(h.key_id, rc::vault_id(&vault2));
        // a wrong lock, a changed header byte (version, key id, salt, nonce) and a changed body byte all fail
        assert_eq!(open_box(&b, &[9u8; 32]).unwrap_err(), "tag_failed");
        for i in [6usize, 12, 30, 60, 70, vc::BOX_LEN - 1] {
            let mut x = b.clone();
            x[i] ^= 1;
            assert!(open_box(&x, &lock).is_err(), "byte {i}");
        }
        assert!(open_box(&b[..b.len() - 1], &lock).is_err());
    }

    #[test]
    fn hashes_agree_and_commit_matches_the_database_rule() {
        let lock = fresh32().unwrap();
        let b = seal_box(&[0x11; 32], &lock, 1, [0x22; 32]).unwrap();
        let (h256, h512) = box_hashes(&b).unwrap();
        assert!(vc::hex_shape(&h256, 64) && vc::hex_shape(&h512, 128));
        let c = vc::commit512(&vc::hex(&lock), &vc::hex(&[0x22; 32]), &rc::vault_id(&[0x11; 32]), &h512).unwrap();
        assert!(vc::hex_shape(&c, 128));
    }

    #[test]
    fn secrets_are_never_replaced() {
        let d = std::env::temp_dir().join(format!("attvault-test-{}", std::process::id()));
        let _ = std::fs::create_dir_all(&d);
        let p = d.join("k").to_string_lossy().to_string();
        let _ = std::fs::remove_file(&p);
        write_new_secret(&p, b"first").unwrap();
        assert_eq!(write_new_secret(&p, b"second").unwrap_err(), "exists");
        assert_eq!(std::fs::read(&p).unwrap(), b"first");
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(std::fs::metadata(&p).unwrap().permissions().mode() & 0o777, 0o600);
        let _ = std::fs::remove_dir_all(&d);
    }

    #[test]
    fn fresh_material_passes_and_wipe_clears() {
        let a = fresh32().unwrap();
        let b = fresh32().unwrap();
        assert_ne!(a, b);
        let mut x = a;
        wipe(&mut x);
        assert_eq!(x, [0u8; 32]);
    }
}
