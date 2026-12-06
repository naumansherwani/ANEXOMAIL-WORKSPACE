use quic_steer::*;
use std::{net::UdpSocket, sync::Arc, time::Duration};

fn capture(name: &str) -> Vec<Vec<u8>> {
    let sock = UdpSocket::bind("127.0.0.1:0").unwrap();
    sock.set_read_timeout(Some(Duration::from_millis(700))).unwrap();
    let addr = sock.local_addr().unwrap();
    let name = name.to_string();
    let h = std::thread::spawn(move || {
        let rt = tokio::runtime::Builder::new_current_thread().enable_all().build().unwrap();
        rt.block_on(async move {
            let provider = rustls::crypto::aws_lc_rs::default_provider();
            let mut cfg = rustls::ClientConfig::builder_with_provider(Arc::new(provider))
                .with_protocol_versions(&[&rustls::version::TLS13]).unwrap()
                .with_root_certificates(rustls::RootCertStore::empty())
                .with_no_client_auth();
            cfg.alpn_protocols = vec![b"h3".to_vec()];
            let q = quinn::crypto::rustls::QuicClientConfig::try_from(cfg).unwrap();
            let mut ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
            ep.set_default_client_config(quinn::ClientConfig::new(Arc::new(q)));
            let c = ep.connect(addr, &name).unwrap();
            let _ = tokio::time::timeout(Duration::from_millis(600), c).await;
        });
    });
    let mut v = vec![];
    let mut b = [0u8; 2048];
    while let Ok((n, _)) = sock.recv_from(&mut b) { v.push(b[..n].to_vec()); }
    h.join().unwrap();
    v
}


/// A real hello whose name is NOT in packet 1 (the key share order of the client varies per
/// connection, so we ask again until we get one: that is the case the engine must hold).
fn capture_split(name: &str) -> Vec<Vec<u8>> {
    for _ in 0..60 {
        let p = capture(name);
        if p.len() >= 2 {
            let mut f = Flow::default();
            for (o, d) in crypto_chunks(&p[0]).unwrap() { f.add(o, &d); }
            if f.sni() == Sni::NeedMore { return p; }
        }
    }
    panic!("no split hello seen in 60 tries");
}

fn name_of(pkts: &[Vec<u8>]) -> (Sni, usize) {
    let mut f = Flow::default();
    for (k, p) in pkts.iter().enumerate() {
        for (o, d) in crypto_chunks(p).expect("decode") { assert!(f.add(o, &d)); }
        if let Sni::Found(s) = f.sni() { return (Sni::Found(s), k + 1); }
    }
    (f.sni(), pkts.len())
}

#[test]
fn real_chrome_like_pq_hello() {
    let p = capture("admindesk.anexomail.com");
    println!("datagrams captured: {} sizes {:?}", p.len(), p.iter().map(|x| x.len()).collect::<Vec<_>>());
    assert!(!p.is_empty());
    let (s, used) = name_of(&p);
    println!("name = {:?} after {} packet(s)", s, used);
    assert_eq!(s, Sni::Found("admindesk.anexomail.com".into()));
    // first packet alone: tell whether the name needs a second packet
    let mut f = Flow::default();
    for (o, d) in crypto_chunks(&p[0]).unwrap() { f.add(o, &d); }
    println!("after ONLY packet 1: {:?}", f.sni());
}

#[test]
fn founder_name_and_garbage() {
    let p = capture("founder.anexomail.com");
    assert_eq!(name_of(&p).0, Sni::Found("founder.anexomail.com".into()));
    assert!(crypto_chunks(&[]).is_err());
    assert!(crypto_chunks(&[0x40, 1, 2, 3]).is_err());
    let mut bad = p[0].clone(); let n = bad.len(); bad[n - 3] ^= 1;
    assert_eq!(crypto_chunks(&bad), Err(Err::Crypto));
    for cut in 0..40 { let _ = crypto_chunks(&p[0][..cut]); }
}

// ---------- engine tests (real packets wrapped in IP + UDP headers) ----------
use quic_steer::steer::{Config, Engine, Verdict};
use std::time::Instant;

