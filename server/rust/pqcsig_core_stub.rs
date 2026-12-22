// Used ONLY by the device wasm crate (web-wasm module mailkey@1): pqckey_core's own tests name crate::pqcsig_core. The device never checks a key with it (the engine does, N3).
#![allow(dead_code)]
pub fn verify_key(_key: &[u8], _now_s: u64) -> Result<(), &'static str> {
    Ok(())
}
