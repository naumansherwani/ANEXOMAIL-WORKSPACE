// attachup (his 23 Dec 2026 02:18 list, 02:5x word): POST /file/attach/part, the 250 MB upload in parts of 8 MiB with resume.
// Each part is checked (owner, numbers, exact size), written to a private staging folder of the person and renamed into place
// only when it is whole. When the last missing part arrives the parts are joined into ONE stream and handed to the existing
// attach pipeline (attach_glue::upload), so the plan cap, the type policy, the ClamAV scan, the SHA-256 and the register are
// exactly the same as for a small file. The staging folder is removed afterwards; old half sent files are removed after 24 h.

use crate::attachup_core as uc;
use axum::{
    body::{Body, Bytes},
    http::{header, HeaderMap, HeaderValue, StatusCode},
    response::IntoResponse,
};
use serde_json::json;
use sha2::{Digest, Sha256};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio_stream::StreamExt;

type Resp = axum::response::Response;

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

pub async fn part(headers: HeaderMap, body: Body) -> Resp {
    let token = match crate::bearer(&headers) {
        Some(t) => t,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", ""),
    };
    let (uid, email) = match crate::auth_user(&token).await {
        Some(x) => x,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", ""),
    };
    let plan = crate::sb_rpc("resolve_plan", json!({ "_user_id": uid, "_email": email })).await.ok().and_then(|v| v.as_str().map(str::to_string)).unwrap_or_default();
    if !uc::plan_ok(&plan) {
        return fail(StatusCode::FORBIDDEN, "chunked_not_in_plan", "Large uploads in parts are included from Business.");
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
    let meta = uc::meta_line(total, parts, &name, &mime);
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

    // ── the part: streamed to a temporary name, exact size, then renamed into place (a broken part never counts) ──
    let tmp = format!("{dir}/{}.tmp", uc::part_name(index));
    let mut f = match tokio::fs::File::create(&tmp).await {
        Ok(f) => f,
        Err(_) => return fail(StatusCode::SERVICE_UNAVAILABLE, "storage_unavailable", "Could not write the upload."),
    };
    let mut got: u64 = 0;
    let mut hasher = Sha256::new();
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
    if problem.is_none() && !want_sha.is_empty() && uc::hex(&hasher.finalize()) != want_sha {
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
    // the parts become ONE stream (read in 64 KiB pieces, in order) for the existing pipeline
    let (tx, rx) = tokio::sync::mpsc::channel::<Result<Bytes, std::io::Error>>(8);
    let feed_dir = dir.clone();
    tokio::spawn(async move {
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
    let answer = crate::attach_glue::upload(h, whole).await;
    let _ = tokio::fs::remove_dir_all(&dir).await;
    answer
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
    for k in ["authorization", "x-upload-id", "x-part", "x-parts", "x-total-bytes", "x-file-name", "x-file-type", "x-org-id", "x-part-sha256"] {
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
    let answer = part(headers, Body::from_stream(tokio_stream::wrappers::ReceiverStream::new(rx))).await;
    let status = answer.status().as_u16();
    let body = axum::body::to_bytes(answer.into_body(), 1 << 20).await.unwrap_or_default();
    let body: serde_json::Value = serde_json::from_slice(&body).unwrap_or(serde_json::Value::Null);
    let out = json!({ "status": status, "body": body }).to_string();
    let _ = send.write_all(out.as_bytes()).await;
    let _ = send.finish().await;
}
