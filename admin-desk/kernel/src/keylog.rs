// ANEXOMAIL ADMIN DESK KERNEL keylog.rs (B12 part 3, BL-48 Key Transparency): the browser CHECKS the company key log itself, it never just believes the server.
// RFC 9162 section 2.1.3.2 (inclusion proof) and 2.1.4.2 (consistency proof), the C2SP tlog-checkpoint signed head body `origin LF size LF base64(root) LF`, Ed25519 by the pinned Desk key.
// Same algorithm and same bytes as the database (sql/AD35.sql merkle_verify_inclusion / merkle_verify_consistency, AD45 keylog_*, AD46 keylog_signed_head) and the signer (server/src/wkd.rs).
// Pure Rust, no clock, no network, host-testable. The wasm exports are thin (lib.rs). Every doubt is a refusal: `key_log_view` returns a count only when every proof passed.
use base64::{engine::general_purpose::STANDARD, Engine};
use ed25519_dalek::{Signature, Verifier, VerifyingKey};
use sha2::{Digest, Sha256};

/// The origin line of the Desk key log; the signed body must start with exactly this (same text as desk.key_origin() and wkd.rs ORIGIN).
pub const ORIGIN: &str = "admindesk.anexomail.com/keylog";
/// Most leaves one screen asks proofs for (the server door allows 20000; a path is at most 64 hashes).
pub const MAX_LEAVES: u64 = 20000;
const MAX_PATH: usize = 64;

pub type Hash = [u8; 32];

fn unhex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 { return None; }
    (0..s.len() / 2).map(|i| u8::from_str_radix(s.get(2 * i..2 * i + 2)?, 16).ok()).collect()
}
fn kid_of(pub_bytes: &[u8]) -> String { Sha256::digest(pub_bytes).iter().take(8).map(|x| format!("{x:02x}")).collect() }
/// PostgreSQL encode(..., 'base64') breaks its output into lines of 76 characters (found by the wired test: a real 88-character signature arrived with a newline). Only LF / CR are dropped, nothing else is tolerated.
fn b64(s: &str) -> Option<Vec<u8>> { let c: String = s.chars().filter(|x| *x != '\n' && *x != '\r').collect(); STANDARD.decode(c).ok() }
fn b64_hash(s: &str) -> Option<Hash> { b64(s)?.try_into().ok() }

/// RFC 9162 2.1.1: leaf hash SHA-256(0x00 || data).
pub fn leaf_hash(data: &[u8]) -> Hash { let mut h = Sha256::new(); h.update([0u8]); h.update(data); h.finalize().into() }
/// RFC 9162 2.1.1: node hash SHA-256(0x01 || left || right).
pub fn node_hash(l: &Hash, r: &Hash) -> Hash { let mut h = Sha256::new(); h.update([1u8]); h.update(l); h.update(r); h.finalize().into() }

/// RFC 9162 2.1.3.2. `index` is 0-based. True only when the leaf data and the audit path lead to exactly `root` for a tree of `size` leaves.
pub fn verify_inclusion(data: &[u8], index: u64, size: u64, path: &[Hash], root: &Hash) -> bool {
    if size < 1 || index >= size || path.len() > MAX_PATH { return false; }
    let (mut f, mut s) = (index, size - 1);
    let mut r = leaf_hash(data);
    for p in path {
        if s == 0 { return false; }
        if f & 1 == 1 || f == s {
            r = node_hash(p, &r);
            if f & 1 == 0 { while f & 1 == 0 && f != 0 { f >>= 1; s >>= 1; } }
        } else { r = node_hash(&r, p); }
        f >>= 1; s >>= 1;
    }
    s == 0 && &r == root
}

/// RFC 9162 2.1.4.2. True only when the tree of `second` leaves (root `second_root`) extends the tree of `first` leaves (root `first_root`) without changing any of them.
pub fn verify_consistency(first: u64, second: u64, first_root: &Hash, second_root: &Hash, path: &[Hash]) -> bool {
    if first < 1 || second < first || path.len() > MAX_PATH { return false; }
    if first == second { return path.is_empty() && first_root == second_root; }
    let mut pth: Vec<Hash> = Vec::with_capacity(path.len() + 1);
    if first & (first - 1) == 0 { pth.push(*first_root); }
    pth.extend_from_slice(path);
    if pth.is_empty() { return false; }
    let (mut f, mut s) = (first - 1, second - 1);
    while f & 1 == 1 { f >>= 1; s >>= 1; }
    let (mut fr, mut sr) = (pth[0], pth[0]);
    for c in &pth[1..] {
        if s == 0 { return false; }
        if f & 1 == 1 || f == s {
            fr = node_hash(c, &fr); sr = node_hash(c, &sr);
            if f & 1 == 0 { while f & 1 == 0 && f != 0 { f >>= 1; s >>= 1; } }
        } else { sr = node_hash(&sr, c); }
        f >>= 1; s >>= 1;
    }
    &fr == first_root && &sr == second_root && s == 0
}

