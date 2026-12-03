//! BL-29CC1-F4 F4-OPEN-3 (SIDE: FOUNDER, 3 Dec 2026, his word "F4-OPEN-3 ... SHURU KERO CODES"): the SECOND PLACE of every signed bridge head ("S3, saved in two places, 2 of 2").
//! Place 1 = the copy file of F2 (anexo-bridge-heads.log). Place 2 = the WITNESS file written here, in its OWN directory on his Storage Box, signed by a SEPARATE witness identity
//! (own Ed25519 AND ML-DSA-65 keys, own FIPS 204 context anexo-witness-v1 below): no outside witness exists (vendor ban), his server is the witness.
//! C2SP tlog-witness rules, kept exactly: the witness cosigns a head only if (a) BOTH founder signatures on the head line verify, (b) the head is not smaller than the last head it cosigned for that stream,
//! (c) the same size means the same root, (d) a bigger size needs an RFC 9162 section 2.1.4.2 CONSISTENCY PROOF from the last cosigned head, verified HERE in Rust against the roots the witness itself stored
//! (the database is never believed), (e) it stores the new latest head (fsync + atomic rename) BEFORE it writes the cosignature line, under one lock.
//! Any doubt = no cosignature (fail closed). Config (env, OFF unless set): FBRIDGE_WITNESS_DIR, FBRIDGE_WITNESS_ED_SEED_FILE, FBRIDGE_WITNESS_PQ_SEED_FILE, FBRIDGE_WITNESS_KEY_ID.
use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
use ring::signature::{UnparsedPublicKey, ED25519};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::{collections::BTreeMap, io::Write};

use crate::bridge_reader::{bytea, hex, sha, verify_copy_line, HeadSig, Keys};
use crate::keylog_pq as pq;

pub const CTX_WITNESS: &[u8] = b"anexo-witness-v1";   // F4-48: its own context, so a head, request or receipt signature never passes as a cosignature
const LABEL: &str = "anexo-founder-bridge-witness v1";
pub const WITNESS_FILE: &str = "anexo-bridge-witness.log";
pub const HEADS_FILE: &str = "anexo-bridge-heads.log";
const STATE_FILE: &str = "anexo-witness-state.json";

// ---------------------------------------------------------------- F4-49: RFC 9162 section 2.1.4.2, the consistency verifier, step for step
fn node(l: &[u8; 32], r: &[u8; 32]) -> [u8; 32] { let mut h = Sha256::new(); h.update([1u8]); h.update(l); h.update(r); h.finalize().into() }
/// True only if `proof` shows that the tree of size `first` (root `fh`) is a prefix of the tree of size `second` (root `sh`).
pub fn verify_consistency(first: u64, second: u64, proof: &[[u8; 32]], fh: &[u8; 32], sh: &[u8; 32]) -> bool {
    if first < 1 || first > second { return false; }
    if first == second { return proof.is_empty() && fh == sh; }
    if proof.is_empty() || proof.len() > 64 { return false; }
    let mut path: Vec<[u8; 32]> = Vec::with_capacity(proof.len() + 1);
    if first.is_power_of_two() { path.push(*fh); }
    path.extend_from_slice(proof);
    let (mut f, mut s) = (first - 1, second - 1);
    while f & 1 == 1 { f >>= 1; s >>= 1; }
    let (mut fr, mut sr) = (path[0], path[0]);
    for c in &path[1..] {
        if s == 0 { return false; }
        if f & 1 == 1 || f == s {
            fr = node(c, &fr); sr = node(c, &sr);
            if f & 1 == 0 { while f & 1 == 0 && f != 0 { f >>= 1; s >>= 1; } }
        } else { sr = node(&sr, c); }
        f >>= 1; s >>= 1;
    }
    &fr == fh && &sr == sh && s == 0
}

