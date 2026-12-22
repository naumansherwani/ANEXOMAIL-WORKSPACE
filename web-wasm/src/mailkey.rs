//! mailkey@1 (0.31.0, AW-PQC N2; his 23 Dec 2026 word): the RFC 9980 mail key is made ON THE DEVICE and a locked mail is opened ON THE DEVICE.
//! Inside the ONE awam kernel (Rule 52: one kernel, modules inside). The same Rust files as the engine (server/rust/pqckey_core.rs, pqclock_core.rs):
//! one code, tested on the server and shipped to the browser. No network, no clock, no random source of its own: the browser hands 64 random bytes
//! (crypto.getRandomValues) and the time.
//! make: [u32 public_len][public key][u32 secret_len][secret subkey][32 primary fpr][32 subkey fpr]
//! open: the locked mail (binary, the browser removes the armor) + the secret subkey -> the protected entity (subject, text, files)
//! Status 0 = done; any other number = refused (the browser shows plain words, never a code).
#[path = "../../server/rust/pqclock_core.rs"]
#[allow(dead_code)]
pub(crate) mod pqclock_core;
#[cfg(not(test))]
#[path = "../../server/rust/pqcsig_core_stub.rs"]
#[allow(dead_code)]
pub(crate) mod pqcsig_core;
// in the tests the REAL engine check is used, so the shared key tests prove the device key against N3 here too
#[cfg(test)]
#[path = "../../server/rust/pqcsig_core.rs"]
#[allow(dead_code)]
pub(crate) mod pqcsig_core;
#[path = "../../server/rust/pqckey_core.rs"]
#[allow(dead_code)]
mod pqckey_core;

// The device never draws randomness inside the wasm: the only caller of the system random source in the shared file is the LOCK half (server side).
// Refused here. The founder feature set already registers the same refusal in vault.rs.
#[cfg(all(not(feature = "founder"), target_arch = "wasm32"))]
fn refuse(_: &mut [u8]) -> Result<(), getrandom::Error> {
    Err(getrandom::Error::UNSUPPORTED)
}
#[cfg(all(not(feature = "founder"), target_arch = "wasm32"))]
getrandom::register_custom_getrandom!(refuse);

/// Pure wrapper (tested natively): the output layout of mailkey_make.
pub fn make(seed: &[u8], address: &str, created: u32) -> Result<Vec<u8>, &'static str> {
    let s: &[u8; pqckey_core::SEED_LEN] = seed.try_into().map_err(|_| "key_seed")?;
    let m = pqckey_core::make_key(s, address, created)?;
    let mut o = Vec::with_capacity(m.public.len() + m.secret_subkey.len() + 72);
    o.extend_from_slice(&(m.public.len() as u32).to_be_bytes());
    o.extend_from_slice(&m.public);
    o.extend_from_slice(&(m.secret_subkey.len() as u32).to_be_bytes());
    o.extend_from_slice(&m.secret_subkey);
    o.extend_from_slice(&m.primary_fpr);
    o.extend_from_slice(&m.subkey_fpr);
    Ok(o)
}

/// Pure wrapper (tested natively): open a locked mail with the device secret subkey.
pub fn open(msg: &[u8], secret: &[u8]) -> Result<Vec<u8>, &'static str> {
    let sec = pqclock_core::secret_from_key(secret)?;
    let stream = pqclock_core::open_message(msg, &sec)?;
    pqclock_core::literal_content(&stream)
}

pub fn code(reason: &str) -> i32 {
    match reason {
        "key_seed" => 2,
        "key_address" => 3,
        "key_clock" => 4,
        "key_sign" => 5,
        "open_not_for_this_key" => 10,
        "open_bad" => 11,
        "open_shape" | "open_no_literal" => 12,
        "open_key_shape" | "open_no_key" | "open_key_protected" => 13,
        _ => 1,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn layout_and_refusals() {
        let o = make(&[3u8; 64], "a@b.com", 1_800_000_000).unwrap();
        let pl = u32::from_be_bytes(o[..4].try_into().unwrap()) as usize;
        let sl = u32::from_be_bytes(o[4 + pl..8 + pl].try_into().unwrap()) as usize;
        assert_eq!(o.len(), 8 + pl + sl + 64);
        assert_eq!(make(&[3u8; 10], "a@b.com", 1_800_000_000).err(), Some("key_seed"));
        assert_eq!(code("open_not_for_this_key"), 10);
        assert!(open(b"", &o[8 + pl..8 + pl + sl]).is_err());
    }
}
