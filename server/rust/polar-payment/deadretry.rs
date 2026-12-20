// ============================================================================
// ANEXOMAIL POLAR ENGINE: P2 "KOI PAYMENT NA GIRE" (no payment ever falls)
// (row 11, phase P8 AW-BILL, sub-phase P2; his 20 Dec 2026 word: "P2 SHURU KERO CODES LIKHO")
//
// The existing worker moves a Polar message to wal/dead after 8 failed tries (about 3 days).
// Before P2 such a message stayed there until somebody pressed replay by hand. Now:
//
//   * Every message in wal/dead is tried again ONCE A DAY for 30 days after it arrived:
//     first into the existing inbox table (the same insert the worker uses, so a message
//     already there is simply "already there"), then through the activation door with the
//     G5 marker recovered_from_dead. Only when both answer is the message moved to wal/done,
//     with its activation marker written FIRST, so the activation loop never handles it twice.
//   * After 30 days it is no longer tried, and it is NEVER deleted: it stays in wal/dead as
//     evidence and the owner is told once a day through the existing alert table.
//   * A file that cannot be read, and the signature-reject evidence, are never touched.
//   * The tries of each file are written beside it in wal/dead_retry (tmp, fsync, rename),
//     so a restart does not make the engine try twice in one day.
//   * Supabase asleep: the pass stops at the first database failure and waits for the next
//     day; nothing moves, nothing is lost.
//   * LOOPHOLE CLOSED (found while writing P2): the existing worker deletes wal/done files
//     older than 14 days. A paid message whose activation had to wait (database asleep, or
//     the P8 off switch) longer than that would be deleted before the account was switched
//     on. P2 copies such a message into wal/dead at 12 days (a copy, the done file is not
//     touched), so this daily road brings it back with recovered_from_dead.
//     While that done/ file is still there and unhandled, P1 handles it and the copy waits
//     (never two handlers for one message at once).
//   * Tries notes whose dead file is gone (a manual replay) are removed; never a message.
//   * /ready/dead says 503 also when the task died before its first pass.
//   * P8: while activation is off or the journal is closed, nothing is brought back.
//
// No line of the existing engine changes: main.rs only gains a mod line, one spawn line and
// one route (/ready/dead). Runs on Tokio, its own task, nothing in Polar's answer path waits.
// ============================================================================
use crate::activate::{self, Step};
use crate::{now_ms, AppState, Wal};
use axum::{extract::State, http::StatusCode, response::IntoResponse, Json};
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicI64, AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;

/// How long after its arrival a dead message is still tried.
pub const RETRY_WINDOW_MS: i64 = 30 * 24 * 3600 * 1000;
/// One try a day per file (23 h, so a pass that starts a little early still tries it).
pub const MIN_GAP_MS: i64 = 23 * 3600 * 1000;
/// A done/ message still waiting for activation is copied to dead/ at this age (the
/// existing worker deletes done/ files at 14 days).
pub const SAFETY_COPY_MS: i64 = 12 * 24 * 3600 * 1000;
/// The first pass runs this long after the engine starts (the worker and activation first).
const FIRST_PASS_SECS: u64 = 600;

static TRIES: AtomicU64 = AtomicU64::new(0);
static RECOVERED: AtomicU64 = AtomicU64::new(0);
static STILL_FAILING: AtomicU64 = AtomicU64::new(0);
static KEPT_AFTER_30_DAYS: AtomicU64 = AtomicU64::new(0);
static UNREADABLE: AtomicU64 = AtomicU64::new(0);
static SAFETY_COPIES: AtomicU64 = AtomicU64::new(0);
static DEPTH: AtomicU64 = AtomicU64::new(0);
static LAST_PASS_MS: AtomicI64 = AtomicI64::new(0);
static LAST_RECOVERED_MS: AtomicI64 = AtomicI64::new(0);
static START_MS: AtomicI64 = AtomicI64::new(0);
static FIRST_MS: AtomicI64 = AtomicI64::new(0);
static ORPHAN_NOTES: AtomicU64 = AtomicU64::new(0);

/// The tries of one dead file, kept beside it (wal/dead_retry/<file name>).
#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
pub struct Tries {
    pub tries: u32,
    pub last_ms: i64,
    #[serde(default)]
    pub last_error: Option<String>,
}

/// What the daily pass does with one dead file (pure, tested).
#[derive(Debug, PartialEq)]
pub enum Decide {
    /// signature-reject evidence: never brought back
    Evidence,
    /// older than 30 days: kept for ever, no longer tried
    KeptOld,
    /// already tried within the last day
    NotYet,
    /// try it now
    Try,
}

