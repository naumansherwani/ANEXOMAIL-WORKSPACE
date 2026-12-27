// anexo-org-witness — ORG-S2 (phase BL-AWAM-ORG, 11 Dec 2026). An INDEPENDENT program with its OWN keys. It does one thing: it asks the engine for the signed chain heads of company audit logs that it has not
// cosigned yet, CHECKS each one, and only then signs "at this time I saw this root for this size" with Ed25519 AND ML-DSA-65. The idea is the C2SP tlog-cosignature / tlog-witness model.
//
// What it checks before it signs (every check is a refusal that is written to its journal; nothing is signed on a doubt):
//   1. the head key is one it PINNED (the first key set it ever saw is pinned and written to its journal with the SHA-512 fingerprints it recomputed itself; any later key needs `pin <kid>` by a person);
//   2. BOTH head signatures (Ed25519 AND ML-DSA-65) verify with the pinned keys over the exact head text;
//   3. the SHA-512 seal the database computed is the seal this program computes from the same head;
//   4. what the server says about our previous cosignature is what OUR OWN state file says (the server cannot rewrite our past);
//   5. the new size is larger and the RFC 9162 consistency proof from the root we saw to the new root VERIFIES; the same size with the same root is only signed again (the server missed it);
//      a smaller size is a ROLLBACK (never signed); the same size with another root is an EQUIVOCATION (never signed: both signed heads are kept as evidence and the report goes to the engine).
// Its state (keys, token, pinned keys, the last head per company, the journal) lives in ONE folder (mode 700). The journal is a SHA-512 hash chain of everything it did; a damaged journal stops the program.
// Mirror: when ORG_WITNESS_MIRROR is set the folder is copied to our Hetzner Storage Box with rsync over SSH port 23 (a Storage Box cannot run programs, it only stores): so the journal and the last heads survive this server.
// Commands:  init | show | pin <kid> | run | once | journal-verify
// Settings (env, file /etc/anexomail/org-witness.env): ORG_WITNESS_NAME, ORG_WITNESS_KIND (own_server|storage_box), ORG_WITNESS_HOST, ORG_WITNESS_API (default http://127.0.0.1:3200),
//   ORG_WITNESS_STATE (default /var/lib/anexomail-org-witness), ORG_WITNESS_POLL_S (30), ORG_WITNESS_MIRROR (user@host:dir), ORG_WITNESS_MIRROR_KEY (ssh key path), ORG_WITNESS_MIRROR_PORT (23).
// The token is created by `init` (32 random bytes, mode 600, never printed); the server stores only its SHA-512.
#![allow(dead_code)]

#[path = "../../rust/merkle_core.rs"]
mod merkle_core;
#[path = "../../rust/orghead_core.rs"]
mod orghead_core;
#[path = "../../rust/orghead_journal.rs"]
mod orghead_journal;
#[path = "../../rust/orghead_sig.rs"]
mod orghead_sig;
#[path = "../../rust/vaultwit_core.rs"]
mod vaultwit_core;
#[path = "../../rust/wimse2_core.rs"]
mod wimse2_core;
#[path = "../../rust/wimse2_http.rs"]
mod wimse2_http;

use orghead_core as oc;
use orghead_journal as oj;
use orghead_sig as sg;
use vaultwit_core as vw;
use wimse2_core as w2;
use wimse2_http as wh;
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::path::{Path, PathBuf};
use std::time::Duration;

/* ------------------------------------------------------------------ small helpers */

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

fn num(v: &Value, k: &str) -> Option<u64> {
    v.get(k).and_then(|x| x.as_u64())
}

fn sha512_hex(b: &[u8]) -> String {
    oc::hex_encode(&Sha512::digest(b))
}

/// Write a file the safe way: a temporary file in the same folder, flushed to disk, then renamed over the old one (a power cut never leaves half a file).
fn write_atomic(path: &Path, bytes: &[u8], mode: u32) -> Result<(), String> {
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    let tmp = path.with_extension(format!("tmp{}", std::process::id()));
    let mut f = std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(mode).open(&tmp).map_err(|e| format!("cannot write {}: {e}", tmp.display()))?;
    f.write_all(bytes).map_err(|e| e.to_string())?;
    f.sync_all().map_err(|e| e.to_string())?;
    std::fs::rename(&tmp, path).map_err(|e| format!("cannot replace {}: {e}", path.display()))
}

/* ------------------------------------------------------------------ pure rules (tested) */

#[derive(Clone, Debug)]
pub struct Pinned {
    pub kid: String,
    pub ed_pub: String,
    pub pq_pub: String,
}

#[derive(Clone, Debug)]
pub struct Seen {
    pub size: u64,
    pub root: String,
}

