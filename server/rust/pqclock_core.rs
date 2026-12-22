// AW-PQC N4 (his 22 Dec 2026 21:04 and 21:33 words: "CODES MAIN DALO VAADA
// AWAM SE KIYA HUWA ... NAHI JUMALA HATY GA CODES MAIN AYE GA"; "N4 ... SHURU
// KERO DUNIYA KA ITIHAS LIKH RAHAY HO"). Business Premium and Business Max only.
//
// LOCK MAIL WITH THE RECIPIENT'S POST-QUANTUM KEY, exactly as RFC 9980 and
// RFC 9580 say, nothing invented:
//   * session key: 32 random bytes from the system (AES-256);
//   * per recipient one v6 PKESK (packet 1): the composite KEM of the
//     recipient's encryption subkey, algorithm 35 (ML-KEM-768 + X25519) or 36
//     (ML-KEM-1024 + X448); both KEMs run, the key encryption key is
//     SHA3-256(mlkemShare || ecdhShare || ecdhCipherText || ecdhPublicKey ||
//     algId || "OpenPGPCompositeKDFv1" || 21) and wraps the session key with
//     AES-256 key wrap (RFC 3394, 64-bit integrity check);
//   * one SEIPD v2 packet (packet 18): AES-256, AEAD mode OCB (the mode every
//     RFC 9580 implementation must have), 32-byte salt, HKDF-SHA256 message
//     key, 256 KiB chunks, a tag per chunk and a final tag over the length.
// A broken mail is never half-opened: a wrong tag anywhere refuses the whole
// message. Opening (open_message) is the same mathematics the other way round;
// on our side it serves the proof tests and the device (the private key never
// reaches our server).
// Pure Rust, no network, no clock. Tested against the OFFICIAL RFC 9980
// sample messages and secret keys (ML-KEM-768+X25519 and ML-KEM-1024+X448).

#![allow(dead_code)] // the opening half is used by tests today and by the device kernel in N2
use aes::cipher::{generic_array::GenericArray, KeyInit};
use ocb3::aead::AeadInPlace;
use sha2::Digest;

pub const ALG_KEM768: u8 = 35;
pub const ALG_KEM1024: u8 = 36;
const DOMSEP: &[u8] = b"OpenPGPCompositeKDFv1";
const CHUNK_OCTET: u8 = 12; // 2^(12+6) = 256 KiB per chunk
pub const MAX_RECIPIENTS: usize = 100;
pub const MAX_PLAINTEXT: usize = 64 * 1024 * 1024;

type Ocb = ocb3::Ocb3<aes::Aes256, ocb3::consts::U15, ocb3::consts::U16>;

/// One recipient: the encryption subkey taken from the key the directory
/// handed out (E261 pqc_key_fresh261).
#[derive(Clone, Debug, PartialEq)]
pub struct Recipient {
    pub alg: u8,
    pub subkey_fpr: [u8; 32],
    pub ecdh_pub: Vec<u8>,
    pub mlkem_pub: Vec<u8>,
}

fn sizes(alg: u8) -> Option<(usize, usize, usize)> {
    // (ecdh key, ml-kem public key, ml-kem ciphertext)
    match alg {
        ALG_KEM768 => Some((32, 1184, 1088)),
        ALG_KEM1024 => Some((56, 1568, 1568)),
        _ => None,
    }
}

/// RFC 9980 multiKeyCombine.
pub fn kek(alg: u8, mlkem_ss: &[u8], ecdh_ss: &[u8], ecdh_ct: &[u8], ecdh_pub: &[u8]) -> [u8; 32] {
    let mut h = sha3::Sha3_256::new();
    h.update(mlkem_ss);
    h.update(ecdh_ss);
    h.update(ecdh_ct);
    h.update(ecdh_pub);
    h.update([alg]);
    h.update(DOMSEP);
    h.update([DOMSEP.len() as u8]);
    h.finalize().into()
}

fn rand_bytes<const N: usize>() -> Result<[u8; N], &'static str> {
    let mut b = [0u8; N];
    getrandom::getrandom(&mut b).map_err(|_| "lock_random")?;
    Ok(b)
}

// ---------------------------------------------------------------- packets

fn write_packet(out: &mut Vec<u8>, tag: u8, body: &[u8]) {
    out.push(0xC0 | tag);
    out.push(0xFF);
    out.extend_from_slice(&(body.len() as u32).to_be_bytes());
    out.extend_from_slice(body);
}

