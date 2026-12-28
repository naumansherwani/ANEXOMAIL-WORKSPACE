// sshwatch_glue: the sign-in watch of the server (K11.2 ROOT-15, his 28 Dec 2026 04:32 and 04:36 words: "YEH DUNIYA KA SAB SE ZEDIA SECURITY LAGA DO ...
// secuirty@anexomail.com main server ek second main email ker dai ga alert send ker dai ga ip ke saath aur countries sab kuch likha hoga" and "5 LAYER SECURITY").
// SIDE: the whole server (no customer data, no browser door). Road of the site: WebTransport primary, HTTP/3 fallback; this module is part of the
// Rust + Tokio + Axum engine. SSHWATCH=off stops it.
//
// One Tokio loop, every 15 seconds:
//   1. the new sign-in lines since the last cursor (journalctl --after-cursor, at most 4000 a round; the cursor moves on only after the database kept
//      the round; a round that was not answered is sent again exactly, so the door writes it once)
//   2. a good sign-in: its whois place is read FIRST (timeout 8 s), so the alert names its country and network in the same second
//   3. layer 1 (the kernel guard): is the table there, which addresses did the kernel ban since the last round
//   4. layer 4 (the sign-in door): `sshd -T` once an hour (brake, key only); every round the SHA-256 of /root/.ssh/authorized_keys and
//      /etc/ld.so.preload and the number of root accounts (a change after a break-in is a critical alert)
//   5. ssh_watch_note287 (SQL E287): the database decides layer 2 and layer 3 bans and makes the alert texts
//   6. layers 2 and 3 into the kernel: every decided ban becomes one nftables element with its own timeout; after a start every running ban is put back
//      (the kernel forgets at a reboot, the database does not)
//   7. up to 2 whois lookups of addresses that have no country yet
//   8. the daily summary (the database decides when) and every queued alert: the text hash is checked, the text is signed with Ed25519 AND ML-DSA-65
//      and mailed from and to security@anexomail.com through the local mail server (RFC 3834 Auto-Submitted); a failed send is tried again.
// Alerts are mailed right after the round is kept, before any slow lookup. A good round touches /var/lib/anexomail/sshwatch.alive; a system timer
// (ssh-guard.sh) mails security@ when that file grows old. Programs are run by full path. Nothing secret is logged; whois and journal words are cleaned to printable letters before they leave this file.

use crate::sshwatch_core as c;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::collections::BTreeSet;
use std::net::IpAddr;
use std::time::{Duration, Instant};

pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> axum::response::Response {
    use axum::response::IntoResponse;
    crate::err(axum::http::StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

fn now_s() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

const DIR: &str = "/var/lib/anexomail";
const STATE: &str = "/var/lib/anexomail/sshwatch.json";
/// Touched on every good round; a small system timer (ssh-guard.sh) mails security@ when it grows old, so a stopped watch is never silent.
const ALIVE: &str = "/var/lib/anexomail/sshwatch.alive";
/// One round reads at most this many journal lines; the rest is read in the next round (a flood can never make a round too big to finish).
const MAX_LINES: usize = 4000;

fn make_dir() {
    use std::os::unix::fs::DirBuilderExt;
    if std::fs::DirBuilder::new().recursive(true).mode(0o700).create(DIR).is_err() {
        eprintln!("[sshwatch] the state folder could not be made");
    }
}

/// Programs are run by their full path (root never looks a command up in a folder someone else could write).
fn tool(name: &str) -> String {
    for dir in ["/usr/sbin", "/usr/bin", "/sbin", "/bin"] {
        let p = format!("{dir}/{name}");
        if std::path::Path::new(&p).exists() {
            return p;
        }
    }
    format!("/usr/bin/{name}")
}

fn load_cursor() -> Option<String> {
    let t = std::fs::read_to_string(STATE).ok()?;
    serde_json::from_str::<Value>(&t).ok()?.get("cursor")?.as_str().map(str::to_string)
}

/// The cursor is written root only (0600) by rename, so a half-written file is never read.
fn save_cursor(cur: &str) {
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;
    let tmp = format!("{STATE}.tmp");
    let body = json!({ "cursor": cur, "at": now_s() }).to_string();
    let ok = std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&tmp)
        .and_then(|mut f| f.write_all(body.as_bytes()).and_then(|_| f.sync_all()))
        .and_then(|_| std::fs::rename(&tmp, STATE));
    if ok.is_err() {
        eprintln!("[sshwatch] the cursor could not be saved; the next round reads from the last saved one");
    }
}

async fn run(cmd: &str, args: &[&str], secs: u64) -> Option<(bool, String)> {
    let fut = tokio::process::Command::new(tool(cmd)).args(args).kill_on_drop(true).output();
    match tokio::time::timeout(Duration::from_secs(secs), fut).await {
        Ok(Ok(o)) => Some((o.status.success(), String::from_utf8_lossy(&o.stdout).into_owned())),
        _ => None,
    }
}

/// The new sign-in lines (at most MAX_LINES) and the cursor after the last one read. The output is read line by line, so a flood can not make a
/// round that never finishes. JSON entries, so journald's TRUSTED fields decide which line is believed (sshwatch_core::trusted_entry): a forged
/// "logger -t sshd" line is skipped. None = the journal could not be read this round.
async fn journal(cursor: &Option<String>) -> Option<(Vec<String>, Option<String>)> {
    use tokio::io::{AsyncBufReadExt, BufReader};
    let mut cmd = tokio::process::Command::new(tool("journalctl"));
    cmd.args(["_COMM=sshd", "_COMM=sshd-session", "_COMM=sshd-auth", "-o", "json", "--no-pager", "-q", "--all"]);
    match cursor {
        Some(cu) => {
            cmd.arg("--after-cursor").arg(cu);
        }
        None => {
            cmd.args(["--since", "-10min"]);
        }
    }
    cmd.stdout(std::process::Stdio::piped()).stderr(std::process::Stdio::null()).kill_on_drop(true);
    let mut child = cmd.spawn().ok()?;
    let mut rd = BufReader::new(child.stdout.take()?).lines();
    let mut cur = cursor.clone();
    let mut lines = Vec::new();
    let mut read = 0usize;
    let mut ended = false;
    let deadline = tokio::time::Instant::now() + Duration::from_secs(20);
    while read < MAX_LINES {
        match tokio::time::timeout_at(deadline, rd.next_line()).await {
            Ok(Ok(Some(l))) => {
                read += 1;
                let (msg, c2) = c::trusted_entry(&l);
                if c2.is_some() {
                    cur = c2;
                }
                if let Some(m) = msg {
                    lines.push(m);
                }
            }
            Ok(Ok(None)) => {
                ended = true;
                break;
            }
            _ => break,
        }
    }
    if ended {
        let ok = tokio::time::timeout(Duration::from_secs(5), child.wait()).await.ok().and_then(Result::ok).map(|s| s.success()).unwrap_or(false);
        if !ok && read == 0 {
            return None;
        }
    }
    Some((lines, cur))
}

/// The SHA-256 over many files (name and content, sorted), "none" when there is none of them: one fingerprint for a whole family of settings.
fn files_print(paths: &[String]) -> String {
    let mut all: Vec<&String> = paths.iter().collect();
    all.sort();
    let mut h = Sha256::new();
    let mut n = 0;
    for p in all {
        if let Ok(b) = std::fs::read(p) {
            h.update(p.as_bytes());
            h.update([0]);
            h.update((b.len() as u64).to_be_bytes());
            h.update(&b);
            n += 1;
        }
    }
    if n == 0 { "none".into() } else { hex(&h.finalize()) }
}

fn in_dir(dir: &str) -> Vec<String> {
    std::fs::read_dir(dir).map(|d| d.filter_map(|e| e.ok()).map(|e| e.path().to_string_lossy().into_owned()).collect()).unwrap_or_default()
}

/// What an attacker changes to get back in (MITRE ATT&CK T1098.004 keys, T1574.006 preload, T1136 accounts, T1556.003 PAM, T1053.003 cron,
/// T1548.003 sudo): sign-in keys of every account, sshd, sudo, PAM and cron settings. Only fingerprints leave this function, never a content.
fn integrity() -> Value {
    let mut keys = vec!["/root/.ssh/authorized_keys".to_string(), "/root/.ssh/authorized_keys2".to_string()];
    for home in in_dir("/home") {
        keys.push(format!("{home}/.ssh/authorized_keys"));
        keys.push(format!("{home}/.ssh/authorized_keys2"));
    }
    let mut conf: Vec<String> = ["/etc/ssh/sshd_config", "/etc/sudoers", "/etc/pam.d/sshd", "/etc/pam.d/common-auth", "/etc/crontab", "/etc/rc.local",
                                 "/var/spool/cron/crontabs/root"].iter().map(|s| s.to_string()).collect();
    for d in ["/etc/ssh/sshd_config.d", "/etc/sudoers.d", "/etc/cron.d"] {
        conf.extend(in_dir(d));
    }
    let preload = files_print(&["/etc/ld.so.preload".to_string()]);
    let uid0 = std::fs::read_to_string("/etc/passwd").map(|t| c::uid0_count(&t)).unwrap_or(1);
    json!({ "keys256": files_print(&keys), "conf256": files_print(&conf), "preload256": preload, "uid0": uid0 })
}

async fn whois(ip: &IpAddr) -> c::Place {
    match run("whois", &[&ip.to_string()], 8).await {
        Some((_, out)) => c::parse_whois(&out),
        None => c::Place::default(),
    }
}

/// Layer 1: is the guard table there, and the single addresses the kernel banned (both families).
async fn guard_bans() -> Option<BTreeSet<IpAddr>> {
    // asked twice before "the guard is off" is believed, so one slow answer never raises a false critical alert
    match guard_bans_once().await {
        Some(x) => Some(x),
        None => {
            tokio::time::sleep(Duration::from_secs(2)).await;
            guard_bans_once().await
        }
    }
}

async fn guard_bans_once() -> Option<BTreeSet<IpAddr>> {
    let mut all = BTreeSet::new();
    for set in ["ban4", "ban6"] {
        let (ok, out) = run("nft", &["list", "set", "inet", c::GUARD_TABLE, set], 10).await?;
        if !ok {
            return None;
        }
        all.extend(c::parse_set(&out));
    }
    Some(all)
}

/// Layers 2 and 3: one database ban into the kernel. An element inside a running prefix overlaps and is already dropped, so that answer counts as done.
async fn apply_ban(b: &Value) -> bool {
    let Some(target) = b.get("target").and_then(|x| x.as_str()) else { return false };
    let secs = b.get("seconds").and_then(|x| x.as_u64()).unwrap_or(86_400);
    let Some((set, elem)) = c::ban_element(target) else {
        eprintln!("[sshwatch] a ban target of an unknown shape was not applied");
        return false;
    };
    let arg = c::element_arg(&elem, secs);
    let fut = tokio::process::Command::new(tool("nft")).args(["add", "element", "inet", c::GUARD_TABLE, set, &arg]).kill_on_drop(true).output();
    match tokio::time::timeout(Duration::from_secs(10), fut).await {
        Ok(Ok(o)) if o.status.success() => true,
        Ok(Ok(o)) => String::from_utf8_lossy(&o.stderr).contains("overlaps"),
        _ => false,
    }
}

async fn put_back_running_bans() -> usize {
    let mut after: i64 = 0;
    let mut n = 0;
    loop {
        let Ok(page) = crate::sb_rpc("ssh_watch_bans_active287", json!({ "p_after": after, "p_limit": 2000 })).await else { break };
        let Some(arr) = page.as_array().cloned() else { break };
        if arr.is_empty() {
            break;
        }
        for b in &arr {
            if apply_ban(b).await {
                n += 1;
            }
            after = after.max(b.get("id").and_then(|x| x.as_i64()).unwrap_or(after));
        }
        if arr.len() < 2000 {
            break;
        }
    }
    n
}

async fn apply_due() -> usize {
    let Ok(due) = crate::sb_rpc("ssh_watch_bans_due287", json!({ "p_limit": 500 })).await else { return 0 };
    let mut n = 0;
    for b in due.as_array().cloned().unwrap_or_default() {
        if apply_ban(&b).await {
            if let Some(id) = b.get("id").and_then(|x| x.as_i64()) {
                let _ = crate::sb_rpc("ssh_watch_ban_applied287", json!({ "p_id": id })).await;
            }
            n += 1;
        }
    }
    n
}

async fn lookups() {
    let Ok(due) = crate::sb_rpc("ssh_watch_lookup_due287", json!({ "p_limit": 2 })).await else { return };
    for v in due.as_array().cloned().unwrap_or_default() {
        let Some(ip) = v.as_str().and_then(|s| s.parse::<IpAddr>().ok()) else { continue };
        let p = whois(&ip).await;
        let _ = crate::sb_rpc("ssh_watch_lookup_put287", json!({ "p_ip": ip.to_string(), "p_country": p.country, "p_netname": p.netname, "p_org": p.org, "p_abuse": p.abuse })).await;
    }
}

/// One alert: the text from the database, checked against its own hash, signed (Ed25519 AND ML-DSA-65) and mailed to security@anexomail.com.
async fn send_one(a: &Value) -> Result<String, String> {
    let s = |k: &str| a.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    let text = s("text");
    let t256 = hex(&Sha256::digest(text.as_bytes()));
    if t256 != s("text256") {
        return Err("the text differs from its hash".into());
    }
    let nonce: String = t256.chars().take(32).collect();
    let sig = crate::ansign_glue::sign_statement("/hub/sshwatch-alert", &nonce, text.as_bytes()).ok_or("not signed")?;
    let kid = sig.split('.').nth(1).unwrap_or("-").to_string();
    let body = format!("{text}\n\n-- \nSigned by the Anexomail server with Ed25519 AND ML-DSA-65.\nKey: {kid}\nText SHA-256: {t256}\nSignature: {sig}\n");
    let ip = s("ip");
    let subject = c::subject(&s("level"), &s("kind"), if ip.is_empty() { None } else { Some(ip.as_str()) });
    let to = vec![c::SECURITY_MAILBOX.to_string()];
    let message_id = format!("sshwatch.{nonce}@{}", crate::mail_core::DOMAIN);
    let date = crate::mail_core::rfc_date(now_s());
    let boundary = format!("ax_{nonce}");
    let msg = crate::mail_core::Msg { from: c::SECURITY_MAILBOX, from_name: Some("Anexomail Security"), to: &to, cc: &[], reply_to: None,
                                      subject: &subject, text: &body, html: None, message_id: &message_id, date: &date, boundary: &boundary };
    // RFC 3834: a machine mail says so, so no program answers it automatically
    let data = format!("Auto-Submitted: auto-generated\r\n{}", crate::mail_core::build_message(&msg));
    let host = std::env::var("MAIL_SMTP_HOST").ok().filter(|v| !v.is_empty()).unwrap_or_else(|| "127.0.0.1".into());
    let port = std::env::var("MAIL_SMTP_PORT").ok().and_then(|p| p.parse::<u16>().ok()).unwrap_or(25);
    match tokio::task::spawn_blocking(move || crate::mail_core::smtp_send(&host, port, c::SECURITY_MAILBOX, &to, &data)).await {
        Ok(Ok(_)) => Ok(t256),
        Ok(Err(e)) => Err(format!("the mail server said: {}", c::clean(&e, 120))),
        Err(_) => Err("the send stopped".into()),
    }
}

async fn send_queue() {
    let _ = crate::sb_rpc("ssh_watch_digest287", json!({})).await;
    let Ok(due) = crate::sb_rpc("ssh_watch_due287", json!({ "p_limit": 20 })).await else { return };
    for a in due.as_array().cloned().unwrap_or_default() {
        let id = a.get("id").and_then(|x| x.as_i64()).unwrap_or(0);
        let t256 = a.get("text256").and_then(|x| x.as_str()).unwrap_or("").to_string();
        match send_one(&a).await {
            Ok(_) => {
                let _ = crate::sb_rpc("ssh_watch_mailed287", json!({ "p_id": id, "p_text256": t256, "p_ok": true })).await;
                eprintln!("[sshwatch] alert {id} mailed to security@anexomail.com");
            }
            Err(e) => {
                let _ = crate::sb_rpc("ssh_watch_mailed287", json!({ "p_id": id, "p_text256": t256, "p_ok": false, "p_reason": e })).await;
                eprintln!("[sshwatch] alert {id} waits: {e}");
            }
        }
    }
}

/// One round that the database has not yet kept: it is sent again EXACTLY, with the same batch id, so nothing is counted twice and nothing is lost.
struct Round {
    batch: String,
    items: Vec<Value>,
    guard: Value,
    next: Option<String>,
    bans: Option<BTreeSet<IpAddr>>,
    on: bool,
    integ: Value,
}

pub async fn watch_loop() {
    if std::env::var("SSHWATCH").map(|v| v == "off").unwrap_or(false) {
        eprintln!("[sshwatch] off (SSHWATCH=off)");
        return;
    }
    tokio::time::sleep(Duration::from_secs(20)).await;
    make_dir();
    let mut cursor = load_cursor();
    let mut seen: Option<BTreeSet<IpAddr>> = None;
    let mut last_guard: Option<bool> = None;
    let mut sshd_at: Option<Instant> = None;
    let mut put_back_at: Option<Instant> = None;
    let mut last_integ: Option<Value> = None;
    let mut pending: Option<Round> = None;
    eprintln!("[sshwatch] watching the sign-in door (5 layers), alerts to {}", c::SECURITY_MAILBOX);
    loop {
        let last_guard_before = last_guard;
        let mut journal_ok = true;
        if pending.is_none() {
            // 1 + 2: the new lines, and the place of every good sign-in first
            let (lines, next) = match journal(&cursor).await {
                Some(x) => x,
                None => {
                    journal_ok = false;
                    // a cursor the journal no longer knows (rotated or cleared) is dropped, never waited on for ever
                    if cursor.is_some() {
                        eprintln!("[sshwatch] the journal refused the cursor; reading the last 10 minutes again");
                        cursor = None;
                    }
                    (Vec::new(), None)
                }
            };
            let items = c::add_up(lines.iter().map(String::as_str));
            let mut arr = Vec::new();
            for (ip, it) in &items {
                let mut o = json!({ "ip": ip.to_string(), "failed": it.failed, "good": it.good, "names": it.names.iter().collect::<Vec<_>>() });
                if it.good > 0 {
                    let p = whois(ip).await;
                    o["good_user"] = json!(it.good_user);
                    o["good_method"] = json!(it.good_method);
                    o["country"] = json!(p.country);
                    o["netname"] = json!(p.netname);
                    o["org"] = json!(p.org);
                    o["abuse"] = json!(p.abuse);
                }
                arr.push(o);
            }
            // 3: layer 1
            let bans = guard_bans().await;
            let on = bans.is_some();
            let initial = seen.is_none();
            let new_bans: Vec<String> = match (&bans, &seen) {
                (Some(now), Some(old)) => now.difference(old).map(|i| i.to_string()).take(5000).collect(),
                (Some(now), None) => now.iter().map(|i| i.to_string()).take(5000).collect(),
                _ => Vec::new(),
            };
            let mut guard = json!({ "seen": true, "on": on, "new_bans": new_bans, "initial": initial });
            // 4: layer 4 once an hour
            if sshd_at.map(|t| t.elapsed() > Duration::from_secs(3600)).unwrap_or(true) {
                if let Some((true, conf)) = run("sshd", &["-T"], 10).await {
                    let (brake, key_only) = c::sshd_facts(&conf);
                    guard["sshd"] = json!({ "brake": brake, "key_only": key_only });
                    sshd_at = Some(Instant::now());
                }
            }
            // 4b: what an attacker changes to get back in
            let integ = integrity();
            if last_integ.as_ref() != Some(&integ) {
                guard["integrity"] = integ.clone();
            }
            let changed = !arr.is_empty() || !new_bans.is_empty() || last_guard != Some(on) || guard.get("sshd").is_some() || guard.get("integrity").is_some();
            if changed {
                let batch = hex(&Sha256::digest(format!("{}|{}|{}|{}|{}", cursor.clone().unwrap_or_default(), next.clone().unwrap_or_default(), now_s(),
                                                        serde_json::to_string(&arr).unwrap_or_default(), serde_json::to_string(&guard).unwrap_or_default()).as_bytes()));
                pending = Some(Round { batch, items: arr, guard, next, bans, on, integ });
            } else {
                if let Some(n) = next {
                    if Some(&n) != cursor.as_ref() {
                        save_cursor(&n);
                        cursor = Some(n);
                    }
                }
                seen = bans.or(seen);
            }
        }
        // 5: the database keeps the round
        let mut database_ok = true;
        if let Some(r) = &pending {
            match crate::sb_rpc("ssh_watch_note287", json!({ "p_batch": r.batch, "p_items": r.items, "p_guard": r.guard })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()).unwrap_or(false) => {
                    let d = v.get("decided").and_then(|x| x.as_i64()).unwrap_or(0);
                    let a = v.get("alerts").and_then(|x| x.as_i64()).unwrap_or(0);
                    if d > 0 || a > 0 {
                        eprintln!("[sshwatch] round kept: {} address(es), {d} ban(s) decided, {a} alert(s)", r.items.len());
                    }
                    if let Some(n) = &r.next {
                        save_cursor(n);
                        cursor = Some(n.clone());
                    }
                    if r.bans.is_some() {
                        seen = r.bans.clone();
                    }
                    last_guard = Some(r.on);
                    last_integ = Some(r.integ.clone());
                    pending = None;
                }
                Ok(v) => {
                    database_ok = false;
                    // a round the door can never take is dropped, not retried for ever (the journal keeps the lines)
                    eprintln!("[sshwatch] the database refused the round ({})", c::clean(v.get("why").and_then(|x| x.as_str()).unwrap_or("-"), 40));
                    pending = None;
                    sshd_at = None;
                }
                Err(e) => {
                    database_ok = false;
                    eprintln!("[sshwatch] the database did not answer ({}); the same round is sent again", c::clean(&e, 80));
                }
            }
        }
        // 8 first: an alert leaves as soon as it exists (before any slow lookup)
        send_queue().await;
        // 6: layers 2 and 3 into the kernel
        if last_guard == Some(true) {
            // after a start, after the guard came back, and every 10 minutes: the kernel forgets (a reboot or a new guard table), the database does not
            if put_back_at.map(|t| t.elapsed() > Duration::from_secs(600)).unwrap_or(true) || last_guard_before == Some(false) {
                let n = put_back_running_bans().await;
                eprintln!("[sshwatch] running bans put into the kernel: {n}");
                put_back_at = Some(Instant::now());
            }
            let n = apply_due().await;
            if n > 0 {
                eprintln!("[sshwatch] {n} new ban(s) put into the kernel");
            }
        }
        // 7
        lookups().await;
        if journal_ok && database_ok {
            let _ = std::fs::write(ALIVE, format!("{}\n", now_s()));
        }
        tokio::time::sleep(Duration::from_secs(if pending.is_some() { 30 } else { 10 })).await;
    }
}
