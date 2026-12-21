// ANEXOMAIL ADMIN DESK ledger_cp.rs (B13 T4h, 29 Nov 2026): the LEDGER CHECKPOINT SIGNER. Rust + Tokio, no new crate, Desk only (no founder or awam code, no money).
// SQL side is AD35 (desk.ledger_checkpoint_head / _put / _witnessed / _verify): the database derives the checkpoint BODY from its own ledger, this module signs it with the Desk's OWN Ed25519 key
// (the key never enters the database) and writes the result OUTSIDE the database as a C2SP SIGNED NOTE (github.com/C2SP/C2SP signed-note.md + tlog-checkpoint.md, read 29 Nov 2026):
//   <origin>\n<tree size>\n<base64 root>\n \n — <origin> <base64(key id 4 bytes || Ed25519 signature 64 bytes)>\n      (key id = first 4 bytes of SHA-256(origin || 0x0A || 0x01 || public key))
// Two jobs: `anexomail-desk ledger-export <local dir> [<Storage Box dir>]` (timer) and `anexomail-desk ledger-verify <dir> [pubkey-hex]` (anybody, no database).
// WHAT IT CATCHES: (1) every older note must still verify (signature, key id, canonical base64, closed body format); (2) the same note must be byte-equal in both folders; (3) the ledger may never be SHORTER than
// a signed checkpoint and the same size must carry the same root ("a log must never sign a checkpoint inconsistent with one it previously signed"); (4) the database's own ranged chain walk must say ok; (5) files are
// written with create_new and never overwritten; the Storage Box copy is read back and must be byte-equal BEFORE the database is told it is witnessed. A missing Storage Box folder = ERROR (exit 4), never a quiet local-only success.
// HONEST LIMIT: someone holding the database AND the Desk key AND the Storage Box could rewrite everything; the Storage Box is the second place. A separate ledger key and a second-server witness are the next hardening step.
use crate::sign;
use base64::{engine::general_purpose::STANDARD, Engine};
use ed25519_dalek::{Signature, Verifier, VerifyingKey};
use serde_json::Value;
use sha2::{Digest, Sha256};
use std::io::Write;
use std::path::{Path, PathBuf};

pub const ORIGIN: &str = "admindesk.anexomail.com/ledger";
const PUB_FILE: &str = "desk-ledger.pub";

#[derive(Clone, Debug, PartialEq)]
pub struct Note { pub size: i64, pub root_b64: String, pub body: String, pub sig: [u8; 64] }

/// C2SP key id for an Ed25519 key: first 4 bytes of SHA-256(name || 0x0A || 0x01 || public key).
pub fn note_key_id(pubkey: &[u8; 32]) -> [u8; 4] {
    let mut h = Sha256::new(); h.update(ORIGIN.as_bytes()); h.update([0x0A, 0x01]); h.update(pubkey);
    let d = h.finalize(); [d[0], d[1], d[2], d[3]]
}
pub fn note_name(size: i64) -> String { format!("ledger-{size:012}.note") }
fn size_of(name: &str) -> Option<i64> { let d = name.strip_prefix("ledger-")?.strip_suffix(".note")?; if d.len() == 12 && d.bytes().all(|b| b.is_ascii_digit()) { d.parse().ok() } else { None } }

/// The checkpoint body the signer signs, built from its three fields (the same text desk.ledger_checkpoint_body() makes).
pub fn body_of(size: i64, root_b64: &str) -> String { format!("{ORIGIN}\n{size}\n{root_b64}\n") }
/// The whole file: body, one empty line, one signature line.
pub fn build_note(body: &str, sig: &[u8; 64], pubkey: &[u8; 32]) -> String {
    let mut raw = note_key_id(pubkey).to_vec(); raw.extend_from_slice(sig);
    format!("{body}\n\u{2014} {ORIGIN} {}\n", STANDARD.encode(raw))
}
fn canon_b64(s: &str) -> Option<Vec<u8>> { let b = STANDARD.decode(s).ok()?; if STANDARD.encode(&b) == s { Some(b) } else { None } }

