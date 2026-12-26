// RESOLUTION HUB KERNEL keycopy.rs (awam P7 K11.1 LV-13, 26 Dec 2026): the ONLY way from the attachment key copy answer to the screen. The browser checks everything itself, it never just believes the server:
//  1) Ed25519 by the pinned Hub key AND ML-DSA-65 (FIPS 204) by the pinned post-quantum key over the SAME bytes, both always demanded (no post-quantum pin = refused, never a quiet step down);
//  2) the method (and for a look back the days) this call asked for, and a fresh time; 3) SHA-256 AND SHA-512 of the exact text the database hashed, worked out again here;
//  4) the record may only grow: the browser keeps the last ledger head it saw (size and RFC 9162 root) and demands the consistency proof (keylog::verify_consistency, RFC 9162 2.1.4.2) that today's ledger starts with it.
//     Fewer lines = "record_shrank"; the same size with another root, or a proof that does not fit = "record_rewritten". A ledger written again from an old line can never pass, however long it is.
// A look back carries the head of that day and the proof that it is the beginning of today's record. Pure Rust, no clock, no network.
use crate::keylog::{verify_consistency, Hash};
use base64::{engine::general_purpose::STANDARD, Engine};
use ed25519_dalek::{Signature, Verifier, VerifyingKey};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};

/// The signing domain (Ed25519) and the FIPS 204 context (ML-DSA-65): the same text as the Hub server (server/src/keycopy.rs), used for nothing else.
pub const DOMAIN: &str = "anexo-hub-keycopy-v1";
/// The Hub signs at the moment it answers; two minutes covers a slow line and the same clock rule as every signed answer.
pub const FRESH: i64 = 120;
const MAX_TEXT: usize = 131_072;
/// The first line of the C2SP checkpoint text; the same text as AD85 cp.key_copy_checkpoint_text85.
pub const ORIGIN: &str = "anexomail.com/attachment-key-copy";

fn hex(b: &[u8]) -> String { b.iter().map(|x| format!("{x:02x}")).collect() }
fn unhex(s: &str) -> Option<Vec<u8>> { if s.len() % 2 != 0 { return None; } (0..s.len() / 2).map(|i| u8::from_str_radix(s.get(2 * i..2 * i + 2)?, 16).ok()).collect() }
fn no(why: &str) -> String { json!({"state": "refused", "why": why}).to_string() }
pub fn message(doc: &str) -> Vec<u8> { format!("{DOMAIN}\n{doc}").into_bytes() }
/// Both fingerprints of a text, worked out in the browser (the "Check both fingerprints" button and the check below use this one function).
pub fn fingerprints(text: &str) -> (String, String) { (hex(&Sha256::digest(text.as_bytes())), hex(&Sha512::digest(text.as_bytes()))) }
fn hexlen(v: &Value, n: usize) -> bool { v.as_str().is_some_and(|s| s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))) }

fn verify_pq(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    use fips204::ml_dsa_65 as m; use fips204::traits::{SerDes, Verifier};
    let (Ok(pk), Ok(sig)): (Result<[u8; m::PK_LEN], _>, Result<[u8; m::SIG_LEN], _>) = (pk.try_into(), sig.try_into()) else { return false };
    m::PublicKey::try_from_bytes(pk).is_ok_and(|k| k.verify(msg, &sig, DOMAIN.as_bytes()))
}
fn verify_ed(pk: &[u8], msg: &[u8], sig: &[u8]) -> bool {
    let (Ok(pk), Ok(sig)) = (<[u8; 32]>::try_from(pk), Signature::from_slice(sig)) else { return false };
    VerifyingKey::from_bytes(&pk).is_ok_and(|k| k.verify_strict(msg, &sig).is_ok() && k.verify(msg, &sig).is_ok())
}

