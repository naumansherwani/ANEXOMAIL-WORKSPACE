// filex_glue — P7.1 (P7 wave D): the ten file engine doors, Rust PRIMARY, owned BEFORE the old arms in main.rs.
// His word (25 Dec 2026 00:27 PKT): "P7.1 SHURU KERO CODES ... ONE GO MAIN P7.1 KO GREEN KERO. LOOPHOLE AUTO FIX KERO."
// Spec: lovable-gold/awam/server/routes/files.ts (frozen). Same SQL doors as before (phase13_15, phase16_18, phase31c), so the answers keep
// their shape; what changes is what may reach the database and what a refusal says:
//   * every id must be a canonical UUID before SQL is asked (an empty id used to give HTTP 500 with the raw PostgreSQL text);
//   * a name, a media type, a size, a hash and a chunk size are checked or bounded here (chunk_size had no upper bound);
//   * file.evidence from a browser may only write the two steps a person makes ("selected", "uploading"); before, a client could walk
//     its own file through "scanning", "verified" and "available", a safety chain no scanner ever wrote;
//   * a database fault never reaches the screen: one plain sentence and a code; the log keeps the code only;
//   * the plan gate is chat_access (E226, every package with ANEXOChat files) and its refusal names no plan.
// The answers travel the signed road (the /rpc/file. area is a signed area in ansign_core.rs; the browser kernel checks both signatures).
// The byte roads (his 25 Dec 2026 00:44 word: convert the Lovable code to the advanced level, then the Bun fallback is archived):
//   * POST /file/chunk and GET /file/download are answered here by one middleware layer in front of the old main.rs handlers (their text
//     stays intact, it is simply no longer reached); WebTransport /wt/filechunk carries a chunk on one QUIC stream (Rust, Tokio);
//   * a chunk is written only when its index is inside the file, its length is exactly the planned length, the upload is open, the server
//     still wants it, and its SHA-256 (sent by the browser, required) equals the server's own; before, an index outside the file was
//     still written to storage and counted in the upload ledger, and a chunk sent twice was counted twice;
//   * a download is sent with nosniff, a sandbox and a type that can never run as a page, and keeps a name in any language (RFC 6266).

use crate::filex_core as c;
use axum::{
    body::{Body, Bytes},
    extract::Request,
    http::{HeaderMap, Method, StatusCode},
    middleware::Next,
    response::IntoResponse,
};
use serde_json::{json, Value};
use std::time::Duration;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str) -> Resp {
    crate::err(s, code, c::words(code)).into_response()
}

fn s<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn n(v: &Value, k: &str) -> Option<i64> {
    v.get(k).and_then(|x| x.as_i64().or_else(|| x.as_f64().filter(|f| f.is_finite() && f.fract() == 0.0).map(|f| f as i64)))
}

struct Me {
    id: String,
    workspace: String,
}

/// Who is asking: the signed-in person, allowed by chat_access (E226), with the chat workspace the old arms used.
async fn me(token: &str) -> Result<Me, Resp> {
    let (id, email) = crate::auth_user(token).await.ok_or_else(|| fail(StatusCode::UNAUTHORIZED, "unauthorized"))?;
    match crate::sb_rpc("chat_access", json!({ "_user_id": id })).await {
        Ok(Value::Bool(true)) => {}
        Ok(_) => return Err(fail(StatusCode::FORBIDDEN, "not_in_plan")),
        Err(e) => return Err(db_fail("chat_access", &e)),
    }
    let domain = email.split('@').nth(1).filter(|d| !d.is_empty()).unwrap_or("Workspace").to_string();
    let ws = crate::sb_rpc("chat_ensure_workspace", json!({ "_user": id, "_name": domain }))
        .await
        .map_err(|e| db_fail("chat_ensure_workspace", &e))?;
    let workspace = ws.as_str().unwrap_or_default().to_string();
    if !c::uuid_ok(&workspace) {
        return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready"));
    }
    Ok(Me { id, workspace })
}

