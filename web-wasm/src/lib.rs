//! ANEXOMAIL WASM KERNEL — ek kernel, andar modules (Rule 52). Rust async + Tokio (LocalSet) -> wasm32; WebTransport/QUIC browser ka, Rust usay chalata hai.
//! Naya client-side-heavy feature = naya module yahin + MODULES mein entry + VERSION bump. Bikhri hui wasm files nahi.
//!
//! ABI (version 1): sab kuch plain `extern "C"` — wasm-bindgen nahi. JS ke liye src/lib/kernel/ (loader + typed API).
//!   memory      : kernel_alloc/kernel_free (JS bytes andar rakhta hai), kernel_out_ptr/len (jawab bytes)
//!   sync modules: sha256_*, sniff_check, rank_run
//!   async       : kernel_tick (executor), kernel_host_complete (JS ka jawab), live_*, rpc_*
//!   JS imports  : env.host_wake / env.host_call / env.host_emit (sys.rs)
#![allow(async_fn_in_trait)] // Transport/Host/Sink sirf is crate ke andar, ek thread (LocalSet) — Send bound ki zaroorat nahi
pub mod answer;
pub mod answer9421;
pub mod ed;
pub mod exec;
pub mod filectx;
pub mod flive;
pub mod frame;
pub mod hash;
pub mod intent;
pub mod host;
pub mod live;
pub mod mailkey;
// the shared engine file pqckey_core names these at the crate root in its own tests
#[cfg(test)]
pub(crate) use mailkey::{pqclock_core, pqcsig_core};
#[cfg(feature = "founder")]
pub mod portable;
#[cfg(feature = "founder")]
#[path = "../../server/rust/checkpoint_core.rs"]
#[allow(dead_code)]
pub mod checkpoint;
#[cfg(feature = "founder")]
#[path = "../../server/rust/anchor_core.rs"]
#[allow(dead_code)]
pub mod anchor;
#[cfg(feature = "founder")]
pub mod action;
#[cfg(feature = "founder")]
pub mod lease;
#[cfg(feature = "founder")]
pub mod htmltext;
#[cfg(feature = "founder")]
pub mod kemopen;
#[cfg(feature = "founder")]
pub mod mailparse;
#[cfg(feature = "founder")]
pub mod mailledger;
#[cfg(feature = "founder")]
pub mod auditproof;
pub mod mldsa;
#[cfg(feature = "founder")]
#[path = "../../server/rust/merkle_core.rs"]
pub mod merkle;
pub mod rank;
#[cfg(feature = "founder")]
pub mod contacts;
pub mod rpc;
pub mod sniff;
pub mod sys;
#[cfg(feature = "founder")]
pub mod vault;
#[cfg(feature = "founder")]
pub mod keylog;
#[cfg(feature = "founder")]
pub mod receipt;
#[cfg(feature = "founder")]
pub mod httpsig;

use std::cell::{Cell, RefCell};
use std::collections::HashMap;
use std::rc::Rc;

pub const ABI: u32 = 1;
pub const VERSION: (u32, u32, u32) = (0, 31, 0);
/// Naam@module-version. Naya module ya badla hua module => yahan entry + VERSION bump (Cargo.toml bhi).
#[cfg(feature = "founder")]
pub const MODULES: &[&str] = &["sha256@1", "hmac@1", "sha512@1", "sniff@1", "rank@1", "live@1", "rpc@1", "intent@1", "filectx@1", "ed25519@1", "answer@1", "answer9421@1", "envelope@1", "envelope@2", "mldsa@1", "mailkey@1", "merkle@1", "merkle@2", "checkpoint@1", "anchor@1", "portable@1", "contacts@1", "mailledger@1", "kemopen@1", "vault@1", "keylog@1", "httpsig@1", "receipt@1", "mailparse@1", "auditproof@1", "action@1", "lease@1", "flive@1", "mailledger@1"];
#[cfg(not(feature = "founder"))]
pub const MODULES: &[&str] = &["sha256@1", "hmac@1", "sha512@1", "sniff@1", "rank@1", "live@1", "rpc@1", "intent@1", "filectx@1", "ed25519@1", "answer@1", "answer9421@1", "envelope@1", "envelope@2", "mldsa@1", "mailkey@1", "flive@1"];

thread_local! {
    static OUT: RefCell<Vec<u8>> = const { RefCell::new(Vec::new()) };
    static LIVES: RefCell<HashMap<u32, Live>> = RefCell::new(HashMap::new());
    static NEXT_LIVE: Cell<u32> = const { Cell::new(1) };
    static FLIVES: RefCell<HashMap<u32, Live>> = RefCell::new(HashMap::new());
}

struct Live {
    cfg: Rc<RefCell<live::Cfg>>,
    stop: Rc<Cell<bool>>,
}

