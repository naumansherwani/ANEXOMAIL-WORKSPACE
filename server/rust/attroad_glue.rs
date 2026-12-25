// attroad_glue.rs — K11.1 ATTACHMENT ROAD, the engine half of the DOWNLOAD by verified streaming (his 25 Dec 2026 05:50 and 06:08 words;
// checklist docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md; database half docs/cursor-work/sql/E279_attach_road_all_seal.sql).
// Road: WebTransport primary, HTTP/3 fallback; this file only moves and checks bytes.
//
//   file.attach.plan {id}            signed answer (file. area): resolves ONCE (permission + the E245 meter), makes a 15 minute grant, and answers the
//                                    manifest of the file: part SHA-256 list, RFC 9162 root, signed Ed25519 AND ML-DSA-65. A file stored before the
//                                    parts road has no manifest: the engine builds it from the stored bytes, proves the bytes are still the file the
//                                    database registered (whole SHA-256), signs it and keeps it once (K11.1 ATT-14).
//   /wt/attachdown                   WebTransport: one bidirectional stream per part: [4 len][JSON ask] -> [4 len][JSON meta][part bytes] (K11.1 ATT-11).
//   GET /file/attach/part?part=n     HTTP/3 fallback: the same part with the same proof in headers (K11.1 ATT-16).
//   file.attach.done {grant, ok}     the browser says how its own check ended; the database writes the ledger line or the count (A8).
//
// Every part is hashed again by the engine (SHA-256 AND SHA-512) before one byte goes out; a part that no longer matches the manifest is refused,
// recorded as a failure and never sent. The browser checks the same part again against the signed root before it keeps it.
// A sealed file (magic "ANXS") is not served by this version: the sealer is OFF in the database (E279 switch) until every reader can open sealed files.

use crate::attroad_core as rc;
use axum::{
    body::Body,
    extract::Request,
    http::{header, HeaderMap, Method, StatusCode},
    middleware::Next,
    response::IntoResponse,
};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncSeekExt};

type Resp = axum::response::Response;

pub const MANIFEST_PATH: &str = "/receipt/attach.manifest";
pub const WT_PATH: &str = "/wt/attachdown";
pub const PART_PATH: &str = "/file/attach/part";
const WT_HEADER_MAX: usize = 8 * 1024;

pub fn owns(proc: &str) -> bool {
    matches!(proc, "file.attach.plan" | "file.attach.done")
}

pub fn wt_wants(path: &str) -> bool {
    path == WT_PATH
}

fn fail(status: StatusCode, code: &str) -> Resp {
    crate::err(status, code, rc::words(code)).into_response()
}

fn status_of(code: &str) -> StatusCode {
    match code {
        "unauthorized" => StatusCode::UNAUTHORIZED,
        "account_blocked" | "grant_refused" => StatusCode::FORBIDDEN,
        "not_found" | "file_missing" => StatusCode::NOT_FOUND,
        "grant_ended" => StatusCode::GONE,
        "too_many_downloads" | "too_many_records" | "too_many_parts" => StatusCode::TOO_MANY_REQUESTS,
        "too_large" => StatusCode::PAYLOAD_TOO_LARGE,
        "bad_id" | "part_outside" | "outcome_refused" | "road_refused" => StatusCode::BAD_REQUEST,
        "manifest_missing" => StatusCode::CONFLICT,
        "busy" | "not_signed" => StatusCode::SERVICE_UNAVAILABLE,
        _ => StatusCode::INTERNAL_SERVER_ERROR,
    }
}

/// The screen word for a code (rc::words knows the plain sentences; everything else is the one general sentence).
fn word_code(code: &str) -> &'static str {
    match code {
        "part_changed" | "file_changed" => "part_changed",
        "too_large" => "too_large",
        "not_found" | "file_missing" | "grant_ended" => "not_found",
        "busy" | "not_signed" | "too_many_downloads" | "too_many_parts" => "busy",
        _ => "x",
    }
}

fn refuse(code: &str) -> Resp {
    crate::err(status_of(code), code, rc::words(word_code(code))).into_response()
}

fn root() -> String {
    let v = crate::env_var("ATTACH_DIR");
    if v.starts_with('/') && v.len() > 1 {
        v.trim_end_matches('/').to_string()
    } else {
        "/mnt/anexomail-box/attachments".to_string()
    }
}

fn s<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn grant_ok(g: &str) -> bool {
    rc::sha256_ok(g)
}

