// wallx_core: AW-CLOSED-COUNTRIES (his 1 Jan 2027 02:24 word "BANNED COUNTRIES KI IPS BHI BLOCKED KERO" and 02:56 word "HACKER BHI YEH SIGNATURES TOR NAHI SAKTAY
// ... DUAL SINATURES HASES KE SAATH"). The pure rules, std only, for the list of networks the kernel of the server drops.
// A small program of the server writes a list out of the public registers of the internet; THIS file decides whether that list may be signed. Only a list that is
// whole, in one exact form, of the closed countries and of nothing else, gets the two signatures, and only a signed list is ever loaded.
use std::net::{Ipv4Addr, Ipv6Addr};

pub const HEAD: &str = "anexomail closed networks v1";
pub const PATH: &str = "/wall/closed-networks";
/// How many addresses each country has at the very least; fewer means a cut or a false file. (North Korea owns one block of 1024.)
pub const LEAST: [(&str, u64); 4] = [("AF", 20_000), ("IL", 1_000_000), ("KP", 1_024), ("SY", 100_000)];
pub const MOST_ADDRESSES: u64 = 60_000_000;
pub const MOST_LINES: usize = 60_000;
pub const MOST_BYTES: usize = 4 << 20;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct List { pub day: String, pub n4: usize, pub n6: usize, pub addresses: u64 }

fn day_ok(d: &str) -> bool {
    let b = d.as_bytes();
    b.len() == 10 && b.iter().enumerate().all(|(i, c)| if i == 4 || i == 7 { *c == b'-' } else { c.is_ascii_digit() })
        && ("01".."13").contains(&&d[5..7]) && ("01".."32").contains(&&d[8..10])
}
/// First and last address of one block; None when a bit behind the length is set, or the block is wider than any register hands out.
fn block4(s: &str) -> Option<(u32, u32)> {
    let (a, l) = s.split_once('/')?;
    let (ip, l) = (u32::from(a.parse::<Ipv4Addr>().ok()?), l.parse::<u32>().ok()?);
    if !(8..=32).contains(&l) || l.to_string() != s.split_once('/')?.1 { return None; }
    let rest = if l == 32 { 0 } else { u32::MAX >> l };
    (ip & rest == 0).then_some((ip, ip | rest))
}
fn block6(s: &str) -> Option<(u128, u128)> {
    let (a, l) = s.split_once('/')?;
    let (ip, l) = (u128::from(a.parse::<Ipv6Addr>().ok()?), l.parse::<u32>().ok()?);
    if !(16..=64).contains(&l) || Ipv6Addr::from(ip).to_string() != a { return None; }
    let rest = u128::MAX >> l;
    // only the addresses the registers give out (2000::/3)
    (ip & rest == 0 && ip >> 125 == 1).then_some((ip, ip | rest))
}
/// Addresses that belong to nobody's country: this machine, private networks, shared networks, groups.
fn never4(a: u32, z: u32) -> bool {
    [(0x0000_0000u32, 0x00ff_ffffu32), (0x0a00_0000, 0x0aff_ffff), (0x6440_0000, 0x647f_ffff), (0x7f00_0000, 0x7fff_ffff), (0xa9fe_0000, 0xa9fe_ffff), (0xac10_0000, 0xac1f_ffff), (0xc000_0000, 0xc000_00ff), (0xc0a8_0000, 0xc0a8_ffff), (0xc612_0000, 0xc613_ffff), (0xe000_0000, 0xffff_ffff)]
        .iter().any(|(x, y)| a <= *y && z >= *x)
}