/// A database fault: the code goes to the log, one plain sentence goes to the screen (never the PostgreSQL text).
fn db_fail(door: &str, e: &str) -> Resp {
    let code = e.split("\"code\":\"").nth(1).and_then(|r| r.split('"').next()).unwrap_or("?");
    eprintln!("filex: door {door} failed: code {code}");
    if code == "PGRST202" || code == "42883" {
        fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready")
    } else {
        fail(StatusCode::BAD_GATEWAY, "unreachable")
    }
}

async fn door(name: &str, body: Value) -> Resp {
    match crate::sb_rpc(name, body).await {
        Ok(v) => crate::ok(v).into_response(),
        Err(e) => db_fail(name, &e),
    }
}

/// The steps a person (the browser) may write into the evidence chain. Everything after "uploading" is written only by the engine.
pub const CLIENT_EVIDENCE: [&str; 2] = ["selected", "uploading"];

/// Validate the input of one door before any database call. Ok = the SQL body (without the caller's ids), Err = a refusal code.
pub fn checked(proc: &str, input: &Value) -> Result<Value, &'static str> {
    let id = |k: &str, code: &'static str| -> Result<String, &'static str> {
        let v = s(input, k);
        if c::uuid_ok(v) { Ok(v.to_string()) } else { Err(code) }
    };
    match proc {
        "file.state" | "file.safety.state" => Ok(json!({})),
        "file.begin" => {
            let name = s(input, "name");
            if !c::name_ok(name) {
                return Err("name_bad");
            }
            let bytes = c::bytes_ok(n(input, "bytes")).ok_or("bytes_bad")?;
            let sha = match input.get("file_sha256") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(h)) if c::sha256_ok(h) => json!(h),
                _ => return Err("sha256_bad"),
            };
            let conv = match input.get("conversation_id") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(v)) if c::uuid_ok(v) => json!(v),
                _ => return Err("conversation_id_bad"),
            };
            Ok(json!({
                "_conv": conv,
                "_name": name.trim(),
                "_content_type": c::content_type(s(input, "content_type")),
                "_bytes": bytes,
                "_file_sha256": sha,
                "_chunk_size": c::chunk_size(n(input, "chunk_size")),
                "_device": c::word(s(input, "device"), "browser"),
            }))
        }
        "file.transfer.state" => Ok(json!({ "_transfer": id("transfer_id", "transfer_id_required")? })),
        "file.transfer.mark" => {
            let t = id("transfer_id", "transfer_id_required")?;
            let st = s(input, "state");
            if !c::mark_state_ok(st) {
                return Err("state_bad");
            }
            Ok(json!({
                "_transfer": t,
                "_state": st,
                "_transport": c::word(s(input, "transport"), "webtransport"),
                "_error": c::error_text(input.get("error").and_then(|x| x.as_str())),
            }))
        }
        "file.commit" => {
            let t = id("transfer_id", "transfer_id_required")?;
            let sha = match input.get("file_sha256") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(h)) if c::sha256_ok(h) => json!(h),
                _ => return Err("sha256_bad"),
            };
            Ok(json!({ "_transfer": t, "_file_sha256": sha }))
        }
        "file.versions" => Ok(json!({ "_file": id("file_id", "file_id_required")? })),
        "file.truth" => Ok(json!({ "_version": id("version_id", "version_id_required")? })),
        "file.evidence" => {
            let t = id("transfer_id", "transfer_id_required")?;
            let st = s(input, "state");
            if !CLIENT_EVIDENCE.contains(&st) {
                return Err("state_bad");
            }
            let detail = match input.get("detail") {
                None | Some(Value::Null) => json!({}),
                Some(d @ Value::Object(_)) if d.to_string().len() <= 4096 => d.clone(),
                Some(Value::Object(_)) => return Err("detail_too_large"),
                _ => json!({}),
            };
            Ok(json!({ "_transfer": t, "_state": st, "_actor": "browser", "_detail": detail }))
        }
        "file.download.ack" => {
            let v = id("version_id", "version_id_required")?;
            let bytes = c::bytes_ok(n(input, "bytes")).ok_or("bytes_bad")?;
            Ok(json!({ "_version": v, "_bytes": bytes, "_device": c::word(s(input, "device"), "browser") }))
        }
        _ => Err("unreachable"),
    }
}

