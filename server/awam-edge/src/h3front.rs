//! P6 Road B / K5b (11 Dec 2026, founder order: "B: the independent awam front, web search, advance technology, it comes to Business Max and then every other awam package").
//! The awam edge's OWN HTTP/3 (QUIC) front. Awam lane, own copy of the quinn + h3 pattern (read as a pattern from the founder and Hub lanes, nothing imported, gate AWAM NO-MIX).
//! Technology: Rust, quinn 0.11 + h3 0.0.8 on the SAME rustls (ring) stack as the TCP terminator: TLS 1.3 only, ONE cipher suite (AES-256-GCM-SHA384), the hybrid post-quantum
//! group X25519MLKEM768 first, ALPN `h3` only, the certificate picked by SNI from the SAME hot-reloaded directory (HostCerts), NO 0-RTT and NO session tickets (a replayed early
//! request is impossible), QUIC Retry when many handshakes are in flight (anti-amplification, RFC 9000 s8.1), bounded windows and stream counts, no datagrams, no WebTransport,
//! no extended CONNECT. QUIC's Initial packets are always protected with AES-128-GCM keys derived from public values (RFC 9001 s5.2): only those use the AES-128 suite (`with_initial`),
//! every session key is AES-256.
//! Every request is RE-ORIGINATED to Caddy exactly like the TCP road does: an inner TLS 1.3 connection to 127.0.0.1:18443 with the SAME SNI, a PROXY v1 line first (the real client address
//! of the QUIC peer), then an HTTP/1.1 request built from the HTTP/3 request: hop-by-hop and spoofable forwarding headers removed, :authority must equal the SNI of the handshake (else 421),
//! content-length checked, bodies streamed both ways with back-pressure and idle timeouts. The answer goes back as HTTP/3 with its own Alt-Svc.
//! DEFAULT OFF: no socket exists unless AWAM_EDGE_H3_ADDR is set. The UDP port is chosen only from a fresh `ss` list and his word (port red line); how a browser learns of it is a separate decision.
use std::collections::HashMap;
use std::io;
use std::net::{IpAddr, SocketAddr};
use std::pin::Pin;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::task::{Context, Poll};
use std::time::Duration;

use bytes::{Buf, Bytes};
use http::{header, HeaderMap, HeaderName, HeaderValue, Method, Request, Response, StatusCode};
use http_body_util::{combinators::BoxBody, BodyExt, Empty};
use hyper_util::rt::TokioIo;
use rustls::crypto::ring as rp;
use rustls::pki_types::ServerName;
use rustls::ServerConfig;
use tokio::io::AsyncWriteExt;
use tokio::net::TcpStream;
use tokio::sync::Semaphore;
use tokio_rustls::TlsConnector;

use crate::{proxy_v1, provider, HostCerts, TunnelCfg, AES256};

/// Handshakes in flight right now, and the number above which an unvalidated address must prove itself with a Retry.
static HANDSHAKES: AtomicUsize = AtomicUsize::new(0);
pub const RETRY_ABOVE: usize = 32;
const HANDSHAKE_WAIT: Duration = Duration::from_secs(10);
const HEADER_WAIT: Duration = Duration::from_secs(10);
const UP_CONNECT: Duration = Duration::from_secs(5);
const UP_TLS: Duration = Duration::from_secs(10);
const RESP_HEAD_WAIT: Duration = Duration::from_secs(120);
const REQ_IDLE: Duration = Duration::from_secs(60);
const RESP_IDLE: Duration = Duration::from_secs(300);
pub const BODY_MAX_DEFAULT: u64 = 2 * 1024 * 1024 * 1024;
const FIELD_SECTION_MAX: u64 = 16 * 1024;
/// One request may not live longer than an hour in total (idle limits already cut every stall; this cuts a trickle that never stops).
const REQ_TOTAL: Duration = Duration::from_secs(3600);
/// Upstream connections kept warm per QUIC connection (idle, body-less GET/OPTIONS only), and how long one may sit idle.
const POOL_MAX: usize = 8;
const POOL_IDLE: Duration = Duration::from_secs(30);
pub const PER_IP_DEFAULT: usize = 256;

/// The Alt-Svc value that tells a browser "the same host speaks h3 on this UDP port". One day (not a year): a wrong port heals itself the next day.
pub fn alt_svc_value(port: u16) -> String { format!("h3=\":{port}\"; ma=86400") }

/// Pure policy: a validated address never needs a Retry; an unvalidated one only when the server is busy with handshakes (flood).
pub fn need_retry(validated: bool, in_flight: usize) -> bool { !validated && in_flight >= RETRY_ABOVE }

/// Host part of an authority: lower case, port and one trailing dot removed ("A.test:443" -> "a.test").
pub fn authority_host(a: &str) -> String {
    let a = a.trim();
    let h = if a.starts_with('[') { a.split(']').next().map(|x| format!("{x}]")).unwrap_or_default() } else {
        match a.rsplit_once(':') { Some((h, p)) if !p.is_empty() && p.bytes().all(|b| b.is_ascii_digit()) => h.to_string(), _ => a.to_string() }
    };
    h.trim_end_matches('.').to_ascii_lowercase()
}

/// Methods the front carries. CONNECT (and anything unusual) is refused: no tunnels, no WebSocket-style upgrades.
pub fn method_allowed(m: &Method) -> bool { matches!(m.as_str(), "GET" | "HEAD" | "POST" | "PUT" | "PATCH" | "DELETE" | "OPTIONS") }

const HOP_REQ: [&str; 12] = ["connection", "keep-alive", "proxy-connection", "transfer-encoding", "upgrade", "te", "expect", "proxy-authorization",
    "x-forwarded-for", "x-forwarded-host", "x-forwarded-proto", "x-real-ip"];
/// Request headers for Caddy: connection-specific ones go (RFC 9114 s4.2), and so does everything a client could use to lie about its address (the PROXY line carries the real one).
pub fn clean_request_headers(h: &HeaderMap) -> HeaderMap {
    let mut o = HeaderMap::new();
    for (k, v) in h { let n = k.as_str(); if HOP_REQ.contains(&n) || n == "forwarded" || n == "host" || n.starts_with(':') { continue; } o.append(k.clone(), v.clone()); }
    o
}