/// Reads new-format packets, partial lengths included (a SEIPD may use them).
pub fn read_packets(d: &[u8]) -> Result<Vec<(u8, Vec<u8>)>, &'static str> {
    let mut i = 0usize;
    let mut out = Vec::new();
    while i < d.len() {
        if out.len() > 256 { return Err("lock_shape"); }
        let h = d[i];
        if h & 0xC0 != 0xC0 { return Err("lock_shape"); }
        let tag = h & 0x3F;
        i += 1;
        let mut body = Vec::new();
        loop {
            let a = *d.get(i).ok_or("lock_shape")?;
            let (n, step, last) = if a < 192 {
                (a as usize, 1, true)
            } else if a < 224 {
                let b = *d.get(i + 1).ok_or("lock_shape")? as usize;
                ((((a as usize) - 192) << 8) + b + 192, 2, true)
            } else if a == 255 {
                let s = d.get(i + 1..i + 5).ok_or("lock_shape")?;
                (u32::from_be_bytes([s[0], s[1], s[2], s[3]]) as usize, 5, true)
            } else {
                (1usize << (a & 0x1F), 1, false)
            };
            i += step;
            let end = i.checked_add(n).ok_or("lock_shape")?;
            body.extend_from_slice(d.get(i..end).ok_or("lock_shape")?);
            i = end;
            if body.len() > MAX_PLAINTEXT + (1 << 22) { return Err("lock_too_large"); }
            if last { break; }
        }
        out.push((tag, body));
    }
    Ok(out)
}

fn v6_fpr(body: &[u8]) -> [u8; 32] {
    let mut h = sha2::Sha256::new();
    h.update([0x9B]);
    h.update((body.len() as u32).to_be_bytes());
    h.update(body);
    h.finalize().into()
}

/// The encryption subkey (35 or 36) of a v6 public key, as the directory
/// stores it. A key with no such subkey cannot be locked to.
pub fn recipient_from_key(key: &[u8]) -> Result<Recipient, &'static str> {
    let pk = read_packets(key)?;
    for (tag, body) in pk.iter() {
        if *tag != 14 { continue; }
        if body.len() < 10 || body[0] != 6 { continue; }
        let alg = body[5];
        let Some((el, ml, _)) = sizes(alg) else { continue };
        let n = u32::from_be_bytes([body[6], body[7], body[8], body[9]]) as usize;
        if n != el + ml || body.len() != 10 + n { return Err("lock_key_shape"); }
        return Ok(Recipient {
            alg,
            subkey_fpr: v6_fpr(body),
            ecdh_pub: body[10..10 + el].to_vec(),
            mlkem_pub: body[10 + el..10 + el + ml].to_vec(),
        });
    }
    Err("lock_no_encryption_key")
}

// ---------------------------------------------------------------- KEM

fn ecdh_encaps(alg: u8, pubkey: &[u8]) -> Result<(Vec<u8>, Vec<u8>), &'static str> {
    if alg == ALG_KEM768 {
        let p: [u8; 32] = pubkey.try_into().map_err(|_| "lock_key_shape")?;
        let s = x25519_dalek::StaticSecret::from(rand_bytes::<32>()?);
        let v = x25519_dalek::PublicKey::from(&s);
        let x = s.diffie_hellman(&x25519_dalek::PublicKey::from(p));
        if !x.was_contributory() { return Err("lock_key_shape"); }
        Ok((v.as_bytes().to_vec(), x.as_bytes().to_vec()))
    } else {
        let p = x448::PublicKey::from_bytes(pubkey).ok_or("lock_key_shape")?;
        let s = x448::Secret::from(rand_bytes::<56>()?);
        let v = x448::PublicKey::from(&s);
        let x = s.as_diffie_hellman(&p).ok_or("lock_key_shape")?;
        Ok((v.as_bytes().to_vec(), x.as_bytes().to_vec()))
    }
}

fn ecdh_decaps(alg: u8, secret: &[u8], ct: &[u8]) -> Result<Vec<u8>, &'static str> {
    if alg == ALG_KEM768 {
        let s: [u8; 32] = secret.try_into().map_err(|_| "open_key_shape")?;
        let c: [u8; 32] = ct.try_into().map_err(|_| "open_shape")?;
        let x = x25519_dalek::StaticSecret::from(s).diffie_hellman(&x25519_dalek::PublicKey::from(c));
        if !x.was_contributory() { return Err("open_bad"); }
        Ok(x.as_bytes().to_vec())
    } else {
        let s = x448::Secret::from_bytes(secret).ok_or("open_key_shape")?;
        let c = x448::PublicKey::from_bytes(ct).ok_or("open_shape")?;
        Ok(s.as_diffie_hellman(&c).ok_or("open_bad")?.as_bytes().to_vec())
    }
}

fn mlkem_encaps(alg: u8, pubkey: &[u8]) -> Result<(Vec<u8>, Vec<u8>), &'static str> {
    use fips203::traits::{Encaps, SerDes};
    if alg == ALG_KEM768 {
        let ek = fips203::ml_kem_768::EncapsKey::try_from_bytes(pubkey.try_into().map_err(|_| "lock_key_shape")?)
            .map_err(|_| "lock_key_shape")?;
        let (ss, ct) = ek.try_encaps().map_err(|_| "lock_random")?;
        Ok((ct.into_bytes().to_vec(), ss.into_bytes().to_vec()))
    } else {
        let ek = fips203::ml_kem_1024::EncapsKey::try_from_bytes(pubkey.try_into().map_err(|_| "lock_key_shape")?)
            .map_err(|_| "lock_key_shape")?;
        let (ss, ct) = ek.try_encaps().map_err(|_| "lock_random")?;
        Ok((ct.into_bytes().to_vec(), ss.into_bytes().to_vec()))
    }
}

