// attvault_core.rs — K11.1 LV-14 (his 26 Dec 2026 03:15 word: "GATES NEXT CHAIMRAN KA HUKAM SHURU KERO HUB KA KAAM"), ATT-55, V14-1, V14-2, V14-6.
// The PURE half of the automatic key copy (SQL E281). std only, so it compiles and is tested alone (the installer lesson R10).
//   V14-1  SHA-512, HMAC-SHA512 (RFC 4231) and HKDF-SHA512 written here; the key commitment and the machine proof give the SAME text as
//          E281 attach_vault_commit281 and attach_vault_pop281 (shared vectors below, taken from the real E281 functions).
//   V14-2  the sealed copy format: header "ANXV" | format 1 | copy version | key id | salt | nonce. The engine seals the vault key with
//          AES-256-GCM and the WHOLE header as associated data, so a changed byte of the header fails the tag.
//   V14-6  B-13: the random source is checked before a key, a lock or a machine secret is made: repetition count and adaptive proportion
//          tests in the way of NIST SP 800-90B section 4.4, with cutoffs worked out here for a false alarm chance of 2^-30.
//   The decision of one round of the engine loop (what to do next) is a pure function too, so every path is tested without a database.
// Nothing here ever prints a key, a lock or a secret.

// ---------- SHA-512 (FIPS 180-4) ----------
const K512: [u64; 80] = [
    0x428a2f98d728ae22, 0x7137449123ef65cd, 0xb5c0fbcfec4d3b2f, 0xe9b5dba58189dbbc, 0x3956c25bf348b538, 0x59f111f1b605d019, 0x923f82a4af194f9b, 0xab1c5ed5da6d8118,
    0xd807aa98a3030242, 0x12835b0145706fbe, 0x243185be4ee4b28c, 0x550c7dc3d5ffb4e2, 0x72be5d74f27b896f, 0x80deb1fe3b1696b1, 0x9bdc06a725c71235, 0xc19bf174cf692694,
    0xe49b69c19ef14ad2, 0xefbe4786384f25e3, 0x0fc19dc68b8cd5b5, 0x240ca1cc77ac9c65, 0x2de92c6f592b0275, 0x4a7484aa6ea6e483, 0x5cb0a9dcbd41fbd4, 0x76f988da831153b5,
    0x983e5152ee66dfab, 0xa831c66d2db43210, 0xb00327c898fb213f, 0xbf597fc7beef0ee4, 0xc6e00bf33da88fc2, 0xd5a79147930aa725, 0x06ca6351e003826f, 0x142929670a0e6e70,
    0x27b70a8546d22ffc, 0x2e1b21385c26c926, 0x4d2c6dfc5ac42aed, 0x53380d139d95b3df, 0x650a73548baf63de, 0x766a0abb3c77b2a8, 0x81c2c92e47edaee6, 0x92722c851482353b,
    0xa2bfe8a14cf10364, 0xa81a664bbc423001, 0xc24b8b70d0f89791, 0xc76c51a30654be30, 0xd192e819d6ef5218, 0xd69906245565a910, 0xf40e35855771202a, 0x106aa07032bbd1b8,
    0x19a4c116b8d2d0c8, 0x1e376c085141ab53, 0x2748774cdf8eeb99, 0x34b0bcb5e19b48a8, 0x391c0cb3c5c95a63, 0x4ed8aa4ae3418acb, 0x5b9cca4f7763e373, 0x682e6ff3d6b2b8a3,
    0x748f82ee5defb2fc, 0x78a5636f43172f60, 0x84c87814a1f0ab72, 0x8cc702081a6439ec, 0x90befffa23631e28, 0xa4506cebde82bde9, 0xbef9a3f7b2c67915, 0xc67178f2e372532b,
    0xca273eceea26619c, 0xd186b8c721c0c207, 0xeada7dd6cde0eb1e, 0xf57d4f7fee6ed178, 0x06f067aa72176fba, 0x0a637dc5a2c898a6, 0x113f9804bef90dae, 0x1b710b35131c471b,
    0x28db77f523047d84, 0x32caab7b40c72493, 0x3c9ebe0a15c9bebc, 0x431d67c49c100d4c, 0x4cc5d4becb3e42b6, 0x597f299cfc657e2a, 0x5fcb6fab3ad6faec, 0x6c44198c4a475817,
];

