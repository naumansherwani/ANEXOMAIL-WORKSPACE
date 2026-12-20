// ============================================================================
// ANEXOMAIL POLAR ENGINE: P4 JOURNAL (row 11, phase P8 AW-BILL, sub-phase P4)
// His word (20 Dec 2026): the existing engine is never touched, only advance extended;
// the engine keeps working while Supabase sleeps; every entitlement change is sealed.
//
// What this file does (new file only, no line of main.rs or pcp.rs changed):
//   1. ONE append-only journal file on the engine's own disk (wal/journal/journal.ndjson):
//      every line = one canonical record, chained by SHA-256 AND SHA-512 to the line before,
//      written with fsync. A changed, removed or swapped line breaks the chain (verify()).
//   2. HYBRID SEAL: an entitlement record (intent, product, effective time, event ref) is
//      signed with Ed25519 AND ML-DSA-65 (FIPS 204, hedged) before it is written.
//   3. HEADS: off the answer path the engine signs its local head (size, SHA-256, SHA-512)
//      and the database head of the E250 chain (billing_paid_head_due250 ->
//      billing_paid_head_store250), each with both signatures; it verifies its own
//      signature again before anything is stored.
//   4. The signature shape is the awam statement shape v1.kid.ts.ed.pq (same domain and
//      context as answer@1), so the Rust WASM kernel in the browser checks it with the
//      engine's public keys (GET /keys/activation). No outside company, no secret printed.
// Keys: two 32-byte seeds made once from /dev/urandom (files mode 600, folder 700),
// never in the repo, never in a log. A broken seed = signing off (records still chained).
// BACKUP: every line goes to two files; a damaged journal never stops the engine (see Journal::open).
// ============================================================================
use ed25519_dalek::{Signer as _, SigningKey};
use fips204::ml_dsa_65 as m;
use fips204::traits::{KeyGen, SerDes, Signer as _};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::io::{BufRead, Read, Write};
use std::path::{Path, PathBuf};
use std::sync::Mutex;

/// Same domain and FIPS 204 context as the awam answer statements (answer@1 in the kernel).
pub const DOMAIN: &str = "anexo-awam-answer-v1";
pub const PQ_CTX: &[u8] = b"anexo-awam-answer-v1";
pub const LINE_DOMAIN: &str = "anexo-polar-journal-v1";
pub const SEAL_PATH: &str = "/polar/entitlement";
pub const HEAD_PATH: &str = "/polar/journal-head";
pub const DB_HEAD_PATH: &str = "/polar/billing-head";
const GENESIS: &str = "0";

pub fn hex(b: &[u8]) -> String {
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push_str(&format!("{x:02x}"));
    }
    s
}

pub fn b64url(b: &[u8]) -> String {
    const A: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
    let mut out = String::with_capacity(b.len() * 4 / 3 + 4);
    for c in b.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        out.push(A[(n >> 18) as usize & 63] as char);
        out.push(A[(n >> 12) as usize & 63] as char);
        if c.len() > 1 {
            out.push(A[(n >> 6) as usize & 63] as char);
        }
        if c.len() > 2 {
            out.push(A[n as usize & 63] as char);
        }
    }
    out
}

fn b64url_decode(s: &str) -> Option<Vec<u8>> {
    let v = |c: u8| -> Option<u32> {
        Some(match c {
            b'A'..=b'Z' => c - b'A',
            b'a'..=b'z' => c - b'a' + 26,
            b'0'..=b'9' => c - b'0' + 52,
            b'-' => 62,
            b'_' => 63,
            _ => return None,
        } as u32)
    };
    let b = s.as_bytes();
    if b.len() % 4 == 1 {
        return None;
    }
    let mut out = Vec::with_capacity(b.len() * 3 / 4);
    for c in b.chunks(4) {
        let mut n = 0u32;
        for (i, &x) in c.iter().enumerate() {
            n |= v(x)? << (18 - 6 * i);
        }
        out.push((n >> 16) as u8);
        if c.len() > 2 {
            out.push((n >> 8) as u8);
        }
        if c.len() > 3 {
            out.push(n as u8);
        }
    }
    Some(out)
}

