// orgexp_glue: the Org one-click export (P7.2 AW-DX, SQL E277).
// Road: WebTransport primary, HTTP/3 fallback (SQL E275). The ticket door org.export.ticket lives in the signed org. area, so its answer
// carries Ed25519 AND ML-DSA-65 plus HMAC and is checked by the browser WASM kernel. The download GET /rpc/org.export.download?t=<ticket>
// takes a one-use ticket (never a Bearer in the address), streams a ZIP page by page (1000 rows), and ends with manifest.json
// (rows, bytes, SHA-256 and SHA-512 per file) and receipt.json signed Ed25519 AND ML-DSA-65. A failed page: no receipt, job failed.
// Rust + Tokio + Axum is only the engine.
use crate::export_core::ZipStream;
use crate::orgexp_core as c;
use axum::{
    body::{Body, Bytes},
    extract::Request,
    http::{Method, StatusCode},
    middleware::Next,
    response::IntoResponse,
};
use serde_json::{json, Value};
use sha2::{Digest, Sha256, Sha512};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str) -> Resp {
    crate::err(s, code, c::words(code)).into_response()
}

fn hx(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

fn status_of(code: &str) -> StatusCode {
    match code {
        "owner_only" | "plan_refused" => StatusCode::FORBIDDEN,
        "too_many_exports" => StatusCode::TOO_MANY_REQUESTS,
        "ticket_invalid" | "ticket_used" | "ticket_expired" => StatusCode::GONE,
        "bad_request" => StatusCode::BAD_REQUEST,
        _ => StatusCode::INTERNAL_SERVER_ERROR,
    }
}

async fn door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Err(_) => {
            eprintln!("orgexp: door {func} failed");
            Err(fail(StatusCode::INTERNAL_SERVER_ERROR, "export_failed"))
        }
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => Ok(v),
        Ok(v) => {
            let code = v.get("error").and_then(|x| x.as_str()).unwrap_or("export_failed").to_string();
            Err(fail(status_of(&code), &code))
        }
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if proc != "org.export.ticket" {
        return fail(StatusCode::NOT_FOUND, "unknown_proc");
    }
    let ctx = match crate::orgx_glue::ctx(token, input).await {
        Ok(x) => x,
        Err(r) => return r,
    };
    match door("org_full_export_ticket277", json!({ "p_org": ctx.org, "p_actor": ctx.id, "p_ip": null })).await {
        Ok(v) => crate::ok(json!({
            "job": v.get("job"), "ticket": v.get("ticket"), "expires_in_s": v.get("expires_in_s"),
            "download": "/rpc/org.export.download", "kinds": v.get("kinds")
        }))
        .into_response(),
        Err(r) => r,
    }
}

pub async fn mw(req: Request, next: Next) -> Resp {
    if req.uri().path() == "/rpc/org.export.download" && req.method() == Method::GET {
        let q = req.uri().query().unwrap_or("");
        let t = q.split('&').find_map(|kv| kv.strip_prefix("t=")).unwrap_or("").to_string();
        if !c::ticket_ok(&t) {
            return fail(StatusCode::GONE, "ticket_invalid");
        }
        return download(t).await;
    }
    next.run(req).await
}