fn sql_door(proc: &str) -> &'static str {
    match proc {
        "file.state" => "file_engine_state",
        "file.begin" => "file_transfer_begin",
        "file.transfer.state" => "file_transfer_state",
        "file.transfer.mark" => "file_transfer_mark",
        "file.commit" => "file_commit",
        "file.versions" => "file_versions",
        "file.truth" => "file_truth",
        "file.evidence" => "file_evidence_for_transfer",
        "file.safety.state" => "file_safety_state",
        _ => "file_download_ack",
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) {
        return fail(StatusCode::NOT_FOUND, "unreachable");
    }
    // Sign-in first (a stranger learns nothing about the shape rules), then the input, then the database.
    let me = match me(token).await {
        Ok(m) => m,
        Err(r) => return r,
    };
    let mut body = match checked(proc, input) {
        Ok(b) => b,
        Err(code) => return fail(StatusCode::BAD_REQUEST, code),
    };
    if let Some(o) = body.as_object_mut() {
        o.insert("_user".into(), json!(me.id));
        if matches!(proc, "file.state" | "file.begin") {
            o.insert("_workspace".into(), json!(me.workspace));
        }
    }
    door(sql_door(proc), body).await
}

// ---------------------------------------------------------------- byte roads ----------------------------------------------------------------

fn ids(v: &Value, k: &str) -> Vec<i64> {
    v.get(k).and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|i| i.as_i64()).collect()).unwrap_or_default()
}

/// What one chunk request carries (from HTTP headers or the WebTransport header frame).
pub struct ChunkAsk {
    pub token: String,
    pub transfer: String,
    pub idx: String,
    pub sha: String,
}

/// Shape check of one chunk request, before sign-in is asked of the database.
pub fn chunk_shape(a: &ChunkAsk, len: usize) -> Result<(String, i64, String), &'static str> {
    if !c::uuid_ok(&a.transfer) {
        return Err("transfer_id_required");
    }
    let idx: i64 = a.idx.trim().parse().map_err(|_| "chunk_index_bad")?;
    if idx < 0 || idx > 1_000_000 {
        return Err("chunk_index_bad");
    }
    let sha = a.sha.trim().to_ascii_lowercase();
    if !c::sha256_ok(&sha) {
        return Err("sha256_bad");
    }
    if len == 0 {
        return Err("chunk_bad");
    }
    if len as i64 > c::CHUNK_MAX {
        return Err("too_large");
    }
    Ok((a.transfer.clone(), idx, sha))
}