/// Check one signed note against a public key. Strict: closed body format, no control character, canonical base64, one signature line, the key id of THIS key, a valid signature.
pub fn verify_note(text: &str, pubkey: &[u8; 32]) -> Result<Note, String> {
    if text.bytes().any(|b| b < 0x20 && b != b'\n') { return Err("control character in the note".into()); }
    let cut = text.rfind("\n\n\u{2014} ").ok_or("no signature line")?;
    let (body, rest) = (&text[..cut + 1], &text[cut + 2..]);
    if !rest.ends_with('\n') || rest[..rest.len() - 1].contains('\n') { return Err("exactly one signature line is allowed".into()); }
    let lines: Vec<&str> = body[..body.len() - 1].split('\n').collect();
    if lines.len() != 3 || lines[0] != ORIGIN { return Err("the body is not origin, size, root".into()); }
    let size_txt = lines[1];
    if size_txt.is_empty() || !size_txt.bytes().all(|b| b.is_ascii_digit()) || (size_txt.len() > 1 && size_txt.starts_with('0')) { return Err("tree size is not a plain decimal".into()); }
    let size: i64 = size_txt.parse().map_err(|_| "tree size too large".to_string())?;
    if size < 1 { return Err("tree size below 1".into()); }
    if canon_b64(lines[2]).filter(|r| r.len() == 32).is_none() { return Err("root hash is not canonical base64 of 32 bytes".into()); }
    let sigline = rest[..rest.len() - 1].strip_prefix("\u{2014} ").ok_or("bad signature line")?;
    let (name, b64) = sigline.split_once(' ').ok_or("bad signature line")?;
    if name != ORIGIN { return Err("signature is for another key name".into()); }
    let raw = canon_b64(b64).filter(|r| r.len() == 68).ok_or("signature is not canonical base64 of 4 + 64 bytes")?;
    if raw[..4] != note_key_id(pubkey) { return Err("key id does not match the key".into()); }
    let sig: [u8; 64] = raw[4..].try_into().map_err(|_| "bad signature length".to_string())?;
    let vk = VerifyingKey::from_bytes(pubkey).map_err(|_| "bad public key".to_string())?;
    vk.verify(body.as_bytes(), &Signature::from_bytes(&sig)).map_err(|_| "signature does not verify".to_string())?;
    Ok(Note { size, root_b64: lines[2].to_string(), body: body.to_string(), sig })
}

fn pub_of(hex: &str) -> Result<[u8; 32], String> { sign::unhex(hex.trim()).and_then(|b| <[u8; 32]>::try_from(b).ok()).ok_or_else(|| "public key must be 64 hex characters".to_string()) }

/// All notes of a folder in size order: file name = size inside, every note verifies, sizes only grow, one size = one root. Returns (size, file text).
pub fn scan(dir: &Path, pubkey: &[u8; 32]) -> Result<Vec<(Note, String)>, String> {
    let mut names: Vec<(i64, String)> = Vec::new();
    for e in std::fs::read_dir(dir).map_err(|e| format!("cannot read {}: {e}", dir.display()))? {
        let n = e.map_err(|e| e.to_string())?.file_name().to_string_lossy().to_string();
        if let Some(q) = size_of(&n) { names.push((q, n)); }
    }
    names.sort();
    let mut out: Vec<(Note, String)> = Vec::new();
    for (q, n) in names {
        let text = std::fs::read_to_string(dir.join(&n)).map_err(|e| format!("{n}: {e}"))?;
        let note = verify_note(&text, pubkey).map_err(|e| format!("{n}: {e}"))?;
        if note.size != q { return Err(format!("{n}: the size inside is {}", note.size)); }
        if let Some((p, _)) = out.last() { if note.size <= p.size { return Err(format!("{n}: sizes must grow")); } }
        out.push((note, text));
    }
    Ok(out)
}

/// Write a NEW file, never overwrite. 21 Dec 2026 (his word "YEH SAB FAILED AYA HAI SEEHDA FIX KERO"): the text goes to a temporary name first (not a note name, so a scan never
/// reads it), is synced and read back, and only then gets the note name (hard link, which refuses an existing name; where the filesystem has no hard links, a rename only while
/// the name is free). So a full disk or a cut connection can never again leave a half-written note under a note name (the cause of "no signature line" on his server, 21 Dec 2026).
fn write_new(path: &Path, text: &str) -> Result<(), String> {
    if path.exists() { return Err(format!("ERROR: cannot create {}: it already exists", path.display())); }
    let name = path.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_default();
    let tmp = path.with_file_name(format!(".{name}.tmp-{}", std::process::id()));
    let _ = std::fs::remove_file(&tmp);
    let done = (|| -> Result<(), String> {
        let mut f = std::fs::OpenOptions::new().write(true).create_new(true).open(&tmp).map_err(|e| format!("ERROR: cannot create {}: {e}", path.display()))?;
        f.write_all(text.as_bytes()).and_then(|_| f.sync_all()).map_err(|e| format!("ERROR: cannot write {}: {e}", path.display()))?;
        if std::fs::read(&tmp).map_err(|e| format!("ERROR: cannot read back {}: {e}", path.display()))? != text.as_bytes() { return Err(format!("ERROR: read-back of {} differs", path.display())); }
        match std::fs::hard_link(&tmp, path) {
            Ok(()) => Ok(()),
            Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => Err(format!("ERROR: cannot create {}: it already exists", path.display())),
            Err(_) => { if path.exists() { return Err(format!("ERROR: cannot create {}: it already exists", path.display())); } std::fs::rename(&tmp, path).map_err(|e| format!("ERROR: cannot name {}: {e}", path.display())) }
        }
    })();
    let _ = std::fs::remove_file(&tmp);
    done
}