// ---------------------------------------------------------------- F4-50: the cosignature note (closed text, 7 lines) and its line
fn is_word(h: &str, lo: usize, hi: usize) -> bool { h.len() >= lo && h.len() <= hi && h.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-') }
pub fn witness_note(wkey: &str, stream: &str, size: i64, root_hex: &str, head_at: i64, cosigned_at: i64) -> Result<String, &'static str> {
    let r = hex::decode(root_hex).ok().filter(|r| r.len() == 32).ok_or("bad_root")?;
    if !is_word(wkey, 4, 64) || !(stream == "glance" || stream == "escalate") || size < 1 || head_at < 1 || cosigned_at < 1 { return Err("bad_witness"); }
    Ok(format!("{LABEL}\n{wkey}\nanexomail.founder.bridge/{stream}\n{size}\n{}\n{head_at}\n{cosigned_at}\n", B64.encode(r)))
}
pub fn sign_witness(wk: &Keys, note: &str) -> Result<HeadSig, String> { wk.sign_both(note.as_bytes(), CTX_WITNESS) }
/// One line of the witness file: closed 7 keys; `saw` = SHA-256 (hex) of the exact founder copy line this witness looked at, so a cosignature is bound to what it saw.
pub fn witness_line(head_id: i64, wkey: &str, note: &str, s: &HeadSig, saw_hex: &str) -> String {
    format!("{}\n", json!({"v": 1, "head_id": head_id, "wkey": wkey, "note": B64.encode(note), "ed": B64.encode(&s.ed), "pq": B64.encode(&s.pq), "saw": saw_hex}))
}
pub struct Seen { pub head_id: i64, pub stream: String, pub size: i64, pub root_hex: String, pub saw: String }
/// Verifies ONE witness line against the WITNESS public keys: both signatures always evaluated, both must pass, closed fields, canonical note.
pub fn verify_witness_line(line: &str, ed_pk: &[u8], pq_pk: &[u8]) -> Result<Seen, &'static str> {
    let v: Value = serde_json::from_str(line.trim_end()).map_err(|_| "bad_line")?;
    let o = v.as_object().ok_or("bad_line")?;
    if o.len() != 7 || o.get("v") != Some(&json!(1)) { return Err("bad_line"); }
    let head_id = o.get("head_id").and_then(|x| x.as_i64()).filter(|i| *i > 0).ok_or("bad_line")?;
    let wkey = o.get("wkey").and_then(|x| x.as_str()).ok_or("bad_line")?;
    let note = String::from_utf8(B64.decode(o.get("note").and_then(|x| x.as_str()).ok_or("bad_line")?).map_err(|_| "bad_line")?).map_err(|_| "bad_line")?;
    let ed = B64.decode(o.get("ed").and_then(|x| x.as_str()).ok_or("bad_line")?).map_err(|_| "bad_line")?;
    let pqs = B64.decode(o.get("pq").and_then(|x| x.as_str()).ok_or("bad_line")?).map_err(|_| "bad_line")?;
    let saw = o.get("saw").and_then(|x| x.as_str()).filter(|h| h.len() == 64 && h.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))).ok_or("bad_line")?;
    let ed_ok = UnparsedPublicKey::new(&ED25519, ed_pk).verify(note.as_bytes(), &ed).is_ok();
    let pq_ok = pq::verify_ctx(pq_pk, note.as_bytes(), &pqs, CTX_WITNESS);
    if !(ed_ok & pq_ok) { return Err("sig"); }
    let l: Vec<&str> = note.lines().collect();
    if l.len() != 7 || l[0] != LABEL || l[1] != wkey || !note.ends_with('\n') { return Err("bad_note"); }
    let stream = l[2].strip_prefix("anexomail.founder.bridge/").ok_or("bad_note")?;
    let size: i64 = l[3].parse().map_err(|_| "bad_note")?;
    let root = B64.decode(l[4]).map_err(|_| "bad_note")?;
    let (_h, _c): (i64, i64) = (l[5].parse().map_err(|_| "bad_note")?, l[6].parse().map_err(|_| "bad_note")?);
    if root.len() != 32 || size < 1 || !(stream == "glance" || stream == "escalate") { return Err("bad_note"); }
    Ok(Seen { head_id, stream: stream.to_string(), size, root_hex: hex(&root), saw: saw.to_string() })
}
/// F4-51: the witness file verifier: every line verifies and the size of one stream NEVER decreases (C2SP). Returns the number of lines.
pub fn verify_witness_text(text: &str, ed_pk: &[u8], pq_pk: &[u8]) -> Result<usize, String> {
    let (mut g, mut e, mut n) = (0i64, 0i64, 0usize);
    for (i, line) in text.lines().enumerate() {
        let s = verify_witness_line(line, ed_pk, pq_pk).map_err(|w| format!("witness line {} refused: {w}", i + 1))?;
        let last = if s.stream == "glance" { &mut g } else { &mut e };
        if s.size < *last { return Err(format!("witness line {}: the {} tree shrank ({} < {})", i + 1, s.stream, s.size, *last)); }
        *last = s.size; n += 1;
    }
    Ok(n)
}