pub fn decide(event_type: &str, received_ms: i64, tries: &Tries, now: i64) -> Decide {
    if event_type.starts_with("signature_reject:") {
        return Decide::Evidence;
    }
    if now - received_ms > RETRY_WINDOW_MS {
        return Decide::KeptOld;
    }
    if tries.last_ms > 0 && now - tries.last_ms < MIN_GAP_MS {
        return Decide::NotYet;
    }
    Decide::Try
}

/// A done/ message needs a safety copy when it is unhandled and close to the 14-day purge.
pub fn needs_safety_copy(event_type: &str, received_ms: i64, handled: bool, now: i64) -> bool {
    !handled && !event_type.starts_with("signature_reject:") && now - received_ms >= SAFETY_COPY_MS
}

/// Readiness (pure): fresh when the last pass is under 25 hours old; before the first pass,
/// fresh only while the task started and its first pass is not more than an hour late.
/// A task that never started or died before its first pass is NOT fresh.
pub fn is_fresh(last: i64, start: i64, first_ms: i64, now: i64) -> bool {
    if last > 0 {
        return now - last < 25 * 3600 * 1000;
    }
    start > 0 && now - start < first_ms + 3600 * 1000
}

/// Tries notes whose dead file is gone (moved by a manual replay, or brought back): only
/// these notes are removed, never a message.
pub fn orphan_notes(notes: &[String], dead_names: &[String]) -> Vec<String> {
    notes.iter().filter(|n| !n.ends_with(".tmp") && !dead_names.contains(n)).cloned().collect()
}

/// The error text kept on disk: short, one line, no control characters.
pub fn short_error(e: &str) -> String {
    e.chars().map(|c| if c.is_control() { ' ' } else { c }).take(200).collect()
}

fn wal_root() -> PathBuf {
    PathBuf::from(std::env::var("WAL_DIR").unwrap_or_else(|_| "/opt/polar-rust-payment/wal".into()))
}

fn tries_dir() -> PathBuf {
    wal_root().join("dead_retry")
}

fn tries_path(dead_file: &Path) -> Option<PathBuf> {
    dead_file.file_name().map(|n| tries_dir().join(n))
}

pub fn read_tries(p: &Path) -> Tries {
    std::fs::read(p).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default()
}

/// Durable write: tmp, fsync, rename (the way the WAL writes).
pub fn write_tries(p: &Path, t: &Tries) -> bool {
    use std::io::Write;
    let tmp = p.with_extension("tmp");
    let ok = (|| -> std::io::Result<()> {
        let mut f = std::fs::File::create(&tmp)?;
        f.write_all(&serde_json::to_vec(t).unwrap_or_default())?;
        f.sync_all()?;
        std::fs::rename(&tmp, p)
    })();
    ok.is_ok()
}

fn stamp(dead_file: &Path, err: &str, now: i64) {
    if let Some(tp) = tries_path(dead_file) {
        let mut t = read_tries(&tp);
        t.tries = t.tries.saturating_add(1);
        t.last_ms = now;
        t.last_error = Some(short_error(err));
        let _ = write_tries(&tp, &t);
    }
}

pub async fn run(s: Arc<AppState>) {
    let _ = std::fs::create_dir_all(tries_dir());
    let every: u64 = std::env::var("DEAD_RETRY_EVERY_SECS").ok().and_then(|v| v.parse().ok()).filter(|v| *v >= 60).unwrap_or(86_400);
    let first: u64 = std::env::var("DEAD_RETRY_FIRST_SECS").ok().and_then(|v| v.parse().ok()).filter(|v| *v >= 5).unwrap_or(FIRST_PASS_SECS);
    START_MS.store(now_ms(), Ordering::Relaxed);
    FIRST_MS.store(first as i64 * 1000, Ordering::Relaxed);
    tokio::time::sleep(Duration::from_secs(first)).await;
    loop {
        pass(&s).await;
        tokio::time::sleep(Duration::from_secs(every)).await;
    }
}

