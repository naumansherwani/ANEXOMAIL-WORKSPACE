// ============================================================================
// dnsauth_glue.rs — D2 "Authoritative-NS live check" ka I/O hissa (Rust PRIMARY; founder HAAN 20 Oct 2026, Domains list #1).
//
//   mail.domains.verify  {domain_id}  -> {ok, ready, checks, domain} + {source, zone, nameservers, public} + {proof} (15 Dec 2026, SQL E243)
//   mail.domains.lookup  {domain_id}  -> {ns, mx, txt, provider} of a domain of the caller's company, asked through the server's OWN resolver (step 2 help);
//                         provider = SQL E247 (his DNS provider list, 16 Dec 2026): only verdict match names one, else by hand
//   mail.domains.proofs  {domain_id}  -> the last proof lines of that domain (SQL E243)
//
// How a check runs: (1) the zone and its nameservers are found through the server's OWN resolver (/etc/resolv.conf); (2) every record is asked
// DIRECTLY from the domain's own nameservers (RD=0, no cache): the moment the DNS host publishes, the tick is green; (3) the "is it spreading"
// view also comes from our own resolver. NO outside DNS service is asked anywhere (his vendor law). If the nameservers cannot be reached
// (firewall, NS down), the resolver view decides, and the ledger says so (source resolver).
// RULE 52 (E243): every check becomes a line of the company's own chain (SHA-256 AND SHA-512 over the DNS evidence), the new head (RFC 9162
// Merkle root) is signed with Ed25519 AND ML-DSA-65 (ansign_glue::sign_statement), and the whole answer travels the signed mail. road, where
// the browser's Rust WASM kernel checks both signatures, the HMAC-SHA256 and the HMAC-SHA512 seal before a tick is shown.
// UDP + EDNS0 (4096); jawab kata (TC) => wohi sawal TCP par. Har sawal 2.5s, sab nameservers ek saath (Tokio join).
// Child module of the crate root: uses `mail_identity`, `mail_can_manage`, `forbidden`, `dns_records`, `sb_rpc`, `MAIL_HOST`, `ok`, `err`,
// `ansign_glue::sign_statement`. Crates: tokio net + std + sha2 (already in the engine).
// ============================================================================

use crate::dnsauth_core::{self as dc, Reply};
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::net::{Ipv4Addr, SocketAddr};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpStream, UdpSocket};

type Resp = axum::response::Response;

const STEP: Duration = Duration::from_millis(2500);
const MAX_NS: usize = 4;

pub fn owns(proc: &str) -> bool {
    proc == "mail.domains.verify"
        || proc == "mail.domains.lookup"
        || proc == "mail.domains.proofs"
        // 15 Dec 2026 (E243, found live): the Rust installer never replaces the LIVE main.rs (it only patches module hooks), so the
        // mailbox-owner code written in the repo main.rs never reached the server (the live page answered procedure_not_in_rust).
        // These two doors therefore live HERE, in a module the installer copies, and are taken before the old mail dispatch.
        || proc == "mail.addresses.create"
        || proc == "mail.addresses.setOwner"
}

/// The body of org_address_create (E15 + E243 owner rule) for one request (pure, tested): a mailbox with no owner given gets the
/// person who makes it as owner; shared and alias addresses keep the old behaviour (no owner unless one is given).
pub(crate) fn address_create_body(org: &str, me: &str, input: &Value) -> Value {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let kind = if g("kind").is_empty() { "mailbox".to_string() } else { g("kind") };
    let mut body = json!({ "_org": org, "_domain_id": g("domain_id"), "_local": g("local_part"), "_kind": kind });
    if !g("owner_user_id").is_empty() {
        body["_owner"] = json!(g("owner_user_id"));
    } else if kind == "mailbox" {
        body["_owner"] = json!(me);
    }
    if !g("alias_target").is_empty() {
        body["_alias_target"] = json!(g("alias_target"));
    }
    body
}

/// The body of org_address_owner_set243 (pure, tested): default owner = the manager who presses the button.
pub(crate) fn owner_set_body(org: &str, me: &str, input: &Value) -> Value {
    let g = |k: &str| input.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let owner = if g("owner_user_id").is_empty() { me.to_string() } else { g("owner_user_id") };
    json!({ "p_org": org, "p_address": g("address_id"), "p_owner": owner, "p_actor": me })
}