pub fn sha256_hex(b: &[u8]) -> String {
    hex(&Sha256::digest(b))
}
pub fn sha512_hex(b: &[u8]) -> String {
    hex(&Sha512::digest(b))
}

/// The exact text both signatures cover (awam statement shape).
pub fn statement_message(path: &str, nonce: &str, ts: i64, body: &[u8]) -> String {
    format!("{DOMAIN}\nSTATEMENT\n{path}\n{nonce}\n{ts}\n{}", sha256_hex(body))
}

pub fn valid_nonce(n: &str) -> bool {
    n.len() == 32 && n.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

// ---------------------------------------------------------------------------
// KEYS
// ---------------------------------------------------------------------------
pub struct Keys {
    ed: SigningKey,
    pub ed_pub: [u8; 32],
    pq: m::PrivateKey,
    pub pq_pub: [u8; m::PK_LEN],
    pub kid: String,
}

pub fn kid_of(ed_pub: &[u8], pq_pub: &[u8]) -> String {
    let mut h = Sha256::new();
    h.update(ed_pub);
    h.update(pq_pub);
    hex(&h.finalize()[..8])
}

pub fn keys_from_seeds(ed_seed: &[u8; 32], pq_seed: &[u8; 32]) -> Keys {
    let ed = SigningKey::from_bytes(ed_seed);
    let ed_pub = ed.verifying_key().to_bytes();
    let (pk, pq) = m::KG::keygen_from_seed(pq_seed);
    let pq_pub = pk.into_bytes();
    let kid = kid_of(&ed_pub, &pq_pub);
    Keys { ed, ed_pub, pq, pq_pub, kid }
}

/// 64 hex characters; a missing file is made once from /dev/urandom with mode 600. Any problem = None.
fn seed_from(path: &Path) -> Option<[u8; 32]> {
    if let Ok(txt) = std::fs::read_to_string(path) {
        let t = txt.trim();
        // An EMPTY seed file can only be left by a write that failed while it was being made
        // (a full disk): no key was ever derived from it, so nothing was ever signed with it.
        // It is kept beside as <name>.broken.<time> (never deleted) and a fresh seed is made.
        // A non-empty damaged seed is still refused: it may be a real key that was harmed.
        if t.is_empty() {
            let ts = std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .map(|d| d.as_secs())
                .unwrap_or(0);
            let aside = path.with_extension(format!("seed.broken.{ts}"));
            std::fs::rename(path, &aside).ok()?;
            return seed_from(path);
        }
        if t.len() != 64 || !t.bytes().all(|b| b.is_ascii_hexdigit()) {
            return None;
        }
        let mut out = [0u8; 32];
        for (i, o) in out.iter_mut().enumerate() {
            *o = u8::from_str_radix(&t[i * 2..i * 2 + 2], 16).ok()?;
        }
        return Some(out);
    }
    let mut out = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut out).ok()?;
    use std::os::unix::fs::OpenOptionsExt;
    let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(path).ok()?;
    f.write_all(format!("{}\n", hex(&out)).as_bytes()).ok()?;
    f.sync_all().ok()?;
    Some(out)
}

pub fn load_keys(dir: &Path) -> Option<Keys> {
    use std::os::unix::fs::PermissionsExt;
    std::fs::create_dir_all(dir).ok()?;
    let _ = std::fs::set_permissions(dir, std::fs::Permissions::from_mode(0o700));
    let ed = seed_from(&dir.join("ed.seed"))?;
    let pq = seed_from(&dir.join("pq.seed"))?;
    Some(keys_from_seeds(&ed, &pq))
}