/// The database only ever sees SHA-256 of the grant text, so a database reader can never replay a grant.
fn grant_sha(g: &str) -> String {
    rc::hex(&Sha256::digest(g.as_bytes()))
}

fn new_grant() -> Option<String> {
    use std::io::Read;
    let mut b = [0u8; 32];
    std::fs::File::open("/dev/urandom").ok()?.read_exact(&mut b).ok()?;
    Some(rc::hex(&b))
}

/// The manifest text, byte for byte SQL attach_manifest_text279.
pub fn manifest_text(org: &str, sha: &str, total: u64, parts: u32, root: &str) -> String {
    format!("anexo-attach-manifest-v1|{org}|{sha}|{total}|{parts}|{root}")
}

async fn door(f: &str, args: Value) -> Result<Value, &'static str> {
    match crate::sb_rpc(f, args).await {
        Ok(v) => Ok(v),
        Err(e) => {
            eprintln!("attroad: {f} not reachable: {}", e.chars().take(80).collect::<String>());
            Err("busy")
        }
    }
}

fn code_of(v: &Value) -> &'static str {
    match s(v, "error") {
        "grant_refused" => "grant_refused",
        "grant_ended" => "grant_ended",
        "account_blocked" => "account_blocked",
        "not_found" | "file_unknown" => "not_found",
        "too_many_downloads" => "too_many_downloads",
        "too_many_records" => "too_many_records",
        "too_many_parts" => "too_many_parts",
        "too_large" => "too_large",
        "manifest_missing" => "manifest_missing",
        "part_outside" => "part_outside",
        "outcome_refused" => "outcome_refused",
        "road_refused" => "road_refused",
        _ => "failed",
    }
}

/// Open the stored file. Sealed or plain is decided by the database registry (`sealed`), never by the first bytes of a person's file
/// (a plain file may begin with the magic). This version serves only plain files: a registered sealed file answers busy until the
/// opener lands with the sealer (the E279 switch is born OFF), and a file of another length than registered is refused.
async fn open_plain(rel: &str, total: u64, sealed: bool) -> Result<tokio::fs::File, &'static str> {
    if !crate::attach_core::rel_path_valid(rel) {
        return Err("failed");
    }
    let path = format!("{}/{rel}", root());
    let mut f = tokio::fs::File::open(&path).await.map_err(|_| "file_missing")?;
    let len = f.metadata().await.map_err(|_| "file_missing")?.len();
    let mut first = [0u8; rc::HEADER_BYTES];
    let mut got = 0usize;
    while got < first.len() {
        match f.read(&mut first[got..]).await {
            Ok(0) => break,
            Ok(n) => got += n,
            Err(_) => return Err("file_missing"),
        }
    }
    match rc::classify_known(&first[..got], len, total, sealed) {
        rc::Stored::Plain => {}
        rc::Stored::Sealed(_) => return Err("busy"),
        rc::Stored::Broken => return Err("file_changed"),
    }
    f.seek(std::io::SeekFrom::Start(0)).await.map_err(|_| "file_missing")?;
    Ok(f)
}

async fn read_exact_len(f: &mut tokio::fs::File, len: usize) -> Result<Vec<u8>, &'static str> {
    let mut buf = vec![0u8; len];
    f.read_exact(&mut buf).await.map_err(|_| "file_changed")?;
    Ok(buf)
}

/// Build the manifest of a stored file from its bytes: both hashes of every part, and the whole file must still be the registered SHA-256.
async fn build_manifest(rel: &str, sha: &str, total: u64, sealed: bool) -> Result<(Vec<String>, Vec<String>, String), &'static str> {
    let n = rc::parts_for(total);
    if n == 0 || n > rc::MAX_PARTS {
        return Err("too_large");
    }
    let mut f = open_plain(rel, total, sealed).await?;
    let mut whole = Sha256::new();
    let (mut p256, mut p512) = (Vec::with_capacity(n as usize), Vec::with_capacity(n as usize));
    for i in 0..n {
        let (a, b) = rc::part_range(i, total).ok_or("failed")?;
        let bytes = read_exact_len(&mut f, (b - a) as usize).await?;
        whole.update(&bytes);
        let (h256, h512) = (rc::hex(&Sha256::digest(&bytes)), rc::hex(&Sha512::digest(&bytes)));
        p256.push(h256);
        p512.push(h512);
        tokio::task::yield_now().await;
    }
    if rc::hex(&whole.finalize()) != sha {
        eprintln!("attroad: a stored file no longer has its registered SHA-256; no manifest is made");
        return Err("file_changed");
    }
    let root = rc::root(&p256).ok_or("failed")?;
    Ok((p256, p512, root))
}