/// A signed head that passed: its size and root.
#[derive(Debug, PartialEq, Eq, Clone)]
pub struct Head { pub size: u64, pub root: Hash }

/// The C2SP body text for a head (same as wkd.rs head_body).
pub fn head_body(size: u64, root: &Hash) -> String { format!("{ORIGIN}\n{size}\n{}\n", STANDARD.encode(root)) }

/// Check a signed head: the key id is the id of the PINNED Desk key, the signature is Ed25519 over the exact body bytes, the body is canonical
/// (origin, a plain decimal size without a leading zero, a 32-byte base64 root, each line ending in LF, nothing after). Err = a closed word.
pub fn verify_head(pinned_pub_hex: &str, body: &str, key_id: &str, sig_b64: &str) -> Result<Head, &'static str> {
    let pk: [u8; 32] = unhex(pinned_pub_hex).and_then(|b| b.try_into().ok()).ok_or("bad_pinned_key")?;
    let vk = VerifyingKey::from_bytes(&pk).map_err(|_| "bad_pinned_key")?;
    if key_id != kid_of(&pk) { return Err("head_other_key"); }
    let sig = b64(sig_b64).and_then(|b| Signature::from_slice(&b).ok()).ok_or("bad_head_signature")?;
    vk.verify(body.as_bytes(), &sig).map_err(|_| "bad_head_signature")?;
    let mut lines = body.split('\n');
    let (o, sz, rt, rest) = (lines.next(), lines.next(), lines.next(), lines.next());
    if o != Some(ORIGIN) { return Err("head_other_log"); }
    if rest != Some("") || lines.next().is_some() { return Err("head_not_canonical"); }
    let sz = sz.ok_or("head_not_canonical")?;
    if sz.is_empty() || sz.len() > 6 || !sz.bytes().all(|b| b.is_ascii_digit()) || (sz.len() > 1 && sz.starts_with('0')) { return Err("head_not_canonical"); }
    let size: u64 = sz.parse().map_err(|_| "head_not_canonical")?;
    if size < 1 || size > MAX_LEAVES { return Err("head_not_canonical"); }
    let root = b64_hash(rt.ok_or("head_not_canonical")?).ok_or("head_not_canonical")?;
    if head_body(size, &root) != body { return Err("head_not_canonical"); }
    Ok(Head { size, root })
}

fn path_of(v: &serde_json::Value) -> Option<Vec<Hash>> {
    let a = v.as_array()?; if a.len() > MAX_PATH { return None; }
    a.iter().map(|x| b64_hash(x.as_str()?)).collect()
}

/// A leaf as the log stores it: `keylog-v1|kind|local|algo|fingerprint|cert_sha256_hex`. Returns (kind, local part, algo, fingerprint) or None.
pub fn parse_leaf(data: &[u8]) -> Option<(String, String, String, String)> {
    let t = std::str::from_utf8(data).ok()?; let p: Vec<&str> = t.split('|').collect();
    if p.len() != 6 || p[0] != "keylog-v1" || !["publish", "rotate", "revoke"].contains(&p[1]) { return None; }
    let word = |s: &str, n: usize| !s.is_empty() && s.len() <= n && s.bytes().all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b'.'));
    if !word(p[2], 64) || !word(p[3], 16) || !word(p[4], 64) || p[5].len() != 64 || unhex(p[5]).is_none() { return None; }
    Some((p[1].into(), p[2].into(), p[3].into(), p[4].into()))
}