/// A file under a note name that is EMPTY or only the START of a well-formed note of that size: what a write cut off half way leaves (a full disk, a cut connection).
/// Anything else that fails to verify (a changed size, root, key or signature, a complete line that does not verify) is NOT torn and stays TAMPER.
pub fn is_torn(text: &str, size: i64) -> bool {
    if text.bytes().any(|b| b < 0x20 && b != b'\n') { return false; }
    let head = format!("{ORIGIN}\n{size}\n");
    if text.len() <= head.len() { return head.starts_with(text); }
    let Some(rest) = text.strip_prefix(&head) else { return false };
    let b64 = |c: char| c.is_ascii_alphanumeric() || c == '+' || c == '/' || c == '=';
    let root: String = rest.chars().take_while(|c| b64(*c)).collect();
    if root.len() > 44 { return false; }
    let mut rest = &rest[root.len()..];
    if rest.is_empty() { return true; }
    if root.len() != 44 { return false; }
    let sep = format!("\n\n\u{2014} {ORIGIN} ");
    if rest.len() <= sep.len() { return sep.starts_with(rest); }
    let Some(r) = rest.strip_prefix(&sep) else { return false };
    rest = r;
    rest.len() < 92 && rest.chars().all(b64)   // the signature line was cut before its last character and its final newline
}

/// Before the scan: a torn note is set aside under <name>.torn-<unix time> (kept as evidence, never deleted) and, when another folder holds the full byte-equal note, that one is copied in.
/// Only sizes the DATABASE holds a signed checkpoint for may be torn (the signature is stored there BEFORE any file is written, so a torn file always has its row).
/// Returns the sizes that had no full copy anywhere (their row stays in the database; a newer checkpoint is signed in the same run) and how many were restored.
fn repair_torn(dirs: &[PathBuf], pk: &[u8; 32], db_sizes: &[i64]) -> Result<(Vec<i64>, usize), String> {
    let mut bad: Vec<(usize, i64, String)> = Vec::new();
    let mut good: Vec<(i64, String)> = Vec::new();
    for (i, d) in dirs.iter().enumerate() {
        for e in std::fs::read_dir(d).map_err(|e| format!("ERROR: cannot read {}: {e}", d.display()))? {
            let n = e.map_err(|e| format!("ERROR: {e}"))?.file_name().to_string_lossy().to_string();
            let Some(q) = size_of(&n) else { continue };
            let raw = std::fs::read(d.join(&n)).map_err(|e| format!("ERROR: cannot read {n}: {e}"))?;
            // a write cut inside the one long character (the dash) leaves an incomplete character only at the END; any other broken byte is not a cut write
            let text = match String::from_utf8(raw) { Ok(t) => t, Err(e) if e.utf8_error().error_len().is_none() => { let k = e.utf8_error().valid_up_to(); String::from_utf8_lossy(&e.into_bytes()[..k]).to_string() } Err(_) => continue };
            match verify_note(&text, pk) { Ok(v) if v.size == q => good.push((q, text)), _ => bad.push((i, q, text)) }
        }
    }
    let stamp = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|t| t.as_secs()).unwrap_or(0);
    let (mut lost, mut fixed) = (Vec::new(), 0usize);
    for (i, q, text) in bad {
        // only the final newline is missing and the note with it verifies: the full note is known exactly
        let own = format!("{text}\n"); let own_ok = matches!(verify_note(&own, pk), Ok(v) if v.size == q);
        if !(own_ok || is_torn(&text, q)) || !db_sizes.contains(&q) { continue; }   // not torn, or no signed row: the scan below reports it as TAMPER, nothing is touched
        let full = if own_ok { Some(own) } else { good.iter().find(|(z, t)| *z == q && t.starts_with(&text)).map(|(_, t)| t.clone()) };
        let p = dirs[i].join(note_name(q));
        let aside = dirs[i].join(format!("{}.torn-{stamp}", note_name(q)));
        std::fs::rename(&p, &aside).map_err(|e| format!("ERROR: cannot set aside {}: {e}", p.display()))?;
        println!("   ledger note {} in {} was cut off half way (a full disk or a cut connection): kept as {}", note_name(q), dirs[i].display(), aside.display());
        match full { Some(t) => { write_new(&p, &t)?; fixed += 1; } None => if !lost.contains(&q) { lost.push(q) } }
    }
    lost.retain(|q| !good.iter().any(|(z, _)| z == q));
    Ok((lost, fixed))
}
/// The public key file of a folder: created once (create_new), later it must equal the key in use.
fn ensure_pub(dir: &Path, pubhex: &str) -> Result<(), String> {
    let p = dir.join(PUB_FILE);
    match std::fs::read_to_string(&p) {
        Ok(t) => if t.trim() == pubhex { Ok(()) } else { Err(format!("TAMPER: {} holds another public key", p.display())) },
        Err(_) => write_new(&p, &format!("{pubhex}\n")),
    }
}