/// One chunk, the same rules on both roads. Answers keep the shape the browser reads ({"result":{"data":..}}).
pub async fn chunk_on(a: ChunkAsk, body: Bytes, road: &str) -> Resp {
    let (transfer, idx, sha) = match chunk_shape(&a, body.len()) {
        Ok(t) => t,
        Err(code) => {
            let st = if code == "too_large" { StatusCode::PAYLOAD_TOO_LARGE } else { StatusCode::BAD_REQUEST };
            return fail(st, code);
        }
    };
    let me = match me(&a.token).await {
        Ok(m) => m,
        Err(r) => return r,
    };
    let state = match crate::sb_rpc("file_transfer_state", json!({ "_user": me.id, "_transfer": transfer })).await {
        Ok(v) => v,
        Err(e) => return db_fail("file_transfer_state", &e),
    };
    if state.get("found").and_then(|v| v.as_bool()) != Some(true) {
        return fail(StatusCode::NOT_FOUND, "transfer_id_required");
    }
    if !c::transfer_open(s(&state, "state")) {
        return fail(StatusCode::CONFLICT, "transfer_closed");
    }
    let want = c::chunk_len(
        idx,
        n(&state, "chunk_count").unwrap_or(0),
        n(&state, "chunk_size").unwrap_or(0),
        n(&state, "bytes_total").unwrap_or(0),
    );
    let Some(want) = want else { return fail(StatusCode::BAD_REQUEST, "chunk_index_bad") };
    if !c::wanted(idx, &ids(&state, "missing"), &ids(&state, "corrupt")) {
        // Already verified: say so, write nothing, count nothing.
        return crate::ok(json!({
            "ok": true, "chunk_state": "verified", "already": true,
            "bytes_done": state.get("bytes_done").cloned().unwrap_or(json!(0)),
            "bytes_total": state.get("bytes_total").cloned().unwrap_or(json!(0)),
            "percent": state.get("percent").cloned().unwrap_or(json!(0)),
        }))
        .into_response();
    }
    if body.len() as i64 != want {
        return fail(StatusCode::BAD_REQUEST, "chunk_bad");
    }
    let prefix = s(&state, "storage_prefix").to_string();
    if !c::prefix_ok(&prefix) {
        eprintln!("filex: storage folder of a transfer has an unknown shape");
        return fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready");
    }
    let server_sha = crate::sha256_hex(&body);
    let len = body.len() as i64;
    if sha != server_sha {
        // Recorded as corrupt (the browser sends it again); the bytes never reach storage.
        return match crate::sb_rpc(
            "file_chunk_ack",
            json!({ "_user": me.id, "_transfer": transfer, "_idx": idx, "_bytes": len, "_sha256": sha, "_server_sha256": server_sha }),
        )
        .await
        {
            Ok(v) => (StatusCode::CONFLICT, axum::Json(json!({ "result": { "data": v } }))).into_response(),
            Err(e) => db_fail("file_chunk_ack", &e),
        };
    }
    if let Err(e) = crate::sb_storage_put(&format!("{prefix}/chunks/{idx}"), body).await {
        eprintln!("filex: storage write failed ({road}): {}", e.chars().take(60).collect::<String>());
        return fail(StatusCode::BAD_GATEWAY, "unreachable");
    }
    match crate::sb_rpc(
        "file_chunk_ack",
        json!({ "_user": me.id, "_transfer": transfer, "_idx": idx, "_bytes": len, "_sha256": server_sha, "_server_sha256": server_sha }),
    )
    .await
    {
        Ok(v) => crate::ok(v).into_response(),
        Err(e) => db_fail("file_chunk_ack", &e),
    }
}

fn head(h: &HeaderMap, k: &str) -> String {
    h.get(k).and_then(|v| v.to_str().ok()).unwrap_or("").to_string()
}

fn bearer_of(h: &HeaderMap) -> String {
    head(h, "authorization").strip_prefix("Bearer ").unwrap_or("").trim().to_string()
}