/// One daily pass. Public in the crate so a test or a later signed door can run it.
pub(crate) async fn pass(s: &AppState) {
    let now = now_ms();
    LAST_PASS_MS.store(now, Ordering::Relaxed);
    safety_copies(s, now);
    let files = s.wal.list("dead");
    DEPTH.store(files.len() as u64, Ordering::Relaxed);
    let mut kept_old = 0u64;
    let mut db_down = false;
    for path in files {
        let Some(env) = Wal::read(&path) else {
            UNREADABLE.fetch_add(1, Ordering::Relaxed);
            continue; // never touched
        };
        let tp = tries_path(&path);
        let t = tp.as_deref().map(read_tries).unwrap_or_default();
        match decide(&env.event_type, env.received_ms, &t, now) {
            Decide::Evidence | Decide::NotYet => continue,
            Decide::KeptOld => {
                kept_old += 1;
                continue;
            }
            Decide::Try => {}
        }
        let twin_waits = path.file_name().map(|n| s.wal.dir("done").join(n)).is_some_and(|d| d.exists());
        if activate::marker_of(&path).is_some_and(|m| m.exists()) {
            // handled before a crash between the marker and the move: only the move is left
            s.wal.move_to(&path, "done", &env);
            continue;
        }
        if twin_waits {
            // a safety copy whose done/ file is still there and unhandled: P1 handles that file;
            // this copy is only needed once the worker has purged it (no two handlers at once)
            continue;
        }
        if db_down || !activate::can_activate() {
            continue; // waits for the next pass; nothing stamped, so it is tried then
        }
        TRIES.fetch_add(1, Ordering::Relaxed);
        if let Err(e) = crate::sync_envelope(s, &env).await {
            STILL_FAILING.fetch_add(1, Ordering::Relaxed);
            stamp(&path, &e, now);
            db_down = true;
            continue;
        }
        match activate::handle_marked(s, &env, "recovered_from_dead").await {
            Step::Wait => {
                STILL_FAILING.fetch_add(1, Ordering::Relaxed);
                stamp(&path, "activation_waits", now);
                db_down = true;
            }
            Step::Done(outcome) => {
                // marker first (same file name in done/), then the move; a crash in between
                // leaves the file in dead/ with its marker, and the next pass only moves it.
                activate::write_marker(&path, outcome);
                s.wal.move_to(&path, "done", &env);
                if !path.exists() {
                    if let Some(tp) = &tp {
                        let _ = std::fs::remove_file(tp); // only the tries note, never a message
                    }
                    RECOVERED.fetch_add(1, Ordering::Relaxed);
                    LAST_RECOVERED_MS.store(now, Ordering::Relaxed);
                    tracing::info!("dead retry: a message came back ({outcome})");
                }
            }
        }
    }
    clean_orphan_notes(s);
    KEPT_AFTER_30_DAYS.store(kept_old, Ordering::Relaxed);
    if kept_old > 0 {
        // the owner is told through the existing alert table (best effort, never blocks)
        let _ = sqlx::query("insert into public.payment_alerts (severity, kind, message) values ('high', 'polar_dead_kept_30d', $1)")
            .bind(format!("{kept_old} Polar message(s) older than 30 days are kept in wal/dead and are no longer tried"))
            .execute(&s.db)
            .await;
    }
}

fn names(dir: &Path) -> Vec<String> {
    std::fs::read_dir(dir)
        .map(|rd| rd.filter_map(|e| e.ok().and_then(|e| e.file_name().into_string().ok())).collect())
        .unwrap_or_default()
}

fn clean_orphan_notes(s: &AppState) {
    let dead = names(&s.wal.dir("dead"));
    for n in orphan_notes(&names(&tries_dir()), &dead) {
        if std::fs::remove_file(tries_dir().join(&n)).is_ok() {
            ORPHAN_NOTES.fetch_add(1, Ordering::Relaxed);
        }
    }
}

/// The 14-day purge guard: copy (never move) an unhandled done/ message into dead/ at 12 days.
fn safety_copies(s: &AppState, now: i64) {
    for path in s.wal.list("done") {
        let handled = activate::marker_of(&path).is_some_and(|m| m.exists());
        if handled {
            continue;
        }
        let Some(env) = Wal::read(&path) else { continue };
        if !needs_safety_copy(&env.event_type, env.received_ms, handled, now) {
            continue;
        }
        let already = path.file_name().map(|n| s.wal.dir("dead").join(n)).is_some_and(|d| d.exists());
        if already {
            continue;
        }
        if s.wal.write("dead", &env).is_ok() {
            SAFETY_COPIES.fetch_add(1, Ordering::Relaxed);
            tracing::warn!("dead retry: a paid message waited 12 days for activation; a safety copy is in wal/dead");
        }
    }
}

fn snapshot() -> Value {
    json!({
        "dead_depth": DEPTH.load(Ordering::Relaxed),
        "tries": TRIES.load(Ordering::Relaxed),
        "recovered_from_dead": RECOVERED.load(Ordering::Relaxed),
        "still_failing": STILL_FAILING.load(Ordering::Relaxed),
        "kept_after_30_days": KEPT_AFTER_30_DAYS.load(Ordering::Relaxed),
        "unreadable_kept": UNREADABLE.load(Ordering::Relaxed),
        "safety_copies": SAFETY_COPIES.load(Ordering::Relaxed),
        "orphan_notes_removed": ORPHAN_NOTES.load(Ordering::Relaxed),
        "last_pass_ms": LAST_PASS_MS.load(Ordering::Relaxed),
        "last_recovered_ms": LAST_RECOVERED_MS.load(Ordering::Relaxed),
        "retry_window_days": RETRY_WINDOW_MS / 86_400_000,
    })
}

