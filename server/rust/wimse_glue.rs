
// ============================================================================
// wimse_glue.rs — the awam engine's WIMSE identity (his 22 Dec 2026 09:21 word).
// Keys live in /var/lib/anexomail/wimse (WIMSE_DIR): issuer.seed and awam-engine.seed (mode 600,
// made once from the system random source, never printed), issuer.pub (hex, mode 644: the Polar
// engine reads ONLY this public key). A WIT for wimse://anexomail.com/awam-engine lives 1 hour and is
// renewed after 50 minutes. Any fault = no WIMSE headers (the receiver logs it in observe mode,
// refuses it in enforce mode); the pcp HMAC call is never stopped by this file.
// HONEST LIMIT: the issuer key sits in the same root-only folder as the engine's key; a separate
// issuer program is later work.
// ============================================================================
use crate::wimse_core as w;
use ed25519_dalek::SigningKey;
use std::sync::Mutex;

fn hexe(b: impl AsRef<[u8]>) -> String { b.as_ref().iter().map(|x| format!("{x:02x}")).collect() }
fn hexd(s: &str) -> Result<Vec<u8>, ()> {
    if s.len() % 2 != 0 { return Err(()); }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(s.get(i..i + 2).ok_or(())?, 16).map_err(|_| ())).collect()
}

static DIR_OVERRIDE: Mutex<Option<String>> = Mutex::new(None);
fn dir() -> String {
    if let Some(d) = DIR_OVERRIDE.lock().unwrap_or_else(|e| e.into_inner()).clone() { return d; }
    std::env::var("WIMSE_DIR").unwrap_or_else(|_| "/var/lib/anexomail/wimse".into())
}

fn seed(name: &str) -> Option<SigningKey> {
    use std::io::{Read, Write};
    use std::os::unix::fs::{OpenOptionsExt, PermissionsExt};
    let d = dir();
    std::fs::create_dir_all(&d).ok()?;
    let _ = std::fs::set_permissions(&d, std::fs::Permissions::from_mode(0o755));
    let p = format!("{d}/{name}.seed");
    if let Ok(t) = std::fs::read_to_string(&p) {
        let b = hexd(t.trim()).ok()?;
        return Some(SigningKey::from_bytes(&b.try_into().ok()?));
    }
    let mut b = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o600).open(&p).ok()?;
    f.write_all(hexe(b).as_bytes()).ok()?;
    f.sync_all().ok()?;
    Some(SigningKey::from_bytes(&b))
}

fn publish_issuer(iss: &SigningKey) -> Option<()> {
    use std::os::unix::fs::PermissionsExt;
    let p = format!("{}/issuer.pub", dir());
    let want = hexe(iss.verifying_key().as_bytes());
    if std::fs::read_to_string(&p).map(|t| t.trim() == want).unwrap_or(false) { return Some(()); }
    let tmp = format!("{p}.tmp");
    std::fs::write(&tmp, &want).ok()?;
    std::fs::set_permissions(&tmp, std::fs::Permissions::from_mode(0o644)).ok()?;
    std::fs::rename(&tmp, &p).ok()
}

struct Held { wl: SigningKey, wit: String, renew_at: i64 }
static HELD: Mutex<Option<Held>> = Mutex::new(None);

fn now() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }

fn rnd(prefix: &str) -> Option<String> {
    use std::io::Read;
    let mut b = [0u8; 16];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    Some(format!("{prefix}-{}", hexe(b)))
}

/// The four WIMSE headers for one POST to `path` with `body`, or None (never panics).
pub fn headers(path: &str, body: &[u8]) -> Option<w::Headers> {
    let t = now();
    let mut g = HELD.lock().unwrap_or_else(|e| e.into_inner());
    if g.as_ref().map(|h| h.renew_at <= t).unwrap_or(true) {
        let iss = seed("issuer")?;
        publish_issuer(&iss)?;
        let wl = seed("awam-engine")?;
        let wit = w::issue_wit(&iss, w::AWAM_ENGINE, &wl.verifying_key(), t, w::WIT_MAX_LIFE, &rnd("jti")?).ok()?;
        *g = Some(Held { wl, wit, renew_at: t + 3000 });
    }
    let h = g.as_ref()?;
    w::sign_request(&h.wl, &h.wit, "POST", path, body, t, &rnd("n")?).ok()
}

#[cfg(test)]
mod wimse_glue_tests {
    #[test]
    fn makes_keys_once_and_signs_a_call_the_receiver_accepts() {
        let d = std::env::temp_dir().join(format!("wimse-t-{}", std::process::id()));
        *super::DIR_OVERRIDE.lock().unwrap() = Some(d.to_string_lossy().into_owned());
        let h = super::headers("/api/v1/checkout/intent", b"{}").expect("headers");
        let pubhex = std::fs::read_to_string(d.join("issuer.pub")).unwrap();
        let iss = ed25519_dalek::VerifyingKey::from_bytes(&super::hexd(pubhex.trim()).unwrap().try_into().unwrap()).unwrap();
        let r = crate::wimse_core::verify_request(&iss, &[crate::wimse_core::AWAM_ENGINE], "POST", "/api/v1/checkout/intent", b"{}",
            Some(&h.wit), Some(&h.digest), Some(&h.input), Some(&h.signature), super::now(), &mut |_, _| true);
        assert_eq!(r.unwrap(), crate::wimse_core::AWAM_ENGINE);
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(std::fs::metadata(d.join("issuer.seed")).unwrap().permissions().mode() & 0o777, 0o600);
        assert_eq!(std::fs::metadata(d.join("issuer.pub")).unwrap().permissions().mode() & 0o777, 0o644);
        let _ = std::fs::remove_dir_all(&d);
    }
}