/// A verified download: every chunk's SHA-256 is checked against the database before its bytes go out.
pub async fn download_on(token: &str, version: &str) -> Resp {
    if !c::uuid_ok(version) {
        return fail(StatusCode::BAD_REQUEST, "version_id_required");
    }
    let me = match me(token).await {
        Ok(m) => m,
        Err(r) => return r,
    };
    let man = match crate::sb_rpc("file_download_manifest", json!({ "_user": me.id, "_version": version })).await {
        Ok(v) => v,
        Err(e) => return db_fail("file_download_manifest", &e),
    };
    if man.get("ok").and_then(|v| v.as_bool()) != Some(true) {
        let reason = c::reason_code(s(&man, "reason"));
        let status = if reason == "not_found" { StatusCode::NOT_FOUND } else { StatusCode::CONFLICT };
        return (status, axum::Json(json!({ "error": { "code": reason, "message": c::words(&reason) }, "truth": man }))).into_response();
    }
    let prefix = s(&man, "storage_prefix").to_string();
    if !c::prefix_ok(&prefix) {
        eprintln!("filex: storage folder of a version has an unknown shape");
        return fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready");
    }
    let file_sha = s(&man, "file_sha256").to_ascii_lowercase();
    let chunks: Vec<(i64, String)> = man
        .get("chunks")
        .and_then(|v| v.as_array())
        .map(|a| a.iter().map(|ch| (n(ch, "idx").unwrap_or(-1), s(ch, "sha256").to_ascii_lowercase())).collect())
        .unwrap_or_default();
    if chunks.iter().any(|(i, h)| *i < 0 || !c::sha256_ok(h)) {
        return fail(StatusCode::CONFLICT, "not_available");
    }
    let total = n(&man, "bytes").unwrap_or(0);
    let (tx, rx) = tokio::sync::mpsc::channel::<Result<Bytes, std::io::Error>>(2);
    tokio::spawn(async move {
        for (idx, want) in chunks {
            let got = match crate::sb_storage_get(&format!("{prefix}/chunks/{idx}")).await {
                Ok(b) => b,
                Err(_) => {
                    let _ = tx.send(Err(std::io::Error::other("storage"))).await;
                    return;
                }
            };
            if crate::sha256_hex(&got) != want {
                eprintln!("filex: chunk {idx} of a download does not match its proven hash; stream stopped");
                let _ = tx.send(Err(std::io::Error::other("hash"))).await;
                return;
            }
            if tx.send(Ok(Bytes::from(got))).await.is_err() {
                return;
            }
        }
    });
    let mut resp = axum::response::Response::builder()
        .status(StatusCode::OK)
        .header("content-type", c::served_type(s(&man, "content_type")))
        .header("content-disposition", c::disposition(s(&man, "name")))
        .header("x-content-type-options", "nosniff")
        .header("content-security-policy", "sandbox; default-src 'none'")
        .header("cache-control", "private, no-store")
        .header("x-file-version", version);
    if c::sha256_ok(&file_sha) {
        resp = resp.header("x-file-sha256", file_sha);
    }
    if total > 0 {
        resp = resp.header("content-length", total.to_string());
    }
    resp.body(Body::from_stream(tokio_stream::wrappers::ReceiverStream::new(rx)))
        .unwrap_or_else(|_| fail(StatusCode::INTERNAL_SERVER_ERROR, "unreachable"))
}

/// One middleware layer in front of the router: the two byte roads of the file engine are answered here.
pub async fn mw(req: Request, next: Next) -> Resp {
    let path = req.uri().path().to_string();
    if path == "/file/chunk" && req.method() == Method::POST {
        let (parts, body) = req.into_parts();
        let bytes = match axum::body::to_bytes(body, c::CHUNK_MAX as usize + 1).await {
            Ok(b) => b,
            Err(_) => return fail(StatusCode::PAYLOAD_TOO_LARGE, "too_large"),
        };
        let h = &parts.headers;
        let ask = ChunkAsk {
            token: bearer_of(h),
            transfer: head(h, "x-transfer-id"),
            idx: head(h, "x-chunk-index"),
            sha: head(h, "x-chunk-sha256"),
        };
        if ask.token.is_empty() {
            return fail(StatusCode::UNAUTHORIZED, "unauthorized");
        }
        return chunk_on(ask, bytes, "http3").await;
    }
    if path == "/file/download" && req.method() == Method::GET {
        let token = bearer_of(req.headers());
        if token.is_empty() {
            return fail(StatusCode::UNAUTHORIZED, "unauthorized");
        }
        let version = req
            .uri()
            .query()
            .unwrap_or("")
            .split('&')
            .find_map(|kv| kv.strip_prefix("version="))
            .unwrap_or("")
            .to_string();
        return download_on(&token, &version).await;
    }
    next.run(req).await
}

pub fn wt_wants(path: &str) -> bool {
    c::wt_path(path)
}

