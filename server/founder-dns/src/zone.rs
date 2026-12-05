//! The zone: built from plain config (later from the PostgreSQL zone table + ledger). Only these names exist; everything else under the origin is NXDOMAIN.
use hickory_proto::rr::rdata::caa::CAA;
use hickory_proto::rr::rdata::svcb::{Alpn, SvcParamKey, SvcParamValue, SVCB};
use hickory_proto::rr::rdata::{A, AAAA, HTTPS, NS, SOA};
use hickory_proto::rr::{LowerName, Name, RData, Record, RecordType};
use std::net::{Ipv4Addr, Ipv6Addr};
use std::str::FromStr;

#[derive(Clone, Debug)]
pub struct ZoneConfig {
    pub origin: String,        // founderworkspace.anexomail.com.
    pub ns: Vec<String>,       // ns1.anexomail.com. ns2.anexomail.com.
    pub hostmaster: String,    // hostmaster.anexomail.com.
    pub serial: u32,
    pub v4: Vec<Ipv4Addr>,
    pub v6: Vec<Ipv6Addr>,
    pub alpn: Vec<String>,     // ["h3"]  (HTTP/3 only, his 13 Nov 20:30 law)
    pub caa_issuers: Vec<String>, // ["letsencrypt.org"] etc.; empty = no CAA at this name
    pub ttl: u32,
}

impl ZoneConfig {
    pub fn from_env() -> Result<Self, String> {
        let g = |k: &str| std::env::var(k).map_err(|_| format!("env {k} is missing"));
        let list = |s: String| s.split(',').map(|x| x.trim().to_string()).filter(|x| !x.is_empty()).collect::<Vec<_>>();
        let v4 = list(g("DNS_V4")?).iter().map(|x| x.parse().map_err(|e| format!("DNS_V4 {x}: {e}"))).collect::<Result<Vec<Ipv4Addr>, _>>()?;
        let v6 = list(std::env::var("DNS_V6").unwrap_or_default()).iter().map(|x| x.parse().map_err(|e| format!("DNS_V6 {x}: {e}"))).collect::<Result<Vec<Ipv6Addr>, _>>()?;
        Ok(ZoneConfig {
            origin: g("DNS_ZONE")?, ns: list(g("DNS_NS")?), hostmaster: g("DNS_HOSTMASTER")?,
            serial: g("DNS_SERIAL")?.parse().map_err(|e| format!("DNS_SERIAL: {e}"))?,
            v4, v6, alpn: list(std::env::var("DNS_ALPN").unwrap_or_else(|_| "h3".into())),
            caa_issuers: list(std::env::var("DNS_CAA").unwrap_or_default()), ttl: std::env::var("DNS_TTL").ok().and_then(|x| x.parse().ok()).unwrap_or(300),
        })
    }
}

pub struct Zone { pub origin: LowerName, pub cfg: ZoneConfig, soa: Record, ns: Vec<Record>, a: Vec<Record>, aaaa: Vec<Record>, https: Vec<Record>, caa: Vec<Record> }

fn nm(s: &str) -> Result<Name, String> { Name::from_str(s).map_err(|e| format!("name {s}: {e}")) }

impl Zone {
    pub fn build(cfg: ZoneConfig) -> Result<Zone, String> { Zone::build_opts(cfg, ZoneOpts::default()) }
    /// MIG-16/17: the same build with the zone-file options (RFC 8659 issuewild ";" = no wildcard certificate may ever be issued for this name).
    pub fn build_opts(cfg: ZoneConfig, opts: ZoneOpts) -> Result<Zone, String> {
        let origin = nm(&cfg.origin)?;
        let t = cfg.ttl;
        let soa = Record::from_rdata(origin.clone(), t, RData::SOA(SOA::new(nm(cfg.ns.first().ok_or("DNS_NS is empty")?)?, nm(&cfg.hostmaster)?, cfg.serial, 3600, 600, 1_209_600, t)));
        let ns = cfg.ns.iter().map(|n| Ok(Record::from_rdata(origin.clone(), t, RData::NS(NS(nm(n)?))))).collect::<Result<Vec<_>, String>>()?;
        let a = cfg.v4.iter().map(|ip| Record::from_rdata(origin.clone(), t, RData::A(A(*ip)))).collect();
        let aaaa = cfg.v6.iter().map(|ip| Record::from_rdata(origin.clone(), t, RData::AAAA(AAAA(*ip)))).collect();
        // RFC 9460: HTTPS, priority 1 (ServiceMode), target "." = this name itself, alpn list. HTTP/3 only means alpn="h3".
        let https = if cfg.alpn.is_empty() { vec![] } else {
            let params = vec![(SvcParamKey::Alpn, SvcParamValue::Alpn(Alpn(cfg.alpn.clone())))];
            vec![Record::from_rdata(origin.clone(), t, RData::HTTPS(HTTPS(SVCB::new(1, Name::root(), params))))]
        };
        let mut caa = cfg.caa_issuers.iter().map(|i| Ok(Record::from_rdata(origin.clone(), t, RData::CAA(CAA::new_issue(false, Some(nm(i)?), vec![]))))).collect::<Result<Vec<_>, String>>()?;
        if opts.caa_nowild { caa.push(Record::from_rdata(origin.clone(), t, RData::CAA(CAA::new_issuewild(false, None, vec![])))); }
        Ok(Zone { origin: LowerName::new(&origin), cfg, soa, ns, a, aaaa, https, caa })
    }
    pub fn soa(&self) -> &Record { &self.soa }
    /// Records of `rtype` at the apex; None = the type is not served here (NODATA), Some(empty) never returned.
    pub fn apex(&self, rtype: RecordType) -> Option<&Vec<Record>> {
        let v = match rtype { RecordType::NS => &self.ns, RecordType::A => &self.a, RecordType::AAAA => &self.aaaa, RecordType::HTTPS => &self.https, RecordType::CAA => &self.caa, _ => return None };
        if v.is_empty() { None } else { Some(v) }
    }
    pub fn soa_only(&self, rtype: RecordType) -> bool { rtype == RecordType::SOA }
}