fn set_out(b: Vec<u8>) -> u32 {
    OUT.with(|o| {
        let n = b.len() as u32;
        *o.borrow_mut() = b;
        n
    })
}

pub fn info_json() -> String {
    let mods = MODULES.iter().map(|m| format!("\"{m}\"")).collect::<Vec<_>>().join(",");
    format!("{{\"kernel\":\"anexo-kernel\",\"version\":\"{}.{}.{}\",\"abi\":{ABI},\"modules\":[{mods}]}}", VERSION.0, VERSION.1, VERSION.2)
}

/// SAFETY: JS ne `kernel_alloc` se di hui [ptr, ptr+len) memory dI hai.
unsafe fn bytes<'a>(ptr: u32, len: u32) -> &'a [u8] {
    if len == 0 { &[] } else { unsafe { std::slice::from_raw_parts(ptr as usize as *const u8, len as usize) } }
}
unsafe fn text<'a>(ptr: u32, len: u32) -> &'a str {
    std::str::from_utf8(unsafe { bytes(ptr, len) }).unwrap_or("")
}

/* ------------------------------------------------------------------ memory */
#[unsafe(no_mangle)]
pub extern "C" fn kernel_alloc(len: u32) -> u32 {
    let mut v: Vec<u8> = Vec::with_capacity(len.max(1) as usize);
    let p = v.as_mut_ptr();
    std::mem::forget(v);
    p as usize as u32
}
#[unsafe(no_mangle)]
pub extern "C" fn kernel_free(ptr: u32, len: u32) {
    if ptr != 0 {
        unsafe { drop(Vec::from_raw_parts(ptr as usize as *mut u8, 0, len.max(1) as usize)) }
    }
}
#[unsafe(no_mangle)]
pub extern "C" fn kernel_out_ptr() -> u32 {
    OUT.with(|o| o.borrow().as_ptr() as usize as u32)
}
#[unsafe(no_mangle)]
pub extern "C" fn kernel_out_len() -> u32 {
    OUT.with(|o| o.borrow().len() as u32)
}
#[unsafe(no_mangle)]
pub extern "C" fn kernel_abi() -> u32 {
    ABI
}
/// JSON {kernel, version, abi, modules[]} -> out buffer; length wapas.
#[unsafe(no_mangle)]
pub extern "C" fn kernel_info() -> u32 {
    set_out(info_json().into_bytes())
}

/* --------------------------------------------------------------- executor */
#[unsafe(no_mangle)]
pub extern "C" fn kernel_tick() {
    exec::tick();
}
#[unsafe(no_mangle)]
pub extern "C" fn kernel_host_complete(req_id: u32, status: i32, ptr: u32, len: u32) -> u32 {
    exec::complete(req_id, status, unsafe { bytes(ptr, len) }.to_vec()) as u32
}

/* ------------------------------------------------------------------ sha256 */
/// mailkey@1: make the device mail key. Status 0 = the key is in the out buffer.
#[unsafe(no_mangle)]
pub extern "C" fn mailkey_make(sp: u32, sl: u32, ap: u32, al: u32, created: u32) -> i32 {
    let seed = unsafe { bytes(sp, sl) };
    let addr = unsafe { text(ap, al) };
    match mailkey::make(seed, addr, created) {
        Ok(v) => {
            set_out(v);
            0
        }
        Err(e) => mailkey::code(e),
    }
}

/// mailkey@1: open a locked mail with the device secret subkey. Status 0 = the whole mail is in the out buffer.
#[unsafe(no_mangle)]
pub extern "C" fn mailkey_open(mp: u32, ml: u32, kp: u32, kl: u32) -> i32 {
    match mailkey::open(unsafe { bytes(mp, ml) }, unsafe { bytes(kp, kl) }) {
        Ok(v) => {
            set_out(v);
            0
        }
        Err(e) => mailkey::code(e),
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn sha256_new() -> u32 {
    hash::new_hasher()
}
#[unsafe(no_mangle)]
pub extern "C" fn sha256_update(h: u32, ptr: u32, len: u32) -> u32 {
    hash::update(h, unsafe { bytes(ptr, len) }) as u32
}
/// 32 bytes out buffer mein; wapas 32 (0 = bura handle).
#[unsafe(no_mangle)]
pub extern "C" fn sha256_finish(h: u32) -> u32 {
    match hash::finish(h) {
        Some(d) => set_out(d.to_vec()),
        None => 0,
    }
}
#[unsafe(no_mangle)]
pub extern "C" fn sha256_drop(h: u32) {
    hash::drop_hasher(h)
}

/* ------------------------------------------------- merkle@1 (F2c / step 5K) */
/// 1 = row hash + path lead to root, 0 = no (any malformed input too). Path text: `L:<64 hex>,R:<64 hex>,...` (empty = zero hops). All hex lowercase.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn merkle_verify(row: u32, rl: u32, path: u32, pl: u32, root: u32, ol: u32) -> u32 {
    merkle::verify_text(unsafe { text(row, rl) }, unsafe { text(path, pl) }, unsafe { text(root, ol) }) as u32
}

/* ------------------------------------------------- merkle@2 (G5a: RFC 9162 consistency proofs) */
/// 1 = the tree of `second` leaves (root `sr`) extends the tree of `first` leaves (root `fr`) without changing any of them, 0 = no (any malformed input too).
/// Roots: 64 lowercase hex. Proof text: `<64 hex>,<64 hex>,...` (empty only when first == second). The SIZES are bound by the signed seal (G5b), not by this check.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn merkle_consistency_verify(first: u32, second: u32, fr: u32, frl: u32, sr: u32, srl: u32, proof: u32, pl: u32) -> u32 {
    merkle::verify_consistency_text(first as u64, second as u64, unsafe { text(fr, frl) }, unsafe { text(sr, srl) }, unsafe { text(proof, pl) }) as u32
}

