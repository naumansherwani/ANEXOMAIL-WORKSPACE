// attachup (his 23 Dec 2026 02:18 list, 02:5x word): POST /file/attach/part, the 250 MB upload in parts of 8 MiB with resume.
// Each part is checked (owner, numbers, exact size), written to a private staging folder of the person and renamed into place
// only when it is whole. When the last missing part arrives the parts are joined into ONE stream and handed to the existing
// attach pipeline (attach_glue::upload), so the plan cap, the type policy, the ClamAV scan, the SHA-256 and the register are
// exactly the same as for a small file. The staging folder is removed afterwards; old half sent files are removed after 24 h.
// E265 (his 23 Dec 2026 03:09 word: SHA 256 + 512, dual signatures, WASM kernel): every upload, every part (SHA-256 AND SHA-512),
// the joined file (SHA-256 AND SHA-512) and the RFC 9162 root of the parts are lines on the company's own chain in the database;
// the engine then signs the chain head with Ed25519 AND ML-DSA-65 and the answer carries the manifest so the browser kernel can
// recompute the root from its own part hashes. A fault of E265 is logged and NEVER stops an upload (the pipeline decides alone).

use crate::attachup_core as uc;
use axum::{
    body::{Body, Bytes},
    http::{header, HeaderMap, HeaderValue, StatusCode},
    response::IntoResponse,
};
use serde_json::json;
use sha2::{Digest, Sha256, Sha512};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio_stream::StreamExt;

type Resp = axum::response::Response;