#[derive(Debug, PartialEq)]
pub struct Summary { pub files: usize, pub new: usize, pub last: i64, pub copied: usize, pub witnessed: usize }

async fn rows(c: &tokio_postgres::Client, q: &str) -> Result<Vec<String>, String> {
    let m = c.simple_query(q).await.map_err(|e| format!("ERROR: database: {e}"))?;
    Ok(m.iter().filter_map(|m| if let tokio_postgres::SimpleQueryMessage::Row(r) = m { r.get(0).map(str::to_string) } else { None }).collect())
}

/// The export job. dirs[0] = the local folder, dirs[1..] = the Storage Box folder(s). Err("TAMPER: ...") = history differs from what was signed; Err("ERROR: ...") = could not do the job.
pub async fn run(c: &tokio_postgres::Client, s: &sign::Signer, dirs: &[PathBuf]) -> Result<Summary, String> {
    let pubhex = s.public_hex(); let pk = pub_of(&pubhex)?;
    if dirs.is_empty() { return Err("ERROR: no folder given".into()); }
    for d in dirs { std::fs::create_dir_all(d).map_err(|e| format!("ERROR: cannot create {}: {e}", d.display()))?; ensure_pub(d, &pubhex)?; }
    // 0) a note cut off half way (21 Dec 2026, his server: "no signature line") is set aside and restored from a full copy where one exists; real damage is not touched and stays TAMPER
    let db_sizes: Vec<i64> = rows(c, "select tree_size::text from desk.ledger_checkpoint_verify(20)").await?.iter().filter_map(|z| z.parse().ok()).collect();
    let (lost, restored) = repair_torn(dirs, &pk, &db_sizes)?;
    // 1) every folder: every older note verifies; the same note is byte-equal everywhere; a note missing in one folder is copied from another (never overwritten)
    let mut all: Vec<Vec<(Note, String)>> = Vec::new();
    for d in dirs { all.push(scan(d, &pk).map_err(|e| format!("TAMPER: {e}"))?); }
    let mut sizes: Vec<i64> = all.iter().flatten().map(|(n, _)| n.size).collect(); sizes.sort(); sizes.dedup();
    let mut copied = 0usize;
    for z in &sizes {
        let texts: Vec<Option<&String>> = all.iter().map(|v| v.iter().find(|(n, _)| n.size == *z).map(|(_, t)| t)).collect();
        let first = texts.iter().flatten().next().ok_or("ERROR: internal")?;
        if texts.iter().flatten().any(|t| t != first) { return Err(format!("TAMPER: the note for size {z} differs between the folders")); }
        for (i, t) in texts.iter().enumerate() { if t.is_none() { write_new(&dirs[i].join(note_name(*z)), first)?; copied += 1; } }
    }
    let newest: Option<(i64, String)> = sizes.last().map(|z| { let n = all.iter().flatten().find(|(n, _)| n.size == *z).unwrap(); (n.0.size, n.0.root_b64.clone()) });
    // 2) the database says its own chain and every stored checkpoint are fine
    let verdict = rows(c, "select checkpoint_id::text || '|' || tree_size::text || '|' || outcome from desk.ledger_checkpoint_verify(20)").await?;
    if let Some(bad) = verdict.iter().find(|r| !r.ends_with("|ok")) { return Err(format!("TAMPER: the database chain check says {}", bad.rsplit('|').next().unwrap_or("?"))); }
    // 3) the head
    // a checkpoint the database holds must have its file (a failed file write is an ERROR, never silently forgotten)
    if let Some(top) = verdict.first().and_then(|r| r.split('|').nth(1)).and_then(|z| z.parse::<i64>().ok()) {
        if newest.as_ref().map_or(true, |n| n.0 < top) && !lost.contains(&top) { return Err(format!("ERROR: the database holds a checkpoint for {top} but no folder has its signed note")); }
    }
    let head_txt = rows(c, "select coalesce(desk.ledger_checkpoint_head()::text, '')").await?.into_iter().next().unwrap_or_default();
    let mut new = 0usize; let mut last = newest.as_ref().map_or(0, |n| n.0);
    if !head_txt.is_empty() {
        let h: Value = serde_json::from_str(&head_txt).map_err(|e| format!("ERROR: head answer: {e}"))?;
        let (size, root, body) = (h["tree_size"].as_i64().ok_or("ERROR: head without size")?, h["root_b64"].as_str().ok_or("ERROR: head without root")?.to_string(), h["body"].as_str().ok_or("ERROR: head without body")?.to_string());
        if body != body_of(size, &root) { return Err("ERROR: the database body is not the C2SP body this signer knows".into()); }
        if let Some((nz, nr)) = &newest {
            if size < *nz { return Err(format!("TAMPER: the ledger has {size} lines but a checkpoint for {nz} was already signed")); }
            if size == *nz && root != *nr { return Err(format!("TAMPER: the ledger line {size} has another root than the signed checkpoint")); }
        }
        // every put adds ONE ledger line of its own (kind ckpt.recorded): a ledger that is only that one line longer than the newest signed checkpoint has nothing new to sign, else the timer would chase its own tail forever
        // a torn newest note with no full copy: its signed row stays in the database and a NEWER checkpoint is signed now, so the folders again end at a full signed note
        let after_torn = lost.iter().max().map_or(false, |t| size > *t && newest.as_ref().map_or(true, |n| n.0 < size));
        if newest.as_ref().map_or(true, |n| size > n.0 + 1) || after_torn {
            let sig: [u8; 64] = sign::unhex(&s.sign_raw(body.as_bytes())).and_then(|b| <[u8; 64]>::try_from(b).ok()).ok_or("ERROR: signer")?;
            let word: String = c.query_one("select desk.ledger_checkpoint_put($1, $2, $3)", &[&size, &s.kid(), &sig.to_vec()]).await.map_err(|e| format!("ERROR: database: {e}"))?.get(0);
            if word != "recorded" && word != "already" { return Err(format!("ERROR: the database refused the checkpoint: {word}")); }
            let text = build_note(&body, &sig, &pk);
            verify_note(&text, &pk).map_err(|e| format!("ERROR: own note does not verify: {e}"))?;
            for d in dirs { write_new(&d.join(note_name(size)), &text)?; }
            new = 1; last = size;
        }
    }
    // 4) tell the database which checkpoints a folder OTHER than the local one holds, only after a byte-equal read-back
    let mut witnessed = 0usize;
    if dirs.len() > 1 {
        let ids = rows(c, "select checkpoint_id::text || '|' || tree_size::text from desk.ledger_checkpoint_verify(20)").await?;
        for r in ids {
            let (id, z) = r.split_once('|').and_then(|(a, b)| Some((a.parse::<i64>().ok()?, b.parse::<i64>().ok()?))).ok_or("ERROR: verify row")?;
            let local = std::fs::read_to_string(dirs[0].join(note_name(z))).ok();
            for d in &dirs[1..] {
                let back = std::fs::read_to_string(d.join(note_name(z))).ok();
                if local.is_some() && back == local {
                    let w: String = c.query_one("select desk.ledger_checkpoint_witnessed($1, 'storage_box', $2)", &[&id, &Option::<Vec<u8>>::None]).await.map_err(|e| format!("ERROR: database: {e}"))?.get(0);
                    if w == "recorded" { witnessed += 1; }
                }
            }
        }
    }
    let files = all[0].len() + usize::from(new == 1);
    Ok(Summary { files, new, last, copied: copied + restored, witnessed })
}

