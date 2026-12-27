// attroad_glue.rs — K11.1 ATTACHMENT ROAD, the engine half of the DOWNLOAD by verified streaming (his 25 Dec 2026 05:50 and 06:08 words;
// checklist docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md; database half docs/cursor-work/sql/E279_attach_road_all_seal.sql).
// Road: WebTransport primary, HTTP/3 fallback; this file only moves and checks bytes.
//
//   file.attach.plan {id}            signed answer (file. area): resolves ONCE (permission + the E245 meter), makes a 15 minute grant, and answers the
//                                    manifest of the file: part SHA-256 list, RFC 9162 root, signed Ed25519 AND ML-DSA-65. A file stored before the
//                                    parts road has no manifest: the engine builds it from the stored bytes, proves the bytes are still the file the
//                                    database registered (whole SHA-256), signs it and keeps it once (K11.1 ATT-14).
//   /wt/attachdown                   WebTransport: one bidirectional stream per part: [4 len][JSON ask] -> [4 len][JSON meta][part bytes] (K11.1 ATT-11).
//   GET /file/attach/part?part=n     HTTP/3 fallback: the same part with the same proof in headers (K11.1 ATT-16).
//   file.attach.done {grant, ok}     the browser says how its own check ended; the database writes the ledger line or the count (A8).
//
// Every part is hashed again by the engine (SHA-256 AND SHA-512) before one byte goes out; a part that no longer matches the manifest is refused,
// recorded as a failure and never sent. The browser checks the same part again against the signed root before it keeps it.
// Sealed files (AES-256-GCM per part, K11.1 ATT-18) are opened here part by part with every tag checked (ATT-21); the background sealer (ATT-27)
// turns plain files into sealed ones only after the database switch is on, which needs zero plain readers (ATT-30) and his key copy (ATT-40).
// K11.6 S5 (his bandwidth rule; his 27 Dec 2026 23:54 word "3b.6 K11.6: S5 SHURU KERO"): when the company has used 100 percent of its monthly transfer
// (SQL E245 transfer_state245), a LARGE file (25 MB and more) goes out through one shared company shaper (pace_core, 10 Mbit/s) on every road: the
// WebTransport parts, the HTTP/3 parts and the old single download door (attach_glue). Nothing is refused, nothing is billed; a meter that cannot be read never slows.

use crate::attroad_core as rc;
use axum::{
    body::Body,
    extract::Request,
    http::{header, HeaderMap, Method, StatusCode},
    middleware::Next,
    response::IntoResponse,
};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncSeekExt, AsyncWriteExt};

type Resp = axum::response::Response;

pub const MANIFEST_PATH: &str = "/receipt/attach.manifest";
pub const WT_PATH: &str = "/wt/attachdown";
pub const PART_PATH: &str = "/file/attach/part";
const WT_HEADER_MAX: usize = 8 * 1024;

// ── K11.6 S5: the company shaper at 100 percent of the monthly transfer ────────────────────────────────────────────────────────────────────────────────
fn pace_buckets() -> &'static crate::pace_core::Buckets {
    static B: std::sync::OnceLock<crate::pace_core::Buckets> = std::sync::OnceLock::new();
    B.get_or_init(crate::pace_core::Buckets::new)
}

fn pace_levels() -> &'static std::sync::Mutex<std::collections::HashMap<String, (String, std::time::Instant)>> {
    static L: std::sync::OnceLock<std::sync::Mutex<std::collections::HashMap<String, (String, std::time::Instant)>>> = std::sync::OnceLock::new();
    L.get_or_init(|| std::sync::Mutex::new(std::collections::HashMap::new()))
}

/// The meter level of the caller's company (E245), trusted for one minute; "unknown" when the meter does not answer (unknown never slows).
pub async fn pace_level(uid: &str) -> String {
    let now = std::time::Instant::now();
    if let Some((l, at)) = pace_levels().lock().unwrap_or_else(|p| p.into_inner()).get(uid).cloned() {
        if now.saturating_duration_since(at) < crate::pace_core::LEVEL_TTL {
            return l;
        }
    }
    let level = match crate::sb_rpc("transfer_state245", json!({ "_user": uid })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::pace_core::level_ok(s(&v, "level")).to_string(),
        _ => "unknown".to_string(),
    };
    let mut m = pace_levels().lock().unwrap_or_else(|p| p.into_inner());
    if m.len() >= crate::pace_core::MAX_BUCKETS {
        m.retain(|_, (_, at)| now.saturating_duration_since(*at) < crate::pace_core::LEVEL_TTL);
        if m.len() >= crate::pace_core::MAX_BUCKETS {
            m.clear();
        }
    }
    m.insert(uid.to_string(), (level.clone(), now));
    level
}

/// The shaper key of a transfer when it must be slowed (the company first, the person when the door does not name the company); None = full speed.
pub async fn pace_key(uid: &str, org: &str, total_bytes: u64) -> Option<String> {
    if total_bytes < crate::pace_core::BIG_BYTES {
        return None;
    }
    let level = pace_level(uid).await;
    if !crate::pace_core::slowed(&level, total_bytes) {
        return None;
    }
    crate::pace_core::key_of(org, uid)
}

/// Wait until the company shaper allows `n` more bytes.
pub async fn pace_wait(key: &str, n: usize) {
    let w = pace_buckets().take(key, crate::pace_core::SLOW_BPS, n, std::time::Instant::now());
    if !w.is_zero() {
        tokio::time::sleep(w).await;
    }
}

/// A buffer as a stream of slices, paced when `key` is set (used by the HTTP/3 parts road); a client that goes away stops the task.
pub fn paced_stream(key: Option<String>, bytes: Vec<u8>) -> tokio_stream::wrappers::ReceiverStream<Result<axum::body::Bytes, std::io::Error>> {
    let (tx, rx) = tokio::sync::mpsc::channel::<Result<axum::body::Bytes, std::io::Error>>(2);
    let all = axum::body::Bytes::from(bytes);
    tokio::spawn(async move {
        for (a, b) in crate::pace_core::slices(all.len()) {
            if let Some(k) = key.as_deref() {
                pace_wait(k, b - a).await;
            }
            if tx.send(Ok(all.slice(a..b))).await.is_err() {
                return;
            }
        }
    });
    tokio_stream::wrappers::ReceiverStream::new(rx)
}

pub fn owns(proc: &str) -> bool {
    matches!(proc, "file.attach.plan" | "file.attach.done" | "file.attach.upload.state")
}

pub fn wt_wants(path: &str) -> bool {
    path == WT_PATH
}