/// The server's OWN resolver (/etc/resolv.conf: Hetzner / systemd-resolved), never an outside DNS company (his vendor law; 15 Dec 2026, E243).
/// Used only to find the zone and its nameservers and for the "is it spreading" view; the decision comes from the domain's own nameservers.
/// `DNSAUTH_RESOLVERS="127.0.0.1:5353"` replaces the list in tests.
fn resolvers() -> Vec<SocketAddr> {
    let env = std::env::var("DNSAUTH_RESOLVERS").unwrap_or_default();
    let list: Vec<SocketAddr> = env.split(',').filter_map(|s| s.trim().parse().ok()).collect();
    if !list.is_empty() {
        return list;
    }
    own_resolvers(&std::fs::read_to_string("/etc/resolv.conf").unwrap_or_default())
}

/// The `nameserver` lines of a resolv.conf text (pure, tested).
fn own_resolvers(text: &str) -> Vec<SocketAddr> {
    text.lines()
        .filter_map(|l| l.trim().strip_prefix("nameserver").map(|x| x.trim().to_string()))
        .filter_map(|ip| ip.parse::<std::net::IpAddr>().ok().map(|a| SocketAddr::new(a, 53)))
        .collect()
}

/// Test mein authoritative server ka port badalna (asli duniya mein hamesha 53).
fn ns_port() -> u16 {
    std::env::var("DNSAUTH_NS_PORT").ok().and_then(|p| p.parse().ok()).unwrap_or(53)
}

fn qid() -> u16 {
    let n = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(7);
    (n ^ (n >> 16)) as u16
}

async fn tcp_query(server: SocketAddr, pkt: &[u8], id: u16) -> Option<Reply> {
    let fut = async {
        let mut s = TcpStream::connect(server).await.ok()?;
        let mut framed = Vec::with_capacity(pkt.len() + 2);
        framed.extend_from_slice(&(pkt.len() as u16).to_be_bytes());
        framed.extend_from_slice(pkt);
        s.write_all(&framed).await.ok()?;
        let mut len = [0u8; 2];
        s.read_exact(&mut len).await.ok()?;
        let n = u16::from_be_bytes(len) as usize;
        let mut buf = vec![0u8; n];
        s.read_exact(&mut buf).await.ok()?;
        dc::parse_reply(&buf).filter(|r| r.id == id)
    };
    tokio::time::timeout(STEP, fut).await.ok().flatten()
}

/// Ek sawal ek server se. UDP, kata ho to TCP.
async fn query(server: SocketAddr, name: &str, qtype: u16, recurse: bool) -> Option<Reply> {
    let id = qid();
    let pkt = dc::build_query(id, name, qtype, recurse);
    let udp = async {
        let sock = UdpSocket::bind(("0.0.0.0", 0)).await.ok()?;
        sock.send_to(&pkt, server).await.ok()?;
        let mut buf = vec![0u8; 4096];
        loop {
            let (n, from) = sock.recv_from(&mut buf).await.ok()?;
            if from.ip() != server.ip() {
                continue; // kisi aur ka packet — nazar-andaaz (spoofing se bachav)
            }
            if let Some(r) = dc::parse_reply(&buf[..n]) {
                if r.id == id {
                    return Some(r);
                }
            }
        }
    };
    let r = tokio::time::timeout(STEP, udp).await.ok().flatten()?;
    if r.truncated { tcp_query(server, &pkt, id).await.or(Some(r)) } else { Some(r) }
}

/// Recursive resolver se (pehla jo jawab de).
async fn ask_resolver(name: &str, qtype: u16) -> Option<Reply> {
    for r in resolvers() {
        if let Some(rep) = query(r, name, qtype, true).await {
            if rep.rcode == 0 || rep.rcode == 3 {
                return Some(rep);
            }
        }
    }
    None
}