/* ------------------------------------------------- checkpoint@1 (G5b: C2SP signed note / tlog-checkpoint) */
/// 1 = the note is a well-formed, canonical checkpoint for (name, size, root), carrying a valid Ed25519 signature from the audit-log key `pub_hex`; 0 = anything else.
/// Strings: note (UTF-8 text), name (key name = origin), pub_hex / root_hex (64 lowercase hex), size (canonical decimal). The same Rust file the founder server signs and self-checks with.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn checkpoint_verify(note: u32, nl: u32, name: u32, nnl: u32, pk: u32, pkl: u32, size: u32, sl: u32, root: u32, rl: u32) -> u32 {
    let pkb = unsafe { text(pk, pkl) };
    let pub_bytes: Option<Vec<u8>> = (pkb.len() == 64).then(|| (0..32).filter_map(|i| u8::from_str_radix(&pkb[2 * i..2 * i + 2], 16).ok()).collect());
    let Some(pub_bytes) = pub_bytes.filter(|b| b.len() == 32) else { return 0 };
    checkpoint::verify_text(unsafe { text(note, nl) }, unsafe { text(name, nnl) }, pkb, unsafe { text(size, sl) }, unsafe { text(root, rl) },
        &|m, s| ed::verify(&pub_bytes, m, s)) as u32
}

/* ------------------------------------------------- anchor@1 (G5c: outside time anchors — RFC 3161 token / OpenTimestamps proof) */
/// kind 1 = RFC 3161 token, 2 = OpenTimestamps file; `ev` = the evidence as lowercase hex, `dg` = sha256 of the signed note (64 hex). 1 = the evidence really binds that digest (TSTInfo / commitment chain);
/// the claim is then in the out buffer (see `anchor::inspect`). 0 = anything else. The CMS signature is checked by the founder server (ring), not here: the kernel has no RSA/ECDSA.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn anchor_inspect(kind: u32, ev: u32, evl: u32, dg: u32, dgl: u32) -> u32 {
    match anchor::inspect(kind, unsafe { text(ev, evl) }, unsafe { text(dg, dgl) }) { Some(o) => { set_out(o.into_bytes()); 1 } None => { set_out(Vec::new()); 0 } }
}

/* ------------------------------------------------- answer9421@1 (AW-HTTPSIG, 22 Dec 2026): the LITERAL RFC 9421 response signature of an awam answer */
/// One packed input: 9 fields, each u32 LE length then bytes: ed_pub, pq_pub, path, nonce, body, content-digest, signature-input, signature, status (ASCII digits).
/// Returns answer9421::OK (0) or the reason code. Both members (Ed25519 AND ML-DSA-65) and both digests (SHA-256 AND SHA-512) are always checked.
#[unsafe(no_mangle)]
pub extern "C" fn answer9421_verify(ptr: u32, len: u32, now_s: u32, skew_s: u32) -> u32 {
    let b = unsafe { bytes(ptr, len) };
    let mut f: Vec<&[u8]> = Vec::with_capacity(9);
    let mut i = 0usize;
    while f.len() < 9 {
        let Some(l) = b.get(i..i + 4).map(|x| u32::from_le_bytes([x[0], x[1], x[2], x[3]]) as usize) else { return answer9421::MALFORMED };
        let Some(v) = b.get(i + 4..i + 4 + l) else { return answer9421::MALFORMED };
        f.push(v);
        i += 4 + l;
    }
    if i != b.len() { return answer9421::MALFORMED; }
    fn s(x: &[u8]) -> Option<&str> { std::str::from_utf8(x).ok() }
    let (Some(path), Some(nonce), Some(digest), Some(input), Some(signature), Some(status)) = (s(f[2]), s(f[3]), s(f[5]), s(f[6]), s(f[7]), s(f[8]).and_then(|t| t.parse::<u32>().ok())) else { return answer9421::MALFORMED };
    answer9421::verify(f[0], f[1], status, path, nonce, now_s as i64, skew_s as i64, f[4], digest, input, signature)
}