async fn plan(uid: &str, input: &Value) -> Resp {
    let id = s(input, "id");
    if !crate::attach_core::valid_uuid(id) {
        return refuse("bad_id");
    }
    let Some(grant) = new_grant() else { return refuse("busy") };
    let v = match door("attach_down_plan279", json!({ "p_user": uid, "p_id": id, "p_grant_sha256": grant_sha(&grant) })).await {
        Ok(v) => v,
        Err(c) => return refuse(c),
    };
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return refuse(code_of(&v));
    }
    let (org, sha, rel) = (s(&v, "org_id").to_string(), s(&v, "file_sha256").to_string(), s(&v, "rel_path").to_string());
    let total = v.get("total_bytes").and_then(|x| x.as_u64()).unwrap_or(0);
    let parts = rc::parts_for(total);
    let (p256, root, sig, nonce): (Vec<String>, String, String, String) = match v.get("manifest").filter(|m| m.is_object()) {
        Some(m) => (
            m.get("part_sha256").and_then(|a| a.as_array()).map(|a| a.iter().filter_map(|x| x.as_str().map(str::to_string)).collect()).unwrap_or_default(),
            s(m, "root").to_string(),
            s(m, "sig").to_string(),
            s(m, "nonce").to_string(),
        ),
        None => {
            let (p256, p512, root) = match build_manifest(&rel, &sha, total, v.get("sealed").and_then(|x| x.as_bool()) == Some(true)).await {
                Ok(x) => x,
                Err(c) => {
                    if c == "file_changed" {
                        let _ = door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": grant_sha(&grant), "p_outcome": "file_changed", "p_road": "http3" })).await;
                    }
                    return refuse(c);
                }
            };
            let nonce = root[..32].to_string();
            let text = manifest_text(&org, &sha, total, parts, &root);
            let Some(sig) = crate::ansign_glue::sign_statement(MANIFEST_PATH, &nonce, text.as_bytes()) else { return refuse("not_signed") };
            let put = door(
                "attach_manifest_put279",
                json!({ "p_org": org, "p_sha256": sha, "p_total": total, "p_part_sha256": p256, "p_part_sha512": p512, "p_root": root, "p_sig": sig, "p_nonce": nonce, "p_source": "engine" }),
            )
            .await;
            match put {
                Ok(pv) if pv.get("ok").and_then(|x| x.as_bool()) == Some(true) => {}
                Ok(pv) => {
                    eprintln!("attroad: the manifest was refused by the database: {}", s(&pv, "error"));
                    return refuse("failed");
                }
                Err(c) => return refuse(c),
            }
            (p256, root, sig, nonce)
        }
    };
    // the engine recomputes the root from the list it answers: both must agree before the browser is told anything
    if p256.len() != parts as usize || rc::root(&p256).as_deref() != Some(root.as_str()) || nonce != root[..32.min(root.len())] {
        return refuse("failed");
    }
    crate::ok(json!({
        "grant": grant, "id": id, "name": s(&v, "filename"), "mime": crate::filex_core::served_type(s(&v, "mime_type")),
        "size": total, "parts": parts, "part_bytes": rc::PART_BYTES, "file_sha256": sha, "root": root, "part_sha256": p256,
        "sig": sig, "nonce": nonce, "text": manifest_text(&org, &sha, total, parts, &root), "sig_path": MANIFEST_PATH,
        "wt": WT_PATH, "fallback": PART_PATH, "expires_in_s": 900
    }))
    .into_response()
}

async fn done(uid: &str, input: &Value) -> Resp {
    let grant = s(input, "grant");
    if !grant_ok(grant) {
        return refuse("grant_refused");
    }
    let outcome = if input.get("ok").and_then(|x| x.as_bool()) == Some(true) { "verified" } else { "part_changed" };
    let road = if s(input, "road") == "webtransport" { "webtransport" } else { "http3" };
    match door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": grant_sha(grant), "p_outcome": outcome, "p_road": road })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(json!({ "recorded": true })).into_response(),
        Ok(v) => refuse(code_of(&v)),
        Err(c) => refuse(c),
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let Some((uid, _email)) = crate::auth_user(token).await else { return refuse("unauthorized") };
    match proc {
        "file.attach.plan" => plan(&uid, input).await,
        "file.attach.done" => done(&uid, input).await,
        _ => fail(StatusCode::NOT_FOUND, "x"),
    }
}

