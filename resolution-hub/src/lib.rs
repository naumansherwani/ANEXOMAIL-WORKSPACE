//! ISOLATION: this crate contains no founder, Hub or awam code, key, table or path.
//! Reads the server name (SNI) out of the first QUIC Initial packets of a flow.
//! Pure functions, no I/O, no allocation surprises: every length is checked.
//! RFC 9000 (packets, varints), RFC 9001 (Initial keys, header protection),
//! RFC 9369 (QUIC v2), RFC 8446 (ClientHello).
use aes::cipher::{generic_array::GenericArray, BlockEncrypt, KeyInit};
use aes::Aes128;
use aes_gcm::{aead::AeadInPlace, Aes128Gcm};
use hkdf::Hkdf;
use sha2::Sha256;

pub const MAX_CRYPTO: usize = 8192; // hard cap of reassembled bytes kept per flow
const SALT_V1: [u8; 20] = [
    0x38, 0x76, 0x2c, 0xf7, 0xf5, 0x59, 0x34, 0xb3, 0x4d, 0x17, 0x9a, 0xe6, 0xa4, 0xc8, 0x0c, 0xad,
    0xcc, 0xbb, 0x7f, 0x0a,
];
const SALT_V2: [u8; 20] = [
    0x0d, 0xed, 0xe3, 0xde, 0xf7, 0x00, 0xa6, 0xdb, 0x81, 0x93, 0x81, 0xbe, 0x6e, 0x26, 0x9d, 0xcb,
    0xf9, 0xbd, 0x2e, 0xd9,
];

#[derive(Debug, PartialEq, Eq, Clone, Copy)]
pub enum Err {
    NotInitial,
    Short,
    Version,
    Crypto,
    Frame,
}

fn varint(b: &[u8], i: &mut usize) -> Option<u64> {
    let f = *b.get(*i)?;
    let n = 1usize << (f >> 6);
    let s = b.get(*i..i.checked_add(n)?)?;
    let mut v = (f & 0x3f) as u64;
    for x in &s[1..] {
        v = (v << 8) | *x as u64;
    }
    *i += n;
    Some(v)
}

fn expand_label(h: &Hkdf<Sha256>, label: &str, out: &mut [u8]) {
    let full = format!("tls13 {}", label);
    let mut info = Vec::with_capacity(4 + full.len());
    info.extend_from_slice(&(out.len() as u16).to_be_bytes());
    info.push(full.len() as u8);
    info.extend_from_slice(full.as_bytes());
    info.push(0);
    h.expand(&info, out).expect("fixed small length");
}

/// One decoded Initial packet: the CRYPTO pieces it carried.
pub fn crypto_chunks(pkt: &[u8]) -> Result<Vec<(u64, Vec<u8>)>, Err> {
    let first = *pkt.first().ok_or(Err::Short)?;
    if first & 0xc0 != 0xc0 {
        return Err(Err::NotInitial); // short header or fixed bit clear
    }
    let ver = u32::from_be_bytes(pkt.get(1..5).ok_or(Err::Short)?.try_into().unwrap());
    let (salt, ty_initial, kl, il, hl) = match ver {
        1 => (&SALT_V1, 0u8, "quic key", "quic iv", "quic hp"),
        0x6b33_43cf => (&SALT_V2, 1u8, "quicv2 key", "quicv2 iv", "quicv2 hp"),
        _ => return Err(Err::Version),
    };
    if (first >> 4) & 3 != ty_initial {
        return Err(Err::NotInitial);
    }
    let mut i = 5;
    let dl = *pkt.get(i).ok_or(Err::Short)? as usize;
    i += 1;
    if dl > 20 {
        return Err(Err::Short);
    }
    let dcid = pkt.get(i..i + dl).ok_or(Err::Short)?;
    i += dl;
    let sl = *pkt.get(i).ok_or(Err::Short)? as usize;
    i += 1 + sl;
    let tl = varint(pkt, &mut i).ok_or(Err::Short)? as usize;
    i = i.checked_add(tl).ok_or(Err::Short)?;
    let len = varint(pkt, &mut i).ok_or(Err::Short)? as usize;
    let pn_off = i;
    let end = pn_off.checked_add(len).ok_or(Err::Short)?;
    if end > pkt.len() || len < 20 {
        return Err(Err::Short);
    }
    // keys (client direction)
    let init = Hkdf::<Sha256>::new(Some(salt), dcid);
    let mut cs = [0u8; 32];
    expand_label(&init, "client in", &mut cs);
    let cs = Hkdf::<Sha256>::from_prk(&cs).map_err(|_| Err::Crypto)?;
    let (mut key, mut iv, mut hp) = ([0u8; 16], [0u8; 12], [0u8; 16]);
    expand_label(&cs, kl, &mut key);
    expand_label(&cs, il, &mut iv);
    expand_label(&cs, hl, &mut hp);
    // header protection
    let sample = pkt.get(pn_off + 4..pn_off + 20).ok_or(Err::Short)?;
    let mut mask = GenericArray::clone_from_slice(sample);
    Aes128::new(GenericArray::from_slice(&hp)).encrypt_block(&mut mask);
    let pn_len = ((first ^ (mask[0] & 0x0f)) & 3) as usize + 1;
    if len < pn_len + 16 {
        return Err(Err::Short);
    }
    let mut hdr = pkt[..pn_off + pn_len].to_vec();
    hdr[0] ^= mask[0] & 0x0f;
    let mut pn = 0u64;
    for k in 0..pn_len {
        hdr[pn_off + k] ^= mask[1 + k];
        pn = (pn << 8) | hdr[pn_off + k] as u64;
    }
    let mut nonce = iv;
    for (k, b) in pn.to_be_bytes().iter().enumerate() {
        nonce[4 + k] ^= b;
    }
    let mut body = pkt[pn_off + pn_len..end].to_vec();
    let tag_at = body.len() - 16;
    let tag = GenericArray::clone_from_slice(&body[tag_at..]);
    body.truncate(tag_at);
    Aes128Gcm::new(GenericArray::from_slice(&key))
        .decrypt_in_place_detached(GenericArray::from_slice(&nonce), &hdr, &mut body, &tag)
        .map_err(|_| Err::Crypto)?;
    // frames
    let mut out = Vec::new();
    let mut j = 0;
    while j < body.len() {
        let t = varint(&body, &mut j).ok_or(Err::Frame)?;
        match t {
            0 | 1 => {}
            2 | 3 => {
                for _ in 0..4 {
                    varint(&body, &mut j).ok_or(Err::Frame)?;
                }
                // ack ranges: count was the 3rd varint; simple re-walk
                // (client Initials carry no ACK; stop safely)
                return Ok(out);
            }
            6 => {
                let off = varint(&body, &mut j).ok_or(Err::Frame)?;
                let l = varint(&body, &mut j).ok_or(Err::Frame)? as usize;
                let d = body.get(j..j.checked_add(l).ok_or(Err::Frame)?).ok_or(Err::Frame)?;
                out.push((off, d.to_vec()));
                j += l;
            }
            _ => return Err(Err::Frame),
        }
    }
    Ok(out)
}