pub fn sha512(data: &[u8]) -> [u8; 64] {
    let mut h: [u64; 8] = [
        0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1, 0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179,
    ];
    let mut msg = data.to_vec();
    let bits = (data.len() as u128) * 8;
    msg.push(0x80);
    while msg.len() % 128 != 112 {
        msg.push(0);
    }
    msg.extend_from_slice(&bits.to_be_bytes());
    for block in msg.chunks(128) {
        let mut w = [0u64; 80];
        for i in 0..16 {
            w[i] = u64::from_be_bytes(block[i * 8..i * 8 + 8].try_into().unwrap());
        }
        for i in 16..80 {
            let s0 = w[i - 15].rotate_right(1) ^ w[i - 15].rotate_right(8) ^ (w[i - 15] >> 7);
            let s1 = w[i - 2].rotate_right(19) ^ w[i - 2].rotate_right(61) ^ (w[i - 2] >> 6);
            w[i] = w[i - 16].wrapping_add(s0).wrapping_add(w[i - 7]).wrapping_add(s1);
        }
        let mut v = h;
        for i in 0..80 {
            let s1 = v[4].rotate_right(14) ^ v[4].rotate_right(18) ^ v[4].rotate_right(41);
            let ch = (v[4] & v[5]) ^ (!v[4] & v[6]);
            let t1 = v[7].wrapping_add(s1).wrapping_add(ch).wrapping_add(K512[i]).wrapping_add(w[i]);
            let s0 = v[0].rotate_right(28) ^ v[0].rotate_right(34) ^ v[0].rotate_right(39);
            let maj = (v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2]);
            let t2 = s0.wrapping_add(maj);
            v[7] = v[6];
            v[6] = v[5];
            v[5] = v[4];
            v[4] = v[3].wrapping_add(t1);
            v[3] = v[2];
            v[2] = v[1];
            v[1] = v[0];
            v[0] = t1.wrapping_add(t2);
        }
        for i in 0..8 {
            h[i] = h[i].wrapping_add(v[i]);
        }
    }
    let mut out = [0u8; 64];
    for i in 0..8 {
        out[i * 8..i * 8 + 8].copy_from_slice(&h[i].to_be_bytes());
    }
    out
}

/// HMAC-SHA512 (RFC 2104 with the 128-byte block of SHA-512).
pub fn hmac512(key: &[u8], msg: &[u8]) -> [u8; 64] {
    let mut k = [0u8; 128];
    if key.len() > 128 {
        k[..64].copy_from_slice(&sha512(key));
    } else {
        k[..key.len()].copy_from_slice(key);
    }
    let mut inner = Vec::with_capacity(128 + msg.len());
    inner.extend(k.iter().map(|b| b ^ 0x36));
    inner.extend_from_slice(msg);
    let ih = sha512(&inner);
    let mut outer = Vec::with_capacity(192);
    outer.extend(k.iter().map(|b| b ^ 0x5c));
    outer.extend_from_slice(&ih);
    sha512(&outer)
}

/// HKDF-SHA512 with ONE output block, exactly as E281 attach_vault_hkdf512_281: an empty salt becomes 64 zero bytes (RFC 5869 2.2),
/// PRK = HMAC(salt, ikm), OKM = HMAC(PRK, info || 0x01).
pub fn hkdf512(ikm: &[u8], salt: &[u8], info: &str) -> [u8; 64] {
    let zero = [0u8; 64];
    let s: &[u8] = if salt.is_empty() { &zero } else { salt };
    let prk = hmac512(s, ikm);
    let mut m = info.as_bytes().to_vec();
    m.push(1);
    hmac512(&prk, &m)
}