/// WebTransport road: one session per upload, one bidirectional QUIC stream per chunk.
/// Frame: 4-byte big-endian length, a JSON header {authorization, x-transfer-id, x-chunk-index, x-chunk-sha256}, then the chunk bytes.
/// Answer on the same stream: {"status": n, "body": {...}}.
pub async fn wt_serve(request: wtransport::endpoint::SessionRequest) {
    let Ok(conn) = request.accept().await else { return };
    let gate = std::sync::Arc::new(tokio::sync::Semaphore::new(c::WT_STREAMS));
    loop {
        let (send, recv) = match tokio::time::timeout(Duration::from_secs(120), conn.accept_bi()).await {
            Ok(Ok(st)) => st,
            _ => break,
        };
        let Ok(permit) = gate.clone().acquire_owned().await else { break };
        tokio::spawn(async move {
            wt_stream(send, recv).await;
            drop(permit);
        });
    }
}

async fn wt_stream(mut send: wtransport::SendStream, mut recv: wtransport::RecvStream) {
    let answer = match tokio::time::timeout(Duration::from_secs(120), wt_read(&mut recv)).await {
        Ok(Ok((ask, bytes))) => chunk_on(ask, bytes, "webtransport").await,
        Ok(Err(code)) => fail(if code == "too_large" { StatusCode::PAYLOAD_TOO_LARGE } else { StatusCode::BAD_REQUEST }, code),
        Err(_) => fail(StatusCode::REQUEST_TIMEOUT, "unreachable"),
    };
    let status = answer.status().as_u16();
    let body = axum::body::to_bytes(answer.into_body(), 1 << 20).await.unwrap_or_default();
    let body: Value = serde_json::from_slice(&body).unwrap_or(Value::Null);
    let _ = send.write_all(json!({ "status": status, "body": body }).to_string().as_bytes()).await;
    let _ = send.finish().await;
}

async fn wt_read(recv: &mut wtransport::RecvStream) -> Result<(ChunkAsk, Bytes), &'static str> {
    let mut len = [0u8; 4];
    recv.read_exact(&mut len).await.map_err(|_| "chunk_bad")?;
    let hn = u32::from_be_bytes(len) as usize;
    if hn == 0 || hn > c::WT_HEADER_MAX {
        return Err("chunk_bad");
    }
    let mut hb = vec![0u8; hn];
    recv.read_exact(&mut hb).await.map_err(|_| "chunk_bad")?;
    let hv: Value = serde_json::from_slice(&hb).map_err(|_| "chunk_bad")?;
    let ask = ChunkAsk {
        token: s(&hv, "authorization").strip_prefix("Bearer ").unwrap_or("").trim().to_string(),
        transfer: s(&hv, "x-transfer-id").to_string(),
        idx: s(&hv, "x-chunk-index").to_string(),
        sha: s(&hv, "x-chunk-sha256").to_string(),
    };
    let mut body: Vec<u8> = Vec::with_capacity(c::CHUNK_DEFAULT as usize);
    let mut buf = vec![0u8; 64 * 1024];
    loop {
        match recv.read(&mut buf).await {
            Ok(Some(k)) => {
                if body.len() + k > c::CHUNK_MAX as usize {
                    return Err("too_large");
                }
                body.extend_from_slice(&buf[..k]);
            }
            Ok(None) => break,
            Err(_) => return Err("chunk_bad"),
        }
    }
    if ask.token.is_empty() {
        return Err("chunk_bad");
    }
    Ok((ask, Bytes::from(body)))
}

#[cfg(test)]
mod tests {
    use super::*;
    const U: &str = "11111111-2222-4333-8444-555555555555";

    #[test]
    fn every_door_refuses_a_bad_id_before_sql() {
        for (p, k) in [
            ("file.transfer.state", "transfer_id"),
            ("file.transfer.mark", "transfer_id"),
            ("file.commit", "transfer_id"),
            ("file.versions", "file_id"),
            ("file.truth", "version_id"),
            ("file.evidence", "transfer_id"),
            ("file.download.ack", "version_id"),
        ] {
            assert!(checked(p, &json!({})).is_err(), "{p}: empty id");
            assert!(checked(p, &json!({ k: "' or 1=1 --" })).is_err(), "{p}: injection text");
        }
        assert_eq!(checked("file.versions", &json!({"file_id": U})).unwrap()["_file"], U);
    }

