// ============================================================================
// livesse_core.rs — P5 (his 24 Dec 2026 21:27 PKT word "SHURU KERO CODES"): the HTTP/3 event stream that replaces the 30 second poll
// when WebTransport cannot open (an old browser, a network that blocks UDP). std only (the installer tests it alone with rustc).
//
// Technology (Rule 52, read 24 Dec 2026): WHATWG HTML "Server-sent events" (text/event-stream: id, event, data, retry fields; the
// browser sends Last-Event-ID on reconnect), carried over the same HTTP/3 road as every other call (RFC 9114; the Caddy reverse proxy
// flushes text/event-stream at once). The browser reads it with fetch() + a streaming reader, NOT EventSource, because EventSource
// cannot send the Authorization header and a session token must never travel in a URL.
//
// Resume: every event id is "<epoch>.<seq>". The epoch is a random number given to the org hub when it is born; the seq grows by one
// per event of that hub. A reconnect that sends the id of the same epoch whose next events are still in the hub's ring gets exactly
// those events again; anything else (another epoch, a gap, a damaged id) gets ONE "resync" frame and the screen refreshes everything.
// Nothing is ever guessed: a missed event can only cause an extra refresh, never a stale screen.
// ============================================================================

/// How long the browser waits before it reconnects after the line breaks (the "retry:" field, milliseconds).
pub const RETRY_MS: u64 = 3000;
/// How many recent events of one org hub are kept for a resume.
pub const RING: usize = 128;
/// Longest Last-Event-ID we accept (anything longer is damaged).
pub const MAX_ID_LEN: usize = 48;

/// The id of one event.
pub fn event_id(epoch: u64, seq: u64) -> String {
    format!("{epoch:x}.{seq}")
}

/// Reads a Last-Event-ID back. Strict: lowercase hex epoch (1..16), a dot, decimal seq (1..20 digits), nothing else.
pub fn parse_last_id(raw: &str) -> Option<(u64, u64)> {
    let s = raw.trim();
    if s.is_empty() || s.len() > MAX_ID_LEN {
        return None;
    }
    let (e, q) = s.split_once('.')?;
    if e.is_empty() || e.len() > 16 || !e.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) {
        return None;
    }
    if q.is_empty() || q.len() > 20 || !q.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    Some((u64::from_str_radix(e, 16).ok()?, q.parse().ok()?))
}

#[derive(Debug, PartialEq, Eq)]
pub enum Resume {
    /// No Last-Event-ID: a first connect. Send ready and the current mail stamp.
    Fresh,
    /// Same epoch and the ring still holds every event after this seq: replay the events newer than it.
    Replay(u64),
    /// Anything else: one resync frame (the screen refreshes everything subscribed).
    Resync,
}

/// The resume decision. `oldest` = the smallest seq still in the ring (None = ring empty), `newest` = the hub's last seq.
pub fn decide(last: Option<&str>, epoch: u64, oldest: Option<u64>, newest: u64) -> Resume {
    let Some(raw) = last.filter(|r| !r.trim().is_empty()) else { return Resume::Fresh };
    let Some((e, seq)) = parse_last_id(raw) else { return Resume::Resync };
    if e != epoch || seq > newest {
        return Resume::Resync;
    }
    if seq == newest {
        return Resume::Replay(seq); // nothing missed
    }
    match oldest {
        Some(o) if o <= seq.saturating_add(1) => Resume::Replay(seq),
        _ => Resume::Resync,
    }
}

/// One SSE frame. `data` must be one line (a JSON text); a line break in it would split the frame, so it is refused (None).
pub fn frame(id: Option<&str>, event: &str, data: &str) -> Option<String> {
    let bad = |s: &str| s.contains('\n') || s.contains('\r');
    if bad(data) || bad(event) || id.is_some_and(bad) || event.is_empty() || !event.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_') {
        return None;
    }
    let mut out = String::with_capacity(data.len() + 48);
    if let Some(i) = id {
        out.push_str("id: ");
        out.push_str(i);
        out.push('\n');
    }
    out.push_str("event: ");
    out.push_str(event);
    out.push_str("\ndata: ");
    out.push_str(data);
    out.push_str("\n\n");
    Some(out)
}

/// The first bytes of every stream: tells the browser how long to wait before it reconnects.
pub fn retry_line() -> String {
    format!("retry: {RETRY_MS}\n\n")
}