/* ------------------------------------------------- answer@1 (P4 AW-R52-A): the awam answer, Ed25519 AND ML-DSA-65 */
/// One packed input: 7 fields, each u32 LE length then bytes: ed_pub, pq_pub, method, path, nonce, body, header. Returns answer::OK (0) or the reason code.
#[unsafe(no_mangle)]
pub extern "C" fn answer_verify(ptr: u32, len: u32, now_s: u32, skew_s: u32) -> u32 {
    let b = unsafe { bytes(ptr, len) };
    let mut f: Vec<&[u8]> = Vec::with_capacity(7);
    let mut i = 0usize;
    while f.len() < 7 {
        let Some(l) = b.get(i..i + 4).map(|x| u32::from_le_bytes([x[0], x[1], x[2], x[3]]) as usize) else { return answer::MALFORMED };
        let Some(v) = b.get(i + 4..i + 4 + l) else { return answer::MALFORMED };
        f.push(v);
        i += 4 + l;
    }
    if i != b.len() { return answer::MALFORMED; }
    fn s(x: &[u8]) -> Option<&str> { std::str::from_utf8(x).ok() }
    let (Some(method), Some(path), Some(nonce), Some(header)) = (s(f[2]), s(f[3]), s(f[4]), s(f[6])) else { return answer::MALFORMED };
    answer::verify(f[0], f[1], method, path, nonce, now_s as i64, skew_s as i64, f[5], header)
}
/* ------------------------------------------------- ed25519 + envelope (F2b) */
/// 1 = signature sahi, 0 = nahi (kisi bhi wajah se). Strict verify.
#[unsafe(no_mangle)]
pub extern "C" fn ed25519_verify(pk: u32, pkl: u32, msg: u32, ml: u32, sig: u32, sl: u32) -> u32 {
    ed::verify(unsafe { bytes(pk, pkl) }, unsafe { bytes(msg, ml) }, unsafe { bytes(sig, sl) }) as u32
}
/// /founder/v1 jawab ki kachchi body verify (pinned key, ts window `skew_s`). Wapas code (ed::OK=0...).
/// Code 0 par out buffer = 8 bytes: data_start u32 LE, data_end u32 LE (body ke andar). JS sirf isi tukde ko parse kare.
#[unsafe(no_mangle)]
pub extern "C" fn envelope_verify(body: u32, len: u32, now_s: u32, skew_s: u32) -> u32 {
    match ed::envelope_verify(unsafe { bytes(body, len) }, now_s as i64, skew_s as i64) {
        Ok((s, e)) => { let mut o = (s as u32).to_le_bytes().to_vec(); o.extend((e as u32).to_le_bytes()); set_out(o); ed::OK }
        Err(c) => { set_out(Vec::new()); c }
    }
}

/* ------------------------------------------------------- mldsa@1 (K7 GAP 2 / S3b): ML-DSA-65 for browsers without WebCrypto ML-DSA */
/// Public key (1952 bytes in the out buffer) for a 32-byte seed. Returns the length, 0 = refused.
#[unsafe(no_mangle)]
pub extern "C" fn mldsa65_public(seed: u32, seedl: u32) -> u32 {
    match mldsa::public_key(unsafe { bytes(seed, seedl) }) { Some(pk) => set_out(pk), None => { set_out(Vec::new()); 0 } }
}
/// Signature (3309 bytes in the out buffer) over msg with the key of `seed`, hedged by 32 fresh bytes `rnd` from the browser. Returns the length, 0 = refused.
#[unsafe(no_mangle)]
pub extern "C" fn mldsa65_sign(seed: u32, seedl: u32, rnd: u32, rndl: u32, msg: u32, ml: u32) -> u32 {
    match mldsa::sign(unsafe { bytes(seed, seedl) }, unsafe { bytes(rnd, rndl) }, unsafe { bytes(msg, ml) }) { Some(s) => set_out(s), None => { set_out(Vec::new()); 0 } }
}
/// 1 = valid ML-DSA-65 signature, 0 = anything else.
#[unsafe(no_mangle)]
pub extern "C" fn mldsa65_verify(pk: u32, pkl: u32, msg: u32, ml: u32, sig: u32, sl: u32) -> u32 {
    mldsa::verify(unsafe { bytes(pk, pkl) }, unsafe { bytes(msg, ml) }, unsafe { bytes(sig, sl) }) as u32
}