    #[test]
    fn evidence_from_a_browser_is_only_the_human_steps() {
        for st in ["scanning", "verified", "available", "downloaded", "blocked", "uploaded"] {
            assert_eq!(checked("file.evidence", &json!({"transfer_id": U, "state": st})), Err("state_bad"), "{st} is engine-only");
        }
        let ok = checked("file.evidence", &json!({"transfer_id": U, "state": "selected"})).unwrap();
        assert_eq!(ok["_actor"], "browser");
        let big = json!({"transfer_id": U, "state": "selected", "detail": {"x": "y".repeat(5000)}});
        assert_eq!(checked("file.evidence", &big), Err("detail_too_large"));
    }

    #[test]
    fn begin_is_bounded() {
        let good = json!({"name": "a.pdf", "bytes": 10, "chunk_size": 99_999_999_999i64, "content_type": "application/pdf"});
        let b = checked("file.begin", &good).unwrap();
        assert_eq!(b["_chunk_size"], c::CHUNK_MAX);
        assert_eq!(b["_device"], "browser");
        assert!(b.get("_user").is_none() && b.get("_workspace").is_none(), "ids come from the token, never from the input");
        assert_eq!(checked("file.begin", &json!({"name": "../x", "bytes": 1})), Err("name_bad"));
        assert_eq!(checked("file.begin", &json!({"name": "x", "bytes": -5})), Err("bytes_bad"));
        assert_eq!(checked("file.begin", &json!({"name": "x", "bytes": 1, "file_sha256": "zz"})), Err("sha256_bad"));
        assert_eq!(checked("file.begin", &json!({"name": "x", "bytes": 1, "conversation_id": "abc"})), Err("conversation_id_bad"));
        let input_user = json!({"name": "x", "bytes": 1, "_user": U});
        assert!(checked("file.begin", &input_user).unwrap().get("_user").is_none(), "a _user in the input is never passed on");
    }

    #[test]
    fn mark_and_doors() {
        assert_eq!(checked("file.transfer.mark", &json!({"transfer_id": U, "state": "ready"})), Err("state_bad"));
        let m = checked("file.transfer.mark", &json!({"transfer_id": U, "state": "failed", "error": "net\ndown"})).unwrap();
        assert_eq!(m["_error"], "netdown");
        assert_eq!(m["_transport"], "webtransport");
        for p in c::PROCS {
            assert!(sql_door(p).starts_with("file_"), "{p}");
        }
        assert_eq!(sql_door("file.state"), "file_engine_state");
        assert_eq!(sql_door("file.download.ack"), "file_download_ack");
    }

    #[test]
    fn chunk_shape_is_checked_before_sign_in() {
        let ask = |t: &str, i: &str, h: &str| ChunkAsk { token: "x".into(), transfer: t.into(), idx: i.into(), sha: h.into() };
        let h = "a".repeat(64);
        assert!(chunk_shape(&ask(U, "0", &h), 10).is_ok());
        assert_eq!(chunk_shape(&ask("", "0", &h), 10).err(), Some("transfer_id_required"));
        assert_eq!(chunk_shape(&ask(U, "-1", &h), 10).err(), Some("chunk_index_bad"));
        assert_eq!(chunk_shape(&ask(U, "x", &h), 10).err(), Some("chunk_index_bad"));
        assert_eq!(chunk_shape(&ask(U, "0", ""), 10).err(), Some("sha256_bad"), "the browser must send its own check value");
        assert_eq!(chunk_shape(&ask(U, "0", &h), 0).err(), Some("chunk_bad"));
        assert_eq!(chunk_shape(&ask(U, "0", &h), c::CHUNK_MAX as usize + 1).err(), Some("too_large"));
        assert_eq!(chunk_shape(&ask(U, "0", &"A".repeat(64)), 10).unwrap().2, "a".repeat(64), "upper case is read as lower case");
    }
}