fn hash(v: &Value) -> Option<Hash> { if !hexlen(v, 64) { return None; } unhex(v.as_str()?)?.try_into().ok() }
/// A checkpoint is whole when its text is exactly origin, size and base64 root of its own numbers, and its short mark is the beginning of its root.
fn checkpoint(c: &Value) -> Option<(u64, Hash)> {
    let (n, r) = (c["size"].as_u64()?, hash(&c["root256"])?); let h = hex(&r).to_uppercase();
    let mark = format!("{} {} {} {}", &h[0..4], &h[4..8], &h[8..12], &h[12..16]);
    (c["text"].as_str()? == format!("{ORIGIN}\n{n}\n{}\n", STANDARD.encode(r)) && c["mark"].as_str()? == mark && hexlen(&c["root512"], 128)).then_some((n, r))
}
/// Does the record of `new` start with the record of `old`? Ok, or the word of the refusal.
fn grew(old: (u64, Hash), new: (u64, Hash), c: &Value) -> Result<(), &'static str> {
    if new.0 < old.0 { return Err("record_shrank"); }
    if old.0 == 0 { return Ok(()); }
    if new.0 == old.0 { return if new.1 == old.1 { Ok(()) } else { Err("record_rewritten") }; }
    if c["seen"].as_u64() != Some(old.0) { return Err("other_question"); }
    let Some(path) = c["path"].as_array().filter(|p| p.len() <= 128).and_then(|p| p.iter().map(hash).collect::<Option<Vec<Hash>>>()) else { return Err("shape") };
    if verify_consistency(old.0, new.0, &old.1, &new.1, &path) { Ok(()) } else { Err("record_rewritten") }
}

/// `signed` = {"doc","ed","pq"} from the Hub; `want_days` 0 = the card of now, 1..=399 = a look back; `prev` = {"size","root256"} this browser kept ("" if none; the card only).
/// Returns {"state":"verified","body":{...},"text","sha256","sha512","answered_at","proved_from"} or {"state":"refused","why":word}. The body is parsed only after both signatures and both hashes passed.
pub fn view(pub_hex: &str, pq_pub_hex: &str, now: i64, want_days: i64, signed: &str, prev: &str) -> String {
    let Ok(s) = serde_json::from_str::<Value>(signed) else { return no("shape") };
    let (Some(doc), Some(ed), Some(pq)) = (s["doc"].as_str(), s["ed"].as_str().and_then(unhex), s["pq"].as_str().and_then(unhex)) else { return no("shape") };
    let (Some(pk), Some(qk)) = (unhex(pub_hex), unhex(pq_pub_hex).filter(|k| !k.is_empty())) else { return no("no_post_quantum_key") };
    let msg = message(doc);
    if !verify_ed(&pk, &msg, &ed) { return no("signature_ed25519"); }
    if !verify_pq(&qk, &msg, &pq) { return no("signature_ml_dsa_65"); }
    let Ok(d) = serde_json::from_str::<Value>(doc) else { return no("shape") };
    let Some(at) = d["answered_at"].as_i64() else { return no("shape") };
    if (now - at).abs() > FRESH { return no("stale"); }
    if d["method"] != if want_days > 0 { "as_of" } else { "card" } { return no("other_question"); }
    let Some(text) = d["text"].as_str().filter(|t| t.len() <= MAX_TEXT) else { return no("shape") };
    if !hexlen(&d["sha256"], 64) || !hexlen(&d["sha512"], 128) { return no("shape"); }
    let (a, b) = fingerprints(text);
    if d["sha256"] != a.as_str() || d["sha512"] != b.as_str() { return no("fingerprint"); }
    let Ok(body) = serde_json::from_str::<Value>(text) else { return no("shape") };
    let Some(head) = checkpoint(&body["checkpoint"]) else { return no("head") };
    let mut from = 0;
    if want_days > 0 {
        if body["schema"] != "ad85.past.v1" || body["days_back"].as_i64() != Some(want_days) { return no("other_question"); }
        let Some(then) = checkpoint(&body["then"]) else { return no("head") };
        if let Err(w) = grew(then, head, &body["checkpoint"]) { return no(w); }
        from = then.0;
    } else {
        if body["schema"] != "ad85.card.v1" { return no("other_question"); }
        // a ledger that verifies has as many lines as the tree; one that does not verify is drawn as broken by the card itself (ledger.broken), never hidden
        let Some(ok) = body["card"]["ledger"]["ok"].as_bool() else { return no("shape") };
        if ok && body["card"]["ledger"]["lines"].as_u64() != Some(head.0) { return no("head"); }
        if !prev.is_empty() {
            let Ok(p) = serde_json::from_str::<Value>(prev) else { return no("shape") };
            let (Some(n), Some(r)) = (p["size"].as_u64(), hash(&p["root256"])) else { return no("shape") };
            if let Err(w) = grew((n, r), head, &body["checkpoint"]) { return no(w); }
            from = n;
        }
    }
    json!({"state": "verified", "body": body, "text": text, "sha256": a, "sha512": b, "answered_at": at, "proved_from": from}).to_string()
}