/// The installer joins every module with the same rpc hook (owns + dispatch). attachup has no rpc procedure of its own
/// (its doors are POST /file/attach/part and /wt/upload), so it owns nothing and the hook never sends a call here.
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &serde_json::Value) -> Resp {
    fail(StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.")
}

fn fail(status: StatusCode, code: &str, words: &str) -> Resp {
    crate::err(status, code, words).into_response()
}

fn root() -> String {
    let v = crate::env_var("ATTACH_DIR");
    if v.starts_with('/') && v.len() > 1 {
        v.trim_end_matches('/').to_string()
    } else {
        "/mnt/anexomail-box/attachments".to_string()
    }
}

fn hnum(h: &HeaderMap, k: &str) -> Option<u64> {
    h.get(k).and_then(|v| v.to_str().ok()).and_then(|s| s.trim().parse::<u64>().ok())
}

fn hstr(h: &HeaderMap, k: &str) -> String {
    h.get(k).and_then(|v| v.to_str().ok()).unwrap_or("").to_string()
}

fn age_secs(m: &std::fs::Metadata) -> u64 {
    m.modified().ok().and_then(|t| t.elapsed().ok()).map(|d| d.as_secs()).unwrap_or(0)
}

/// Removes half sent files of this person older than 24 h; answers how many other uploads are still open.
async fn sweep_and_count(user_dir: &str, current: &str) -> usize {
    let mut open = 0usize;
    if let Ok(mut rd) = tokio::fs::read_dir(user_dir).await {
        while let Ok(Some(e)) = rd.next_entry().await {
            let name = e.file_name().to_string_lossy().to_string();
            if !uc::upload_id_ok(&name) {
                continue;
            }
            let stale = e.metadata().await.map(|m| age_secs(&m) > uc::STALE_SECS).unwrap_or(false);
            if stale {
                let _ = tokio::fs::remove_dir_all(e.path()).await;
            } else if name != current {
                open += 1;
            }
        }
    }
    open
}

async fn have_parts(dir: &str, parts: u64) -> Vec<u64> {
    let mut have = Vec::new();
    for i in 0..parts {
        if tokio::fs::metadata(format!("{dir}/{}", uc::part_name(i))).await.is_ok() {
            have.push(i);
        }
    }
    have
}

/// K11.1 ATT-7: the parts of one upload the engine already holds for this person (resume asks this, then sends only the missing ones).
pub async fn stored_parts(uid: &str, id: &str, parts: u64) -> Vec<u64> {
    if !uc::upload_id_ok(id) || parts == 0 || parts > uc::MAX_PARTS {
        return Vec::new();
    }
    have_parts(&format!("{}/.parts/{}/{id}", root(), uc::user_key(uid)), parts).await
}

pub async fn part(headers: HeaderMap, body: Body) -> Resp {
    part_on(headers, body, "http3").await
}

/// E265 calls: answer value or None, never an error to the customer.
async fn e265(f: &str, args: serde_json::Value) -> Option<serde_json::Value> {
    match crate::sb_rpc(f, args).await {
        Ok(v) => {
            if v.get("ok").and_then(|x| x.as_bool()) == Some(false) {
                eprintln!("attachup: {f} refused: {}", v.get("reason").or_else(|| v.get("error")).and_then(|x| x.as_str()).unwrap_or("?"));
            }
            Some(v)
        }
        Err(_) => {
            eprintln!("attachup: {f} not reachable (E265 missing or the database is busy); the upload goes on");
            None
        }
    }
}

/// The company of this upload, by the same door the pipeline asks (mail_attach_ctx).
async fn upload_org(uid: &str, headers: &HeaderMap) -> Option<String> {
    let want = headers.get("x-org-id").and_then(|v| v.to_str().ok()).filter(|s| crate::attach_core::valid_uuid(s)).map(|s| s.to_string());
    let c = crate::sb_rpc("mail_attach_ctx", json!({ "_user": uid, "_org": want })).await.ok()?;
    let org = c.get("org_id").and_then(|x| x.as_str())?.to_string();
    if crate::attach_core::valid_uuid(&org) {
        Some(org)
    } else {
        None
    }
}

/// Sign the newest head of the company chain (Ed25519 AND ML-DSA-65) and keep it; returns the head for the answer.
async fn sign_head(org: &str) -> serde_json::Value {
    let Some(now) = e265("attach_head_text265", json!({ "_org": org })).await else { return serde_json::Value::Null };
    let size = now.get("tree_size").and_then(|x| x.as_i64()).unwrap_or(0);
    let root = now.get("root").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let last512 = now.get("last512").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let text = uc::head_text(org, size, &root, &last512);
    if size <= 0 || now.get("text").and_then(|x| x.as_str()) != Some(text.as_str()) || !uc::sha512_shape_ok(&last512) {
        eprintln!("attachup: the head text of the database differs from the engine's; no head is signed");
        return serde_json::Value::Null;
    }
    let Some(nonce) = uc::head_nonce(&root) else { return serde_json::Value::Null };
    let sig = match crate::ansign_glue::sign_statement(uc::HEAD_PATH, &nonce, text.as_bytes()) {
        Some(s) if uc::sig_shape_ok(&s) => s,
        _ => return json!({ "tree_size": size, "root": root, "last512": last512, "text": text, "sig": null }),
    };
    let _ = e265("attach_head_store265", json!({ "p_org": org, "p_size": size, "p_root": root, "p_last512": last512, "p_sig": sig })).await;
    json!({ "tree_size": size, "root": root, "last512": last512, "text": text, "sig": sig, "nonce": nonce, "path": uc::HEAD_PATH })
}

async fn part_on(headers: HeaderMap, body: Body, road: &'static str) -> Resp {
    let token = match crate::bearer(&headers) {
        Some(t) => t,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", ""),
    };
    let (uid, email) = match crate::auth_user(&token).await {
        Some(x) => x,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", ""),
    };
    // K11.1 ATT-6: appeal evidence rides the same parts road; its own pipeline (evidence_glue) decides who may appeal, never the plan
    let Some(kind) = uc::upload_kind(&hstr(&headers, "x-upload-kind")) else {
        return fail(StatusCode::BAD_REQUEST, "bad_part", "This part of the upload is not valid. Please try again.");
    };
    let plan = crate::sb_rpc("resolve_plan", json!({ "_user_id": uid, "_email": email })).await.ok().and_then(|v| v.as_str().map(str::to_string)).unwrap_or_default();
    if kind == "attachment" && !uc::plan_ok(&plan) {
        return fail(StatusCode::FORBIDDEN, "chunked_not_in_plan", "Attachments are not included in this account.");
    }
    let want_sha = hstr(&headers, "x-part-sha256");
    if !want_sha.is_empty() && !uc::sha_shape_ok(&want_sha) {
        return fail(StatusCode::BAD_REQUEST, "bad_part", "This part of the upload is not valid. Please try again.");
    }
    let id = hstr(&headers, "x-upload-id");
    let (index, parts, total) = (hnum(&headers, "x-part").unwrap_or(u64::MAX), hnum(&headers, "x-parts").unwrap_or(0), hnum(&headers, "x-total-bytes").unwrap_or(0));
    let want = match uc::request_ok(&id, index, parts, total) {
        Ok(n) => n,
        Err("file_too_large") => return fail(StatusCode::PAYLOAD_TOO_LARGE, "file_too_large", "This file is larger than your plan allows."),
        Err("empty_file") => return fail(StatusCode::UNPROCESSABLE_ENTITY, "empty_file", "This file is empty."),
        Err(code) => return fail(StatusCode::BAD_REQUEST, code, "This part of the upload is not valid. Please try again."),
    };
    // K11.1 ATT-6: appeal evidence is checked BEFORE a byte is written, by the same door the evidence pipeline asks (appeal_evidence_ctx): only a person
    // who may appeal, with room for one more file, within the evidence size; nobody else can park parts in the staging folder.
    if kind == "evidence" {
        let c = crate::sb_rpc("appeal_evidence_ctx", json!({ "_user": uid })).await.unwrap_or_default();
        let max_files = c.get("max_files").and_then(|v| v.as_u64()).unwrap_or(5);
        let cap = c.get("max_file_bytes").and_then(|v| v.as_u64()).unwrap_or(0);
        if c.get("eligible").and_then(|v| v.as_bool()) != Some(true) {
            return fail(StatusCode::FORBIDDEN, "nothing_to_appeal", "There is nothing to appeal on this account.");
        }
        if c.get("staged_files").and_then(|v| v.as_u64()).unwrap_or(0) >= max_files {
            return fail(StatusCode::CONFLICT, "too_many_files", "You have added the most files allowed.");
        }
        if cap == 0 || total > cap {
            return (StatusCode::PAYLOAD_TOO_LARGE, axum::Json(json!({ "error": { "code": "file_too_large", "message": "This file is too large to upload.", "limit_bytes": cap } }))).into_response();
        }
    }
    // K11.1 ATT-33: the package cap from the E201 package facts, asked BEFORE a byte is written (the database begin door refuses it again)
    if kind == "attachment" {
        if let Some(cap) = crate::attroad_glue::package_cap(&plan).await {
            if total > cap {
                return (StatusCode::PAYLOAD_TOO_LARGE, axum::Json(json!({ "error": { "code": "file_too_large", "message": "This file is larger than your plan allows.", "limit_bytes": cap } }))).into_response();
            }
        }
    }
    let name = crate::attach_core::pct_decode(&hstr(&headers, "x-file-name"));
    let mime = hstr(&headers, "x-file-type");
    let user_dir = format!("{}/.parts/{}", root(), uc::user_key(&uid));
    let dir = format!("{user_dir}/{id}");
    if tokio::fs::create_dir_all(&dir).await.is_err() {
        return fail(StatusCode::SERVICE_UNAVAILABLE, "storage_unavailable", "File storage is not available right now. Try again shortly.");
    }
    if sweep_and_count(&user_dir, &id).await >= uc::MAX_OPEN_UPLOADS {
        let _ = tokio::fs::remove_dir(&dir).await;
        return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_uploads", "Finish or remove your other large uploads first.");
    }
    // the first part writes the meta line; every later part must carry the same numbers and name
    let meta = format!("{}{}", uc::meta_line(total, parts, &name, &mime), if kind == "evidence" { "|evidence" } else { "" });
    let meta_path = format!("{dir}/meta");
    match tokio::fs::read_to_string(&meta_path).await {
        Ok(m) if m != meta => return fail(StatusCode::CONFLICT, "upload_mismatch", "This part belongs to another file. Start the upload again."),
        Ok(_) => {}
        Err(_) => {
            if tokio::fs::write(&meta_path, &meta).await.is_err() {
                return fail(StatusCode::SERVICE_UNAVAILABLE, "storage_unavailable", "Could not write the upload.");
            }
        }
    }

    // K11.1 ATT-9 / ATT-22: the upload row for EVERY package (E279 sends an upload E265 accepts to E265 unchanged, every other one to its own
    // rows beside it; the same company chain and signed heads). Idempotent: the first part writes it, every later part answers "same".
    // ATT-33: the size cap of the package comes from the E201 package facts in the database; a refusal there stops the upload here.
    let org = if kind == "attachment" { upload_org(&uid, &headers).await } else { None };
    if let Some(o) = &org {
        if let Some(b) = e265(
            "attach_upload_begin279",
            json!({ "p_user": uid, "p_org": o, "p_upload": id, "p_total": total, "p_parts": parts, "p_name": name, "p_mime": mime.to_lowercase(), "p_road": road, "p_plan": plan }),
        )
        .await
        {
            if b.get("ok").and_then(|x| x.as_bool()) == Some(false) {
                let why = b.get("reason").and_then(|x| x.as_str()).unwrap_or("");
                if why == "file_too_large" {
                    let _ = tokio::fs::remove_dir_all(&dir).await;
                    let lim = b.get("limit_bytes").and_then(|x| x.as_u64()).unwrap_or(0);
                    return (StatusCode::PAYLOAD_TOO_LARGE, axum::Json(json!({ "error": { "code": "file_too_large", "message": "This file is larger than your plan allows.", "limit_bytes": lim } }))).into_response();
                }
                if why == "too_many_uploads" {
                    return fail(StatusCode::TOO_MANY_REQUESTS, "too_many_uploads", "Finish or remove your other uploads first.");
                }
            }
        }
    }

    // ── the part: streamed to a temporary name, exact size, then renamed into place (a broken part never counts) ──
    let tmp = format!("{dir}/{}.tmp", uc::part_name(index));
    let mut f = match tokio::fs::File::create(&tmp).await {
        Ok(f) => f,
        Err(_) => return fail(StatusCode::SERVICE_UNAVAILABLE, "storage_unavailable", "Could not write the upload."),
    };
    let mut got: u64 = 0;
    let mut hasher = Sha256::new();
    let mut hasher512 = Sha512::new();
    let mut stream = body.into_data_stream();
    let mut problem: Option<Resp> = None;
    loop {
        let next = match tokio::time::timeout(Duration::from_secs(30), stream.next()).await {
            Ok(n) => n,
            Err(_) => {
                problem = Some(fail(StatusCode::REQUEST_TIMEOUT, "upload_stalled", "The upload stalled. It will try again."));
                break;
            }
        };
        let chunk = match next {
            None => break,
            Some(Ok(b)) => b,
            Some(Err(_)) => {
                problem = Some(fail(StatusCode::BAD_REQUEST, "upload_aborted", "The upload was interrupted. It will try again."));
                break;
            }
        };
        got += chunk.len() as u64;
        if got > want {
            problem = Some(fail(StatusCode::BAD_REQUEST, "bad_part", "This part is larger than it should be."));
            break;
        }
        hasher.update(&chunk);
        hasher512.update(&chunk);
        if f.write_all(&chunk).await.is_err() {
            problem = Some(fail(StatusCode::SERVICE_UNAVAILABLE, "storage_unavailable", "Could not write the upload."));
            break;
        }
    }
    let flushed = f.flush().await.is_ok() && f.sync_all().await.is_ok();
    drop(f);
    if problem.is_none() && (!flushed || got != want) {
        problem = Some(fail(StatusCode::BAD_REQUEST, "bad_part", "This part did not arrive whole. It will try again."));
    }
    let part256 = uc::hex(&hasher.finalize());
    let part512 = uc::hex(&hasher512.finalize());
    if problem.is_none() && !want_sha.is_empty() && part256 != want_sha {
        problem = Some(fail(StatusCode::BAD_REQUEST, "part_hash_mismatch", "This part arrived damaged. It will try again."));
    }
    if let Some(p) = problem {
        let _ = tokio::fs::remove_file(&tmp).await;
        return p;
    }
    if tokio::fs::rename(&tmp, format!("{dir}/{}", uc::part_name(index))).await.is_err() {
        let _ = tokio::fs::remove_file(&tmp).await;
        return fail(StatusCode::SERVICE_UNAVAILABLE, "storage_unavailable", "Could not write the upload.");
    }

    // E265: the part line (size, SHA-256 AND SHA-512, road); a stored part with other bytes is refused there and logged
    if org.is_some() {
        let _ = e265(
            "attach_part_record279",
            json!({ "p_user": uid, "p_upload": id, "p_idx": index, "p_size": got, "p_sha256": part256, "p_sha512": part512, "p_road": road }),
        )
        .await;
    }

    let have = have_parts(&dir, parts).await;
    let miss = uc::missing(parts, &have);
    if !miss.is_empty() {
        return crate::ok(json!({ "done": false, "received": have.len(), "parts": parts, "missing": miss })).into_response();
    }

    // ── every part is here: one joiner only (a second request for the same file waits for the first) ──
    let lock = format!("{dir}/assemble.lock");
    if tokio::fs::OpenOptions::new().write(true).create_new(true).open(&lock).await.is_err() {
        return fail(StatusCode::CONFLICT, "assembling", "The file is being checked. Please wait.");
    }
    let mut sum: u64 = 0;
    for i in 0..parts {
        sum += tokio::fs::metadata(format!("{dir}/{}", uc::part_name(i))).await.map(|m| m.len()).unwrap_or(0);
    }
    if sum != total {
        let _ = tokio::fs::remove_dir_all(&dir).await;
        return fail(StatusCode::BAD_REQUEST, "upload_mismatch", "The parts did not add up. Start the upload again.");
    }
    if org.is_some() {
        let _ = e265("attach_upload_assemble279", json!({ "p_user": uid, "p_upload": id })).await;
    }
    // the parts become ONE stream (read in 64 KiB pieces, in order) for the existing pipeline; the whole file is hashed on the way
    let (tx, rx) = tokio::sync::mpsc::channel::<Result<Bytes, std::io::Error>>(8);
    let (htx, hrx) = tokio::sync::oneshot::channel::<(String, String)>();
    let feed_dir = dir.clone();
    tokio::spawn(async move {
        let mut w256 = Sha256::new();
        let mut w512 = Sha512::new();
        for i in 0..parts {
            let mut pf = match tokio::fs::File::open(format!("{feed_dir}/{}", uc::part_name(i))).await {
                Ok(f) => f,
                Err(e) => {
                    let _ = tx.send(Err(e)).await;
                    return;
                }
            };
            let mut buf = vec![0u8; 64 * 1024];
            loop {
                match pf.read(&mut buf).await {
                    Ok(0) => break,
                    Ok(n) => {
                        w256.update(&buf[..n]);
                        w512.update(&buf[..n]);
                        if tx.send(Ok(Bytes::copy_from_slice(&buf[..n]))).await.is_err() {
                            return;
                        }
                    }
                    Err(e) => {
                        let _ = tx.send(Err(e)).await;
                        return;
                    }
                }
            }
        }
        let _ = htx.send((uc::hex(&w256.finalize()), uc::hex(&w512.finalize())));
    });
    let mut h = HeaderMap::new();
    for k in ["authorization", "x-file-name", "x-file-type", "x-org-id"] {
        if let Some(v) = headers.get(k) {
            h.insert(k, v.clone());
        }
    }
    if let Ok(v) = HeaderValue::from_str(&total.to_string()) {
        h.insert(header::CONTENT_LENGTH, v);
    }
    let whole = Body::from_stream(tokio_stream::wrappers::ReceiverStream::new(rx));
    let answer = if kind == "evidence" { crate::evidence_glue::upload(h, whole).await } else { crate::attach_glue::upload(h, whole).await };
    let _ = tokio::fs::remove_dir_all(&dir).await;
    let Some(org) = org else { return answer };
    // ── E265 close: done with the file hashes and the root, or failed with a closed reason; then the signed head ──
    let status = answer.status();
    let raw = axum::body::to_bytes(answer.into_body(), 1 << 20).await.unwrap_or_default();
    let Ok(mut v) = serde_json::from_slice::<serde_json::Value>(&raw) else {
        return (status, [(header::CONTENT_TYPE, "application/json")], raw).into_response();
    };
    let att = v.pointer("/result/data/id").and_then(|x| x.as_str()).filter(|s| crate::attach_core::valid_uuid(s)).map(str::to_string);
    if status == StatusCode::OK && att.is_some() {
        if let Ok((f256, f512)) = hrx.await {
            if let Some(fin) = e265("attach_upload_finish279", json!({ "p_user": uid, "p_upload": id, "p_file_sha256": f256, "p_file_sha512": f512, "p_attachment": att })).await {
                if fin.get("ok").and_then(|x| x.as_bool()) == Some(true) {
                    let leaves: Vec<String> = fin.get("leaves").and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|s| s.as_str().map(str::to_string)).collect()).unwrap_or_default();
                    let root = fin.get("root").and_then(|x| x.as_str()).unwrap_or("").to_string();
                    // the engine works the root out again from the part hashes the database kept: both must agree
                    let agree = uc::mth(&leaves).as_deref() == Some(root.as_str());
                    if !agree {
                        eprintln!("attachup: the database root and the engine root differ for one upload; no head is signed");
                    }
                    let head = if agree { sign_head(&org).await } else { serde_json::Value::Null };
                    if let Some(d) = v.pointer_mut("/result/data").and_then(|d| d.as_object_mut()) {
                        d.insert(
                            "manifest".into(),
                            json!({ "upload": id, "root": root, "parts": leaves, "file_sha256": f256, "file_sha512": f512, "seq": fin.get("seq"), "agree": agree, "head": head }),
                        );
                    }
                }
            }
        }
    } else if !status.is_success() {
        let code = v.pointer("/error/code").or_else(|| v.get("code")).or_else(|| v.get("error")).and_then(|x| x.as_str()).unwrap_or("");
        let _ = e265("attach_upload_fail279", json!({ "p_user": uid, "p_upload": id, "p_reason": uc::fail_reason(code) })).await;
        let _ = sign_head(&org).await;
    }
    (status, axum::Json(v)).into_response()
}