/// Zone (jahan NS records hain) + uske nameservers ke IPv4. Subdomain (mail.acme.co.uk) par bhi sahi zone (acme.co.uk).
pub async fn zone_nameservers(domain: &str) -> Option<(String, Vec<(String, Vec<Ipv4Addr>)>)> {
    for cand in dc::zone_candidates(domain) {
        let Some(rep) = ask_resolver(&cand, dc::T_NS).await else { continue };
        let names: Vec<String> = rep
            .answers
            .iter()
            .filter(|rr| rr.name == cand)
            .filter_map(|rr| match &rr.data {
                dc::Data::Ns(h) => Some(h.clone()),
                _ => None,
            })
            .collect();
        if names.is_empty() {
            continue;
        }
        let mut out = Vec::new();
        for ns in names.into_iter().take(MAX_NS) {
            let mut ips: Vec<Ipv4Addr> = dc::a_records(&rep, &ns).into_iter().map(Ipv4Addr::from).collect();
            if ips.is_empty() {
                if let Some(a) = ask_resolver(&ns, dc::T_A).await {
                    ips = dc::a_records(&a, &ns).into_iter().map(Ipv4Addr::from).collect();
                }
            }
            if !ips.is_empty() {
                out.push((ns, ips));
            }
        }
        if !out.is_empty() {
            return Some((cand, out));
        }
    }
    None
}

/// Har nameserver se ek saath; jo authoritative (AA) jawab de wahi ginti mein. Wapas: (har NS ka jawab, kitne NS ne jawab diya)
async fn ask_authoritative(ns: &[(String, Vec<Ipv4Addr>)], name: &str, qtype: u16) -> (Vec<Reply>, usize) {
    let port = ns_port();
    let futs = ns.iter().map(|(_, ips)| {
        let ip = ips[0];
        let name = name.to_string();
        async move { query(SocketAddr::from((ip, port)), &name, qtype, false).await }
    });
    let all = futures_join(futs.collect()).await;
    let answered: Vec<Reply> = all.into_iter().flatten().filter(|r| r.authoritative && (r.rcode == 0 || r.rcode == 3)).collect();
    let n = answered.len();
    (answered, n)
}

/// `futures::join_all` ke baghair (koi naya crate nahi): har future alag task, phir intezar.
async fn futures_join<F>(futs: Vec<F>) -> Vec<Option<Reply>>
where
    F: std::future::Future<Output = Option<Reply>> + Send + 'static,
{
    let handles: Vec<_> = futs.into_iter().map(tokio::spawn).collect();
    let mut out = Vec::with_capacity(handles.len());
    for h in handles {
        out.push(h.await.ok().flatten());
    }
    out
}

fn uniq_txt(rs: &[Reply], name: &str) -> Vec<String> {
    let mut v: Vec<String> = rs.iter().flat_map(|r| dc::txts(r, name)).collect();
    v.sort();
    v.dedup();
    v
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) {
        return crate::err(StatusCode::NOT_FOUND, "procedure_not_in_rust", "Unknown procedure").into_response();
    }
    let requested = input.get("org_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let me = match crate::mail_identity(token, &requested).await {
        Ok(me) => me,
        Err((status, code, detail)) => return crate::err(status, code, &detail).into_response(),
    };
    if !crate::mail_can_manage(&me.org_id, &me.id).await {
        return crate::forbidden();
    }
    if proc == "mail.addresses.create" || proc == "mail.addresses.setOwner" {
        let (door, body) = if proc == "mail.addresses.create" {
            ("org_address_create", address_create_body(&me.org_id, &me.id, input))
        } else {
            ("org_address_owner_set243", owner_set_body(&me.org_id, &me.id, input))
        };
        return match crate::sb_rpc(door, body).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => crate::err(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e).into_response(),
        };
    }
    let id = input.get("domain_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    if proc == "mail.domains.lookup" {
        return match lookup(&me.org_id, &id).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => crate::err(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e).into_response(),
        };
    }
    if proc == "mail.domains.proofs" {
        return match crate::sb_rpc("org_domain_proofs243", json!({ "p_org": me.org_id, "p_domain": id })).await {
            Ok(v) => crate::ok(json!({ "ok": true, "proofs": v })).into_response(),
            // before SQL E243 is installed there is no proof list: an empty list, never an error on the page
            Err(_) => crate::ok(json!({ "ok": true, "proofs": [] })).into_response(),
        };
    }
    match verify(&me.org_id, &me.id, &id).await {
        Ok(v) => crate::ok(v).into_response(),
        Err(e) => crate::err(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e).into_response(),
    }
}

