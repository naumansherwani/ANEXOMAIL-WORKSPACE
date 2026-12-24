// ============================================================================
// livesse_glue.rs — P5 (his 24 Dec 2026 21:27 PKT word): GET /rpc/live.stream = the HTTP/3 event stream of the org hub (events_glue),
// used ONLY when WebTransport cannot open. Same hub, same listener cap (64 per org), same topics, same frames as the WebTransport road.
//
//   * Sign-in: Authorization: Bearer <session> (never a token in the URL). mail_identity decides the org (any signed-in org member,
//     never decided by plan, like events_glue::serve).
//   * Resume: Last-Event-ID "<epoch>.<seq>" (livesse_core::decide): replay from the hub's ring, else ONE resync frame.
//   * Every 25 s a comment line keeps the line alive; every 5 min the sign-in is checked again (ended = a final error frame, the stream closes).
//   * The stream ends by itself after 50 minutes (the HTTP/3 front closes a request after one hour); the browser reconnects with its
//     Last-Event-ID and misses nothing.
// Child module of the crate root: uses `bearer`, `mail_identity`, `auth_user`, `err`, `events_glue`, `events_core`.
// ============================================================================

use crate::events_core as ec;
use crate::events_glue::{self as eg, SseNext};
use crate::livesse_core as lc;
use axum::{
    body::Body,
    http::{HeaderMap, HeaderValue, StatusCode},
    response::{IntoResponse, Response},
};
use axum::body::Bytes;
use std::time::Duration;
use tokio::sync::mpsc;

const PING: Duration = Duration::from_secs(25);
const RECHECK_EVERY_PINGS: u32 = 12; // 5 min
const MAX_LIFE: Duration = Duration::from_secs(50 * 60);

type Resp = Response;

