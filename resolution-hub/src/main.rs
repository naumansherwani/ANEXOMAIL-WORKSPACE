//! quic-steer: reads the server name of NEW QUIC flows on udp 443 (held by an
//! nft queue rule) and stamps a mark on flows of the listed host names, so the
//! kernel can redirect them. It never changes, copies or sends a packet.
//! ISOLATION: no founder, Hub or awam code, key, table or path lives here.
use quic_steer::steer::{Config, Engine, Verdict};
use std::time::{Duration, Instant};

const DEFAULT_DIR: &str = "/etc/quic-steer";

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let (cmd, dir) = match a.get(1).map(String::as_str) {
        Some(c @ ("keygen" | "sign" | "run")) => (c, a.get(2).cloned().unwrap_or(DEFAULT_DIR.into())),
        Some(d) => ("run", d.to_string()),
        None => ("run", DEFAULT_DIR.into()),
    };
    match cmd {
        "keygen" => return keygen(&dir),
        "sign" => return sign_conf(&dir),
        _ => {}
    }
    // RULE 52: the list of names is trusted only when BOTH signatures verify
    let cfg = match load(&dir) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("quic-steer: refused to start: {e}");
            std::process::exit(2);
        }
    };
    let q = cfg.queue;
    let mut queue = nfq::Queue::open().unwrap_or_else(|e| die("open", e));
    queue.bind(q).unwrap_or_else(|e| die("bind", e));
    queue.set_fail_open(q, true).unwrap_or_else(|e| die("fail-open", e));
    queue.set_queue_max_len(q, 2048).unwrap_or_else(|e| die("queue length", e));
    queue.set_copy_range(q, 2048).unwrap_or_else(|e| die("copy range", e));
    queue.set_nonblocking(true);
    eprintln!("quic-steer: ready, queue {q}, {} host(s), hold {} ms", cfg.routes.len(), cfg.hold.as_millis());
    let fd = std::os::fd::AsRawFd::as_raw_fd(&queue);
    let mut eng: Engine<nfq::Message> = Engine::new(cfg);
    let mut last_log = Instant::now();
    loop {
        let mut pfd = libc::pollfd { fd, events: libc::POLLIN, revents: 0 };
        // wake at least every 20 ms so held flows are released on time
        unsafe { libc::poll(&mut pfd, 1, 20) };
        loop {
            match queue.recv() {
                Ok(msg) => {
                    let now = Instant::now();
                    let payload = msg.get_payload().to_vec();
                    for (m, v) in eng.on_packet(now, &payload, msg) {
                        release(&mut queue, m, v);
                    }
                }
                Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => break,
                Err(e) => die("recv", e),
            }
        }
        for (m, v) in eng.tick(Instant::now()) {
            release(&mut queue, m, v);
        }
        if last_log.elapsed() >= Duration::from_secs(60) {
            let n = eng.n;
            eprintln!(
                "quic-steer: seen={} steered={} passed={} timeouts={} unreadable={} overflow={} held_flows={}",
                n.seen, n.steered, n.passed, n.timeouts, n.unreadable, n.overflow, eng.held_flows()
            );
            last_log = Instant::now();
        }
    }
}

fn release(q: &mut nfq::Queue, mut m: nfq::Message, v: Verdict) {
    if let Verdict::Steer(mark) = v {
        m.set_nfmark(mark);
    }
    m.set_verdict(nfq::Verdict::Accept);
    if let Err(e) = q.verdict(m) {
        eprintln!("quic-steer: verdict failed: {e}");
    }
}

fn die(what: &str, e: std::io::Error) -> ! {
    eprintln!("quic-steer: {what} failed: {e}");
    std::process::exit(1)
}

fn rd(p: String) -> Result<Vec<u8>, String> {
    std::fs::read(&p).map_err(|e| format!("{p}: {e}"))
}

fn load(dir: &str) -> Result<Config, String> {
    let conf = rd(format!("{dir}/quic-steer.conf"))?;
    let sig = quic_steer::sign::unhex(&String::from_utf8_lossy(&rd(format!("{dir}/quic-steer.conf.sig"))?)).ok_or("signature file is not hex")?;
    let publ = quic_steer::sign::unhex(&String::from_utf8_lossy(&rd(format!("{dir}/quic-steer.pub"))?)).ok_or("public key file is not hex")?;
    quic_steer::sign::verify(&publ, &sig, &conf).map_err(|e| e.to_string())?;
    Config::parse(&String::from_utf8(conf).map_err(|_| "config is not text")?)
}

fn seed(p: &str) -> [u8; 32] {
    let b = std::fs::read(p).unwrap_or_else(|e| die(p, e));
    b.try_into().unwrap_or_else(|_| die(p, std::io::Error::other("seed must be 32 bytes")))
}

fn keygen(dir: &str) {
    use std::io::Read;
    use std::os::unix::fs::OpenOptionsExt;
    let (ep, pp) = (format!("{dir}/quic-steer.ed.seed"), format!("{dir}/quic-steer.pq.seed"));
    if std::path::Path::new(&ep).exists() || std::path::Path::new(&pp).exists() {
        eprintln!("quic-steer: keys already exist, nothing changed");
        return;
    }
    let mut r = std::fs::File::open("/dev/urandom").unwrap_or_else(|e| die("urandom", e));
    let (mut a, mut b) = ([0u8; 32], [0u8; 32]);
    r.read_exact(&mut a).unwrap_or_else(|e| die("urandom", e));
    r.read_exact(&mut b).unwrap_or_else(|e| die("urandom", e));
    for (p, v) in [(&ep, &a), (&pp, &b)] {
        let mut f = std::fs::OpenOptions::new().write(true).create_new(true).mode(0o400).open(p).unwrap_or_else(|e| die(p, e));
        std::io::Write::write_all(&mut f, v).unwrap_or_else(|e| die(p, e));
    }
    let publ = quic_steer::sign::public_from_seeds(&a, &b);
    let pubp = format!("{dir}/quic-steer.pub");
    std::fs::write(&pubp, quic_steer::sign::hex(&publ)).unwrap_or_else(|e| die(&pubp, e));
    println!("quic-steer: own keys made (Ed25519 and ML-DSA-65), public key file {pubp}");
}

fn sign_conf(dir: &str) {
    let conf = std::fs::read(format!("{dir}/quic-steer.conf")).unwrap_or_else(|e| die("config", e));
    Config::parse(&String::from_utf8_lossy(&conf)).unwrap_or_else(|e| {
        eprintln!("quic-steer: not signing a bad config: {e}");
        std::process::exit(2)
    });
    let (a, b) = (seed(&format!("{dir}/quic-steer.ed.seed")), seed(&format!("{dir}/quic-steer.pq.seed")));
    let sig = quic_steer::sign::sign(&a, &b, &conf).unwrap_or_else(|e| die("sign", std::io::Error::other(e)));
    let p = format!("{dir}/quic-steer.conf.sig");
    std::fs::write(&p, quic_steer::sign::hex(&sig)).unwrap_or_else(|e| die(&p, e));
    println!("quic-steer: config signed (Ed25519 AND ML-DSA-65), {p}");
}