pub fn hex(b: &[u8]) -> String {
    const H: &[u8; 16] = b"0123456789abcdef";
    let mut s = String::with_capacity(b.len() * 2);
    for x in b {
        s.push(H[(x >> 4) as usize] as char);
        s.push(H[(x & 15) as usize] as char);
    }
    s
}

pub fn unhex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 {
        return None;
    }
    let v = |c: u8| -> Option<u8> {
        match c {
            b'0'..=b'9' => Some(c - b'0'),
            b'a'..=b'f' => Some(c - b'a' + 10),
            b'A'..=b'F' => Some(c - b'A' + 10),
            _ => None,
        }
    };
    s.as_bytes().chunks(2).map(|p| Some(v(p[0])? << 4 | v(p[1])?)).collect()
}

/// lower-case hex of exactly n characters (the shape every E281 door checks)
pub fn hex_shape(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c))
}

/// ATT-45 / V14-1: the key commitment of one sealed copy, the SAME text as E281 attach_vault_commit281.
pub fn commit512(lock_hex: &str, salt_hex: &str, key_id: &str, box_sha512: &str) -> Option<String> {
    let lock = unhex(lock_hex)?;
    let salt = unhex(salt_hex)?;
    let k = hkdf512(&lock, &salt, "anexo-vault-commit-v1");
    Some(hex(&hmac512(&k, format!("anexo-vault-commit-v1|{key_id}|{box_sha512}").as_bytes())))
}

/// ATT-47 / V14-1: the proof of possession of one engine machine for one challenge and one purpose, the SAME text as E281 attach_vault_pop281.
pub fn pop512(secret_hex: &str, machine: &str, purpose: &str, nonce_hex: &str) -> Option<String> {
    let sec = unhex(secret_hex)?;
    Some(hex(&hmac512(&sec, format!("anexo-vault-pop-v1|{purpose}|{machine}|{nonce_hex}").as_bytes())))
}

/// the purposes the E281 challenge door accepts (a typo would be refused by the database; here it never leaves the engine)
pub fn purpose_ok(p: &str) -> bool {
    matches!(p, "put" | "proven" | "recovery" | "test" | "heartbeat" | "rotate")
}

/// comparison without an early exit (no timing hint about how much matched)
pub fn same(a: &[u8], b: &[u8]) -> bool {
    if a.len() != b.len() {
        return false;
    }
    a.iter().zip(b).fold(0u8, |acc, (x, y)| acc | (x ^ y)) == 0
}

// ---------- V14-2: the sealed copy format ----------
pub const BOX_MAGIC: &[u8; 4] = b"ANXV";
pub const BOX_FORMAT: u8 = 1;
/// magic 4 + format 1 + copy version 4 + key id 16 + salt 32 + nonce 12
pub const BOX_HEADER_LEN: usize = 4 + 1 + 4 + 16 + 32 + 12;
/// the vault key 32 + the GCM tag 16
pub const BOX_BODY_LEN: usize = 32 + 16;
pub const BOX_LEN: usize = BOX_HEADER_LEN + BOX_BODY_LEN;

#[derive(Debug, Clone, PartialEq)]
pub struct BoxHeader {
    pub version: u32,
    pub key_id: String,
    pub salt: [u8; 32],
    pub nonce: [u8; 12],
}

/// The header bytes; they are ALSO the associated data of the AES-256-GCM seal, so none of them can be changed without failing the tag.
pub fn box_header(h: &BoxHeader) -> Option<Vec<u8>> {
    if h.version == 0 || !hex_shape(&h.key_id, 32) {
        return None;
    }
    let mut b = Vec::with_capacity(BOX_HEADER_LEN);
    b.extend_from_slice(BOX_MAGIC);
    b.push(BOX_FORMAT);
    b.extend_from_slice(&h.version.to_be_bytes());
    b.extend_from_slice(&unhex(&h.key_id)?);
    b.extend_from_slice(&h.salt);
    b.extend_from_slice(&h.nonce);
    Some(b)
}