const HOP_RESP: [&str; 8] = ["connection", "keep-alive", "proxy-connection", "transfer-encoding", "upgrade", "te", "proxy-authenticate", "alt-svc"];
/// Response headers for HTTP/3: no connection-specific headers (RFC 9114 s4.2), and the upstream Alt-Svc (Caddy's own port) is replaced by ours.
pub fn clean_response_headers(h: &HeaderMap, alt_port: u16) -> HeaderMap {
    let mut o = HeaderMap::new();
    for (k, v) in h { if !HOP_RESP.contains(&k.as_str()) { o.append(k.clone(), v.clone()); } }
    if let Ok(v) = HeaderValue::from_str(&alt_svc_value(alt_port)) { o.insert(HeaderName::from_static("alt-svc"), v); }
    o
}

/// content-length: absent = None; several values must all be equal and plain digits (request smuggling guard); anything else = Err.
pub fn content_length(h: &HeaderMap) -> Result<Option<u64>, ()> {
    let mut seen: Option<u64> = None;
    for v in h.get_all(header::CONTENT_LENGTH) {
        let s = v.to_str().map_err(|_| ())?.trim();
        if s.is_empty() || !s.bytes().all(|b| b.is_ascii_digit()) { return Err(()); }
        let n: u64 = s.parse().map_err(|_| ())?;
        if let Some(p) = seen { if p != n { return Err(()); } }
        seen = Some(n);
    }
    Ok(seen)
}

/// Does the request carry a body at all? (A GET without a length gets no body and no chunked framing.)
pub fn has_body(m: &Method, cl: Option<u64>) -> bool { match cl { Some(0) => false, Some(_) => true, None => matches!(m.as_str(), "POST" | "PUT" | "PATCH") } }

type UpBody = BoxBody<Bytes, io::Error>;
type Sender = hyper::client::conn::http1::SendRequest<UpBody>;
fn empty_body() -> UpBody { Empty::<Bytes>::new().map_err(|e| match e {}).boxed() }

/// Idle upstream (Caddy) connections of ONE QUIC connection. Each was opened with the PROXY line of this connection's peer address, so it is only ever reused for the same peer
/// (QUIC migration changes the peer: then the pooled connections are dropped, never reused with a stale address).
#[derive(Default)]
struct Pool { idle: Mutex<Vec<(SocketAddr, std::time::Instant, Sender)>> }
impl Pool {
    async fn take(&self, peer: SocketAddr) -> Option<Sender> {
        loop {
            let c = self.idle.lock().ok()?.pop();
            let (p, at, mut s) = c?;
            if p != peer || at.elapsed() > POOL_IDLE { continue; }
            if matches!(tokio::time::timeout(Duration::from_millis(100), s.ready()).await, Ok(Ok(()))) { return Some(s); }
        }
    }
    fn put(&self, peer: SocketAddr, s: Sender) {
        if s.is_closed() { return; }
        if let Ok(mut g) = self.idle.lock() {
            g.retain(|(_, at, _)| at.elapsed() <= POOL_IDLE);
            if g.len() >= POOL_MAX { g.remove(0); }
            g.push((peer, std::time::Instant::now(), s));
        }
    }
}

/// Connections per client IP: one address cannot hold every slot. The guard gives its slot back when dropped.
pub struct IpGuard { map: Arc<Mutex<HashMap<IpAddr, usize>>>, ip: IpAddr }
impl Drop for IpGuard { fn drop(&mut self) { if let Ok(mut m) = self.map.lock() { match m.get_mut(&self.ip) { Some(n) if *n > 1 => *n -= 1, _ => { m.remove(&self.ip); } } } } }
pub fn ip_take(map: &Arc<Mutex<HashMap<IpAddr, usize>>>, ip: IpAddr, max: usize) -> Option<IpGuard> {
    let mut m = map.lock().ok()?;
    let n = m.entry(ip).or_insert(0);
    if *n >= max { return None; }
    *n += 1;
    Some(IpGuard { map: map.clone(), ip })
}