fn mlkem_decaps(alg: u8, seed: &[u8], ct: &[u8]) -> Result<Vec<u8>, &'static str> {
    use fips203::traits::{Decaps, KeyGen, SerDes};
    if seed.len() != 64 { return Err("open_key_shape"); }
    let d: [u8; 32] = seed[..32].try_into().unwrap();
    let z: [u8; 32] = seed[32..].try_into().unwrap();
    if alg == ALG_KEM768 {
        let (_, dk) = fips203::ml_kem_768::KG::keygen_from_seed(d, z);
        let c = fips203::ml_kem_768::CipherText::try_from_bytes(ct.try_into().map_err(|_| "open_shape")?)
            .map_err(|_| "open_shape")?;
        Ok(dk.try_decaps(&c).map_err(|_| "open_bad")?.into_bytes().to_vec())
    } else {
        let (_, dk) = fips203::ml_kem_1024::KG::keygen_from_seed(d, z);
        let c = fips203::ml_kem_1024::CipherText::try_from_bytes(ct.try_into().map_err(|_| "open_shape")?)
            .map_err(|_| "open_shape")?;
        Ok(dk.try_decaps(&c).map_err(|_| "open_bad")?.into_bytes().to_vec())
    }
}

/// One v6 PKESK body for one recipient.
pub fn pkesk_for(r: &Recipient, session_key: &[u8; 32]) -> Result<Vec<u8>, &'static str> {
    let (el, ml, _) = sizes(r.alg).ok_or("lock_algorithm")?;
    if r.ecdh_pub.len() != el || r.mlkem_pub.len() != ml { return Err("lock_key_shape"); }
    let (ecdh_ct, ecdh_ss) = ecdh_encaps(r.alg, &r.ecdh_pub)?;
    let (mlkem_ct, mlkem_ss) = mlkem_encaps(r.alg, &r.mlkem_pub)?;
    let k = kek(r.alg, &mlkem_ss, &ecdh_ss, &ecdh_ct, &r.ecdh_pub);
    let mut wrapped = [0u8; 40];
    aes_kw::KekAes256::from(k).wrap(session_key, &mut wrapped).map_err(|_| "lock_wrap")?;
    let mut b = Vec::with_capacity(36 + el + ml + 41);
    b.push(6);
    b.push(33);
    b.push(6);
    b.extend_from_slice(&r.subkey_fpr);
    b.push(r.alg);
    b.extend_from_slice(&ecdh_ct);
    b.extend_from_slice(&mlkem_ct);
    b.push(wrapped.len() as u8);
    b.extend_from_slice(&wrapped);
    Ok(b)
}

// ---------------------------------------------------------------- SEIPD v2

fn seipd_keys(session_key: &[u8], salt: &[u8; 32]) -> ([u8; 32], [u8; 7], [u8; 5]) {
    let ad = [0xD2u8, 2, 9, 2, CHUNK_OCTET];
    let hk = hkdf::Hkdf::<sha2::Sha256>::new(Some(salt), session_key);
    let mut okm = [0u8; 39];
    hk.expand(&ad, &mut okm).expect("39 bytes fit HKDF-SHA256");
    let mut key = [0u8; 32];
    key.copy_from_slice(&okm[..32]);
    let mut iv = [0u8; 7];
    iv.copy_from_slice(&okm[32..]);
    (key, iv, ad)
}

fn nonce(iv: &[u8; 7], index: u64) -> [u8; 15] {
    let mut n = [0u8; 15];
    n[..7].copy_from_slice(iv);
    n[7..].copy_from_slice(&index.to_be_bytes());
    n
}

fn seipd_seal(session_key: &[u8; 32], plain: &[u8]) -> Result<Vec<u8>, &'static str> {
    let salt = rand_bytes::<32>()?;
    let (key, iv, ad) = seipd_keys(session_key, &salt);
    let ocb = Ocb::new(GenericArray::from_slice(&key));
    let chunk = 1usize << (CHUNK_OCTET as usize + 6);
    let mut out = Vec::with_capacity(plain.len() + 64 + 16 * (plain.len() / chunk + 2));
    out.extend_from_slice(&[2, 9, 2, CHUNK_OCTET]);
    out.extend_from_slice(&salt);
    let mut index = 0u64;
    for part in plain.chunks(chunk) {
        let mut buf = part.to_vec();
        let tag = ocb
            .encrypt_in_place_detached(GenericArray::from_slice(&nonce(&iv, index)), &ad, &mut buf)
            .map_err(|_| "lock_seal")?;
        out.extend_from_slice(&buf);
        out.extend_from_slice(&tag);
        index += 1;
    }
    let mut fad = ad.to_vec();
    fad.extend_from_slice(&(plain.len() as u64).to_be_bytes());
    let mut empty: Vec<u8> = Vec::new();
    let tag = ocb
        .encrypt_in_place_detached(GenericArray::from_slice(&nonce(&iv, index)), &fad, &mut empty)
        .map_err(|_| "lock_seal")?;
    out.extend_from_slice(&tag);
    Ok(out)
}