/// Split a box read back from the backup storage: the header (parsed), the header bytes (associated data) and the sealed body.
pub fn box_parse(b: &[u8]) -> Result<(BoxHeader, &[u8], &[u8]), &'static str> {
    if b.len() != BOX_LEN {
        return Err("box_length");
    }
    if &b[..4] != BOX_MAGIC {
        return Err("box_magic");
    }
    if b[4] != BOX_FORMAT {
        return Err("box_format");
    }
    let version = u32::from_be_bytes(b[5..9].try_into().unwrap());
    if version == 0 {
        return Err("box_version");
    }
    let key_id = hex(&b[9..25]);
    let salt: [u8; 32] = b[25..57].try_into().unwrap();
    let nonce: [u8; 12] = b[57..69].try_into().unwrap();
    Ok((BoxHeader { version, key_id, salt, nonce }, &b[..BOX_HEADER_LEN], &b[BOX_HEADER_LEN..]))
}

/// the relative place of a copy on the backup storage, as E281 names it ("attach-vault/v<n>.box"); nothing else is ever written
pub fn box_rel_path(version: u32) -> String {
    format!("attach-vault/v{version}.box")
}

pub fn box_path_ok(rel: &str, version: u32) -> bool {
    rel == box_rel_path(version)
}

// ---------- V14-6 / B-13: random source health tests (NIST SP 800-90B section 4.4) ----------
/// Claimed min-entropy per byte for the tests. 6 bits is far below what a working operating system source gives (8), so a healthy source
/// passes with a huge margin, while a stuck or badly biased one is caught.
pub const CLAIMED_H: f64 = 6.0;
/// false alarm chance of one test run (SP 800-90B suggests 2^-20 to 2^-40)
pub const ALPHA_LOG2: f64 = -30.0;
pub const APT_WINDOW: usize = 512;

/// Repetition count cutoff: C = 1 + ceil(-log2(alpha) / H)  (SP 800-90B 4.4.1)
pub fn rct_cutoff() -> usize {
    1 + ((-ALPHA_LOG2) / CLAIMED_H).ceil() as usize
}

fn ln_choose(n: usize, k: usize) -> f64 {
    let mut s = 0.0;
    for i in 0..k {
        s += ((n - i) as f64).ln() - ((i + 1) as f64).ln();
    }
    s
}

/// Adaptive proportion cutoff: the smallest C with P(X >= C) <= alpha for X ~ Binomial(W - 1, 2^-H)  (SP 800-90B 4.4.2: the first sample of a
/// window is counted again among the other W - 1 samples; C counts the first sample too, so the test fails when the count reaches C).
pub fn apt_cutoff() -> usize {
    let n = APT_WINDOW - 1;
    let p = 2f64.powf(-CLAIMED_H);
    let alpha = 2f64.powf(ALPHA_LOG2);
    let ln_p = p.ln();
    let ln_q = (1.0 - p).ln();
    // tail from c upward, worked out from the top so tiny terms are not lost
    let mut tail = 0.0;
    let mut c = n;
    loop {
        tail += (ln_choose(n, c) + c as f64 * ln_p + (n - c) as f64 * ln_q).exp();
        if tail > alpha {
            return c + 2; // count c+1 others still within alpha, plus the first sample itself
        }
        if c == 0 {
            return 1;
        }
        c -= 1;
    }
}

/// B-13: true only when a sample of the source passes both health tests and is not a constant. The engine draws this sample from the SAME
/// operating system source right before it makes a key, a lock or a machine secret; a failure stops that part of the engine.
pub fn random_health_ok(sample: &[u8]) -> bool {
    if sample.len() < APT_WINDOW * 2 {
        return false;
    }
    let rct = rct_cutoff();
    let mut run = 1usize;
    for i in 1..sample.len() {
        if sample[i] == sample[i - 1] {
            run += 1;
            if run >= rct {
                return false;
            }
        } else {
            run = 1;
        }
    }
    let apt = apt_cutoff();
    for w in sample.chunks_exact(APT_WINDOW) {
        let first = w[0];
        if w.iter().filter(|&&b| b == first).count() >= apt {
            return false;
        }
    }
    true
}