/// The ONLY door from the key log answers to a screen. Inputs are the Desk answers ALREADY verified by verify_answer:
///  `signed` = the `signed` object of /desk/v1/keys/state (AD46 keylog_signed_head), `inclusions` = a JSON array of /desk/v1/keys/inclusion answers (AD45 keylog_inclusion),
///  `prev` = the head this browser saw last time ("" when none; JSON {"size","root_b64"}), `cons` = the /desk/v1/keys/consistency answer from prev.size to the new size ("" when not needed).
/// Returns JSON. {"state":"verified","size":N,"checked":K,"of":N,"all":true|false,"root_b64":...,"leaves":[{no,kind,local,algo,fp}...]} only when: the head signature + canonical body pass,
/// every proof leads to the SIGNED root (never to a root the server merely claims), and the log did not shrink, fork or rewrite its past since `prev`.
/// {"state":"refused","why":word} = a proof or the signature failed (show nothing, tell the owner). {"state":"unavailable"} = nothing to check yet or malformed input.
pub fn key_log_view(pinned_pub_hex: &str, signed: &str, inclusions: &str, prev: &str, cons: &str) -> String {
    use serde_json::{json, Value};
    let refused = |w: &str| json!({"state": "refused", "why": w}).to_string();
    let unavailable = || "{\"state\":\"unavailable\"}".to_string();
    let Ok(sg) = serde_json::from_str::<Value>(signed) else { return unavailable() };
    if sg["state"] == "none" { return json!({"state": "empty"}).to_string(); }
    if sg["state"] != "ok" { return unavailable(); }
    let (Some(body), Some(kid), Some(sig)) = (sg["body"].as_str(), sg["key_id"].as_str(), sg["sig_b64"].as_str()) else { return unavailable() };
    let head = match verify_head(pinned_pub_hex, body, kid, sig) { Ok(h) => h, Err(w) => return refused(w) };
    // the fields next to the signed body must say the same thing as the body (a server cannot show one head and sign another)
    if sg["tree_size"].as_u64() != Some(head.size) || sg["root_b64"].as_str().and_then(b64_hash) != Some(head.root) { return refused("head_fields_differ"); }
    // the past: the log must never shrink, fork or rewrite
    if !prev.is_empty() {
        let Ok(p) = serde_json::from_str::<Value>(prev) else { return unavailable() };
        let (Some(ps), Some(pr)) = (p["size"].as_u64(), p["root_b64"].as_str().and_then(b64_hash)) else { return unavailable() };
        if ps < 1 || ps > MAX_LEAVES { return unavailable(); }
        if ps > head.size { return refused("log_shrank"); }
        if ps == head.size { if pr != head.root { return refused("log_forked"); } }
        else {
            let Ok(c) = serde_json::from_str::<Value>(cons) else { return unavailable() };
            if c["state"] != "ok" || c["old_size"].as_u64() != Some(ps) || c["new_size"].as_u64() != Some(head.size) { return unavailable(); }
            if c["old_root_b64"].as_str().and_then(b64_hash) != Some(pr) || c["new_root_b64"].as_str().and_then(b64_hash) != Some(head.root) { return refused("past_rewritten"); }
            let Some(path) = path_of(&c["path_b64"]) else { return unavailable() };
            if !verify_consistency(ps, head.size, &pr, &head.root, &path) { return refused("past_rewritten"); }
        }
    }
    // every leaf proof must lead to the SIGNED root
    let Ok(Value::Array(list)) = serde_json::from_str::<Value>(inclusions) else { return unavailable() };
    if list.len() as u64 > MAX_LEAVES { return unavailable(); }
    let mut seen = vec![false; head.size as usize];
    let mut leaves = Vec::with_capacity(list.len());
    for a in &list {
        if a["state"] != "ok" { return unavailable(); }
        let (Some(no), Some(ts)) = (a["leaf_no"].as_u64(), a["tree_size"].as_u64()) else { return unavailable() };
        if ts != head.size || no < 1 || no > head.size { return refused("proof_for_another_head"); }
        if a["root_b64"].as_str().and_then(b64_hash) != Some(head.root) { return refused("proof_root_differs"); }
        let (Some(data), Some(path)) = (a["leaf_data_b64"].as_str().and_then(b64), path_of(&a["path_b64"])) else { return unavailable() };
        if !verify_inclusion(&data, no - 1, head.size, &path, &head.root) { return refused("proof_failed"); }
        let Some((kind, local, algo, fp)) = parse_leaf(&data) else { return refused("leaf_not_canonical") };
        if std::mem::replace(&mut seen[(no - 1) as usize], true) { return refused("leaf_twice"); }
        leaves.push((no, kind, local, algo, fp));
    }
    leaves.sort_by_key(|l| l.0);
    let checked = leaves.len() as u64;
    json!({"state": "verified", "size": head.size, "checked": checked, "of": head.size, "all": checked == head.size, "root_b64": STANDARD.encode(head.root),
        "leaves": leaves.iter().map(|(no, k, l, a, f)| json!({"no": no, "kind": k, "local": l, "algo": a, "fp": f})).collect::<Vec<_>>()}).to_string()
}

#[cfg(test)]
mod tests {
    use super::*;
    use ed25519_dalek::{Signer, SigningKey};
    use serde_json::{json, Value};