fn fail(status: StatusCode, code: &str) -> Resp {
    crate::err(status, code, rc::words(code)).into_response()
}

fn status_of(code: &str) -> StatusCode {
    match code {
        "unauthorized" => StatusCode::UNAUTHORIZED,
        "account_blocked" | "grant_refused" => StatusCode::FORBIDDEN,
        "not_found" | "file_missing" => StatusCode::NOT_FOUND,
        "grant_ended" => StatusCode::GONE,
        "too_many_downloads" | "too_many_records" | "too_many_parts" => StatusCode::TOO_MANY_REQUESTS,
        "too_large" => StatusCode::PAYLOAD_TOO_LARGE,
        "bad_id" | "part_outside" | "outcome_refused" | "road_refused" => StatusCode::BAD_REQUEST,
        "manifest_missing" => StatusCode::CONFLICT,
        "busy" | "not_signed" => StatusCode::SERVICE_UNAVAILABLE,
        _ => StatusCode::INTERNAL_SERVER_ERROR,
    }
}

/// The screen word for a code (rc::words knows the plain sentences; everything else is the one general sentence).
fn word_code(code: &str) -> &'static str {
    match code {
        "part_changed" | "file_changed" | "tag_failed" => "part_changed",
        "too_large" => "too_large",
        "not_found" | "file_missing" | "grant_ended" => "not_found",
        "busy" | "not_signed" | "too_many_downloads" | "too_many_parts" => "busy",
        _ => "x",
    }
}

fn refuse(code: &str) -> Resp {
    crate::err(status_of(code), code, rc::words(word_code(code))).into_response()
}

fn root() -> String {
    let v = crate::env_var("ATTACH_DIR");
    if v.starts_with('/') && v.len() > 1 {
        v.trim_end_matches('/').to_string()
    } else {
        "/mnt/anexomail-box/attachments".to_string()
    }
}

fn s<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn grant_ok(g: &str) -> bool {
    rc::sha256_ok(g)
}

/// The database only ever sees SHA-256 of the grant text, so a database reader can never replay a grant.
fn grant_sha(g: &str) -> String {
    rc::hex(&Sha256::digest(g.as_bytes()))
}

fn new_grant() -> Option<String> {
    use std::io::Read;
    let mut b = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    Some(rc::hex(&b))
}

/// The manifest text, byte for byte SQL attach_manifest_text279.
pub fn manifest_text(org: &str, sha: &str, total: u64, parts: u32, root: &str) -> String {
    format!("anexo-attach-manifest-v1|{org}|{sha}|{total}|{parts}|{root}")
}

async fn door(f: &str, args: Value) -> Result<Value, &'static str> {
    match crate::sb_rpc(f, args).await {
        Ok(v) => Ok(v),
        Err(e) => {
            eprintln!("attroad: {f} not reachable: {}", e.chars().take(80).collect::<String>());
            Err("busy")
        }
    }
}

fn code_of(v: &Value) -> &'static str {
    match s(v, "error") {
        "grant_refused" => "grant_refused",
        "grant_ended" => "grant_ended",
        "account_blocked" => "account_blocked",
        "not_found" | "file_unknown" => "not_found",
        "too_many_downloads" => "too_many_downloads",
        "too_many_records" => "too_many_records",
        "too_many_parts" => "too_many_parts",
        "too_large" => "too_large",
        "manifest_missing" => "manifest_missing",
        "part_outside" => "part_outside",
        "outcome_refused" => "outcome_refused",
        "road_refused" => "road_refused",
        _ => "failed",
    }
}

// ── K11.1 ATT-18 / ATT-21: THE SHARED OPENER (every reader of the attachment store uses it: this download road, the old download door of
//    attach_glue, the mail sender in mail_glue, the account export in export_glue). Plain files from before the move are read as they are;
//    a sealed file is opened part by part with AES-256-GCM and every tag is checked; a failed tag is refused and logged, never served.
pub enum Opened {
    Plain(tokio::fs::File, u64),
    Sealed(tokio::fs::File, rc::SealHeader, [u8; 32]),
}

fn vault_path() -> String {
    let v = crate::env_var("ATTACH_VAULT_KEY_FILE");
    if v.starts_with('/') { v } else { "/etc/anexomail/attach-vault.key".to_string() }
}

/// The vault key (64 hex characters in a root-only file, made by attroad-key.sh). None = no key on this server: nothing is sealed, a sealed file
/// cannot be opened ("busy"), and the database switch can never be turned on before his second copy is confirmed (ATT-40).
pub fn vault_key() -> Option<[u8; 32]> {
    let t = std::fs::read_to_string(vault_path()).ok()?;
    let b = rc::unhex(t.trim())?;
    b.try_into().ok()
}

fn aead_key(k: &[u8; 32]) -> Option<ring::aead::LessSafeKey> {
    ring::aead::UnboundKey::new(&ring::aead::AES_256_GCM, k).ok().map(ring::aead::LessSafeKey::new)
}

fn random<const N: usize>() -> Option<[u8; N]> {
    use ring::rand::SecureRandom;
    let mut b = [0u8; N];
    ring::rand::SystemRandom::new().fill(&mut b).ok()?;
    Some(b)
}

/// Wrap a file key with the vault key (nonce 12 || ciphertext || tag), bound to the company and the file.
pub fn wrap_key(vault: &[u8; 32], file_key: &[u8; 32], org: &str, sha: &str) -> Option<Vec<u8>> {
    let key = aead_key(vault)?;
    let n: [u8; 12] = random()?;
    let mut buf = file_key.to_vec();
    let tag = key.seal_in_place_separate_tag(ring::aead::Nonce::assume_unique_for_key(n), ring::aead::Aad::from(rc::wrap_aad(org, sha).as_slice()), &mut buf).ok()?;
    let mut out = n.to_vec();
    out.extend_from_slice(&buf);
    out.extend_from_slice(tag.as_ref());
    Some(out)
}

pub fn unwrap_key(vault: &[u8; 32], wrapped: &[u8], org: &str, sha: &str) -> Option<[u8; 32]> {
    if wrapped.len() != rc::WRAPPED_BYTES {
        return None;
    }
    let key = aead_key(vault)?;
    let n: [u8; 12] = wrapped[..12].try_into().ok()?;
    let mut buf = wrapped[12..].to_vec();
    let plain = key.open_in_place(ring::aead::Nonce::assume_unique_for_key(n), ring::aead::Aad::from(rc::wrap_aad(org, sha).as_slice()), &mut buf).ok()?;
    plain.try_into().ok()
}

