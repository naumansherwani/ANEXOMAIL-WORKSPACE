//! Module `receipt@1` (BL-29CC1-F4 F4-OPEN-2 follow-up, Rule 52, ONE kernel): the browser CHECKS a founder money-matter receipt itself.
//! A receipt is the log's signed statement "this record is in my log" (shape of RFC 9942 COSE Receipts / IETF SCITT): a 12-line closed note, an Ed25519 signature AND an ML-DSA-65 signature
//! over the same note (FIPS 204 context `anexo-bridge-receipt-v1`, the IETF LAMPS composite rule: BOTH must verify), and an RFC 9162 section 2.1.3.2 inclusion path that must recompute the signed root.
//! Pure functions, no network, no DOM, no randomness. Same rules as the server verifier (server/founder/src/bridge_reader.rs verify_receipt_text); a golden receipt made by the SERVER code is checked in the tests.
//! Any doubt = a closed word, never a "looks fine".
use base64::{Engine, engine::general_purpose::STANDARD as B64};
use ed25519_dalek::{Signature, VerifyingKey};
use fips204::ml_dsa_65 as m;
use fips204::traits::{SerDes, Verifier};
use sha2::{Digest, Sha256};

/// FIPS 204 context of a receipt; equal to the server `CTX_RECEIPT` (a test reads the server source), so a head, request or envelope signature never passes as a receipt.
pub const CTX_RECEIPT: &[u8] = b"anexo-bridge-receipt-v1";
const LABEL: &str = "anexo-founder-receipt v1";

fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
fn unhex32(h: &str) -> Option<[u8; 32]> {
    if h.len() != 64 || !h.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c)) { return None; }
    let mut o = [0u8; 32];
    for i in 0..32 { o[i] = u8::from_str_radix(&h[2 * i..2 * i + 2], 16).ok()?; }
    Some(o)
}
fn is_word(h: &str, lo: usize, hi: usize) -> bool { h.len() >= lo && h.len() <= hi && h.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-') }

/// The fields of a verified receipt.
pub struct Fields { pub request_id: String, pub case_no: String, pub payload_hex: String, pub target_minutes: i64, pub due_at: i64, pub sent_at: i64, pub leaf_hex: String, pub index: i64, pub size: i64, pub root_hex: String, pub signed_at: i64 }

/// The note is closed text of exactly 12 lines and must equal the canonical rendering byte for byte (same as the server `parse_receipt_note`).
fn parse_note(note: &str) -> Result<Fields, &'static str> {
    let l: Vec<&str> = note.lines().collect();
    if l.len() != 12 || l[0] != LABEL || !note.ends_with('\n') { return Err("bad_note"); }
    let n = |i: usize| l[i].parse::<i64>().map_err(|_| "bad_note");
    let root = B64.decode(l[10]).ok().filter(|r| r.len() == 32).ok_or("bad_note")?;
    let f = Fields { request_id: l[1].into(), case_no: l[2].into(), payload_hex: l[3].into(), target_minutes: n(4)?, due_at: n(5)?, sent_at: n(6)?, leaf_hex: l[7].into(), index: n(8)?, size: n(9)?, root_hex: hex(&root), signed_at: n(11)? };
    if !is_word(&f.request_id, 16, 64) || !is_word(&f.case_no, 3, 40) || unhex32(&f.payload_hex).is_none() || unhex32(&f.leaf_hex).is_none() { return Err("bad_note"); }
    if f.target_minutes < 1 || f.due_at < 1 || f.sent_at < 1 || f.index < 0 || f.size < 1 || f.index >= f.size || f.signed_at < 1 { return Err("bad_note"); }
    let again = format!("{LABEL}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n{}\n", f.request_id, f.case_no, f.payload_hex, f.target_minutes, f.due_at, f.sent_at, f.leaf_hex, f.index, f.size, B64.encode(&root), f.signed_at);
    if again != note { return Err("bad_note"); }
    Ok(f)
}

/// RFC 9162 section 2.1.3.2, step for step. `leaf` is the SQL row hash; the tree leaf is SHA-256(0x00 || leaf). Returns the recomputed root.
pub fn root_from_path(leaf: &[u8; 32], index: u64, size: u64, proof: &[[u8; 32]]) -> Option<[u8; 32]> {
    if size < 1 || index >= size { return None; }
    let (mut fnn, mut snn) = (index, size - 1);
    let mut r: [u8; 32] = { let mut h = Sha256::new(); h.update([0u8]); h.update(leaf); h.finalize().into() };
    for p in proof {
        if snn == 0 { return None; }
        let node = |a: &[u8], b: &[u8]| -> [u8; 32] { let mut h = Sha256::new(); h.update([1u8]); h.update(a); h.update(b); h.finalize().into() };
        if fnn & 1 == 1 || fnn == snn {
            r = node(p, &r);
            if fnn & 1 == 0 { while fnn & 1 == 0 && fnn != 0 { fnn >>= 1; snn >>= 1; } }
        } else { r = node(&r, p); }
        fnn >>= 1; snn >>= 1;
    }
    if snn == 0 { Some(r) } else { None }
}