/// a made key, lock or secret is refused when it is all one byte value (a stuck source that slipped through)
pub fn material_ok(k: &[u8]) -> bool {
    k.len() == 32 && k.iter().any(|&b| b != k[0])
}

// ---------- the decision of one round of the engine loop ----------
#[derive(Debug, Clone, PartialEq)]
pub enum Step {
    /// the random source failed its health tests: nothing is made, this part of the engine stops (B-13)
    StopBadRandom,
    /// the database has no Vault, or the backup storage is not mounted: wait, never write elsewhere
    WaitStore,
    /// no machine secret on this server: make one and enroll
    Enroll,
    /// enrolled but on hold (a new machine waits for the hold minutes, the Hub was told)
    WaitHold,
    /// the vault key file is gone and a proven copy exists: recover it automatically
    Recover,
    /// no vault key and no copy at all: make the key once (never replace one)
    MakeKey,
    /// a put of this version is half done on this server: finish it (prove it) with the saved lock
    Resume(u32),
    /// a key exists, no proven copy yet (or renewal is due): make and put a new copy
    Put,
    /// the daily check is due
    Check,
    /// the monthly open test is due
    Test,
    /// nothing to do this round
    Idle,
}

#[derive(Debug, Clone, Default)]
pub struct Facts {
    pub random_ok: bool,
    pub vault_present: bool,
    pub box_mounted: bool,
    pub machine_saved: bool,
    pub machine_usable: bool,
    pub key_on_disk: bool,
    pub copy_version: Option<u32>,
    pub pending_version: Option<u32>,
    pub resume_saved: Option<u32>,
    pub check_due: bool,
    pub test_due: bool,
    pub rotate_due: bool,
}

pub fn decide(f: &Facts) -> Step {
    if !f.random_ok {
        return Step::StopBadRandom;
    }
    if !f.vault_present || !f.box_mounted {
        return Step::WaitStore;
    }
    if !f.machine_saved {
        return Step::Enroll;
    }
    if !f.machine_usable {
        return Step::WaitHold;
    }
    if !f.key_on_disk {
        return if f.copy_version.is_some() { Step::Recover } else if f.pending_version.is_none() { Step::MakeKey } else { Step::WaitStore };
    }
    if let (Some(p), Some(s)) = (f.pending_version, f.resume_saved) {
        if p == s {
            return Step::Resume(p);
        }
    }
    if f.pending_version.is_some() {
        // a pending copy whose lock this server does not hold cannot be proven by it; the Hub shows it, nothing is forced
        return Step::Idle;
    }
    if f.copy_version.is_none() || f.rotate_due {
        return Step::Put;
    }
    if f.check_due {
        return Step::Check;
    }
    if f.test_due {
        return Step::Test;
    }
    Step::Idle
}

/// plain words for the engine log (never a key, a lock or a secret)
pub fn step_words(s: &Step) -> &'static str {
    match s {
        Step::StopBadRandom => "the random source failed its health tests; nothing is made",
        Step::WaitStore => "waiting for the lock store or the backup storage",
        Step::Enroll => "enrolling this machine",
        Step::WaitHold => "this machine is on its hold time",
        Step::Recover => "the key file is gone; recovering it from the proven copy",
        Step::MakeKey => "making the vault key once",
        Step::Resume(_) => "finishing a copy that was put but not yet proven",
        Step::Put => "making and putting a new copy",
        Step::Check => "daily check of the copy",
        Step::Test => "monthly open test of the copy",
        Step::Idle => "nothing to do",
    }
}

