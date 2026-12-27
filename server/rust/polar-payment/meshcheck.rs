// ============================================================================
// meshcheck.rs — the checkout engine's half of the WIMSE mesh (his 28 Dec 2026 01:43 word: the Polar checkout call joins the mesh now).
// A call with TWO signatures is checked here: identity token signed by the awam issuer, the engine's ML-DSA-65 key equal to the pinned
// SHA-256, both RFC 9421 signatures, audience, time, one-time nonce. The older single-signature proof (wimse_core.rs) stays acceptable
// only for one day after the first two-signature proof (so an install can be rolled back), then never again.
// Public values only are read (mesh.pub, written by the awam engine): this program holds no seed and needs no new secret.
// ============================================================================
use crate::wimse2_core as w;
use crate::wimse2_http as h;

pub const LEGACY_GRACE: i64 = 86_400;

pub struct Pinned { pub issuer_ed: Vec<u8>, pub issuer_kid: String, pub engine_pq_sha256: String }

pub fn read_pinned(text: &str) -> Option<Pinned> {
    let v: serde_json::Value = serde_json::from_str(text).ok()?;
    let s = |k: &str| v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    let issuer_ed = w::hex_dec(&s("issuer_ed_pub")).filter(|x| x.len() == 32)?;
    let (issuer_kid, engine_pq_sha256) = (s("issuer_kid"), s("engine_pq_sha256"));
    if issuer_kid.is_empty() || engine_pq_sha256.len() != 64 { return None; }
    Some(Pinned { issuer_ed, issuer_kid, engine_pq_sha256 })
}

pub fn pinned() -> Option<Pinned> {
    let path = std::env::var("WIMSE_MESH_PUB").unwrap_or_else(|_| "/var/lib/anexomail/wimse/mesh.pub".into());
    read_pinned(&std::fs::read_to_string(path).ok()?)
}

/// True when the call carries the two-signature profile.
pub fn is_mesh(input: Option<&str>) -> bool { input.map(|i| i.contains(w::PQ_TAG)).unwrap_or(false) }

pub struct Call<'a> {
    pub path: &'a str, pub body: &'a [u8], pub ctype: &'a str, pub wit: Option<&'a str>, pub digest: Option<&'a str>,
    pub input: Option<&'a str>, pub signature: Option<&'a str>, pub pq_key: Option<&'a str>, pub profile: Option<&'a str>,
}

/// Every check of a two-signature call. `claim` is the one-time store (true = first use). Err = a closed wimse_ code.
pub fn verify(p: &Pinned, c: &Call, now: i64, claim: &mut dyn FnMut(&str, i64) -> bool) -> Result<(), &'static str> {
    use w::Fail as F;
    if !w::profile_ok(c.profile) { return Err(F::InputShape.code()); }
    let wit = c.wit.ok_or(F::NoToken.code())?;
    let claims = h::read_wit(wit, &p.issuer_ed, &p.issuer_kid, now).map_err(|f| f.code())?;
    if claims.sub != w::ENGINE { return Err(F::Workload.code()); }
    let pq = c.pq_key.and_then(w::b64_dec).ok_or(F::PqMissing.code())?;
    let sha = h::sha256_hex(&pq);
    if sha != claims.pq_sha256 || sha != p.engine_pq_sha256 { return Err(F::Cnf.code()); }
    let parts = h::Parts { method: "POST", path: c.path, query: None, ctype: c.ctype, body: c.body, wit, digest: c.digest, input: c.input, signature: c.signature };
    let (nonce, expires) = h::verify_request(&parts, &claims.ed_pub, &pq, now, w::POLAR).map_err(|f| f.code())?;
    if !claim(&nonce, expires + w::CLOCK_SKEW) { return Err(F::Replay.code()); }
    Ok(())
}

/// May the older single-signature proof still pass? `since` = when the first two-signature proof arrived (None = not yet).
pub fn legacy_allowed(since: Option<i64>, now: i64) -> bool { since.map(|s| now - s < LEGACY_GRACE).unwrap_or(true) }

fn mark_dir() -> std::path::PathBuf { std::env::var("WAL_DIR").unwrap_or_else(|_| "/opt/polar-rust-payment/wal".into()).into() }

pub fn since() -> Option<i64> {
    std::fs::read_to_string(mark_dir().join("wimse-mesh-since")).ok()?.trim().parse().ok()
}

/// Small marks in the engine's own folder, read by the installer to prove the road works (never a secret, never an order).
pub fn mark(name: &str, now: i64, text: &str) {
    let d = mark_dir();
    if name == "wimse-last-proven" && since().is_none() { let _ = std::fs::write(d.join("wimse-mesh-since"), now.to_string()); }
    let _ = std::fs::write(d.join(name), format!("{now} {text}\n"));
}

#[cfg(test)]
mod meshcheck_tests {
    use super::*;
    use crate::orghead_sig as sg;

    fn keys(n: u8) -> sg::Keys { sg::keys_from_seeds(&[n; 32], &[n.wrapping_add(1); 32]) }
    const PATH: &str = "/api/v1/checkout/intent";