#[derive(Debug, PartialEq, Eq)]
pub enum Plan {
    /// Sign (org, size, root). `verdict` says why it is allowed.
    Cosign { org: String, size: u64, root: String, verdict: oc::Verdict, seal512: String },
    /// Two signed heads for one size: report the root we saw before.
    Report { org: String, size: u64, seen_root: String },
    /// Never sign. `alarm` = worth a person's attention (a forged or odd head), not just a skipped duty.
    Skip { reason: &'static str, alarm: bool },
}

/// Everything a witness checks about one entry of the feed, in order. `pinned` = the keys it pinned; `seen` = its own state for this company.
pub fn evaluate(entry: &Value, pinned: &[Pinned], seen: Option<&Seen>) -> Plan {
    let org = st(entry, "org");
    let head = entry.get("head").cloned().unwrap_or(Value::Null);
    let size = num(&head, "tree_size").unwrap_or(0);
    let (root, last, kid, ed_sig, pq_sig) = (st(&head, "root"), st(&head, "last_hash"), st(&head, "kid"), st(&head, "ed_sig"), st(&head, "pq_sig"));
    let Some(msg) = oc::head_message(&org, size, &root, &last, &kid) else { return Plan::Skip { reason: "malformed_head", alarm: true } };
    // 1. a pinned key
    let Some(key) = pinned.iter().find(|k| k.kid == kid) else { return Plan::Skip { reason: "unknown_key", alarm: true } };
    // 2. both signatures
    if !sg::verify_pair(&key.ed_pub, &key.pq_pub, &msg, &ed_sig, &pq_sig, oc::HEAD_CTX) { return Plan::Skip { reason: "bad_head_signature", alarm: true }; }
    // 3. the SHA-512 seal
    let prev_seal = head.get("prev_seal512").and_then(|x| x.as_str());
    let Some(seal_text) = oc::seal_text(prev_seal, &org, size, &root, &last, &kid, &ed_sig, &pq_sig) else { return Plan::Skip { reason: "malformed_head", alarm: true } };
    let seal = sha512_hex(seal_text.as_bytes());
    if st(&head, "seal512") != seal { return Plan::Skip { reason: "seal_mismatch", alarm: true }; }
    // 4. what the server says about our past must be what we say
    let prev = entry.get("prev").filter(|p| !p.is_null());
    match (seen, prev) {
        (None, Some(_)) => return Plan::Skip { reason: "server_invents_our_past", alarm: true },
        (Some(s), Some(p)) => { if num(p, "tree_size") != Some(s.size) || st(p, "root") != s.root { return Plan::Skip { reason: "server_rewrites_our_past", alarm: true }; } }
        _ => {}
    }
    // 5. the rule of four cases
    let verdict = oc::witness_decide(seen.map(|s| (s.size, s.root.as_str())), size, &root);
    match verdict {
        oc::Verdict::Rollback => Plan::Skip { reason: "rollback", alarm: true },
        oc::Verdict::Equivocation => Plan::Report { org, size, seen_root: seen.map(|s| s.root.clone()).unwrap_or_default() },
        oc::Verdict::First | oc::Verdict::Resend => Plan::Cosign { org, size, root, verdict, seal512: seal },
        oc::Verdict::Advance => {
            let s = seen.expect("advance needs a previous head");
            let proof = entry.get("proof").cloned().unwrap_or(Value::Null);
            if proof.get("ok").and_then(|x| x.as_bool()) != Some(true) { return Plan::Skip { reason: "no_consistency_proof", alarm: true }; }
            let path: Option<Vec<merkle_core::H32>> = proof.get("path").and_then(|x| x.as_array()).map(|a| a.iter().map(|h| h.as_str().and_then(merkle_core::from_hex)).collect::<Option<Vec<_>>>()).unwrap_or(None);
            let (Some(path), Some(fr), Some(sr)) = (path, merkle_core::from_hex(&s.root), merkle_core::from_hex(&root)) else { return Plan::Skip { reason: "bad_proof_values", alarm: true } };
            if !merkle_core::verify_consistency(s.size, size, &fr, &sr, &path) { return Plan::Skip { reason: "consistency_failed", alarm: true }; }
            Plan::Cosign { org, size, root, verdict, seal512: seal }
        }
    }
}

/// The text of a cosignature body the engine accepts, signed with this witness' keys. `root` is the root THIS witness saw (for a report: the earlier one).
pub fn make_cosign_body(keys: &sg::Keys, name: &str, org: &str, size: u64, root: &str, time: i64) -> Option<Value> {
    let msg = oc::cosig_message(name, time, org, size, root)?;
    let (ed_sig, pq_sig) = sg::sign_pair(keys, &msg, oc::COSIG_CTX)?;
    if !sg::verify_pair(&oc::hex_encode(&keys.ed_pub), &oc::hex_encode(&keys.pq_pub), &msg, &ed_sig, &pq_sig, oc::COSIG_CTX) { return None; }   // verify before it leaves
    Some(json!({ "org": org, "size": size, "root": root, "time": time, "ed_sig": ed_sig, "pq_sig": pq_sig }))
}

/// The registration fingerprint of this witness (SQL: key_fp, 32 hex): first 16 bytes of SHA-256 over the Ed25519 key then the ML-DSA-65 key.
pub fn key_fp(keys: &sg::Keys) -> String {
    let mut h = Sha256::new();
    h.update(keys.ed_pub);
    h.update(keys.pq_pub);
    oc::hex_encode(&h.finalize()[..16])
}

/// The keys of a feed, recomputed locally: a key is accepted only when its SHA-512 fingerprint (as the server printed it) equals the one this program computes from the two public keys.
pub fn keys_from_feed(feed: &Value) -> Vec<Pinned> {
    let mut out = Vec::new();
    for k in feed.get("keys").and_then(|x| x.as_array()).cloned().unwrap_or_default() {
        let (kid, ed, pq) = (st(&k, "kid"), st(&k, "ed_pub"), st(&k, "pq_pub"));
        let (Some(e), Some(p)) = (oc::hex_decode(&ed), oc::hex_decode(&pq)) else { continue };
        if e.len() != 32 || p.len() != 1952 || sg::kid_of(&e, &p) != kid { continue; }
        let mut both = e.clone();
        both.extend_from_slice(&p);
        if sha512_hex(&both) != st(&k, "fp512") { continue; }
        out.push(Pinned { kid, ed_pub: ed, pq_pub: pq });
    }
    out
}

/* ------------------------------------------------------------------ configuration and state */

struct Cfg {
    name: String,
    kind: String,
    host: String,
    api: String,
    state: PathBuf,
    poll_s: u64,
    mirror: Option<String>,
    mirror_key: Option<String>,
    mirror_port: String,
}

fn env(name: &str) -> String {
    std::env::var(name).unwrap_or_default().trim().to_string()
}

fn config() -> Result<Cfg, String> {
    let name = env("ORG_WITNESS_NAME").to_ascii_lowercase();
    if !oc::witness_name_ok(&name) { return Err("ORG_WITNESS_NAME is missing or has a bad shape".into()); }
    let kind = env("ORG_WITNESS_KIND");
    if kind != "own_server" && kind != "storage_box" { return Err("ORG_WITNESS_KIND must be own_server or storage_box".into()); }
    let host = env("ORG_WITNESS_HOST").to_ascii_lowercase();
    let host_ok = if kind == "own_server" { host.ends_with(".anexomail.com") && host.len() > 14 } else { host.ends_with(".your-storagebox.de") };
    if !host_ok { return Err("ORG_WITNESS_HOST must be a host of our own: *.anexomail.com (own_server) or *.your-storagebox.de (storage_box)".into()); }
    let api = { let a = env("ORG_WITNESS_API"); if a.is_empty() { "http://127.0.0.1:3200".to_string() } else { a.trim_end_matches('/').to_string() } };
    let local = api.starts_with("http://127.0.0.1") || api.starts_with("http://localhost") || api.starts_with("http://[::1]");
    if !api.starts_with("https://") && !local { return Err("ORG_WITNESS_API must be https:// (plain http only for this machine)".into()); }
    let state: PathBuf = { let s = env("ORG_WITNESS_STATE"); if s.is_empty() { "/var/lib/anexomail-org-witness".into() } else { s.into() } };
    let poll_s = env("ORG_WITNESS_POLL_S").parse::<u64>().unwrap_or(30).clamp(5, 3600);
    let mirror = Some(env("ORG_WITNESS_MIRROR")).filter(|s| !s.is_empty());
    let mirror_key = Some(env("ORG_WITNESS_MIRROR_KEY")).filter(|s| !s.is_empty());
    let mirror_port = { let p = env("ORG_WITNESS_MIRROR_PORT"); if p.chars().all(|c| c.is_ascii_digit()) && !p.is_empty() { p } else { "23".into() } };
    Ok(Cfg { name, kind, host, api, state, poll_s, mirror, mirror_key, mirror_port })
}

fn ensure_dir(p: &Path) -> Result<(), String> {
    std::fs::create_dir_all(p).map_err(|e| format!("cannot make {}: {e}", p.display()))?;
    use std::os::unix::fs::PermissionsExt;
    std::fs::set_permissions(p, std::fs::Permissions::from_mode(0o700)).map_err(|e| e.to_string())
}

fn token_path(c: &Cfg) -> PathBuf {
    c.state.join("token")
}

fn load_token(c: &Cfg) -> Option<String> {
    std::fs::read_to_string(token_path(c)).ok().map(|s| s.trim().to_string()).filter(|t| oc::token_ok(t))
}

fn make_token(c: &Cfg) -> Result<(), String> {
    if load_token(c).is_some() { return Ok(()); }
    use std::io::Read;
    let mut b = [0u8; 32];
    std::fs::File::open("/dev/urandom").and_then(|mut f| f.read_exact(&mut b)).map_err(|e| format!("no random bytes: {e}"))?;
    write_atomic(&token_path(c), format!("wt1.{}\n", oc::hex_encode(&b)).as_bytes(), 0o600)
}

fn load_keys(c: &Cfg) -> Result<sg::Keys, String> {
    sg::load_keys_from(&c.state).ok_or_else(|| "the key seeds cannot be read or made".to_string())
}

fn pinned_path(c: &Cfg) -> PathBuf {
    c.state.join("pinned.json")
}

fn load_pinned(c: &Cfg) -> Vec<Pinned> {
    let Ok(txt) = std::fs::read_to_string(pinned_path(c)) else { return vec![] };
    let v: Value = serde_json::from_str(&txt).unwrap_or(Value::Null);
    v.get("keys").and_then(|x| x.as_array()).map(|a| a.iter().map(|k| Pinned { kid: st(k, "kid"), ed_pub: st(k, "ed_pub"), pq_pub: st(k, "pq_pub") }).filter(|k| oc::kid_ok(&k.kid)).collect()).unwrap_or_default()
}

fn save_pinned(c: &Cfg, keys: &[Pinned]) -> Result<(), String> {
    let v = json!({ "keys": keys.iter().map(|k| json!({ "kid": k.kid, "ed_pub": k.ed_pub, "pq_pub": k.pq_pub })).collect::<Vec<_>>() });
    write_atomic(&pinned_path(c), v.to_string().as_bytes(), 0o600)
}

fn seen_path(c: &Cfg, org: &str) -> PathBuf {
    c.state.join("seen").join(format!("{org}.json"))
}

fn load_seen(c: &Cfg, org: &str) -> Option<Seen> {
    if !oc::is_uuid(org) { return None; }
    let v: Value = serde_json::from_str(&std::fs::read_to_string(seen_path(c, org)).ok()?).ok()?;
    Some(Seen { size: num(&v, "size")?, root: st(&v, "root") }).filter(|s| oc::is_hex_len(&s.root, 64))
}

fn save_seen(c: &Cfg, org: &str, size: u64, root: &str, seal512: &str) -> Result<(), String> {
    ensure_dir(&c.state.join("seen"))?;
    write_atomic(&seen_path(c, org), json!({ "size": size, "root": root, "seal512": seal512, "at": now_s() }).to_string().as_bytes(), 0o600)
}

/* ------------------------------------------------------------------ talking to the engine */

fn client() -> Result<reqwest::Client, String> {
    reqwest::Client::builder().timeout(Duration::from_secs(25)).redirect(reqwest::redirect::Policy::none()).build().map_err(|e| e.to_string())
}

/* ------------------------------------------------------------------ K11.4: WIMSE, no shared secret (his 28 Dec 2026 word) */
// The witness has its OWN WIMSE key pair (Ed25519 AND ML-DSA-65, folder wimse/ inside the state folder, mode 600, never the cosign keys).
// It asks the engine for a Workload Identity Token by signing the request with its REGISTERED cosign keys, then signs every call with the
// WIMSE keys (two RFC 9421 signatures, draft-ietf-wimse-http-signature-09) and checks the engine's signed answer, bound to its own nonce.
// The engine keys it trusts are pinned the first time (wimse-pin.json, the same trust-on-first-use as the head keys) and never change
// silently. An engine without the mesh (not installed yet) answers 404 and the old token is used until it is there.

struct Held { wit: String, exp: i64, engine_ed: Vec<u8>, engine_pq_sha256: String }
static HELD: std::sync::Mutex<Option<Held>> = std::sync::Mutex::new(None);

fn wimse_keys(c: &Cfg) -> Option<sg::Keys> { sg::load_keys_from(&c.state.join("wimse")) }

fn pin_path(c: &Cfg) -> PathBuf { c.state.join("wimse-pin.json") }

/// The engine keys of the answer must be the pinned ones (the first answer pins them).
fn pin_check(c: &Cfg, issuer_ed: &str, engine_ed: &str, engine_pq_sha256: &str) -> Result<(), String> {
    let now = json!({ "issuer_ed_pub": issuer_ed, "engine_ed_pub": engine_ed, "engine_pq_sha256": engine_pq_sha256 });
    match std::fs::read_to_string(pin_path(c)).ok().and_then(|t| serde_json::from_str::<Value>(&t).ok()) {
        Some(p) if p == now => Ok(()),
        Some(_) => Err("the engine offered other WIMSE keys than the pinned ones (refused; a person must check and remove wimse-pin.json)".into()),
        None => write_atomic(&pin_path(c), now.to_string().as_bytes(), 0o600),
    }
}

/// A fresh identity token, or None when the engine has no mesh yet. An Err is a real refusal (journaled by the caller).
async fn wimse_identity(c: &Cfg, http: &reqwest::Client) -> Result<Option<()>, String> {
    if HELD.lock().map(|g| g.as_ref().map(|h| !w2::renew_due(h.exp, now_s())).unwrap_or(false)).unwrap_or(false) { return Ok(Some(())); }
    // AUDIT 28 Dec: a renewal that fails (the engine restarts for a moment) must not throw away an identity that is still inside its time
    let still_good = || HELD.lock().map(|g| g.as_ref().map(|h| h.exp > now_s() + w2::CLOCK_SKEW).unwrap_or(false)).unwrap_or(false);
    match wimse_renew(c, http).await {
        Ok(v) => Ok(v),
        Err(_) if still_good() => Ok(Some(())),
        Err(e) => Err(e),
    }
}

/// True once this witness ever held a WIMSE identity (the pin file exists). From then on a "not here" answer is a refusal, never a way back.
fn mesh_seen(c: &Cfg) -> bool { pin_path(c).exists() }

async fn wimse_renew(c: &Cfg, http: &reqwest::Client) -> Result<Option<()>, String> {
    let cosign = load_keys(c)?;
    let wk = wimse_keys(c).ok_or("the WIMSE key seeds cannot be read or made")?;
    let workload = w2::witness_workload(&c.name).ok_or("the witness name has no workload shape")?;
    let nonce = wh::nonce().ok_or("no random bytes")?;
    let created = now_s();
    let (ed_hex, pq_hex) = (oc::hex_encode(&wk.ed_pub), oc::hex_encode(&wk.pq_pub));
    let text = w2::wit_request_text(&c.name, &workload, &ed_hex, &wh::sha256_hex(&wk.pq_pub), created, &nonce);
    let (ed_sig, pq_sig) = sg::sign_pair(&cosign, &text, w2::WIT_REQ_CTX).ok_or("signing failed")?;
    let r = http.post(format!("{}/rpc/wimse.wit", c.api)).header("x-witness", &c.name)
        .json(&json!({ "input": { "ed_pub": ed_hex, "pq_pub": pq_hex, "created": created, "nonce": nonce, "ed_sig": ed_sig, "pq_sig": pq_sig } }))
        .send().await.map_err(|e| format!("the engine cannot be reached: {e}"))?;
    let status = r.status().as_u16();
    let body: Value = r.json().await.unwrap_or(Value::Null);
    // AUDIT 28 Dec (downgrade): before the mesh was ever seen, 404 means an older engine and the old token is used. After the first
    // identity, a 404 is NEVER a way back to the token: whoever answers 404 in the engine's place gets a refusal, not a weaker login.
    if status == 404 {
        return if mesh_seen(c) { Err("the engine says it has no identity door, but this witness already moved to WIMSE (refused, no way back to the token)".into()) } else { Ok(None) };
    }
    if status != 200 { return Err(format!("the identity was refused: {status} {}", body.pointer("/error/code").and_then(|x| x.as_str()).unwrap_or("?"))); }
    let d = body.pointer("/result/data").cloned().unwrap_or(Value::Null);
    let (wit, issuer_ed, engine_ed, engine_pq) = (st(&d, "wit"), st(&d, "issuer_ed_pub"), st(&d, "engine_ed_pub"), st(&d, "engine_pq_sha256"));
    let iss = oc::hex_decode(&issuer_ed).ok_or("issuer key shape")?;
    let claims = wh::read_wit(&wit, &iss, &st(&d, "issuer_kid"), now_s()).map_err(|f| format!("the identity does not verify: {}", f.code()))?;
    if claims.sub != workload || claims.ed_pub != wk.ed_pub.to_vec() || claims.pq_sha256 != wh::sha256_hex(&wk.pq_pub) {
        return Err("the identity is bound to other keys than ours".into());
    }
    // AUDIT 28 Dec: keys are pinned only AFTER the whole answer verified; a garbage first answer can never pin wrong keys and lock the witness out
    pin_check(c, &issuer_ed, &engine_ed, &engine_pq)?;
    let held = Held { wit, exp: claims.exp, engine_ed: oc::hex_decode(&engine_ed).ok_or("engine key shape")?, engine_pq_sha256: engine_pq };
    if let Ok(mut g) = HELD.lock() { *g = Some(held); }
    Ok(Some(()))
}

fn drop_identity() { if let Ok(mut g) = HELD.lock() { *g = None; } }

/// One call to the engine. WIMSE first; the old token only while the engine has no mesh. A failed WIMSE proof is never retried with the token.
async fn call(c: &Cfg, http: &reqwest::Client, token: &str, proc: &str, input: Value) -> Result<(u16, Value), String> {
    match wimse_identity(c, http).await {
        Ok(Some(())) => match call_wimse(c, http, proc, &input).await {
            Err(e) if e.contains("wimse_revoked") || e.contains("wimse_token") => {
                drop_identity();
                wimse_identity(c, http).await?.ok_or("the engine lost its identity door")?;
                call_wimse(c, http, proc, &input).await
            }
            other => other,
        },
        Ok(None) => call_token(c, http, token, proc, input).await,
        Err(e) => Err(e),
    }
}

async fn call_wimse(c: &Cfg, http: &reqwest::Client, proc: &str, input: &Value) -> Result<(u16, Value), String> {
    let wk = wimse_keys(c).ok_or("the WIMSE key seeds cannot be read")?;
    let (wit, engine_ed, engine_pq_sha256) = {
        let g = HELD.lock().map_err(|_| "lock")?;
        let h = g.as_ref().ok_or("no identity")?;
        (h.wit.clone(), h.engine_ed.clone(), h.engine_pq_sha256.clone())
    };
    let url = reqwest::Url::parse(&format!("{}/rpc/{proc}", c.api)).map_err(|e| e.to_string())?;
    let body = serde_json::to_vec(&json!({ "input": input })).map_err(|e| e.to_string())?;
    let s = wh::sign_request(&wk, &wit, "POST", url.path(), url.query(), &body, now_s(), w2::ENGINE, true).ok_or("signing failed")?;
    let r = http.post(url.clone()).header("x-witness", &c.name).header("content-type", wh::CTYPE).header("content-digest", &s.digest)
        .header("signature-input", &s.input).header("signature", &s.signature).header("workload-identity-token", &wit).header(w2::PROFILE_HEADER, w2::PROFILE)
        .body(body).send().await.map_err(|e| format!("the engine cannot be reached: {e}"))?;
    let status = r.status().as_u16();
    let hv = |n: &str| r.headers().get(n).and_then(|v| v.to_str().ok()).map(str::to_string);
    let (digest, sin, sig, ewit, pqk, ctype) = (hv("content-digest"), hv("signature-input"), hv("signature"), hv("workload-identity-token"), hv("x-wimse-pq-key"), hv("content-type"));
    let profile = hv(w2::PROFILE_HEADER);
    let bytes = r.bytes().await.map_err(|e| e.to_string())?;
    let parsed: Value = serde_json::from_slice(&bytes).unwrap_or(Value::Null);
    if sin.is_none() {
        // an unsigned answer is accepted only as a refusal (we asked for a signed answer; a success must be signed)
        let code = parsed.pointer("/error/code").and_then(|x| x.as_str()).unwrap_or("unsigned").to_string();
        return if status == 200 { Err("the engine answered without a signature (refused)".into()) } else { Err(format!("the engine refused the call: {status} {code}")) };
    }
    if !w2::profile_ok(profile.as_deref()) { return Err("the engine speaks a profile this witness does not know (refused)".into()); }
    let pq = pqk.as_deref().and_then(w2::b64_dec).ok_or("the engine sent no post-quantum key")?;
    if wh::sha256_hex(&pq) != engine_pq_sha256 { return Err("the engine post-quantum key is not the pinned one (refused)".into()); }
    let ewit = ewit.unwrap_or_default();
    let p = wh::Parts { method: "POST", path: url.path(), query: url.query(), ctype: ctype.as_deref().unwrap_or(""), body: &bytes, wit: &ewit,
        digest: digest.as_deref(), input: sin.as_deref(), signature: sig.as_deref() };
    wh::verify_response(&p, status, &engine_ed, &pq, now_s(), &s.nonce).map_err(|f| format!("the engine answer does not verify: {}", f.code()))?;
    Ok((status, parsed))
}

async fn call_token(c: &Cfg, http: &reqwest::Client, token: &str, proc: &str, input: Value) -> Result<(u16, Value), String> {
    let r = http.post(format!("{}/rpc/{proc}", c.api)).header("x-witness", &c.name).header("x-witness-token", token).json(&json!({ "input": input })).send().await.map_err(|e| format!("the engine cannot be reached: {e}"))?;
    let status = r.status().as_u16();
    let body: Value = r.json().await.unwrap_or(Value::Null);
    Ok((status, body))
}

/* ------------------------------------------------------------------ one poll */

async fn poll_once(c: &Cfg, jr: &mut oj::Journal) -> Result<usize, String> {
    let keys = load_keys(c)?;
    let token = load_token(c).ok_or("there is no token yet: run `init` first")?;
    let http = client()?;
    let (status, body) = call(c, &http, &token, "org.witness.feed", json!({ "limit": 20 })).await?;
    if status != 200 {
        return Err(format!("the feed answered {status} ({})", body.pointer("/error/code").and_then(|x| x.as_str()).unwrap_or("?")));
    }
    let feed = body.pointer("/result/data").cloned().unwrap_or(Value::Null);
    // PINNING: the first key set ever seen is pinned (and written to the journal with the fingerprints we recomputed). Later keys need `pin <kid>`.
    let mut pinned = load_pinned(c);
    let offered = keys_from_feed(&feed);
    if pinned.is_empty() {
        let first: Vec<Pinned> = offered.iter().filter(|k| feed.get("keys").and_then(|x| x.as_array()).map(|a| a.iter().any(|e| st(e, "kid") == k.kid && e.get("retired_at").map(|r| r.is_null()).unwrap_or(true))).unwrap_or(false)).cloned().collect();
        if !first.is_empty() {
            save_pinned(c, &first)?;
            for k in &first { let _ = jr.append(now_s(), "pinned_first_key", &format!("kid={} fp512={}", k.kid, sha512_hex(&[oc::hex_decode(&k.ed_pub).unwrap_or_default(), oc::hex_decode(&k.pq_pub).unwrap_or_default()].concat()))); }
            pinned = first;
        }
    } else {
        for k in &offered { if !pinned.iter().any(|p| p.kid == k.kid) { let _ = jr.append(now_s(), "new_key_not_pinned", &format!("kid={} (run `pin {}` after you checked it)", k.kid, k.kid)); } }
    }
    let heads = feed.get("heads").and_then(|x| x.as_array()).cloned().unwrap_or_default();
    let mut done = 0usize;
    for entry in heads {
        let org = st(&entry, "org");
        if !oc::is_uuid(&org) { continue; }
        let seen = load_seen(c, &org);
        match evaluate(&entry, &pinned, seen.as_ref()) {
            Plan::Skip { reason, alarm } => {
                let _ = jr.append(now_s(), if alarm { "refused_alarm" } else { "skipped" }, &format!("org={org} reason={reason}"));
                if alarm { eprintln!("org-witness: ALARM {reason} org={org}: NOT signing"); }
            }
            Plan::Report { org, size, seen_root } => {
                let _ = jr.append(now_s(), "equivocation", &format!("org={org} size={size} root_we_saw={seen_root} (the server now shows another root for the same size)"));
                eprintln!("org-witness: ALARM equivocation org={org} size={size}");
                let _ = std::fs::create_dir_all(c.state.join("evidence"));
                let _ = write_atomic(&c.state.join("evidence").join(format!("equivocation-{org}-{size}-{}.json", now_s())), json!({ "org": org, "size": size, "seen_root": seen_root, "published_head": entry.get("head") }).to_string().as_bytes(), 0o600);
                if let Some(b) = make_cosign_body(&keys, &c.name, &org, size, &seen_root, now_s()) {
                    let (s, r) = call(c, &http, &token, "org.witness.cosign", b).await?;
                    let _ = jr.append(now_s(), "equivocation_reported", &format!("org={org} size={size} status={s} code={}", r.pointer("/error/code").and_then(|x| x.as_str()).unwrap_or("-")));
                }
            }
            Plan::Cosign { org, size, root, verdict, seal512 } => {
                let Some(b) = make_cosign_body(&keys, &c.name, &org, size, &root, now_s()) else { let _ = jr.append(now_s(), "sign_failed", &format!("org={org} size={size}")); continue };
                let (s, r) = call(c, &http, &token, "org.witness.cosign", b).await?;
                let code = r.pointer("/error/code").and_then(|x| x.as_str()).unwrap_or("-").to_string();
                if s == 200 || code == "witness_already_signed" {
                    save_seen(c, &org, size, &root, &seal512)?;
                    let _ = jr.append(now_s(), "cosigned", &format!("org={org} size={size} root={root} verdict={verdict:?} seal512={seal512}"));
                    done += 1;
                } else {
                    let _ = jr.append(now_s(), "cosign_refused", &format!("org={org} size={size} status={s} code={code}"));
                    eprintln!("org-witness: the engine refused the cosignature for org={org} size={size}: {s} {code}");
                }
            }
        }
    }
    Ok(done)
}

/* ------------------------------------------------------------------ the key copy record (K11.1 V14-8, his 26 Dec 2026 05:36 word) */
// The same witness also cosigns the head of the attachment key copy record (SQL E281, doors of SQL E282). Its own state for that record is one file;
// the rules are C2SP tlog-witness (vaultwit_core::decide) and a larger head is signed only after its consistency proof verified here (RFC 9162 2.1.4.2).

fn keycopy_seen_path(c: &Cfg) -> PathBuf {
    c.state.join("keycopy-seen.json")
}

fn load_keycopy_seen(c: &Cfg) -> Option<Seen> {
    let v: Value = serde_json::from_str(&std::fs::read_to_string(keycopy_seen_path(c)).ok()?).ok()?;
    Some(Seen { size: num(&v, "size")?, root: st(&v, "root") }).filter(|s| oc::is_hex_len(&s.root, 64))
}

fn save_keycopy_seen(c: &Cfg, size: u64, root: &str) -> Result<(), String> {
    write_atomic(&keycopy_seen_path(c), json!({ "size": size, "root": root, "at": now_s() }).to_string().as_bytes(), 0o600)
}

/// Everything this witness checks about the key copy feed before it signs: the checkpoint text must be the one we compute ourselves, the server must
/// tell our own past, and a larger head needs a consistency proof that rebuilds BOTH roots.
pub fn keycopy_plan(feed: &Value, seen: Option<&Seen>) -> vw::Plan {
    let (size, root) = (num(feed, "size").unwrap_or(0), st(feed, "root256"));
    if st(feed, "origin") != vw::ORIGIN { return vw::Plan::Skip { reason: "wrong_origin", alarm: true }; }
    match vw::checkpoint_text(size, &root) {
        Some(t) if t == st(feed, "text") => {}
        _ => return vw::Plan::Skip { reason: "checkpoint_text_mismatch", alarm: true },
    }
    let old_root = feed.get("old_root256").and_then(|x| x.as_str());
    let plan = vw::decide(seen.map(|s| (s.size, s.root.as_str())), num(feed, "old").unwrap_or(0), old_root, size, &root);
    if let vw::Plan::Cosign { need_proof: true, .. } = &plan {
        let s = seen.expect("a proof is needed only with a previous head");
        let proof = feed.get("consistency").cloned().unwrap_or(Value::Null);
        if proof.get("ok").and_then(|x| x.as_bool()) != Some(true) { return vw::Plan::Skip { reason: "no_consistency_proof", alarm: true }; }
        let path: Option<Vec<merkle_core::H32>> = proof.get("path256").and_then(|x| x.as_array()).and_then(|a| a.iter().map(|h| h.as_str().and_then(merkle_core::from_hex)).collect());
        let (Some(path), Some(fr), Some(sr)) = (path, merkle_core::from_hex(&s.root), merkle_core::from_hex(&root)) else { return vw::Plan::Skip { reason: "bad_proof_values", alarm: true } };
        if !merkle_core::verify_consistency(s.size, size, &fr, &sr, &path) { return vw::Plan::Skip { reason: "consistency_failed", alarm: true }; }
    }
    plan
}

/// The cosignature body for the key copy head, signed with this witness' keys (Ed25519 AND ML-DSA-65) and verified before it leaves.
pub fn keycopy_cosign_body(keys: &sg::Keys, old: u64, size: u64, root: &str, time: i64) -> Option<Value> {
    let msg = vw::cosig_text(size, root, time)?;
    let (ed_sig, pq_sig) = sg::sign_pair(keys, &msg, vw::COSIG_CTX)?;
    if !sg::verify_pair(&oc::hex_encode(&keys.ed_pub), &oc::hex_encode(&keys.pq_pub), &msg, &ed_sig, &pq_sig, vw::COSIG_CTX) { return None; }
    Some(json!({ "old": old, "size": size, "root": root, "time": time, "ed_sig": ed_sig, "pq_sig": pq_sig }))
}

/// One look at the key copy record. Ok(true) = a head was cosigned. An engine that does not have the doors yet (404) is not an error.
async fn poll_keycopy(c: &Cfg, jr: &mut oj::Journal) -> Result<bool, String> {
    let keys = load_keys(c)?;
    let token = load_token(c).ok_or("there is no token yet: run `init` first")?;
    let http = client()?;
    let (status, body) = call(c, &http, &token, "attvault.witness.feed", json!({})).await?;
    if status == 404 { return Ok(false); }   // nothing to cosign yet, or an engine without these doors
    if status != 200 { return Err(format!("the key copy feed answered {status}")); }
    let feed = body.pointer("/result/data").cloned().unwrap_or(Value::Null);
    let seen = load_keycopy_seen(c);
    match keycopy_plan(&feed, seen.as_ref()) {
        vw::Plan::Same => Ok(false),
        vw::Plan::Skip { reason, alarm } => {
            let _ = jr.append(now_s(), if alarm { "keycopy_refused_alarm" } else { "keycopy_skipped" }, &format!("reason={reason}"));
            if alarm { eprintln!("org-witness: ALARM key copy record {reason}: NOT signing"); }
            Ok(false)
        }
        vw::Plan::SplitView { size, seen_root } => {
            let _ = jr.append(now_s(), "keycopy_split_view", &format!("size={size} root_we_saw={seen_root} (the server now shows another root for the same size)"));
            eprintln!("org-witness: ALARM key copy split view size={size}");
            let _ = std::fs::create_dir_all(c.state.join("evidence"));
            let _ = write_atomic(&c.state.join("evidence").join(format!("keycopy-split-{size}-{}.json", now_s())), json!({ "size": size, "seen_root": seen_root, "feed": feed }).to_string().as_bytes(), 0o600);
            Ok(false)
        }
        vw::Plan::Cosign { size, root, .. } => {
            let old = seen.as_ref().map(|s| s.size).unwrap_or(0);
            let Some(b) = keycopy_cosign_body(&keys, old, size, &root, now_s()) else { let _ = jr.append(now_s(), "keycopy_sign_failed", &format!("size={size}")); return Ok(false) };
            let (s, r) = call(c, &http, &token, "attvault.witness.cosign", b).await?;
            if s == 200 && r.get("ok").and_then(|x| x.as_bool()) == Some(true) {
                save_keycopy_seen(c, size, &root)?;
                let _ = jr.append(now_s(), "keycopy_cosigned", &format!("size={size} root={root} mark={}", vw::mark(&root).unwrap_or_default()));
                Ok(true)
            } else {
                let why = r.get("reason").and_then(|x| x.as_str()).or_else(|| r.pointer("/error/code").and_then(|x| x.as_str())).unwrap_or("-").to_string();
                let _ = jr.append(now_s(), "keycopy_cosign_refused", &format!("size={size} status={s} reason={why}"));
                eprintln!("org-witness: the engine refused the key copy cosignature size={size}: {s} {why}");
                Ok(false)
            }
        }
    }
}

/// The ssh command line for the Storage Box copy. The box identity is checked against OUR OWN known_hosts file inside the state folder (made once by the installer from a scan the
/// owner compares by eye); StrictHostKeyChecking stays yes, so a different machine answering on the box address is refused, never trusted on the fly (11 Dec 2026).
fn ssh_command(port: &str, key: Option<&str>, known_hosts: &std::path::Path) -> String {
    let mut s = format!("ssh -p {port} -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile={} -o GlobalKnownHostsFile=/dev/null -o IdentitiesOnly=yes", known_hosts.display());
    if let Some(k) = key { s.push_str(&format!(" -i {k}")); }
    s
}

/// Copy the state folder to the Storage Box (rsync over SSH port 23, an argument vector: no shell, nothing from the network is ever put in it). A failure is journaled, never fatal.
async fn mirror(c: &Cfg, jr: &mut oj::Journal, last_fail_at: &mut i64) {
    let Some(dest) = &c.mirror else { return };
    let ssh = ssh_command(&c.mirror_port, c.mirror_key.as_deref(), &c.state.join("known_hosts"));
    let src = format!("{}/", c.state.display());
    let run = tokio::process::Command::new("rsync")
        .args(["-a", "--partial", "--exclude", "token", "--exclude", "ed.seed", "--exclude", "pq.seed", "--exclude", "*.tmp*", "-e", &ssh, &src, dest])
        .output();
    let ok = match tokio::time::timeout(Duration::from_secs(120), run).await {
        Ok(Ok(o)) => o.status.success(),
        _ => false,
    };
    if !ok && now_s() - *last_fail_at > 600 {
        *last_fail_at = now_s();
        let _ = jr.append(now_s(), "mirror_failed", "the copy to the Storage Box failed");
        eprintln!("org-witness: the mirror to the Storage Box failed (journaled, the witness keeps working)");
    }
}

/* ------------------------------------------------------------------ commands */

fn registration(c: &Cfg, keys: &sg::Keys, token: &str) -> Value {
    json!({ "witness": c.name, "kind": c.kind, "host": c.host, "key_fp": key_fp(keys), "ed_pub": oc::hex_encode(&keys.ed_pub), "pq_pub": oc::hex_encode(&keys.pq_pub),
            "token_sha512": sha512_hex(token.as_bytes()), "kid": keys.kid })
}

#[tokio::main]
async fn main() {
    let args: Vec<String> = std::env::args().collect();
    let cmd = args.get(1).map(String::as_str).unwrap_or("");
    let c = match config() { Ok(c) => c, Err(e) => { eprintln!("org-witness: {e}"); std::process::exit(2); } };
    if let Err(e) = ensure_dir(&c.state) { eprintln!("org-witness: {e}"); std::process::exit(2); }
    match cmd {
        "init" | "show" => {
            if cmd == "init" { if let Err(e) = make_token(&c) { eprintln!("org-witness: {e}"); std::process::exit(2); } }
            let (Ok(keys), Some(tok)) = (load_keys(&c), load_token(&c)) else { eprintln!("org-witness: not initialised: run `init`"); std::process::exit(2) };
            println!("{}", registration(&c, &keys, &tok));   // PUBLIC values only: the two public keys, the fingerprint and the SHA-512 of the token. The token itself is never printed.
        }
        "journal-verify" => match oj::verify_file(&c.state.join("journal.jsonl")) {
            Ok((n, last)) => println!("journal ok: {n} lines, last hash {}", last.unwrap_or_else(|| "-".into())),
            Err(e) => { eprintln!("journal DAMAGED: {e}"); std::process::exit(3); }
        },
        "pin" => {
            let Some(kid) = args.get(2).filter(|k| oc::kid_ok(k)) else { eprintln!("usage: pin <kid>"); std::process::exit(2) };
            let (Some(token), http) = (load_token(&c), client().unwrap()) else { eprintln!("not initialised"); std::process::exit(2) };
            let mut jr = oj::Journal::open(&c.state.join("journal.jsonl")).unwrap_or_else(|e| { eprintln!("journal: {e}"); std::process::exit(3) });
            let feed = match call(&c, &http, &token, "org.witness.feed", json!({ "limit": 1 })).await { Ok((200, b)) => b.pointer("/result/data").cloned().unwrap_or(Value::Null), _ => { eprintln!("the feed cannot be read"); std::process::exit(2) } };
            let Some(k) = keys_from_feed(&feed).into_iter().find(|k| &k.kid == kid) else { eprintln!("that key is not in the feed (or its fingerprint does not match)"); std::process::exit(2) };
            let mut pinned = load_pinned(&c);
            if !pinned.iter().any(|p| p.kid == k.kid) { pinned.push(k.clone()); save_pinned(&c, &pinned).unwrap(); }
            let _ = jr.append(now_s(), "pinned_key", &format!("kid={} by hand", k.kid));
            println!("pinned {}", k.kid);
        }
        "once" | "run" => {
            let mut jr = match oj::Journal::open(&c.state.join("journal.jsonl")) { Ok(j) => j, Err(e) => { eprintln!("org-witness: the journal is damaged ({e}); NOT running. Keep the folder, ask for help."); std::process::exit(3); } };
            let _ = jr.append(now_s(), "started", &format!("witness={} kind={} api={}", c.name, c.kind, c.api));
            let mut fails = 0u32;
            let mut last_fail_at = 0i64;
            loop {
                match poll_once(&c, &mut jr).await {
                    Ok(_) => fails = 0,
                    Err(e) => { fails = fails.saturating_add(1); if fails == 1 || fails % 10 == 0 { eprintln!("org-witness: poll failed ({fails} in a row): {e}"); } }
                }
                // K11.1 V14-8: the key copy record head (its own state file; a failure here never stops the company heads)
                if let Err(e) = poll_keycopy(&c, &mut jr).await { if fails == 0 { eprintln!("org-witness: key copy poll failed: {e}"); } }
                mirror(&c, &mut jr, &mut last_fail_at).await;
                if cmd == "once" { break; }
                tokio::time::sleep(Duration::from_secs(oc::poll_delay_s(c.poll_s, fails))).await;
            }
        }
        _ => { eprintln!("usage: anexo-org-witness init | show | pin <kid> | run | once | journal-verify"); std::process::exit(2); }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const ORG: &str = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

    struct World {
        head_keys: sg::Keys,
        hashes: Vec<String>,
    }

    fn world() -> World {
        World { head_keys: sg::keys_from_seeds(&[3u8; 32], &[4u8; 32]), hashes: (0..9u8).map(|i| oc::hex_encode(&Sha256::digest([i]))).collect() }
    }

    fn leaves(w: &World, n: usize) -> Vec<merkle_core::H32> {
        w.hashes[..n].iter().map(|h| merkle_core::leaf(&merkle_core::from_hex(h).unwrap())).collect()
    }

    fn root(w: &World, n: usize) -> String {
        merkle_core::to_hex(&merkle_core::root_of(&leaves(w, n)).unwrap())
    }

    fn pinned(w: &World) -> Vec<Pinned> {
        vec![Pinned { kid: w.head_keys.kid.clone(), ed_pub: oc::hex_encode(&w.head_keys.ed_pub), pq_pub: oc::hex_encode(&w.head_keys.pq_pub) }]
    }

    /// A feed entry exactly as SQL E225 org_witness_feed225 builds it, with real signatures, a real SHA-512 seal and a real consistency proof.
    fn entry(w: &World, size: usize, prev: Option<usize>, prev_seal: Option<&str>) -> Value {
        let root = root(w, size);
        let last = w.hashes[size - 1].clone();
        let msg = oc::head_message(ORG, size as u64, &root, &last, &w.head_keys.kid).unwrap();
        let (es, ps) = sg::sign_pair(&w.head_keys, &msg, oc::HEAD_CTX).unwrap();
        let seal = sha512_hex(oc::seal_text(prev_seal, ORG, size as u64, &root, &last, &w.head_keys.kid, &es, &ps).unwrap().as_bytes());
        let proof = prev.map(|p| {
            let path: Vec<String> = merkle_core::consistency_proof(&leaves(w, size), p, size).unwrap().iter().map(merkle_core::to_hex).collect();
            json!({ "ok": true, "path": path })
        });
        json!({ "org": ORG, "head": { "tree_size": size, "root": root, "last_hash": last, "kid": w.head_keys.kid, "ed_sig": es, "pq_sig": ps, "seal512": seal, "prev_seal512": prev_seal },
                "prev": prev.map(|p| json!({ "tree_size": p, "root": self::root(w, p) })), "proof": proof })
    }

    fn skip_reason(p: Plan) -> &'static str {
        match p { Plan::Skip { reason, .. } => reason, other => panic!("expected a refusal, got {other:?}") }
    }

    #[test]
    fn first_head_is_signed_when_everything_checks() {
        let w = world();
        match evaluate(&entry(&w, 3, None, None), &pinned(&w), None) {
            Plan::Cosign { size: 3, verdict: oc::Verdict::First, .. } => {}
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn a_larger_head_is_signed_only_with_a_consistency_proof_that_verifies() {
        let w = world();
        let seen = Seen { size: 3, root: root(&w, 3) };
        assert!(matches!(evaluate(&entry(&w, 8, Some(3), None), &pinned(&w), Some(&seen)), Plan::Cosign { size: 8, verdict: oc::Verdict::Advance, .. }));
        // a proof from a DIFFERENT history: a hash of the chain was changed after the witness saw size 3
        let mut other = World { head_keys: sg::keys_from_seeds(&[3u8; 32], &[4u8; 32]), hashes: w.hashes.clone() };
        other.hashes[1] = oc::hex_encode(&Sha256::digest([200u8]));
        assert_eq!(skip_reason(evaluate(&entry(&other, 8, Some(3), None), &pinned(&w), Some(&seen))), "server_rewrites_our_past", "its prev root differs from ours");
        // the same lie but with the prev root faked to match ours: the proof cannot verify
        let mut e = entry(&other, 8, Some(3), None);
        e["prev"] = json!({ "tree_size": 3, "root": seen.root });
        assert_eq!(skip_reason(evaluate(&e, &pinned(&w), Some(&seen))), "consistency_failed");
        // a missing or a failed proof
        let mut e2 = entry(&w, 8, Some(3), None);
        e2["proof"] = json!({ "ok": false, "path": [] });
        assert_eq!(skip_reason(evaluate(&e2, &pinned(&w), Some(&seen))), "no_consistency_proof");
        let mut e3 = entry(&w, 8, Some(3), None);
        e3["proof"] = Value::Null;
        assert_eq!(skip_reason(evaluate(&e3, &pinned(&w), Some(&seen))), "no_consistency_proof");
        let mut e4 = entry(&w, 8, Some(3), None);
        e4["proof"]["path"] = json!(["zz"]);
        assert_eq!(skip_reason(evaluate(&e4, &pinned(&w), Some(&seen))), "bad_proof_values");
    }

    #[test]
    fn same_size_same_root_is_signed_again_but_same_size_other_root_is_an_equivocation() {
        let w = world();
        let seen = Seen { size: 5, root: root(&w, 5) };
        assert!(matches!(evaluate(&entry(&w, 5, Some(5), None), &pinned(&w), Some(&seen)), Plan::Cosign { verdict: oc::Verdict::Resend, .. }));
        let mut forked = World { head_keys: sg::keys_from_seeds(&[3u8; 32], &[4u8; 32]), hashes: w.hashes.clone() };
        forked.hashes[4] = oc::hex_encode(&Sha256::digest([77u8]));
        let mut e = entry(&forked, 5, None, None);
        e["prev"] = json!({ "tree_size": 5, "root": seen.root });
        match evaluate(&e, &pinned(&w), Some(&seen)) {
            Plan::Report { size: 5, seen_root, .. } => assert_eq!(seen_root, seen.root),
            other => panic!("{other:?}"),
        }
    }

    #[test]
    fn a_smaller_size_is_a_rollback_and_never_signed() {
        let w = world();
        let seen = Seen { size: 8, root: root(&w, 8) };
        let mut e = entry(&w, 3, None, None);
        e["prev"] = json!({ "tree_size": 8, "root": seen.root });
        assert_eq!(skip_reason(evaluate(&e, &pinned(&w), Some(&seen))), "rollback");
    }

    #[test]
    fn a_forged_or_odd_head_is_refused_with_an_alarm() {
        let w = world();
        // an unknown key
        assert_eq!(skip_reason(evaluate(&entry(&w, 3, None, None), &[], None)), "unknown_key");
        // a changed root (the signature no longer fits)
        let mut e = entry(&w, 3, None, None);
        e["head"]["root"] = json!(root(&w, 4));
        assert_eq!(skip_reason(evaluate(&e, &pinned(&w), None)), "bad_head_signature");
        // one signature half forged
        let mut e2 = entry(&w, 3, None, None);
        e2["head"]["ed_sig"] = json!("0".repeat(128));
        assert_eq!(skip_reason(evaluate(&e2, &pinned(&w), None)), "bad_head_signature");
        let mut e3 = entry(&w, 3, None, None);
        e3["head"]["pq_sig"] = json!("0".repeat(6618));
        assert_eq!(skip_reason(evaluate(&e3, &pinned(&w), None)), "bad_head_signature");
        // a wrong database seal
        let mut e4 = entry(&w, 3, None, None);
        e4["head"]["seal512"] = json!("0".repeat(128));
        assert_eq!(skip_reason(evaluate(&e4, &pinned(&w), None)), "seal_mismatch");
        // a bad shape
        let mut e5 = entry(&w, 3, None, None);
        e5["head"]["tree_size"] = json!(0);
        assert_eq!(skip_reason(evaluate(&e5, &pinned(&w), None)), "malformed_head");
        // the server claims we cosigned something we never saw
        let mut e6 = entry(&w, 3, None, None);
        e6["prev"] = json!({ "tree_size": 2, "root": root(&w, 2) });
        assert_eq!(skip_reason(evaluate(&e6, &pinned(&w), None)), "server_invents_our_past");
        // a head signed by another pair of keys than the pinned one
        let other_keys = sg::keys_from_seeds(&[9u8; 32], &[4u8; 32]);
        let wrong = vec![Pinned { kid: w.head_keys.kid.clone(), ed_pub: oc::hex_encode(&other_keys.ed_pub), pq_pub: oc::hex_encode(&w.head_keys.pq_pub) }];
        assert_eq!(skip_reason(evaluate(&entry(&w, 3, None, None), &wrong, None)), "bad_head_signature");
    }

    #[test]
    fn the_seal_chain_is_part_of_the_check() {
        let w = world();
        let seen = Seen { size: 3, root: root(&w, 3) };
        let first = entry(&w, 3, None, None);
        let first_seal = st(&first["head"], "seal512");
        assert!(matches!(evaluate(&entry(&w, 8, Some(3), Some(&first_seal)), &pinned(&w), Some(&seen)), Plan::Cosign { .. }));
        let mut e = entry(&w, 8, Some(3), Some(&first_seal));
        e["head"]["prev_seal512"] = json!("1".repeat(128));
        assert_eq!(skip_reason(evaluate(&e, &pinned(&w), Some(&seen))), "seal_mismatch", "a changed previous seal changes this seal");
    }

    #[test]
    fn a_cosignature_body_carries_signatures_that_verify_and_the_fingerprint_is_stable() {
        let k = sg::keys_from_seeds(&[5u8; 32], &[6u8; 32]);
        let b = make_cosign_body(&k, "witness-a.anexomail.com", ORG, 7, &"a".repeat(64), 1_797_000_000).unwrap();
        let msg = oc::cosig_message("witness-a.anexomail.com", 1_797_000_000, ORG, 7, &"a".repeat(64)).unwrap();
        assert!(sg::verify_pair(&oc::hex_encode(&k.ed_pub), &oc::hex_encode(&k.pq_pub), &msg, &st(&b, "ed_sig"), &st(&b, "pq_sig"), oc::COSIG_CTX));
        assert!(make_cosign_body(&k, "Bad Name", ORG, 7, &"a".repeat(64), 1).is_none());
        assert_eq!(key_fp(&k).len(), 32);
        assert_eq!(key_fp(&k), key_fp(&sg::keys_from_seeds(&[5u8; 32], &[6u8; 32])));
        assert_ne!(key_fp(&k), key_fp(&sg::keys_from_seeds(&[5u8; 32], &[7u8; 32])));
    }

    #[test]
    fn keys_are_accepted_from_a_feed_only_when_the_fingerprint_is_the_one_we_compute() {
        let w = world();
        let both = [w.head_keys.ed_pub.to_vec(), w.head_keys.pq_pub.to_vec()].concat();
        let good = json!({ "kid": w.head_keys.kid, "ed_pub": oc::hex_encode(&w.head_keys.ed_pub), "pq_pub": oc::hex_encode(&w.head_keys.pq_pub), "fp512": sha512_hex(&both), "retired_at": null });
        let mut bad_fp = good.clone();
        bad_fp["fp512"] = json!("0".repeat(128));
        let mut bad_kid = good.clone();
        bad_kid["kid"] = json!("0".repeat(16));
        let feed = json!({ "keys": [good, bad_fp, bad_kid] });
        let got = keys_from_feed(&feed);
        assert_eq!(got.len(), 1);
        assert_eq!(got[0].kid, w.head_keys.kid);
    }

    #[test]
    fn the_config_refuses_foreign_hosts_and_plain_http_to_other_machines() {
        for (k, v) in [("ORG_WITNESS_NAME", "w-test.anexomail.com"), ("ORG_WITNESS_KIND", "own_server"), ("ORG_WITNESS_HOST", "w-test.anexomail.com"), ("ORG_WITNESS_API", "http://127.0.0.1:3200"), ("ORG_WITNESS_STATE", "/tmp/orgw-cfg-test")] { std::env::set_var(k, v); }
        assert!(config().is_ok());
        std::env::set_var("ORG_WITNESS_HOST", "w-test.evil.com");
        assert!(config().is_err(), "a host outside anexomail.com");
        std::env::set_var("ORG_WITNESS_HOST", "w-test.anexomail.com.evil.com");
        assert!(config().is_err(), "a look-alike host");
        std::env::set_var("ORG_WITNESS_HOST", "w-test.anexomail.com");
        std::env::set_var("ORG_WITNESS_API", "http://203.0.113.5:3200");
        assert!(config().is_err(), "plain http to another machine");
        std::env::set_var("ORG_WITNESS_API", "https://anexomail.com");
        assert!(config().is_ok());
        std::env::set_var("ORG_WITNESS_KIND", "storage_box");
        assert!(config().is_err(), "a storage box witness needs a storage box host");
        std::env::set_var("ORG_WITNESS_HOST", "u123456.your-storagebox.de");
        assert!(config().is_ok());
        std::env::set_var("ORG_WITNESS_KIND", "cloud");
        assert!(config().is_err(), "a foreign kind");
    }

    #[test]
    fn state_files_are_written_whole_and_with_mode_600() {
        let dir = std::env::temp_dir().join(format!("orgw-state-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let c = Cfg { name: "w-test.anexomail.com".into(), kind: "own_server".into(), host: "w-test.anexomail.com".into(), api: "http://127.0.0.1:3200".into(), state: dir.clone(), poll_s: 30, mirror: None, mirror_key: None, mirror_port: "23".into() };
        assert!(load_seen(&c, ORG).is_none());
        save_seen(&c, ORG, 7, &"a".repeat(64), &"b".repeat(128)).unwrap();
        let s = load_seen(&c, ORG).unwrap();
        assert_eq!((s.size, s.root.as_str()), (7, "a".repeat(64).as_str()));
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(std::fs::metadata(seen_path(&c, ORG)).unwrap().permissions().mode() & 0o777, 0o600);
        assert!(load_seen(&c, "../etc/passwd").is_none(), "a company id that is not a uuid never becomes a path");
        make_token(&c).unwrap();
        let t = load_token(&c).unwrap();
        assert!(oc::token_ok(&t));
        make_token(&c).unwrap();
        assert_eq!(load_token(&c).unwrap(), t, "init twice keeps the same token");
        assert_eq!(std::fs::metadata(token_path(&c)).unwrap().permissions().mode() & 0o777, 0o600);
        let k = load_keys(&c).unwrap();
        let reg = registration(&c, &k, &t);
        assert!(!reg.to_string().contains(&t), "the registration never carries the token");
        assert_eq!(st(&reg, "token_sha512"), sha512_hex(t.as_bytes()));
    }

    fn kc_leaves(n: usize) -> Vec<merkle_core::H32> {
        (0..n).map(|i| { let d: [u8; 32] = Sha256::digest(format!("key copy line {i}").as_bytes()).into(); merkle_core::leaf(&d) }).collect()
    }

    fn kc_feed(old: usize, size: usize) -> Value {
        let l = kc_leaves(size);
        let root = merkle_core::to_hex(&merkle_core::mth(&l));
        let mut f = json!({ "ok": true, "origin": vw::ORIGIN, "old": old, "size": size, "root256": root, "text": vw::checkpoint_text(size as u64, &root).unwrap() });
        if old > 0 {
            f["old_root256"] = json!(merkle_core::to_hex(&merkle_core::mth(&l[..old])));
            let path: Vec<String> = merkle_core::consistency_proof(&l, old, size).unwrap().iter().map(merkle_core::to_hex).collect();
            f["consistency"] = json!({ "ok": true, "path256": path });
        }
        f
    }

    #[test]
    fn the_key_copy_head_is_signed_only_when_everything_checks() {
        // a first head
        let f = kc_feed(0, 3);
        let vw::Plan::Cosign { size, root, need_proof } = keycopy_plan(&f, None) else { panic!("first head") };
        assert!(size == 3 && !need_proof);
        let seen = Seen { size: 3, root: root.clone() };
        // a larger head with a proof that verifies
        let f2 = kc_feed(3, 7);
        assert!(matches!(keycopy_plan(&f2, Some(&seen)), vw::Plan::Cosign { size: 7, need_proof: true, .. }));
        // the same proof with one hash changed is refused with an alarm
        let mut bad = f2.clone();
        bad["consistency"]["path256"][0] = json!("0".repeat(64));
        assert_eq!(keycopy_plan(&bad, Some(&seen)), vw::Plan::Skip { reason: "consistency_failed", alarm: true });
        // no proof at all
        let mut none = f2.clone();
        none["consistency"] = Value::Null;
        assert_eq!(keycopy_plan(&none, Some(&seen)), vw::Plan::Skip { reason: "no_consistency_proof", alarm: true });
        // a checkpoint text the server made up, and a foreign origin
        let mut t = f.clone();
        t["text"] = json!("anexomail.com/attachment-key-copy\n3\nAAAA\n");
        assert_eq!(keycopy_plan(&t, None), vw::Plan::Skip { reason: "checkpoint_text_mismatch", alarm: true });
        let mut o = f.clone();
        o["origin"] = json!("example.com/log");
        assert_eq!(keycopy_plan(&o, None), vw::Plan::Skip { reason: "wrong_origin", alarm: true });
        // the same head again, a split view, a rollback
        assert_eq!(keycopy_plan(&kc_feed(3, 3), Some(&seen)), vw::Plan::Same);
        let other = Seen { size: 3, root: "f".repeat(64) };
        let mut sv = kc_feed(3, 3);
        sv["old_root256"] = json!("f".repeat(64));
        assert!(matches!(keycopy_plan(&sv, Some(&other)), vw::Plan::SplitView { size: 3, .. }));
        let big = Seen { size: 9, root: merkle_core::to_hex(&merkle_core::mth(&kc_leaves(9))) };
        let mut rb = kc_feed(0, 3);
        rb["old"] = json!(9);
        rb["old_root256"] = json!(big.root.clone());
        assert_eq!(keycopy_plan(&rb, Some(&big)), vw::Plan::Skip { reason: "rollback", alarm: true });
    }

    #[test]
    fn the_key_copy_cosignature_verifies_with_both_keys_and_only_in_its_own_context() {
        let keys = sg::keys_from_seeds(&[7u8; 32], &[9u8; 32]);
        let root = "ab".repeat(32);
        let b = keycopy_cosign_body(&keys, 0, 5, &root, 1_798_000_000).unwrap();
        let msg = vw::cosig_text(5, &root, 1_798_000_000).unwrap();
        let (ed, pq) = (st(&b, "ed_sig"), st(&b, "pq_sig"));
        assert!(ed.len() == vw::ED_SIG_HEX && pq.len() == vw::PQ_SIG_HEX);
        assert!(sg::verify_pair(&oc::hex_encode(&keys.ed_pub), &oc::hex_encode(&keys.pq_pub), &msg, &ed, &pq, vw::COSIG_CTX));
        // the same signatures do not verify in the context of the company heads (no replay between logs)
        assert!(!sg::verify_pair(&oc::hex_encode(&keys.ed_pub), &oc::hex_encode(&keys.pq_pub), &msg, &ed, &pq, oc::COSIG_CTX));
        // another size is another text
        assert!(!sg::verify_pair(&oc::hex_encode(&keys.ed_pub), &oc::hex_encode(&keys.pq_pub), &vw::cosig_text(6, &root, 1_798_000_000).unwrap(), &ed, &pq, vw::COSIG_CTX));
    }

    #[test]
    fn mirror_ssh_command_pins_the_box_identity() {
        let s = ssh_command("23", Some("/etc/anexomail/box.key"), std::path::Path::new("/var/lib/w/known_hosts"));
        assert!(s.contains("StrictHostKeyChecking=yes") && s.contains("BatchMode=yes"));
        assert!(s.contains("UserKnownHostsFile=/var/lib/w/known_hosts") && s.contains("GlobalKnownHostsFile=/dev/null"));
        assert!(s.contains("IdentitiesOnly=yes") && s.contains("-i /etc/anexomail/box.key") && s.contains("-p 23"));
        assert!(!ssh_command("23", None, std::path::Path::new("/k")).contains(" -i "));
    }
}