/// One part of a granted download, checked again by the engine before it leaves. Used by BOTH roads.
async fn part_fetch(token: &str, grant: &str, idx: &str, road: &'static str) -> Result<(Value, Vec<u8>), &'static str> {
    let Some((uid, _e)) = crate::auth_user(token).await else { return Err("unauthorized") };
    if !grant_ok(grant) {
        return Err("grant_refused");
    }
    let Ok(i) = idx.parse::<u32>() else { return Err("part_outside") };
    if idx.len() > 3 || i >= rc::MAX_PARTS {
        return Err("part_outside");
    }
    let gs = grant_sha(grant);
    let v = door("attach_down_part279", json!({ "p_user": uid, "p_grant_sha256": gs, "p_idx": i })).await?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return Err(code_of(&v));
    }
    let total = v.get("total_bytes").and_then(|x| x.as_u64()).unwrap_or(0);
    let (a, b) = rc::part_range(i, total).ok_or("part_outside")?;
    if v.get("size").and_then(|x| x.as_u64()) != Some(b - a) {
        return Err("failed");
    }
    let bytes = async {
        let mut f = open_plain(s(&v, "rel_path"), total, v.get("sealed").and_then(|x| x.as_bool()) == Some(true)).await?;
        f.seek(std::io::SeekFrom::Start(a)).await.map_err(|_| "file_changed")?;
        read_exact_len(&mut f, (b - a) as usize).await
    }
    .await;
    let bytes = match bytes {
        Ok(x) => x,
        Err(c) => {
            if c == "file_changed" {
                let _ = door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": gs, "p_outcome": "file_changed", "p_road": road })).await;
            }
            return Err(c);
        }
    };
    let (h256, h512) = (rc::hex(&Sha256::digest(&bytes)), rc::hex(&Sha512::digest(&bytes)));
    if h256 != s(&v, "sha256") || h512 != s(&v, "sha512") {
        eprintln!("attroad: part {i} of a stored file no longer matches its manifest; the part is not sent");
        let _ = door("attach_down_record279", json!({ "p_user": uid, "p_grant_sha256": gs, "p_outcome": "part_changed", "p_road": road })).await;
        return Err("part_changed");
    }
    let path: Vec<String> = v.get("path").and_then(|p| p.as_array()).map(|p| p.iter().filter_map(|x| x.as_str().map(str::to_string)).collect()).unwrap_or_default();
    // the engine checks its own answer: the part must be inside the root with this very path
    if !rc::inclusion_ok(&h256, i as u64, v.get("parts").and_then(|x| x.as_u64()).unwrap_or(0), s(&v, "root"), &path) {
        return Err("failed");
    }
    Ok((json!({ "idx": i, "size": b - a, "sha256": h256, "sha512": h512, "path": path, "root": s(&v, "root"), "parts": v.get("parts"), "total": total }), bytes))
}

// ── HTTP/3 fallback road (K11.1 ATT-16): the same part, the same proof, in headers ──────────────────────────────────────────────────────────────────────────
async fn part_http(headers: HeaderMap, query: &str) -> Resp {
    let Some(token) = crate::bearer(&headers) else { return refuse("unauthorized") };
    let grant = headers.get("x-attach-grant").and_then(|v| v.to_str().ok()).unwrap_or("").to_string();
    let idx = query.split('&').find_map(|kv| kv.strip_prefix("part=")).unwrap_or("").to_string();
    match part_fetch(&token, &grant, &idx, "http3").await {
        Ok((m, bytes)) => {
            let path = m.get("path").and_then(|p| p.as_array()).map(|p| p.iter().filter_map(|x| x.as_str()).collect::<Vec<_>>().join(",")).unwrap_or_default();
            (
                StatusCode::OK,
                [
                    (header::CONTENT_TYPE, "application/octet-stream".to_string()),
                    (header::CONTENT_LENGTH, bytes.len().to_string()),
                    (header::CACHE_CONTROL, "private, no-store".to_string()),
                    (header::X_CONTENT_TYPE_OPTIONS, "nosniff".to_string()),
                    (header::CONTENT_SECURITY_POLICY, "sandbox; default-src 'none'".to_string()),
                    (header::HeaderName::from_static("x-part-index"), m["idx"].to_string()),
                    (header::HeaderName::from_static("x-part-sha256"), s(&m, "sha256").to_string()),
                    (header::HeaderName::from_static("x-part-sha512"), s(&m, "sha512").to_string()),
                    (header::HeaderName::from_static("x-part-root"), s(&m, "root").to_string()),
                    (header::HeaderName::from_static("x-part-path"), path),
                ],
                Body::from(bytes),
            )
                .into_response()
        }
        Err(c) => refuse(c),
    }
}