/* ------------------------------------------------------- portable@1 (G5d part 3) */
/// 1 = the WHOLE portable-pin bundle holds (sha256 of the text, horizon + head Ed25519 notes, >= 2 different time-stamp authorities or Bitcoin, ONE RFC 9162 proof); 0 = anything else.
/// `text` = the canonical bundle text exactly as the server sent it, `sha` = the 64-hex sha256 the server committed to. The JSON report (passed steps, facts or the first problem) is in the out buffer either way.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn portable_verify(text_ptr: u32, text_len: u32, sha_ptr: u32, sha_len: u32) -> u32 {
    let (ok, rep) = portable::verify(unsafe { text(text_ptr, text_len) }, unsafe { text(sha_ptr, sha_len) });
    set_out(rep.into_bytes());
    ok as u32
}

/* ------------------------------------------------------- action@1 (J3) */
/// 1 = the action's canonical text, SHA-256 digest and WebAuthn challenge are exactly what the server claimed (same rules as SQL `_fp_canonical`); 0 = anything else. JSON report in the out buffer either way.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn action_check(ptr: u32, len: u32) -> u32 {
    let (ok, rep) = action::check(unsafe { text(ptr, len) });
    set_out(rep.into_bytes());
    ok as u32
}

/* ------------------------------------------------------- mailledger@1 (QUI-H3) */
/// 1 = every row of this page of the founder mail ledger re-hashes to its row_hash with the SQL formula, links to the row before it, and (if given) the server's claimed head is a real row; 0 = anything else.
/// JSON report (checked rows, last seq, head hash, or the first bad seq and the plain-language problem) in the out buffer either way.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn mail_ledger_check(ptr: u32, len: u32) -> u32 {
    let (ok, rep) = mailledger::check(unsafe { text(ptr, len) });
    set_out(rep.into_bytes());
    ok as u32
}

/* ------------------------------------------------------- vault@1 (FV3, founder security vault) */
/// FV3: the founder SECURITY VAULT in the one kernel. JSON in (see vault.rs `call`): seed, make, seal, open, prove, wipe. 1 = JSON answer in the out buffer; 0 = a closed reason word. The secret key never leaves the kernel.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn vault_call(ptr: u32, len: u32) -> u32 {
    let (ok, out) = vault::call(unsafe { text(ptr, len) });
    set_out(out);
    ok as u32
}

/* ------------------------------------------------------- keylog@1 (FV9, founder key transparency, copy of the Desk keylog.rs) */
/// FV9: the browser CHECKS the founder key log itself: RFC 9162 inclusion + consistency proofs and the Ed25519 AND ML-DSA-65 signed C2SP head. Input JSON {pub, pq_pub, signed, inclusions, prev, cons} (all strings, pq_pub "" = no post-quantum key pinned yet); the JSON verdict is in the out buffer, 1 = a verdict was made, 0 = bad input.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn keylog_view(ptr: u32, len: u32) -> u32 {
    let v: serde_json::Value = serde_json::from_str(unsafe { text(ptr, len) }).unwrap_or(serde_json::Value::Null);
    if !v.is_object() { set_out(Vec::new()); return 0; }
    let g = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("");
    set_out(keylog::key_log_view(g("pub"), g("pq_pub"), g("signed"), g("inclusions"), g("prev"), g("cons")).into_bytes());
    1
}

/* ------------------------------------------------------- receipt@1 (BL-29CC1-F4 F4-OPEN-2, Rule 52: the browser checks a money-matter receipt itself) */
/// Input JSON {file, ed_pk, pq_pk} (all strings, keys base64); JSON verdict out {"ok":true,...} or {"ok":false,"why":word}. 1 = verdict in the out buffer.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn receipt_verify(ptr: u32, len: u32) -> u32 {
    let v: serde_json::Value = serde_json::from_str(unsafe { text(ptr, len) }).unwrap_or(serde_json::Value::Null);
    let g = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("");
    set_out(receipt::verdict(g("file"), g("ed_pk"), g("pq_pk")).into_bytes());
    1
}

/* ------------------------------------------------------- httpsig@1 (FV-15, RFC 9421 hmac-sha512 for the founder vault doors, copy of the Desk wire.rs signer) */
/// FV-15: JSON in {token (64 hex), method, path, ct, nonce (32 hex), created (secs), body_hex}; JSON out {content-digest?, signature-input, signature}. 1 = JSON in the out buffer, 0 = a closed word.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn httpsig_headers(ptr: u32, len: u32) -> u32 {
    let v: serde_json::Value = serde_json::from_str(unsafe { text(ptr, len) }).unwrap_or(serde_json::Value::Null);
    let g = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("");
    let body: Vec<u8> = { let h = g("body_hex"); if h.len() % 2 != 0 || h.len() > 2_000_000 || !h.bytes().all(|b| b.is_ascii_hexdigit()) { set_out(b"bad_body".to_vec()); return 0; } (0..h.len() / 2).map(|i| u8::from_str_radix(&h[2 * i..2 * i + 2], 16).unwrap_or(0)).collect() };
    match httpsig::signature_headers(g("token"), g("method"), g("path"), g("ct"), g("nonce"), v.get("created").and_then(|x| x.as_i64()).unwrap_or(0), &body) {
        Ok(j) => { set_out(j.into_bytes()); 1 }
        Err(w) => { set_out(w.as_bytes().to_vec()); 0 }
    }
}