/// What the page needs to help a person at step 2 (which DNS provider, is there mail on the domain already), asked through the server's OWN
/// resolver. Only for a domain that is in the caller's company (never an open DNS relay). No outside DNS service sees the customer's domain.
async fn lookup(org: &str, id: &str) -> Result<Value, String> {
    let list = crate::sb_rpc("org_domain_list", json!({ "_org": org })).await?;
    let Some(d) = list.as_array().and_then(|a| a.iter().find(|x| x.get("id").and_then(|v| v.as_str()) == Some(id))).cloned() else {
        return Ok(json!({ "ok": false, "error": "domain_not_found" }));
    };
    let Some(dom) = dc::clean_domain(d.get("domain").and_then(|v| v.as_str()).unwrap_or("")) else {
        return Ok(json!({ "ok": false, "error": "domain_invalid" }));
    };
    let mut ns: Vec<String> = Vec::new();
    for cand in dc::zone_candidates(&dom) {
        if let Some(rep) = ask_resolver(&cand, dc::T_NS).await {
            ns = dc::ns_names(&rep);
            if !ns.is_empty() {
                break;
            }
        }
    }
    let (mx, txt) = tokio::join!(ask_resolver(&dom, dc::T_MX), ask_resolver(&dom, dc::T_TXT));
    let mx: Vec<String> = mx.as_ref().map(dc::mxs).unwrap_or_default().into_iter().map(|(_, h)| h).collect();
    let txt: Vec<String> = txt.as_ref().map(|r| dc::txts(r, &dom)).unwrap_or_default();
    // AW-DNS-PROVIDERS (16 Dec 2026, his word): WHICH provider carries the domain is decided by SQL E247 from the nameservers we just read
    // (dns_provider_seen_record247 -> dns_provider_match247, his list; a change is recorded append-only, the names only as SHA-256).
    // This answer travels the signed mail. road (Ed25519 AND ML-DSA-65 + HMAC-SHA256 + the SHA-512 seal, checked by the Rust WASM kernel).
    // Before E247 is installed, or on any fault, the provider is "none" and the page shows the general steps (by hand); the lookup never fails for it.
    let provider = if ns.is_empty() {
        provider_none("no_nameservers")
    } else {
        match crate::sb_rpc("dns_provider_seen_record247", json!({ "_domain_id": id, "_ns": ns })).await {
            Ok(v) => provider_from_rows(&v),
            Err(_) => provider_none("registry_unavailable"),
        }
    };
    Ok(json!({ "ok": true, "domain": dom, "ns": ns, "mx": mx, "txt": txt, "source": "own_resolver", "provider": provider }))
}

/// "By hand": no provider is named (pure).
pub(crate) fn provider_none(why: &str) -> Value {
    json!({ "slug": null, "name": null, "login_url": null, "verdict": "none", "source": why })
}

/// The answer of dns_provider_seen_record247 (one row) in the shape the page reads (pure, tested). Only the verdict "match" names a provider;
/// a refused call (unknown or removed domain) or a damaged row is "none". The login link is passed only when it is plain https with no user part
/// or port (the database already refuses anything else; this is the second lock).
pub(crate) fn provider_from_rows(v: &Value) -> Value {
    let row = match v.as_array().and_then(|a| a.first()).or_else(|| v.as_object().map(|_| v)) {
        Some(r) => r,
        None => return provider_none("registry_empty"),
    };
    if let Some(why) = row.get("refused").and_then(|x| x.as_str()) {
        return provider_none(why);
    }
    let s = |k: &str| row.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    let verdict = s("verdict");
    let slug = s("slug");
    let slug_ok = !slug.is_empty() && slug.len() <= 40 && slug.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-');
    if verdict != "match" || !slug_ok {
        let v = if ["partial", "mixed", "none"].contains(&verdict.as_str()) { verdict } else { "none".to_string() };
        return json!({ "slug": null, "name": null, "login_url": null, "verdict": v, "source": "E247" });
    }
    let url = s("login_url");
    let url_ok = url.starts_with("https://")
        && url.len() <= 300
        && !url[8..].contains('@')
        && !url[8..].split('/').next().unwrap_or("").contains(':')
        && !url.contains('?')
        && !url.contains('#');
    json!({
        "slug": slug, "name": s("display_name"), "login_url": if url_ok { Value::String(url) } else { Value::Null },
        "verdict": "match", "source": "E247",
    })
}