/// Seal one part (AES-256-GCM, nonce = file nonce || index, associated data = header || index): ciphertext || tag.
pub fn seal_part(h: &rc::SealHeader, file_key: &[u8; 32], idx: u32, plain: &[u8]) -> Option<Vec<u8>> {
    let key = aead_key(file_key)?;
    let mut buf = plain.to_vec();
    let tag = key.seal_in_place_separate_tag(ring::aead::Nonce::assume_unique_for_key(h.nonce(idx)), ring::aead::Aad::from(h.aad(idx).as_slice()), &mut buf).ok()?;
    buf.extend_from_slice(tag.as_ref());
    Some(buf)
}

/// Open one sealed part; the tag is checked (ATT-21). Err("tag_failed") means changed or moved bytes: nothing is returned.
pub fn open_part(h: &rc::SealHeader, file_key: &[u8; 32], idx: u32, mut sealed: Vec<u8>) -> Result<Vec<u8>, &'static str> {
    let key = aead_key(file_key).ok_or("failed")?;
    let n = match key.open_in_place(ring::aead::Nonce::assume_unique_for_key(h.nonce(idx)), ring::aead::Aad::from(h.aad(idx).as_slice()), &mut sealed) {
        Ok(p) => p.len(),
        Err(_) => {
            rc::open_verdict(false, true)?;
            0
        }
    };
    sealed.truncate(n);
    Ok(sealed)
}

/// The file key of a sealed file, found by the key id in its header (registry E279 attach_seal_key279) and unwrapped with the vault key.
async fn file_key_of(key_id: &[u8; 16]) -> Result<[u8; 32], &'static str> {
    let vault = vault_key().ok_or("busy")?;
    let v = door("attach_seal_key279", json!({ "p_key_id": rc::hex(key_id) })).await?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        eprintln!("attroad: a sealed file names a key the registry does not know; the file is not opened");
        return Err("busy");
    }
    let wrapped = rc::unhex(s(&v, "wrapped_key")).ok_or("failed")?;
    if rc::key_id(&wrapped) != *key_id {
        eprintln!("attroad: the registry key does not match the header of a sealed file; the file is not opened");
        return Err("file_changed");
    }
    unwrap_key(&vault, &wrapped, s(&v, "org_id"), s(&v, "file_sha256")).ok_or_else(|| {
        eprintln!("attroad: a file key did not open with the vault key; the file is not opened");
        "busy"
    })
}

async fn read_head(f: &mut tokio::fs::File) -> Result<Vec<u8>, &'static str> {
    let mut first = vec![0u8; rc::HEADER_BYTES];
    let mut got = 0usize;
    while got < first.len() {
        match f.read(&mut first[got..]).await {
            Ok(0) => break,
            Ok(n) => got += n,
            Err(_) => return Err("file_missing"),
        }
    }
    first.truncate(got);
    Ok(first)
}

/// Open a stored file by its full path and its registered plain size (any reader).
pub async fn open_path(path: &str, plain_len: u64) -> Result<Opened, &'static str> {
    let mut f = tokio::fs::File::open(path).await.map_err(|_| "file_missing")?;
    let len = f.metadata().await.map_err(|_| "file_missing")?.len();
    let first = read_head(&mut f).await?;
    match rc::stored_kind(&first, len, plain_len) {
        rc::Stored::Plain => Ok(Opened::Plain(f, plain_len)),
        rc::Stored::Sealed(h) => {
            let k = file_key_of(&h.key_id).await?;
            Ok(Opened::Sealed(f, h, k))
        }
        rc::Stored::Broken => Err("file_changed"),
    }
}

/// One part of an opened file as plain bytes (sealed parts are opened and their tag checked).
pub async fn read_part(o: &mut Opened, idx: u32) -> Result<Vec<u8>, &'static str> {
    match o {
        Opened::Plain(f, total) => {
            let (a, b) = rc::part_range(idx, *total).ok_or("part_outside")?;
            f.seek(std::io::SeekFrom::Start(a)).await.map_err(|_| "file_changed")?;
            read_exact_len(f, (b - a) as usize).await
        }
        Opened::Sealed(f, h, k) => {
            let (a, n) = h.sealed_part(idx).ok_or("part_outside")?;
            f.seek(std::io::SeekFrom::Start(a)).await.map_err(|_| "file_changed")?;
            let sealed = read_exact_len(f, n as usize).await?;
            let out = open_part(h, k, idx, sealed);
            if out.is_err() {
                eprintln!("attroad: part {idx} of a sealed file failed its tag; refused and not sent");
            }
            out
        }
    }
}

pub fn parts_of(o: &Opened) -> u32 {
    match o {
        Opened::Plain(_, t) => rc::parts_for(*t),
        Opened::Sealed(_, h, _) => h.parts,
    }
}

/// The whole plain file in memory, its SHA-256 checked against the registered one (used by the mail sender, K11.1 ATT-43).
pub async fn open_whole(path: &str, plain_len: u64, sha256: &str) -> Result<Vec<u8>, &'static str> {
    let mut o = open_path(path, plain_len).await?;
    let mut out = Vec::with_capacity(plain_len as usize);
    for i in 0..parts_of(&o) {
        out.extend_from_slice(&read_part(&mut o, i).await?);
    }
    rc::open_verdict(true, rc::hex(&Sha256::digest(&out)).eq_ignore_ascii_case(sha256))?;
    Ok(out)
}

/// The plain file as a stream of parts (the account export, K11.1 ATT-39): at most two parts in memory at a time.
pub fn open_stream(path: String, plain_len: u64) -> tokio::sync::mpsc::Receiver<Result<Vec<u8>, &'static str>> {
    let (tx, rx) = tokio::sync::mpsc::channel(2);
    tokio::spawn(async move {
        let mut o = match open_path(&path, plain_len).await {
            Ok(o) => o,
            Err(c) => {
                let _ = tx.send(Err(c)).await;
                return;
            }
        };
        for i in 0..parts_of(&o) {
            let r = read_part(&mut o, i).await;
            let stop = r.is_err();
            if tx.send(r).await.is_err() || stop {
                return;
            }
        }
    });
    rx
}

/// The attachment store path of a registered relative path (the same rule as attach_glue).
pub fn store_path(rel: &str) -> Option<String> {
    crate::attach_core::rel_path_valid(rel).then(|| format!("{}/{rel}", root()))
}

/// This road opens by relative path; a registered sealed file whose bytes are still plain (the sealer's short window) is read as plain.
async fn open_rel(rel: &str, total: u64) -> Result<Opened, &'static str> {
    let path = store_path(rel).ok_or("failed")?;
    open_path(&path, total).await
}

