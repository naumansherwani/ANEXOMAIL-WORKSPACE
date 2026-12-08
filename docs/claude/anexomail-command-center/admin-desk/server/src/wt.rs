//! ADMIN DESK Phase C (22 Nov 2026): the Desk's OWN WebTransport (HTTP/3 over QUIC) for the live Bridge. His law 22 Nov 04:38: HTTP fallback is BANNED; this is the ONLY live path.
//! It rides the SAME h3 endpoint and UDP port as the Desk HTTP/3 (4400), same TLS 1.3 / AES-256-GCM / X25519MLKEM768. Desk-own copy of the pattern (DESK ISOLATION LAW).
//! Rule 52 on the stream: the first line is a MAC-bound hello (`ANX1 <token> <nonce> <ts> <mac>`; the browser cannot set headers on a WebTransport CONNECT), every frame
//! that follows is ONE line holding a Desk-signed envelope (method "WT", path "/wt/bridge/<track>") whose body is `{"seq":n,"track":..,"data":..}`. The kernel verifies the
//! signature, requires seq to rise by one per track (a gap or a replay is refused) and marks the track STALE when no frame arrives for 12 s (heartbeat every 8 s).
//! The session token is re-checked at EVERY tick (sign-out or a revoked session ends the stream); the database decides what the person may see.
use std::{future::Future, pin::Pin, sync::{atomic::{AtomicUsize, Ordering}, Arc}, time::Duration};
use sha2::{Digest, Sha256};

pub const PATH: &str = "/wt/bridge";
pub const MAX_SESSIONS: usize = 64;
pub const HELLO_WAIT: Duration = Duration::from_secs(5);
pub const TICK: Duration = Duration::from_secs(4);
pub const HEARTBEAT: Duration = Duration::from_secs(8);
const MAX_LIFE: Duration = Duration::from_secs(900);
pub const FETCH_WAIT: Duration = Duration::from_secs(3);
const MAX_BAD_TICKS: u32 = 5;
pub const TRACKS: [&str; 4] = ["summary", "services", "alerts", "plans"];

// ---- BL-R3A0-DGRAM (his 5 Dec word): the live PULSE over QUIC DATAGRAM (RFC 9221) inside the WebTransport session --------------------------------------
// A datagram is never retransmitted and may be lost, so it NEVER carries data the screen shows. It carries only a hint: "frame <seq> of <track> was just written,
// and its SHA-256 starts with these 16 bytes". The page compares that with the frame the kernel verified (Ed25519 AND ML-DSA-65). A mismatch closes the stream.
pub const DGRAM_RECV_BUF: usize = 64 * 1024;
pub const DGRAM_SEND_BUF: usize = 64 * 1024;
pub const PULSE_LEN: usize = 29;
pub const PONGS_PER_SEC: u32 = 4;
pub type Pulse = Arc<dyn Fn(Vec<u8>) + Send + Sync>;
/// `AXP1` | track index (1) | seq (8, big endian) | first 16 bytes of SHA-256(frame line without the line feed). Fixed 29 bytes: always fits one QUIC packet.
pub fn pulse(track: usize, seq: u64, line: &[u8]) -> [u8; PULSE_LEN] {
    let mut o = [0u8; PULSE_LEN]; o[..4].copy_from_slice(b"AXP1"); o[4] = track as u8; o[5..13].copy_from_slice(&seq.to_be_bytes());
    o[13..].copy_from_slice(&Sha256::digest(line)[..16]); o
}
/// A ping from the page: exactly `AXQ1` + 8 nonce bytes. Anything else is not a ping.
pub fn parse_ping(d: &[u8]) -> Option<[u8; 8]> { if d.len() == 12 && &d[..4] == b"AXQ1" { d[4..].try_into().ok() } else { None } }
/// The answer: `AXR1` + the same nonce + the server clock in ms (8, big endian). Fixed 20 bytes.
pub fn pong(nonce: [u8; 8], now_ms: u64) -> [u8; 20] { let mut o = [0u8; 20]; o[..4].copy_from_slice(b"AXR1"); o[4..12].copy_from_slice(&nonce); o[12..].copy_from_slice(&now_ms.to_be_bytes()); o }
/// At most PONGS_PER_SEC answers per second per session: a page cannot use the pong as an amplifier.
pub struct PongGate { start: tokio::time::Instant, used: u32 }
impl PongGate {
    pub fn new() -> Self { Self { start: tokio::time::Instant::now(), used: 0 } }
    pub fn allow(&mut self, now: tokio::time::Instant) -> bool {
        if now.duration_since(self.start) >= Duration::from_secs(1) { self.start = now; self.used = 0; }
        if self.used >= PONGS_PER_SEC { return false; }
        self.used += 1; true
    }
}