impl Keys {
    /// Both signatures (Ed25519 AND ML-DSA-65 hedged), shape v1.kid.ts.ed.pq. None = refuse, never half a seal.
    pub fn sign(&self, path: &str, nonce: &str, ts: i64, body: &[u8]) -> Option<String> {
        if !valid_nonce(nonce) {
            return None;
        }
        let msg = statement_message(path, nonce, ts, body);
        let ed_sig = self.ed.sign(msg.as_bytes()).to_bytes();
        let pq_sig: [u8; m::SIG_LEN] = self.pq.try_sign(msg.as_bytes(), PQ_CTX).ok()?;
        let sig = format!("v1.{}.{ts}.{}.{}", self.kid, b64url(&ed_sig), b64url(&pq_sig));
        // our own signature is checked again before anyone sees it
        if verify(&self.ed_pub, &self.pq_pub, &sig, path, nonce, body) { Some(sig) } else { None }
    }

    pub fn public_page(&self) -> Value {
        json!({
            "alg": "ed25519+ml-dsa-65",
            "kid": self.kid,
            "ed25519": b64url(&self.ed_pub),
            "ml_dsa_65": b64url(&self.pq_pub),
            "ctx": DOMAIN,
            "shape": "v1.kid.ts.ed.pq",
            "paths": [SEAL_PATH, HEAD_PATH, DB_HEAD_PATH],
        })
    }
}

/// Checks a statement with the given public keys: key id, Ed25519 strict AND ML-DSA-65. Both or nothing.
pub fn verify(ed_pub: &[u8; 32], pq_pub: &[u8; m::PK_LEN], sig: &str, path: &str, nonce: &str, body: &[u8]) -> bool {
    use ed25519_dalek::{Signature, VerifyingKey};
    use fips204::traits::Verifier;
    let p: Vec<&str> = sig.split('.').collect();
    if p.len() != 5 || p[0] != "v1" || p[1] != kid_of(ed_pub, pq_pub) {
        return false;
    }
    let Ok(ts) = p[2].parse::<i64>() else { return false };
    let (Some(ed), Some(pq)) = (b64url_decode(p[3]), b64url_decode(p[4])) else { return false };
    let msg = statement_message(path, nonce, ts, body);
    let ed_ok = <[u8; 64]>::try_from(ed.as_slice()).ok().is_some_and(|s| {
        VerifyingKey::from_bytes(ed_pub).is_ok_and(|vk| vk.verify_strict(msg.as_bytes(), &Signature::from_bytes(&s)).is_ok())
    });
    let pq_ok = <[u8; m::SIG_LEN]>::try_from(pq.as_slice())
        .ok()
        .is_some_and(|s| m::PublicKey::try_from_bytes(*pq_pub).is_ok_and(|pk| pk.verify(msg.as_bytes(), &s, PQ_CTX)));
    ed_ok && pq_ok
}

// ---------------------------------------------------------------------------
// THE JOURNAL
// ---------------------------------------------------------------------------
#[derive(Clone, Debug, PartialEq)]
pub struct Head {
    pub seq: u64,
    pub h256: String,
    pub h512: String,
}

pub struct Journal {
    path: PathBuf,
    mirror: PathBuf,
    pub recovery: Recovery,
    heads_path: PathBuf,
    head: Mutex<Head>,
    pub keys: Option<Keys>,
    signed_seq: Mutex<u64>,
}

/// The canonical text one line's hashes cover. serde_json writes object keys sorted, so the
/// same record always gives the same text.
pub fn line_text(seq: u64, at: i64, kind: &str, rec: &Value, p256: &str, p512: &str) -> String {
    format!("{LINE_DOMAIN}\n{seq}\n{at}\n{kind}\n{}\n{p256}\n{p512}", serde_json::to_string(rec).unwrap_or_default())
}

pub fn line_hashes(text: &str) -> (String, String) {
    (sha256_hex(text.as_bytes()), sha512_hex(text.as_bytes()))
}