async fn read_exact_len(f: &mut tokio::fs::File, len: usize) -> Result<Vec<u8>, &'static str> {
    let mut buf = vec![0u8; len];
    f.read_exact(&mut buf).await.map_err(|_| "file_changed")?;
    Ok(buf)
}

/// Build the manifest of a stored file from its bytes: both hashes of every part, and the whole file must still be the registered SHA-256.
async fn build_manifest(rel: &str, sha: &str, total: u64, sealed: bool) -> Result<(Vec<String>, Vec<String>, String), &'static str> {
    let n = rc::parts_for(total);
    if n == 0 || n > rc::MAX_PARTS {
        return Err("too_large");
    }
    let _ = sealed; // the length decides (rc::stored_kind); the registry flag is only a hint
    let mut f = open_rel(rel, total).await?;
    let mut whole = Sha256::new();
    let (mut p256, mut p512) = (Vec::with_capacity(n as usize), Vec::with_capacity(n as usize));
    for i in 0..n {
        let bytes = read_part(&mut f, i).await?;
        whole.update(&bytes);
        let (h256, h512) = (rc::hex(&Sha256::digest(&bytes)), rc::hex(&Sha512::digest(&bytes)));
        p256.push(h256);
        p512.push(h512);
        tokio::task::yield_now().await;
    }
    if rc::hex(&whole.finalize()) != sha {
        eprintln!("attroad: a stored file no longer has its registered SHA-256; no manifest is made");
        return Err("file_changed");
    }
    let root = rc::root(&p256).ok_or("failed")?;
    Ok((p256, p512, root))
}

async fn plan(uid: &str, input: &Value) -> Resp {
    let id = s(input, "id");
    if !crate::attach_core::valid_uuid(id) {
        return refuse("bad_id");
    }
    let Some(grant) = new_grant() else { return refuse("busy") };
    let v = match door("attach_down_plan279", json!({ "p_user": uid, "p_id": id, "p_grant_sha256": grant_sha(&grant) })).await {
        Ok(v) => v,
        Err(c) => return refuse(c),
    };
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return refuse(code_of(&v));
    }
    let (org, sha, rel) = (s(&v, "org_id").to_string(), s(&v, "file_sha256").to_string(), s(&v, "rel_path").to_string());
    let total = v.get("total_bytes").and_then(|x| x.as_u64()).unwrap_or(0);
    let parts = rc::parts_for(total);
    let (p256, root, sig, nonce): (Vec<String>, String, String, String) = match v.get("manifest").filter(|m| m.is_object()) {
        Some(m) => (
            m.get("part_sha256").and_then(|a| a.as_array()).map(|a| a.iter().filter_map(|x| x.as_str().map(str::to_string)).collect()).unwrap_or_default(),
            s(m, "root").to_string(),
            s(m, "sig").to_string(),
            s(m, "nonce").to_string(),
        ),
        None => {
            let (p256, p512, root) = match build_manifest(&rel, &sha, total, v.get("sealed").and_then(|x| x.as_bool()) == Some(true)).await {
                Ok(x) => x,
                Err(c) => {
                    if c == "file_changed" {
                        let _ = door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": grant_sha(&grant), "p_outcome": "file_changed", "p_road": "http3" })).await;
                    }
                    return refuse(c);
                }
            };
            let nonce = root[..32].to_string();
            let text = manifest_text(&org, &sha, total, parts, &root);
            let Some(sig) = crate::ansign_glue::sign_statement(MANIFEST_PATH, &nonce, text.as_bytes()) else { return refuse("not_signed") };
            let put = door(
                "attach_manifest_put279",
                json!({ "p_org": org, "p_sha256": sha, "p_total": total, "p_part_sha256": p256, "p_part_sha512": p512, "p_root": root, "p_sig": sig, "p_nonce": nonce, "p_source": "engine" }),
            )
            .await;
            match put {
                Ok(pv) if pv.get("ok").and_then(|x| x.as_bool()) == Some(true) => {}
                Ok(pv) => {
                    eprintln!("attroad: the manifest was refused by the database: {}", s(&pv, "error"));
                    return refuse("failed");
                }
                Err(c) => return refuse(c),
            }
            (p256, root, sig, nonce)
        }
    };
    // the engine recomputes the root from the list it answers: both must agree before the browser is told anything
    if p256.len() != parts as usize || rc::root(&p256).as_deref() != Some(root.as_str()) || nonce != root[..32.min(root.len())] {
        return refuse("failed");
    }
    crate::ok(json!({
        "grant": grant, "id": id, "name": s(&v, "filename"), "mime": crate::filex_core::served_type(s(&v, "mime_type")),
        "size": total, "parts": parts, "part_bytes": rc::PART_BYTES, "file_sha256": sha, "root": root, "part_sha256": p256,
        "sig": sig, "nonce": nonce, "text": manifest_text(&org, &sha, total, parts, &root), "sig_path": MANIFEST_PATH,
        "wt": WT_PATH, "fallback": PART_PATH, "expires_in_s": 900
    }))
    .into_response()
}

async fn done(uid: &str, input: &Value) -> Resp {
    let grant = s(input, "grant");
    if !grant_ok(grant) {
        return refuse("grant_refused");
    }
    let outcome = if input.get("ok").and_then(|x| x.as_bool()) == Some(true) { "verified" } else { "part_changed" };
    let road = if s(input, "road") == "webtransport" { "webtransport" } else { "http3" };
    match door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": grant_sha(grant), "p_outcome": outcome, "p_road": road })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(json!({ "recorded": true })).into_response(),
        Ok(v) => refuse(code_of(&v)),
        Err(c) => refuse(c),
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let Some((uid, _email)) = crate::auth_user(token).await else { return refuse("unauthorized") };
    match proc {
        "file.attach.plan" => plan(&uid, input).await,
        "file.attach.done" => done(&uid, input).await,
        "file.attach.upload.state" => upload_state(&uid, input).await,
        _ => fail(StatusCode::NOT_FOUND, "x"),
    }
}

