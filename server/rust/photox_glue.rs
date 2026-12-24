// photox_glue — the doors of the awam profile photo vault (SQL E272), Rust PRIMARY, every package, every member of a company.
//   me.photo.put       AUTH {request_id, mime, big_b64, small_b64}  -> both sizes read again from their own bytes (720 and 192), both scanned by ClamAV (fail closed), then SQL
//   me.photo.remove    AUTH {request_id}
//   me.photo.get       AUTH {owner?, size: big|small}                -> the picture with its SHA-256 AND SHA-512; a stranger gets {photo:false}, the same as "no photo"
//   me.photo.meta      AUTH {}                                       -> version, photo yes/no, designation
//   me.photo.team      AUTH {org_id?}                                -> the active colleagues of the person's company (name, designation, version, photo yes/no)
//   me.photo.receipt   AUTH {version}                                -> the chain text and both hashes, so the device rebuilds them itself
//   me.photo.history   AUTH {}  /  me.photo.export AUTH {}           -> the person's own versions / everything of his
//   me.designation.set AUTH {designation, request_id}                -> the designation shown under the photo
//   me.designation.history AUTH {}
// Every answer travels the signed me. area (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal; WebTransport first, signed HTTP/3 fallback) and the browser's Rust WASM
// kernel checks it; for a picture the kernel ALSO recomputes the SHA-256 and the SHA-512 of the bytes before one pixel is drawn.
// Tokio: the two ClamAV scans run at the same time (tokio::join!), each with its own time limit; a scanner that does not answer = nothing is saved (never a false "clean").

use crate::photox_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncWriteExt};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn sv<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("")
}

fn refused(why: &str) -> Resp {
    let st = StatusCode::from_u16(c::why_status(why)).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR);
    fail(st, why, c::why_words(why))
}

fn clamd_addr() -> String {
    let v = crate::env_var("CLAMD_ADDR");
    if v.is_empty() { "127.0.0.1:3310".to_string() } else { v }
}

#[derive(Debug, PartialEq, Eq)]
enum Scan {
    Clean,
    Infected,
    NoAnswer,
}

/// clamd INSTREAM of bytes already in memory (a photo is at most 480 KiB). No answer, an error or a timeout = NoAnswer, never Clean.
async fn scan_bytes(b: &[u8]) -> Scan {
    scan_bytes_at(&clamd_addr(), b).await
}

async fn scan_bytes_at(addr: &str, b: &[u8]) -> Scan {
    let run = async {
        let mut s = tokio::net::TcpStream::connect(addr).await.ok()?;
        s.write_all(b"zINSTREAM\0").await.ok()?;
        for chunk in b.chunks(64 * 1024) {
            s.write_all(&(chunk.len() as u32).to_be_bytes()).await.ok()?;
            s.write_all(chunk).await.ok()?;
        }
        s.write_all(&0u32.to_be_bytes()).await.ok()?;
        let mut reply = Vec::new();
        s.read_to_end(&mut reply).await.ok()?;
        Some(String::from_utf8_lossy(&reply).trim_matches(|ch: char| ch == '\0' || ch.is_whitespace()).to_string())
    };
    match tokio::time::timeout(Duration::from_secs(20), run).await {
        Ok(Some(t)) if t.ends_with("OK") && !t.contains("FOUND") => Scan::Clean,
        Ok(Some(t)) if t.ends_with("FOUND") => Scan::Infected,
        _ => Scan::NoAnswer,
    }
}

async fn db(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) => Ok(v),
        Err(raw) => {
            if raw.contains("PGRST202") || raw.contains("does not exist") {
                return Err(fail(StatusCode::SERVICE_UNAVAILABLE, "photo_not_ready", "Photos are being set up. Please try again in a few minutes."));
            }
            eprintln!("photox: door {func} failed: {}", raw.chars().take(300).collect::<String>());
            Err(fail(StatusCode::SERVICE_UNAVAILABLE, "photo_unavailable", "Photos are not available right now. Please try again in a minute."))
        }
    }
}

/// An SQL answer: {why} = a refusal (status and plain words), anything else is passed on.
fn answer(v: Value) -> Resp {
    if let Some(w) = v.get("why").and_then(|x| x.as_str()) {
        return refused(w);
    }
    crate::ok(v).into_response()
}

async fn report(uid: &str, why: &str) {
    let _ = crate::sb_rpc("account_photo_refused272", json!({ "p_user": uid, "p_why": why })).await;
}