fn seipd_open(session_key: &[u8], body: &[u8]) -> Result<Vec<u8>, &'static str> {
    if body.len() < 4 + 32 + 16 || body[0] != 2 { return Err("open_shape"); }
    if body[1] != 9 || body[2] != 2 { return Err("open_algorithm"); }
    let c = body[3];
    if c > 16 { return Err("open_shape"); }
    let salt: [u8; 32] = body[4..36].try_into().unwrap();
    let ad = [0xD2u8, 2, 9, 2, c];
    let hk = hkdf::Hkdf::<sha2::Sha256>::new(Some(&salt), session_key);
    let mut okm = [0u8; 39];
    hk.expand(&ad, &mut okm).map_err(|_| "open_bad")?;
    let ocb = Ocb::new(GenericArray::from_slice(&okm[..32]));
    let iv: [u8; 7] = okm[32..].try_into().unwrap();
    let data = &body[36..body.len() - 16];
    let final_tag = &body[body.len() - 16..];
    let chunk = (1usize << (c as usize + 6)) + 16;
    let mut plain = Vec::with_capacity(data.len());
    let mut index = 0u64;
    for part in data.chunks(chunk) {
        if part.len() < 16 { return Err("open_shape"); }
        let (ct, tag) = part.split_at(part.len() - 16);
        let mut buf = ct.to_vec();
        ocb.decrypt_in_place_detached(
            GenericArray::from_slice(&nonce(&iv, index)), &ad, &mut buf, GenericArray::from_slice(tag),
        ).map_err(|_| "open_bad")?;
        plain.extend_from_slice(&buf);
        index += 1;
    }
    let mut fad = ad.to_vec();
    fad.extend_from_slice(&(plain.len() as u64).to_be_bytes());
    let mut empty: Vec<u8> = Vec::new();
    ocb.decrypt_in_place_detached(
        GenericArray::from_slice(&nonce(&iv, index)), &fad, &mut empty, GenericArray::from_slice(final_tag),
    ).map_err(|_| "open_bad")?;
    Ok(plain)
}

// ---------------------------------------------------------------- whole mail

fn literal(content: &[u8]) -> Vec<u8> {
    // RFC 9580 literal data: format 'b', no file name, date 0.
    let mut b = Vec::with_capacity(content.len() + 6);
    b.push(b'b');
    b.push(0);
    b.extend_from_slice(&[0, 0, 0, 0]);
    b.extend_from_slice(content);
    let mut p = Vec::new();
    write_packet(&mut p, 11, &b);
    p
}

/// Locks one mail for every recipient (the sender's own key may be one of
/// them, so the Sent copy stays readable to him). Binary OpenPGP message.
pub fn lock(recipients: &[Recipient], content: &[u8]) -> Result<Vec<u8>, &'static str> {
    if recipients.is_empty() { return Err("lock_no_recipient"); }
    if recipients.len() > MAX_RECIPIENTS { return Err("lock_too_many"); }
    if content.len() > MAX_PLAINTEXT { return Err("lock_too_large"); }
    let mut seen: Vec<[u8; 32]> = Vec::new();
    let sk = rand_bytes::<32>()?;
    let mut out = Vec::new();
    for r in recipients {
        if seen.contains(&r.subkey_fpr) { continue; }
        seen.push(r.subkey_fpr);
        write_packet(&mut out, 1, &pkesk_for(r, &sk)?);
    }
    write_packet(&mut out, 18, &seipd_seal(&sk, &literal(content))?);
    Ok(out)
}