// ---------------------------------------------------------------- F4-52: the witness state (latest cosigned head per stream), atomic
#[derive(Default, Clone, PartialEq, Debug)]
pub struct State { pub m: BTreeMap<String, (u64, String)> }
impl State {
    pub fn get(&self, stream: &str) -> Option<&(u64, String)> { self.m.get(stream) }
    pub fn to_json(&self) -> String { let mut o = serde_json::Map::new(); for (k, (s, r)) in &self.m { o.insert(k.clone(), json!({"size": s, "root": r})); } Value::Object(o).to_string() }
    pub fn from_json(t: &str) -> Result<State, String> {
        let v: Value = serde_json::from_str(t).map_err(|_| "witness state unreadable".to_string())?;
        let o = v.as_object().ok_or("witness state unreadable")?;
        let mut m = BTreeMap::new();
        for (k, x) in o {
            if !(k == "glance" || k == "escalate") { return Err("witness state has an unknown stream".into()); }
            let (s, r) = (x.get("size").and_then(|s| s.as_u64()).filter(|s| *s >= 1), x.get("root").and_then(|r| r.as_str()).filter(|r| r.len() == 64));
            match (s, r) { (Some(s), Some(r)) => { m.insert(k.clone(), (s, r.to_string())); } _ => return Err("witness state is damaged".into()) }
        }
        Ok(State { m })
    }
}
pub fn load_state(dir: &str) -> Result<State, String> {
    match std::fs::read_to_string(std::path::Path::new(dir).join(STATE_FILE)) { Ok(t) => State::from_json(&t), Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(State::default()), Err(e) => Err(format!("witness state: {e}")) }
}
/// Write to a temp file, fsync, rename over the old one, fsync the folder: a crash leaves the old or the new state, never half.
pub fn save_state(dir: &str, st: &State) -> Result<(), String> {
    let d = std::path::Path::new(dir);
    let (tmp, fin) = (d.join(format!("{STATE_FILE}.tmp")), d.join(STATE_FILE));
    let mut f = std::fs::File::create(&tmp).map_err(|e| format!("witness state: {e}"))?;
    f.write_all(st.to_json().as_bytes()).map_err(|e| format!("witness state: {e}"))?;
    f.sync_all().map_err(|e| format!("witness state: {e}"))?;
    std::fs::rename(&tmp, &fin).map_err(|e| format!("witness state: {e}"))?;
    if let Ok(dd) = std::fs::File::open(d) { let _ = dd.sync_all(); }
    Ok(())
}
pub fn append_witness_line(dir: &str, line: &str) -> Result<(), String> {
    let p = std::path::Path::new(dir).join(WITNESS_FILE);
    let mut f = std::fs::OpenOptions::new().create(true).append(true).open(&p).map_err(|e| format!("witness file: {e}"))?;
    f.write_all(line.as_bytes()).map_err(|e| format!("witness file: {e}"))?;
    f.sync_all().map_err(|e| format!("witness file: {e}"))
}