fn v4(src: [u8; 4], sport: u16, udp: &[u8]) -> Vec<u8> {
    let tot = 20 + 8 + udp.len();
    let mut p = vec![0x45, 0, (tot >> 8) as u8, tot as u8, 0, 0, 0x40, 0, 64, 17, 0, 0];
    p.extend_from_slice(&src);
    p.extend_from_slice(&[62, 238, 98, 98]);
    p.extend_from_slice(&sport.to_be_bytes());
    p.extend_from_slice(&443u16.to_be_bytes());
    p.extend_from_slice(&((8 + udp.len()) as u16).to_be_bytes());
    p.extend_from_slice(&[0, 0]);
    p.extend_from_slice(udp);
    p
}
fn v6(src: [u8; 16], sport: u16, udp: &[u8]) -> Vec<u8> {
    let mut p = vec![0x60, 0, 0, 0];
    p.extend_from_slice(&((8 + udp.len()) as u16).to_be_bytes());
    p.extend_from_slice(&[17, 64]);
    p.extend_from_slice(&src);
    p.extend_from_slice(&[0x2a, 1, 0x4f, 9, 0xc0, 0x14, 0x5d, 0xf6, 0, 0, 0, 0, 0, 0, 0, 1]);
    p.extend_from_slice(&sport.to_be_bytes());
    p.extend_from_slice(&443u16.to_be_bytes());
    p.extend_from_slice(&((8 + udp.len()) as u16).to_be_bytes());
    p.extend_from_slice(&[0, 0]);
    p.extend_from_slice(udp);
    p
}
fn cfg() -> Config {
    Config::parse("host admindesk.anexomail.com 0x5e1\n").unwrap()
}

#[test]
fn engine_holds_until_name_known_then_steers_hub_only() {
    let hub = capture_split("admindesk.anexomail.com");
    let fnd = capture("founder.anexomail.com");
    let t = Instant::now();
    let mut e: Engine<u32> = Engine::new(cfg());
    // hub flow: packet 1 is held, packet 2 releases BOTH with the mark
    assert!(e.on_packet(t, &v4([1, 2, 3, 4], 5000, &hub[0]), 1).is_empty());
    assert_eq!(e.held_flows(), 1);
    let out = e.on_packet(t, &v4([1, 2, 3, 4], 5000, &hub[1]), 2);
    assert_eq!(out, vec![(1, Verdict::Steer(0x5e1)), (2, Verdict::Steer(0x5e1))]);
    assert_eq!(e.held_flows(), 0);
    // a late packet of the same flow gets the same verdict at once
    assert_eq!(e.on_packet(t, &v4([1, 2, 3, 4], 5000, &hub[1]), 3), vec![(3, Verdict::Steer(0x5e1))]);
    // founder flow from another client: every packet is passed untouched, none steered
    let mut got = e.on_packet(t, &v4([9, 9, 9, 9], 6000, &fnd[0]), 10);
    got.extend(e.on_packet(t, &v4([9, 9, 9, 9], 6000, &fnd[1]), 11));
    assert_eq!(got, vec![(10, Verdict::Pass), (11, Verdict::Pass)]);
    // IPv6 hub flow works the same
    let a = [0x20, 1, 0xd, 0xb8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 5];
    assert!(e.on_packet(t, &v6(a, 7000, &hub[0]), 20).is_empty());
    assert_eq!(e.on_packet(t, &v6(a, 7000, &hub[1]), 21).len(), 2);
    assert_eq!(e.n.steered, 2);
}

#[test]
fn engine_timeout_fails_open_never_guesses() {
    let hub = capture_split("admindesk.anexomail.com");
    let t = Instant::now();
    let mut e: Engine<u32> = Engine::new(cfg());
    assert!(e.on_packet(t, &v4([1, 2, 3, 4], 5000, &hub[0]), 1).is_empty());
    assert!(e.tick(t + std::time::Duration::from_millis(100)).is_empty());
    let out = e.tick(t + std::time::Duration::from_millis(250));
    assert_eq!(out, vec![(1, Verdict::Pass)]); // only half the hello: never sent to the Hub by guess
    assert_eq!(e.n.timeouts, 1);
}