/// One part of a granted download, checked again by the engine before it leaves. Used by BOTH roads.
async fn part_fetch(token: &str, grant: &str, idx: &str, road: &'static str) -> Result<(Value, Vec<u8>, Option<String>), &'static str> {
    let Some((uid, _e)) = crate::auth_user(token).await else { return Err("unauthorized") };
    if !grant_ok(grant) {
        return Err("grant_refused");
    }
    let Ok(i) = idx.parse::<u32>() else { return Err("part_outside") };
    if idx.len() > 3 || i >= rc::MAX_PARTS {
        return Err("part_outside");
    }
    let gs = grant_sha(grant);
    let v = door("attach_down_part279", json!({ "p_user": uid, "p_grant_sha256": gs, "p_idx": i })).await?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return Err(code_of(&v));
    }
    let total = v.get("total_bytes").and_then(|x| x.as_u64()).unwrap_or(0);
    let (a, b) = rc::part_range(i, total).ok_or("part_outside")?;
    if v.get("size").and_then(|x| x.as_u64()) != Some(b - a) {
        return Err("failed");
    }
    let bytes = async {
        let mut f = open_rel(s(&v, "rel_path"), total).await?;
        read_part(&mut f, i).await
    }
    .await;
    let bytes = match bytes {
        Ok(x) => x,
        Err(c) => {
            if c == "file_changed" || c == "tag_failed" {
                let _ = door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": gs, "p_outcome": "file_changed", "p_road": road })).await;
            }
            return Err(c);
        }
    };
    let (h256, h512) = (rc::hex(&Sha256::digest(&bytes)), rc::hex(&Sha512::digest(&bytes)));
    if h256 != s(&v, "sha256") || h512 != s(&v, "sha512") {
        eprintln!("attroad: part {i} of a stored file no longer matches its manifest; the part is not sent");
        let _ = door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": gs, "p_outcome": "part_changed", "p_road": road })).await;
        return Err("part_changed");
    }
    let path: Vec<String> = v.get("path").and_then(|p| p.as_array()).map(|p| p.iter().filter_map(|x| x.as_str().map(str::to_string)).collect()).unwrap_or_default();
    // the engine checks its own answer: the part must be inside the root with this very path
    if !rc::inclusion_ok(&h256, i as u64, v.get("parts").and_then(|x| x.as_u64()).unwrap_or(0), s(&v, "root"), &path) {
        return Err("failed");
    }
    // K11.6 S5: the shaper key is decided by the engine from the database's own company and meter, never from the browser
    let pace = pace_key(&uid, s(&v, "org_id"), total).await;
    Ok((json!({ "idx": i, "size": b - a, "sha256": h256, "sha512": h512, "path": path, "root": s(&v, "root"), "parts": v.get("parts"), "total": total }), bytes, pace))
}

// ── K11.1 ATT-7: resume. The browser asks which parts of its upload the engine already holds and sends only the missing ones. ─────────────────────
async fn upload_state(uid: &str, input: &Value) -> Resp {
    let id = s(input, "upload_id");
    let parts = input.get("parts").and_then(|x| x.as_u64()).unwrap_or(0);
    if !crate::attachup_core::upload_id_ok(id) || parts == 0 || parts > rc::MAX_PARTS as u64 {
        return refuse("bad_id");
    }
    let have = crate::attachup_glue::stored_parts(uid, id, parts).await;
    crate::ok(json!({ "upload_id": id, "parts": parts, "have": have })).into_response()
}

// ── K11.1 ATT-33: the largest file of a package comes only from the E201 package facts (database), the same road for every package. ────────────────
pub async fn package_cap(plan: &str) -> Option<u64> {
    if !rc::road_plan_ok(plan) {
        return None;
    }
    let v = crate::sb_rpc("attach_road_cap279", json!({ "_plan": plan })).await.ok()?;
    v.as_u64().filter(|n| *n > 0)
}

// ── K11.1 ATT-27: THE BACKGROUND SEALER. Works the E279 job list only while the database switch is ON (born OFF; the switch needs zero plain readers,
//    ATT-30, and his confirmed second key copy, ATT-40). New mail files and inbound files are queued by the same plan door after they land, so
//    inbound_attach.rs is never changed. Order per file: ClamAV on the plain bytes (ATT-20), sealed copy written beside it, the copy opened again
//    and its SHA-256 proven, the wrapped key put in the registry, then the copy renamed over the plain file, then verified and done.
//    A crash at any step is safe: the length tells plain from sealed, and the registry keeps the key, so the next round finishes the file.
pub async fn seal_loop() {
    if crate::env_var("ATTACH_SEALER").eq_ignore_ascii_case("off") {
        eprintln!("[attroad] sealer OFF (ATTACH_SEALER=off)");
        return;
    }
    loop {
        tokio::time::sleep(Duration::from_secs(60)).await;
        seal_round().await;
    }
}

async fn seal_round() {
    let Ok(st) = door("attach_seal_state279", json!({})).await else { return };
    if st.get("sealer_on").and_then(|x| x.as_bool()) != Some(true) {
        return;
    }
    let Some(vault) = vault_key() else {
        eprintln!("[attroad] the database switch is on but this server has no vault key; nothing is sealed");
        return;
    };
    let _ = door("attach_seal_requeue279", json!({ "p_minutes": 30 })).await;
    let _ = door("attach_seal_plan279", json!({ "p_apply": true, "p_limit": 200 })).await;
    let Ok(c) = door("attach_seal_claim279", json!({ "p_n": 4 })).await else { return };
    for j in c.get("jobs").and_then(|x| x.as_array()).cloned().unwrap_or_default() {
        let (org, sha, rel) = (s(&j, "org_id").to_string(), s(&j, "file_sha256").to_string(), s(&j, "rel_path").to_string());
        let size = j.get("size_bytes").and_then(|x| x.as_u64()).unwrap_or(0);
        let r = seal_one(&vault, &org, &sha, &rel, size).await;
        let (state, reason) = match r {
            Ok(()) => ("verified", None),
            Err("again") => ("queued", None),
            Err(code) => ("failed", Some(code)),
        };
        let _ = door("attach_seal_mark279", json!({ "p_org": org, "p_sha256": sha, "p_state": state, "p_reason": reason })).await;
        if state == "verified" {
            let _ = door("attach_seal_mark279", json!({ "p_org": org, "p_sha256": sha, "p_state": "done" })).await;
        }
        if state == "queued" {
            return; // ClamAV or storage is not ready: stop this round, the next one tries again
        }
    }
}