/// The session key from the PKESK meant for this subkey (device side).
pub fn session_key_from(pkesk: &[u8], alg: u8, ecdh_pub: &[u8], ecdh_secret: &[u8], mlkem_seed: &[u8])
    -> Result<Vec<u8>, &'static str>
{
    let (el, _, mc) = sizes(alg).ok_or("open_algorithm")?;
    if pkesk.len() < 36 || pkesk[0] != 6 || pkesk[1] != 33 || pkesk[2] != 6 { return Err("open_shape"); }
    if pkesk[35] != alg { return Err("open_algorithm"); }
    let rest = &pkesk[36..];
    if rest.len() < el + mc + 1 { return Err("open_shape"); }
    let ecdh_ct = &rest[..el];
    let mlkem_ct = &rest[el..el + mc];
    let n = rest[el + mc] as usize;
    let c = &rest[el + mc + 1..];
    if c.len() != n || n < 24 || n % 8 != 0 { return Err("open_shape"); }
    let ecdh_ss = ecdh_decaps(alg, ecdh_secret, ecdh_ct)?;
    let mlkem_ss = mlkem_decaps(alg, mlkem_seed, mlkem_ct)?;
    let k = kek(alg, &mlkem_ss, &ecdh_ss, ecdh_ct, ecdh_pub);
    let mut out = vec![0u8; n - 8];
    aes_kw::KekAes256::from(k).unwrap(c, &mut out).map_err(|_| "open_bad")?;
    Ok(out)
}

/// The secret encryption subkey (packet 7, unprotected) the device holds.
pub struct Secret {
    pub alg: u8,
    pub fpr: [u8; 32],
    pub ecdh_pub: Vec<u8>,
    pub ecdh_secret: Vec<u8>,
    pub mlkem_seed: Vec<u8>,
}

pub fn secret_from_key(key: &[u8]) -> Result<Secret, &'static str> {
    for (tag, body) in read_packets(key)? {
        if tag != 7 || body.len() < 10 || body[0] != 6 { continue; }
        let alg = body[5];
        let Some((el, ml, _)) = sizes(alg) else { continue };
        let n = u32::from_be_bytes([body[6], body[7], body[8], body[9]]) as usize;
        if n != el + ml || body.len() < 10 + n + 1 { return Err("open_key_shape"); }
        if body[10 + n] != 0 { return Err("open_key_protected"); }
        let s = &body[11 + n..];
        if s.len() != el + 64 { return Err("open_key_shape"); }
        return Ok(Secret {
            alg,
            fpr: v6_fpr(&body[..10 + n]),
            ecdh_pub: body[10..10 + el].to_vec(),
            ecdh_secret: s[..el].to_vec(),
            mlkem_seed: s[el..].to_vec(),
        });
    }
    Err("open_no_key")
}

/// Opens a locked mail with the device's secret subkey and returns the
/// decrypted packet stream (literal data and, if present, signatures).
pub fn open_message(msg: &[u8], sec: &Secret) -> Result<Vec<u8>, &'static str> {
    let pk = read_packets(msg)?;
    let mut session: Option<Vec<u8>> = None;
    let mut sealed: Option<&Vec<u8>> = None;
    for (tag, body) in pk.iter() {
        match tag {
            1 if session.is_none() && body.len() > 36 && body[3..35] == sec.fpr => {
                session = Some(session_key_from(body, sec.alg, &sec.ecdh_pub, &sec.ecdh_secret, &sec.mlkem_seed)?);
            }
            1 => {}
            18 => sealed = Some(body),
            _ => return Err("open_shape"),
        }
    }
    let sk = session.ok_or("open_not_for_this_key")?;
    seipd_open(&sk, sealed.ok_or("open_shape")?)
}

/// The content of the first literal data packet in a decrypted stream.
pub fn literal_content(stream: &[u8]) -> Result<Vec<u8>, &'static str> {
    for (tag, body) in read_packets(stream)? {
        if tag == 11 {
            if body.len() < 6 { return Err("open_shape"); }
            let nl = body[1] as usize;
            let start = 2 + nl + 4;
            return Ok(body.get(start..).ok_or("open_shape")?.to_vec());
        }
    }
    Err("open_no_literal")
}

/// One file that rides INSIDE the locked mail.
pub struct LockFile {
    pub name: String,
    pub mime: String,
    pub data: Vec<u8>,
}
pub const MAX_LOCK_FILES: usize = 20;
pub const MAX_LOCK_SUBJECT: usize = 400;