fn ed_ok(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)): (Result<[u8; 32], _>, Result<[u8; 64], _>) = (pk.try_into(), sig.try_into()) else { return false };
    VerifyingKey::from_bytes(&pk).is_ok_and(|vk| vk.verify_strict(msg, &Signature::from_bytes(&sig)).is_ok())
}
fn pq_ok(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)): (Result<[u8; m::PK_LEN], _>, Result<[u8; m::SIG_LEN], _>) = (pk.try_into(), sig.try_into()) else { return false };
    m::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(msg, &sig, CTX_RECEIPT))
}

/// Verify a saved receipt FILE (closed JSON {v, note, ed, pq, proof}) against the two public keys (base64). Both signatures are always evaluated; both must pass.
pub fn verify(file: &str, ed_pk_b64: &str, pq_pk_b64: &str) -> Result<Fields, &'static str> {
    let (Ok(edk), Ok(pqk)) = (B64.decode(ed_pk_b64), B64.decode(pq_pk_b64)) else { return Err("keys"); };
    if edk.len() != 32 || pqk.len() != m::PK_LEN { return Err("keys"); }
    if file.len() > 16_000 { return Err("bad_file"); }
    let v: serde_json::Value = serde_json::from_str(file.trim_end()).map_err(|_| "bad_file")?;
    let o = v.as_object().ok_or("bad_file")?;
    if o.len() != 5 || o.get("v") != Some(&serde_json::json!(1)) { return Err("bad_file"); }
    let b = |n: &str| o.get(n).and_then(|x| x.as_str()).and_then(|x| B64.decode(x).ok()).ok_or("bad_file");
    let note = String::from_utf8(b("note")?).map_err(|_| "bad_file")?;
    let (ed, pq) = (b("ed")?, b("pq")?);
    let (e, p) = (ed_ok(&edk, note.as_bytes(), &ed), pq_ok(&pqk, note.as_bytes(), &pq));
    if !(e & p) { return Err("sig"); }
    let f = parse_note(&note)?;
    let arr = o.get("proof").and_then(|x| x.as_array()).filter(|a| a.len() <= 40).ok_or("bad_file")?;
    let mut path: Vec<[u8; 32]> = Vec::new();
    for x in arr { path.push(unhex32(x.as_str().ok_or("bad_file")?).ok_or("bad_file")?); }
    let (leaf, root) = (unhex32(&f.leaf_hex).ok_or("bad_note")?, unhex32(&f.root_hex).ok_or("bad_note")?);
    if root_from_path(&leaf, f.index as u64, f.size as u64, &path) != Some(root) { return Err("proof"); }
    Ok(f)
}