/// The security@anexomail.com folder of the key copy notices (SQL E283, his 26 Dec 2026 06:29 word "FOLDER EK BANYE GA ... SIRF IS KI MAILS HOGI").
/// Same rules as the card: both signatures, method "mailbox", fresh, both fingerprints worked out here; then only security@anexomail.com and only this folder.
pub fn mailbox(pub_hex: &str, pq_pub_hex: &str, now: i64, signed: &str) -> String {
    let Ok(s) = serde_json::from_str::<Value>(signed) else { return no("shape") };
    let (Some(doc), Some(ed), Some(pq)) = (s["doc"].as_str(), s["ed"].as_str().and_then(unhex), s["pq"].as_str().and_then(unhex)) else { return no("shape") };
    let (Some(pk), Some(qk)) = (unhex(pub_hex), unhex(pq_pub_hex).filter(|k| !k.is_empty())) else { return no("no_post_quantum_key") };
    let msg = message(doc);
    if !verify_ed(&pk, &msg, &ed) { return no("signature_ed25519"); }
    if !verify_pq(&qk, &msg, &pq) { return no("signature_ml_dsa_65"); }
    let Ok(d) = serde_json::from_str::<Value>(doc) else { return no("shape") };
    let Some(at) = d["answered_at"].as_i64() else { return no("shape") };
    if (now - at).abs() > FRESH { return no("stale"); }
    if d["method"] != "mailbox" { return no("other_question"); }
    let Some(text) = d["text"].as_str().filter(|t| t.len() <= MAX_TEXT) else { return no("shape") };
    let (a, b) = fingerprints(text);
    if d["sha256"] != a.as_str() || d["sha512"] != b.as_str() { return no("fingerprint"); }
    let Ok(body) = serde_json::from_str::<Value>(text) else { return no("shape") };
    if body["schema"] != "e283.securitybox.v1" || body["mailbox"] != "security@anexomail.com" || body["folder"] != "Attachment key copy" || !body["mails"].is_array() { return no("other_question"); }
    json!({"state": "verified", "body": body, "sha256": a, "sha512": b, "answered_at": at}).to_string()
}