/// A comment line: keeps the line alive through proxies and lets a dead link be found. The browser ignores it.
pub fn ping_line() -> &'static str {
    ": ping\n\n"
}

/// Of a list of (topic, seq) events, the newest seq of each wanted topic in the order of `topics` (a burst becomes one frame per topic).
pub fn coalesce<'a>(events: &[(&'a str, u64)], topics: &[&'a str]) -> Vec<(&'a str, u64)> {
    topics
        .iter()
        .filter_map(|t| events.iter().filter(|(x, _)| x == t).map(|(_, s)| *s).max().map(|s| (*t, s)))
        .collect()
}

/// Response headers of the stream (name, value). no-transform keeps a proxy from compressing or holding it.
pub const HEADERS: [(&str, &str); 3] = [("content-type", "text/event-stream; charset=utf-8"), ("cache-control", "no-store, no-transform"), ("x-accel-buffering", "no")];

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ids_round_trip_and_damaged_ids_are_refused() {
        let id = event_id(0xdead_beef, 42);
        assert_eq!(id, "deadbeef.42");
        assert_eq!(parse_last_id(&id), Some((0xdead_beef, 42)));
        assert_eq!(parse_last_id(" deadbeef.42 "), Some((0xdead_beef, 42)));
        for bad in ["", ".", "x.1", "DEADBEEF.1", "dead.", ".5", "1.2.3", "1.-2", "11111111111111111.1", "1.123456789012345678901", "1 .2", "a.b"] {
            assert_eq!(parse_last_id(bad), None, "{bad}");
        }
        assert_eq!(parse_last_id(&"a".repeat(60)), None);
    }

    #[test]
    fn resume_decision() {
        assert_eq!(decide(None, 7, Some(1), 10), Resume::Fresh);
        assert_eq!(decide(Some("  "), 7, Some(1), 10), Resume::Fresh);
        assert_eq!(decide(Some("7.4"), 7, Some(3), 10), Resume::Replay(4));
        assert_eq!(decide(Some("7.2"), 7, Some(3), 10), Resume::Replay(2)); // ring starts exactly at the next event
        assert_eq!(decide(Some("7.1"), 7, Some(3), 10), Resume::Resync); // a gap: event 2 is gone
        assert_eq!(decide(Some("7.10"), 7, Some(3), 10), Resume::Replay(10)); // nothing missed
        assert_eq!(decide(Some("7.10"), 7, None, 10), Resume::Replay(10));
        assert_eq!(decide(Some("8.4"), 7, Some(1), 10), Resume::Resync); // another hub (restart)
        assert_eq!(decide(Some("7.11"), 7, Some(1), 10), Resume::Resync); // from the future
        assert_eq!(decide(Some("junk"), 7, Some(1), 10), Resume::Resync);
        assert_eq!(decide(Some("7.4"), 7, None, 10), Resume::Resync); // ring lost
    }

    #[test]
    fn frames_are_well_formed_and_cannot_be_split() {
        let f = frame(Some("a.1"), "event", r#"{"type":"event","topic":"mail","seq":1}"#).unwrap();
        assert_eq!(f, "id: a.1\nevent: event\ndata: {\"type\":\"event\",\"topic\":\"mail\",\"seq\":1}\n\n");
        assert!(frame(None, "ready", "{}").unwrap().starts_with("event: ready\n"));
        assert_eq!(frame(None, "event", "a\nevent: evil"), None);
        assert_eq!(frame(None, "event", "a\rb"), None);
        assert_eq!(frame(Some("1\n2"), "event", "{}"), None);
        assert_eq!(frame(None, "bad name", "{}"), None);
        assert_eq!(frame(None, "", "{}"), None);
        assert_eq!(retry_line(), "retry: 3000\n\n");
        assert!(ping_line().starts_with(':') && ping_line().ends_with("\n\n"));
    }

    #[test]
    fn a_burst_becomes_one_frame_per_topic() {
        let ev = [("mail", 3), ("crm", 4), ("mail", 5), ("org", 2)];
        assert_eq!(coalesce(&ev, &["mail", "calendar", "crm", "work", "people", "org"]), vec![("mail", 5), ("crm", 4), ("org", 2)]);
        assert_eq!(coalesce(&ev, &["work"]), vec![]);
        assert!(HEADERS[0].1.starts_with("text/event-stream") && HEADERS[1].1.contains("no-transform"));
    }
}