/// One middleware takes GET /file/attach/part before every other handler (the installer joins it inside cors).
pub async fn mw(req: Request, next: Next) -> Resp {
    if req.uri().path() == PART_PATH && req.method() == Method::GET {
        let q = req.uri().query().unwrap_or("").to_string();
        return part_http(req.headers().clone(), &q).await;
    }
    next.run(req).await
}

// ── WebTransport road (K11.1 ATT-11): one bidirectional stream per part ──────────────────────────────────────────────────────────────────────────────────────
// ask    = [4 bytes length][JSON {"authorization":"Bearer ...","grant":"...","part":"n"}], then the browser finishes its side.
// answer = [4 bytes length][JSON {"status":200,"meta":{...}} or {"status":n,"code":"..."}], then the part bytes when status is 200, then finish.
pub async fn wt_serve(request: wtransport::endpoint::SessionRequest) {
    let Ok(conn) = request.accept().await else { return };
    let gate = std::sync::Arc::new(tokio::sync::Semaphore::new(rc::MAX_STREAMS));
    loop {
        let (send, recv) = match tokio::time::timeout(Duration::from_secs(120), conn.accept_bi()).await {
            Ok(Ok(x)) => x,
            _ => break,
        };
        let Ok(permit) = gate.clone().acquire_owned().await else { break };
        tokio::spawn(async move {
            wt_stream(send, recv).await;
            drop(permit);
        });
    }
}

async fn wt_ask(recv: &mut wtransport::RecvStream) -> Option<(String, String, String)> {
    let mut len = [0u8; 4];
    recv.read_exact(&mut len).await.ok()?;
    let n = u32::from_be_bytes(len) as usize;
    if n == 0 || n > WT_HEADER_MAX {
        return None;
    }
    let mut buf = vec![0u8; n];
    recv.read_exact(&mut buf).await.ok()?;
    let v: Value = serde_json::from_slice(&buf).ok()?;
    Some((s(&v, "authorization").strip_prefix("Bearer ").unwrap_or("").trim().to_string(), s(&v, "grant").to_string(), s(&v, "part").to_string()))
}