/* ------------------------------------------------------- kemopen@1 (DK-a) */
/// DK-a: open a post-quantum sealed mail inside the kernel. JSON in (hex): dk, x, pub, key_id, wrap, nonce, aad[], sealed. 1 = the plain bytes are in the out buffer; 0 = a plain-language reason is in the out buffer.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn kem_open(ptr: u32, len: u32) -> u32 {
    let (ok, out) = kemopen::open_json(unsafe { text(ptr, len) });
    set_out(out);
    ok as u32
}

/// DK3: make a device key pair from browser seeds (kemopen@1 keygen). 1 = hex JSON {dk, x, pub} in the out buffer; 0 = a plain reason.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn kem_keygen(ptr: u32, len: u32) -> u32 {
    let (ok, out) = kemopen::keygen_json(unsafe { text(ptr, len) });
    set_out(out);
    ok as u32
}

/// QC7b: seal bytes to the device's PUBLIC key from browser-supplied random values (kemopen@1 seal), byte-compatible with kem_open. 1 = hex JSON {wrap, nonce, sealed}; 0 = a plain reason.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn kem_seal(ptr: u32, len: u32) -> u32 {
    let (ok, out) = kemopen::seal_json(unsafe { text(ptr, len) });
    set_out(out);
    ok as u32
}

/* ------------------------------------------------------- mailparse@1 (DK-a) */
/// DK-a: read one raw mail (bytes in the kernel memory) -> JSON {"summary","view"} in the out buffer, length wapas. Never fails: an unreadable message still gives a summary "(unreadable message)".
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn mail_parse(ptr: u32, len: u32) -> u32 {
    set_out(mailparse::parse_json(unsafe { bytes(ptr, len) }).into_bytes())
}

/* ------------------------------------------------------- auditproof@1 (QUI-H4) */
/// 1 = the mail ledger row re-hashes, its founder_audit anchor row re-hashes (E102 formula), the anchor names this ledger row, and the RFC 6962 path leads to the named root; 0 = any step fails. JSON report either way.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn audit_anchor_check(ptr: u32, len: u32) -> u32 {
    let (ok, rep) = auditproof::check(unsafe { text(ptr, len) });
    set_out(rep.into_bytes());
    ok as u32
}

/// contacts@1 (Q-contacts-kernel): the address-book filter + frecency rank. JSON in, JSON out (kernel_out), length wapas. Twin of founder-web/src/book.ts.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn contacts_suggest(ptr: u32, len: u32) -> u32 {
    set_out(contacts::suggest_json(unsafe { text(ptr, len) }).into_bytes())
}

/* ------------------------------------------------------- lease@1 (J8c) */
/// 1 = the vault lease is good for this device right now (shape, serial, clock skew, monotonic time left); 0 = refused or expired. JSON report in the out buffer either way.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn lease_check(ptr: u32, len: u32) -> u32 {
    let (ok, rep) = lease::check(unsafe { text(ptr, len) });
    set_out(rep.into_bytes());
    ok as u32
}
/// Input JSON {local, half, device_id}; 1 = the 32-byte vault key (base64url) is in the out buffer, 0 = bad input.
#[cfg(feature = "founder")]
#[unsafe(no_mangle)]
pub extern "C" fn lease_vault_key(ptr: u32, len: u32) -> u32 {
    let v: serde_json::Value = serde_json::from_str(unsafe { text(ptr, len) }).unwrap_or(serde_json::Value::Null);
    let g = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("");
    match lease::vault_key(g("local"), g("half"), g("device_id")) { Some(k) => { set_out(k.into_bytes()); 1 } None => { set_out(Vec::new()); 0 } }
}

/* -------------------------------------------------------------- hmac-sha256 */
/// HMAC-SHA256(key, msg): 32 bytes out buffer mein; wapas 32.
#[unsafe(no_mangle)]
pub extern "C" fn hmac_sha256(kp: u32, kl: u32, mp: u32, ml: u32) -> u32 {
    set_out(hash::hmac_sha256(unsafe { bytes(kp, kl) }, unsafe { bytes(mp, ml) }).to_vec())
}
/// 1 = tag sahi (constant-time), 0 = nahi.
#[unsafe(no_mangle)]
pub extern "C" fn hmac_verify(kp: u32, kl: u32, mp: u32, ml: u32, tp: u32, tl: u32) -> u32 {
    hash::hmac_verify(unsafe { bytes(kp, kl) }, unsafe { bytes(mp, ml) }, unsafe { bytes(tp, tl) }) as u32
}