async fn seal_one(vault: &[u8; 32], org: &str, sha: &str, rel: &str, size: u64) -> Result<(), &'static str> {
    let path = store_path(rel).ok_or("file_missing")?;
    let mut f = tokio::fs::File::open(&path).await.map_err(|_| "file_missing")?;
    let len = f.metadata().await.map_err(|_| "file_missing")?.len();
    let first = read_head(&mut f).await.map_err(|_| "file_missing")?;
    drop(f);
    // the registry may already hold the key of this file (a round that stopped after the registry step)
    let known = door("attach_seal_lookup279", json!({ "p_org": org, "p_sha256": sha })).await.map_err(|_| "again")?;
    let known_key = if known.get("ok").and_then(|x| x.as_bool()) == Some(true) {
        let w = rc::unhex(s(&known, "wrapped_key")).ok_or("key_missing")?;
        Some((unwrap_key(vault, &w, org, sha).ok_or("key_missing")?, w))
    } else {
        None
    };
    match rc::stored_kind(&first, len, size) {
        rc::Stored::Plain => {}
        rc::Stored::Sealed(_) => {
            // already renamed: prove it opens to the registered file, then it is verified
            return open_whole(&path, size, sha).await.map(|_| ()).map_err(|c| if c == "busy" { "key_missing" } else { "verify_failed" });
        }
        rc::Stored::Broken => return Err("hash_mismatch"),
    }
    match crate::attach_glue::scan_before_seal(std::path::Path::new(&path)).await {
        Some(true) => {}
        Some(false) => return Err("scan_refused"),
        None => return Err("again"),
    }
    let (file_key, wrapped) = match known_key {
        Some(x) => x,
        None => {
            let k: [u8; 32] = random().ok_or("write_failed")?;
            let w = wrap_key(vault, &k, org, sha).ok_or("write_failed")?;
            (k, w)
        }
    };
    let nonce: [u8; 8] = random().ok_or("write_failed")?;
    let h = rc::SealHeader::new(size, nonce, rc::key_id(&wrapped));
    let tmp = format!("{path}.seal.tmp");
    let written = async {
        let mut src = tokio::fs::File::open(&path).await.map_err(|_| "file_missing")?;
        let mut out = tokio::fs::File::create(&tmp).await.map_err(|_| "write_failed")?;
        out.write_all(&h.encode()).await.map_err(|_| "write_failed")?;
        let mut whole = Sha256::new();
        for i in 0..h.parts {
            let (a, b) = rc::part_range(i, size).ok_or("write_failed")?;
            let plain = read_exact_len(&mut src, (b - a) as usize).await.map_err(|_| "hash_mismatch")?;
            whole.update(&plain);
            let sealed = seal_part(&h, &file_key, i, &plain).ok_or("write_failed")?;
            out.write_all(&sealed).await.map_err(|_| "write_failed")?;
            tokio::task::yield_now().await;
        }
        out.flush().await.map_err(|_| "write_failed")?;
        out.sync_all().await.map_err(|_| "write_failed")?;
        if rc::hex(&whole.finalize()) != sha {
            return Err("hash_mismatch");
        }
        // the sealed copy must open to the very same file BEFORE anything else changes
        let mut o = Opened::Sealed(tokio::fs::File::open(&tmp).await.map_err(|_| "write_failed")?, h.clone(), file_key);
        let mut check = Sha256::new();
        for i in 0..h.parts {
            check.update(read_part(&mut o, i).await.map_err(|_| "verify_failed")?);
        }
        if rc::hex(&check.finalize()) != sha {
            return Err("verify_failed");
        }
        Ok::<(), &'static str>(())
    }
    .await;
    if let Err(c) = written {
        let _ = tokio::fs::remove_file(&tmp).await;
        return Err(c);
    }
    let put = door("attach_seal_put279", json!({ "p_org": org, "p_sha256": sha, "p_key_id": rc::hex(&rc::key_id(&wrapped)), "p_sealed_bytes": h.sealed_len(), "p_wrapped_key": rc::hex(&wrapped) })).await;
    match put {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {}
        _ => {
            let _ = tokio::fs::remove_file(&tmp).await;
            return Err("write_failed");
        }
    }
    tokio::fs::rename(&tmp, &path).await.map_err(|_| "write_failed")?;
    open_whole(&path, size, sha).await.map(|_| ()).map_err(|_| "verify_failed")
}

// ── HTTP/3 fallback road (K11.1 ATT-16): the same part, the same proof, in headers ──────────────────────────────────────────────────────────────────────────
async fn part_http(headers: HeaderMap, query: &str) -> Resp {
    let Some(token) = crate::bearer(&headers) else { return refuse("unauthorized") };
    let grant = headers.get("x-attach-grant").and_then(|v| v.to_str().ok()).unwrap_or("").to_string();
    let idx = query.split('&').find_map(|kv| kv.strip_prefix("part=")).unwrap_or("").to_string();
    match part_fetch(&token, &grant, &idx, "http3").await {
        Ok((m, bytes, pace)) => {
            let path = m.get("path").and_then(|p| p.as_array()).map(|p| p.iter().filter_map(|x| x.as_str()).collect::<Vec<_>>().join(",")).unwrap_or_default();
            (
                StatusCode::OK,
                [
                    (header::CONTENT_TYPE, "application/octet-stream".to_string()),
                    (header::CONTENT_LENGTH, bytes.len().to_string()),
                    (header::CACHE_CONTROL, "private, no-store".to_string()),
                    (header::X_CONTENT_TYPE_OPTIONS, "nosniff".to_string()),
                    (header::CONTENT_SECURITY_POLICY, "sandbox; default-src 'none'".to_string()),
                    (header::HeaderName::from_static("x-part-index"), m["idx"].to_string()),
                    (header::HeaderName::from_static("x-part-sha256"), s(&m, "sha256").to_string()),
                    (header::HeaderName::from_static("x-part-sha512"), s(&m, "sha512").to_string()),
                    (header::HeaderName::from_static("x-part-root"), s(&m, "root").to_string()),
                    (header::HeaderName::from_static("x-part-path"), path),
                ],
                Body::from_stream(paced_stream(pace, bytes)),
            )
                .into_response()
        }
        Err(c) => refuse(c),
    }
}

/// One middleware takes GET /file/attach/part before every other handler (the installer joins it inside cors).
pub async fn mw(req: Request, next: Next) -> Resp {
    if req.uri().path() == PART_PATH && req.method() == Method::GET {
        let q = req.uri().query().unwrap_or("").to_string();
        return part_http(req.headers().clone(), &q).await;
    }
    next.run(req).await
}

// ── WebTransport road (K11.1 ATT-11): one bidirectional stream per part ──────────────────────────────────────────────────────────────────────────────────────
// ask    = [4 bytes length][JSON {"authorization":"Bearer ...","grant":"...","part":"n"}], then the browser finishes its side.
// answer = [4 bytes length][JSON {"status":200,"meta":{...}} or {"status":n,"code":"..."}], then the part bytes when status is 200, then finish.
pub async fn wt_serve(request: wtransport::endpoint::SessionRequest) {
    let Ok(conn) = request.accept().await else { return };
    let gate = std::sync::Arc::new(tokio::sync::Semaphore::new(rc::MAX_STREAMS));
    loop {
        let (send, recv) = match tokio::time::timeout(Duration::from_secs(120), conn.accept_bi()).await {
            Ok(Ok(x)) => x,
            _ => break,
        };
        let Ok(permit) = gate.clone().acquire_owned().await else { break };
        tokio::spawn(async move {
            wt_stream(send, recv).await;
            drop(permit);
        });
    }
}