async fn wt_stream(mut send: wtransport::SendStream, mut recv: wtransport::RecvStream) {
    let ask = tokio::time::timeout(Duration::from_secs(15), wt_ask(&mut recv)).await.ok().flatten();
    let (head, bytes) = match ask {
        None => (json!({ "status": 400, "code": "part_outside" }), Vec::new()),
        Some((token, grant, part)) => match tokio::time::timeout(Duration::from_secs(120), part_fetch(&token, &grant, &part, "webtransport")).await {
            Ok(Ok((m, b))) => (json!({ "status": 200, "meta": m }), b),
            Ok(Err(c)) => (json!({ "status": status_of(c).as_u16(), "code": c, "message": rc::words(word_code(c)) }), Vec::new()),
            Err(_) => (json!({ "status": 503, "code": "busy", "message": rc::words("busy") }), Vec::new()),
        },
    };
    let h = head.to_string();
    let _ = send.write_all(&(h.len() as u32).to_be_bytes()).await;
    let _ = send.write_all(h.as_bytes()).await;
    if !bytes.is_empty() {
        let _ = send.write_all(&bytes).await;
    }
    let _ = send.finish().await;
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn core_sha256_equals_the_crate() {
        for n in [0usize, 1, 55, 56, 63, 64, 65, 1000, 70_001] {
            let b: Vec<u8> = (0..n).map(|i| (i * 7 % 256) as u8).collect();
            assert_eq!(rc::sha256_hex(&b), rc::hex(&Sha256::digest(&b)), "len {n}");
        }
    }

    #[test]
    fn manifest_text_is_the_sql_text() {
        // docs/cursor-work/sql/E279 attach_manifest_text279: 'anexo-attach-manifest-v1|org|sha|total|parts|root'
        assert_eq!(manifest_text("o", &"a".repeat(64), 20000000, 3, &"b".repeat(64)), format!("anexo-attach-manifest-v1|o|{}|20000000|3|{}", "a".repeat(64), "b".repeat(64)));
    }

    #[test]
    fn doors_and_codes() {
        assert!(owns("file.attach.plan") && owns("file.attach.done") && !owns("file.state") && !owns("file.attach"));
        assert!(wt_wants("/wt/attachdown") && !wt_wants("/wt/upload") && !wt_wants("/wt/attachdown/x"));
        assert_eq!(status_of("grant_ended"), StatusCode::GONE);
        assert_eq!(status_of("part_changed"), StatusCode::INTERNAL_SERVER_ERROR);
        assert_eq!(status_of("too_many_downloads"), StatusCode::TOO_MANY_REQUESTS);
        assert!(grant_ok(&"a".repeat(64)) && !grant_ok("zz") && !grant_ok(&"A".repeat(64)));
        assert_eq!(grant_sha("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        let g = new_grant().unwrap();
        assert!(grant_ok(&g) && new_grant().unwrap() != g);
        for c in ["part_changed", "file_changed", "busy", "grant_ended", "failed", "too_large"] {
            let w = rc::words(word_code(c)).to_lowercase();
            assert!(!w.contains("grant") && !w.contains("manifest") && !w.contains("merkle") && !w.contains("webtransport"), "{c}");
        }
    }

    #[tokio::test]
    async fn manifest_from_bytes_and_a_changed_file() {
        let dir = std::env::temp_dir().join(format!("attroad-{}", new_grant().unwrap()));
        let org = "11111111-1111-1111-1111-111111111111";
        let data: Vec<u8> = (0..(rc::PART_BYTES as usize + 1234)).map(|i| (i % 251) as u8).collect();
        let sha = rc::hex(&Sha256::digest(&data));
        let rel = format!("{org}/{}/{sha}-0123abcd", &sha[..2]);
        std::fs::create_dir_all(dir.join(org).join(&sha[..2])).unwrap();
        std::fs::write(dir.join(&rel), &data).unwrap();
        // SAFETY: this test is the only one that reads ATTACH_DIR; it sets it before any task reads it.
        unsafe { std::env::set_var("ATTACH_DIR", dir.to_str().unwrap()) };
        let (p256, p512, root) = build_manifest(&rel, &sha, data.len() as u64, false).await.unwrap();
        assert_eq!(p256.len(), 2);
        assert_eq!(p512.len(), 2);
        assert_eq!(rc::root(&p256).unwrap(), root);
        assert_eq!(p256[1], rc::hex(&Sha256::digest(&data[rc::PART_BYTES as usize..])));
        assert!(rc::inclusion_ok(&p256[1], 1, 2, &root, &rc::inclusion_path(&p256, 1).unwrap()));
        // a file that no longer has its registered hash gets NO manifest
        assert_eq!(build_manifest(&rel, &"0".repeat(64), data.len() as u64, false).await.unwrap_err(), "file_changed");
        // a wrong registered size is refused before a byte is hashed
        assert_eq!(build_manifest(&rel, &sha, data.len() as u64 - 1, false).await.unwrap_err(), "file_changed");
        // a REGISTERED sealed file is not served by this version; a plain file that begins with the magic IS served
        let mut sealed = rc::SealHeader::new(10, [1u8; 8], [2u8; 16]).encode().to_vec();
        sealed.extend_from_slice(&[0u8; 26]);
        let mut look = rc::MAGIC.to_vec();
        look.extend_from_slice(b" plain notes");
        let sha3 = rc::hex(&Sha256::digest(&look));
        let rel3 = format!("{org}/{}/{sha3}-0123abcd", &sha3[..2]);
        std::fs::create_dir_all(dir.join(org).join(&sha3[..2])).unwrap();
        std::fs::write(dir.join(&rel3), &look).unwrap();
        assert!(open_plain(&rel3, look.len() as u64, false).await.is_ok());
        let sha2 = rc::hex(&Sha256::digest(b"x"));
        let rel2 = format!("{org}/{}/{sha2}-0123abcd", &sha2[..2]);
        std::fs::create_dir_all(dir.join(org).join(&sha2[..2])).unwrap();
        std::fs::write(dir.join(&rel2), &sealed).unwrap();
        assert_eq!(open_plain(&rel2, 10, true).await.err(), Some("busy"));
        assert_eq!(open_plain(&rel2, 10, false).await.err(), Some("file_changed"));
        let _ = std::fs::remove_dir_all(&dir);
    }
}