/* -------------------------------------------------------------- sha512@1 (13 Dec 2026: the answer seal, SHA-256 AND SHA-512) */
/// SHA-512 of the input: 64 bytes in the out buffer; returns 64.
#[unsafe(no_mangle)]
pub extern "C" fn sha512_digest(ptr: u32, len: u32) -> u32 {
    set_out(hash::sha512(unsafe { bytes(ptr, len) }).to_vec())
}
/// HMAC-SHA512(key, msg): 64 bytes in the out buffer; returns 64.
#[unsafe(no_mangle)]
pub extern "C" fn hmac_sha512(kp: u32, kl: u32, mp: u32, ml: u32) -> u32 {
    set_out(hash::hmac_sha512(unsafe { bytes(kp, kl) }, unsafe { bytes(mp, ml) }).to_vec())
}
/// 1 = the HMAC-SHA512 tag is right (constant time), 0 = not.
#[unsafe(no_mangle)]
pub extern "C" fn hmac512_verify(kp: u32, kl: u32, mp: u32, ml: u32, tp: u32, tl: u32) -> u32 {
    hash::hmac512_verify(unsafe { bytes(kp, kl) }, unsafe { bytes(mp, ml) }, unsafe { bytes(tp, tl) }) as u32
}

/* -------------------------------------------------------------- sniff/rank */
#[unsafe(no_mangle)]
pub extern "C" fn sniff_check(name_ptr: u32, name_len: u32, head_ptr: u32, head_len: u32) -> i32 {
    sniff::check(unsafe { text(name_ptr, name_len) }, unsafe { bytes(head_ptr, head_len) })
}
/// Indices (u32 LE, best-pehle) out buffer mein; wapas gintI.
#[unsafe(no_mangle)]
pub extern "C" fn rank_run(q_ptr: u32, q_len: u32, items_ptr: u32, items_len: u32, limit: u32) -> u32 {
    let idx = rank::rank(unsafe { text(q_ptr, q_len) }, unsafe { text(items_ptr, items_len) }, limit as usize);
    let n = idx.len() as u32;
    set_out(idx.iter().flat_map(|i| i.to_le_bytes()).collect());
    n
}

/* -------------------------------------------------------------------- intent (wada + deadline, paisa/waqt) */
/// Text mein wade dhoondo. `now_unix` UTC seconds, `tz_min` user ka UTC se farq. Jawab JSON bytes (kernel_out), length wapas.
#[unsafe(no_mangle)]
pub extern "C" fn intent_scan(ptr: u32, len: u32, now_unix: i64, tz_min: i32) -> u32 {
    set_out(intent::scan_json(unsafe { text(ptr, len) }, now_unix, tz_min).into_bytes())
}

/// Email ka waqt/paisa: words x recipients x rate (minor unit/ghanta). wpm 0 => default.
#[unsafe(no_mangle)]
pub extern "C" fn intent_cost(words: u32, recipients: u32, rate_minor_per_hour: u32, wpm: u32) -> u32 {
    set_out(intent::cost_json(words, recipients, rate_minor_per_hour, wpm).into_bytes())
}

/// Email text mein file ka zikr: {"mentions":[{phrase,query,explicit,latest}]} (kernel_out), length wapas.
#[unsafe(no_mangle)]
pub extern "C" fn filectx_scan(ptr: u32, len: u32) -> u32 {
    set_out(filectx::scan_json(unsafe { text(ptr, len) }).into_bytes())
}

/* -------------------------------------------------------------------- live */
#[unsafe(no_mangle)]
pub extern "C" fn live_start(url_ptr: u32, url_len: u32, tok_ptr: u32, tok_len: u32, seed: u32) -> u32 {
    let cfg = Rc::new(RefCell::new(live::Cfg { url: unsafe { text(url_ptr, url_len) }.to_string(), token: unsafe { text(tok_ptr, tok_len) }.to_string() }));
    let stop = Rc::new(Cell::new(false));
    let id = NEXT_LIVE.with(|n| {
        let id = n.get();
        n.set(id + 1);
        id
    });
    LIVES.with(|l| l.borrow_mut().insert(id, Live { cfg: cfg.clone(), stop: stop.clone() }));
    exec::spawn(async move {
        live::run(cfg, host::WtTransport::new, host::HostEnv::new(seed), host::HostSink, stop).await;
    });
    id
}
#[unsafe(no_mangle)]
pub extern "C" fn live_set_token(h: u32, tok_ptr: u32, tok_len: u32) {
    LIVES.with(|l| {
        if let Some(x) = l.borrow().get(&h) {
            x.cfg.borrow_mut().token = unsafe { text(tok_ptr, tok_len) }.to_string();
        }
    })
}
#[unsafe(no_mangle)]
pub extern "C" fn live_stop(h: u32) {
    LIVES.with(|l| {
        if let Some(x) = l.borrow_mut().remove(&h) {
            x.stop.set(true);
        }
    });
    exec::spawn(async {}); // ek tick: soye hue loop ko jagao
}