/// V14-9 / B-20: the subject of a key copy notice mail: the notice number, the record head number and the mark (the same three the Hub card shows).
/// None when a value has the wrong shape (the mark is four groups of four upper-case hex characters).
/// The local mail server refused the RECIPIENT for good (5xx on RCPT, e.g. 550 5.1.1 user unknown): the mailbox does not exist yet. Such a refusal is
/// not a delivery try of the notice (it would burn the 12 tries and end the notice as failed before the mailbox is made); the notice stays queued.
pub fn rcpt_unknown(err: &str) -> bool {
    err.starts_with("RCPT TO:<") && err.split('\u{2192}').nth(1).map(|r| r.trim_start().starts_with('5')).unwrap_or(false)
}

pub fn alert_subject(id: i64, size: i64, mark: &str) -> Option<String> {
    let ok_mark = mark.len() == 19 && mark.split(' ').count() == 4 && mark.split(' ').all(|g| g.len() == 4 && g.bytes().all(|b| b.is_ascii_digit() || (b'A'..=b'F').contains(&b)));
    if id <= 0 || size < 0 || !ok_mark {
        return None;
    }
    Some(format!("Anexomail key copy notice {id} (record {size} mark {mark})"))
}

/// V14-9: the mail body = the exact signed text from the database, then a signature block (key id, the SHA-256 of the text, the statement signature).
/// The signed text itself is never changed, so its fingerprint in the block equals the one the database stores when the mail is marked sent.
pub fn alert_body(text: &str, kid: &str, text256: &str, sig: &str) -> Option<String> {
    if text.trim().is_empty() || !hex_shape(kid, 16) || !hex_shape(text256, 64) || sig.is_empty() || sig.contains(['\n', '\r']) {
        return None;
    }
    Some(format!("{text}\n\n-- \nSigned by Anexomail (key {kid}). Text fingerprint: {text256}\nSignature: {sig}\n"))
}

#[cfg(test)]
mod tests {
    #[test]
    fn a_missing_mailbox_is_not_a_delivery_try() {
        assert!(rcpt_unknown("RCPT TO:<security@anexomail.com> \u{2192} 550 5.1.1 <security@anexomail.com>: Recipient address rejected: User unknown"));
        assert!(!rcpt_unknown("RCPT TO:<security@anexomail.com> \u{2192} 451 4.3.0 try again later"));
        assert!(!rcpt_unknown("SMTP socket: connection refused"));
        assert!(!rcpt_unknown("DATA refused: 554 5.7.1"));
    }
    use super::*;

    #[test]
    fn sha512_and_hmac_known_answers() {
        assert_eq!(hex(&sha512(b"abc")), "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f");
        assert_eq!(hex(&sha512(b"")), "cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e");
        // RFC 4231 test case 2
        assert_eq!(hex(&hmac512(b"Jefe", b"what do ya want for nothing?")), "164b7a7bfcf819e2e395fbe73b56e0a387bd64222e831fd610270cd7ea2505549758bf75c05a994a6d034f65f8f0e6fdcaeab1a34d4a6b4b636e070a38bce737");
        // RFC 4231 test case 6 (a key longer than the block is hashed first)
        assert_eq!(hex(&hmac512(&[0xaa; 131], b"Test Using Larger Than Block-Size Key - Hash Key First")), "80b24263c7c1a3ebb71493c1dd7be8b49b46d1f41b4aeec1121b013783f8f3526b56d037e05f2598bd0fd2215d6a1e5295e64f73f63f0aec8b915a985d786598");
    }