#[derive(Debug, PartialEq, Eq)]
pub enum Sni {
    Found(String),
    NeedMore,
    Absent,
}

/// Collects CRYPTO pieces of one flow and says when the name is known.
#[derive(Default)]
pub struct Flow {
    buf: Vec<u8>,
    have: Vec<bool>,
}

impl Flow {
    pub fn add(&mut self, off: u64, d: &[u8]) -> bool {
        let off = off as usize;
        match off.checked_add(d.len()) {
            Some(e) if e <= MAX_CRYPTO => {
                if self.buf.len() < e {
                    self.buf.resize(e, 0);
                    self.have.resize(e, false);
                }
                self.buf[off..e].copy_from_slice(d);
                self.have[off..e].iter_mut().for_each(|x| *x = true);
                true
            }
            _ => false,
        }
    }
    pub fn sni(&self) -> Sni {
        let n = self.have.iter().take_while(|x| **x).count();
        parse_hello(&self.buf[..n], self.have.len() > n)
    }
}

fn parse_hello(b: &[u8], gap: bool) -> Sni {
    let more = if gap { Sni::NeedMore } else { Sni::NeedMore };
    if b.len() < 4 {
        return more;
    }
    if b[0] != 1 {
        return Sni::Absent;
    }
    let hl = ((b[1] as usize) << 16) | ((b[2] as usize) << 8) | b[3] as usize;
    let body = &b[4..];
    // walk as far as the bytes we have allow; a cut anywhere = need more
    let mut i = 2 + 32;
    macro_rules! need { ($n:expr) => { if body.len() < i + $n { return more; } } }
    need!(1);
    i += 1 + body[i] as usize; // session id
    need!(2);
    i += 2 + u16::from_be_bytes([body[i], body[i + 1]]) as usize; // cipher suites
    need!(1);
    i += 1 + body[i] as usize; // compression
    need!(2);
    let el = u16::from_be_bytes([body[i], body[i + 1]]) as usize;
    i += 2;
    let eend = i + el;
    while i + 4 <= body.len().min(eend) {
        let t = u16::from_be_bytes([body[i], body[i + 1]]);
        let l = u16::from_be_bytes([body[i + 2], body[i + 3]]) as usize;
        i += 4;
        if t == 0 {
            if body.len() < i + l {
                return more;
            }
            let e = &body[i..i + l];
            if e.len() >= 5 && e[2] == 0 {
                let nl = u16::from_be_bytes([e[3], e[4]]) as usize;
                if let Some(n) = e.get(5..5 + nl) {
                    return match std::str::from_utf8(n) {
                        Ok(s) if s.is_ascii() => Sni::Found(s.to_ascii_lowercase()),
                        _ => Sni::Absent,
                    };
                }
            }
            return Sni::Absent;
        }
        i += l;
    }
    if body.len() >= hl && body.len() >= eend {
        Sni::Absent
    } else {
        more
    }
}

pub mod sign;
pub mod steer;