/// GET /ready/dead: 200 while the daily pass has run in the last 25 hours (or its first pass is
/// not yet due), 503 otherwise (also when the task died before its first pass). Numbers only, no id, no amount.
pub async fn ready(State(_s): State<Arc<AppState>>) -> impl IntoResponse {
    let fresh = is_fresh(LAST_PASS_MS.load(Ordering::Relaxed), START_MS.load(Ordering::Relaxed), FIRST_MS.load(Ordering::Relaxed), now_ms());
    (if fresh { StatusCode::OK } else { StatusCode::SERVICE_UNAVAILABLE }, Json(snapshot()))
}

#[cfg(test)]
mod tests {
    use super::*;
    const DAY: i64 = 86_400_000;

    #[test]
    fn a_dead_message_is_tried_once_a_day_for_thirty_days_and_then_kept() {
        let now = 100 * DAY;
        let fresh = Tries::default();
        assert_eq!(decide("order.paid", now - 4 * DAY, &fresh, now), Decide::Try);
        let today = Tries { tries: 1, last_ms: now - 2 * 3600 * 1000, last_error: None };
        assert_eq!(decide("order.paid", now - 4 * DAY, &today, now), Decide::NotYet);
        let yesterday = Tries { tries: 1, last_ms: now - DAY, last_error: None };
        assert_eq!(decide("order.paid", now - 4 * DAY, &yesterday, now), Decide::Try);
        assert_eq!(decide("order.paid", now - 31 * DAY, &fresh, now), Decide::KeptOld);
        assert_eq!(decide("order.paid", now - 30 * DAY, &fresh, now), Decide::Try);
    }

    #[test]
    fn signature_reject_evidence_is_never_brought_back() {
        assert_eq!(decide("signature_reject:bad", 0, &Tries::default(), DAY), Decide::Evidence);
        assert!(!needs_safety_copy("signature_reject:bad", 0, false, 20 * DAY));
    }

    #[test]
    fn a_waiting_paid_message_gets_a_safety_copy_before_the_fourteen_day_purge() {
        let now = 50 * DAY;
        assert!(!needs_safety_copy("order.paid", now - 11 * DAY, false, now));
        assert!(needs_safety_copy("order.paid", now - 12 * DAY, false, now));
        assert!(needs_safety_copy("order.paid", now - 13 * DAY, false, now));
        assert!(!needs_safety_copy("order.paid", now - 13 * DAY, true, now), "handled = no copy");
        assert!(SAFETY_COPY_MS < 14 * DAY, "must be before the worker's 14-day purge");
    }

    #[test]
    fn the_tries_note_survives_a_restart_and_a_damaged_note_means_try_again() {
        let dir = std::env::temp_dir().join(format!("deadretry-test-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let p = dir.join("0001-x.json");
        let t = Tries { tries: 3, last_ms: 42, last_error: Some(short_error("db\nasleep")) };
        assert!(write_tries(&p, &t));
        assert_eq!(read_tries(&p), t);
        assert_eq!(read_tries(&p).last_error.as_deref(), Some("db asleep"));
        std::fs::write(&p, b"{broken").unwrap();
        assert_eq!(read_tries(&p), Tries::default());
        std::fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn the_error_note_is_short_and_one_line() {
        let long = "x".repeat(500) + "\r\n";
        let s = short_error(&long);
        assert_eq!(s.chars().count(), 200);
        assert!(!s.contains('\n'));
    }

    #[test]
    fn readiness_is_not_fooled_by_a_task_that_never_ran() {
        let h = 3600 * 1000;
        assert!(is_fresh(0, 1000, 600_000, 1000 + 10 * 60 * 1000), "first pass not yet due");
        assert!(!is_fresh(0, 1000, 600_000, 1000 + 2 * h), "first pass more than an hour late");
        assert!(!is_fresh(0, 0, 600_000, 5 * h), "task never started");
        assert!(is_fresh(100, 1, 1, 100 + 24 * h));
        assert!(!is_fresh(100, 1, 1, 100 + 26 * h));
    }

    #[test]
    fn only_notes_without_their_dead_file_are_removed() {
        let notes = vec!["a.json".to_string(), "b.json".to_string(), "c.tmp".to_string()];
        let dead = vec!["a.json".to_string()];
        assert_eq!(orphan_notes(&notes, &dead), vec!["b.json".to_string()]);
    }

    #[test]
    fn the_marker_is_one_e250_knows() {
        assert!(crate::checks::marker_ok("recovered_from_dead"));
    }
}