/// Source of one track: (token, track) -> JSON text, or the HTTP-style status of a refusal. Production = bridge::track; tests inject their own.
pub type Fetch = Arc<dyn Fn(String, &'static str) -> Pin<Box<dyn Future<Output = Result<String, u16>> + Send>> + Send + Sync>;
pub struct Cfg { pub host: String, pub fetch: Fetch, pub photo: Option<PhotoFetch> }

// ---- PHOTO OVER THE SAME WEBTRANSPORT SESSION (his 9 Dec 2026 01:14 order) ---------------------------------------------------------------------------------------------
// A SECOND bidirectional stream of the session the Bridge already holds: no new connection, no new handshake, no HTTP request per picture. The page sends the same signed hello
// (fresh nonce, request MAC), then one line per picture: `PHOTO <owner uuid> <small|big>\n`. Every answer is ONE Desk-signed frame (method WT, path /wt/bridge/photo, own rising seq)
// whose data is {"owner","size","photo":<the answer of desk.fadm_photo_get>} or {"owner","size","photo":null,"why":"<word>"}. The kernel verifies the frame (verify_photo_frame) and the
// page still checks the SHA-256 of the bytes against the digest inside the signed answer. The bridge stream above is not touched by this.
pub const PHOTO_TRACK: &str = "photo";
pub const PHOTO_STREAMS: usize = 4;           // photo streams of one session at the same time
pub const PHOTO_IDLE: Duration = Duration::from_secs(90);
pub const PHOTO_MAX_REQ: u32 = 512;        // pictures per stream; the page opens a new stream after that
pub const PHOTO_PER_WINDOW: u32 = 60;      // at most this many requests in PHOTO_WINDOW; more = "slow_down" (never silence)
pub const PHOTO_WINDOW: Duration = Duration::from_secs(10);
pub const PHOTO_LINE_MAX: usize = 64;
/// (token, owner uuid, size) -> the JSON text of the photo answer, or the HTTP-style status of a refusal. Production = photo::wt_get.
pub type PhotoFetch = Arc<dyn Fn(String, String, &'static str) -> Pin<Box<dyn Future<Output = Result<String, u16>> + Send>> + Send + Sync>;
/// `PHOTO <36 char lower-case uuid> <small|big>` (no line end) -> (owner, size). Anything else is None.
pub fn parse_photo_req(line: &[u8]) -> Option<(String, &'static str)> {
    let s = std::str::from_utf8(line).ok()?;
    let mut it = s.split(' ');
    let (a, o, z, none) = (it.next()?, it.next()?, it.next()?, it.next());
    if a != "PHOTO" || none.is_some() { return None; }
    let ok = o.len() == 36 && o.bytes().enumerate().all(|(i, b)| if matches!(i, 8 | 13 | 18 | 23) { b == b'-' } else { matches!(b, b'0'..=b'9' | b'a'..=b'f') });
    if !ok { return None; }
    Some((o.to_string(), match z { "small" => "small", "big" => "big", _ => return None }))
}
/// The data of one photo frame. `photo` must be JSON text (the database answer); None = a refusal with its word.
pub fn photo_data(owner: &str, size: &str, photo: Option<&str>, why: &str) -> String {
    match photo { Some(j) => format!("{{\"owner\":\"{owner}\",\"size\":\"{size}\",\"photo\":{j}}}"), None => format!("{{\"owner\":\"{owner}\",\"size\":\"{size}\",\"photo\":null,\"why\":\"{why}\"}}") }
}
/// One photo stream. Returns the close code (0 done, 2 bad hello or bad line, 3 refused, 4 ended by sign-out).
pub async fn photo_session<W, R>(send: &mut W, recv: &mut R, cfg: &Cfg) -> u32
where W: tokio::io::AsyncWrite + Unpin, R: tokio::io::AsyncRead + Unpin {
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    let Some(fetch) = cfg.photo.as_ref() else { let _ = send.write_all(b"ERR 404\n").await; let _ = send.shutdown().await; return 3 };
    let mut buf: Vec<u8> = Vec::with_capacity(256);
    let got = tokio::time::timeout(HELLO_WAIT, async {
        let mut one = [0u8; 256];
        loop { match recv.read(&mut one).await { Ok(k) if k > 0 => { buf.extend_from_slice(&one[..k]); if buf.contains(&b'\n') { return true; } if buf.len() > 512 { return false; } } _ => return false } }
    }).await.unwrap_or(false);
    if !got { let _ = send.write_all(b"ERR 400\n").await; let _ = send.shutdown().await; return 2; }
    let end = buf.iter().position(|b| *b == b'\n').map(|i| i + 1).unwrap_or(buf.len());
    let h = match parse_hello(&buf[..end]) { Ok(h) => h, Err(_) => { let _ = send.write_all(b"ERR 400\n").await; let _ = send.shutdown().await; return 2; } };
    if let Err(e) = crate::sign::verify_req(&h.token, "WT", PATH, &h.nonce, h.ts, b"", &h.mac, crate::signed::now_secs()) { let _ = send.write_all(format!("ERR 401 {e}\n").as_bytes()).await; let _ = send.shutdown().await; return 3; }
    if !crate::signed::nonce_fresh(&h.token, &h.nonce) { let _ = send.write_all(b"ERR 401 replayed_request\n").await; let _ = send.shutdown().await; return 3; }
    let salt = format!("{}{}", h.nonce, h.mac);
    buf.drain(..end);
    let (mut seq, mut asked) = (0u64, 0u32);
    let (mut win_start, mut win_used) = (tokio::time::Instant::now(), 0u32);
    loop {
        // every complete line that is already here
        while let Some(i) = buf.iter().position(|b| *b == b'\n') {
            let line: Vec<u8> = buf.drain(..=i).collect();
            let Some((of, size)) = parse_photo_req(&line[..line.len() - 1]) else { let _ = send.write_all(b"ERR 400\n").await; let _ = send.shutdown().await; return 2 };
            asked += 1;
            if asked > PHOTO_MAX_REQ { let _ = send.shutdown().await; return 0; }
            let now = tokio::time::Instant::now();
            if now.duration_since(win_start) >= PHOTO_WINDOW { win_start = now; win_used = 0; }
            win_used += 1;
            let data = if win_used > PHOTO_PER_WINDOW { photo_data(&of, size, None, "slow_down") } else {
                match tokio::time::timeout(FETCH_WAIT * 3, fetch(h.token.clone(), of.clone(), size)).await {
                    Ok(Ok(j)) if serde_json::from_str::<serde_json::Value>(&j).is_ok() => photo_data(&of, size, Some(&j), ""),
                    Ok(Err(code)) if code == 401 => { let _ = send.write_all(b"ERR 401\n").await; let _ = send.shutdown().await; return 4; }
                    Ok(Err(403)) | Ok(Err(404)) => photo_data(&of, size, None, "not_allowed"),
                    Ok(Err(400)) => photo_data(&of, size, None, "bad_input"),
                    _ => photo_data(&of, size, None, "unavailable"),
                }
            };
            seq += 1;
            let body = frame_body(seq, PHOTO_TRACK, &data);
            let Some(mut line) = crate::signed::seal_frame(&format!("{PATH}/{PHOTO_TRACK}"), &frame_nonce(&salt, seq), &body).map(String::into_bytes) else { let _ = send.write_all(b"ERR 503\n").await; return 3 };
            line.push(b'\n');
            if send.write_all(&line).await.is_err() { return 0; }
        }
        if buf.len() > PHOTO_LINE_MAX { let _ = send.write_all(b"ERR 400\n").await; let _ = send.shutdown().await; return 2; }
        let mut one = [0u8; 256];
        match tokio::time::timeout(PHOTO_IDLE, recv.read(&mut one)).await { Ok(Ok(k)) if k > 0 => buf.extend_from_slice(&one[..k]), _ => { let _ = send.shutdown().await; return 0; } }
    }
}

static ACTIVE: AtomicUsize = AtomicUsize::new(0);
pub struct Active;
impl Active { pub fn take() -> Option<Active> { let n = ACTIVE.fetch_add(1, Ordering::SeqCst); if n >= MAX_SESSIONS { ACTIVE.fetch_sub(1, Ordering::SeqCst); return None; } Some(Active) } }
impl Drop for Active { fn drop(&mut self) { ACTIVE.fetch_sub(1, Ordering::SeqCst); } }

pub fn authority_host(a: &str) -> String { a.rsplit_once(':').filter(|(h, p)| !h.contains(':') && p.bytes().all(|b| b.is_ascii_digit())).map(|(h, _)| h).unwrap_or(a).to_ascii_lowercase() }
pub fn origin_ok(origin: Option<&str>, host: &str) -> bool { match origin { None => true, Some(o) => o.eq_ignore_ascii_case(&format!("https://{host}")) } }

pub struct Hello { pub token: String, pub nonce: String, pub ts: i64, pub mac: String }
/// `ANX1 <token 64 hex> <nonce 32 hex> <ts> <mac 64 hex>\n`. Pure: strict charset, one LF, nothing else.
pub fn parse_hello(line: &[u8]) -> Result<Hello, &'static str> {
    let s = std::str::from_utf8(line).map_err(|_| "not text")?;
    let s = s.strip_suffix('\n').ok_or("no end of line")?;
    let w: Vec<&str> = s.split(' ').collect();
    if w.len() != 5 || w[0] != "ANX1" { return Err("bad hello"); }
    let hex = |x: &str, n: usize| x.len() == n && x.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f' | b'A'..=b'F'));
    if !hex(w[1], 64) || !hex(w[2], 32) || !hex(w[4], 64) { return Err("bad field"); }
    if w[3].is_empty() || w[3].len() > 12 || !w[3].bytes().all(|b| b.is_ascii_digit()) { return Err("bad ts"); }
    Ok(Hello { token: w[1].to_string(), nonce: w[2].to_ascii_lowercase(), ts: w[3].parse().map_err(|_| "bad ts")?, mac: w[4].to_ascii_lowercase() })
}

/// The body of one frame. `data` is the already-valid JSON text the database returned, embedded as is.
pub fn frame_body(seq: u64, track: &str, data: &str) -> String { format!("{{\"seq\":{seq},\"track\":\"{track}\",\"data\":{data}}}") }
/// A per-frame nonce (32 hex): bound to the session salt and the frame number, so no two frames ever share one.
pub fn frame_nonce(salt: &str, seq: u64) -> String { let mut h = Sha256::new(); h.update(salt.as_bytes()); h.update(seq.to_be_bytes()); h.finalize().iter().take(16).map(|b| format!("{b:02x}")).collect() }

/// One session on one bidirectional stream. Returns the QUIC close code (0 done, 2 bad hello, 3 refused, 4 ended by sign-out).
pub async fn session<W, R>(send: &mut W, recv: &mut R, cfg: &Cfg, pulse: Option<&Pulse>) -> u32
where W: tokio::io::AsyncWrite + Unpin, R: tokio::io::AsyncRead + Unpin {
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    let mut buf = Vec::with_capacity(256);
    let got = tokio::time::timeout(HELLO_WAIT, async {
        let mut one = [0u8; 256];
        loop { match recv.read(&mut one).await { Ok(k) if k > 0 => { buf.extend_from_slice(&one[..k]); if buf.contains(&b'\n') { return true; } if buf.len() > 512 { return false; } } _ => return false } }
    }).await.unwrap_or(false);
    if !got { let _ = send.write_all(b"ERR 400\n").await; let _ = send.shutdown().await; return 2; }
    let end = buf.iter().position(|b| *b == b'\n').map(|i| i + 1).unwrap_or(buf.len());
    let h = match parse_hello(&buf[..end]) { Ok(h) => h, Err(_) => { let _ = send.write_all(b"ERR 400\n").await; let _ = send.shutdown().await; return 2; } };
    let now = crate::signed::now_secs();
    if let Err(e) = crate::sign::verify_req(&h.token, "WT", PATH, &h.nonce, h.ts, b"", &h.mac, now) { let _ = send.write_all(format!("ERR 401 {e}\n").as_bytes()).await; let _ = send.shutdown().await; return 3; }
    if !crate::signed::nonce_fresh(&h.token, &h.nonce) { let _ = send.write_all(b"ERR 401 replayed_request\n").await; let _ = send.shutdown().await; return 3; }
    let salt = format!("{}{}", h.nonce, h.mac);
    let started = tokio::time::Instant::now();
    let mut seq = [0u64; 4];
    let mut last: [Option<String>; 4] = [None, None, None, None];
    let mut sent_at = [tokio::time::Instant::now(); 4];
    let mut n: u64 = 0;
    let mut first = true;
    let mut bad_ticks: u32 = 0;
    let mut plans_rx = crate::door::plans_bus().subscribe(); // B9c: a plan release wakes this loop at once (PostgreSQL NOTIFY), no waiting for the next tick
    loop {
        // BL-R3A0-STREAMROOT (his 7 Dec word, bar bar reconnect): the four tracks are fetched TOGETHER, each under its own time limit, so one slow
        // query can no longer hold the other three past the 12 s stale rule; a slow or failed track is skipped this tick and tried again at the next one.
        let fut = |t: &'static str| tokio::time::timeout(FETCH_WAIT, (cfg.fetch)(h.token.clone(), t));
        let (r0, r1, r2, r3) = tokio::join!(fut(TRACKS[0]), fut(TRACKS[1]), fut(TRACKS[2]), fut(TRACKS[3]));
        let mut ok_any = false;
        for (i, (t, r)) in TRACKS.iter().zip([r0, r1, r2, r3]).enumerate() {
            match r {
                Ok(Ok(data)) => {
                    ok_any = true;
                    // a heartbeat is due one tick BEFORE the stale limit can be reached, so the gap between two frames never grows past HEARTBEAT + TICK
                    let due = first || last[i].as_deref() != Some(data.as_str()) || sent_at[i].elapsed() + TICK >= HEARTBEAT;
                    if due {
                        seq[i] += 1; n += 1;
                        // seq = this track's own counter (what the kernel checks); the nonce uses the session-wide frame number
                        let Some(line) = seal_seq(&salt, n, seq[i], t, &data) else { let _ = send.write_all(b"ERR 503\n").await; return 3 };
                        if send.write_all(&line).await.is_err() { return 0; }
                        if let Some(p) = pulse { p(self::pulse(i, seq[i], &line[..line.len() - 1]).to_vec()); }   // BL-R3A0-DGRAM: the hint follows the signed frame, never replaces it
                        last[i] = Some(data); sent_at[i] = tokio::time::Instant::now();
                    }
                }
                // only a signed-out, refused or unknown session ends the stream; a slow or failed database answer is a skipped tick, not a reconnect
                Ok(Err(code)) if code == 401 || code == 403 || code == 404 => { let _ = send.write_all(format!("ERR {code}\n").as_bytes()).await; let _ = send.shutdown().await; return if code == 401 { 4 } else { 3 }; }
                Ok(Err(_)) | Err(_) => {}
            }
        }
        if ok_any { bad_ticks = 0; } else { bad_ticks += 1; if bad_ticks >= MAX_BAD_TICKS { let _ = send.write_all(b"ERR 503\n").await; let _ = send.shutdown().await; return 3; } }
        first = false;
        if started.elapsed() >= MAX_LIFE { break; }
        tokio::select! {
            _ = tokio::time::sleep(TICK) => {}
            _ = plans_rx.recv() => {}
            r = async { let mut b = [0u8; 64]; recv.read(&mut b).await } => { if !matches!(r, Ok(k) if k > 0) { return 0; } }
        }
    }
    let _ = send.shutdown().await;
    0
}

fn seal_seq(salt: &str, nonce_n: u64, seq: u64, track: &str, data: &str) -> Option<Vec<u8>> {
    let body = frame_body(seq, track, data);
    let mut line = crate::signed::seal_frame(&format!("{PATH}/{track}"), &frame_nonce(salt, nonce_n), &body)?.into_bytes();
    line.push(b'\n'); Some(line)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{h3, sign, signed};
    use tokio::io::{AsyncReadExt, AsyncWriteExt};

    const TOK: &str = "ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12ab12";
    fn hello(tok: &str, nonce: &str, ts: i64) -> String { format!("ANX1 {tok} {nonce} {ts} {}\n", sign::req_mac(tok, "WT", PATH, nonce, ts, b"")) }

    #[test] fn hello_parser_accepts_the_shape_and_refuses_everything_else() {
        let good = hello(TOK, "00112233445566778899aabbccddeeff", 1000);
        let h = parse_hello(good.as_bytes()).unwrap(); assert_eq!(h.token, TOK); assert_eq!(h.ts, 1000);
        let mac = sign::req_mac(TOK, "WT", PATH, "00112233445566778899aabbccddeeff", 1000, b"");
        for bad in [format!("ANX1 {TOK} 00112233445566778899aabbccddeeff 1000 {mac}"), format!("ANX2 {TOK} 00112233445566778899aabbccddeeff 1000 {mac}\n"), format!("ANX1 {TOK} 00112233445566778899aabbccddeeff 1000 {mac}\r\n"),
            format!("ANX1 {TOK} 0011 1000 {mac}\n"), format!("ANX1 {TOK} 00112233445566778899aabbccddeeff -5 {mac}\n"), format!("ANX1 {TOK} 00112233445566778899aabbccddeeff 1000 {mac} x\n"),
            format!("ANX1 {}\" 00112233445566778899aabbccddeeff 1000 {mac}\n", &TOK[..63]), "GET /\n".into(), "ANX1\n".into()] {
            assert!(parse_hello(bad.as_bytes()).is_err(), "must refuse {bad:?}");
        }
    }
    #[test] fn origin_and_authority_rules() {
        assert!(origin_ok(None, "admindesk.anexomail.com") && origin_ok(Some("https://AdminDesk.anexomail.com"), "admindesk.anexomail.com"));
        for bad in ["http://admindesk.anexomail.com", "https://evil.com", "https://admindesk.anexomail.com.evil.com", "https://admindesk.anexomail.com:4400", "https://founderworkspace.anexomail.com", "null", ""] { assert!(!origin_ok(Some(bad), "admindesk.anexomail.com"), "{bad}"); }
        assert_eq!(authority_host("AdminDesk.anexomail.com:4400"), "admindesk.anexomail.com");
    }
    #[test] fn frame_body_and_nonce_are_unique_and_valid() {
        assert_eq!(frame_body(3, "summary", "{\"p1\":0}"), "{\"seq\":3,\"track\":\"summary\",\"data\":{\"p1\":0}}");
        assert!(serde_json::from_str::<serde_json::Value>(&frame_body(1, "alerts", "[]")).is_ok());
        let (a, b) = (frame_nonce("s", 1), frame_nonce("s", 2)); assert_ne!(a, b); assert!(sign::nonce_ok(&a) && sign::nonce_ok(&b)); assert_ne!(frame_nonce("t", 1), a);
    }

    fn test_cert() -> Option<(Vec<u8>, Vec<u8>)> {
        static N: AtomicUsize = AtomicUsize::new(0);
        let dir = std::env::temp_dir().join(format!("desk-wt-{}-{}", std::process::id(), N.fetch_add(1, Ordering::SeqCst)));
        std::fs::create_dir_all(&dir).ok()?;
        let (c, k) = (dir.join("c.pem"), dir.join("k.pem"));
        let ok = std::process::Command::new("openssl").args(["req","-x509","-newkey","ec","-pkeyopt","ec_paramgen_curve:prime256v1","-nodes","-days","1","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost,IP:127.0.0.1","-addext","basicConstraints=critical,CA:FALSE","-keyout",k.to_str().unwrap(),"-out",c.to_str().unwrap()]).output().map(|o| o.status.success()).unwrap_or(false);
        if !ok { return None; }
        Some((std::fs::read(c).ok()?, std::fs::read(k).ok()?))
    }
    fn client(cert_pem: &[u8]) -> wtransport::Endpoint<wtransport::endpoint::endpoint_side::Client> {
        use rustls::pki_types::{CertificateDer, pem::PemObject};
        let mut p = rustls::crypto::ring::default_provider();
        p.cipher_suites = vec![rustls::crypto::ring::cipher_suite::TLS13_AES_256_GCM_SHA384];
        let mut roots = rustls::RootCertStore::empty();
        for c in CertificateDer::pem_slice_iter(cert_pem) { roots.add(c.unwrap()).unwrap(); }
        let mut c = rustls::ClientConfig::builder_with_provider(Arc::new(p)).with_protocol_versions(&[&rustls::version::TLS13]).unwrap().with_root_certificates(roots).with_no_client_auth();
        c.alpn_protocols = vec![b"h3".to_vec()];
        let initial = rustls::crypto::ring::cipher_suite::TLS13_AES_128_GCM_SHA256.tls13().unwrap().quic_suite().unwrap();
        let q = quinn::crypto::rustls::QuicClientConfig::with_initial(Arc::new(c), initial).unwrap();
        wtransport::Endpoint::client(wtransport::ClientConfig::builder().with_bind_address("127.0.0.1:0".parse().unwrap()).build_with_quic_config(quinn::ClientConfig::new(Arc::new(q)))).unwrap()
    }
    use wtransport::quinn;

    fn fake(deny: Option<u16>) -> Fetch {
        Arc::new(move |_t: String, track: &'static str| Box::pin(async move {
            if let Some(c) = deny { return Err(c); }
            Ok(match track { "summary" => r#"{"p1":0}"#.to_string(), "services" => r#"[{"name":"db"}]"#.to_string(), "plans" => r#"{"n":0,"plans":[]}"#.to_string(), _ => "[]".to_string() })
        }))
    }
    fn fake_photo() -> PhotoFetch {
        Arc::new(|t: String, of: String, size: &'static str| Box::pin(async move {
            if t.starts_with("dead") { return Err(401); }
            if of.starts_with("00000000") { return Err(403); }
            if of.starts_with("11111111") { return Ok(r#"{"none":true}"#.to_string()); }
            Ok(format!(r#"{{"ok":true,"owner":"{of}","version":3,"mime":"image/webp","size":"{size}","sha256":"{}","b64":"UklGRg=="}}"#, "ab".repeat(32)))
        }))
    }
    async fn start(fetch: Fetch) -> Option<(u16, Vec<u8>)> {
        let (c, k) = test_cert()?;
        // once for the whole test binary: two tests writing the seed file at the same moment could let the signer read a half-written file
        static SEED: std::sync::Once = std::sync::Once::new();
        SEED.call_once(|| {
            let f = std::env::temp_dir().join("desk-wt-test.seed");
            std::fs::write(&f, "0303030303030303030303030303030303030303030303030303030303030303").unwrap();
            unsafe { std::env::set_var("DESK_SIGN_SEED_FILE", &f); }
            signed::init();
        });
        let ep = quinn::Endpoint::server(h3::quic_config(h3::server_config(&c, &k).unwrap()).unwrap(), "127.0.0.1:0".parse().unwrap()).unwrap();
        let port = ep.local_addr().unwrap().port();
        let router = axum::Router::new().route("/desk/v1/health", axum::routing::get(|| async { "ok" }));
        tokio::spawn(h3::serve(ep, router, "localhost".into(), Some(Arc::new(Cfg { host: "localhost".into(), fetch, photo: Some(fake_photo()) }))));
        Some((port, c))
    }
    /// Connect with `path`, send `hello`, read for up to `wait`.
    async fn talk(port: u16, cert: &[u8], path: &str, hello: &str, wait: Duration) -> Result<Vec<u8>, String> {
        let cl = client(cert);
        let conn = tokio::time::timeout(Duration::from_secs(5), cl.connect(format!("https://localhost:{port}{path}"))).await.map_err(|_| "connect timeout".to_string())?.map_err(|e| format!("connect: {e}"))?;
        let (mut s, mut r) = conn.open_bi().await.map_err(|e| e.to_string())?.await.map_err(|e| e.to_string())?;
        s.write_all(hello.as_bytes()).await.map_err(|e| e.to_string())?;
        let mut out = Vec::new(); let mut b = [0u8; 4096];
        let end = tokio::time::Instant::now() + wait;
        loop { match tokio::time::timeout_at(end, r.read(&mut b)).await { Ok(Ok(Some(n))) => out.extend_from_slice(&b[..n]), _ => break } }
        Ok(out)
    }
    fn verify_line(line: &str) -> Option<serde_json::Value> {
        use ed25519_dalek::{Signature, Verifier, VerifyingKey};
        let e: serde_json::Value = serde_json::from_str(line).ok()?;
        let body = e["body"].as_str()?; let b: serde_json::Value = serde_json::from_str(body).ok()?;
        let path = format!("{PATH}/{}", b["track"].as_str()?);
        let vk = VerifyingKey::from_bytes(&sign::unhex(&signed::public_hex()?)?.try_into().ok()?).ok()?;
        let sig = Signature::from_slice(&sign::unhex(e["sig"].as_str()?)?).ok()?;
        vk.verify(&sign::message("WT", &path, e["nonce"].as_str()?, e["ts"].as_i64()?, body.as_bytes()), &sig).ok()?;
        Some(b)
    }

    // ---- BL-R3A0-DGRAM ----
    #[test] fn pulse_ping_pong_shapes_are_fixed_and_everything_else_is_refused() {
        let p = pulse(2, 7, b"abc");
        assert_eq!(p.len(), PULSE_LEN); assert_eq!(&p[..4], b"AXP1"); assert_eq!(p[4], 2); assert_eq!(u64::from_be_bytes(p[5..13].try_into().unwrap()), 7);
        assert_eq!(&p[13..], &Sha256::digest(b"abc")[..16]);
        assert_ne!(pulse(2, 7, b"abd")[13..], p[13..], "another line gives another digest");
        assert_eq!(parse_ping(b"AXQ112345678"), Some(*b"12345678"));
        for bad in [&b"AXQ11234567"[..], b"AXQ1123456789", b"AXP112345678", b"", b"AXQ2abcdefgh"] { assert!(parse_ping(bad).is_none(), "{bad:?}"); }
        let g = pong(*b"12345678", 0x0102030405060708);
        assert_eq!(&g[..4], b"AXR1"); assert_eq!(&g[4..12], b"12345678"); assert_eq!(g[12..], [1, 2, 3, 4, 5, 6, 7, 8]);
    }
    #[tokio::test(start_paused = true)]
    async fn the_pong_gate_answers_four_a_second_and_no_more() {
        let mut g = PongGate::new();
        let t0 = tokio::time::Instant::now();
        let yes = (0..10).filter(|_| g.allow(t0)).count();
        assert_eq!(yes, PONGS_PER_SEC as usize, "a flood of pings gets only four answers");
        tokio::time::advance(Duration::from_millis(1001)).await;
        assert!(g.allow(tokio::time::Instant::now()), "the next second answers again");
    }
    /// REAL loopback over QUIC: after every signed frame a DATAGRAM pulse arrives whose digest equals the SHA-256 of that very frame line; a ping datagram gets one pong; junk gets nothing.
    #[tokio::test(flavor = "multi_thread")]
    async fn a_pulse_datagram_follows_every_signed_frame_and_a_ping_gets_a_pong() {
        let Some((port, cert)) = start(fake(None)).await else { eprintln!("openssl missing: skipped"); return };
        let cl = client(&cert);
        let conn = tokio::time::timeout(Duration::from_secs(5), cl.connect(format!("https://localhost:{port}{PATH}"))).await.unwrap().unwrap();
        let (mut s, mut r) = conn.open_bi().await.unwrap().await.unwrap();
        s.write_all(hello(TOK, "a1b2c3d4e5f600112233445566778899", signed::now_secs()).as_bytes()).await.unwrap();
        conn.send_datagram(b"junk-that-is-not-a-ping").unwrap();
        conn.send_datagram(b"AXQ1NONCE123").unwrap();
        let end = tokio::time::Instant::now() + Duration::from_millis(1500);
        let (mut text, mut grams) = (Vec::new(), Vec::new()); let mut b = [0u8; 4096];
        loop {
            tokio::select! {
                x = tokio::time::timeout_at(end, r.read(&mut b)) => match x { Ok(Ok(Some(n))) => text.extend_from_slice(&b[..n]), _ => break },
                d = conn.receive_datagram() => match d { Ok(d) => grams.push(d.payload().to_vec()), Err(_) => break },
            }
        }
        let text = String::from_utf8(text).unwrap();
        let lines: Vec<&str> = text.lines().collect();
        assert_eq!(lines.len(), 4, "{text}");
        let pulses: Vec<&Vec<u8>> = grams.iter().filter(|g| g.starts_with(b"AXP1")).collect();
        let pongs: Vec<&Vec<u8>> = grams.iter().filter(|g| g.starts_with(b"AXR1")).collect();
        assert_eq!(pongs.len(), 1, "one ping, one pong; junk gets nothing"); assert_eq!(&pongs[0][4..12], b"NONCE123"); assert_eq!(pongs[0].len(), 20);
        assert!(!pulses.is_empty(), "at least one pulse arrived (datagrams may be lost, never all on loopback)");
        for p in &pulses {
            assert_eq!(p.len(), PULSE_LEN);
            let (i, seq) = (p[4] as usize, u64::from_be_bytes(p[5..13].try_into().unwrap()));
            assert!(i < TRACKS.len() && seq == 1);
            let line = lines.iter().find(|l| verify_line(l).map(|b| b["track"] == TRACKS[i]).unwrap_or(false)).expect("the frame of this pulse");
            assert_eq!(&p[13..], &Sha256::digest(line.as_bytes())[..16], "the pulse names exactly the signed frame");
        }
    }

    #[tokio::test(flavor = "multi_thread")]
    async fn signed_frames_flow_over_quic_h3_with_rising_seq_and_the_kernel_can_verify_them() {
        let Some((port, cert)) = start(fake(None)).await else { eprintln!("openssl missing: skipped"); return };
        let ts = signed::now_secs();
        let out = talk(port, &cert, PATH, &hello(TOK, "0a0b0c0d0e0f00112233445566778899", ts), Duration::from_millis(1500)).await.unwrap();
        let text = String::from_utf8(out).unwrap();
        let lines: Vec<&str> = text.lines().collect();
        assert_eq!(lines.len(), 4, "one frame per track at start: {text}");
        let mut tracks = vec![];
        for l in &lines { let b = verify_line(l).expect("every frame must verify with the Desk key"); assert_eq!(b["seq"], 1); tracks.push(b["track"].as_str().unwrap().to_string()); }
        assert_eq!(tracks, ["summary", "services", "alerts", "plans"]);
        let mut t = lines[0].to_string(); t = t.replace("p1", "p2"); assert!(verify_line(&t).is_none(), "a tampered frame must fail");
    }
    #[tokio::test(flavor = "multi_thread")]
    async fn bad_hello_wrong_mac_replay_and_a_dead_session_never_get_data() {
        let Some((port, cert)) = start(fake(None)).await else { eprintln!("openssl missing: skipped"); return };
        let ts = signed::now_secs(); let n = "1a1b1c1d1e1f00112233445566778899";
        let w = Duration::from_millis(800);
        assert_eq!(String::from_utf8(talk(port, &cert, PATH, "GET /\n", w).await.unwrap()).unwrap(), "ERR 400\n");
        let bad_mac = format!("ANX1 {TOK} {n} {ts} {}\n", "0".repeat(64));
        assert!(String::from_utf8(talk(port, &cert, PATH, &bad_mac, w).await.unwrap()).unwrap().starts_with("ERR 401 bad_mac"));
        assert!(String::from_utf8(talk(port, &cert, PATH, &hello(TOK, n, ts - 600), w).await.unwrap()).unwrap().starts_with("ERR 401 stale_request"));
        let h = hello(TOK, n, ts);
        let first = String::from_utf8(talk(port, &cert, PATH, &h, w).await.unwrap()).unwrap(); assert!(first.contains("seq") && first.lines().count() == 4, "first: {first:?}");
        assert!(String::from_utf8(talk(port, &cert, PATH, &h, w).await.unwrap()).unwrap().starts_with("ERR 401 replayed_request"), "the same hello must not work twice");
        assert!(talk(port, &cert, "/other", &hello(TOK, "2a2b2c2d2e2f00112233445566778899", ts), w).await.is_err(), "wrong path refused");
    }
    #[tokio::test(flavor = "multi_thread")]
    async fn a_refused_or_ended_session_gets_err_and_no_frame() {
        let Some((port, cert)) = start(fake(Some(401))).await else { eprintln!("openssl missing: skipped"); return };
        let ts = signed::now_secs();
        assert_eq!(String::from_utf8(talk(port, &cert, PATH, &hello(TOK, "3a3b3c3d3e3f00112233445566778899", ts), Duration::from_millis(800)).await.unwrap()).unwrap(), "ERR 401\n");
        let Some((port, cert)) = start(fake(Some(403))).await else { return };
        assert_eq!(String::from_utf8(talk(port, &cert, PATH, &hello(TOK, "4a4b4c4d4e4f00112233445566778899", ts), Duration::from_millis(800)).await.unwrap()).unwrap(), "ERR 403\n");
    }

    /// SANDBOX BROWSER PROOF (not part of the normal run): `DESK_BROWSER_PROOF=<dir> cargo test --offline browser_proof -- --ignored --nocapture`.
    /// Serves the real Desk h3 + WebTransport endpoint on UDP 4400 with the cert in <dir>/c.pem + k.pem (host admindesk.anexomail.com) and a fake Bridge source,
    /// signing with the seed in <dir>/seed, for 90 s, so a real Chromium can run the real stream client against it.
    #[tokio::test(flavor = "multi_thread")]
    #[ignore]
    async fn browser_proof() {
        let Ok(d) = std::env::var("DESK_BROWSER_PROOF") else { return };
        let d = std::path::PathBuf::from(d);
        unsafe { std::env::set_var("DESK_SIGN_SEED_FILE", d.join("seed")); }
        signed::init();
        let (c, k) = (std::fs::read(d.join("c.pem")).unwrap(), std::fs::read(d.join("k.pem")).unwrap());
        let ep = quinn::Endpoint::server(h3::quic_config(h3::server_config(&c, &k).unwrap()).unwrap(), "127.0.0.1:4400".parse().unwrap()).unwrap();
        let n = Arc::new(AtomicUsize::new(0));
        let fetch: Fetch = Arc::new(move |_t: String, track: &'static str| { let n = n.clone(); Box::pin(async move {
            Ok(match track { "summary" => format!("{{\"p1\":{}}}", n.fetch_add(1, Ordering::SeqCst) / 3 % 2), "services" => r#"[{"name":"db","state":"up"}]"#.into(), _ => "[]".into() })
        }) });
        tokio::spawn(h3::serve(ep, axum::Router::new(), "admindesk.anexomail.com".into(), Some(Arc::new(Cfg { host: "admindesk.anexomail.com".into(), fetch, photo: None }))));
        println!("PUB {}", signed::public_hex().unwrap());
        tokio::time::sleep(Duration::from_secs(240)).await;
    }
    #[test] fn photo_request_lines_are_closed() {
        let u = "0a1b2c3d-0000-4000-8000-00000000abcd";
        assert_eq!(parse_photo_req(format!("PHOTO {u} small").as_bytes()), Some((u.to_string(), "small")));
        assert_eq!(parse_photo_req(format!("PHOTO {u} big").as_bytes()), Some((u.to_string(), "big")));
        for bad in [format!("PHOTO {u} huge"), format!("PHOTO {u}"), format!("PHOTO {u} small x"), format!("photo {u} small"), format!("PHOTO {} small", u.to_uppercase()), format!("PHOTO {} small", &u[..35]), format!("PHOTO {} small", u.replace('-', "_")), "PHOTO ' or 1=1 -- small".to_string(), String::new()] {
            assert_eq!(parse_photo_req(bad.as_bytes()), None, "{bad}");
        }
        let d: serde_json::Value = serde_json::from_str(&photo_data(u, "big", Some(r#"{"none":true}"#), "")).unwrap(); assert_eq!(d["photo"]["none"], true); assert_eq!(d["owner"], u);
        let d: serde_json::Value = serde_json::from_str(&photo_data(u, "small", None, "slow_down")).unwrap(); assert!(d["photo"].is_null()); assert_eq!(d["why"], "slow_down");
    }
    /// REAL loopback over QUIC: the Bridge stream runs on the first stream, pictures are asked on a SECOND stream of the same session; every answer is a signed frame with a rising seq.
    #[tokio::test]
    async fn photos_come_as_signed_frames_on_a_second_stream_of_the_same_session() {
        let Some((port, cert)) = start(fake(None)).await else { return };
        let tok = "c".repeat(64);
        let cl = client(&cert);
        let conn = cl.connect(format!("https://localhost:{port}{PATH}")).await.unwrap();
        let (mut s, mut r) = conn.open_bi().await.unwrap().await.unwrap();
        s.write_all(hello(&tok, &"11".repeat(16), signed::now_secs()).as_bytes()).await.unwrap();
        let mut b = [0u8; 4096]; let k = tokio::time::timeout(Duration::from_secs(5), r.read(&mut b)).await.unwrap().unwrap().unwrap(); assert!(k > 0, "the bridge stream answers first");
        let (mut ps, mut pr) = conn.open_bi().await.unwrap().await.unwrap();
        let (a, n, z) = ("0a1b2c3d-0000-4000-8000-00000000abcd", "11111111-0000-4000-8000-00000000abcd", "00000000-0000-4000-8000-00000000abcd");
        ps.write_all(format!("{}PHOTO {a} small\nPHOTO {n} big\nPHOTO {z} small\n", hello(&tok, &"22".repeat(16), signed::now_secs())).as_bytes()).await.unwrap();
        let mut out = Vec::new(); let end = tokio::time::Instant::now() + Duration::from_secs(5);
        while out.iter().filter(|c| **c == b'\n').count() < 3 { match tokio::time::timeout_at(end, pr.read(&mut b)).await { Ok(Ok(Some(k))) => out.extend_from_slice(&b[..k]), _ => break } }
        let text = String::from_utf8(out).unwrap(); let lines: Vec<&str> = text.lines().collect();
        assert_eq!(lines.len(), 3, "{text}");
        for (i, l) in lines.iter().enumerate() {
            let bj = verify_line(l).expect("every photo frame carries the Desk signature over the path /wt/bridge/photo");
            assert_eq!(bj["track"], "photo"); assert_eq!(bj["seq"], (i + 1) as u64);
        }
        let d = |i: usize| -> serde_json::Value { let e: serde_json::Value = serde_json::from_str(lines[i]).unwrap(); serde_json::from_str::<serde_json::Value>(e["body"].as_str().unwrap()).unwrap()["data"].clone() };
        assert_eq!(d(0)["owner"], a); assert_eq!(d(0)["size"], "small"); assert_eq!(d(0)["photo"]["ok"], true); assert_eq!(d(0)["photo"]["owner"], a);
        assert_eq!(d(1)["photo"]["none"], true);
        assert!(d(2)["photo"].is_null()); assert_eq!(d(2)["why"], "not_allowed");
        // a bad line ends the stream with ERR 400 and no frame
        let (mut bs, mut br) = conn.open_bi().await.unwrap().await.unwrap();
        bs.write_all(format!("{}PHOTO x y\n", hello(&tok, &"33".repeat(16), signed::now_secs())).as_bytes()).await.unwrap();
        let k = tokio::time::timeout(Duration::from_secs(5), br.read(&mut b)).await.unwrap().unwrap().unwrap_or(0); assert_eq!(&b[..k], b"ERR 400\n");
        // a replayed hello and a hello without a valid MAC never get a picture
        let (mut rs, mut rr) = conn.open_bi().await.unwrap().await.unwrap();
        rs.write_all(format!("{}PHOTO {a} small\n", hello(&tok, &"22".repeat(16), signed::now_secs())).as_bytes()).await.unwrap();
        let k = tokio::time::timeout(Duration::from_secs(5), rr.read(&mut b)).await.unwrap().unwrap().unwrap_or(0); assert!(b[..k].starts_with(b"ERR 401"), "{:?}", String::from_utf8_lossy(&b[..k]));
        // a signed-out session ends with ERR 401
        let dead = format!("dead{}", "c".repeat(60));
        let (mut ds, mut dr) = conn.open_bi().await.unwrap().await.unwrap();
        ds.write_all(format!("{}PHOTO {a} small\n", hello(&dead, &"44".repeat(16), signed::now_secs())).as_bytes()).await.unwrap();
        let k = tokio::time::timeout(Duration::from_secs(5), dr.read(&mut b)).await.unwrap().unwrap().unwrap_or(0); assert_eq!(&b[..k], b"ERR 401\n");
    }
}