    struct Sent { wit: String, s: h::Signed, pq: String }
    fn send(iss: &sg::Keys, eng: &sg::Keys, sub: &str, aud: &str, body: &[u8], now: i64) -> Sent {
        let wit = h::issue_wit(iss, sub, &eng.ed_pub, &h::sha256_hex(&eng.pq_pub), now, "j0123456789abcdefghijk").unwrap();
        let s = h::sign_request(eng, &wit, "POST", PATH, None, body, now, aud, false).unwrap();
        Sent { wit, s, pq: w::b64(&eng.pq_pub) }
    }
    fn call<'a>(x: &'a Sent, body: &'a [u8]) -> Call<'a> {
        Call { path: PATH, body, ctype: h::CTYPE, wit: Some(&x.wit), digest: Some(&x.s.digest), input: Some(&x.s.input), signature: Some(&x.s.signature), pq_key: Some(&x.pq), profile: Some(w::PROFILE) }
    }
    fn pin(iss: &sg::Keys, eng: &sg::Keys) -> Pinned {
        read_pinned(&format!("{{\"issuer_ed_pub\":\"{}\",\"issuer_kid\":\"{}\",\"engine_pq_sha256\":\"{}\"}}", w::hex(&iss.ed_pub), iss.kid, h::sha256_hex(&eng.pq_pub))).unwrap()
    }

    #[test]
    fn the_awam_engine_passes_and_everything_else_is_refused() {
        let (iss, eng, evil) = (keys(1), keys(3), keys(9));
        let (now, body) = (1_800_000_000, b"{\"intent_id\":\"x\"}".as_slice());
        let p = pin(&iss, &eng);
        let mut seen: Vec<String> = Vec::new();
        let mut claim = |n: &str, _: i64| { if seen.iter().any(|x| x == n) { false } else { seen.push(n.to_string()); true } };
        let ok = send(&iss, &eng, w::ENGINE, w::POLAR, body, now);
        assert!(is_mesh(Some(&ok.s.input)));
        assert_eq!(verify(&p, &call(&ok, body), now, &mut claim), Ok(()));
        assert_eq!(verify(&p, &call(&ok, body), now, &mut claim), Err("wimse_replay"));
        let fresh = send(&iss, &eng, w::ENGINE, w::POLAR, body, now);
        assert_eq!(verify(&p, &call(&fresh, b"{}"), now, &mut claim), Err("wimse_digest"));
        let other_aud = send(&iss, &eng, w::ENGINE, w::ENGINE, body, now);
        assert_eq!(verify(&p, &call(&other_aud, body), now, &mut claim), Err("wimse_audience"));
        let other_sub = send(&iss, &eng, "wimse://anexomail.com/witness-x", w::POLAR, body, now);
        assert_eq!(verify(&p, &call(&other_sub, body), now, &mut claim), Err("wimse_workload"));
        // a STOLEN ISSUER KEY with the thief's own engine keys: the pinned post-quantum key stops it
        let thief = send(&iss, &evil, w::ENGINE, w::POLAR, body, now);
        assert_eq!(verify(&p, &call(&thief, body), now, &mut claim), Err("wimse_cnf"));
        let mut newer = call(&fresh, body); newer.profile = Some("wimse-v9");
        assert_eq!(verify(&p, &newer, now, &mut claim), Err("wimse_signature_input"));
        // a forged issuer
        let forged = send(&evil, &eng, w::ENGINE, w::POLAR, body, now);
        assert_eq!(verify(&p, &call(&forged, body), now, &mut claim), Err("wimse_token_header"));
        assert_eq!(verify(&p, &call(&fresh, body), now + 600, &mut claim), Err("wimse_signature_time"));
        assert_eq!(verify(&p, &call(&fresh, body), now + 4000, &mut claim), Err("wimse_token_time"));
    }

    #[test]
    fn the_older_proof_ends_one_day_after_the_first_new_one() {
        assert!(legacy_allowed(None, 5));
        assert!(legacy_allowed(Some(100), 100 + LEGACY_GRACE - 1));
        assert!(!legacy_allowed(Some(100), 100 + LEGACY_GRACE));
        assert!(read_pinned("{}").is_none() && read_pinned("junk").is_none());
    }
}

#[cfg(test)]
mod live_recording {
    // Reads a REAL call recorded from the awam engine binary (path in MESH_RECORDING, the engine's mesh.pub in WIMSE_MESH_PUB). Skipped when unset.
    #[test]
    fn the_real_awam_engine_call_passes_the_real_checkout_check_once() {
        let (Ok(rec), Ok(_)) = (std::env::var("MESH_RECORDING"), std::env::var("WIMSE_MESH_PUB")) else { return };
        let line = std::fs::read_to_string(rec).unwrap();
        let v: serde_json::Value = serde_json::from_str(line.lines().next().unwrap()).unwrap();
        let hd = |k: &str| v["headers"][k].as_str().map(str::to_string);
        let body = v["body"].as_str().unwrap().as_bytes().to_vec();
        let (wit, dg, inp, sig, pq, ct) = (hd("workload-identity-token"), hd("content-digest"), hd("signature-input"), hd("signature"), hd("x-wimse-pq-key"), hd("content-type").unwrap_or_default());
        let p = super::pinned().expect("mesh.pub");
        let prof = hd("x-wimse-profile");
        let call = super::Call { path: v["path"].as_str().unwrap(), body: &body, ctype: &ct, wit: wit.as_deref(), digest: dg.as_deref(), input: inp.as_deref(), signature: sig.as_deref(), pq_key: pq.as_deref(), profile: prof.as_deref() };
        assert!(super::is_mesh(inp.as_deref()));
        let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_secs() as i64;
        let mut seen: Vec<String> = Vec::new();
        let mut claim = |n: &str, _: i64| { if seen.iter().any(|x| x == n) { false } else { seen.push(n.to_string()); true } };
        assert_eq!(super::verify(&p, &call, now, &mut claim), Ok(()));
        assert_eq!(super::verify(&p, &call, now, &mut claim), Err("wimse_replay"));
        let tampered = [body.as_slice(), b" "].concat();
        let call2 = super::Call { body: &tampered, ..call };
        assert_eq!(super::verify(&p, &call2, now, &mut |_, _| true), Err("wimse_digest"));
        println!("REAL CALL: passed once, replay refused, changed body refused");
    }
}