/// A request body fed by the HTTP/3 stream through a small bounded channel: back-pressure instead of memory.
struct ChanBody { rx: tokio::sync::mpsc::Receiver<Result<Bytes, io::Error>> }
impl http_body::Body for ChanBody {
    type Data = Bytes;
    type Error = io::Error;
    fn poll_frame(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<Option<Result<http_body::Frame<Bytes>, io::Error>>> {
        self.rx.poll_recv(cx).map(|o| o.map(|r| r.map(http_body::Frame::data)))
    }
}

/// QUIC server configuration: the TCP terminator's rules (TLS 1.3, AES-256-GCM only, hybrid group first, certificate by SNI) with ALPN h3, no 0-RTT, no tickets, bounded windows.
pub fn quic_config(certs: Arc<HostCerts>, max_conn: usize) -> Result<quinn::ServerConfig, String> {
    let mut c = ServerConfig::builder_with_provider(provider(vec![AES256]))
        .with_protocol_versions(&[&rustls::version::TLS13]).map_err(|e| e.to_string())?
        .with_no_client_auth()
        .with_cert_resolver(certs);
    c.alpn_protocols = vec![b"h3".to_vec()];
    c.max_early_data_size = 0; // QUIC allows 0 or u32::MAX; 0 = no 0-RTT, a replayed early request cannot exist
    c.send_tls13_tickets = 0;
    c.session_storage = Arc::new(rustls::server::NoServerSessionStorage {});
    let initial = rp::cipher_suite::TLS13_AES_128_GCM_SHA256.tls13().and_then(|s| s.quic_suite()).ok_or("no QUIC initial suite")?;
    let q = quinn::crypto::rustls::QuicServerConfig::with_initial(Arc::new(c), initial).map_err(|e| e.to_string())?;
    let mut sc = quinn::ServerConfig::with_crypto(Arc::new(q));
    let mut t = quinn::TransportConfig::default();
    t.max_idle_timeout(Some(Duration::from_secs(30).try_into().map_err(|_| "idle timeout")?));
    t.max_concurrent_bidi_streams(100u32.into());
    t.max_concurrent_uni_streams(16u32.into());
    t.datagram_receive_buffer_size(None);
    t.stream_receive_window(quinn::VarInt::from_u32(8 * 1024 * 1024));
    t.receive_window(quinn::VarInt::from_u32(64 * 1024 * 1024));
    t.send_window(64 * 1024 * 1024);
    sc.transport_config(Arc::new(t));
    sc.migration(true);
    sc.max_incoming(max_conn.clamp(16, 65_536));
    Ok(sc)
}

pub struct H3Cfg { pub alt_port: u16, pub body_max: u64, pub max_conn: usize, pub max_req: usize, pub per_ip: usize }
pub struct H3Setup { pub addr: SocketAddr, pub cfg: H3Cfg }

/// AWAM_EDGE_H3_ADDR (UDP listen address; unset = OFF, the default) [+ AWAM_EDGE_H3_ALTSVC_PORT default the bound port, AWAM_EDGE_H3_BODY_MAX default 2 GiB,
/// AWAM_EDGE_H3_MAX_CONN default `max`, AWAM_EDGE_H3_MAX_REQ default 4096, AWAM_EDGE_H3_PER_IP default 256 connections per client address]. Err = set but wrong (the caller logs it and keeps the TCP road).
pub fn from_env(max: usize) -> Option<Result<H3Setup, String>> {
    let a = std::env::var("AWAM_EDGE_H3_ADDR").ok().filter(|a| !a.trim().is_empty())?;
    Some((|| {
        let addr: SocketAddr = a.trim().parse().map_err(|_| "AWAM_EDGE_H3_ADDR must be ip:port".to_string())?;
        let num = |k: &str| std::env::var(k).ok().and_then(|v| v.trim().parse::<u64>().ok());
        let alt_port = match std::env::var("AWAM_EDGE_H3_ALTSVC_PORT").ok().filter(|v| !v.trim().is_empty()) {
            Some(v) => v.trim().parse::<u16>().map_err(|_| "AWAM_EDGE_H3_ALTSVC_PORT must be a port".to_string())?,
            None => addr.port(),
        };
        Ok(H3Setup { addr, cfg: H3Cfg { alt_port, body_max: num("AWAM_EDGE_H3_BODY_MAX").unwrap_or(BODY_MAX_DEFAULT), max_conn: num("AWAM_EDGE_H3_MAX_CONN").map(|n| n as usize).unwrap_or(max).max(1), max_req: num("AWAM_EDGE_H3_MAX_REQ").map(|n| n as usize).unwrap_or(4096).max(1), per_ip: num("AWAM_EDGE_H3_PER_IP").map(|n| n as usize).unwrap_or(PER_IP_DEFAULT).max(1) } })
    })())
}

pub fn start(s: &H3Setup, certs: Arc<HostCerts>) -> Result<quinn::Endpoint, String> {
    quinn::Endpoint::server(quic_config(certs, s.cfg.max_conn)?, s.addr).map_err(|e| format!("bind udp {}: {e}", s.addr))
}

struct Ctx { t: Arc<TunnelCfg>, alt_port: u16, body_max: u64, reqs: Arc<Semaphore>, ips: Arc<Mutex<HashMap<IpAddr, usize>>>, per_ip: usize }

/// Accept loop. Retry for unvalidated addresses under load, at most `max_conn` connections, 10 s to finish a handshake, every request on its own task.
pub async fn serve(ep: quinn::Endpoint, t: Arc<TunnelCfg>, cfg: H3Cfg) {
    let conns = Arc::new(Semaphore::new(cfg.max_conn));
    let cx = Arc::new(Ctx { t, alt_port: cfg.alt_port, body_max: cfg.body_max, reqs: Arc::new(Semaphore::new(cfg.max_req)), ips: Arc::new(Mutex::new(HashMap::new())), per_ip: cfg.per_ip });
    while let Some(incoming) = ep.accept().await {
        if need_retry(incoming.remote_address_validated(), HANDSHAKES.load(Ordering::Relaxed)) { let _ = incoming.retry(); continue; }
        let Ok(permit) = conns.clone().try_acquire_owned() else { incoming.refuse(); continue };
        let Some(ipg) = ip_take(&cx.ips, crate::canon(incoming.remote_address()).ip(), cx.per_ip) else { incoming.refuse(); continue };
        let cx = cx.clone();
        HANDSHAKES.fetch_add(1, Ordering::Relaxed);
        tokio::spawn(async move {
            let (_permit, _ipg) = (permit, ipg);
            let hs = tokio::time::timeout(HANDSHAKE_WAIT, async { incoming.await }).await;
            HANDSHAKES.fetch_sub(1, Ordering::Relaxed);
            let Ok(Ok(conn)) = hs else { return };
            let sni = conn.handshake_data().and_then(|d| d.downcast::<quinn::crypto::rustls::HandshakeData>().ok()).and_then(|h| h.server_name.clone()).map(|s| s.to_ascii_lowercase());
            let Some(sni) = sni else { conn.close(0u32.into(), b"no server name"); return };
            let (qc, pool) = (conn.clone(), Arc::new(Pool::default()));
            let mut b = h3::server::builder();
            b.max_field_section_size(FIELD_SECTION_MAX);
            let Ok(mut h3c) = b.build::<_, Bytes>(h3_quinn::Connection::new(conn)).await else { return };
            loop {
                let Ok(Some(resolver)) = h3c.accept().await else { break };
                let (cx, sni, qc, pool) = (cx.clone(), sni.clone(), qc.clone(), pool.clone());
                tokio::spawn(async move {
                    let Ok(Ok((req, stream))) = tokio::time::timeout(HEADER_WAIT, resolver.resolve_request()).await else { return };
                    let _ = tokio::time::timeout(REQ_TOTAL, handle(req, stream, cx, sni, qc, pool)).await;
                });
            }
        });
    }
}

async fn reply<S: h3::quic::SendStream<Bytes>>(s: &mut h3::server::RequestStream<S, Bytes>, code: StatusCode, msg: &'static str, alt_port: u16) {
    let r = Response::builder().status(code).header(header::CACHE_CONTROL, "no-store").header(header::CONTENT_TYPE, "text/plain; charset=utf-8")
        .header("alt-svc", alt_svc_value(alt_port)).body(()).unwrap();
    if s.send_response(r).await.is_ok() { let _ = s.send_data(Bytes::from_static(msg.as_bytes())).await; let _ = s.finish().await; }
}

/// One re-originated upstream connection: TCP to Caddy, the PROXY v1 line (the real QUIC peer), inner TLS 1.3 with the handshake's SNI, ALPN http/1.1, then hyper's HTTP/1.1 client.
async fn upstream(cx: &Ctx, sni: &str, client: SocketAddr) -> Result<hyper::client::conn::http1::SendRequest<UpBody>, &'static str> {
    let name = ServerName::try_from(sni.to_string()).map_err(|_| "bad server name")?;
    let mut up = tokio::time::timeout(UP_CONNECT, TcpStream::connect(cx.t.upstream)).await.map_err(|_| "upstream connect timeout")?.map_err(|_| "upstream refused")?;
    let _ = up.set_nodelay(true);
    let line = proxy_v1(client, up.peer_addr().map_err(|_| "upstream address")?);
    up.write_all(line.as_bytes()).await.map_err(|_| "upstream write")?;
    let tls = tokio::time::timeout(UP_TLS, TlsConnector::from(cx.t.inner_for(Some(b"http/1.1")).clone()).connect(name, up)).await.map_err(|_| "upstream tls timeout")?.map_err(|_| "upstream tls")?;
    if tls.get_ref().1.alpn_protocol() != Some(&b"http/1.1"[..]) { return Err("upstream alpn"); }
    let (sender, conn) = hyper::client::conn::http1::handshake(TokioIo::new(tls)).await.map_err(|_| "upstream http")?;
    tokio::spawn(async move { let _ = conn.await; });
    Ok(sender)
}