#[derive(Debug, PartialEq)]
pub enum Broken {
    Unreadable(u64),
    Order(u64),
    Link(u64),
    Sha256(u64),
    Sha512(u64),
}

/// Walks the whole file: order, link to the line before, both hashes. Ok(head) or the first broken line.
pub fn verify_file(path: &Path) -> Result<Head, Broken> {
    let mut head = Head { seq: 0, h256: GENESIS.into(), h512: GENESIS.into() };
    let Ok(f) = std::fs::File::open(path) else { return Ok(head) };
    for (i, line) in std::io::BufReader::new(f).lines().enumerate() {
        let n = i as u64 + 1;
        let Ok(line) = line else { return Err(Broken::Unreadable(n)) };
        let Ok(v) = serde_json::from_str::<Value>(&line) else { return Err(Broken::Unreadable(n)) };
        let seq = v["seq"].as_u64().unwrap_or(0);
        if seq != head.seq + 1 {
            return Err(Broken::Order(n));
        }
        let (p256, p512) = (v["p256"].as_str().unwrap_or(""), v["p512"].as_str().unwrap_or(""));
        if p256 != head.h256 || p512 != head.h512 {
            return Err(Broken::Link(n));
        }
        let text = line_text(seq, v["at"].as_i64().unwrap_or(0), v["kind"].as_str().unwrap_or(""), &v["rec"], p256, p512);
        let (h256, h512) = line_hashes(&text);
        if v["h256"].as_str() != Some(h256.as_str()) {
            return Err(Broken::Sha256(n));
        }
        if v["h512"].as_str() != Some(h512.as_str()) {
            return Err(Broken::Sha512(n));
        }
        head = Head { seq, h256, h512 };
    }
    Ok(head)
}

/// What open() had to do so the engine keeps running (never a silent repair: it is written as the first new line).
#[derive(Debug, Clone, PartialEq)]
pub enum Recovery {
    Clean,
    /// the primary file was damaged; the mirror copy was whole and took its place (damaged file kept as evidence)
    FromMirror { kept: String, broken: String },
    /// the mirror was damaged (or missing); it was rebuilt from the whole primary
    MirrorRebuilt,
    /// both copies damaged: both kept as evidence, a new segment starts and names them by SHA-256
    NewSegment { kept: Vec<String>, broken: String },
}

fn quarantine(path: &Path, stamp: i64) -> Option<String> {
    if !path.exists() {
        return None;
    }
    let name = format!("{}.broken.{stamp}", path.file_name()?.to_string_lossy());
    let to = path.with_file_name(&name);
    std::fs::rename(path, &to).ok()?;
    Some(name)
}

fn file_sha256(path: &Path) -> String {
    std::fs::read(path).map(|b| sha256_hex(&b)).unwrap_or_default()
}