// ── WebTransport (QUIC) road: /wt/upload, one bidirectional stream per part, parts in parallel ──
// Stream = [4 bytes header length][JSON header][part bytes][finish]; answer = {"status":n,"body":{...}}.
// The header carries the same fields as the HTTP headers, so BOTH roads run the very same `part` function above.

pub fn wt_wants(path: &str) -> bool {
    uc::wt_path(path)
}

pub async fn wt_serve(request: wtransport::endpoint::SessionRequest) {
    let Ok(conn) = request.accept().await else { return };
    let gate = std::sync::Arc::new(tokio::sync::Semaphore::new(uc::WT_STREAMS));
    loop {
        let (send, recv) = match tokio::time::timeout(Duration::from_secs(120), conn.accept_bi()).await {
            Ok(Ok(s)) => s,
            _ => break,
        };
        let Ok(permit) = gate.clone().acquire_owned().await else { break };
        tokio::spawn(async move {
            wt_stream(send, recv).await;
            drop(permit);
        });
    }
}

async fn wt_header(recv: &mut wtransport::RecvStream) -> Option<HeaderMap> {
    let mut len = [0u8; 4];
    recv.read_exact(&mut len).await.ok()?;
    let n = u32::from_be_bytes(len) as usize;
    if n == 0 || n > uc::WT_HEADER_MAX {
        return None;
    }
    let mut buf = vec![0u8; n];
    recv.read_exact(&mut buf).await.ok()?;
    let v: serde_json::Value = serde_json::from_slice(&buf).ok()?;
    let mut h = HeaderMap::new();
    for k in ["authorization", "x-upload-id", "x-part", "x-parts", "x-total-bytes", "x-file-name", "x-file-type", "x-org-id", "x-part-sha256", "x-upload-kind"] {
        if let Some(s) = v.get(k).and_then(|x| x.as_str()) {
            h.insert(k, HeaderValue::from_str(s).ok()?);
        }
    }
    Some(h)
}