    #[test]
    fn the_same_text_as_e281() {
        // vectors from the real E281 functions on PostgreSQL 16 (26 Dec 2026)
        assert_eq!(hex(&hkdf512(&[0x11; 32], &[0x22; 32], "anexo-vault-commit-v1")), "956b05c5ed5ae543b98f117915093730b709faa8cc400aa2f6dbe0875d191db38616be398905a0add6d02b99666c8a812a84dad0de84071828f72c1cd6af148d");
        assert_eq!(hex(&hkdf512(&[0x11; 32], &[], "x")), "1cd6d926cc96cca6c20be8effe82bfcf1fa87e9cdce7d1a9c90a24c3eea4f76dbabf6cee9b523055ea4e011f36e5c171834f59f5a702decdd94b9a006e1333b4");
        assert_eq!(commit512(&"11".repeat(32), &"22".repeat(32), &"ab".repeat(16), &"d".repeat(128)).unwrap(),
                   "cb25ece2735bb6f8ae42c7fe2d4985c007a3b9e22b730898ccf92a6a495fbc4faebcfb455086df85fbdf23ee9ae020cc30fab1d486874251b902f0e68d97c27d");
        assert_eq!(pop512(&"33".repeat(32), "0c3f5a2e-7b1d-4e8a-9f60-2d4b8c1e7a35", "put", &"cd".repeat(32)).unwrap(),
                   "6e63528ace8627aba784b05b8f5ee5a71cbfa79efe80ae3438763ac25653d38ee3c5744e076756d64c512fa723de9f2bd052a706984e4049398202faa50a4740");
        // another lock, another box, another purpose: another text
        assert_ne!(commit512(&"12".repeat(32), &"22".repeat(32), &"ab".repeat(16), &"d".repeat(128)), commit512(&"11".repeat(32), &"22".repeat(32), &"ab".repeat(16), &"d".repeat(128)));
        assert_ne!(pop512(&"33".repeat(32), "0c3f5a2e-7b1d-4e8a-9f60-2d4b8c1e7a35", "test", &"cd".repeat(32)), pop512(&"33".repeat(32), "0c3f5a2e-7b1d-4e8a-9f60-2d4b8c1e7a35", "put", &"cd".repeat(32)));
        assert!(commit512("zz", "", "", "").is_none());
    }

    #[test]
    fn box_round_trip_and_refusals() {
        let h = BoxHeader { version: 3, key_id: "0123456789abcdef0123456789abcdef".into(), salt: [7; 32], nonce: [9; 12] };
        let mut b = box_header(&h).unwrap();
        assert_eq!(b.len(), BOX_HEADER_LEN);
        b.extend_from_slice(&[1; BOX_BODY_LEN]);
        let (p, aad, body) = box_parse(&b).unwrap();
        assert_eq!(p, h);
        assert_eq!(aad.len(), BOX_HEADER_LEN);
        assert_eq!(body.len(), BOX_BODY_LEN);
        assert!(BOX_LEN >= 64 && BOX_LEN <= 4096, "the E281 put door accepts 64..4096 bytes");
        let mut x = b.clone();
        x[0] = b'B';
        assert_eq!(box_parse(&x).unwrap_err(), "box_magic");
        let mut x = b.clone();
        x[4] = 2;
        assert_eq!(box_parse(&x).unwrap_err(), "box_format");
        assert_eq!(box_parse(&b[..BOX_LEN - 1]).unwrap_err(), "box_length");
        assert!(box_header(&BoxHeader { version: 0, ..h.clone() }).is_none());
        assert!(box_header(&BoxHeader { key_id: "XYZ".into(), ..h.clone() }).is_none());
        assert_eq!(box_rel_path(4), "attach-vault/v4.box");
        assert!(box_path_ok("attach-vault/v4.box", 4) && !box_path_ok("../v4.box", 4));
    }

    #[test]
    fn health_tests_pass_good_and_stop_bad() {
        assert_eq!(rct_cutoff(), 6);
        let apt = apt_cutoff();
        assert!(apt > 5 && apt < 40, "adaptive proportion cutoff {apt}");
        // a good-looking sample (SHA-512 counter stream) passes
        let mut good = Vec::new();
        let mut i = 0u32;
        while good.len() < 2048 {
            good.extend_from_slice(&sha512(&i.to_be_bytes()));
            i += 1;
        }
        assert!(random_health_ok(&good));
        // a stuck source fails, a source stuck for six bytes fails, a heavily biased one fails, too short fails
        assert!(!random_health_ok(&[0u8; 2048]));
        let mut stuck = good.clone();
        for b in &mut stuck[100..106] {
            *b = 0x42;
        }
        assert!(!random_health_ok(&stuck));
        let biased: Vec<u8> = (0..2048).map(|i| if i % 3 == 0 { 7 } else { (i * 31 % 251) as u8 }).collect();
        assert!(!random_health_ok(&biased));
        assert!(!random_health_ok(&good[..100]));
        assert!(material_ok(&good[..32]) && !material_ok(&[5u8; 32]) && !material_ok(&good[..31]));
    }

