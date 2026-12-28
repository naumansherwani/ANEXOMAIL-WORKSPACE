// ANEXOMAIL ADMIN DESK, R3a0 (21 Nov 2026): its own process on loopback 127.0.0.1:4400 (Caddy proxies the Hub name to it).
// Tech: Rust, Tokio, axum. Stage 2 (SNI front + HTTP/3, AES-256-GCM, X25519MLKEM768) comes later; until then NO TLS promise is made by this process.
// Honest by design: the login door answers 503 "not connected" until R3a2 (SQL E201 + ARGON2ID) exists. Nothing here is a mock.
use axum::{
    Router,
    extract::Request,
    http::{HeaderValue, StatusCode, header},
    middleware::{self, Next},
    response::{IntoResponse, Response},
    routing::{get, post},
};
use tower_http::services::{ServeDir, ServeFile};

mod passkey;
mod vault;
mod audit;
mod ledger_cp;
mod auth;
mod door;
mod http_sig;
mod h3;
mod probes;
mod bridge; mod bridge_door; mod bridge_lease;
mod dbsc;
mod lookup;
mod packages;
mod runbooks;
mod bind_exception; mod ident_proposal;
mod case_correction; mod case_company; mod mailguard;
mod lmtp; mod registry; mod tenant_cp; mod consent; mod consent_cp; mod resolve_cp;
mod escalations;
mod hub_settings;
mod photo;
mod name_log;   // BL-29CC1-D5C part 3f (AD75): the hybrid head signer of the name history + the as-of and inclusion doors
mod bridge_screen;
mod bridge_refused;   // BL-29CC1-D5C U10 (AD71): the Refused crossings screen doors, read only except Mark seen, never a call to Executive Command
mod bridge_reliability;   // BL-29CC1-D5C U11 (AD76): the Reliability tab door, read only, HTTP/3 only, closed shapes, never a call to Executive Command
mod bridge_peers;   // BL-29CC1-D5C U11 peer screen (AD80): the sending program of every arrival line, read only, HTTP/3 only, closed shapes, never a call to Executive Command
mod bridge_setup;   // BL-29CC1-D5C U12 Bridge Setup Wizard (AD81): owner only behind the vault lock, three doors under /desk/v1/vault/setup/ (HMAC-SHA-512), the Hub only answers, the receipt is signed by Ed25519 AND ML-DSA-65
mod level;   // BL-29CC1-EXECWORD: the staff hierarchy doors (AD60), Tokio timeout + join + watch + semaphore
mod pressure;
mod security;
mod vault_gate;
mod staff;
mod customers;
mod deliverability;
mod deck;   // awam K11.3.C (28 Dec 2026): the 23 customer doors that ran on the old Bun server
mod keycopy;   // awam K11.1 LV-13 (26 Dec 2026): the attachment key copy card of the Security Vault, counts and states only
mod movein;   // Hub M5 (BL-HUB-MOVEIN, 21 Dec 2026): Managed Move-In card, counts only
mod mailposture;
mod ledger;
mod reports;
mod sign;
mod wt;
mod signed;
mod wkd; mod pq;

mod key_transfer;   // BL-R3A0-MIGRATE MIG-4: the one-time key transfer to the new Hub name (AD61)
mod hostcfg;   // BL-R3A0-MIGRATE MIG-1: the ONE place for the Hub host name (DESK_HOST, checked, default = today)
const BIND: &str = "127.0.0.1:4400";
const DIST: &str = "/opt/anexomail-desk/dist-desk";

