//! The decision engine of quic-steer. Pure: no sockets, no clock of its own, no
//! files. It is generic over what a held packet is, so tests hold plain numbers
//! and the daemon holds netfilter messages.
//!
//! ISOLATION: this file knows host names and numbers (marks). It has no founder,
//! Hub or awam code, key, table or path, and none may ever be added.
use crate::{crypto_chunks, Flow, Sni};
use std::collections::HashMap;
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr};
use std::time::{Duration, Instant};

pub const MIN_FIRST_PACKET: usize = 1200; // RFC 9000 14.1: a client Initial datagram is at least 1200 bytes
const MAX_HELD_PER_FLOW: usize = 8;
const DECIDED_KEEP: Duration = Duration::from_secs(5);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Verdict {
    /// leave the packet exactly as it is (the founder listener gets it, as today)
    Pass,
    /// accept it and stamp this mark; the kernel rule redirects the marked flow
    Steer(u32),
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Config {
    pub queue: u16,
    pub hold: Duration,
    pub max_flows: usize,
    pub routes: Vec<(String, u32)>, // lower-case host name -> mark
}

impl Config {
    /// Text file: `key = value` lines and `host NAME MARK` lines, `#` comments.
    pub fn parse(text: &str) -> Result<Config, String> {
        let mut c = Config { queue: 7, hold: Duration::from_millis(200), max_flows: 4096, routes: vec![] };
        for (n, raw) in text.lines().enumerate() {
            let l = raw.split('#').next().unwrap_or("").trim();
            if l.is_empty() {
                continue;
            }
            let at = |m: &str| format!("line {}: {}", n + 1, m);
            let w: Vec<&str> = l.split_whitespace().collect();
            match w.as_slice() {
                ["queue", v] => c.queue = v.parse().map_err(|_| at("bad queue"))?,
                ["hold_ms", v] => {
                    let ms: u64 = v.parse().map_err(|_| at("bad hold_ms"))?;
                    if !(20..=1000).contains(&ms) {
                        return Err(at("hold_ms must be 20..1000"));
                    }
                    c.hold = Duration::from_millis(ms)
                }
                ["max_flows", v] => {
                    let m: usize = v.parse().map_err(|_| at("bad max_flows"))?;
                    if !(16..=65536).contains(&m) {
                        return Err(at("max_flows must be 16..65536"));
                    }
                    c.max_flows = m
                }
                ["host", name, mark] => {
                    let ok = name.len() <= 253
                        && name.contains('.')
                        && !name.starts_with('.')
                        && !name.ends_with('.')
                        && name.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-' || b == b'.');
                    if !ok {
                        return Err(at("host must be a lower-case DNS name, no wildcard"));
                    }
                    let m = mark.strip_prefix("0x").map(|h| u32::from_str_radix(h, 16)).unwrap_or_else(|| mark.parse());
                    let m = m.map_err(|_| at("bad mark"))?;
                    if m == 0 {
                        return Err(at("mark must not be 0"));
                    }
                    if c.routes.iter().any(|(h, k)| h == name || *k == m) {
                        return Err(at("duplicate host or mark"));
                    }
                    c.routes.push((name.to_string(), m));
                }
                _ => return Err(at("unknown line")),
            }
        }
        if c.routes.is_empty() {
            return Err("no host line: nothing to steer".into());
        }
        Ok(c)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Key(pub IpAddr, pub u16);

/// (flow key, udp payload) of an IPv4 or IPv6 packet to udp, else None.
pub fn udp_payload(p: &[u8]) -> Option<(Key, &[u8])> {
    match p.first()? >> 4 {
        4 => {
            let ihl = (p[0] & 15) as usize * 4;
            if ihl < 20 || p.len() < ihl + 8 || p[9] != 17 {
                return None;
            }
            // a fragment is never a first flight we can read
            if u16::from_be_bytes([p[6], p[7]]) & 0x3fff != 0 {
                return None;
            }
            let src = Ipv4Addr::new(p[12], p[13], p[14], p[15]);
            let sp = u16::from_be_bytes([p[ihl], p[ihl + 1]]);
            let ulen = u16::from_be_bytes([p[ihl + 4], p[ihl + 5]]) as usize;
            let end = (ihl + ulen).min(p.len());
            if ulen < 8 || end < ihl + 8 {
                return None;
            }
            Some((Key(IpAddr::V4(src), sp), &p[ihl + 8..end]))
        }
        6 => {
            if p.len() < 48 || p[6] != 17 {
                return None;
            }
            let mut a = [0u8; 16];
            a.copy_from_slice(&p[8..24]);
            let sp = u16::from_be_bytes([p[40], p[41]]);
            let ulen = u16::from_be_bytes([p[44], p[45]]) as usize;
            let end = (40 + ulen).min(p.len());
            if ulen < 8 || end < 48 {
                return None;
            }
            Some((Key(IpAddr::V6(Ipv6Addr::from(a)), sp), &p[48..end]))
        }
        _ => None,
    }
}

#[derive(Default, Debug, Clone, Copy, PartialEq, Eq)]
pub struct Counters {
    pub seen: u64,
    pub steered: u64,
    pub passed: u64,
    pub timeouts: u64,
    pub unreadable: u64,
    pub overflow: u64,
}

struct Held<T> {
    flow: Flow,
    since: Instant,
    held: Vec<T>,
}

pub struct Engine<T> {
    cfg: Config,
    flows: HashMap<Key, Held<T>>,
    decided: HashMap<Key, (Verdict, Instant)>,
    pub n: Counters,
}

impl<T> Engine<T> {
    pub fn new(cfg: Config) -> Self {
        Engine { cfg, flows: HashMap::new(), decided: HashMap::new(), n: Counters::default() }
    }
    pub fn held_flows(&self) -> usize {
        self.flows.len()
    }

    fn mark_of(&self, name: &str) -> Option<u32> {
        self.cfg.routes.iter().find(|(h, _)| h == name).map(|(_, m)| *m)
    }

    fn done(&mut self, now: Instant, key: Key, v: Verdict, mut out: Vec<(T, Verdict)>, extra: Option<T>) -> Vec<(T, Verdict)> {
        if let Some(t) = extra {
            out.push((t, v));
        }
        match v {
            Verdict::Steer(_) => self.n.steered += 1,
            Verdict::Pass => self.n.passed += 1,
        }
        self.decided.insert(key, (v, now));
        out
    }

    /// One queued packet. Returns every (packet, verdict) that can be released now.
    pub fn on_packet(&mut self, now: Instant, ip_packet: &[u8], handle: T) -> Vec<(T, Verdict)> {
        self.n.seen += 1;
        let Some((key, udp)) = udp_payload(ip_packet) else {
            self.n.unreadable += 1;
            return vec![(handle, Verdict::Pass)];
        };
        if let Some((v, _)) = self.decided.get(&key) {
            return vec![(handle, *v)];
        }
        if udp.len() < MIN_FIRST_PACKET {
            self.n.unreadable += 1;
            return vec![(handle, Verdict::Pass)];
        }
        if !self.flows.contains_key(&key) && self.flows.len() >= self.cfg.max_flows {
            self.n.overflow += 1;
            return vec![(handle, Verdict::Pass)];
        }
        let chunks = match crypto_chunks(udp) {
            Ok(c) => c,
            Err(_) => {
                self.n.unreadable += 1;
                let held = self.flows.remove(&key).map(|h| h.held).unwrap_or_default();
                let out = held.into_iter().map(|t| (t, Verdict::Pass)).collect();
                return self.done(now, key, Verdict::Pass, out, Some(handle));
            }
        };
        let h = self.flows.entry(key).or_insert_with(|| Held { flow: Flow::default(), since: now, held: vec![] });
        let mut ok = true;
        for (o, d) in &chunks {
            ok &= h.flow.add(*o, d);
        }
        let verdict = if !ok {
            Some(Verdict::Pass)
        } else {
            match h.flow.sni() {
                Sni::Found(name) => Some(self.mark_of(&name).map(Verdict::Steer).unwrap_or(Verdict::Pass)),
                Sni::Absent => Some(Verdict::Pass),
                Sni::NeedMore => None,
            }
        };
        // re-borrow after the immutable use of self above
        match verdict {
            Some(v) => {
                let held = self.flows.remove(&key).map(|h| h.held).unwrap_or_default();
                let out = held.into_iter().map(|t| (t, v)).collect();
                self.done(now, key, v, out, Some(handle))
            }
            None => {
                let h = self.flows.get_mut(&key).unwrap();
                if h.held.len() >= MAX_HELD_PER_FLOW {
                    let held = std::mem::take(&mut h.held);
                    self.flows.remove(&key);
                    self.n.overflow += 1;
                    let out = held.into_iter().map(|t| (t, Verdict::Pass)).collect();
                    return self.done(now, key, Verdict::Pass, out, Some(handle));
                }
                h.held.push(handle);
                vec![]
            }
        }
    }

    /// Call often (every ~20 ms): releases flows held too long, forgets old decisions.
    pub fn tick(&mut self, now: Instant) -> Vec<(T, Verdict)> {
        let hold = self.cfg.hold;
        let late: Vec<Key> = self.flows.iter().filter(|(_, h)| now.duration_since(h.since) >= hold).map(|(k, _)| *k).collect();
        let mut out = vec![];
        for k in late {
            if let Some(h) = self.flows.remove(&k) {
                self.n.timeouts += 1;
                for t in h.held {
                    out.push((t, Verdict::Pass));
                }
                self.decided.insert(k, (Verdict::Pass, now));
            }
        }
        self.decided.retain(|_, (_, at)| now.duration_since(*at) < DECIDED_KEEP);
        out
    }
}