/// `anexomail-desk ledger-export <local dir> [<box dir>]`: exit 0 ok, 3 tamper, 4 error.
pub async fn cmd_export(dirs: &[String]) -> i32 {
    crate::signed::init();
    let Some(s) = crate::signed::signer() else { println!("LEDGER EXPORT FAIL: ERROR: signing key missing"); return 4 };
    let c = match crate::door::connect().await { Ok(c) => c, Err(e) => { println!("LEDGER EXPORT FAIL: ERROR: database: {e}"); return 4 } };
    let paths: Vec<PathBuf> = dirs.iter().map(PathBuf::from).collect();
    match run(&c, s, &paths).await {
        Ok(r) => { println!("LEDGER EXPORT OK: {} notes in {}, {} new, {} copied between folders, {} newly witnessed, last checkpoint {} (kid {})", r.files, dirs[0], r.new, r.copied, r.witnessed, r.last, s.kid()); 0 }
        Err(e) if e.starts_with("TAMPER") => { println!("LEDGER EXPORT FAIL: {e}"); 3 }
        Err(e) => { println!("LEDGER EXPORT FAIL: {e}"); 4 }
    }
}
/// `anexomail-desk ledger-verify <dir> [pubkey-hex]`: no database; without a key argument the folder's own desk-ledger.pub is used (trust on first use; give the key to be sure).
pub fn cmd_verify(dir: &str, pubhex: Option<&str>) -> i32 {
    let key = match pubhex.map(str::to_string).or_else(|| std::fs::read_to_string(Path::new(dir).join(PUB_FILE)).ok()) { Some(k) => k, None => { println!("LEDGER FILES FAIL: no public key (give it, or the folder needs {PUB_FILE})"); return 3 } };
    let pk = match pub_of(&key) { Ok(p) => p, Err(e) => { println!("LEDGER FILES FAIL: {e}"); return 3 } };
    match scan(Path::new(dir), &pk) {
        Ok(v) if v.is_empty() => { println!("LEDGER FILES: no checkpoint notes in {dir} yet"); 0 }
        Ok(v) => { println!("LEDGER FILES OK: {} signed notes, every signature and key id valid, sizes only grow, newest covers {} ledger lines", v.len(), v.last().map_or(0, |n| n.0.size)); 0 }
        Err(e) => { println!("LEDGER FILES FAIL: {e}"); 3 }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const SEED: &str = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
    fn signer() -> sign::Signer { sign::Signer::from_seed_hex(SEED).unwrap() }
    fn pk(s: &sign::Signer) -> [u8; 32] { pub_of(&s.public_hex()).unwrap() }
    fn root(n: i64) -> String { STANDARD.encode(Sha256::digest(format!("root{n}").as_bytes())) }
    fn note(s: &sign::Signer, n: i64) -> String { let b = body_of(n, &root(n)); let sig: [u8; 64] = sign::unhex(&s.sign_raw(b.as_bytes())).unwrap().try_into().unwrap(); build_note(&b, &sig, &pk(s)) }
    fn tmp(tag: &str) -> PathBuf { let p = std::env::temp_dir().join(format!("desk-ledger-{tag}-{}-{}", std::process::id(), std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos())); std::fs::create_dir_all(&p).unwrap(); p }
    #[test] fn the_note_has_the_c2sp_shape_and_verifies() {
        let s = signer(); let t = note(&s, 7);
        assert!(t.starts_with(&format!("{ORIGIN}\n7\n{}\n\n\u{2014} {ORIGIN} ", root(7)))); assert!(t.ends_with('\n'));
        let n = verify_note(&t, &pk(&s)).unwrap(); assert_eq!(n.size, 7); assert_eq!(n.root_b64, root(7)); assert_eq!(n.body, body_of(7, &root(7)));
    }
    #[test] fn key_id_is_the_first_four_bytes_of_sha256_name_lf_type_key() {
        let k = [7u8; 32]; let mut m = ORIGIN.as_bytes().to_vec(); m.push(0x0A); m.push(0x01); m.extend_from_slice(&k);
        assert_eq!(note_key_id(&k).to_vec(), Sha256::digest(&m)[..4].to_vec());
    }
    #[test] fn every_tamper_is_refused() {
        let s = signer(); let t = note(&s, 3); let k = pk(&s);
        assert!(verify_note(&t.replace("\n3\n", "\n4\n"), &k).is_err());                        // changed size
        assert!(verify_note(&t.replace(&root(3), &root(4)), &k).is_err());                     // changed root
        let other = sign::Signer::from_seed_hex(&"07".repeat(32)).unwrap(); assert!(verify_note(&t, &pk(&other)).is_err());   // another key
        assert!(verify_note(&note(&other, 3), &k).is_err());                                    // signed by another key
        assert!(verify_note(&t.replacen('\n', "\r\n", 1), &k).is_err());                        // control character
        assert!(verify_note(&format!("{t}\u{2014} {ORIGIN} AAAA\n"), &k).is_err());             // a second signature line
        assert!(verify_note(&t.replace("\n\n\u{2014} ", "\n\u{2014} "), &k).is_err());          // no blank line
        assert!(verify_note(&t.replace(ORIGIN, "example.com/x"), &k).is_err());                 // another origin
        assert!(verify_note(&t.replace("\n3\n", "\n03\n"), &k).is_err());                       // leading zero
        assert!(verify_note(&t.trim_end().to_string(), &k).is_err());                           // no final newline
        let mut parts: Vec<String> = t.trim_end().rsplitn(2, ' ').map(str::to_string).collect(); let b = parts.remove(0); let nb = if b.ends_with('=') { b.trim_end_matches('=').to_string() } else { format!("{b}=") };
        assert!(verify_note(&format!("{} {nb}\n", parts[0]), &k).is_err());                      // non-canonical base64
        assert!(verify_note("", &k).is_err()); assert!(verify_note("nope", &k).is_err());
    }
    #[test] fn folder_scan_accepts_a_chain_and_names_the_broken_file() {
        let s = signer(); let d = tmp("scan"); let k = pk(&s);
        for n in [5, 9, 12] { std::fs::write(d.join(note_name(n)), note(&s, n)).unwrap(); }
        assert_eq!(scan(&d, &k).unwrap().len(), 3); assert_eq!(cmd_verify(d.to_str().unwrap(), Some(&s.public_hex())), 0);
        let p = d.join(note_name(9)); let t = std::fs::read_to_string(&p).unwrap(); std::fs::write(&p, t.replace(&root(9), &root(5))).unwrap();
        assert!(scan(&d, &k).unwrap_err().contains("ledger-000000000009.note")); assert_eq!(cmd_verify(d.to_str().unwrap(), Some(&s.public_hex())), 3);
        std::fs::write(&p, &t).unwrap(); std::fs::write(d.join(note_name(10)), note(&s, 9)).unwrap();                  // a note filed under another size
        assert!(scan(&d, &k).is_err()); std::fs::remove_dir_all(&d).ok();
    }
    #[test] fn verify_without_a_key_needs_the_key_file_and_a_wrong_key_fails() {
        let s = signer(); let d = tmp("key"); std::fs::write(d.join(note_name(2)), note(&s, 2)).unwrap();
        assert_eq!(cmd_verify(d.to_str().unwrap(), None), 3);
        std::fs::write(d.join(PUB_FILE), format!("{}\n", s.public_hex())).unwrap(); assert_eq!(cmd_verify(d.to_str().unwrap(), None), 0);
        assert_eq!(cmd_verify(d.to_str().unwrap(), Some(&"11".repeat(32))), 3); assert_eq!(cmd_verify(d.to_str().unwrap(), Some("zz")), 3);
        std::fs::remove_dir_all(&d).ok();
    }
    #[test] fn the_pub_file_is_written_once_and_another_key_is_tamper() {
        let d = tmp("pub"); ensure_pub(&d, &"ab".repeat(32)).unwrap(); ensure_pub(&d, &"ab".repeat(32)).unwrap();
        assert!(ensure_pub(&d, &"cd".repeat(32)).unwrap_err().starts_with("TAMPER")); std::fs::remove_dir_all(&d).ok();
    }
    #[test] fn a_note_is_never_overwritten() {
        let d = tmp("new"); let p = d.join(note_name(1)); write_new(&p, "a").unwrap(); assert!(write_new(&p, "b").is_err()); assert_eq!(std::fs::read_to_string(&p).unwrap(), "a"); std::fs::remove_dir_all(&d).ok();
    }
    #[test] fn a_note_cut_off_half_way_is_torn_and_real_damage_is_not() {
        let s = signer(); let t = note(&s, 54670);
        for k in 0..t.len() - 1 { if t.is_char_boundary(k) { assert!(is_torn(&t[..k], 54670), "cut at {k} must read as torn"); } }
        assert!(!is_torn(&t[..t.len() - 1], 54670), "a whole signature line without its newline is checked by its signature, not by shape");
        let a = tmp("torne"); std::fs::write(a.join(note_name(54670)), &t[..t.len() - 1]).unwrap();
        assert_eq!(repair_torn(&[a.clone()], &pk(&s), &[54670]).unwrap(), (vec![], 1)); assert_eq!(std::fs::read_to_string(a.join(note_name(54670))).unwrap(), t); std::fs::remove_dir_all(&a).ok();
        assert!(!is_torn(&t, 54670), "a whole note is never torn");
        assert!(!is_torn(&t.replace("\n54670\n", "\n54671\n"), 54670)); assert!(!is_torn(&t[..40].replace("54670", "54671"), 54670));
        assert!(!is_torn("hello", 54670)); assert!(!is_torn(&format!("{}X", &t[..t.len() - 1]), 54670));
        let other = sign::Signer::from_seed_hex(&"07".repeat(32)).unwrap(); assert!(!is_torn(&note(&other, 54670), 54670), "a whole note of another key is TAMPER, not torn");
    }
    #[test] fn a_torn_note_is_set_aside_and_restored_from_the_full_copy() {
        let s = signer(); let k = pk(&s); let (a, b) = (tmp("torna"), tmp("tornb")); let dirs = vec![a.clone(), b.clone()];
        let full = note(&s, 9); std::fs::write(b.join(note_name(9)), &full).unwrap(); std::fs::write(a.join(note_name(9)), &full[..17]).unwrap();
        assert!(scan(&a, &k).unwrap_err().contains("no signature line"));
        let (lost, fixed) = repair_torn(&dirs, &k, &[9]).unwrap(); assert_eq!((lost.len(), fixed), (0, 1));
        assert_eq!(std::fs::read_to_string(a.join(note_name(9))).unwrap(), full); assert_eq!(scan(&a, &k).unwrap().len(), 1);
        assert_eq!(std::fs::read_dir(&a).unwrap().filter(|e| e.as_ref().unwrap().file_name().to_string_lossy().contains(".torn-")).count(), 1, "the cut file is kept as evidence");
        std::fs::remove_dir_all(&a).ok(); std::fs::remove_dir_all(&b).ok();
    }
    #[test] fn a_torn_note_with_no_copy_is_set_aside_only_when_the_database_holds_its_checkpoint() {
        let s = signer(); let k = pk(&s); let a = tmp("tornc"); let dirs = vec![a.clone()];
        std::fs::write(a.join(note_name(5)), note(&s, 5)).unwrap(); std::fs::write(a.join(note_name(7)), "").unwrap();
        let (lost, _) = repair_torn(&dirs, &k, &[5]).unwrap(); assert!(lost.is_empty()); assert!(a.join(note_name(7)).exists(), "no database row: not touched, the scan says TAMPER");
        let (lost, fixed) = repair_torn(&dirs, &k, &[5, 7]).unwrap(); assert_eq!((lost, fixed), (vec![7], 0)); assert!(!a.join(note_name(7)).exists());
        assert_eq!(scan(&a, &k).unwrap().len(), 1);
        let t = note(&s, 5); std::fs::write(a.join(note_name(5)), t.replace(&root(5), &root(6))).unwrap();
        let _ = repair_torn(&dirs, &k, &[5]).unwrap(); assert!(scan(&a, &k).is_err(), "a changed root is TAMPER and is never set aside");
        std::fs::remove_dir_all(&a).ok();
    }
    #[test] fn a_write_cut_inside_the_dash_is_torn_but_other_broken_bytes_are_not() {
        let s = signer(); let k = pk(&s); let a = tmp("tornd"); let dirs = vec![a.clone()]; let t = note(&s, 4); let cut = t.find('\u{2014}').unwrap() + 1;
        std::fs::write(a.join(note_name(4)), &t.as_bytes()[..cut]).unwrap(); let (lost, _) = repair_torn(&dirs, &k, &[4]).unwrap(); assert_eq!(lost, vec![4]);
        let mut bad = t.as_bytes().to_vec(); bad[3] = 0xff; std::fs::write(a.join(note_name(4)), &bad).unwrap(); let (lost, _) = repair_torn(&dirs, &k, &[4]).unwrap(); assert!(lost.is_empty()); assert!(a.join(note_name(4)).exists());
        std::fs::remove_dir_all(&a).ok();
    }
    #[test] fn write_new_leaves_no_temporary_file_and_never_overwrites() {
        let d = tmp("atomic"); let p = d.join(note_name(3)); write_new(&p, "x").unwrap(); assert!(write_new(&p, "y").is_err());
        assert_eq!(std::fs::read_to_string(&p).unwrap(), "x"); assert_eq!(std::fs::read_dir(&d).unwrap().count(), 1); std::fs::remove_dir_all(&d).ok();
    }
    #[test] fn a_checkpoint_body_can_never_pass_for_a_rule_52_message() {
        let b = body_of(4, &root(4)); assert!(b.starts_with(ORIGIN)); assert!(!b.starts_with("anexo-desk-")); assert!(!b.contains('|'));
    }
    // ---- real PostgreSQL (scratch db with AD1..AD35): sign, repeat, tamper ----
    async fn pg() -> Option<tokio_postgres::Client> {
        let url = std::env::var("DESK_TEST_ADMIN_URL").ok()?;
        let (c, conn) = tokio_postgres::connect(&url, tokio_postgres::NoTls).await.expect("DESK_TEST_ADMIN_URL is set but the connection failed"); tokio::spawn(conn); Some(c)
    }
    #[tokio::test] async fn export_on_real_postgres_signs_once_writes_both_folders_and_catches_tamper() {
        let Some(c) = pg().await else { eprintln!("ledger_cp: no DESK_TEST_ADMIN_URL, real-PostgreSQL test skipped"); return };
        if rows(&c, "select count(*)::text from desk.fadm_ledger").await.unwrap()[0] == "0" { eprintln!("no ledger lines in the scratch db: skipped"); return; }
        let s = signer(); let (a, b) = (tmp("pga"), tmp("pgb")); let dirs = vec![a.clone(), b.clone()];
        let r1 = run(&c, &s, &dirs).await.unwrap(); assert_eq!(r1.new, 1, "{r1:?}");
        assert_eq!(scan(&a, &pk(&s)).unwrap().len(), 1); assert_eq!(std::fs::read(a.join(note_name(r1.last))).unwrap(), std::fs::read(b.join(note_name(r1.last))).unwrap());
        let r2 = run(&c, &s, &dirs).await.unwrap(); assert_eq!(r2.new, 0, "a second run writes nothing (its own ckpt line is not new history)"); let r2b = run(&c, &s, &dirs).await.unwrap(); assert_eq!(r2b.new, 0);
        std::fs::remove_file(b.join(note_name(r1.last))).unwrap(); let r3 = run(&c, &s, &dirs).await.unwrap(); assert_eq!(r3.copied, 1, "a missing note is copied back");
        let other = sign::Signer::from_seed_hex(&"09".repeat(32)).unwrap(); assert!(run(&c, &other, &dirs).await.unwrap_err().starts_with("TAMPER"));
        let p = a.join(note_name(r1.last)); let t = std::fs::read_to_string(&p).unwrap(); let real = verify_note(&t, &pk(&s)).unwrap().root_b64; std::fs::write(&p, t.replace(&real, &root(2))).unwrap();
        assert!(run(&c, &s, &dirs).await.unwrap_err().starts_with("TAMPER")); std::fs::remove_dir_all(&a).ok(); std::fs::remove_dir_all(&b).ok();
    }
}