/// The canonical evidence text of ONE check (pure, tested): what was asked and what the DNS answered, one fact per line, sorted, so the same DNS
/// always gives the same SHA-256 and SHA-512. The verify token and the records are inside the hashed text only; the ledger stores the two hashes.
pub(crate) fn evidence_text(dom: &str, source: &str, zone: &str, ns: &[String], facts: &[(&str, Vec<String>)]) -> String {
    let mut lines = vec![format!("anexo-domain-evidence-v1"), format!("domain:{dom}"), format!("source:{source}"), format!("zone:{zone}")];
    let mut n: Vec<String> = ns.to_vec();
    n.sort();
    n.dedup();
    lines.extend(n.into_iter().map(|x| format!("ns:{x}")));
    for (k, vals) in facts {
        let mut v = vals.clone();
        v.sort();
        v.dedup();
        if v.is_empty() {
            lines.push(format!("{k}:-"));
        }
        lines.extend(v.into_iter().map(|x| format!("{k}:{x}")));
    }
    lines.join("\n")
}

/// The text the engine signs for a head of a company's domain chain (the same text as SQL org_domain_head_text243).
pub(crate) fn head_text(org: &str, size: i64, root: &str, last512: &str) -> String {
    format!("anexo-domain-head-v1\n{org}\n{size}\n{root}\n{last512}")
}

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

/// The first published DMARC record (v=DMARC1 ...) of a list of TXT values.
pub(crate) fn dmarc_record(values: &[String]) -> Option<String> {
    values.iter().find(|v| v.trim_start().to_ascii_lowercase().starts_with("v=dmarc1")).cloned()
}

/// Records the proof of ONE check on the company's own chain (SQL E243, SHA-256 AND SHA-512), then signs the new head with Ed25519 AND ML-DSA-65
/// and stores it. Any failure answers Null: the check itself never fails because the proof could not be written (and before E243 there is none).
async fn record_proof(org: &str, actor: &str, id: &str, checks: &Value, sql_source: &str, evidence: &str, dmarc: Option<String>) -> Value {
    use sha2::{Digest, Sha256, Sha512};
    let b = |k: &str| checks.get(k).and_then(|v| v.as_bool()).unwrap_or(false);
    let ev256 = hex(&Sha256::digest(evidence.as_bytes()));
    let ev512 = hex(&Sha512::digest(evidence.as_bytes()));
    let rec = crate::sb_rpc(
        "org_domain_proof_record243",
        json!({ "p_org": org, "p_domain": id, "p_actor": actor, "p_txt": b("txt"), "p_mx": b("mx"), "p_spf": b("spf"), "p_dkim": b("dkim"), "p_dmarc": b("dmarc"),
                "p_source": sql_source, "p_ev256": ev256, "p_ev512": ev512, "p_dmarc_record": dmarc }),
    )
    .await;
    let rec = match rec {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => v,
        Ok(v) => {
            let why = v.get("error").and_then(|x| x.as_str()).unwrap_or("refused").to_string();
            return json!({ "recorded": false, "reason": why });
        }
        Err(_) => return Value::Null,
    };
    let g = |k: &str| rec.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let seq = rec.get("seq").and_then(|v| v.as_i64()).unwrap_or(0);
    let (root, h256, h512) = (g("root"), g("h256"), g("h512"));
    // the signed head: one statement, BOTH signatures (Ed25519 AND ML-DSA-65); the nonce of the statement is the first 32 hex of the line's SHA-256
    let text = head_text(org, seq, &root, &h512);
    let nonce: String = h256.chars().take(32).collect();
    let sig = crate::ansign_glue::sign_statement("/domain-head", &nonce, text.as_bytes());
    let mut stored = false;
    if let Some(s) = &sig {
        stored = crate::sb_rpc("org_domain_head_store243", json!({ "p_org": org, "p_size": seq, "p_root": root, "p_last512": h512, "p_sig": s }))
            .await
            .map(|v| v.get("ok").and_then(|x| x.as_bool()) == Some(true))
            .unwrap_or(false);
    }
    json!({
        "recorded": true, "seq": seq, "h256": h256, "h512": h512, "root": root, "ev256": ev256, "ev512": ev512, "at": g("at"),
        "dmarc": rec.get("dmarc").cloned().unwrap_or(Value::Null),
        "head": { "signed": sig.is_some(), "stored": stored, "alg": "ed25519+ml-dsa-65", "path": "/domain-head", "nonce": nonce, "sig": sig },
    })
}