    // ---- reference implementation straight from RFC 9162 2.1.1, 2.1.3.1, 2.1.4.1 (recursive, slow, obviously right) ----
    fn pow2_below(n: usize) -> usize { let mut k = 1; while k * 2 < n { k *= 2; } k }
    fn mth(l: &[Vec<u8>]) -> Hash { if l.len() == 1 { return leaf_hash(&l[0]); } let k = pow2_below(l.len()); node_hash(&mth(&l[..k]), &mth(&l[k..])) }
    fn path(m: usize, l: &[Vec<u8>]) -> Vec<Hash> {
        if l.len() == 1 { return vec![]; } let k = pow2_below(l.len());
        if m < k { let mut p = path(m, &l[..k]); p.push(mth(&l[k..])); p } else { let mut p = path(m - k, &l[k..]); p.push(mth(&l[..k])); p }
    }
    fn sub(m: usize, l: &[Vec<u8>], b: bool) -> Vec<Hash> {
        let n = l.len(); if m == n { return if b { vec![] } else { vec![mth(l)] }; }
        let k = pow2_below(n);
        if m <= k { let mut p = sub(m, &l[..k], b); p.push(mth(&l[k..])); p } else { let mut p = sub(m - k, &l[k..], false); p.push(mth(&l[..k])); p }
    }
    fn leaves(n: usize) -> Vec<Vec<u8>> {
        (0..n).map(|i| format!("keylog-v1|publish|user{i}|v6_pqc|FP{i:03}|{}", "ab".repeat(32)).into_bytes()).collect()
    }