#[test]
fn engine_guards() {
    let hub = capture_split("admindesk.anexomail.com");
    let t = Instant::now();
    let mut e: Engine<u32> = Engine::new(cfg());
    // small datagram, junk, not udp, truncated: all passed at once, no memory kept
    assert_eq!(e.on_packet(t, &v4([1, 1, 1, 1], 1, &[0u8; 100]), 1), vec![(1, Verdict::Pass)]);
    assert_eq!(e.on_packet(t, &v4([1, 1, 1, 2], 1, &[0xc0; 1300]), 2), vec![(2, Verdict::Pass)]);
    assert_eq!(e.on_packet(t, &[0x45, 0, 0], 3), vec![(3, Verdict::Pass)]);
    assert_eq!(e.on_packet(t, &[], 4), vec![(4, Verdict::Pass)]);
    assert_eq!(e.held_flows(), 0);
    // a flipped byte in the first packet: unreadable, passed
    let mut bad = hub[0].clone(); bad[600] ^= 1;
    assert_eq!(e.on_packet(t, &v4([1, 1, 1, 3], 1, &bad), 5), vec![(5, Verdict::Pass)]);
    // flood of distinct half-open flows is bounded by max_flows
    let mut c = cfg(); c.max_flows = 16;
    let mut e: Engine<u32> = Engine::new(c);
    for i in 0..40u16 { let _ = e.on_packet(t, &v4([5, 5, 5, 5], 1000 + i, &hub[0]), i as u32); }
    assert!(e.held_flows() <= 16);
    assert!(e.n.overflow >= 24);
    // every cut length of an IP packet is safe
    for cut in 0..60 { let p = v4([1, 1, 1, 4], 1, &hub[0]); let _ = e.on_packet(t, &p[..cut], 0); }
}

#[test]
fn config_rules() {
    assert!(Config::parse("").is_err());
    assert!(Config::parse("host *.anexomail.com 1").is_err());
    assert!(Config::parse("host Admin.anexomail.com 1").is_err());
    assert!(Config::parse("host nodot 1").is_err());
    assert!(Config::parse("host a.example.com 0").is_err());
    assert!(Config::parse("host a.example.com 1\nhost b.example.com 1").is_err());
    assert!(Config::parse("host a.example.com 1\nhost a.example.com 2").is_err());
    assert!(Config::parse("hold_ms 5\nhost a.example.com 1").is_err());
    assert!(Config::parse("bogus line\nhost a.example.com 1").is_err());
    let c = Config::parse("# c\nqueue 9\nhold_ms 150\nhost a.example.com 0x10 # x\n").unwrap();
    assert_eq!((c.queue, c.routes.len()), (9, 1));
}

#[test]
fn isolation_no_foreign_code() {
    // his rule: this folder never names founder, Hub or awam code, tables, keys or paths
    let banned = ["admin-desk", "founder-web", "server/founder", "fadm_", "fbridge_", "/opt/anexomail-founder/", "lovable-gold", "../"];
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    for rel in ["Cargo.toml", "src/lib.rs", "src/main.rs", "src/steer.rs", "src/sign.rs", "quic-steer.nft", "quic-steer-off.sh"] {
        let t = std::fs::read_to_string(root.join(rel)).unwrap();
        for b in banned { assert!(!t.contains(b), "{rel} names {b}"); }
    }
}

/// MIG-23 REMOVAL FINAL PROCESS, FR-5 (6 Dec 2026): the shipped list carries ONLY the Hub name
/// commandcenteros with its own mark, the shipped kernel rule redirects only that mark, and the
/// old Hub name is nowhere in the shipped list or rule (an install can never bring it back).
#[test]
fn fr5_shipped_list_has_only_the_new_hub_name_and_the_rule_only_its_mark() {
    let conf = include_str!("../quic-steer.conf.example");
    let c = Config::parse(conf).expect("shipped list parses");
    assert_eq!(c.routes, vec![("commandcenteros.anexomail.com".to_string(), 0x5e2)]);
    let nft = include_str!("../quic-steer.nft");
    assert!(nft.contains("udp dport 443 meta mark 0x5e2 redirect to :4400"));
    assert_eq!(nft.matches("redirect to :4400").count(), 1);
    assert!(!nft.contains("0x5e1"), "the old mark is gone from the shipped rule");
    let old = ["admin", "desk.anexomail.com"].concat();
    assert!(!conf.contains(&old), "the old Hub name is gone from the shipped list");
    assert!(!conf.contains("founderworkspace"), "the founder name is never steered");
    // the same mark twice is still refused: one name, one mark
    assert!(Config::parse("host a.example.com 0x5e1\nhost b.example.com 0x5e1\n").is_err());
}