/// The installer joins every module with the same rpc hook (owns + dispatch). livesse owns no rpc procedure (its door is the route below).
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &serde_json::Value) -> Resp {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

async fn put(tx: &mpsc::Sender<Result<Bytes, std::io::Error>>, s: String) -> bool {
    tokio::time::timeout(Duration::from_secs(10), tx.send(Ok(Bytes::from(s)))).await.is_ok_and(|r| r.is_ok())
}

async fn event_frame(sub: &eg::SseSub, topic: &'static str, seq: u64) -> Option<String> {
    let extra = if topic == "mail" { sub.mail_extra().await } else { String::new() };
    let data = ec::frame_event(topic, seq, &extra);
    lc::frame(Some(&lc::event_id(sub.epoch, seq)), "event", data.trim_end())
}

/// GET /rpc/live.stream
pub async fn stream(headers: HeaderMap) -> Resp {
    if !eg::enabled() {
        return crate::err(StatusCode::NOT_FOUND, "live_off", "Live updates are off.").into_response();
    }
    let Some(token) = crate::bearer(&headers) else {
        return crate::err(StatusCode::UNAUTHORIZED, "token_required", "Please sign in again.").into_response();
    };
    let me = match crate::mail_identity(&token, "").await {
        Ok(m) => m,
        Err((status, code, _)) => return crate::err(status, code, "Please sign in again.").into_response(),
    };
    let Some(mut sub) = eg::sse_join(&me.org_id) else {
        return crate::err(StatusCode::TOO_MANY_REQUESTS, "too_many_listeners", "Too many open windows for this company. Close one and try again.").into_response();
    };
    let last = headers.get("last-event-id").and_then(|v| v.to_str().ok()).map(str::to_string);
    let rx = feed(sub, last, token);
    let body = Body::from_stream(tokio_stream::wrappers::ReceiverStream::new(rx));
    let mut res = Response::new(body);
    *res.status_mut() = StatusCode::OK;
    for (k, v) in lc::HEADERS {
        res.headers_mut().insert(k, HeaderValue::from_static(v));
    }
    res
}

/// The writer of one stream (its own task). Ends when the browser goes away, the sign-in ends, or after MAX_LIFE.
fn feed(mut sub: eg::SseSub, last: Option<String>, token: String) -> mpsc::Receiver<Result<Bytes, std::io::Error>> {
    let (tx, rx) = mpsc::channel::<Result<Bytes, std::io::Error>>(32);
    tokio::spawn(async move {
        let topics: Vec<&'static str> = ec::TOPICS.to_vec();
        let (oldest, newest) = sub.window();
        let resume = lc::decide(last.as_deref(), sub.epoch, oldest, newest);
        if !put(&tx, lc::retry_line()).await {
            return;
        }
        let ready = ec::frame_ready("events", &topics);
        let Some(f) = lc::frame(Some(&lc::event_id(sub.epoch, newest)), "ready", ready.trim_end()) else { return };
        if !put(&tx, f).await {
            return;
        }
        match resume {
            lc::Resume::Fresh => {
                if let Some(f) = event_frame(&sub, "mail", 0).await {
                    if !put(&tx, f).await {
                        return;
                    }
                }
            }
            lc::Resume::Replay(seq) => {
                let missed = sub.after(seq);
                for (t, q) in lc::coalesce(&missed, &topics) {
                    if let Some(f) = event_frame(&sub, t, q).await {
                        if !put(&tx, f).await {
                            return;
                        }
                    }
                }
            }
            lc::Resume::Resync => {
                let Some(f) = lc::frame(Some(&lc::event_id(sub.epoch, newest)), "resync", r#"{"type":"resync"}"#) else { return };
                if !put(&tx, f).await {
                    return;
                }
            }
        }
        let born = tokio::time::Instant::now();
        let mut ping = tokio::time::interval(PING);
        ping.tick().await;
        let mut pings = 0u32;
        loop {
            tokio::select! {
                ev = sub.next() => {
                    let mut dirty: Vec<(&'static str, u64)> = Vec::new();
                    match ev {
                        SseNext::Event(t, q) => dirty.push((t, q)),
                        SseNext::Lagged => {
                            let (_, n) = sub.window();
                            let Some(f) = lc::frame(Some(&lc::event_id(sub.epoch, n)), "resync", r#"{"type":"resync"}"#) else { return };
                            if !put(&tx, f).await { return; }
                            continue;
                        }
                        SseNext::Closed => return,
                    }
                    tokio::time::sleep(Duration::from_millis(120)).await; // coalesce a burst
                    dirty.extend(sub.drain());
                    for (t, q) in lc::coalesce(&dirty, &topics) {
                        match event_frame(&sub, t, q).await {
                            Some(f) => if !put(&tx, f).await { return; },
                            None => return,
                        }
                    }
                }
                _ = ping.tick() => {
                    pings += 1;
                    if pings % RECHECK_EVERY_PINGS == 0 && crate::auth_user(&token).await.is_none() {
                        if let Some(f) = lc::frame(None, "error", r#"{"type":"error","code":"session_ended"}"#) { let _ = put(&tx, f).await; }
                        return;
                    }
                    if born.elapsed() >= MAX_LIFE { return; } // the browser reconnects with its Last-Event-ID
                    if !put(&tx, lc::ping_line().to_string()).await { return; }
                }
            }
        }
    });
    rx
}

#[cfg(test)]
mod tests {
    use super::*;

    async fn read(rx: &mut mpsc::Receiver<Result<Bytes, std::io::Error>>, n: usize) -> String {
        let mut out = String::new();
        for _ in 0..n {
            match tokio::time::timeout(Duration::from_secs(3), rx.recv()).await {
                Ok(Some(Ok(b))) => out.push_str(&String::from_utf8_lossy(&b)),
                _ => break,
            }
        }
        out
    }

    #[tokio::test]
    async fn stream_sends_ready_then_live_events_and_resumes_from_the_ring() {
        let org = "11111111-2222-4333-8444-555555555555";
        // A first listener keeps the hub alive while events are published.
        let keep = eg::sse_join(org).expect("join");
        let epoch = keep.epoch;
        let mut a = feed(eg::sse_join(org).unwrap(), Some(format!("{epoch:x}.0")), "t".into());
        let head = read(&mut a, 2).await;
        assert!(head.starts_with("retry: 3000\n\n"), "{head}");
        assert!(head.contains("event: ready\n") && head.contains(&format!("id: {epoch:x}.0")), "{head}");
        eg::publish(org, "crm");
        eg::publish(org, "crm");
        eg::publish(org, "work");
        let live = read(&mut a, 2).await;
        assert!(live.contains("\"topic\":\"crm\",\"seq\":2") && live.contains("\"topic\":\"work\",\"seq\":3"), "{live}");
        assert!(!live.contains("\"seq\":1"), "a burst is one frame per topic: {live}");
        // Reconnect after seq 1: the ring replays crm 2 and work 3, nothing else.
        let mut b = feed(eg::sse_join(org).unwrap(), Some(format!("{epoch:x}.1")), "t".into());
        let rep = read(&mut b, 4).await;
        assert!(rep.contains("\"topic\":\"crm\",\"seq\":2") && rep.contains("\"topic\":\"work\",\"seq\":3") && !rep.contains("resync"), "{rep}");
        // Another epoch (the server restarted) gets ONE resync frame.
        let mut c = feed(eg::sse_join(org).unwrap(), Some("abc.5".into()), "t".into());
        let rs = read(&mut c, 3).await;
        assert!(rs.contains("event: resync\n") && rs.contains("{\"type\":\"resync\"}"), "{rs}");
        // A damaged id is a resync too, never a guess.
        let mut d = feed(eg::sse_join(org).unwrap(), Some("x\u{7f}".into()), "t".into());
        assert!(read(&mut d, 3).await.contains("event: resync"));
        drop(keep);
    }

    #[tokio::test]
    async fn another_org_never_sees_the_events() {
        let mine = "aaaaaaaa-2222-4333-8444-555555555555";
        let other = "bbbbbbbb-2222-4333-8444-555555555555";
        let mut a = feed(eg::sse_join(mine).unwrap(), Some("1.0".into()), "t".into());
        let _ = read(&mut a, 3).await;
        eg::publish(other, "org");
        let got = read(&mut a, 1).await;
        assert!(!got.contains("\"topic\":\"org\""), "{got}");
    }
}