impl Journal {
    /// Opens (or starts) the journal. THE ENGINE NEVER STOPS ON A DAMAGED JOURNAL (his 20 Dec 2026 04:59 word):
    /// every line is written to TWO files (primary and mirror, both fsync). If one is damaged the whole one
    /// takes over; if both are damaged both are kept as evidence (never deleted), a new segment starts and its
    /// first line names the damaged files by SHA-256. Every recovery is itself a journal line.
    pub fn open(dir: &Path, key_dir: &Path) -> Result<Journal, String> {
        std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
        let path = dir.join("journal.ndjson");
        let mirror = dir.join("journal.mirror.ndjson");
        let stamp = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0);
        let (a, b) = (verify_file(&path), verify_file(&mirror));
        let (head, recovery) = match (a, b) {
            (Ok(ha), Ok(hb)) if ha == hb => (ha, Recovery::Clean),
            // both whole but one is behind (a crash between the two writes): the longer one is the truth
            (Ok(ha), Ok(hb)) => {
                if ha.seq >= hb.seq {
                    std::fs::copy(&path, &mirror).map_err(|e| e.to_string())?;
                    (ha, Recovery::MirrorRebuilt)
                } else {
                    let kept = quarantine(&path, stamp).unwrap_or_default();
                    std::fs::copy(&mirror, &path).map_err(|e| e.to_string())?;
                    (hb, Recovery::FromMirror { kept, broken: "behind the mirror".into() })
                }
            }
            (Ok(ha), Err(_)) => {
                let _ = quarantine(&mirror, stamp);
                std::fs::copy(&path, &mirror).map_err(|e| e.to_string())?;
                (ha, Recovery::MirrorRebuilt)
            }
            (Err(e), Ok(hb)) => {
                let kept = quarantine(&path, stamp).unwrap_or_default();
                std::fs::copy(&mirror, &path).map_err(|e| e.to_string())?;
                (hb, Recovery::FromMirror { kept, broken: format!("{e:?}") })
            }
            (Err(e), Err(_)) => {
                let (s1, s2) = (file_sha256(&path), file_sha256(&mirror));
                let mut kept = Vec::new();
                if let Some(n) = quarantine(&path, stamp) {
                    kept.push(format!("{n} sha256 {s1}"));
                }
                if let Some(n) = quarantine(&mirror, stamp) {
                    kept.push(format!("{n} sha256 {s2}"));
                }
                (Head { seq: 0, h256: GENESIS.into(), h512: GENESIS.into() }, Recovery::NewSegment { kept, broken: format!("{e:?}") })
            }
        };
        let keys = load_keys(key_dir);
        let j = Journal { path, mirror, heads_path: dir.join("heads.ndjson"), signed_seq: Mutex::new(0), head: Mutex::new(head), keys, recovery: recovery.clone() };
        match &recovery {
            Recovery::Clean => {}
            Recovery::MirrorRebuilt => {
                j.append(stamp, "journal_recovered", json!({"how": "mirror rebuilt from the whole primary"}), false)?;
            }
            Recovery::FromMirror { kept, broken } => {
                j.append(stamp, "journal_recovered", json!({"how": "primary replaced by the whole mirror", "kept": kept, "broken": broken}), true)?;
            }
            Recovery::NewSegment { kept, broken } => {
                j.append(stamp, "journal_new_segment", json!({"how": "both copies damaged, kept as evidence", "kept": kept, "broken": broken}), true)?;
            }
        }
        Ok(j)
    }

    pub fn head(&self) -> Head {
        self.head.lock().map(|h| h.clone()).unwrap_or(Head { seq: 0, h256: GENESIS.into(), h512: GENESIS.into() })
    }

    /// Appends one record (fsync). `seal` = sign this record with both keys (entitlement records).
    pub fn append(&self, at: i64, kind: &str, rec: Value, seal: bool) -> Result<Head, String> {
        let mut g = self.head.lock().map_err(|_| "journal lock".to_string())?;
        let seq = g.seq + 1;
        let text = line_text(seq, at, kind, &rec, &g.h256, &g.h512);
        let (h256, h512) = line_hashes(&text);
        let mut line = json!({"seq": seq, "at": at, "kind": kind, "rec": rec, "p256": g.h256, "p512": g.h512, "h256": h256, "h512": h512});
        if seal {
            // the seal covers the canonical record text; nonce = first 32 hex of the line hash
            let sig = self.keys.as_ref().and_then(|k| k.sign(SEAL_PATH, &h256[..32], at / 1000, text.as_bytes()));
            line["seal"] = match sig {
                Some(s) => Value::String(s),
                None => Value::Null,
            };
        }
        // two copies, each with fsync; the primary decides, a mirror fault is repaired at the next open
        let bytes = format!("{line}\n");
        let mut f = std::fs::OpenOptions::new().create(true).append(true).open(&self.path).map_err(|e| e.to_string())?;
        f.write_all(bytes.as_bytes()).map_err(|e| e.to_string())?;
        f.sync_all().map_err(|e| e.to_string())?;
        if let Ok(mut m) = std::fs::OpenOptions::new().create(true).append(true).open(&self.mirror) {
            let _ = m.write_all(bytes.as_bytes());
            let _ = m.sync_all();
        }
        *g = Head { seq, h256, h512 };
        Ok(g.clone())
    }

    /// Signs the local head when it grew (off the answer path). Returns the signed size.
    pub fn sign_local_head(&self, now_s: i64) -> Option<u64> {
        let h = self.head();
        let mut done = self.signed_seq.lock().ok()?;
        if h.seq == 0 || h.seq <= *done {
            return None;
        }
        let body = format!("{}\n{}\n{}", h.seq, h.h256, h.h512);
        let sig = self.keys.as_ref()?.sign(HEAD_PATH, &h.h256[..32], now_s, body.as_bytes())?;
        let line = json!({"seq": h.seq, "h256": h.h256, "h512": h.h512, "sig": sig, "at": now_s});
        let mut f = std::fs::OpenOptions::new().create(true).append(true).open(&self.heads_path).ok()?;
        f.write_all(format!("{line}\n").as_bytes()).ok()?;
        f.sync_all().ok()?;
        *done = h.seq;
        Some(h.seq)
    }

    /// The database head text the engine signs for E250 (size, root, SHA-512 of the last line).
    pub fn sign_db_head(&self, tree_size: i64, root: &str, last512: &str, now_s: i64) -> Option<String> {
        if tree_size < 1 || root.len() != 64 || last512.len() != 128 {
            return None;
        }
        let body = format!("{tree_size}\n{root}\n{last512}");
        self.keys.as_ref()?.sign(DB_HEAD_PATH, &root[..32], now_s, body.as_bytes())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tmp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("anexo-journal-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        d
    }

    #[test]
    fn base64url_round_trip() {
        for n in 0..70usize {
            let b: Vec<u8> = (0..n as u8).map(|x| x.wrapping_mul(37)).collect();
            assert_eq!(b64url_decode(&b64url(&b)).unwrap(), b);
        }
    }

    #[test]
    fn both_signatures_or_nothing() {
        let k = keys_from_seeds(&[7u8; 32], &[9u8; 32]);
        let nonce = "0123456789abcdef0123456789abcdef";
        let sig = k.sign(SEAL_PATH, nonce, 1_800_000_000, b"record").unwrap();
        assert!(verify(&k.ed_pub, &k.pq_pub, &sig, SEAL_PATH, nonce, b"record"));
        // the DB head shape rule of E249 / E250
        let p: Vec<&str> = sig.split('.').collect();
        assert_eq!(p.len(), 5);
        assert_eq!(p[1].len(), 16);
        assert!((80..=100).contains(&p[3].len()));
        assert!((4000..=4500).contains(&p[4].len()));
        assert!(!verify(&k.ed_pub, &k.pq_pub, &sig, SEAL_PATH, nonce, b"recorD"));
        assert!(!verify(&k.ed_pub, &k.pq_pub, &sig, HEAD_PATH, nonce, b"record"));
        // half a seal never passes: Ed25519 of one key, ML-DSA of another
        let other = keys_from_seeds(&[8u8; 32], &[9u8; 32]);
        let sig2 = other.sign(SEAL_PATH, nonce, 1_800_000_000, b"record").unwrap();
        let p2: Vec<&str> = sig2.split('.').collect();
        let mixed = format!("v1.{}.{}.{}.{}", p[1], p[2], p2[3], p[4]);
        assert!(!verify(&k.ed_pub, &k.pq_pub, &mixed, SEAL_PATH, nonce, b"record"));
        assert!(k.sign(SEAL_PATH, "short", 1, b"x").is_none());
    }

    #[test]
    fn chain_holds_and_any_change_is_found() {
        let dir = tmp("chain");
        let j = Journal::open(&dir, &dir.join("keys")).unwrap();
        for i in 0..5 {
            j.append(1_000 + i, "confirm", json!({"intent": format!("i{i}"), "verdict": "ok"}), i % 2 == 0).unwrap();
        }
        let p = dir.join("journal.ndjson");
        assert_eq!(verify_file(&p).unwrap().seq, 5);
        // seals verify with the engine's public keys
        let k = j.keys.as_ref().unwrap();
        let first: Value = serde_json::from_str(std::fs::read_to_string(&p).unwrap().lines().next().unwrap()).unwrap();
        let text = line_text(1, 1000, "confirm", &first["rec"], "0", "0");
        let h = sha256_hex(text.as_bytes());
        assert!(verify(&k.ed_pub, &k.pq_pub, first["seal"].as_str().unwrap(), SEAL_PATH, &h[..32], text.as_bytes()));
        // reopen continues the chain
        drop(j);
        let j2 = Journal::open(&dir, &dir.join("keys")).unwrap();
        assert_eq!(j2.head().seq, 5);
        j2.append(2_000, "duplicate", json!({}), false).unwrap();
        assert_eq!(verify_file(&p).unwrap().seq, 6);
        // a changed record, a removed line, a swapped pair: each found
        let lines: Vec<String> = std::fs::read_to_string(&p).unwrap().lines().map(String::from).collect();
        std::fs::write(&p, lines.join("\n").replace("\"i1\"", "\"i9\"") + "\n").unwrap();
        assert_eq!(verify_file(&p), Err(Broken::Sha256(2)));
        let mut cut = lines.clone();
        cut.remove(2);
        std::fs::write(&p, cut.join("\n") + "\n").unwrap();
        assert_eq!(verify_file(&p), Err(Broken::Order(3)));
        let mut sw = lines.clone();
        sw.swap(1, 2);
        std::fs::write(&p, sw.join("\n") + "\n").unwrap();
        assert_eq!(verify_file(&p), Err(Broken::Order(2)));
        // THE ENGINE NEVER STOPS: the damaged primary is kept as evidence and the whole mirror takes over
        let j3 = Journal::open(&dir, &dir.join("keys")).unwrap();
        assert!(matches!(j3.recovery, Recovery::FromMirror { .. }));
        assert_eq!(j3.head().seq, 7); // 6 lines + the recovery line
        assert_eq!(verify_file(&p).unwrap().seq, 7);
        assert_eq!(verify_file(&dir.join("journal.mirror.ndjson")).unwrap().seq, 7);
        assert_eq!(std::fs::read_dir(&dir).unwrap().filter(|e| e.as_ref().unwrap().file_name().to_string_lossy().contains(".broken.")).count(), 1);
        drop(j3);
        // a half-written last line (crash in the middle of a write) on the mirror: rebuilt from the primary
        let mut mtxt = std::fs::read_to_string(dir.join("journal.mirror.ndjson")).unwrap();
        mtxt.truncate(mtxt.len() - 40);
        std::fs::write(dir.join("journal.mirror.ndjson"), mtxt).unwrap();
        let j4 = Journal::open(&dir, &dir.join("keys")).unwrap();
        assert_eq!(j4.recovery, Recovery::MirrorRebuilt);
        assert_eq!(j4.head().seq, 8);
        drop(j4);
        // BOTH copies damaged: both kept, a new segment starts, its first line names them, the engine writes on
        std::fs::write(&p, "garbage\n").unwrap();
        std::fs::write(dir.join("journal.mirror.ndjson"), "garbage too\n").unwrap();
        let j5 = Journal::open(&dir, &dir.join("keys")).unwrap();
        assert!(matches!(j5.recovery, Recovery::NewSegment { .. }));
        assert_eq!(j5.head().seq, 1);
        j5.append(3_000, "entitlement", json!({"after": "damage"}), true).unwrap();
        assert_eq!(verify_file(&p).unwrap().seq, 2);
        let first = std::fs::read_to_string(&p).unwrap();
        assert!(first.lines().next().unwrap().contains("journal_new_segment") && first.contains("sha256"));
        assert!(std::fs::read_dir(&dir).unwrap().filter(|e| e.as_ref().unwrap().file_name().to_string_lossy().contains(".broken.")).count() >= 3);
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn seeds_made_once_mode_600_and_heads_signed() {
        use std::os::unix::fs::PermissionsExt;
        let dir = tmp("keys");
        let k1 = load_keys(&dir.join("keys")).unwrap();
        let k2 = load_keys(&dir.join("keys")).unwrap();
        assert_eq!(k1.kid, k2.kid);
        let mode = std::fs::metadata(dir.join("keys/ed.seed")).unwrap().permissions().mode() & 0o777;
        assert_eq!(mode, 0o600);
        std::fs::write(dir.join("keys/pq.seed"), "broken").unwrap();
        assert!(load_keys(&dir.join("keys")).is_none());
        // empty seed (left by a full disk) = kept aside, a fresh seed is made, keys work again
        std::fs::write(dir.join("keys/pq.seed"), "broken").unwrap();
        std::fs::write(dir.join("keys/ed.seed"), "").unwrap();
        std::fs::remove_file(dir.join("keys/pq.seed")).unwrap();
        let k3 = load_keys(&dir.join("keys")).unwrap();
        assert_ne!(k3.kid, k1.kid);
        let aside = std::fs::read_dir(dir.join("keys")).unwrap()
            .filter_map(|e| e.ok()).filter(|e| e.file_name().to_string_lossy().contains(".broken.")).count();
        assert_eq!(aside, 1);
        std::fs::write(dir.join("keys/pq.seed"), "broken").unwrap();
        assert!(load_keys(&dir.join("keys")).is_none());
        std::fs::remove_file(dir.join("keys/pq.seed")).unwrap();
        let j = Journal::open(&dir.join("j"), &dir.join("keys")).unwrap();
        assert!(j.sign_local_head(1_800_000_000).is_none());
        j.append(1, "confirm", json!({}), true).unwrap();
        assert_eq!(j.sign_local_head(1_800_000_000), Some(1));
        assert!(j.sign_local_head(1_800_000_001).is_none());
        let root = "a".repeat(64);
        let l512 = "b".repeat(128);
        let s = j.sign_db_head(3, &root, &l512, 1_800_000_000).unwrap();
        let k = j.keys.as_ref().unwrap();
        assert!(verify(&k.ed_pub, &k.pq_pub, &s, DB_HEAD_PATH, &root[..32], format!("3\n{root}\n{l512}").as_bytes()));
        assert!(j.sign_db_head(0, &root, &l512, 1).is_none());
        let _ = std::fs::remove_dir_all(&dir);
    }

    /// Makes the cross vector the Rust WASM kernel verifies (web-wasm/src/polar_seal_vector.txt): a DIFFERENT implementation (the browser kernel) must accept what the engine
    /// sealed. Run with POLAR_WRITE_VECTOR=<path>; without it the test only checks the shape.
    #[test]
    fn print_seal_vector_for_the_kernel() {
        let k = keys_from_seeds(&[11u8; 32], &[22u8; 32]);
        let nonce = "00112233445566778899aabbccddeeff";
        let body = "polar-entitlement-record";
        let ts = 1_700_000_000;
        let sig = k.sign(SEAL_PATH, nonce, ts, body.as_bytes()).unwrap();
        let txt = format!("VECTOR_ED_PUB={}\nVECTOR_PQ_PUB={}\nVECTOR_NONCE={nonce}\nVECTOR_BODY={body}\nVECTOR_HEADER={sig}\n", b64url(&k.ed_pub), b64url(&k.pq_pub));
        match std::env::var("POLAR_WRITE_VECTOR") {
            Ok(path) => std::fs::write(path, txt).unwrap(),
            Err(_) => assert!(txt.contains("VECTOR_HEADER=v1.")),
        }
    }
}