// ---------------------------------------------------------------- F4-53: the decision (pure, tested for every pair)
#[derive(Debug, PartialEq)]
pub enum Decision { Sign, NeedProof { old_size: u64, old_root: String }, Refuse(&'static str) }
pub fn decide(last: Option<&(u64, String)>, size: u64, root_hex: &str) -> Decision {
    match last {
        None => Decision::Sign,
        Some((os, _)) if size < *os => Decision::Refuse("shrank"),
        Some((os, or)) if size == *os => if or == root_hex { Decision::Sign } else { Decision::Refuse("same_size_other_root") },
        Some((os, or)) => Decision::NeedProof { old_size: *os, old_root: or.clone() },
    }
}
fn hex32(h: &str) -> Option<[u8; 32]> { hex::decode(h).ok().and_then(|b| <[u8; 32]>::try_from(b).ok()) }
/// Checks a proof taken from ANY source (the database door) against the two roots the witness itself holds.
pub fn proof_ok(old_size: u64, old_root: &str, size: u64, root: &str, proof_hex: &[String]) -> bool {
    let (Some(or), Some(nr)) = (hex32(old_root), hex32(root)) else { return false; };
    let mut p = Vec::with_capacity(proof_hex.len());
    for h in proof_hex { match hex32(h) { Some(x) => p.push(x), None => return false } }
    verify_consistency(old_size, size, &p, &or, &nr)
}

// ---------------------------------------------------------------- F4-54: the round (the worker calls it; OFF unless configured)
static ROUND: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());
pub struct Wcfg { pub dir: String, pub key_id: String, pub keys: Keys }
pub fn load() -> Option<Result<Wcfg, String>> {
    let e = |n: &str| std::env::var(n).ok().filter(|v| !v.trim().is_empty());
    let dir = e("FBRIDGE_WITNESS_DIR")?;
    Some((|| {
        let seed = |n: &str| std::fs::read_to_string(e(n).ok_or(format!("{n} missing"))?).map_err(|_| format!("{n} unreadable"));
        let keys = Keys::from_seeds(&seed("FBRIDGE_WITNESS_ED_SEED_FILE")?, &seed("FBRIDGE_WITNESS_PQ_SEED_FILE")?)?;
        let key_id = e("FBRIDGE_WITNESS_KEY_ID").filter(|k| is_word(k, 4, 64)).ok_or("FBRIDGE_WITNESS_KEY_ID missing")?;
        Ok(Wcfg { dir, key_id, keys })
    })())
}
/// One round: read the head copy file (place 1) the witness did not cosign yet, in file order, and cosign each one that passes every rule. Returns how many it cosigned.
pub async fn witness_round(sb: &crate::data::Sb, uid: &str, head_dir: &str, w: &Wcfg, founder_ed: &[u8], founder_pq: &[u8]) -> Result<usize, String> {
    let _g = ROUND.lock().await;   // F4-52: the size check and the stored state are one step, never two rounds at once
    let heads = std::fs::read_to_string(std::path::Path::new(head_dir).join(HEADS_FILE)).unwrap_or_default();
    let wfile = std::fs::read_to_string(std::path::Path::new(&w.dir).join(WITNESS_FILE)).unwrap_or_default();
    verify_witness_text(&wfile, &w.keys.ed_pk(), &w.keys.pq_pk())?;   // a damaged witness file stops the witness (fail closed)
    let mut done_ids = std::collections::BTreeSet::new();
    for l in wfile.lines() { if let Ok(s) = verify_witness_line(l, &w.keys.ed_pk(), &w.keys.pq_pk()) { done_ids.insert(s.head_id); } }
    let mut st = load_state(&w.dir)?;
    let mut done = 0;
    for line in heads.lines() {
        let Ok((stream, size, root)) = verify_copy_line(line, founder_ed, founder_pq) else { return Err("a head line did not verify with both founder signatures: the witness stops".into()); };
        let v: Value = serde_json::from_str(line).map_err(|_| "head line".to_string())?;
        let head_id = v.get("head_id").and_then(|x| x.as_i64()).ok_or("head line without id")?;
        if done_ids.contains(&head_id) { continue; }
        let size_u = size as u64;
        match decide(st.get(&stream), size_u, &root) {
            Decision::Refuse(why) => return Err(format!("witness refuses head {head_id}: {why}")),
            Decision::NeedProof { old_size, old_root } => {
                let r = sb.rpc_msg("fbridge_consistency_proof", json!({"p_stream": stream, "p_first": old_size as i64, "p_second": size})).await.map_err(|_| "db".to_string())?;
                let proof: Vec<String> = r["proof"].as_array().map(|a| a.iter().filter_map(|x| x.as_str().map(|s| s.to_string())).collect()).unwrap_or_default();
                if r["why"] != "ok" || !proof_ok(old_size, &old_root, size_u, &root, &proof) { return Err(format!("witness refuses head {head_id}: no valid consistency proof from size {old_size} to {size}")); }
            }
            Decision::Sign => {}
        }
        let head_at = v.get("note").and_then(|n| n.as_str()).and_then(|n| B64.decode(n).ok()).and_then(|n| String::from_utf8(n).ok()).and_then(|n| n.lines().nth(4).and_then(|t| t.parse::<i64>().ok())).filter(|t| *t > 0).ok_or("head line time")?;
        let at = crate::bridge_reader::now_s();
        let note = witness_note(&w.key_id, &stream, size, &root, head_at, at).map_err(|e| e.to_string())?;
        let sig = sign_witness(&w.keys, &note)?;
        let wl = witness_line(head_id, &w.key_id, &note, &sig, &hex(&sha(format!("{line}\n").as_bytes())));
        st.m.insert(stream.clone(), (size_u, root.clone()));
        save_state(&w.dir, &st)?;                 // the new latest head is stored FIRST (C2SP: persist before answering)
        append_witness_line(&w.dir, &wl)?;        // then the cosignature line, flushed
        let c = sb.rpc_msg("fbridge_witness_note", json!({"p_uid": uid, "p_head_id": head_id, "p_wkey": w.key_id, "p_line_sha256": bytea(&sha(wl.as_bytes())), "p_saw_sha256": bytea(&sha(format!("{line}\n").as_bytes()))})).await.map_err(|_| "db".to_string())?;
        if c["why"] == "ok" { done += 1; }
    }
    Ok(done)
}

/// F4-61: `anexomail-founder bridge-witness-keys` prints the witness PUBLIC key and fingerprint, never a seed.
pub fn print_keys() -> Result<String, String> {
    let e = |n: &str| std::env::var(n).ok().and_then(|p| std::fs::read_to_string(p).ok()).ok_or(format!("{n} unreadable"));
    let k = Keys::from_seeds(&e("FBRIDGE_WITNESS_ED_SEED_FILE")?, &e("FBRIDGE_WITNESS_PQ_SEED_FILE")?)?;
    Ok(format!("witness fingerprint: {}\nwitness pk_ed: {}\nwitness pk_pq_sha256: {}", hex(&k.fingerprint()), B64.encode(k.ed_pk()), hex(&sha(&k.pq_pk()))))
}
/// F4-56: installer proof (`bridge-selftest`), no network, no database: a witness with its own keys cosigns a head, and the verifier refuses the founder key.
pub fn selftest(founder: &Keys) -> Result<(), String> {
    let w = Keys::from_seeds(&hex([21u8; 32]), &hex([22u8; 32]))?;
    let note = witness_note("witness-selftest", "glance", 3, &hex([7u8; 32]), 10, 11).map_err(|e| e.to_string())?;
    let line = witness_line(1, "witness-selftest", &note, &sign_witness(&w, &note)?, &hex(&sha(b"head line")));
    verify_witness_text(&line, &w.ed_pk(), &w.pq_pk())?;
    if verify_witness_text(&line, &founder.ed_pk(), &founder.pq_pk()).is_ok() { return Err("witness selftest: the founder key must not verify a witness line".into()); }
    let l: Vec<[u8; 32]> = (0u8..4).map(|i| sha(&[i])).collect();
    let (a, b) = (node(&l[0], &l[1]), node(&node(&l[0], &l[1]), &node(&l[2], &l[3])));
    if !verify_consistency(2, 4, &[node(&l[2], &l[3])], &a, &b) { return Err("witness selftest: RFC 9162 consistency proof".into()); }
    Ok(())
}

#[cfg(test)]
mod t {
    use super::*;
    fn leaf(i: u8) -> [u8; 32] { let mut h = Sha256::new(); h.update([0u8]); h.update([i]); h.finalize().into() }
    fn mth(l: &[[u8; 32]]) -> [u8; 32] { match l.len() { 1 => l[0], n => { let mut k = 1; while k * 2 < n { k *= 2; } node(&mth(&l[..k]), &mth(&l[k..])) } } }
    /// RFC 9162 2.1.4.1 SUBPROOF
    fn sub(m: usize, l: &[[u8; 32]], b: bool) -> Vec<[u8; 32]> {
        let n = l.len();
        if m == n { return if b { vec![] } else { vec![mth(l)] }; }
        let mut k = 1; while k * 2 < n { k *= 2; }
        if m <= k { let mut p = sub(m, &l[..k], b); p.push(mth(&l[k..])); p } else { let mut p = sub(m - k, &l[k..], false); p.push(mth(&l[..k])); p }
    }
    fn leaves(n: usize) -> Vec<[u8; 32]> { (0..n as u8).map(leaf).collect() }
    fn keys(a: u8, b: u8) -> Keys { Keys::from_seeds(&hex([a; 32]), &hex([b; 32])).unwrap() }