fn b64_lines(d: &[u8], out: &mut Vec<u8>) {
    const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut col = 0usize;
    for c in d.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        let q = [T[(n >> 18) as usize & 63], T[(n >> 12) as usize & 63], if c.len() > 1 { T[(n >> 6) as usize & 63] } else { b'=' }, if c.len() > 2 { T[n as usize & 63] } else { b'=' }];
        out.extend_from_slice(&q);
        col += 4;
        if col >= 76 { out.extend_from_slice(b"\r\n"); col = 0; }
    }
    if col > 0 { out.extend_from_slice(b"\r\n"); }
}
fn b64_word(d: &[u8]) -> String {
    let mut v = Vec::new();
    b64_lines(d, &mut v);
    String::from_utf8(v).unwrap_or_default().replace("\r\n", "")
}
/// A header value that carries any language safely (RFC 2047 B words, cut at character borders). A line break or control character is refused.
fn header_words(text: &str) -> Result<String, &'static str> {
    if text.chars().any(|c| c.is_control()) { return Err("lock_subject"); }
    if text.is_ascii() && text.len() <= 60 && !text.contains("=?") { return Ok(text.to_string()); }
    let mut words: Vec<String> = Vec::new();
    let mut cur = String::new();
    for ch in text.chars() {
        if cur.len() + ch.len_utf8() > 39 { words.push(format!("=?UTF-8?B?{}?=", b64_word(cur.as_bytes()))); cur.clear(); }
        cur.push(ch);
    }
    if !cur.is_empty() { words.push(format!("=?UTF-8?B?{}?=", b64_word(cur.as_bytes()))); }
    Ok(words.join("\r\n "))
}
fn mime_type_ok(t: &str) -> bool {
    let tok = |x: &str| !x.is_empty() && x.len() <= 80 && x.bytes().all(|b| b.is_ascii_alphanumeric() || b"!#$&-^_.+".contains(&b));
    matches!(t.split_once('/'), Some((a, b)) if tok(a) && tok(b))
}
/// The file name for a header: a plain ASCII fallback and the full name percent-encoded (RFC 2231). A path, a control character or an empty name is refused.
fn file_name_params(name: &str) -> Result<(String, String), &'static str> {
    let n = name.trim();
    if n.is_empty() || n.len() > 255 || n.chars().any(|c| c.is_control() || c == '/' || c == '\\') || n == "." || n == ".." { return Err("lock_file_name"); }
    let ascii: String = n.chars().map(|c| if c.is_ascii_alphanumeric() || " .-_()".contains(c) { c } else { '_' }).collect();
    let mut pct = String::new();
    for b in n.bytes() {
        if b.is_ascii_alphanumeric() || b"-._".contains(&b) { pct.push(b as char); } else { pct.push_str(&format!("%{:02X}", b)); }
    }
    Ok((ascii, pct))
}
/// The whole mail as ONE entity that is locked together (pure, tested): the real Subject as a protected header (RFC 9788, hp="cipher"), the text, and every
/// file. After the lock nothing of it is readable on the road: not the subject, not a file name, not a file. The outer mail carries only OUTER_SUBJECT.
pub const OUTER_SUBJECT: &str = "[...]";
pub fn protected_entity(subject: Option<&str>, text: &str, files: &[LockFile]) -> Result<Vec<u8>, &'static str> {
    if files.len() > MAX_LOCK_FILES { return Err("lock_files_many"); }
    let subject = subject.map(|x| x.trim()).filter(|x| !x.is_empty());
    if let Some(sj) = subject { if sj.chars().count() > MAX_LOCK_SUBJECT { return Err("lock_subject"); } }
    if text.is_empty() && files.is_empty() { return Err("bad_lock"); }
    let total: usize = files.iter().map(|f| f.data.len()).sum::<usize>() + text.len();
    if total > MAX_PLAINTEXT / 2 { return Err("lock_too_large"); }
    let rnd = rand_bytes::<16>()?;
    let boundary: String = format!("anexo-{}", rnd.iter().map(|b| format!("{:02x}", b)).collect::<String>());
    let mut out: Vec<u8> = Vec::with_capacity(total * 4 / 3 + 2048);
    out.extend_from_slice(b"MIME-Version: 1.0\r\n");
    if let Some(sj) = subject { out.extend_from_slice(format!("Subject: {}\r\n", header_words(sj)?).as_bytes()); }
    out.extend_from_slice(format!("Content-Type: multipart/mixed; boundary=\"{}\"; hp=\"cipher\"\r\n\r\n", boundary).as_bytes());
    out.extend_from_slice(format!("--{}\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Transfer-Encoding: base64\r\n\r\n", boundary).as_bytes());
    b64_lines(text.as_bytes(), &mut out);
    for f in files {
        if f.data.is_empty() { return Err("lock_file_empty"); }
        let (ascii, pct) = file_name_params(&f.name)?;
        let mime = if mime_type_ok(&f.mime) { f.mime.to_ascii_lowercase() } else { "application/octet-stream".to_string() };
        out.extend_from_slice(format!("--{}\r\nContent-Type: {}\r\nContent-Transfer-Encoding: base64\r\nContent-Disposition: attachment; filename=\"{}\";\r\n filename*=UTF-8''{}\r\n\r\n", boundary, mime, ascii, pct).as_bytes());
        b64_lines(&f.data, &mut out);
    }
    out.extend_from_slice(format!("--{}--\r\n", boundary).as_bytes());
    Ok(out)
}

/// ASCII armor (RFC 9580 section 6, no CRC as v6 asks).
pub fn armor(bin: &[u8]) -> String {
    const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut s = String::from("-----BEGIN PGP MESSAGE-----\n\n");
    let mut line = 0;
    for c in bin.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        for k in 0..4 {
            if k <= c.len() { s.push(T[((n >> (18 - 6 * k)) & 63) as usize] as char); } else { s.push('='); }
        }
        line += 4;
        if line == 64 { s.push('\n'); line = 0; }
    }
    if line != 0 { s.push('\n'); }
    s.push_str("-----END PGP MESSAGE-----\n");
    s
}