async fn wt_ask(recv: &mut wtransport::RecvStream) -> Option<(String, String, String)> {
    let mut len = [0u8; 4];
    recv.read_exact(&mut len).await.ok()?;
    let n = u32::from_be_bytes(len) as usize;
    if n == 0 || n > WT_HEADER_MAX {
        return None;
    }
    let mut buf = vec![0u8; n];
    recv.read_exact(&mut buf).await.ok()?;
    let v: Value = serde_json::from_slice(&buf).ok()?;
    Some((s(&v, "authorization").strip_prefix("Bearer ").unwrap_or("").trim().to_string(), s(&v, "grant").to_string(), s(&v, "part").to_string()))
}

async fn wt_stream(mut send: wtransport::SendStream, mut recv: wtransport::RecvStream) {
    let ask = tokio::time::timeout(Duration::from_secs(15), wt_ask(&mut recv)).await.ok().flatten();
    let (head, bytes, pace) = match ask {
        None => (json!({ "status": 400, "code": "part_outside" }), Vec::new(), None),
        Some((token, grant, part)) => match tokio::time::timeout(Duration::from_secs(120), part_fetch(&token, &grant, &part, "webtransport")).await {
            Ok(Ok((m, b, p))) => (json!({ "status": 200, "meta": m }), b, p),
            Ok(Err(c)) => (json!({ "status": status_of(c).as_u16(), "code": c, "message": rc::words(word_code(c)) }), Vec::new(), None),
            Err(_) => (json!({ "status": 503, "code": "busy", "message": rc::words("busy") }), Vec::new(), None),
        },
    };
    let h = head.to_string();
    let _ = send.write_all(&(h.len() as u32).to_be_bytes()).await;
    let _ = send.write_all(h.as_bytes()).await;
    if !bytes.is_empty() {
        match pace.as_deref() {
            None => {
                let _ = send.write_all(&bytes).await;
            }
            // K11.6 S5: a large file of a company at 100 percent goes out slice by slice through the shared company shaper
            Some(k) => {
                for (a, b) in crate::pace_core::slices(bytes.len()) {
                    pace_wait(k, b - a).await;
                    if send.write_all(&bytes[a..b]).await.is_err() {
                        return;
                    }
                }
            }
        }
    }
    let _ = send.finish().await;
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn core_sha256_equals_the_crate() {
        for n in [0usize, 1, 55, 56, 63, 64, 65, 1000, 70_001] {
            let b: Vec<u8> = (0..n).map(|i| (i * 7 % 256) as u8).collect();
            assert_eq!(rc::sha256_hex(&b), rc::hex(&Sha256::digest(&b)), "len {n}");
        }
    }

    #[test]
    fn manifest_text_is_the_sql_text() {
        // docs/cursor-work/sql/E279 attach_manifest_text279: 'anexo-attach-manifest-v1|org|sha|total|parts|root'
        assert_eq!(manifest_text("o", &"a".repeat(64), 20000000, 3, &"b".repeat(64)), format!("anexo-attach-manifest-v1|o|{}|20000000|3|{}", "a".repeat(64), "b".repeat(64)));
    }

    #[test]
    fn doors_and_codes() {
        assert!(owns("file.attach.plan") && owns("file.attach.done") && !owns("file.state") && !owns("file.attach"));
        assert!(wt_wants("/wt/attachdown") && !wt_wants("/wt/upload") && !wt_wants("/wt/attachdown/x"));
        assert_eq!(status_of("grant_ended"), StatusCode::GONE);
        assert_eq!(status_of("part_changed"), StatusCode::INTERNAL_SERVER_ERROR);
        assert_eq!(status_of("too_many_downloads"), StatusCode::TOO_MANY_REQUESTS);
        assert!(grant_ok(&"a".repeat(64)) && !grant_ok("zz") && !grant_ok(&"A".repeat(64)));
        assert_eq!(grant_sha("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        let g = new_grant().unwrap();
        assert!(grant_ok(&g) && new_grant().unwrap() != g);
        for c in ["part_changed", "file_changed", "busy", "grant_ended", "failed", "too_large"] {
            let w = rc::words(word_code(c)).to_lowercase();
            assert!(!w.contains("grant") && !w.contains("manifest") && !w.contains("merkle") && !w.contains("webtransport"), "{c}");
        }
    }

    #[tokio::test]
    async fn k116_s5_a_paced_stream_keeps_the_company_rate_and_loses_no_byte() {
        use tokio_stream::StreamExt;
        let org = "1b8e1c2a-1111-4222-8333-444455556666".to_string();
        let data: Vec<u8> = (0..3_000_000u32).map(|i| (i % 251) as u8).collect();
        let t0 = std::time::Instant::now();
        let mut st = paced_stream(Some(org.clone()), data.clone());
        let mut got = Vec::new();
        while let Some(b) = st.next().await {
            got.extend_from_slice(&b.unwrap());
        }
        let took = t0.elapsed().as_secs_f64();
        assert_eq!(got, data, "every byte arrives once and in order");
        // 1.25 MB goes at once (one second of depth), the other 1.75 MB at 1.25 MB a second = about 1.4 s
        assert!(took >= 1.3 && took < 3.0, "took {took}");
        // without a key the same bytes go at full speed
        let t1 = std::time::Instant::now();
        let mut fast = paced_stream(None, data.clone());
        let mut n = 0;
        while let Some(b) = fast.next().await {
            n += b.unwrap().len();
        }
        assert_eq!(n, data.len());
        assert!(t1.elapsed().as_secs_f64() < 0.5);
    }

    #[tokio::test]
    async fn manifest_from_bytes_and_a_changed_file() {
        let dir = std::env::temp_dir().join(format!("attroad-{}", new_grant().unwrap()));
        let org = "11111111-1111-1111-1111-111111111111";
        let data: Vec<u8> = (0..(rc::PART_BYTES as usize + 1234)).map(|i| (i % 251) as u8).collect();
        let sha = rc::hex(&Sha256::digest(&data));
        let rel = format!("{org}/{}/{sha}-0123abcd", &sha[..2]);
        std::fs::create_dir_all(dir.join(org).join(&sha[..2])).unwrap();
        std::fs::write(dir.join(&rel), &data).unwrap();
        // SAFETY: this test is the only one that reads ATTACH_DIR; it sets it before any task reads it.
        unsafe { std::env::set_var("ATTACH_DIR", dir.to_str().unwrap()) };
        let (p256, p512, root) = build_manifest(&rel, &sha, data.len() as u64, false).await.unwrap();
        assert_eq!(p256.len(), 2);
        assert_eq!(p512.len(), 2);
        assert_eq!(rc::root(&p256).unwrap(), root);
        assert_eq!(p256[1], rc::hex(&Sha256::digest(&data[rc::PART_BYTES as usize..])));
        assert!(rc::inclusion_ok(&p256[1], 1, 2, &root, &rc::inclusion_path(&p256, 1).unwrap()));
        // a file that no longer has its registered hash gets NO manifest
        assert_eq!(build_manifest(&rel, &"0".repeat(64), data.len() as u64, false).await.unwrap_err(), "file_changed");
        // a wrong registered size is refused before a byte is hashed
        assert_eq!(build_manifest(&rel, &sha, data.len() as u64 - 1, false).await.unwrap_err(), "file_changed");
        // the length decides: a plain file that begins with the magic IS served as plain
        let mut sealed = rc::SealHeader::new(10, [1u8; 8], [2u8; 16]).encode().to_vec();
        sealed.extend_from_slice(&[0u8; 26]);
        let mut look = rc::MAGIC.to_vec();
        look.extend_from_slice(b" plain notes");
        let sha3 = rc::hex(&Sha256::digest(&look));
        let rel3 = format!("{org}/{}/{sha3}-0123abcd", &sha3[..2]);
        std::fs::create_dir_all(dir.join(org).join(&sha3[..2])).unwrap();
        std::fs::write(dir.join(&rel3), &look).unwrap();
        assert!(open_rel(&rel3, look.len() as u64).await.is_ok());
        let sha2 = rc::hex(&Sha256::digest(b"x"));
        let rel2 = format!("{org}/{}/{sha2}-0123abcd", &sha2[..2]);
        std::fs::create_dir_all(dir.join(org).join(&sha2[..2])).unwrap();
        std::fs::write(dir.join(&rel2), &sealed).unwrap();
        // a sealed file whose key this server does not have is not opened (busy), and a wrong size is refused
        assert_eq!(open_rel(&rel2, 10).await.err(), Some("busy"));
        assert_eq!(open_rel(&rel2, 11).await.err(), Some("file_changed"));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn seal_open_and_every_refusal() {
        let vault = [9u8; 32];
        let fk = [4u8; 32];
        let (org, sha) = ("11111111-1111-1111-1111-111111111111", "a".repeat(64));
        let w = wrap_key(&vault, &fk, org, &sha).unwrap();
        assert_eq!(w.len(), rc::WRAPPED_BYTES);
        assert_eq!(unwrap_key(&vault, &w, org, &sha), Some(fk));
        // the wrapped key opens only for its own company and file, and only with the vault key
        assert_eq!(unwrap_key(&vault, &w, org, &"b".repeat(64)), None);
        assert_eq!(unwrap_key(&[8u8; 32], &w, org, &sha), None);
        let mut bad = w.clone();
        bad[20] ^= 1;
        assert_eq!(unwrap_key(&vault, &bad, org, &sha), None);
        // two wraps of the same key use two nonces
        assert_ne!(wrap_key(&vault, &fk, org, &sha).unwrap(), w);
        let total = rc::PART_BYTES + 100;
        let h = rc::SealHeader::new(total, [3u8; 8], rc::key_id(&w));
        let p0: Vec<u8> = (0..rc::PART_BYTES as usize).map(|i| (i % 253) as u8).collect();
        let p1: Vec<u8> = (0..100).map(|i| i as u8).collect();
        let c0 = seal_part(&h, &fk, 0, &p0).unwrap();
        let c1 = seal_part(&h, &fk, 1, &p1).unwrap();
        assert_eq!(c0.len() as u64, h.sealed_part(0).unwrap().1);
        assert_eq!(c1.len() as u64, h.sealed_part(1).unwrap().1);
        assert_ne!(&c0[..p0.len()], &p0[..]);
        assert_eq!(open_part(&h, &fk, 0, c0.clone()).unwrap(), p0);
        assert_eq!(open_part(&h, &fk, 1, c1.clone()).unwrap(), p1);
        // a changed byte, a part moved to another place, another file's header, or another key: the tag fails, nothing is returned
        let mut t = c1.clone();
        t[3] ^= 0x80;
        assert_eq!(open_part(&h, &fk, 1, t), Err("tag_failed"));
        assert_eq!(open_part(&h, &fk, 0, c1.clone()), Err("tag_failed"));
        let other = rc::SealHeader::new(total, [5u8; 8], rc::key_id(&w));
        assert_eq!(open_part(&other, &fk, 1, c1.clone()), Err("tag_failed"));
        assert_eq!(open_part(&h, &[1u8; 32], 1, c1), Err("tag_failed"));
    }

    #[tokio::test]
    async fn sealed_file_opens_through_the_shared_opener() {
        let dir = std::env::temp_dir().join(format!("attroad-o-{}", new_grant().unwrap()));
        std::fs::create_dir_all(&dir).unwrap();
        let fk = [6u8; 32];
        let data: Vec<u8> = (0..(rc::PART_BYTES as usize * 2 + 77)).map(|i| (i * 13 % 256) as u8).collect();
        let h = rc::SealHeader::new(data.len() as u64, [7u8; 8], [1u8; 16]);
        let mut sealed = h.encode().to_vec();
        for i in 0..h.parts {
            let (a, b) = rc::part_range(i, data.len() as u64).unwrap();
            sealed.extend_from_slice(&seal_part(&h, &fk, i, &data[a as usize..b as usize]).unwrap());
        }
        assert_eq!(sealed.len() as u64, h.sealed_len());
        let p = dir.join("f");
        std::fs::write(&p, &sealed).unwrap();
        let mut o = Opened::Sealed(tokio::fs::File::open(&p).await.unwrap(), h.clone(), fk);
        let mut back = Vec::new();
        for i in 0..parts_of(&o) {
            back.extend_from_slice(&read_part(&mut o, i).await.unwrap());
        }
        assert_eq!(back, data);
        // one flipped byte on the disk: that part is refused
        sealed[rc::HEADER_BYTES + 5] ^= 1;
        std::fs::write(&p, &sealed).unwrap();
        let mut o = Opened::Sealed(tokio::fs::File::open(&p).await.unwrap(), h, fk);
        assert_eq!(read_part(&mut o, 0).await.err(), Some("tag_failed"));
        assert!(read_part(&mut o, 1).await.is_ok());
        let _ = std::fs::remove_dir_all(&dir);
    }
}