async fn verify(org: &str, actor: &str, id: &str) -> Result<Value, String> {
    let list = crate::sb_rpc("org_domain_list", json!({ "_org": org })).await?;
    let d = match list.as_array().and_then(|a| a.iter().find(|x| x.get("id").and_then(|v| v.as_str()) == Some(id))).cloned() {
        Some(d) => d,
        None => return Ok(json!({ "ok": false, "error": "domain_not_found" })),
    };
    let g = |k: &str| d.get(k).and_then(|v| v.as_str()).unwrap_or("").to_string();
    let Some(dom) = dc::clean_domain(&g("domain")) else {
        return Ok(json!({ "ok": false, "error": "domain_invalid" }));
    };
    let token = g("verify_token");
    let sel = {
        let x = g("dkim_selector");
        if x.is_empty() { "anexo1".to_string() } else { x }
    };
    let dkim_pub: String = g("dkim_public").split_whitespace().collect();
    let n_txt = format!("_anexomail-verify.{dom}");
    let n_dkim = format!("{sel}._domainkey.{dom}");
    let n_dmarc = format!("_dmarc.{dom}");
    let host = crate::MAIL_HOST;

    // the "is it spreading" view: the server's OWN resolver (recursive), never an outside DNS service. Information only; the decision is authoritative.
    let public = async {
        let (txt, mx, spf, dkim, dmarc) = tokio::join!(
            ask_resolver(&n_txt, dc::T_TXT),
            ask_resolver(&dom, dc::T_MX),
            ask_resolver(&dom, dc::T_TXT),
            ask_resolver(&n_dkim, dc::T_TXT),
            ask_resolver(&n_dmarc, dc::T_TXT),
        );
        let tx = |r: &Option<Reply>, n: &str| r.as_ref().map(|x| dc::txts(x, n)).unwrap_or_default();
        let mx_pairs: Vec<(u16, String)> = mx.as_ref().map(dc::mxs).unwrap_or_default();
        let (v_txt, v_spf, v_dkim, v_dmarc) = (tx(&txt, &n_txt), tx(&spf, &dom), tx(&dkim, &n_dkim), tx(&dmarc, &n_dmarc));
        let checks = json!({
            "txt": dc::txt_ok(&v_txt, &token), "mx": dc::mx_ok(&mx_pairs, host), "spf": dc::spf_ok(&v_spf, host),
            "dkim": dc::dkim_ok(&v_dkim, &dkim_pub), "dmarc": dc::dmarc_ok(&v_dmarc)
        });
        let facts = vec![
            ("txt", v_txt), ("mx", mx_pairs.iter().map(|(p, h)| format!("{p} {h}")).collect()), ("spf", v_spf), ("dkim", v_dkim), ("dmarc", v_dmarc.clone()),
        ];
        (checks, facts, dmarc_record(&v_dmarc))
    };

    let auth = async {
        let (zone, ns) = zone_nameservers(&dom).await?;
        let (t, m, s, k, r) = tokio::join!(
            ask_authoritative(&ns, &n_txt, dc::T_TXT),
            ask_authoritative(&ns, &dom, dc::T_MX),
            ask_authoritative(&ns, &dom, dc::T_TXT),
            ask_authoritative(&ns, &n_dkim, dc::T_TXT),
            ask_authoritative(&ns, &n_dmarc, dc::T_TXT),
        );
        if t.1 + m.1 + s.1 + k.1 + r.1 == 0 {
            return None; // koi nameserver ne authoritative jawab nahi diya — public raasta
        }
        let mx: Vec<(u16, String)> = {
            let mut v: Vec<(u16, String)> = m.0.iter().flat_map(dc::mxs).collect();
            v.sort();
            v.dedup();
            v
        };
        let (v_txt, v_spf, v_dkim, v_dmarc) = (uniq_txt(&t.0, &n_txt), uniq_txt(&s.0, &dom), uniq_txt(&k.0, &n_dkim), uniq_txt(&r.0, &n_dmarc));
        let checks = json!({
            "txt": dc::txt_ok(&v_txt, &token),
            "mx": dc::mx_ok(&mx, host),
            "spf": dc::spf_ok(&v_spf, host),
            "dkim": dc::dkim_ok(&v_dkim, &dkim_pub),
            "dmarc": dc::dmarc_ok(&v_dmarc),
        });
        let names: Vec<String> = ns.iter().map(|(n, _)| n.clone()).collect();
        let facts = vec![("txt", v_txt), ("mx", mx.iter().map(|(p, h)| format!("{p} {h}")).collect()), ("spf", v_spf), ("dkim", v_dkim), ("dmarc", v_dmarc.clone())];
        Some((zone, names, checks, facts, dmarc_record(&v_dmarc)))
    };

    let ((public, public_facts, public_dmarc), auth) = tokio::join!(public, auth);
    // the answer keeps its old words ("authoritative" | "public"); the ledger says where the facts came from: the domain's own nameservers or OUR resolver
    let (source, sql_source, zone, names, checks, facts, dmarc_rec) = match auth {
        Some((zone, names, checks, facts, dm)) => ("authoritative", "authoritative", zone, names, checks, facts, dm),
        None => ("public", "resolver", String::new(), Vec::new(), public.clone(), public_facts, public_dmarc),
    };
    let evidence = evidence_text(&dom, sql_source, &zone, &names, &facts);
    let (zone, nameservers) = (if zone.is_empty() { Value::Null } else { Value::String(zone) }, json!(names));
    let b = |k: &str| checks.get(k).and_then(|v| v.as_bool()).unwrap_or(false);
    let saved = crate::sb_rpc(
        "org_domain_set_checks",
        json!({ "_id": id, "_txt": b("txt"), "_mx": b("mx"), "_spf": b("spf"), "_dkim": b("dkim"), "_dmarc": b("dmarc") }),
    )
    .await?;
    let mut domain = saved.get("domain").cloned().unwrap_or(Value::Null);
    if domain.is_object() {
        let rec = crate::dns_records(&domain);
        domain["records"] = rec;
    }
    let saved_ok = saved.get("ok").and_then(|v| v.as_bool()).unwrap_or(false);
    let proof = if saved_ok { record_proof(org, actor, id, &checks, sql_source, &evidence, dmarc_rec).await } else { Value::Null };
    Ok(json!({
        "ok": saved_ok,
        "proof": proof,
        "ready": domain.get("status").and_then(|v| v.as_str()) == Some("verified"),
        "checks": checks,
        "domain": domain,
        "source": source,
        "zone": zone,
        "nameservers": nameservers,
        "public": public,
        "checked_at": crate::locale_core::now_rfc3339(),
    }))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_resolver_is_the_servers_own_and_never_an_outside_dns_service() {
        let r = own_resolvers("# made by systemd\nnameserver 127.0.0.53\noptions edns0\nnameserver 2a01:4ff:ff00::add:1\nsearch x\n");
        assert_eq!(r.len(), 2);
        assert_eq!(r[0], "127.0.0.53:53".parse().unwrap());
        assert!(own_resolvers("").is_empty());
        let src = include_str!("dnsauth_glue.rs");
        let body = &src[..src.find("#[cfg(test)]").unwrap()];
        assert!(body.contains("/etc/resolv.conf"));
        for banned in ["dns-query", "crate::doh", "8.8.8.8", "9.9.9.9", concat!("1.1", ".1.1")] {
            assert!(!body.contains(banned), "an outside DNS service is named in the domain check: {banned}");
        }
    }

    #[test]
    fn the_evidence_text_is_canonical_so_the_same_dns_gives_the_same_hashes() {
        let ns = vec!["dns2.example.net".to_string(), "dns1.example.net".to_string()];
        let a = evidence_text("acme.com", "authoritative", "acme.com", &ns, &[("txt", vec!["b".into(), "a".into(), "a".into()]), ("mx", vec![])]);
        let b = evidence_text("acme.com", "authoritative", "acme.com", &[ns[1].clone(), ns[0].clone()], &[("txt", vec!["a".into(), "b".into()]), ("mx", vec![])]);
        assert_eq!(a, b);
        assert!(a.starts_with("anexo-domain-evidence-v1\ndomain:acme.com\nsource:authoritative\nzone:acme.com\nns:dns1.example.net\nns:dns2.example.net\ntxt:a\ntxt:b\nmx:-"));
        // another source, another domain or another record is another text
        assert_ne!(a, evidence_text("acme.com", "resolver", "acme.com", &ns, &[("txt", vec!["a".into(), "b".into()]), ("mx", vec![])]));
        assert_ne!(a, evidence_text("acme.org", "authoritative", "acme.com", &ns, &[("txt", vec!["a".into(), "b".into()]), ("mx", vec![])]));
        assert_ne!(a, evidence_text("acme.com", "authoritative", "acme.com", &ns, &[("txt", vec!["a".into(), "c".into()]), ("mx", vec![])]));
    }

    #[test]
    fn the_head_text_is_the_sql_text_and_the_dmarc_record_is_found() {
        assert_eq!(head_text("o", 7, "r", "h"), "anexo-domain-head-v1\no\n7\nr\nh");
        let v = vec!["google-site-verification=x".to_string(), "V=DMARC1; p=none".to_string()];
        assert_eq!(dmarc_record(&v).as_deref(), Some("V=DMARC1; p=none"));
        assert!(dmarc_record(&["v=spf1 -all".to_string()]).is_none());
        assert_eq!(hex(&[0, 255, 16]), "00ff10");
    }

    #[test]
    fn the_provider_comes_from_e247_and_only_a_match_names_one() {
        let m = provider_from_rows(&json!([{ "slug": "namecheap", "display_name": "Namecheap", "login_url": "https://www.namecheap.com/myaccount/login/",
                                              "verdict": "match", "written": true, "refused": null }]));
        assert_eq!(m["slug"], "namecheap");
        assert_eq!(m["login_url"], "https://www.namecheap.com/myaccount/login/");
        assert_eq!(m["source"], "E247");
        for v in ["partial", "mixed", "none"] {
            let r = provider_from_rows(&json!([{ "slug": null, "display_name": null, "verdict": v }]));
            assert!(r["slug"].is_null() && r["verdict"] == v);
        }
        assert_eq!(provider_from_rows(&json!([{ "refused": "unknown_domain" }]))["source"], "unknown_domain");
        assert_eq!(provider_from_rows(&json!([]))["verdict"], "none");
        // a damaged slug or a bad link is never passed on
        assert!(provider_from_rows(&json!([{ "slug": "Bad Slug", "display_name": "X", "verdict": "match" }]))["slug"].is_null());
        for bad in ["http://x.com/", "https://u@x.com/", "https://x.com:8443/", "https://x.com/?a=1", "https://x.com/#f"] {
            let r = provider_from_rows(&json!([{ "slug": "x-com", "display_name": "X", "login_url": bad, "verdict": "match" }]));
            assert!(r["login_url"].is_null(), "{bad}");
        }
        assert_eq!(provider_none("registry_unavailable")["verdict"], "none");
    }

    #[test]
    fn the_three_doors_are_owned_and_nothing_else() {
        assert!(owns("mail.domains.verify") && owns("mail.domains.lookup") && owns("mail.domains.proofs"));
        assert!(!owns("mail.domains.list") && !owns("mail.domains.lookupx") && !owns("mail.addresses.remove"));
        assert!(owns("mail.addresses.create") && owns("mail.addresses.setOwner"));
    }

    #[test]
    fn mailbox_owner_bodies() {
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"s5try"}));
        assert_eq!(b["_owner"], json!("u1"));
        assert_eq!(b["_kind"], json!("mailbox"));
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"sales","kind":"shared"}));
        assert!(b.get("_owner").is_none());
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"x","owner_user_id":"u2"}));
        assert_eq!(b["_owner"], json!("u2"));
        let b = address_create_body("o1", "u1", &json!({"domain_id":"d","local_part":"a","kind":"alias","alias_target":"t"}));
        assert_eq!(b["_alias_target"], json!("t"));
        assert!(b.get("_owner").is_none());
        let s = owner_set_body("o1", "u1", &json!({"address_id":"a1"}));
        assert_eq!(s, json!({"p_org":"o1","p_address":"a1","p_owner":"u1","p_actor":"u1"}));
        let s = owner_set_body("o1", "u1", &json!({"address_id":"a1","owner_user_id":"u3"}));
        assert_eq!(s["p_owner"], json!("u3"));
    }
}