#[cfg(test)]
mod tests {
    use super::*;
    use ed25519_dalek::{Signer, SigningKey}; use fips204::{ml_dsa_65 as m, traits::{KeyGen, SerDes, Signer as PqSign}};
    struct K { ed: SigningKey, pq: m::PrivateKey, pubs: (String, String) }
    fn keys(n: u8) -> K { let ed = SigningKey::from_bytes(&[n; 32]); let (pk, pq) = m::KG::keygen_from_seed(&[n; 32]); let pubs = (hex(ed.verifying_key().as_bytes()), hex(&pk.into_bytes())); K { ed, pq, pubs } }
    fn sign(k: &K, doc: &str, ctx: &str) -> String { let msg = message(doc); json!({"doc": doc, "ed": hex(&k.ed.sign(&msg).to_bytes()), "pq": hex(&k.pq.try_sign(&msg, ctx.as_bytes()).unwrap())}).to_string() }
    use crate::keylog::{leaf_hash, node_hash};
    // a small RFC 9162 tree made here on its own (the database makes the real one)
    fn mth(l: &[Hash]) -> Hash { if l.len() == 1 { return l[0]; } let mut k = 1; while k * 2 < l.len() { k *= 2; } node_hash(&mth(&l[..k]), &mth(&l[k..])) }
    fn sub(m: usize, l: &[Hash], whole: bool) -> Vec<Hash> { if m == l.len() { return if whole { vec![] } else { vec![mth(l)] }; } let mut k = 1; while k * 2 < l.len() { k *= 2; } if m <= k { let mut p = sub(m, &l[..k], whole); p.push(mth(&l[k..])); p } else { let mut p = sub(m - k, &l[k..], false); p.push(mth(&l[..k])); p } }
    fn leaves(n: usize, changed: usize) -> Vec<Hash> { (1..=n).map(|i| leaf_hash(if i == changed { "another line".into() } else { format!("line {i}") }.as_bytes())).collect() }
    fn ck(l: &[Hash], seen: usize) -> Value { let r = mth(l); let h = hex(&r).to_uppercase(); json!({"size": l.len(), "root256": hex(&r), "root512": "ab".repeat(64), "text": format!("{ORIGIN}\n{}\n{}\n", l.len(), STANDARD.encode(r)), "mark": format!("{} {} {} {}", &h[0..4], &h[4..8], &h[8..12], &h[12..16]), "seen": seen, "path": if seen > 0 && seen <= l.len() { sub(seen, l, true).iter().map(|x| hex(x)).collect::<Vec<_>>() } else { vec![] }}) }
    fn body(l: &[Hash], seen: usize) -> Value { json!({"schema": "ad85.card.v1", "card": {"outcome": "not_ready", "ledger": {"ok": true, "lines": l.len()}}, "checkpoint": ck(l, seen)}) }
    fn docu(method: &str, b: &Value) -> Value { let t = b.to_string(); let (x, y) = fingerprints(&t); json!({"v": 1, "method": method, "answered_at": 1000, "text": t, "sha256": x, "sha512": y}) }
    fn run(k: &K, d: &Value, days: i64, prev: &str) -> Value { serde_json::from_str(&view(&k.pubs.0, &k.pubs.1, 1010, days, &sign(k, &d.to_string(), DOMAIN), prev)).unwrap() }
    fn kept(l: &[Hash]) -> String { json!({"size": l.len(), "root256": hex(&mth(l))}).to_string() }
    #[test] fn the_security_folder_verifies_and_is_never_a_card() {
        let k = keys(5); let o = keys(6);
        let b = json!({"schema": "e283.securitybox.v1", "mailbox": "security@anexomail.com", "folder": "Attachment key copy", "count": 1, "mails": [{"id": 1, "notice": 4, "level": "high", "state": "sent"}]});
        let d = docu("mailbox", &b); let run_m = |k: &K, d: &Value, pubs: &(String, String)| serde_json::from_str::<Value>(&mailbox(&pubs.0, &pubs.1, 1010, &sign(k, &d.to_string(), DOMAIN))).unwrap();
        assert_eq!(run_m(&k, &d, &k.pubs)["state"], "verified"); assert_eq!(run_m(&k, &d, &k.pubs)["body"]["mails"][0]["notice"], 4);
        assert_eq!(run_m(&k, &d, &o.pubs)["why"], "signature_ed25519"); assert_eq!(run_m(&k, &docu("card", &b), &k.pubs)["why"], "other_question");
        let mut x = b.clone(); x["mailbox"] = json!("ceo@anexomail.com"); assert_eq!(run_m(&k, &docu("mailbox", &x), &k.pubs)["why"], "other_question");
        let mut t = d.clone(); t["sha512"] = json!("0".repeat(128)); assert_eq!(run_m(&k, &t, &k.pubs)["why"], "fingerprint");
        assert_eq!(run(&k, &d, 0, "")["why"], "other_question", "the card view never takes the folder");
    }
    #[test] fn a_good_card_verifies_and_known_hashes_match_fips_180() {
        let v = run(&keys(5), &docu("card", &body(&leaves(7, 0), 0)), 0, ""); assert_eq!(v["state"], "verified", "{v}"); assert_eq!(v["body"]["card"]["outcome"], "not_ready"); assert_eq!(v["body"]["checkpoint"]["size"], 7);
        assert_eq!(fingerprints("abc").0, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"); assert!(fingerprints("abc").1.starts_with("ddaf35a193617abacc417349ae204131"));
    }
    #[test] fn both_signatures_are_always_demanded() {
        let (k, o) = (keys(5), keys(6)); let doc = docu("card", &body(&leaves(7, 0), 0)).to_string(); let good = sign(&k, &doc, DOMAIN);
        let v = |p: &str, q: &str, s: &str| serde_json::from_str::<Value>(&view(p, q, 1010, 0, s, "")).unwrap()["why"].clone();
        assert_eq!(v(&o.pubs.0, &k.pubs.1, &good), "signature_ed25519"); assert_eq!(v(&k.pubs.0, &o.pubs.1, &good), "signature_ml_dsa_65"); assert_eq!(v(&k.pubs.0, "", &good), "no_post_quantum_key");
        assert_eq!(v(&k.pubs.0, &k.pubs.1, &sign(&k, &doc, "anexo-desk-keylog-v1")), "signature_ml_dsa_65", "a key log signature can not stand in");
        let mut half: Value = serde_json::from_str(&good).unwrap(); half.as_object_mut().unwrap().remove("pq"); assert_eq!(v(&k.pubs.0, &k.pubs.1, &half.to_string()), "shape");
        let mut t: Value = serde_json::from_str(&good).unwrap(); t["doc"] = json!(doc.replace("not_ready", "not_reads")); assert_eq!(v(&k.pubs.0, &k.pubs.1, &t.to_string()), "signature_ed25519");
    }
    #[test] fn a_signed_answer_with_a_wrong_fingerprint_head_or_time_is_refused() {
        let k = keys(5); let l = leaves(7, 0); let why = |f: &dyn Fn(&mut Value)| { let mut d = docu("card", &body(&l, 0)); f(&mut d); run(&k, &d, 0, "")["why"].clone() };
        assert_eq!(why(&|d| d["text"] = json!(d["text"].as_str().unwrap().replace("ad85", "ad86"))), "fingerprint"); assert_eq!(why(&|d| d["sha512"] = json!("0".repeat(128))), "fingerprint"); assert_eq!(why(&|d| d["sha256"] = json!("x")), "shape");
        assert_eq!(why(&|d| d["answered_at"] = json!(800)), "stale"); assert_eq!(why(&|d| d["answered_at"] = json!(1200)), "stale"); assert_eq!(why(&|d| d["method"] = json!("as_of")), "other_question");
        let b = |f: &dyn Fn(&mut Value)| { let mut x = body(&l, 0); f(&mut x); run(&k, &docu("card", &x), 0, "")["why"].clone() };
        assert_eq!(b(&|x| x["checkpoint"]["size"] = json!(8)), "head"); assert_eq!(b(&|x| x["checkpoint"]["mark"] = json!("0000 0000 0000 0000")), "head"); assert_eq!(b(&|x| x["card"]["ledger"]["lines"] = json!(6)), "head"); assert_eq!(b(&|x| x["schema"] = json!("ad85.past.v1")), "other_question");
        let mut x = body(&l, 0); x["card"]["ledger"] = json!({"ok": false, "lines": 0}); assert_eq!(run(&k, &docu("card", &x), 0, "")["state"], "verified", "a broken ledger is drawn as broken, not hidden");
    }
    #[test] fn the_record_may_only_grow() {
        let k = keys(5);
        for old in 1..=9usize { for new in old..=12 { let v = run(&k, &docu("card", &body(&leaves(new, 0), old)), 0, &kept(&leaves(old, 0))); assert_eq!((v["state"].as_str(), v["proved_from"].as_u64()), (Some("verified"), Some(old as u64)), "{old} to {new}: {v}"); } }
        assert_eq!(run(&k, &docu("card", &body(&leaves(5, 0), 8)), 0, &kept(&leaves(8, 0)))["why"], "record_shrank"); assert_eq!(run(&k, &docu("card", &body(&leaves(8, 3), 8)), 0, &kept(&leaves(8, 0)))["why"], "record_rewritten");
        for new in [9usize, 12, 40] { assert_eq!(run(&k, &docu("card", &body(&leaves(new, 3), 8)), 0, &kept(&leaves(8, 0)))["why"], "record_rewritten", "a longer ledger with line 3 written again"); }
        assert_eq!(run(&k, &docu("card", &body(&leaves(12, 0), 0)), 0, &kept(&leaves(8, 0)))["why"], "other_question", "no proof was asked for"); assert_eq!(run(&k, &docu("card", &body(&leaves(8, 0), 0)), 0, "junk")["why"], "shape");
    }
    #[test] fn a_look_back_proves_its_day_and_answers_only_its_own_question() {
        let k = keys(5); let b = |changed| json!({"schema": "ad85.past.v1", "days_back": 3, "past": {"outcome": "healthy"}, "then": ck(&leaves(4, changed), 0), "checkpoint": ck(&leaves(9, 0), 4)}); let d = docu("as_of", &b(0));
        assert_eq!(run(&k, &d, 3, "")["proved_from"], 4); assert_eq!(run(&k, &d, 4, "")["why"], "other_question"); assert_eq!(run(&k, &d, 0, "")["why"], "other_question"); assert_eq!(run(&k, &docu("as_of", &b(2)), 3, "")["why"], "record_rewritten");
    }
}
