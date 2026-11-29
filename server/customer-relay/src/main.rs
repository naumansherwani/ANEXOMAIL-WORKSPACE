// ANEXOMAIL customer relay (B13 Z4c-4, step 2: glue). Own binary, loopback only, TCP behind Caddy. `--print-pub` prints the public key (hex) of its signing seed so the installer can give it to the Control Plane.
// Config (env, from a root-only file): RELAY_LISTEN (127.0.0.1:port), RELAY_SEED_FILE, SUPABASE4_URL, SUPABASE4_SERVICE_ROLE_KEY, APP_URL, CP_ADDR (default 127.0.0.1:4410), CP_CERT (path to the Control Plane certificate), CP_SNI (default controlplane.internal). Anything missing: exits, nothing listens.
mod relay_core; mod assertion; mod glue;
// The awam passkey core is std-only and pure; it is included READ-ONLY by path (never copied, never edited).
#[path = "../../rust/passkey_core.rs"] #[allow(dead_code)] mod pc;
// TEST ONLY: the REAL Control Plane verifier files, so a test proves an envelope built here is accepted once by the exact code that guards the door.
#[cfg(test)] #[path = "../../../control-plane/src/verify.rs"] #[allow(dead_code)] mod verify;
#[cfg(test)] #[path = "../../../control-plane/src/consent.rs"] #[allow(dead_code)] mod consent;
#[cfg(test)] #[path = "../../../control-plane/src/census.rs"] #[allow(dead_code)] mod census;
#[cfg(test)] #[path = "../../../control-plane/src/customer.rs"] #[allow(dead_code)] mod customer;
use std::sync::Arc;

fn env(k: &str) -> String { std::env::var(k).unwrap_or_default() }
fn key_from_seed() -> Result<ed25519_dalek::SigningKey, String> {
    let p = env("RELAY_SEED_FILE"); let h = std::fs::read_to_string(&p).map_err(|_| "seed file unreadable".to_string())?; let h = h.trim();
    if h.len() != 64 || !h.bytes().all(|b| b.is_ascii_hexdigit()) { return Err("seed must be 64 hex characters".into()); }
    let mut s = [0u8; 32]; for i in 0..32 { s[i] = u8::from_str_radix(&h[2 * i..2 * i + 2], 16).map_err(|_| "seed".to_string())?; } Ok(ed25519_dalek::SigningKey::from_bytes(&s))
}
#[tokio::main]
async fn main() {
    let key = match key_from_seed() { Ok(k) => k, Err(e) => { eprintln!("customer relay: {e}"); std::process::exit(2) } };
    if std::env::args().any(|a| a == "--print-pub") { println!("{}", key.verifying_key().to_bytes().iter().map(|b| format!("{b:02x}")).collect::<String>()); return; }
    let _ = rustls::crypto::ring::default_provider().install_default();
    let (sb_url, sb_key) = (env("SUPABASE4_URL").trim_end_matches('/').to_string(), env("SUPABASE4_SERVICE_ROLE_KEY"));
    if sb_url.is_empty() || sb_key.is_empty() { eprintln!("customer relay: SUPABASE4_* missing, nothing listens"); std::process::exit(2); }
    let listen: std::net::SocketAddr = match env("RELAY_LISTEN").parse() { Ok(a) => a, Err(_) => { eprintln!("customer relay: RELAY_LISTEN missing"); std::process::exit(2) } };
    if !listen.ip().is_loopback() { eprintln!("customer relay: RELAY_LISTEN must be a loopback address"); std::process::exit(2); }
    let cp_addr: std::net::SocketAddr = env("CP_ADDR").parse().unwrap_or("127.0.0.1:4410".parse().unwrap());
    let cert = match std::fs::read(env("CP_CERT")) { Ok(c) if !c.is_empty() => c, _ => { eprintln!("customer relay: Control Plane certificate unreadable"); std::process::exit(2) } };
    let app_url = { let v = env("APP_URL"); if v.is_empty() { "https://anexomail.com".to_string() } else { v } };
    let sni = { let v = env("CP_SNI"); if v.is_empty() { "controlplane.internal".to_string() } else { v } };
    let app = Arc::new(glue::App::new(glue::Cfg { sb_url, sb_key, app_url, cp_addr, cp_sni: sni, cp_cert_pem: cert }, key));
    let l = match tokio::net::TcpListener::bind(listen).await { Ok(l) => l, Err(e) => { eprintln!("customer relay: cannot bind ({e})"); std::process::exit(3) } };
    eprintln!("customer relay: listening on {listen} (loopback), door {cp_addr}");
    if let Err(e) = axum::serve(l, glue::router(app)).await { eprintln!("customer relay: stopped ({e})"); std::process::exit(4); }
}