async fn pump(mut recv: h3::server::RequestStream<h3_quinn::RecvStream, Bytes>, tx: tokio::sync::mpsc::Sender<Result<Bytes, io::Error>>, max: u64) {
    let mut total: u64 = 0;
    loop {
        match tokio::time::timeout(REQ_IDLE, recv.recv_data()).await {
            Ok(Ok(Some(mut b))) => {
                let n = b.remaining() as u64;
                total = total.saturating_add(n);
                if total > max { let _ = tx.send(Err(io::Error::new(io::ErrorKind::Other, "request body too large"))).await; return; }
                if tx.send(Ok(b.copy_to_bytes(n as usize))).await.is_err() { return; }
            }
            Ok(Ok(None)) => return, // end of the request body: dropping the sender ends the upstream body
            Ok(Err(_)) => { let _ = tx.send(Err(io::Error::new(io::ErrorKind::ConnectionReset, "request stream broke"))).await; return; }
            Err(_) => { let _ = tx.send(Err(io::Error::new(io::ErrorKind::TimedOut, "request body idle"))).await; return; }
        }
    }
}

async fn handle(req: Request<()>, stream: h3::server::RequestStream<h3_quinn::BidiStream<Bytes>, Bytes>, cx: Arc<Ctx>, sni: String, qc: quinn::Connection, pool: Arc<Pool>) {
    // the address is read per request: after a QUIC migration (path-validated by quinn) Caddy gets the NEW real address
    let peer = crate::canon(qc.remote_address());
    let (mut send, recv) = stream.split();
    let ap = cx.alt_port;
    let Ok(_slot) = cx.reqs.clone().try_acquire_owned() else { reply(&mut send, StatusCode::SERVICE_UNAVAILABLE, "Busy. Try again.", ap).await; return };
    if !method_allowed(req.method()) { reply(&mut send, StatusCode::METHOD_NOT_ALLOWED, "Method not allowed.", ap).await; return; }
    let authority = req.uri().authority().map(|a| a.as_str().to_string()).or_else(|| req.headers().get(header::HOST).and_then(|v| v.to_str().ok()).map(String::from));
    let Some(authority) = authority.filter(|a| authority_host(a) == sni) else { reply(&mut send, StatusCode::MISDIRECTED_REQUEST, "Wrong host for this connection.", ap).await; return };
    let Ok(cl) = content_length(req.headers()) else { reply(&mut send, StatusCode::BAD_REQUEST, "Bad content length.", ap).await; return };
    if cl.map(|n| n > cx.body_max).unwrap_or(false) { reply(&mut send, StatusCode::PAYLOAD_TOO_LARGE, "Too large.", ap).await; return; }
    let target = req.uri().path_and_query().map(|p| p.as_str().to_string()).unwrap_or_else(|| "/".into());
    let target = if target.starts_with('/') || target == "*" { target } else { format!("/{target}") };

    // body-less GET / HEAD / OPTIONS may reuse a warm upstream connection of this QUIC connection; everything else gets its own and closes it
    let reuse_ok = !has_body(req.method(), cl) && matches!(req.method().as_str(), "GET" | "HEAD" | "OPTIONS");
    let mut headers = clean_request_headers(req.headers());
    if let Ok(v) = HeaderValue::from_str(&authority) { headers.insert(header::HOST, v); }
    if !reuse_ok { headers.insert(header::CONNECTION, HeaderValue::from_static("close")); }
    let mk = |body: UpBody| -> Option<Request<UpBody>> {
        let mut r = Request::builder().method(req.method().clone()).uri(target.clone()).version(http::Version::HTTP_11).body(body).ok()?;
        *r.headers_mut() = headers.clone();
        Some(r)
    };
    let mut reused = false;
    let pooled = if reuse_ok { pool.take(peer).await } else { None };
    let mut sender = match pooled {
        Some(s) => { reused = true; s }
        None => match upstream(&cx, &sni, peer).await { Ok(s) => s, Err(_) => { reply(&mut send, StatusCode::BAD_GATEWAY, "Bad gateway.", ap).await; return } },
    };
    let body: UpBody = if has_body(req.method(), cl) {
        let (tx, rx) = tokio::sync::mpsc::channel(4);
        tokio::spawn(pump(recv, tx, cx.body_max));
        ChanBody { rx }.boxed()
    } else { empty_body() };
    let Some(up_req) = mk(body) else { reply(&mut send, StatusCode::BAD_REQUEST, "Bad request.", ap).await; return };
    let mut res = tokio::time::timeout(RESP_HEAD_WAIT, sender.send_request(up_req)).await;
    if reused && matches!(res, Ok(Err(_))) {
        // Caddy closed the warm connection meanwhile: ONE fresh try (safe: a body-less GET / HEAD / OPTIONS)
        match upstream(&cx, &sni, peer).await {
            Ok(s) => { sender = s; match mk(empty_body()) { Some(r) => res = tokio::time::timeout(RESP_HEAD_WAIT, sender.send_request(r)).await, None => { reply(&mut send, StatusCode::BAD_REQUEST, "Bad request.", ap).await; return } } }
            Err(_) => { reply(&mut send, StatusCode::BAD_GATEWAY, "Bad gateway.", ap).await; return }
        }
    }
    let resp = match res {
        Ok(Ok(r)) => r,
        Ok(Err(_)) => { reply(&mut send, StatusCode::BAD_GATEWAY, "Bad gateway.", ap).await; return }
        Err(_) => { reply(&mut send, StatusCode::GATEWAY_TIMEOUT, "Gateway timeout.", ap).await; return }
    };
    let (parts, mut rbody) = resp.into_parts();
    if parts.status.is_informational() { reply(&mut send, StatusCode::BAD_GATEWAY, "Bad gateway.", ap).await; return; }
    let mut head = Response::builder().status(parts.status).body(()).unwrap();
    *head.headers_mut() = clean_response_headers(&parts.headers, ap);
    if send.send_response(head).await.is_err() { return; }
    if req.method() == Method::HEAD { let _ = send.finish().await; return; }
    let upstream_closes = parts.headers.get_all(header::CONNECTION).iter().any(|v| v.to_str().map(|s| s.to_ascii_lowercase().contains("close")).unwrap_or(true));
    loop {
        match tokio::time::timeout(RESP_IDLE, rbody.frame()).await {
            Ok(Some(Ok(frame))) => match frame.into_data() {
                Ok(data) => { if send.send_data(data).await.is_err() { return; } }
                Err(frame) => { if let Ok(t) = frame.into_trailers() { let _ = send.send_trailers(t).await; } }
            },
            Ok(None) => break,
            _ => { send.stop_stream(h3::error::Code::H3_INTERNAL_ERROR); return; } // upstream broke or went silent after the head was sent: reset, never a truncated "success"
        }
    }
    // the answer reached its clean end: a warm connection goes back to the pool (before the stream finishes, so the next request of this connection finds it)
    if reuse_ok && !upstream_closes { pool.put(peer, sender); }
    let _ = send.finish().await;
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{now_unix, TunnelCfg};
    use rustls::pki_types::{pem::PemObject, CertificateDer};
    use rustls::{ClientConfig, RootCertStore, SupportedCipherSuite};
    use std::path::{Path, PathBuf};
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    use tokio::net::TcpListener;
    use tokio_rustls::TlsAcceptor;

    fn mkcert(dir: &Path, host: &str, days: &str) -> bool {
        let (k, c) = (dir.join(format!("{host}.key")), dir.join(format!("{host}.crt")));
        std::process::Command::new("openssl").args(["req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1", "-nodes", "-days", days, "-subj", &format!("/CN={host}"),
            "-addext", &format!("subjectAltName=DNS:{host}"), "-addext", "basicConstraints=critical,CA:FALSE", "-keyout", k.to_str().unwrap(), "-out", c.to_str().unwrap()])
            .output().map(|o| o.status.success()).unwrap_or(false)
    }
    fn tmp(tag: &str) -> PathBuf { let d = std::env::temp_dir().join(format!("awam-h3-{tag}-{}-{:?}", std::process::id(), std::thread::current().id())); let _ = std::fs::remove_dir_all(&d); std::fs::create_dir_all(&d).unwrap(); d }
    fn der(dir: &Path, host: &str) -> CertificateDer<'static> { CertificateDer::pem_slice_iter(&std::fs::read(dir.join(format!("{host}.crt"))).unwrap()).next().unwrap().unwrap() }

    // ---- pure rules ----
    #[test]
    fn alt_svc_retry_authority_methods_and_lengths_follow_the_rules() {
        assert_eq!(alt_svc_value(4443), "h3=\":4443\"; ma=86400");
        assert!(!need_retry(true, 10_000), "a validated address never needs a Retry");
        assert!(!need_retry(false, RETRY_ABOVE - 1) && need_retry(false, RETRY_ABOVE), "an unvalidated address proves itself only under load");
        for (a, h) in [("A.test:443", "a.test"), ("a.test.", "a.test"), ("a.test", "a.test"), ("[::1]:443", "[::1]"), (" B.Test ", "b.test")] { assert_eq!(authority_host(a), h, "{a}"); }
        for m in ["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"] { assert!(method_allowed(&Method::from_bytes(m.as_bytes()).unwrap()), "{m}"); }
        for m in ["CONNECT", "TRACE", "PROPFIND"] { assert!(!method_allowed(&Method::from_bytes(m.as_bytes()).unwrap()), "{m}"); }
        let mut h = HeaderMap::new();
        assert_eq!(content_length(&h), Ok(None));
        h.append(header::CONTENT_LENGTH, "12".parse().unwrap()); h.append(header::CONTENT_LENGTH, "12".parse().unwrap());
        assert_eq!(content_length(&h), Ok(Some(12)));
        h.append(header::CONTENT_LENGTH, "13".parse().unwrap());
        assert!(content_length(&h).is_err(), "two different lengths are a smuggling attempt");
        for bad in ["-1", "1e3", "0x10", "", " ", "12 13"] { let mut h = HeaderMap::new(); h.insert(header::CONTENT_LENGTH, bad.parse().unwrap()); assert!(content_length(&h).is_err(), "{bad:?}"); }
        assert!(!has_body(&Method::GET, None) && !has_body(&Method::POST, Some(0)) && has_body(&Method::POST, None) && has_body(&Method::GET, Some(5)));
    }

    #[test]
    fn spoofable_and_connection_headers_never_cross_in_either_direction() {
        let mut h = HeaderMap::new();
        for (k, v) in [("x-forwarded-for", "1.2.3.4"), ("x-forwarded-host", "evil"), ("x-forwarded-proto", "http"), ("x-real-ip", "1.2.3.4"), ("forwarded", "for=1.2.3.4"),
            ("connection", "close"), ("keep-alive", "1"), ("proxy-connection", "x"), ("transfer-encoding", "chunked"), ("upgrade", "websocket"), ("te", "trailers"), ("expect", "100-continue"),
            ("proxy-authorization", "x"), ("host", "evil"), ("accept", "text/html"), ("cookie", "a=b"), ("content-length", "5")] { h.append(HeaderName::from_bytes(k.as_bytes()).unwrap(), v.parse().unwrap()); }
        let c = clean_request_headers(&h);
        let kept: Vec<&str> = c.keys().map(|k| k.as_str()).collect();
        assert_eq!({ let mut k = kept.clone(); k.sort(); k }, vec!["accept", "content-length", "cookie"], "{kept:?}");
        let mut r = HeaderMap::new();
        for (k, v) in [("alt-svc", "h3=\":18443\"; ma=1"), ("connection", "close"), ("transfer-encoding", "chunked"), ("keep-alive", "1"), ("content-type", "text/html"), ("set-cookie", "a=b"), ("set-cookie", "c=d")] { r.append(HeaderName::from_bytes(k.as_bytes()).unwrap(), v.parse().unwrap()); }
        let o = clean_response_headers(&r, 4443);
        assert_eq!(o.get("alt-svc").unwrap(), "h3=\":4443\"; ma=86400", "Caddy's own Alt-Svc must be replaced by ours");
        assert!(o.get("connection").is_none() && o.get("transfer-encoding").is_none() && o.get("keep-alive").is_none());
        assert_eq!(o.get_all("set-cookie").iter().count(), 2, "repeated headers survive");
        assert_eq!(o.get("content-type").unwrap(), "text/html");
    }

    #[test]
    fn the_listener_is_off_unless_the_address_is_set_and_a_wrong_value_is_reported() {
        // from_env reads the process environment: one test owns these variables
        std::env::remove_var("AWAM_EDGE_H3_ADDR");
        assert!(from_env(100).is_none(), "default must be OFF: no socket without AWAM_EDGE_H3_ADDR");
        std::env::set_var("AWAM_EDGE_H3_ADDR", "   ");
        assert!(from_env(100).is_none(), "blank = OFF");
        std::env::set_var("AWAM_EDGE_H3_ADDR", "not-an-address");
        assert!(matches!(from_env(100), Some(Err(_))));
        std::env::set_var("AWAM_EDGE_H3_ADDR", "127.0.0.1:4455");
        std::env::remove_var("AWAM_EDGE_H3_ALTSVC_PORT");
        let s = from_env(500).unwrap().unwrap();
        assert_eq!((s.addr.port(), s.cfg.alt_port, s.cfg.max_conn, s.cfg.body_max), (4455, 4455, 500, BODY_MAX_DEFAULT));
        std::env::set_var("AWAM_EDGE_H3_ALTSVC_PORT", "443");
        assert_eq!(from_env(500).unwrap().unwrap().cfg.alt_port, 443);
        std::env::set_var("AWAM_EDGE_H3_ALTSVC_PORT", "99999");
        assert!(matches!(from_env(500), Some(Err(_))));
        std::env::remove_var("AWAM_EDGE_H3_ADDR"); std::env::remove_var("AWAM_EDGE_H3_ALTSVC_PORT");
    }

    // ---- end to end over real QUIC ----
    /// A fake "Caddy": PROXY line, then TLS 1.3 (ALPN http/1.1 only), then one HTTP/1.1 request; the answer echoes the request head and the body length and carries Caddy's own Alt-Svc.
    async fn fake_caddy(dir: &Path) -> (SocketAddr, tokio::sync::mpsc::UnboundedReceiver<(String, String)>) {
        let l = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = l.local_addr().unwrap();
        let certs = Arc::new(HostCerts::default()); certs.reload(dir, now_unix()).unwrap();
        let mut sc = ServerConfig::builder_with_provider(Arc::new(rp::default_provider())).with_protocol_versions(&[&rustls::version::TLS13]).unwrap().with_no_client_auth().with_cert_resolver(certs);
        sc.alpn_protocols = vec![b"http/1.1".to_vec()];
        let acc = TlsAcceptor::from(Arc::new(sc));
        let (tx, rx) = tokio::sync::mpsc::unbounded_channel();
        tokio::spawn(async move { loop {
            let Ok((mut s, _)) = l.accept().await else { continue };
            let (acc, tx) = (acc.clone(), tx.clone());
            tokio::spawn(async move {
                let mut line = Vec::new(); let mut b = [0u8; 1];
                while !line.ends_with(b"\r\n") { if s.read_exact(&mut b).await.is_err() { return; } line.push(b[0]); if line.len() > 107 { return; } }
                let Ok(mut t) = acc.accept(s).await else { return };
                let mut buf: Vec<u8> = Vec::new(); let mut tmp = vec![0u8; 16384];
                let end = loop {
                    if let Some(p) = buf.windows(4).position(|w| w == b"\r\n\r\n") { break p; }
                    let n = t.read(&mut tmp).await.unwrap_or(0); if n == 0 { return; } buf.extend_from_slice(&tmp[..n]);
                };
                let head = String::from_utf8_lossy(&buf[..end]).into_owned();
                let cl: usize = head.lines().find_map(|l| l.to_ascii_lowercase().strip_prefix("content-length:").map(|v| v.trim().parse().unwrap_or(0))).unwrap_or(0);
                let mut got = buf.len() - end - 4;
                while got < cl { let n = t.read(&mut tmp).await.unwrap_or(0); if n == 0 { break; } got += n; }
                let _ = tx.send((String::from_utf8_lossy(&line).into_owned(), head.clone()));
                let body = format!("{head}\n--\nbodylen={got}");
                let resp = format!("HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nAlt-Svc: h3=\":18443\"; ma=2592000\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{body}", body.len());
                let _ = t.write_all(resp.as_bytes()).await; let _ = t.shutdown().await;
            });
        } });
        (addr, rx)
    }

    /// The front on a random UDP port, its upstream pointing at `upstream`.
    async fn front(dir: &Path, upstream: SocketAddr) -> SocketAddr {
        let certs = Arc::new(HostCerts::default()); certs.reload(dir, now_unix()).unwrap();
        let ep = quinn::Endpoint::server(quic_config(certs, 100).unwrap(), "127.0.0.1:0".parse().unwrap()).unwrap();
        let addr = ep.local_addr().unwrap();
        let t = Arc::new(TunnelCfg::new(upstream, false, 100, Some(der(dir, "a.test"))).unwrap());
        tokio::spawn(serve(ep, t, H3Cfg { alt_port: 4443, body_max: 1 << 30, max_conn: 100, max_req: 100, per_ip: 256 }));
        addr
    }

    fn qclient(suites: Vec<SupportedCipherSuite>, groups: Option<Vec<&'static dyn rustls::crypto::SupportedKxGroup>>, root: CertificateDer<'static>) -> quinn::ClientConfig {
        let mut roots = RootCertStore::empty(); roots.add(root).unwrap();
        let mut p = (*provider(suites)).clone(); if let Some(g) = groups { p.kx_groups = g; }
        let mut c = ClientConfig::builder_with_provider(Arc::new(p)).with_protocol_versions(&[&rustls::version::TLS13]).unwrap().with_root_certificates(roots).with_no_client_auth();
        c.alpn_protocols = vec![b"h3".to_vec()];
        let initial = rp::cipher_suite::TLS13_AES_128_GCM_SHA256.tls13().and_then(|s| s.quic_suite()).unwrap();
        quinn::ClientConfig::new(Arc::new(quinn::crypto::rustls::QuicClientConfig::with_initial(Arc::new(c), initial).unwrap()))
    }

    /// One HTTP/3 request. Err = the handshake or the transport failed.
    async fn ask(ep: &quinn::Endpoint, to: SocketAddr, sni: &str, cfg: quinn::ClientConfig, req: Request<()>, body: Option<Vec<u8>>) -> Result<(StatusCode, HeaderMap, String), String> {
        let conn = ep.connect_with(cfg, to, sni).map_err(|e| e.to_string())?.await.map_err(|e| e.to_string())?;
        let (mut driver, mut sr) = h3::client::new(h3_quinn::Connection::new(conn)).await.map_err(|e| e.to_string())?;
        tokio::spawn(async move { let _ = driver.wait_idle().await; });
        let mut s = sr.send_request(req).await.map_err(|e| e.to_string())?;
        if let Some(b) = body { for c in b.chunks(16384) { s.send_data(Bytes::copy_from_slice(c)).await.map_err(|e| e.to_string())?; } }
        s.finish().await.map_err(|e| e.to_string())?;
        let r = s.recv_response().await.map_err(|e| e.to_string())?;
        let mut out = Vec::new();
        while let Some(mut d) = s.recv_data().await.map_err(|e| e.to_string())? { while d.has_remaining() { let c = d.chunk(); out.extend_from_slice(c); let n = c.len(); d.advance(n); } }
        Ok((r.status(), r.headers().clone(), String::from_utf8_lossy(&out).into_owned()))
    }

    fn setup(tag: &str) -> Option<PathBuf> {
        let d = tmp(tag);
        if !mkcert(&d, "a.test", "2") || !mkcert(&d, "b.test", "2") { eprintln!("openssl missing: skipped"); return None; }
        Some(d)
    }
    const A256: fn() -> Vec<SupportedCipherSuite> = || vec![AES256];

    #[tokio::test]
    async fn http3_reaches_caddy_with_the_real_client_address_clean_headers_and_our_alt_svc() {
        let Some(d) = setup("get") else { return };
        let (up, mut seen) = fake_caddy(&d).await;
        let to = front(&d, up).await;
        let mut ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
        let cport = ep.local_addr().unwrap().port();
        ep.set_default_client_config(qclient(A256(), None, der(&d, "a.test")));
        let req = Request::builder().method("GET").uri("https://a.test/app?x=1").header("x-forwarded-for", "6.6.6.6").header("forwarded", "for=6.6.6.6").header("x-real-ip", "6.6.6.6").header("accept", "text/html").body(()).unwrap();
        let (st, h, body) = tokio::time::timeout(Duration::from_secs(30), ask(&ep, to, "a.test", qclient(A256(), None, der(&d, "a.test")), req, None)).await.expect("timeout").expect("h3 request");
        assert_eq!(st, StatusCode::OK);
        assert_eq!(h.get("alt-svc").unwrap(), "h3=\":4443\"; ma=86400", "the answer must carry OUR Alt-Svc, not Caddy's");
        let (proxy, head) = seen.recv().await.unwrap();
        assert!(proxy.starts_with(&format!("PROXY TCP4 127.0.0.1 127.0.0.1 {cport} ")), "Caddy must see the real QUIC peer, got {proxy:?}");
        let lower = head.to_ascii_lowercase();
        assert!(head.starts_with("GET /app?x=1 HTTP/1.1"), "{head}");
        assert!(lower.contains("host: a.test") && lower.contains("accept: text/html"), "{head}");
        assert!(!lower.contains("x-forwarded-for") && !lower.contains("6.6.6.6") && !lower.contains("x-real-ip") && !lower.contains("forwarded:"), "spoofed address headers crossed: {head}");
        assert!(body.contains("bodylen=0"), "{body}");
    }

    #[tokio::test]
    async fn a_large_post_body_streams_through_unchanged_in_size() {
        let Some(d) = setup("post") else { return };
        let (up, mut seen) = fake_caddy(&d).await;
        let to = front(&d, up).await;
        let ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
        let n = 300_000usize;
        let req = Request::builder().method("POST").uri("https://a.test/upload").header("content-length", n.to_string()).body(()).unwrap();
        let (st, _, body) = tokio::time::timeout(Duration::from_secs(30), ask(&ep, to, "a.test", qclient(A256(), None, der(&d, "a.test")), req, Some(vec![7u8; n]))).await.expect("timeout").expect("h3 request");
        assert_eq!(st, StatusCode::OK);
        assert!(body.contains(&format!("bodylen={n}")), "the body must arrive whole: {}", &body[body.len().saturating_sub(40)..]);
        assert!(seen.recv().await.unwrap().1.to_ascii_lowercase().contains(&format!("content-length: {n}")));
    }

    #[tokio::test]
    async fn only_aes256_is_accepted_the_post_quantum_group_works_and_an_unknown_name_gets_no_certificate() {
        let Some(d) = setup("tls") else { return };
        let (up, _seen) = fake_caddy(&d).await;
        let to = front(&d, up).await;
        let ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
        let get = || Request::builder().method("GET").uri("https://a.test/").body(()).unwrap();
        // AES-128 only: refused
        let a128 = qclient(vec![rp::cipher_suite::TLS13_AES_128_GCM_SHA256], None, der(&d, "a.test"));
        assert!(tokio::time::timeout(Duration::from_secs(20), ask(&ep, to, "a.test", a128, get(), None)).await.expect("timeout").is_err(), "an AES-128-only client was accepted");
        // the hybrid group on its own: accepted
        let pq = qclient(A256(), Some(vec![rustls_post_quantum::X25519MLKEM768]), der(&d, "a.test"));
        let (st, _, _) = tokio::time::timeout(Duration::from_secs(30), ask(&ep, to, "a.test", pq, get(), None)).await.expect("timeout").expect("post-quantum client");
        assert_eq!(st, StatusCode::OK);
        // a classic X25519-only client still connects (older browsers)
        let classic = qclient(A256(), Some(vec![rp::kx_group::X25519]), der(&d, "a.test"));
        assert!(tokio::time::timeout(Duration::from_secs(30), ask(&ep, to, "a.test", classic, get(), None)).await.expect("timeout").is_ok(), "an X25519-only client must still connect");
        // a name with no certificate: no handshake
        let req = Request::builder().method("GET").uri("https://evil.test/").body(()).unwrap();
        assert!(tokio::time::timeout(Duration::from_secs(20), ask(&ep, to, "evil.test", qclient(A256(), None, der(&d, "a.test")), req, None)).await.expect("timeout").is_err(), "an unknown host got a certificate");
    }

    #[tokio::test]
    async fn a_request_for_another_host_on_the_connection_is_421_and_a_dead_caddy_is_502() {
        let Some(d) = setup("rule") else { return };
        let (up, _seen) = fake_caddy(&d).await;
        let ok = front(&d, up).await;
        let ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
        // handshake for a.test, but :authority b.test (a real certificate of ours): coalescing across hosts is refused
        let req = Request::builder().method("GET").uri("https://b.test/").body(()).unwrap();
        let (st, _, _) = tokio::time::timeout(Duration::from_secs(30), ask(&ep, ok, "a.test", qclient(A256(), None, der(&d, "a.test")), req, None)).await.expect("timeout").expect("h3 request");
        assert_eq!(st, StatusCode::MISDIRECTED_REQUEST);
        // CONNECT is never carried
        let req = Request::builder().method("CONNECT").uri("https://a.test/").body(()).unwrap();
        if let Ok((st, _, _)) = tokio::time::timeout(Duration::from_secs(30), ask(&ep, ok, "a.test", qclient(A256(), None, der(&d, "a.test")), req, None)).await.expect("timeout") { assert_eq!(st, StatusCode::METHOD_NOT_ALLOWED); }
        // nothing listens upstream: 502, never a hang
        let dead = front(&d, "127.0.0.1:1".parse().unwrap()).await;
        let req = Request::builder().method("GET").uri("https://a.test/").body(()).unwrap();
        let (st, _, _) = tokio::time::timeout(Duration::from_secs(30), ask(&ep, dead, "a.test", qclient(A256(), None, der(&d, "a.test")), req, None)).await.expect("timeout").expect("h3 request");
        assert_eq!(st, StatusCode::BAD_GATEWAY);
    }

    #[test]
    fn one_client_address_cannot_hold_every_connection_slot() {
        let m = Arc::new(Mutex::new(HashMap::new()));
        let a: IpAddr = "203.0.113.5".parse().unwrap(); let b: IpAddr = "203.0.113.6".parse().unwrap();
        let g1 = ip_take(&m, a, 2).unwrap(); let _g2 = ip_take(&m, a, 2).unwrap();
        assert!(ip_take(&m, a, 2).is_none(), "the third connection of one address must be refused");
        assert!(ip_take(&m, b, 2).is_some(), "another address is not affected");
        drop(g1);
        assert!(ip_take(&m, a, 2).is_some(), "a closed connection gives its slot back");
        drop(_g2);
        let n = m.lock().unwrap().len();
        assert!(n <= 2, "finished addresses are removed from the map: {n}");
    }

    /// Like the fake Caddy above, but keep-alive: answers every request of one TLS connection; counts connections.
    async fn fake_caddy_ka(dir: &Path) -> (SocketAddr, Arc<std::sync::atomic::AtomicUsize>, Arc<std::sync::atomic::AtomicUsize>) {
        let l = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = l.local_addr().unwrap();
        let certs = Arc::new(HostCerts::default()); certs.reload(dir, now_unix()).unwrap();
        let mut sc = ServerConfig::builder_with_provider(Arc::new(rp::default_provider())).with_protocol_versions(&[&rustls::version::TLS13]).unwrap().with_no_client_auth().with_cert_resolver(certs);
        sc.alpn_protocols = vec![b"http/1.1".to_vec()];
        let acc = TlsAcceptor::from(Arc::new(sc));
        let (conns, reqs) = (Arc::new(std::sync::atomic::AtomicUsize::new(0)), Arc::new(std::sync::atomic::AtomicUsize::new(0)));
        let (c2, r2) = (conns.clone(), reqs.clone());
        tokio::spawn(async move { loop {
            let Ok((mut s, _)) = l.accept().await else { continue };
            let (acc, c2, r2) = (acc.clone(), c2.clone(), r2.clone());
            tokio::spawn(async move {
                let mut line = Vec::new(); let mut b = [0u8; 1];
                while !line.ends_with(b"\r\n") { if s.read_exact(&mut b).await.is_err() { return; } line.push(b[0]); if line.len() > 107 { return; } }
                let Ok(mut t) = acc.accept(s).await else { return };
                c2.fetch_add(1, Ordering::SeqCst);
                loop {
                    let mut buf: Vec<u8> = Vec::new(); let mut tmp = vec![0u8; 4096];
                    while !buf.windows(4).any(|w| w == b"\r\n\r\n") { let n = t.read(&mut tmp).await.unwrap_or(0); if n == 0 { return; } buf.extend_from_slice(&tmp[..n]); }
                    r2.fetch_add(1, Ordering::SeqCst);
                    let body = "ok";
                    let resp = format!("HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: {}\r\n\r\n{body}", body.len());
                    if t.write_all(resp.as_bytes()).await.is_err() { return; }
                }
            });
        } });
        (addr, conns, reqs)
    }

    /// Several requests, one after the other, on ONE HTTP/3 connection.
    async fn ask_many(ep: &quinn::Endpoint, to: SocketAddr, sni: &str, cfg: quinn::ClientConfig, n: usize) -> Result<Vec<StatusCode>, String> {
        let conn = ep.connect_with(cfg, to, sni).map_err(|e| e.to_string())?.await.map_err(|e| e.to_string())?;
        let (mut driver, mut sr) = h3::client::new(h3_quinn::Connection::new(conn)).await.map_err(|e| e.to_string())?;
        tokio::spawn(async move { let _ = driver.wait_idle().await; });
        let mut out = Vec::new();
        for i in 0..n {
            let req = Request::builder().method("GET").uri(format!("https://{sni}/r{i}")).body(()).unwrap();
            let mut s = sr.send_request(req).await.map_err(|e| e.to_string())?;
            s.finish().await.map_err(|e| e.to_string())?;
            let r = s.recv_response().await.map_err(|e| e.to_string())?;
            while let Some(_d) = s.recv_data().await.map_err(|e| e.to_string())? {}
            out.push(r.status());
        }
        Ok(out)
    }

    #[tokio::test]
    async fn a_warm_caddy_connection_is_reused_for_the_next_get_of_the_same_quic_connection() {
        let Some(d) = setup("pool") else { return };
        let (up, conns, reqs) = fake_caddy_ka(&d).await;
        let to = front(&d, up).await;
        let ep = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
        let r = tokio::time::timeout(Duration::from_secs(30), ask_many(&ep, to, "a.test", qclient(A256(), None, der(&d, "a.test")), 4)).await.expect("timeout").expect("h3 requests");
        assert_eq!(r, vec![StatusCode::OK; 4]);
        assert_eq!(reqs.load(Ordering::SeqCst), 4);
        assert_eq!(conns.load(Ordering::SeqCst), 1, "four GETs of one QUIC connection must share one warm upstream connection, not open four TLS handshakes");
        // a second QUIC connection (another client port = another PROXY address) never borrows it
        let ep2 = quinn::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
        let r = tokio::time::timeout(Duration::from_secs(30), ask_many(&ep2, to, "a.test", qclient(A256(), None, der(&d, "a.test")), 2)).await.expect("timeout").expect("h3 requests");
        assert_eq!(r.len(), 2);
        assert_eq!(conns.load(Ordering::SeqCst), 2, "another client connection needs its own upstream connection (its own PROXY line)");
    }
}