/// JSON verdict for the page: {"ok":true,case_no,request_id,index,size,root,sent_at,due_at} or {"ok":false,"why":"keys|bad_file|bad_note|sig|proof"}. Nothing else ever leaves.
pub fn verdict(file: &str, ed_pk_b64: &str, pq_pk_b64: &str) -> String {
    match verify(file, ed_pk_b64, pq_pk_b64) {
        Ok(f) => serde_json::json!({"ok": true, "case_no": f.case_no, "request_id": f.request_id, "index": f.index, "size": f.size, "root": f.root_hex, "sent_at": f.sent_at, "due_at": f.due_at}).to_string(),
        Err(w) => serde_json::json!({"ok": false, "why": w}).to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn golden() -> serde_json::Value { serde_json::from_str(include_str!("../tests/f4_receipt_golden.json")).unwrap() }
    #[test]
    fn the_server_context_equals_the_kernel_context() {
        let srv = include_str!("../../../server/founder/src/bridge_reader.rs");
        assert!(srv.contains(r#"pub const CTX_RECEIPT: &[u8] = b"anexo-bridge-receipt-v1";"#) && CTX_RECEIPT == b"anexo-bridge-receipt-v1");
        assert!(srv.contains(r#"const RECEIPT_LABEL: &str = "anexo-founder-receipt v1";"#) && LABEL == "anexo-founder-receipt v1");
    }
    #[test]
    fn a_receipt_made_by_the_server_code_verifies_in_the_kernel() {
        let g = golden(); let (f, e, p) = (g["file"].as_str().unwrap(), g["ed_pk"].as_str().unwrap(), g["pq_pk"].as_str().unwrap());
        let r = verify(f, e, p).unwrap();
        assert_eq!((r.case_no.as_str(), r.index, r.size), (g["case_no"].as_str().unwrap(), 3, 5));
        assert!(verdict(f, e, p).contains("\"ok\":true"));
    }
    #[test]
    fn a_changed_note_signature_path_or_key_is_refused() {
        let g = golden(); let (f, e, p) = (g["file"].as_str().unwrap(), g["ed_pk"].as_str().unwrap(), g["pq_pk"].as_str().unwrap());
        let mut v: serde_json::Value = serde_json::from_str(f).unwrap();
        let flip = |s: &str, at: usize| { let mut b = B64.decode(s).unwrap(); b[at] ^= 1; B64.encode(b) };
        let mut t = v.clone(); t["note"] = serde_json::json!(flip(v["note"].as_str().unwrap(), 30)); assert!(verify(&t.to_string(), e, p).is_err(), "changed note");
        let mut t = v.clone(); t["ed"] = serde_json::json!(flip(v["ed"].as_str().unwrap(), 3)); assert_eq!(verify(&t.to_string(), e, p).err(), Some("sig"), "Ed25519 half broken");
        let mut t = v.clone(); t["pq"] = serde_json::json!(flip(v["pq"].as_str().unwrap(), 9)); assert_eq!(verify(&t.to_string(), e, p).err(), Some("sig"), "ML-DSA half broken: one half alone is never enough");
        let first = v["proof"][0].as_str().unwrap().to_string(); v["proof"][0] = serde_json::json!(first.replace(&first[..1], if first.starts_with('0') { "1" } else { "0" }));
        assert_eq!(verify(&v.to_string(), e, p).err(), Some("proof"), "changed path");
        assert_eq!(verify(f, &flip(e, 1), p).err(), Some("sig"), "another Ed25519 key");
        assert_eq!(verify(f, e, &flip(p, 5)).err(), Some("sig"), "another ML-DSA key");
        assert_eq!(verify(f, "AAAA", p).err(), Some("keys"));
        assert_eq!(verify("{}", e, p).err(), Some("bad_file"));
        assert_eq!(verify(&format!("{} ", f.replace("\"v\":1", "\"v\":2")), e, p).err(), Some("bad_file"));
    }
    #[test]
    fn the_path_verifier_accepts_every_leaf_of_every_size_and_refuses_a_wrong_index() {
        let node = |a: &[u8], b: &[u8]| -> [u8; 32] { let mut h = Sha256::new(); h.update([1u8]); h.update(a); h.update(b); h.finalize().into() };
        let lf = |l: &[u8; 32]| -> [u8; 32] { let mut h = Sha256::new(); h.update([0u8]); h.update(l); h.finalize().into() };
        fn mth(l: &[[u8; 32]], node: &dyn Fn(&[u8], &[u8]) -> [u8; 32], lf: &dyn Fn(&[u8; 32]) -> [u8; 32]) -> [u8; 32] { if l.len() == 1 { return lf(&l[0]); } let mut k = 1; while k * 2 < l.len() { k *= 2; } node(&mth(&l[..k], node, lf), &mth(&l[k..], node, lf)) }
        fn path(m: usize, l: &[[u8; 32]], node: &dyn Fn(&[u8], &[u8]) -> [u8; 32], lf: &dyn Fn(&[u8; 32]) -> [u8; 32]) -> Vec<[u8; 32]> { if l.len() <= 1 { return vec![]; } let mut k = 1; while k * 2 < l.len() { k *= 2; } if m < k { let mut p = path(m, &l[..k], node, lf); p.push(mth(&l[k..], node, lf)); p } else { let mut p = path(m - k, &l[k..], node, lf); p.push(mth(&l[..k], node, lf)); p } }
        for n in 1usize..=17 {
            let leaves: Vec<[u8; 32]> = (0..n).map(|i| Sha256::digest([i as u8]).into()).collect();
            let root = mth(&leaves, &node, &lf);
            for i in 0..n {
                let p = path(i, &leaves, &node, &lf);
                assert_eq!(root_from_path(&leaves[i], i as u64, n as u64, &p), Some(root), "n={n} i={i}");
                if n > 1 { assert_ne!(root_from_path(&leaves[i], ((i + 1) % n) as u64, n as u64, &p), Some(root), "wrong index n={n} i={i}"); }
            }
        }
    }
}