    #[test]
    fn every_round_decision() {
        let base = Facts { random_ok: true, vault_present: true, box_mounted: true, machine_saved: true, machine_usable: true, key_on_disk: true, copy_version: Some(1), ..Default::default() };
        assert_eq!(decide(&base), Step::Idle);
        assert_eq!(decide(&Facts { random_ok: false, ..base.clone() }), Step::StopBadRandom);
        assert_eq!(decide(&Facts { box_mounted: false, ..base.clone() }), Step::WaitStore);
        assert_eq!(decide(&Facts { vault_present: false, ..base.clone() }), Step::WaitStore);
        assert_eq!(decide(&Facts { machine_saved: false, ..base.clone() }), Step::Enroll);
        assert_eq!(decide(&Facts { machine_usable: false, ..base.clone() }), Step::WaitHold);
        assert_eq!(decide(&Facts { key_on_disk: false, ..base.clone() }), Step::Recover);
        assert_eq!(decide(&Facts { key_on_disk: false, copy_version: None, ..base.clone() }), Step::MakeKey);
        assert_eq!(decide(&Facts { key_on_disk: false, copy_version: None, pending_version: Some(1), ..base.clone() }), Step::WaitStore);
        assert_eq!(decide(&Facts { copy_version: None, ..base.clone() }), Step::Put);
        assert_eq!(decide(&Facts { rotate_due: true, ..base.clone() }), Step::Put);
        assert_eq!(decide(&Facts { pending_version: Some(2), resume_saved: Some(2), ..base.clone() }), Step::Resume(2));
        assert_eq!(decide(&Facts { pending_version: Some(2), resume_saved: None, ..base.clone() }), Step::Idle);
        assert_eq!(decide(&Facts { check_due: true, test_due: true, ..base.clone() }), Step::Check);
        assert_eq!(decide(&Facts { test_due: true, ..base.clone() }), Step::Test);
        for s in [Step::StopBadRandom, Step::Idle, Step::Put] {
            let w = step_words(&s);
            assert!(!w.contains("key:") && !w.is_empty());
        }
        assert!(purpose_ok("heartbeat") && !purpose_ok("read"));
    }

    #[test]
    fn alert_mail_subject_and_body_keep_the_head_number_and_the_signed_text() {
        assert_eq!(alert_subject(7, 11, "B959 7CCA 8B82 A8B6").unwrap(), "Anexomail key copy notice 7 (record 11 mark B959 7CCA 8B82 A8B6)");
        for bad in ["b959 7cca 8b82 a8b6", "B959 7CCA 8B82", "B959-7CCA-8B82-A8B6", "B959 7CCA 8B82 A8BZ", ""] {
            assert!(alert_subject(7, 11, bad).is_none(), "{bad}");
        }
        assert!(alert_subject(0, 11, "B959 7CCA 8B82 A8B6").is_none() && alert_subject(7, -1, "B959 7CCA 8B82 A8B6").is_none());
        let text = "Anexomail attachment key copy: important notice\n\nRecord head number: 11\nRecord mark: B959 7CCA 8B82 A8B6";
        let b = alert_body(text, &"ab".repeat(8), &"cd".repeat(32), "v1.abababababababab.1798000000.ed.pq").unwrap();
        assert!(b.starts_with(text), "the signed text is carried unchanged");
        assert!(b.contains("Text fingerprint: ") && b.contains("Signature: v1."));
        assert!(alert_body("  ", &"ab".repeat(8), &"cd".repeat(32), "s").is_none());
        assert!(alert_body(text, "short", &"cd".repeat(32), "s").is_none());
        assert!(alert_body(text, &"ab".repeat(8), &"cd".repeat(32), "a\nb").is_none(), "a signature never breaks the line");
    }
}