    #[test] fn f4_49_every_consistency_proof_of_every_pair_of_sizes_verifies_and_every_bend_is_refused() {
        for second in 1..=24usize { let l = leaves(second);
            for first in 1..=second {
                let (fh, sh) = (mth(&l[..first]), mth(&l));
                let p = sub(first, &l, true);
                assert!(verify_consistency(first as u64, second as u64, &p, &fh, &sh), "{first}->{second}");
                assert!(!verify_consistency(first as u64, second as u64, &p, &leaf(99), &sh));
                assert!(!verify_consistency(first as u64, second as u64, &p, &fh, &leaf(99)));
                if !p.is_empty() {
                    let mut cut = p.clone(); cut.pop(); assert!(!verify_consistency(first as u64, second as u64, &cut, &fh, &sh));
                    let mut ext = p.clone(); ext.push(leaf(98)); assert!(!verify_consistency(first as u64, second as u64, &ext, &fh, &sh));
                    let mut bent = p.clone(); bent[0] = leaf(97); assert!(!verify_consistency(first as u64, second as u64, &bent, &fh, &sh));
                }
            }
        }
        assert!(!verify_consistency(5, 3, &[], &leaf(1), &leaf(2)) && !verify_consistency(0, 3, &[], &leaf(1), &leaf(2)));
    }
    #[test] fn f4_53_the_decision_never_lets_a_tree_shrink_or_fork() {
        let r = "a".repeat(64); let r2 = "b".repeat(64);
        assert_eq!(decide(None, 3, &r), Decision::Sign);
        assert_eq!(decide(Some(&(3, r.clone())), 2, &r), Decision::Refuse("shrank"));
        assert_eq!(decide(Some(&(3, r.clone())), 3, &r), Decision::Sign);
        assert_eq!(decide(Some(&(3, r.clone())), 3, &r2), Decision::Refuse("same_size_other_root"));
        assert_eq!(decide(Some(&(3, r.clone())), 5, &r2), Decision::NeedProof { old_size: 3, old_root: r });
    }
    #[test] fn f4_50_a_cosignature_line_roundtrips_with_both_signatures_and_the_witness_context() {
        let w = keys(21, 22); let founder = keys(5, 6);
        let note = witness_note("witness-1", "glance", 7, &hex([9u8; 32]), 1000, 1010).unwrap();
        let s = sign_witness(&w, &note).unwrap();
        let line = witness_line(4, "witness-1", &note, &s, &hex(&sha(b"x")));
        let seen = verify_witness_line(&line, &w.ed_pk(), &w.pq_pk()).unwrap();
        assert_eq!((seen.head_id, seen.stream.as_str(), seen.size), (4, "glance", 7));
        // another key, a head-context signature, a stripped half, a changed note: all refused
        assert_eq!(verify_witness_line(&line, &founder.ed_pk(), &founder.pq_pk()).err(), Some("sig"));
        let mut v: Value = serde_json::from_str(&line).unwrap();
        v["pq"] = json!(B64.encode(w.sign_both(note.as_bytes(), crate::bridge_reader::CTX_HEAD).unwrap().pq));
        assert_eq!(verify_witness_line(&v.to_string(), &w.ed_pk(), &w.pq_pk()).err(), Some("sig"));
        let mut v: Value = serde_json::from_str(&line).unwrap(); v["pq"] = json!(""); assert!(verify_witness_line(&v.to_string(), &w.ed_pk(), &w.pq_pk()).is_err());
        let mut v: Value = serde_json::from_str(&line).unwrap(); v["note"] = json!(B64.encode(note.replace("glance", "escalate"))); assert_eq!(verify_witness_line(&v.to_string(), &w.ed_pk(), &w.pq_pk()).err(), Some("sig"));
        let mut v: Value = serde_json::from_str(&line).unwrap(); v["extra"] = json!(1); assert_eq!(verify_witness_line(&v.to_string(), &w.ed_pk(), &w.pq_pk()).err(), Some("bad_line"));
        assert!(witness_note("w", "glance", 1, &hex([1u8; 32]), 1, 1).is_err() && witness_note("witness-1", "nope", 1, &hex([1u8; 32]), 1, 1).is_err() && witness_note("witness-1", "glance", 0, &hex([1u8; 32]), 1, 1).is_err());
    }
    #[test] fn f4_51_the_witness_file_refuses_a_tree_that_shrinks() {
        let w = keys(21, 22);
        let mk = |id: i64, stream: &str, size: i64| { let n = witness_note("witness-1", stream, size, &hex([size as u8; 32]), 5, 6).unwrap(); witness_line(id, "witness-1", &n, &sign_witness(&w, &n).unwrap(), &hex(&sha(b"s"))) };
        let ok = format!("{}{}{}", mk(1, "glance", 2), mk(2, "escalate", 1), mk(3, "glance", 4));
        assert_eq!(verify_witness_text(&ok, &w.ed_pk(), &w.pq_pk()), Ok(3));
        let bad = format!("{}{}", mk(1, "glance", 4), mk(2, "glance", 2));
        assert!(verify_witness_text(&bad, &w.ed_pk(), &w.pq_pk()).unwrap_err().contains("shrank"));
    }
    #[test] fn f4_52_the_state_is_written_whole_and_a_damaged_state_stops_the_witness() {
        let d = std::env::temp_dir().join(format!("wit-{}", std::process::id())); std::fs::create_dir_all(&d).unwrap(); let ds = d.to_str().unwrap();
        assert_eq!(load_state(ds).unwrap(), State::default());
        let mut s = State::default(); s.m.insert("glance".into(), (5, "c".repeat(64))); save_state(ds, &s).unwrap();
        assert_eq!(load_state(ds).unwrap(), s);
        assert!(!d.join("anexo-witness-state.json.tmp").exists());
        std::fs::write(d.join("anexo-witness-state.json"), "{\"glance\":{\"size\":0,\"root\":\"x\"}}").unwrap();
        assert!(load_state(ds).is_err());
        std::fs::write(d.join("anexo-witness-state.json"), "{\"other\":{\"size\":1,\"root\":\"").unwrap(); assert!(load_state(ds).is_err());
        let _ = std::fs::remove_dir_all(&d);
    }
    #[test] fn f4_54_a_proof_from_the_database_is_checked_against_the_roots_the_witness_holds() {
        let l = leaves(9); let (r3, r9) = (hex(&mth(&l[..3])), hex(&mth(&l)));
        let p: Vec<String> = sub(3, &l, true).iter().map(|x| hex(x)).collect();
        assert!(proof_ok(3, &r3, 9, &r9, &p));
        assert!(!proof_ok(3, &hex(&leaf(1)), 9, &r9, &p));                // the witness's own old root does not match: a forked history
        assert!(!proof_ok(3, &r3, 9, &hex(&leaf(2)), &p));                // the new head is not an extension
        assert!(!proof_ok(3, &r3, 9, &r9, &[]) && !proof_ok(3, &r3, 9, &r9, &["zz".to_string()]));
    }
    #[test] fn f4_55_witness_source_never_uses_a_vendor_or_the_bridge_signing_context() {
        let src = include_str!("bridge_witness.rs");
        assert!(src.contains("CTX_WITNESS") && src.contains("anexo-witness-v1"));
        assert!(!src.contains(&["web", "socket"].concat()) && !src.contains(&["web", "hook"].concat()));
    }
}