/* ------------------------------------------------------- flive@1 (K6.3, founder live over WebTransport) */
/// url = the full WebTransport url (https://host:4443/wt/live), token = the founder session token. Frames come back through host_emit (EMIT_FLIVE_*), already verified.
#[unsafe(no_mangle)]
pub extern "C" fn flive_start(url_ptr: u32, url_len: u32, tok_ptr: u32, tok_len: u32, seed: u32) -> u32 {
    let cfg = Rc::new(RefCell::new(live::Cfg { url: unsafe { text(url_ptr, url_len) }.to_string(), token: unsafe { text(tok_ptr, tok_len) }.to_string() }));
    let stop = Rc::new(Cell::new(false));
    let id = NEXT_LIVE.with(|n| {
        let id = n.get();
        n.set(id + 1);
        id
    });
    FLIVES.with(|l| l.borrow_mut().insert(id, Live { cfg: cfg.clone(), stop: stop.clone() }));
    let verify: Rc<dyn Fn(&[u8], i64, i64) -> Result<(usize, usize), u32>> = Rc::new(ed::envelope_verify);
    exec::spawn(async move {
        flive::run(cfg, host::WtTransport::new, host::HostEnv::new(seed), host::HostFSink, stop, verify).await;
    });
    id
}
#[unsafe(no_mangle)]
pub extern "C" fn flive_set_token(h: u32, tok_ptr: u32, tok_len: u32) {
    FLIVES.with(|l| {
        if let Some(x) = l.borrow().get(&h) {
            x.cfg.borrow_mut().token = unsafe { text(tok_ptr, tok_len) }.to_string();
        }
    })
}
#[unsafe(no_mangle)]
pub extern "C" fn flive_stop(h: u32) {
    FLIVES.with(|l| {
        if let Some(x) = l.borrow_mut().remove(&h) {
            x.stop.set(true);
        }
    });
    exec::spawn(async {}); // one tick: wake the sleeping loop
}

/* --------------------------------------------------------------------- rpc */
#[unsafe(no_mangle)]
pub extern "C" fn rpc_start(url_ptr: u32, url_len: u32, seed: u32) {
    rpc::start(unsafe { text(url_ptr, url_len) }, seed);
}
#[unsafe(no_mangle)]
pub extern "C" fn rpc_stop() {
    rpc::stop();
}
#[unsafe(no_mangle)]
pub extern "C" fn rpc_mark_down() {
    rpc::mark_down();
}
#[unsafe(no_mangle)]
pub extern "C" fn rpc_is_up() -> u32 {
    rpc::is_up() as u32
}
/// Jawab `host_emit(EMIT_RPC_DONE, call_id, status, bytes)` se aata hai.
#[unsafe(no_mangle)]
pub extern "C" fn rpc_call(call_id: u32, ptr: u32, len: u32) {
    rpc::call_bytes(call_id, unsafe { bytes(ptr, len) }.to_vec());
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn info_lists_every_module_and_matches_cargo() {
        let j = frame::flat_strings(&info_json()).unwrap();
        let ver = j.iter().find(|(k, _)| k == "version").unwrap().1.clone();
        assert_eq!(ver, env!("CARGO_PKG_VERSION"), "VERSION bump Cargo.toml ke saath");
        assert!(info_json().contains("\"abi\":1"));
        for m in ["sha256@1", "hmac@1", "sha512@1", "sniff@1", "rank@1", "live@1", "rpc@1", "intent@1", "filectx@1", "ed25519@1", "answer@1", "envelope@1", "envelope@2", "mldsa@1", "flive@1"] {
            assert!(info_json().contains(m), "{m}");
        }
        #[cfg(feature = "founder")]
        for m in ["merkle@1", "merkle@2", "checkpoint@1", "anchor@1", "portable@1", "mailledger@1", "action@1", "lease@1"] {
            assert!(info_json().contains(m), "{m}");
        }
        #[cfg(not(feature = "founder"))]
        for m in ["merkle@1", "mailledger@1", "lease@1", "vault@1"] {
            assert!(!info_json().contains(m), "slim kernel must not carry {m}");
        }
    }

    #[test]
    fn out_buffer_roundtrip() {
        assert_eq!(set_out(vec![1, 2, 3]), 3);
        assert_eq!(kernel_out_len(), 3);
    }
}