// A wrong Host never reaches a page: 404, and one line in the journal (the ledger line arrives with R3a2).
async fn host_gate(req: Request, next: Next) -> Response {
    let ok = req
        .headers()
        .get(header::HOST)
        .and_then(|h| h.to_str().ok())
        .map(|h| h.split(':').next().unwrap_or("").eq_ignore_ascii_case(hostcfg::host()) || wkd::host_ok(h, req.uri().path(), &wkd::mail_domain()))   // B12: ONLY the public key-directory path is open for the mail domain
        .unwrap_or(false);
    // MIG-2: the legacy name (only when DESK_LEGACY_HOST is set) answers ONLY a 308 to the same path on the served name.
    if let Some(to) = req.headers().get(header::HOST).and_then(|h| h.to_str().ok()).and_then(|h| hostcfg::legacy_target(h, req.uri().path_and_query().map(|p| p.as_str()).unwrap_or("/"), hostcfg::legacy(), hostcfg::host())) {
        return (StatusCode::PERMANENT_REDIRECT, [(header::LOCATION, to), (header::CACHE_CONTROL, "no-store".to_string())]).into_response();
    }
    if !ok {
        eprintln!("desk: wrong host refused: {:?}", req.headers().get(header::HOST));
        return StatusCode::NOT_FOUND.into_response();
    }
    next.run(req).await
}

/// MIG-1: the Desk CSP (content-security-policy); the only host-dependent part is the WebTransport port on the same name (hostcfg).
fn desk_csp() -> String {
    format!("default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self' https://{}:4400; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; require-trusted-types-for 'script'", hostcfg::host())
}

// Desk headers: CSP self-only + Trusted Types, COOP/CORP, HSTS, no sniffing, no referrer, no framing.
async fn desk_headers(req: Request, next: Next) -> Response {
    let mut res = next.run(req).await;
    let h = res.headers_mut();
    let set = |h: &mut axum::http::HeaderMap, k: &'static str, v: &'static str| {
        h.insert(header::HeaderName::from_static(k), HeaderValue::from_static(v));
    };
    if let Ok(v) = HeaderValue::from_str(&desk_csp()) { h.insert(header::CONTENT_SECURITY_POLICY, v); }   // MIG-1: same CSP, host from the one place
    set(h, "cross-origin-opener-policy", "same-origin");
    set(h, "cross-origin-resource-policy", "same-origin");
    set(h, "strict-transport-security", "max-age=63072000; includeSubDomains");
    set(h, "x-content-type-options", "nosniff");
    set(h, "referrer-policy", "no-referrer");
    set(h, "x-frame-options", "DENY");
    set(h, "cache-control", "no-store");
    res
}