pub fn words(reason: &str) -> &'static str {
    match reason {
        "lock_subject" => "The subject could not be locked. Remove line breaks or shorten it.",
        "lock_file_name" => "A file name could not be used. Rename the file and try again.",
        "lock_files_many" => "A locked mail can carry at most 20 files.",
        "lock_file_empty" => "One of the files is empty. Remove it and try again.",
        "lock_file" => "A file could not be read. Attach it again.",
        "lock_no_recipient" => "There is nobody to lock this mail for.",
        "lock_no_encryption_key" => "This person's mail key has no part that can lock mail.",
        "lock_key_shape" => "This person's mail key could not be read.",
        "lock_too_many" => "Locked mail can go to at most 100 people at once.",
        "lock_too_large" => "This mail is too large to lock.",
        "lock_key_changed" => "This person's mail key changed a moment ago. Please send again.",
        "lock_key_gone" => "This person no longer has a mail key, so the mail was not sent locked.",
        _ => "The mail could not be locked. Nothing was sent.",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const M65: &[u8] = include_bytes!("pqclock_vector_65_message.bin");
    const S65: &[u8] = include_bytes!("pqclock_vector_65_sk.bin");
    const M87: &[u8] = include_bytes!("pqclock_vector_87_message.bin");
    const S87: &[u8] = include_bytes!("pqclock_vector_87_sk.bin");

    fn hex(s: &str) -> Vec<u8> { (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap()).collect() }

    #[test]
    fn the_official_messages_open_with_the_published_session_keys() {
        for (m, s, sk) in [
            (M65, S65, "adee68618b302d4bfd7ae3d432bc63a1c1ad7f5fd6e7fd7bdedbb0d0b14a5c9a"),
            (M87, S87, "0588ce40b038aac353d1cf8c67a674b412985105794821013ef154f786c4d89d"),
        ] {
            let sec = secret_from_key(s).unwrap();
            let pk = read_packets(m).unwrap();
            let got = session_key_from(&pk[0].1, sec.alg, &sec.ecdh_pub, &sec.ecdh_secret, &sec.mlkem_seed).unwrap();
            assert_eq!(got, hex(sk));
            let stream = open_message(m, &sec).unwrap();
            assert_eq!(literal_content(&stream).unwrap(), b"Testing\n");
        }
    }

    #[test]
    fn a_locked_mail_opens_only_with_the_right_key_and_never_if_changed() {
        for s in [S65, S87] {
            let sec = secret_from_key(s).unwrap();
            // the public half the directory would hold, rebuilt from the secret packet
            let pkt = read_packets(s).unwrap().into_iter().find(|(t, _)| *t == 7).unwrap().1;
            let n = u32::from_be_bytes([pkt[6], pkt[7], pkt[8], pkt[9]]) as usize;
            let mut key = Vec::new();
            write_packet(&mut key, 14, &pkt[..10 + n]);
            let r = recipient_from_key(&key).unwrap();
            assert_eq!(r.subkey_fpr, sec.fpr);
            let body = vec![7u8; 300_000]; // two chunks
            let msg = lock(&[r.clone(), r.clone()], &body).unwrap();
            assert_eq!(read_packets(&msg).unwrap().iter().filter(|(t, _)| *t == 1).count(), 1);
            assert_eq!(literal_content(&open_message(&msg, &sec).unwrap()).unwrap(), body);
            for at in [40usize, 900, msg.len() / 2, msg.len() - 3] {
                let mut bad = msg.clone();
                bad[at] ^= 1;
                assert!(open_message(&bad, &sec).is_err(), "changed byte {at} opened");
            }
            let mut cut = msg.clone();
            cut.truncate(msg.len() - 20);
            assert!(open_message(&cut, &sec).is_err());
        }
        // the subject and a file locked INSIDE the mail: both come back whole, and nothing of them shows in the locked bytes
        {
            let sec = secret_from_key(S65).unwrap();
            let pkt = read_packets(S65).unwrap().into_iter().find(|(t, _)| *t == 7).unwrap().1;
            let n = u32::from_be_bytes([pkt[6], pkt[7], pkt[8], pkt[9]]) as usize;
            let mut key = Vec::new();
            write_packet(&mut key, 14, &pkt[..10 + n]);
            let r = recipient_from_key(&key).unwrap();
            let file = LockFile { name: "Tender قیمت 2027.pdf".into(), mime: "application/pdf".into(), data: (0..200_000u32).map(|i| (i % 251) as u8).collect() };
            let ent = protected_entity(Some("Merger price: 4,100,000 راز"), "The offer is attached.", std::slice::from_ref(&file)).unwrap();
            let head = String::from_utf8_lossy(&ent[..400]).to_string();
            assert!(head.contains("hp=\"cipher\"") && head.contains("Subject: =?UTF-8?B?") && !head.contains("Merger"));
            let msg = lock(&[r], &ent).unwrap();
            let arm = armor(&msg);
            for secret in ["Merger", "Tender", "offer is attached", "application/pdf", "Subject"] {
                assert!(!arm.contains(secret) && !msg.windows(secret.len()).any(|w| w == secret.as_bytes()), "{secret} is readable in the locked mail");
            }
            let back = literal_content(&open_message(&msg, &sec).unwrap()).unwrap();
            assert_eq!(back, ent);
            let txt = String::from_utf8_lossy(&back).to_string();
            assert!(txt.contains("filename*=UTF-8''Tender%20%D9%82") && txt.contains("Content-Disposition: attachment"));
            // the file bytes come back exactly (base64 part after the last blank line)
            let part = txt.rsplit("\r\n\r\n").next().unwrap().split("\r\n--anexo-").next().unwrap().replace("\r\n", "");
            let mut dec = Vec::new();
            let v = |c: u8| b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".iter().position(|x| *x == c).unwrap() as u32;
            for q in part.as_bytes().chunks(4) {
                let pad = q.iter().filter(|c| **c == b'=').count();
                let n = q.iter().fold(0u32, |a, c| a << 6 | if *c == b'=' { 0 } else { v(*c) });
                dec.extend_from_slice(&[(n >> 16) as u8, (n >> 8) as u8, n as u8][..3 - pad]);
            }
            assert_eq!(dec, file.data);
            // refusals: a line break in the subject (header injection), a path as a file name, an empty file, too many files, nothing to lock
            assert_eq!(protected_entity(Some("a\r\nBcc: x@y.z"), "t", &[]).err(), Some("lock_subject"));
            assert_eq!(protected_entity(Some(&"x".repeat(401)), "t", &[]).err(), Some("lock_subject"));
            for bad in ["../etc/passwd", "a\\b", "", "x\ny"] {
                assert_eq!(protected_entity(None, "t", &[LockFile { name: bad.into(), mime: String::new(), data: vec![1] }]).err(), Some("lock_file_name"), "{bad}");
            }
            assert_eq!(protected_entity(None, "t", &[LockFile { name: "a.txt".into(), mime: String::new(), data: vec![] }]).err(), Some("lock_file_empty"));
            let many: Vec<LockFile> = (0..21).map(|i| LockFile { name: format!("{i}.txt"), mime: String::new(), data: vec![1] }).collect();
            assert_eq!(protected_entity(None, "t", &many).err(), Some("lock_files_many"));
            assert_eq!(protected_entity(Some("s"), "", &[]).err(), Some("bad_lock"));
            // an odd type falls back to a safe one; a plain short subject stays plain
            let e2 = String::from_utf8(protected_entity(Some("Hello"), "t", &[LockFile { name: "a.bin".into(), mime: "x\r\ny".into(), data: vec![1] }]).unwrap()).unwrap();
            assert!(e2.contains("Subject: Hello\r\n") && e2.contains("Content-Type: application/octet-stream\r\n"));
            for w in ["lock_subject", "lock_file_name", "lock_files_many", "lock_file_empty", "lock_file"] {
                assert!(!words(w).is_empty() && words(w) != words("lock_unknown_reason_x"), "{w} has no words");
            }
        }
        // the 65 key can not open a mail locked for the 87 key
        let s87 = secret_from_key(S87).unwrap();
        let s65 = secret_from_key(S65).unwrap();
        assert_eq!(open_message(M87, &s65), Err("open_not_for_this_key"));
        assert!(open_message(M65, &s87).is_err());
    }

    #[test]
    fn refusals_and_the_combiner_vector() {
        assert_eq!(lock(&[], b"x"), Err("lock_no_recipient"));
        assert_eq!(recipient_from_key(&[0xC0 | 14, 1, 6]).err(), Some("lock_no_encryption_key"));
        // RFC 9980 sample (ML-KEM-768 + X25519 with the ML-DSA-65 key): the
        // published key shares give the published combiner output.
        let sec = secret_from_key(S65).unwrap();
        let pk = read_packets(M65).unwrap();
        let k = kek(ALG_KEM768,
            &hex("0987fe72ad5ea58e73344f9a2a543f4131d9fdb7cf07474f501430a20f705b4d"),
            &hex("88f3e9a8de1917127b4b758f6e83bd4ce00faaae01bd8b6e412a43a710b26012"),
            &pk[0].1[36..68], &sec.ecdh_pub);
        assert_eq!(k.to_vec(), hex("a4904982f7caa9c9de690afd772d8bfe027a1ad6a5bbda00db68963fe303ae8e"));
        assert!(armor(b"abc").contains("YWJj"));
        assert_eq!(words("lock_too_many"), "Locked mail can go to at most 100 people at once.");
    }
}