// ===== BL-R3A0-MIGRATE MIG-16 / MIG-17 (his 5 Dec 2026 word: FUTURISTIC AND FUTURE-PROOF, he will not do it twice) =====
// MANY zones from ONE zone folder: one small settings file per zone, checked at start; a bad file refuses to start (fail closed).
// A zone file holds ONLY a name and addresses: no code, key, table or door of the founder, the Hub or awam ever goes in (isolation law).
// The first zone still comes from the environment exactly as before; with no folder set nothing changes.

/// Options a zone FILE may carry on top of ZoneConfig (ZoneConfig itself is unchanged, so every older caller and test stays as it is).
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct ZoneOpts { pub caa_nowild: bool }

pub const MAX_ZONES: usize = 64;          // bounded: a folder can never make the program hold an unbounded set
pub const MAX_ZONE_FILE: u64 = 4096;      // a zone file is a few short lines; anything bigger is not a zone file
pub const ZONE_KEYS: [&str; 10] = ["ZONE", "NS", "HOSTMASTER", "SERIAL", "V4", "V6", "ALPN", "CAA", "CAA_NOWILD", "TTL"];

fn fqdn_ok(s: &str, min_labels: usize) -> bool {
    if !s.ends_with('.') || s.len() > 254 { return false; }
    let labels: Vec<&str> = s.trim_end_matches('.').split('.').collect();
    labels.len() >= min_labels && labels.iter().all(|l| !l.is_empty() && l.len() <= 63 && !l.starts_with('-') && !l.ends_with('-') && l.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-'))
}

impl ZoneConfig {
    /// Parse one zone file. CLOSED list of keys, every key at most once, every value checked; any doubt = Err (the program then refuses to start).
    pub fn from_text(text: &str) -> Result<(ZoneConfig, ZoneOpts), String> {
        let mut kv: std::collections::BTreeMap<&str, &str> = Default::default();
        for (i, raw) in text.lines().enumerate() {
            let l = raw.trim(); if l.is_empty() || l.starts_with('#') { continue; }
            let (k, v) = l.split_once('=').ok_or_else(|| format!("line {}: not KEY=VALUE", i + 1))?;
            let (k, v) = (k.trim(), v.trim());
            if !ZONE_KEYS.contains(&k) { return Err(format!("line {}: unknown key {k}", i + 1)); }
            if kv.insert(k, v).is_some() { return Err(format!("line {}: key {k} twice", i + 1)); }
        }
        let need = |k: &str| kv.get(k).copied().filter(|v| !v.is_empty()).ok_or_else(|| format!("key {k} is missing"));
        let list = |s: &str| s.split(',').map(|x| x.trim().to_string()).filter(|x| !x.is_empty()).collect::<Vec<_>>();
        let origin = need("ZONE")?.to_string();
        if !fqdn_ok(&origin, 3) { return Err(format!("ZONE {origin}: must be a lower-case full name of at least three labels ending with a dot (never a whole registered domain)")); }
        let ns = list(need("NS")?); if ns.is_empty() || ns.len() > 8 || !ns.iter().all(|n| fqdn_ok(n, 2)) { return Err("NS: one to eight full names ending with a dot".into()); }
        let hostmaster = need("HOSTMASTER")?.to_string(); if !fqdn_ok(&hostmaster, 2) { return Err("HOSTMASTER: a full name ending with a dot".into()); }
        let serial: u32 = need("SERIAL")?.parse().map_err(|e| format!("SERIAL: {e}"))?; if serial == 0 { return Err("SERIAL: must be above zero".into()); }
        let v4 = list(need("V4")?).iter().map(|x| x.parse().map_err(|e| format!("V4 {x}: {e}"))).collect::<Result<Vec<Ipv4Addr>, _>>()?;
        let v6 = list(kv.get("V6").copied().unwrap_or("")).iter().map(|x| x.parse().map_err(|e| format!("V6 {x}: {e}"))).collect::<Result<Vec<Ipv6Addr>, _>>()?;
        if v4.is_empty() || v4.len() > 8 || v6.len() > 8 { return Err("V4: one to eight addresses; V6: at most eight".into()); }
        if v4.iter().any(|a| a.is_unspecified() || a.is_loopback() || a.is_broadcast() || a.is_multicast()) || v6.iter().any(|a| a.is_unspecified() || a.is_loopback() || a.is_multicast()) { return Err("V4/V6: a public zone never answers with a loopback, unspecified or multicast address".into()); }
        // HTTP/3 is the ONLY protocol (his 13 Nov 20:30 law): a zone file may advertise h3 and nothing else.
        let alpn = list(kv.get("ALPN").copied().unwrap_or("h3")); if alpn != ["h3".to_string()] { return Err("ALPN: only h3 is allowed (HTTP/3 only)".into()); }
        let caa_issuers = list(kv.get("CAA").copied().unwrap_or("")); if caa_issuers.len() > 4 || !caa_issuers.iter().all(|c| fqdn_ok(&format!("{c}."), 2)) { return Err("CAA: at most four issuer names like letsencrypt.org".into()); }
        let caa_nowild = match kv.get("CAA_NOWILD").copied().unwrap_or("no") { "yes" => true, "no" => false, o => return Err(format!("CAA_NOWILD {o}: yes or no")) };
        let ttl: u32 = kv.get("TTL").copied().unwrap_or("300").parse().map_err(|e| format!("TTL: {e}"))?; if !(60..=86_400).contains(&ttl) { return Err("TTL: 60 to 86400 seconds".into()); }
        Ok((ZoneConfig { origin, ns, hostmaster, serial, v4, v6, alpn, caa_issuers, ttl }, ZoneOpts { caa_nowild }))
    }
}

/// No two served zones may be equal or sit inside one another: every name has exactly one owner, decided before the first packet.
pub fn check_set(primary: &Zone, extra: &[Zone]) -> Result<(), String> {
    if extra.len() + 1 > MAX_ZONES { return Err(format!("more than {MAX_ZONES} zones")); }
    let all: Vec<&Zone> = std::iter::once(primary).chain(extra.iter()).collect();
    for (i, a) in all.iter().enumerate() { for b in all.iter().skip(i + 1) {
        if a.origin.zone_of(&b.origin) || b.origin.zone_of(&a.origin) { return Err(format!("zones {} and {} overlap", a.cfg.origin, b.cfg.origin)); }
    } }
    Ok(())
}

/// Read the zone folder: only regular files named <zone name>.zone, sorted, each small, each parsed by from_text; the file name must equal the zone it declares.
pub fn load_dir(dir: &std::path::Path) -> Result<Vec<Zone>, String> {
    let mut names: Vec<std::path::PathBuf> = Vec::new();
    for e in std::fs::read_dir(dir).map_err(|e| format!("zone folder {}: {e}", dir.display()))? {
        let e = e.map_err(|e| format!("zone folder: {e}"))?; let p = e.path();
        let f = p.file_name().and_then(|x| x.to_str()).unwrap_or("").to_string();
        if f.starts_with('.') { continue; }
        let md = std::fs::symlink_metadata(&p).map_err(|e| format!("{f}: {e}"))?;
        if !md.file_type().is_file() { return Err(format!("{f}: only plain files may sit in the zone folder (no link, no folder)")); }
        if !f.ends_with(".zone") { return Err(format!("{f}: every file in the zone folder must be named <zone>.zone")); }
        if md.len() > MAX_ZONE_FILE { return Err(format!("{f}: larger than {MAX_ZONE_FILE} bytes")); }
        names.push(p);
    }
    names.sort();
    if names.len() + 1 > MAX_ZONES { return Err(format!("more than {MAX_ZONES} zones")); }
    let mut out = Vec::new();
    for p in names {
        let f = p.file_name().and_then(|x| x.to_str()).unwrap_or("").to_string();
        let (cfg, opts) = ZoneConfig::from_text(&std::fs::read_to_string(&p).map_err(|e| format!("{f}: {e}"))?).map_err(|e| format!("{f}: {e}"))?;
        if format!("{}zone", cfg.origin) != f { return Err(format!("{f}: the file name must be the zone it declares ({}zone)", cfg.origin)); }
        out.push(Zone::build_opts(cfg, opts).map_err(|e| format!("{f}: {e}"))?);
    }
    Ok(out)
}

static EXTRA: std::sync::OnceLock<Vec<Zone>> = std::sync::OnceLock::new();
/// Set once at start, before the first socket is opened; never changed while the program runs (a zone change = a restart, checked first by `founder-dns check`).
pub fn set_extra(v: Vec<Zone>) -> Result<(), String> { EXTRA.set(v).map_err(|_| "zone folder was already loaded".to_string()) }
pub fn extra() -> &'static [Zone] { EXTRA.get().map(|v| v.as_slice()).unwrap_or(&[]) }
/// The zone that owns `q` (longest match); None = no served zone owns it (the answer is then REFUSED, never recursed).
pub fn pick<'a>(primary: &'a Zone, extra: &'a [Zone], q: &LowerName) -> Option<&'a Zone> {
    std::iter::once(primary).chain(extra.iter()).filter(|z| z.origin.zone_of(q)).max_by_key(|z| z.origin.num_labels())
}