async fn wt_stream(mut send: wtransport::SendStream, mut recv: wtransport::RecvStream) {
    let headers = match tokio::time::timeout(Duration::from_secs(15), wt_header(&mut recv)).await {
        Ok(Some(h)) => h,
        _ => return,
    };
    let (tx, rx) = tokio::sync::mpsc::channel::<Result<Bytes, std::io::Error>>(8);
    tokio::spawn(async move {
        let mut buf = vec![0u8; 64 * 1024];
        loop {
            match recv.read(&mut buf).await {
                Ok(Some(n)) => {
                    if tx.send(Ok(Bytes::copy_from_slice(&buf[..n]))).await.is_err() {
                        return;
                    }
                }
                Ok(None) => return,
                Err(e) => {
                    let _ = tx.send(Err(std::io::Error::other(e.to_string()))).await;
                    return;
                }
            }
        }
    });
    let answer = part_on(headers, Body::from_stream(tokio_stream::wrappers::ReceiverStream::new(rx)), "webtransport").await;
    let status = answer.status().as_u16();
    let body = axum::body::to_bytes(answer.into_body(), 1 << 20).await.unwrap_or_default();
    let body: serde_json::Value = serde_json::from_slice(&body).unwrap_or(serde_json::Value::Null);
    let out = json!({ "status": status, "body": body }).to_string();
    let _ = send.write_all(out.as_bytes()).await;
    let _ = send.finish().await;
}