async fn put(uid: &str, input: &Value) -> Resp {
    let rid = sv(input, "request_id");
    let mime = sv(input, "mime");
    if !c::request_id_ok(rid) {
        report(uid, "bad_input").await;
        return refused("bad_input");
    }
    let (big, small) = match (c::b64_decode(sv(input, "big_b64")), c::b64_decode(sv(input, "small_b64"))) {
        (Some(b), Some(s)) => (b, s),
        _ => {
            report(uid, "bad_input").await;
            return refused("bad_input");
        }
    };
    if let Err(r) = c::check_pair(mime, &big, &small) {
        report(uid, r.code()).await;
        return refused(r.code());
    }
    let (sb, ss) = tokio::join!(scan_bytes(&big), scan_bytes(&small));
    if sb == Scan::Infected || ss == Scan::Infected {
        report(uid, "infected").await;
        return refused("infected");
    }
    if sb != Scan::Clean || ss != Scan::Clean {
        report(uid, "scanner_unavailable").await;
        return refused("scanner_unavailable");
    }
    match db(
        "account_photo_put272",
        json!({ "p_user": uid, "p_request": rid, "p_mime": mime, "p_big_b64": sv(input, "big_b64"), "p_small_b64": sv(input, "small_b64"), "p_scan": "clamav_clean" }),
    )
    .await
    {
        Ok(v) => answer(v),
        Err(r) => r,
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, _email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    let r = match proc {
        "me.photo.put" => return put(&uid, input).await,
        "me.photo.remove" => {
            let rid = sv(input, "request_id");
            if !c::request_id_ok(rid) {
                return refused("bad_input");
            }
            db("account_photo_remove272", json!({ "p_user": uid, "p_request": rid })).await
        }
        "me.photo.get" => {
            let owner = match sv(input, "owner") {
                "" => uid.clone(),
                o if c::uuid_ok(o) => o.to_string(),
                _ => return refused("bad_input"),
            };
            let size = match sv(input, "size") {
                "" | "small" => "small",
                "big" => "big",
                _ => return refused("bad_input"),
            };
            db("account_photo_get272", json!({ "p_viewer": uid, "p_owner": owner, "p_size": size })).await
        }
        "me.photo.meta" => db("account_photo_meta272", json!({ "p_user": uid })).await,
        "me.photo.history" => db("account_photo_history272", json!({ "p_user": uid })).await,
        "me.photo.export" => db("account_photo_export272", json!({ "p_user": uid })).await,
        "me.designation.history" => db("account_designation_history272", json!({ "p_user": uid })).await,
        "me.photo.receipt" => {
            let v = match input.get("version").and_then(|x| x.as_i64()) {
                Some(n) if (1..=1_000_000).contains(&n) => n,
                _ => return refused("bad_input"),
            };
            db("account_photo_receipt272", json!({ "p_user": uid, "p_version": v })).await
        }
        "me.photo.team" => {
            let me = match crate::mail_identity(token, sv(input, "org_id")).await {
                Ok(m) => m,
                Err((s, code, _)) => return fail(s, code, "Your company could not be read. Please try again."),
            };
            db("account_photo_team272", json!({ "p_viewer": uid, "p_org": me.org_id })).await
        }
        "me.designation.set" => {
            let rid = sv(input, "request_id");
            if !c::request_id_ok(rid) {
                return refused("bad_input");
            }
            let t = match c::designation_clean(sv(input, "designation")) {
                Some(t) => t,
                None => return refused("bad_designation"),
            };
            db("account_designation_set272", json!({ "p_user": uid, "p_title": t, "p_request": rid })).await
        }
        _ => return fail(StatusCode::NOT_FOUND, "unknown_proc", ""),
    };
    match r {
        Ok(v) => answer(v),
        Err(resp) => resp,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn no_scanner_is_never_clean() {
        assert_eq!(scan_bytes_at("127.0.0.1:9", b"hello").await, Scan::NoAnswer);
    }

    #[tokio::test]
    async fn a_scanner_answer_is_read_right() {
        let l = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = l.local_addr().unwrap().to_string();
        let srv = tokio::spawn(async move {
            for reply in [&b"stream: OK\0"[..], &b"stream: Eicar-Test-Signature FOUND\0"[..]] {
                let (mut s, _) = l.accept().await.unwrap();
                let mut buf = vec![0u8; 4096];
                let _ = s.read(&mut buf).await;
                let _ = tokio::time::sleep(Duration::from_millis(20)).await;
                s.write_all(reply).await.unwrap();
            }
        });
        assert_eq!(scan_bytes_at(&addr, b"photo bytes").await, Scan::Clean);
        assert_eq!(scan_bytes_at(&addr, b"photo bytes").await, Scan::Infected);
        srv.await.unwrap();
    }

    #[test]
    fn every_door_is_owned_and_in_the_signed_me_area() {
        for p in c::PROCS {
            assert!(owns(p));
            assert!(p.starts_with("me."), "{p} must travel the signed me. area");
        }
    }
}