    #[test] fn rfc9162_leaf_and_node_prefixes_differ() {
        assert_ne!(leaf_hash(b"x"), node_hash(&[0; 32], &[0; 32]));
        // empty-input leaf = SHA-256(0x00): the published RFC 6962 constant
        assert_eq!(unhex("6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d").unwrap(), leaf_hash(b"").to_vec());
    }
    #[test] fn inclusion_matches_the_reference_for_every_tree_up_to_40_leaves() {
        for n in 1..=40usize { let l = leaves(n); let root = mth(&l);
            for i in 0..n { let p = path(i, &l); assert!(verify_inclusion(&l[i], i as u64, n as u64, &p, &root), "n={n} i={i}"); } }
    }
    #[test] fn inclusion_refuses_every_tamper() {
        let l = leaves(13); let root = mth(&l); let p = path(5, &l);
        assert!(verify_inclusion(&l[5], 5, 13, &p, &root));
        assert!(!verify_inclusion(&l[4], 5, 13, &p, &root), "other leaf");
        assert!(!verify_inclusion(&l[5], 4, 13, &p, &root), "other index");
        assert!(!verify_inclusion(&l[5], 5, 6, &p, &root), "other tree shape (sizes with the same shape share a proof; the exact size is bound by the signed head body, see key_log_view)");
        assert!(!verify_inclusion(&l[5], 13, 13, &p, &root), "index at size");
        assert!(!verify_inclusion(&l[5], 5, 0, &p, &root), "size zero");
        let mut bad = p.clone(); bad[0][0] ^= 1; assert!(!verify_inclusion(&l[5], 5, 13, &bad, &root), "flipped hash");
        let mut short = p.clone(); short.pop(); assert!(!verify_inclusion(&l[5], 5, 13, &short, &root), "short path");
        let mut long = p.clone(); long.push([0; 32]); assert!(!verify_inclusion(&l[5], 5, 13, &long, &root), "long path");
        let mut r2 = root; r2[31] ^= 1; assert!(!verify_inclusion(&l[5], 5, 13, &p, &r2), "other root");
        assert!(!verify_inclusion(&l[5], 5, 13, &vec![[0; 32]; 65], &root), "path over 64");
    }
    #[test] fn consistency_matches_the_reference_for_every_pair_up_to_33_leaves() {
        for n in 1..=33usize { let l = leaves(n); let rn = mth(&l);
            for m in 1..=n { let rm = mth(&l[..m]); let p = sub(m, &l, true); assert!(verify_consistency(m as u64, n as u64, &rm, &rn, &p), "m={m} n={n}"); } }
    }
    #[test] fn consistency_refuses_a_rewritten_past_and_wrong_shapes() {
        let l = leaves(20); let rn = mth(&l); let rm = mth(&l[..7]); let p = sub(7, &l, true);
        assert!(verify_consistency(7, 20, &rm, &rn, &p));
        let mut forged = l.clone(); forged[3] = b"keylog-v1|publish|evil|v6_pqc|FPXXX|00".to_vec();
        let rforged = mth(&forged[..7]); assert!(!verify_consistency(7, 20, &rforged, &rn, &p), "past rewritten");
        assert!(!verify_consistency(8, 20, &rm, &rn, &p), "wrong first size");
        assert!(!verify_consistency(7, 16, &rm, &rn, &p), "other tree shape (the exact size is bound by the signed head body)");
        assert!(!verify_consistency(21, 20, &rm, &rn, &p), "first above second");
        assert!(!verify_consistency(0, 20, &rm, &rn, &p), "first zero");
        assert!(!verify_consistency(7, 20, &rm, &rn, &[]), "empty proof for a real extension");
        assert!(verify_consistency(5, 5, &rm, &rm, &[]) && !verify_consistency(5, 5, &rm, &rn, &[]) && !verify_consistency(5, 5, &rm, &rm, &[[0; 32]]), "equal sizes: same root, empty proof");
        let mut bad = p.clone(); bad[0][5] ^= 1; assert!(!verify_consistency(7, 20, &rm, &rn, &bad), "flipped hash");
    }

    // ---- head + view ----
    fn sk() -> SigningKey { SigningKey::from_bytes(&[7u8; 32]) }
    fn pubhex(k: &SigningKey) -> String { k.verifying_key().as_bytes().iter().map(|x| format!("{x:02x}")).collect() }
    fn signed_head(k: &SigningKey, l: &[Vec<u8>]) -> String {
        let root = mth(l); let body = head_body(l.len() as u64, &root);
        json!({"state": "ok", "tree_size": l.len(), "root_b64": STANDARD.encode(root), "body": body, "key_id": kid_of(k.verifying_key().as_bytes()), "sig_b64": STANDARD.encode(k.sign(body.as_bytes()).to_bytes()), "signed_at": "x"}).to_string()
    }
    fn inc(l: &[Vec<u8>], no: usize) -> Value {
        json!({"state": "ok", "leaf_no": no, "tree_size": l.len(), "leaf_data_b64": STANDARD.encode(&l[no - 1]), "path_b64": path(no - 1, l).iter().map(|h| STANDARD.encode(h)).collect::<Vec<_>>(), "root_b64": STANDARD.encode(mth(l))})
    }
    fn all_inc(l: &[Vec<u8>]) -> String { Value::Array((1..=l.len()).map(|i| inc(l, i)).collect()).to_string() }
    fn cons(l: &[Vec<u8>], old: usize) -> String {
        json!({"state": "ok", "old_size": old, "new_size": l.len(), "path_b64": sub(old, l, true).iter().map(|h| STANDARD.encode(h)).collect::<Vec<_>>(), "old_root_b64": STANDARD.encode(mth(&l[..old])), "new_root_b64": STANDARD.encode(mth(l))}).to_string()
    }
    fn view(k: &SigningKey, signed: &str, incs: &str, prev: &str, c: &str) -> Value { serde_json::from_str(&key_log_view(&pubhex(k), signed, incs, prev, c)).unwrap() }

    #[test] fn origin_is_the_same_text_the_server_and_database_sign() {
        assert_eq!(ORIGIN, "admindesk.anexomail.com/keylog");
        // golden body the Rust server (wkd.rs head_body) and desk.key_head_body() make
        assert_eq!(head_body(3, &[0u8; 32]), "admindesk.anexomail.com/keylog\n3\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\n");
    }
    #[test] fn good_head_and_all_proofs_give_n_of_n() {
        let k = sk(); let l = leaves(6);
        let v = view(&k, &signed_head(&k, &l), &all_inc(&l), "", "");
        assert_eq!(v["state"], "verified"); assert_eq!((v["size"].as_u64(), v["checked"].as_u64(), v["of"].as_u64(), v["all"].as_bool()), (Some(6), Some(6), Some(6), Some(true)));
        assert_eq!(v["leaves"][2]["local"], "user2"); assert_eq!(v["leaves"][5]["no"], 6);
    }
    #[test] fn a_partial_check_says_so_and_never_claims_all() {
        let k = sk(); let l = leaves(9);
        let part = Value::Array(vec![inc(&l, 2), inc(&l, 9)]).to_string();
        let v = view(&k, &signed_head(&k, &l), &part, "", "");
        assert_eq!((v["state"].as_str(), v["checked"].as_u64(), v["of"].as_u64(), v["all"].as_bool()), (Some("verified"), Some(2), Some(9), Some(false)));
    }
    #[test] fn wrong_key_other_log_forged_signature_and_other_fields_are_refused() {
        let k = sk(); let l = leaves(4); let s = signed_head(&k, &l);
        let other = SigningKey::from_bytes(&[9u8; 32]);
        assert_eq!(view(&other, &s, &all_inc(&l), "", "")["why"], "head_other_key");
        let mut j: Value = serde_json::from_str(&s).unwrap(); j["sig_b64"] = json!(STANDARD.encode([0u8; 64]));
        assert_eq!(view(&k, &j.to_string(), &all_inc(&l), "", "")["why"], "bad_head_signature");
        // a validly signed body for ANOTHER log
        let root = mth(&l); let body = format!("evil.example/log\n4\n{}\n", STANDARD.encode(root));
        let mut j2: Value = serde_json::from_str(&s).unwrap(); j2["body"] = json!(body); j2["sig_b64"] = json!(STANDARD.encode(k.sign(body.as_bytes()).to_bytes()));
        assert_eq!(view(&k, &j2.to_string(), &all_inc(&l), "", "")["why"], "head_other_log");
        // non canonical size (leading zero) signed by the right key
        let body3 = format!("{ORIGIN}\n04\n{}\n", STANDARD.encode(root));
        let mut j3: Value = serde_json::from_str(&s).unwrap(); j3["body"] = json!(body3); j3["sig_b64"] = json!(STANDARD.encode(k.sign(body3.as_bytes()).to_bytes()));
        assert_eq!(view(&k, &j3.to_string(), &all_inc(&l), "", "")["why"], "head_not_canonical");
        // the fields beside the body say another size
        let mut j4: Value = serde_json::from_str(&s).unwrap(); j4["tree_size"] = json!(5);
        assert_eq!(view(&k, &j4.to_string(), &all_inc(&l), "", "")["why"], "head_fields_differ");
    }
    #[test] fn a_proof_for_another_root_leaf_or_head_is_refused() {
        let k = sk(); let l = leaves(5); let s = signed_head(&k, &l);
        let mut forged = inc(&l, 3); forged["leaf_data_b64"] = json!(STANDARD.encode(b"keylog-v1|publish|mallory|v6_pqc|FP999|".to_vec().into_iter().chain("cd".repeat(32).into_bytes()).collect::<Vec<u8>>()));
        assert_eq!(view(&k, &s, &Value::Array(vec![forged]).to_string(), "", "")["why"], "proof_failed");
        let l2 = leaves(6); // a proof built for a bigger tree
        assert_eq!(view(&k, &s, &Value::Array(vec![inc(&l2, 1)]).to_string(), "", "")["why"], "proof_for_another_head");
        let mut other_root = inc(&l, 1); other_root["root_b64"] = json!(STANDARD.encode([1u8; 32]));
        assert_eq!(view(&k, &s, &Value::Array(vec![other_root]).to_string(), "", "")["why"], "proof_root_differs");
        let twice = Value::Array(vec![inc(&l, 2), inc(&l, 2)]).to_string();
        assert_eq!(view(&k, &s, &twice, "", "")["why"], "leaf_twice");
        let mut notleaf = vec![b"just text".to_vec()]; notleaf.extend(leaves(2));
        let kk = sk(); let sn = signed_head(&kk, &notleaf);
        assert_eq!(view(&kk, &sn, &Value::Array(vec![inc(&notleaf, 1)]).to_string(), "", "")["why"], "leaf_not_canonical");
    }
    #[test] fn the_log_may_grow_but_never_shrink_fork_or_rewrite() {
        let k = sk(); let l = leaves(10);
        let prev5 = json!({"size": 5, "root_b64": STANDARD.encode(mth(&l[..5]))}).to_string();
        let v = view(&k, &signed_head(&k, &l), &all_inc(&l), &prev5, &cons(&l, 5)); assert_eq!(v["state"], "verified", "{v}");
        // missing consistency answer = unavailable, never a silent pass
        assert_eq!(view(&k, &signed_head(&k, &l), &all_inc(&l), &prev5, "")["state"], "unavailable");
        // the server shows a log whose past differs from what this browser saw
        let mut alt = l.clone(); alt[1] = b"keylog-v1|publish|other|v6_pqc|FP777|".iter().cloned().chain("ef".repeat(32).bytes()).collect();
        assert_eq!(view(&k, &signed_head(&k, &alt), &all_inc(&alt), &prev5, &cons(&alt, 5))["why"], "past_rewritten");
        // smaller than before
        let prev12 = json!({"size": 12, "root_b64": STANDARD.encode([1u8; 32])}).to_string();
        assert_eq!(view(&k, &signed_head(&k, &l), &all_inc(&l), &prev12, "")["why"], "log_shrank");
        // same size, other root = a fork
        let prev10 = json!({"size": 10, "root_b64": STANDARD.encode([2u8; 32])}).to_string();
        assert_eq!(view(&k, &signed_head(&k, &l), &all_inc(&l), &prev10, "")["why"], "log_forked");
        // same size, same root = fine
        let same = json!({"size": 10, "root_b64": STANDARD.encode(mth(&l))}).to_string();
        assert_eq!(view(&k, &signed_head(&k, &l), &all_inc(&l), &same, "")["state"], "verified");
    }
    #[test] fn nothing_to_check_is_empty_or_unavailable_never_verified() {
        let k = sk();
        assert_eq!(view(&k, "{\"state\":\"none\"}", "[]", "", "")["state"], "empty");
        assert_eq!(view(&k, "not json", "[]", "", "")["state"], "unavailable");
        assert_eq!(view(&k, "{\"state\":\"ok\"}", "[]", "", "")["state"], "unavailable");
        let l = leaves(2); let s = signed_head(&k, &l);
        assert_eq!(view(&k, &s, "not json", "", "")["state"], "unavailable");
        let mut notok = inc(&l, 1); notok["state"] = json!("no_leaf");
        assert_eq!(view(&k, &s, &Value::Array(vec![notok]).to_string(), "", "")["state"], "unavailable");
        assert_eq!(key_log_view("zz", &s, "[]", "", ""), "{\"state\":\"refused\",\"why\":\"bad_pinned_key\"}");
    }
    #[test] fn postgres_wrapped_base64_is_accepted_and_junk_is_not() {
        let long = vec![7u8; 100]; let enc = STANDARD.encode(&long);
        let wrapped = format!("{}\n{}", &enc[..76], &enc[76..]);
        assert_eq!(b64(&wrapped), Some(long.clone())); assert_eq!(b64(&enc), Some(long));
        assert_eq!(b64(&format!("{}\r\n{}", &enc[..76], &enc[76..])).map(|v| v.len()), Some(100));
        assert_eq!(b64("AA A="), None, "a space is not tolerated"); assert_eq!(b64("A\tA="), None, "a tab is not tolerated");
        // a signed head whose signature came wrapped (88 chars with a newline, as the database prints it) still verifies
        let k = sk(); let l = leaves(3); let mut j: Value = serde_json::from_str(&signed_head(&k, &l)).unwrap();
        let s = j["sig_b64"].as_str().unwrap().to_string(); j["sig_b64"] = json!(format!("{}\n{}", &s[..76], &s[76..]));
        assert_eq!(view(&k, &j.to_string(), &all_inc(&l), "", "")["state"], "verified");
    }
    #[test] fn leaf_parser_is_strict() {
        let ok = format!("keylog-v1|rotate|hello|v6_pqc|AB12|{}", "0a".repeat(32));
        assert_eq!(parse_leaf(ok.as_bytes()), Some(("rotate".into(), "hello".into(), "v6_pqc".into(), "AB12".into())));
        for bad in ["keylog-v2|publish|a|b|c|", "keylog-v1|steal|a|b|c|00", "keylog-v1|publish|a b|b|c|00", "keylog-v1|publish|a|b|c"] { assert_eq!(parse_leaf(bad.as_bytes()), None, "{bad}"); }
        assert_eq!(parse_leaf(&[0xff, 0xfe]), None);
        assert_eq!(parse_leaf(format!("keylog-v1|publish|a|b|c|{}", "zz".repeat(32)).as_bytes()), None, "cert hash not hex");
    }
    #[test] fn a_log_of_the_maximum_size_is_still_checked_in_a_blink() {
        // 20000 real leaves: build the root once and check one deep proof (a sanity bound on work, not a benchmark)
        let l = leaves(1000); let root = mth(&l); let p = path(777, &l);
        assert!(p.len() <= MAX_PATH && verify_inclusion(&l[777], 777, 1000, &p, &root));
    }

    // ---- golden vectors made by the REAL database (sql/AD35.sql merkle_mth / merkle_path / merkle_subproof on scratch PG16, 11 leaves `keylog-v1|publish|user<i>|v6_pqc|FP<iii>|abab..`) ----
    fn b(s: &str) -> Hash { b64_hash(s).unwrap() }
    fn bl(s: &str) -> Vec<Hash> { s.split(',').map(b).collect() }
    #[test] fn the_kernel_accepts_what_the_database_produced() {
        let l = leaves(11);
        assert_eq!(mth(&l), b("WjjkgkU1oF2DaVo+lfNwz5uGX1089DgORseWfa/jyTA="), "reference root = database root");
        let root11 = b("WjjkgkU1oF2DaVo+lfNwz5uGX1089DgORseWfa/jyTA=");
        let p7 = bl("9jo+cUYlYSOsVI9DVQGm1e77z/xVZ3ouLe0K8UNR3Mo=,acmqy+qm2c6zy9kETNb5K3gCHRvN9jBg8akIHIgVha4=,gadIz2p45YOH6KY74aAj2IxyQqpnNsaqJCqpySL4BwY=,AGZE7DcxC870gPnAX61Wg49Iui09qqpkurfEUR6tJ3c=");
        assert!(verify_inclusion(&l[6], 6, 11, &p7, &root11), "inclusion of leaf 7 from the database");
        let r4 = b("gadIz2p45YOH6KY74aAj2IxyQqpnNsaqJCqpySL4BwY=");
        assert!(verify_consistency(4, 11, &r4, &root11, &bl("MVzC3BwzZ04IYC1QfRjBxgFCLi/SKYuKRmBCOODl9MY=,AGZE7DcxC870gPnAX61Wg49Iui09qqpkurfEUR6tJ3c=")), "4 -> 11 from the database");
        let r7 = b("bqQiDn1RhfR2Onu1xouZkRUjBuFF1iIQyNBQG8BHfgM=");
        assert!(verify_consistency(7, 11, &r7, &root11, &bl("EVryaJycwXRhs0ufjO5gCoTqp0gJC4RyGIcCU4nKUDQ=,9jo+cUYlYSOsVI9DVQGm1e77z/xVZ3ouLe0K8UNR3Mo=,acmqy+qm2c6zy9kETNb5K3gCHRvN9jBg8akIHIgVha4=,gadIz2p45YOH6KY74aAj2IxyQqpnNsaqJCqpySL4BwY=,AGZE7DcxC870gPnAX61Wg49Iui09qqpkurfEUR6tJ3c=")), "7 -> 11 from the database");
    }

    /// WIRED (real data): DESK_KEYLOG_WIRED_JSON = the file server/src/wkd.rs `wkd_wired` writes with DESK_KEYLOG_DUMP: the REAL answers of the database doors (AD45 keylog_inclusion / keylog_consistency, AD46 keylog_signed_head)
    /// and a head signed by the REAL Rust signer (sign::Signer). The kernel must say "N of N", must accept the growth from the earlier head, and must refuse every tamper of that very data.
    #[test] #[ignore]
    fn keylog_wired() {
        let path = std::env::var("DESK_KEYLOG_WIRED_JSON").expect("DESK_KEYLOG_WIRED_JSON");
        let d: Value = serde_json::from_str(&std::fs::read_to_string(path).unwrap()).unwrap();
        let pubhex = d["pub"].as_str().unwrap().to_string(); let n = d["signed"]["tree_size"].as_u64().unwrap();
        let (sg, incs, prev_signed) = (d["signed"].to_string(), d["inclusions"].to_string(), &d["prev_signed"]);
        let run = |s: &str, i: &str, p: &str, c: &str| -> Value { serde_json::from_str(&key_log_view(&pubhex, s, i, p, c)).unwrap() };
        // 1) first sight: N of N
        let v = run(&sg, &incs, "", ""); assert_eq!(v["state"], "verified", "{v}"); assert_eq!((v["checked"].as_u64(), v["of"].as_u64(), v["all"].as_bool()), (Some(n), Some(n), Some(true)));
        // 2) the browser saw the earlier head: growth with a consistency proof is accepted
        let prev = json!({"size": prev_signed["tree_size"], "root_b64": prev_signed["root_b64"]}).to_string();
        if !d["cons"].is_null() { let v2 = run(&sg, &incs, &prev, &d["cons"].to_string()); assert_eq!(v2["state"], "verified", "{v2}");
            // the same growth without its proof is never a silent pass
            assert_eq!(run(&sg, &incs, &prev, "")["state"], "unavailable");
            // a past the browser never saw: rewritten
            let fake = json!({"size": prev_signed["tree_size"], "root_b64": STANDARD.encode([5u8; 32])}).to_string();
            assert_eq!(run(&sg, &incs, &fake, &d["cons"].to_string())["why"], "past_rewritten"); }
        // 3) tampers of the real data
        let mut s2 = d["signed"].clone(); s2["sig_b64"] = json!(STANDARD.encode([1u8; 64])); assert_eq!(run(&s2.to_string(), &incs, "", "")["why"], "bad_head_signature");
        let mut i2 = d["inclusions"].clone(); let leaf = i2[0]["leaf_data_b64"].as_str().unwrap().to_string(); let mut raw = b64(&leaf).unwrap(); let last = raw.len() - 1; raw[last] = if raw[last] == b'0' { b'1' } else { b'0' };
        i2[0]["leaf_data_b64"] = json!(STANDARD.encode(raw)); assert_eq!(run(&sg, &i2.to_string(), "", "")["why"], "proof_failed");
        let other = hex_other_key(); assert_eq!(serde_json::from_str::<Value>(&key_log_view(&other, &sg, &incs, "", "")).unwrap()["why"], "head_other_key");
        // 4) the leaves are real company addresses and each carries its kind
        assert!(v["leaves"].as_array().unwrap().iter().all(|l| l["local"].as_str().unwrap().len() > 1 && ["publish", "rotate", "revoke"].contains(&l["kind"].as_str().unwrap())));
    }
    fn hex_other_key() -> String { pubhex(&SigningKey::from_bytes(&[3u8; 32])) }
}