async fn health() -> impl IntoResponse {
    (StatusCode::OK, [(header::CONTENT_TYPE, "application/json")], r#"{"desk":"up","login":"not-connected"}"#)
}

#[tokio::main]
async fn main() {
    // `anexomail-desk h3check <ip:port> <host> <cert.pem>`: the proof client (PQ + AES-256 only) for his server
    let a: Vec<String> = std::env::args().collect();
    // `anexomail-desk hashpw`: reads ONE password line from stdin (typed on his server by desk-owner.sh), prints only the ARGON2ID hash. Never prints or logs the password.
    if a.get(1).map(String::as_str) == Some("hashpw") {
        let mut l = String::new();
        std::io::stdin().read_line(&mut l).ok();
        match auth::hash_password(l.trim_end_matches(['\n', '\r'])) { Ok(h) => { println!("{h}"); return; } Err(e) => { eprintln!("hashpw: {e}"); std::process::exit(3); } }
    }
    if a.get(1).map(String::as_str) == Some("version") && a.len() == 2 { println!("{}", lookup::version_line()); return; }
    if a.get(1).map(String::as_str) == Some("lookup-selftest") && a.len() == 3 {
        match lookup::selftest(&a[2]).await { Ok(o) => { println!("{o}"); return; } Err(e) => { println!("LOOKUP SELFTEST FAIL: {e}"); std::process::exit(4); } }
    }
    if a.get(1).map(String::as_str) == Some("tenant-selftest") && a.len() == 2 {
        match tenant_cp::selftest().await { Ok(o) => { println!("{o}"); return; } Err(e) => { println!("TENANT SELFTEST FAIL: {e}"); std::process::exit(4); } }
    }
    if a.get(1).map(String::as_str) == Some("resolve-selftest") && a.len() == 2 {
        match resolve_cp::selftest().await { Ok(o) => { println!("{o}"); return; } Err(e) => { println!("RESOLVE SELFTEST FAIL: {e}"); std::process::exit(4); } }
    }
    if a.get(1).map(String::as_str) == Some("key-add") && a.len() == 7 { std::process::exit(wkd::cmd_add(&a[2..]).await); }
    if a.get(1).map(String::as_str) == Some("key-head") && a.len() == 2 { std::process::exit(wkd::cmd_head().await); }
    if a.get(1).map(String::as_str) == Some("audit-export") && a.len() == 3 { std::process::exit(audit::cmd_export(&a[2]).await); }
    if a.get(1).map(String::as_str) == Some("name-log-sign") && a.len() == 2 { std::process::exit(name_log::cmd_sign().await); }
    if a.get(1).map(String::as_str) == Some("name-log-selftest") && a.len() == 2 { std::process::exit(name_log::cmd_selftest()); }
    if a.get(1).map(String::as_str) == Some("ledger-export") && a.len() >= 3 { std::process::exit(ledger_cp::cmd_export(&a[2..]).await); }
    if a.get(1).map(String::as_str) == Some("ledger-verify") && (a.len() == 3 || a.len() == 4) { std::process::exit(ledger_cp::cmd_verify(&a[2], a.get(3).map(String::as_str))); }
    if a.get(1).map(String::as_str) == Some("audit-verify") && (a.len() == 3 || a.len() == 4) { std::process::exit(audit::cmd_verify(&a[2], a.get(3).map(String::as_str))); }
    if a.get(1).map(String::as_str) == Some("h3check") && a.len() == 5 {
        let cert = std::fs::read(&a[4]).expect("cert file");
        match h3::selfcheck(a[2].parse().expect("ip:port"), &a[3], &cert).await { Ok(o) => { println!("H3CHECK OK: {o} (handshake = TLS 1.3, AES-256-GCM, X25519MLKEM768: the client offered nothing else)"); return; } Err(e) => { println!("H3CHECK FAIL: {e}"); std::process::exit(1); } }
    }
    tokio::spawn(door::warm());
    tokio::spawn(door::listen_plans());
    tokio::spawn(bind_exception::expiry_worker());
    tokio::spawn(key_transfer::observe_at_start());   // BL-R3A0-MIGRATE MIG-11: the database learns the served name and the redirect-only old name (AD61, a row only on a change)
    tokio::spawn(hub_settings::tick_worker());     // BL-29CC1-D5C 3e: the server clock lands due Apply-later changes and reverts safety timers that ran out
    tokio::spawn(level::integrity_worker());        // BL-29CC1-EXECWORD: recompute the hierarchy record every 5 minutes; a broken record stops every level change
    tokio::spawn(consent_cp::outbox_worker());      // Z4b-3: push the requested consents to the Control Plane and apply the verified answers (needs the Control Plane configured; else it idles)
    let index = format!("{DIST}/desk.html");
    let files = ServeDir::new(DIST).fallback(ServeFile::new(index));
    signed::init(); pq::init();
    probes::spawn_all();   // after the key is loaded, so the first signer probe is a real one
    // R3d (Rule 52): every door below `sealed` answers ONLY as a Desk-signed envelope; calls after sign-in must carry the request MAC (signed.rs).
    let sealed = Router::new()
        .route("/desk/v1/auth/login", post(door::login))
        .route("/desk/v1/auth/me", get(door::me))
        .route("/desk/v1/auth/logout", post(door::logout))
        .route("/desk/v1/sig/ping", get(signed::ping))
        .route("/desk/v1/dbsc/status", get(dbsc::status))
        .route("/desk/v1/bridge/summary", get(bridge::summary))
        .route("/desk/v1/bridge/services", get(bridge::services))
        .route("/desk/v1/bridge/alerts", get(bridge::alerts))
        .route("/desk/v1/bridge/alerts/act", post(bridge::alert_act))
        .route("/desk/v1/audit/lookup-health", get(bridge::lookup_health))
        .route("/desk/v1/audit/lookup-verify", get(bridge::lookup_verify))
        .route("/desk/v1/audit/lookup-seal", post(bridge::lookup_seal))
        .route("/desk/v1/audit/lookup-proof/{id}", get(bridge::lookup_proof))
        .route("/desk/v1/customer/lookup", post(lookup::lookup))
        .route("/desk/v1/packages", get(packages::list))
        .route("/desk/v1/packages/{id}", get(packages::one))
        .route("/desk/v1/runbooks", get(runbooks::list))
        .route("/desk/v1/runbooks/tick", post(runbooks::tick))
        .route("/desk/v1/runbooks/ticks", post(runbooks::ticks))
        .route("/desk/v1/runbooks/mark", post(runbooks::mark))
        .route("/desk/v1/consent/request", post(consent::request))
        .route("/desk/v1/consent/board", post(consent::board))
        .route("/desk/v1/consent/open", post(consent::open))
        .route("/desk/v1/vault/challenge", post(vault::challenge))
        .route("/desk/v1/vault/passkey-register", post(vault::register))
        .route("/desk/v1/vault/touch", post(vault::touch))
        .route("/desk/v1/vault/state", post(vault::state))
        .route("/desk/v1/vault/put", post(vault::put))
        .route("/desk/v1/vault/open", post(vault::open))
        .route("/desk/v1/vault/publish", post(vault::publish))
        .route("/desk/v1/vault/renew", post(vault::renew)).route("/desk/v1/vault/renew/status", post(vault::renew_status)).route("/desk/v1/vault/renew/history", post(vault::renew_history))   // BL-R3A0-MIGRATE MIG-4d part 2 (AD63): a new vault on the new address
        .route("/desk/v1/bridge/lease/open", post(bridge_lease::open))   // BL-29CC1-D4: owner opens the bridge window (touch, 15/60/480/1440 min)
        .route("/desk/v1/bridge/lease/close", post(bridge_lease::close))
        .route("/desk/v1/bridge/lease/panic", post(bridge_lease::panic))
        .route("/desk/v1/bridge/lease/status", post(bridge_lease::status))
        .route("/desk/v1/bridge/avail", post(bridge_screen::avail)).route("/desk/v1/bridge/check", post(bridge_screen::check)).route("/desk/v1/bridge/badge", post(bridge_screen::badge))   // BL-29CC1-D5b (AD58): window bar, Check records, sidebar badge
        .route("/desk/v1/level/me", post(level::me)).route("/desk/v1/level/overview", post(level::overview))   // BL-29CC1-EXECWORD (AD60): own level and the matrix, any active staff, read only
        .route("/desk/v1/level/roster", post(level::roster)).route("/desk/v1/level/review", post(level::review)).route("/desk/v1/level/root", post(level::root)).route("/desk/v1/level/proof", post(level::proof))   // chairman only, open vault
        .route("/desk/v1/level/set", post(level::set))   // chairman only, open vault, ONE fresh hardware touch
        .route("/desk/v1/bridge/refused", post(bridge_refused::screen)).route("/desk/v1/bridge/refused/seen", post(bridge_refused::seen)).route("/desk/v1/bridge/refused/proof", post(bridge_refused::proof)).route("/desk/v1/bridge/refused/check", post(bridge_refused::check)).route("/desk/v1/bridge/reliability", post(bridge_reliability::reliability)).route("/desk/v1/bridge/peers", post(bridge_peers::peers)).route("/desk/v1/bridge/peers/check", post(bridge_peers::check))   // BL-29CC1-D5C U10 (AD71): any active staff, HTTP/3 only, closed shapes
        .route("/desk/v1/bridge/screen", post(bridge_screen::screen))   // BL-29CC1-D5: the Bridge screen read door (any active staff, read only, HTTP/3 only)
        .route("/desk/v1/vault/setup/state", post(bridge_setup::state)).route("/desk/v1/vault/setup/start", post(bridge_setup::start)).route("/desk/v1/vault/setup/check", post(bridge_setup::check))   // BL-29CC1-D5C U12 Bridge Setup Wizard (AD81)
        .route("/desk/v1/vault/deck", post(deck::door))   // K11.3.C: owner only, behind the vault lock (HMAC-SHA-512 by path); a dangerous change needs one fresh hardware touch
        .route("/desk/v1/vault/keycopy", post(keycopy::read))   // LV-13: owner only, behind the vault lock (HMAC-SHA-512 by path)
        .route("/desk/v1/vault/lock/status", post(vault_gate::status))
        .route("/desk/v1/vault/lock/pq-register", post(vault_gate::pq_register))
        .route("/desk/v1/vault/unlock", post(vault_gate::unlock))
        .route("/desk/v1/vault/lock/lock", post(vault_gate::lock))
        .route("/desk/v1/vault/lock/keep", post(vault_gate::keep))
        .route("/desk/v1/vault/lock/policy", post(vault_gate::policy))
        .route("/desk/v1/vault/transfer/start", post(key_transfer::start))      // BL-R3A0-MIGRATE MIG-4 (AD61)
        .route("/desk/v1/vault/transfer/enrol", post(key_transfer::enrol))
        .route("/desk/v1/vault/transfer/cancel", post(key_transfer::cancel))
        .route("/desk/v1/vault/transfer/status", post(key_transfer::status))
        .route("/desk/v1/bind/propose", post(bind_exception::propose))
        .route("/desk/v1/bind/decide", post(bind_exception::decide))
        .route("/desk/v1/bind/withdraw", post(bind_exception::withdraw))
        .route("/desk/v1/bind/pending", post(bind_exception::pending))
        .route("/desk/v1/registry/countries", post(registry::countries))
        .route("/desk/v1/registry/pick", post(registry::pick))
        .route("/desk/v1/registry/check", post(registry::check))
        .route("/desk/v1/registry/lookup", post(registry::lookup))
        .route("/desk/v1/registry/history", post(registry::history))
        .route("/desk/v1/identifier/propose", post(ident_proposal::propose))
        .route("/desk/v1/identifier/end", post(ident_proposal::end))
        .route("/desk/v1/identifier/decide", post(ident_proposal::decide))
        .route("/desk/v1/identifier/withdraw", post(ident_proposal::withdraw))
        .route("/desk/v1/identifier/pending", post(ident_proposal::pending))
        .route("/desk/v1/case/correction/propose", post(case_correction::propose))
        .route("/desk/v1/case/correction/decide", post(case_correction::decide))
        .route("/desk/v1/case/correction/withdraw", post(case_correction::withdraw))
        .route("/desk/v1/case/correction/pending", post(case_correction::pending))
        .route("/desk/v1/case/correction/history", post(case_correction::history))
        .route("/desk/v1/case/company", post(case_company::company))
        .route("/desk/v1/case/mailguard", post(mailguard::read))
        .route("/desk/v1/escalations", post(escalations::create))
        .route("/desk/v1/escalations/list", post(escalations::list))
        .route("/desk/v1/escalations/page", post(escalations::page))
        .route("/desk/v1/escalations/page2", post(escalations::page2))
        .route("/desk/v1/escalations/facets", post(escalations::facets))
        .route("/desk/v1/escalations/detail", post(escalations::detail))
        .route("/desk/v1/escalations/case", post(escalations::case))
        .route("/desk/v1/settings/put", post(hub_settings::put))
        .route("/desk/v1/settings/pull", post(hub_settings::pull))
        .route("/desk/v1/settings/schedule", post(hub_settings::schedule))
        .route("/desk/v1/settings/list", post(hub_settings::list))
        .route("/desk/v1/settings/act", post(hub_settings::act))
        .route("/desk/v1/photo/put", post(photo::put))
        .route("/desk/v1/photo/remove", post(photo::remove))
        .route("/desk/v1/photo/get", post(photo::get))
        .route("/desk/v1/photo/meta", post(photo::meta))
        .route("/desk/v1/photo/asof", post(name_log::asof))
        .route("/desk/v1/photo/inclusion", post(name_log::inclusion))
        .route("/desk/v1/queues/pressure", post(pressure::queues))
        .route("/desk/v1/queues/risk", post(pressure::risk))
        .route("/desk/v1/security/health", post(security::health))
        .route("/desk/v1/staff/board", post(staff::board))
        .route("/desk/v1/customers/census", post(customers::census))
        .route("/desk/v1/deliverability/board", post(deliverability::board))
        .route("/desk/v1/movein/board", post(movein::board))
        .route("/desk/v1/reports/summary", post(reports::summary))
        .route("/desk/v1/ledger/board", post(ledger::board))
        .route("/desk/v1/mailposture/board", post(mailposture::board))
        .route("/desk/v1/keys/state", post(wkd::state))
        .route("/desk/v1/keys/inclusion", post(wkd::inclusion))
        .route("/desk/v1/keys/consistency", post(wkd::consistency))
        .layer(middleware::from_fn(signed::guard));
    let app = Router::new()
        .route("/desk/v1/health", get(health))
        .route("/desk/v1/key", get(signed::key))
        .route("/desk/v1/bridge/glance", post(bridge_door::glance))
        .route("/desk/v1/bridge/escalate", post(bridge_door::escalate))   // BL-29CC1-D3: a founder escalation becomes a case (same hybrid door, HTTP/3 only)   // BL-29CC1-D2: the Founder-to-Desk bridge door (hybrid RFC 9421, HTTP/3 only, OFF until the owner switches it on)
        .route("/.well-known/openpgpkey/{*rest}", get(wkd::serve))   // B12: public Web Key Directory (GET and HEAD), answers only what the key log holds
        // R3a2-dbsc: the BROWSER calls these itself (no kernel MAC possible), protected by the signed challenge + device key; 404 while DESK_DBSC is off
        .route("/desk/v1/dbsc/start", post(dbsc::start))
        .route("/desk/v1/dbsc/refresh", post(dbsc::refresh))
        .merge(sealed)
        .fallback_service(files)
        .layer(middleware::from_fn(desk_headers))
        .layer(middleware::from_fn(host_gate));
    // R3a0-s2: the Desk's OWN HTTP/3 (QUIC, TLS 1.3 AES-256-GCM, X25519MLKEM768 first). Off unless DESK_H3_ADDR is set (its UDP port comes only from his fresh ss).
    let mut app = app;
    match h3::from_env() {
        None => eprintln!("desk: HTTP/3 is OFF (DESK_H3_ADDR not set)"),
        Some(Err(e)) => { eprintln!("desk: HTTP/3 REFUSED to start: {e}"); std::process::exit(2); }
        Some(Ok((addr, tls))) => {
            let port = addr.port();
            let qc = h3::quic_config(tls).expect("desk h3 quic config");
            let ep = quinn::Endpoint::server(qc, addr).expect("bind desk udp");
            eprintln!("desk: HTTP/3 listening on udp {addr} (TLS 1.3, AES-256-GCM only, X25519MLKEM768 first)");
            let alt = HeaderValue::from_str(&h3::alt_svc_value(port)).expect("alt-svc");
            app = app.layer(middleware::from_fn(move |req: Request, next: Next| { let alt = alt.clone(); async move { let mut r = next.run(req).await; r.headers_mut().insert(header::HeaderName::from_static("alt-svc"), alt); r } }));
            let fetch: wt::Fetch = std::sync::Arc::new(|t: String, track: &'static str| Box::pin(async move { bridge::track(&t, track).await }));
            tokio::spawn(h3::serve(ep, app.clone(), hostcfg::host().to_string(), Some(std::sync::Arc::new(wt::Cfg { host: hostcfg::host().to_string(), fetch, photo: Some(std::sync::Arc::new(|t: String, of: String, size: &'static str| Box::pin(async move { photo::wt_get(&t, &of, size).await }))) }))));
        }
    }
    lmtp::start_from_env().await;   // B11-M: the inbound mail door, off unless DESK_LMTP_SOCK is set
    let listener = tokio::net::TcpListener::bind(BIND).await.expect("bind 127.0.0.1:4400");
    eprintln!("desk: listening on {BIND} (loopback only)");
    axum::serve(listener, app).await.expect("serve");
}

#[cfg(test)]
mod mig1_tests {
    use super::*;
    #[test] fn mig1_csp_is_byte_for_byte_the_line_while_unset() {
        if std::env::var("DESK_HOST").is_ok() { return; }
        assert_eq!(desk_csp(), "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; connect-src 'self' https://commandcenteros.anexomail.com:4400; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; require-trusted-types-for 'script'");
    }
}