async fn download(ticket: String) -> Resp {
    let job = match door("org_full_export_redeem277", json!({ "p_ticket": ticket })).await {
        Ok(v) => v,
        Err(r) => return r,
    };
    let job_id = job.get("job").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let org = job.get("org").and_then(|x| x.as_str()).unwrap_or("").to_string();
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let (tx, rx) = tokio::sync::mpsc::channel::<Result<Bytes, std::io::Error>>(4);
    tokio::spawn(async move {
        let mut zip = ZipStream::new();
        let mut manifest: Vec<Value> = vec![];
        let mut counts: Vec<(String, u64)> = vec![];
        let mut broken: Option<&'static str> = None;
        'kinds: for kind in c::KINDS {
            let name = c::file_name(kind).unwrap_or_default();
            let mut h256 = Sha256::new();
            let mut h512 = Sha512::new();
            let (mut rows, mut bytes) = (0u64, 0u64);
            if tx.send(Ok(Bytes::from(zip.begin_file(&name, now)))).await.is_err() {
                broken = Some("stream_broken");
                break;
            }
            let (mut after_ts, mut after_id): (Value, Value) = (Value::Null, Value::Null);
            loop {
                let page = match crate::sb_rpc("org_full_export_page277",
                    json!({ "p_job": job_id, "p_kind": kind, "p_after_ts": after_ts, "p_after_id": after_id, "p_limit": c::PAGE })).await {
                    Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => v,
                    _ => { broken = Some("page_failed"); break 'kinds; }
                };
                let list = page.get("rows").and_then(|x| x.as_array()).cloned().unwrap_or_default();
                let mut chunk = Vec::new();
                for r in &list {
                    chunk.extend_from_slice(r.to_string().as_bytes());
                    chunk.push(b'\n');
                }
                if zip.would_exceed(chunk.len() as u64) {
                    broken = Some("engine_refused");
                    break 'kinds;
                }
                h256.update(&chunk);
                h512.update(&chunk);
                zip.account(&chunk);
                rows += list.len() as u64;
                bytes += chunk.len() as u64;
                if !chunk.is_empty() && tx.send(Ok(Bytes::from(chunk))).await.is_err() {
                    broken = Some("stream_broken");
                    break 'kinds;
                }
                if (list.len() as i64) < c::PAGE {
                    break;
                }
                let last = page.get("last").cloned().unwrap_or(Value::Null);
                after_ts = last.get("ts").cloned().unwrap_or(Value::Null);
                after_id = last.get("id").cloned().unwrap_or(Value::Null);
            }
            if tx.send(Ok(Bytes::from(zip.end_file()))).await.is_err() {
                broken = Some("stream_broken");
                break;
            }
            manifest.push(json!({ "file": name, "rows": rows, "bytes": bytes, "sha256": hx(&h256.finalize()), "sha512": hx(&h512.finalize()) }));
            counts.push((kind.to_string(), rows));
        }
        if let Some(why) = broken {
            let _ = crate::sb_rpc("org_full_export_fail277", json!({ "p_job": job_id, "p_reason": why })).await;
            let _ = tx.send(Err(std::io::Error::other("export stopped"))).await;
            return;
        }
        let man = serde_json::to_vec_pretty(&json!({ "job": job_id, "org": org, "files": manifest })).unwrap_or_default();
        let (m256, m512) = (hx(&Sha256::digest(&man)), hx(&Sha512::digest(&man)));
        let text = c::receipt_text(&job_id, &org, &m256, &m512, &counts);
        let sig = match crate::ansign_glue::sign_statement(c::RECEIPT_PATH, &c::nonce_of(&m256), text.as_bytes()) {
            Some(s) => s,
            None => {
                let _ = crate::sb_rpc("org_full_export_fail277", json!({ "p_job": job_id, "p_reason": "engine_refused" })).await;
                let _ = tx.send(Err(std::io::Error::other("no signing keys"))).await;
                return;
            }
        };
        let receipt = serde_json::to_vec_pretty(&json!({ "text": text, "signature": sig, "path": c::RECEIPT_PATH, "nonce": c::nonce_of(&m256),
            "alg": "ed25519+ml-dsa-65", "check": "anexomail.com/rpc/answer-keys" })).unwrap_or_default();
        let counts_json: serde_json::Map<String, Value> = counts.iter().map(|(k, n)| (k.clone(), json!(n))).collect();
        if !matches!(crate::sb_rpc("org_full_export_finish277", json!({ "p_job": job_id, "p_counts": Value::Object(counts_json),
            "p_sha256": m256, "p_sha512": m512, "p_sig": sig })).await, Ok(ref v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true)) {
            let _ = tx.send(Err(std::io::Error::other("finish refused"))).await;
            return;
        }
        for (name, data) in [("manifest.json", man), ("receipt.json", receipt),
            ("README.txt", b"Anexomail company export. Each .jsonl file holds every row, one per line. manifest.json lists rows, bytes, SHA-256 and SHA-512 of every file. receipt.json is signed with Ed25519 and ML-DSA-65.\n".to_vec())] {
            let mut part = zip.begin_file(name, now);
            zip.account(&data);
            part.extend_from_slice(&data);
            part.extend_from_slice(&zip.end_file());
            if tx.send(Ok(Bytes::from(part))).await.is_err() {
                return;
            }
        }
        let _ = tx.send(Ok(Bytes::from(zip.finish()))).await;
    });
    axum::http::Response::builder()
        .status(StatusCode::OK)
        .header("content-type", "application/zip")
        .header("content-disposition", format!("attachment; filename=\"{}\"", c::zip_name("company", now)))
        .header("cache-control", "no-store")
        .header("x-content-type-options", "nosniff")
        .body(Body::from_stream(tokio_stream::wrappers::ReceiverStream::new(rx)))
        .unwrap_or_else(|_| fail(StatusCode::INTERNAL_SERVER_ERROR, "export_failed"))
}