/// The whole test of a list. `before` = how many addresses the list had that was signed last (0 = there was none).
pub fn check(text: &str, before: u64) -> Result<List, &'static str> {
    if text.len() > MOST_BYTES || !text.is_ascii() || !text.ends_with('\n') || text.contains('\r') { return Err("the file has a wrong form"); }
    let mut l = text.lines();
    if l.next() != Some(HEAD) { return Err("the first line is another one"); }
    if l.next() != Some("countries AF,IL,KP,SY") { return Err("the countries are not the closed countries"); }
    let day = l.next().and_then(|x| x.strip_prefix("day ")).filter(|d| day_ok(d)).ok_or("the day is missing")?.to_string();
    let (mut n4, mut n6, mut last4, mut last6) = (0usize, 0usize, None::<u32>, None::<u128>);
    let mut have = [0u64; 4];
    for x in l {
        let mut p = x.split(' ');
        let (Some(kind), Some(net), Some(cc), None) = (p.next(), p.next(), p.next(), p.next()) else { return Err("a line has a wrong form"); };
        let i = LEAST.iter().position(|c| c.0 == cc).ok_or("a line names a country that is not closed")?;
        match kind {
            "4" if n6 == 0 => {
                let (a, z) = block4(net).ok_or("a network has a wrong form")?;
                if last4.is_some_and(|e| a <= e) { return Err("the networks are not in order or lie over each other"); }
                if never4(a, z) { return Err("a network of this server or of nobody stands in the list"); }
                have[i] += u64::from(z - a) + 1; last4 = Some(z); n4 += 1;
            }
            "6" => {
                let (a, z) = block6(net).ok_or("a network has a wrong form")?;
                if last6.is_some_and(|e| a <= e) { return Err("the networks are not in order or lie over each other"); }
                last6 = Some(z); n6 += 1;
            }
            _ => return Err("a line has a wrong form"),
        }
        if n4 + n6 > MOST_LINES { return Err("the list is too long"); }
    }
    let addresses: u64 = have.iter().sum();
    if have.iter().zip(LEAST).any(|(h, c)| *h < c.1) { return Err("a country has too few networks, the file is cut"); }
    if addresses > MOST_ADDRESSES { return Err("the list is far too wide"); }
    if before > 0 && (addresses * 10 < before * 7 || addresses > before * 2) { return Err("the list changed too much since the last one"); }
    Ok(List { day, n4, n6, addresses })
}

/// The words that are signed: both hashes of the file and what is in it. The same text is built again by the program that loads the list.
pub fn statement(l: &List, sha256: &str, sha512: &str) -> String {
    format!("{HEAD}\nday {}\nipv4 {}\nipv6 {}\naddresses {}\nsha-256 {sha256}\nsha-512 {sha512}\n", l.day, l.n4, l.n6, l.addresses)
}

#[cfg(test)]
mod tests {
    use super::*;
    fn good() -> String {
        format!("{HEAD}\ncountries AF,IL,KP,SY\nday 2027-01-01\n4 5.0.0.0/16 SY\n4 5.1.0.0/16 SY\n4 37.140.0.0/12 IL\n4 58.147.128.0/17 AF\n4 175.45.176.0/22 KP\n6 2a00:a040::/32 IL\n").replace("37.140.0.0/12", "37.128.0.0/12")
    }
    #[test]
    fn wallx_a_whole_list_passes() {
        let l = check(&good(), 0).unwrap();
        assert_eq!((l.n4, l.n6, l.addresses), (5, 1, 2 * 65536 + (1 << 20) + 32768 + 1024));
        let s = statement(&l, &"a".repeat(64), &"b".repeat(128));
        assert!(s.starts_with(HEAD) && s.contains("addresses 1213440\n") && s.lines().count() == 7);
        assert!(check(&good(), l.addresses).is_ok());
    }
    #[test]
    fn wallx_every_other_list_is_refused() {
        let g = good();
        let bad = [
            g.replace(" SY", " PS"), g.replace(" SY", " PK"), g.replace("AF,IL,KP,SY", "AF,IL,KP,PS,SY"), g.replace(HEAD, "x"), g.replace("2027-01-01", "2027-13-01"),
            g.replace("4 5.1.0.0/16 SY\n", ""), g.replace("5.0.0.0/16", "5.0.0.1/16"), g.replace("5.0.0.0/16", "10.0.0.0/16"), g.replace("5.0.0.0/16", "127.0.0.0/8"),
            g.replace("5.0.0.0/16", "4.0.0.0/7"), g.replace("5.0.0.0/16", "5.0.0.0/016"), g.replace("5.0.0.0/16", "5.0.0.0/8"), g.replace("5.1.0.0/16", "5.0.0.0/16"),
            g.replace("175.45.176.0/22", "175.45.176.0/23"), g.replace("2a00:a040::/32", "::/16"), g.replace("2a00:a040::/32", "fe80::/64"), g.replace("2a00:a040::/32", "2a00:A040::/32"),
            g.replace("2a00:a040::/32", "2a00:a040::1/32"), g.replace(" KP\n", " KP extra\n"), g.replace('\n', "\r\n"), g.trim_end().to_string(), String::new(), format!("{g}4 9.0.0.0/16 SY\n"), g.replace("6 2a00", "6  2a00"),
            g.replace("4 5.0.0.0/16", "4 5.0.0.0/16; flush ruleset #"),
        ];
        for b in bad { assert!(check(&b, 0).is_err(), "{b}"); }
        assert!(check(&g, 3_000_000).is_err() && check(&g, 100_000).is_err(), "a jump up or down is looked at by a person");
    }
}
