// platx_glue: the platform doors on the Rust engine (K11.3.D, his 28 Dec 2026 10:50 word). Before, these names had no engine door and fell to the old server.
//   admin.health / heal / storage / incidents / monitoring / logs / reports / generateReport / diagnostics / runDiagnostics   FOUNDER ONLY
//   perf.dashboard / budgets / prefetch / search / devices / regressions                                                     FOUNDER ONLY
//   account.integrity.identity.hold / gate / evasion / domain      signed-in person; the database functions of E70 decide who may (reviewer, founder)
// The admin and speed screens are in no customer package (src/lib/plan-surface.ts), so a customer's sign-in is refused here too, not only hidden there.
// Every number is read or measured now. Raw database text never reaches the screen. DNS only through the server's own resolver.

use crate::platx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Map, Value};
use std::time::{Duration, Instant};

type Resp = axum::response::Response;
type R = Result<Value, Resp>;

const DOMAIN: &str = "anexomail.com";
const MAIL_HOST: &str = "mail.anexomail.com";
const PAGE: usize = 1000;
const MAX_ROWS: usize = 20_000;

pub fn owns(proc: &str) -> bool { c::owns_name(proc) }

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp { crate::err(s, code, msg).into_response() }
fn bad(code: &str, msg: &str) -> Resp { fail(StatusCode::BAD_REQUEST, code, msg) }
fn down(step: &str, e: &str) -> Resp {
    eprintln!("[platx] {step}: {}", e.chars().take(200).collect::<String>());
    fail(StatusCode::BAD_GATEWAY, "read_failed", "This could not be read right now. Please try again.")
}
fn now_s() -> i64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0) }
/// UTC time text of a unix second (days to date, the reverse of platx_core::day_no).
fn iso(t: i64) -> String {
    let (d, s) = (t.div_euclid(86_400) + 719_468, t.rem_euclid(86_400));
    let era = d.div_euclid(146_097);
    let doe = d - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let (day, m) = (doy - (153 * mp + 2) / 5 + 1, if mp < 10 { mp + 3 } else { mp - 9 });
    let y = yoe + era * 400 + i64::from(m <= 2);
    format!("{y:04}-{m:02}-{day:02}T{:02}:{:02}:{:02}Z", s / 3600, s % 3600 / 60, s % 60)
}
fn txt(v: &Value, k: &str) -> String { v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string() }
fn num(v: &Value, k: &str) -> i64 { v.get(k).map(|x| x.as_i64().or_else(|| x.as_f64().map(|f| f.round() as i64)).or_else(|| x.as_str().and_then(|s| s.parse().ok())).unwrap_or(0)).unwrap_or(0) }
fn opt(v: &Value, k: &str) -> Value { v.get(k).cloned().unwrap_or(Value::Null) }
fn is(v: &Value, k: &str) -> bool { v.get(k).and_then(|x| x.as_bool()).unwrap_or(false) }

async fn rows(step: &str, q: &str) -> Result<Vec<Value>, Resp> {
    match crate::sb_select(q).await {
        Ok(Value::Array(a)) => Ok(a),
        Ok(_) => Ok(vec![]),
        Err(e) => Err(down(step, &e)),
    }
}
/// Every row, page by page: the data API answers at most one page, and a count from a cut page would be a wrong number.
async fn all_rows(step: &str, q: &str) -> Result<Vec<Value>, Resp> {
    let mut v = Vec::new();
    while v.len() < MAX_ROWS {
        let p = rows(step, &format!("{q}&limit={PAGE}&offset={}", v.len())).await?;
        let n = p.len();
        v.extend(p);
        if n < PAGE { break; }
    }
    Ok(v)
}
async fn count(step: &str, q: &str) -> Result<i64, Resp> { crate::sb_count(q).await.map_err(|e| down(step, &e)) }

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    if !owns(proc) { return fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"); }
    let me = match crate::mail_identity(token, "").await {
        Ok(m) => m,
        Err((s, code, _)) if s == StatusCode::UNAUTHORIZED => return fail(s, code, "unauthorized"),
        Err((s, code, e)) => {
            eprintln!("[platx] identity: {}", e.chars().take(200).collect::<String>());
            return fail(s, code, "No company is linked to this account yet.");
        }
    };
    let r = if c::is_identity(proc) {
        identity(&me.id, proc.rsplit('.').next().unwrap_or(""), input).await
    } else if !crate::is_founder(&me.id, &me.email).await || !c::uuid_ok(&me.id) {
        return fail(StatusCode::FORBIDDEN, "not_available", "This is not part of your workspace.");
    } else {
        let u = me.id.as_str();
        match proc {
            "admin.health" => health(u, None).await,
            "admin.heal" => heal(u, &txt(input, "key")).await,
            "admin.storage" => storage(u).await,
            "admin.incidents" => incidents(u).await,
            "admin.monitoring" => monitoring(u, input).await,
            "admin.logs" => logs(u, input).await,
            "admin.reports" => reports(u).await,
            "admin.generateReport" => report_make(u, input).await,
            "admin.diagnostics" => diagnostics(u).await,
            "admin.runDiagnostics" => diagnostics_run(u).await,
            "perf.budgets" => budgets(u).await.map(|(b, _)| json!({ "budgets": b })),
            "perf.dashboard" => perf_dashboard(u).await,
            "perf.prefetch" => prefetch(u).await,
            "perf.search" => traces(u).await,
            "perf.devices" => devices(u).await,
            _ => regressions(u).await,
        }
    };
    match r { Ok(v) => crate::ok(v).into_response(), Err(e) => e }
}

// ── the identity decisions (E70) ─────────────────────────────────────────────────────────────────────────────────────────────

async fn identity(me: &str, kind: &str, input: &Value) -> R {
    let a = match kind { "hold" => txt(input, "decision"), "domain" => txt(input, "domain").trim().to_ascii_lowercase(), _ => txt(input, "mode") };
    if !c::identity_check(kind, &a) { return Err(bad("choice_required", "Please choose one of the listed options.")); }
    let (func, body) = match kind {
        "hold" => {
            let acc = txt(input, "account_id");
            if !c::uuid_ok(&acc) { return Err(bad("account_required", "Please choose the account first.")); }
            let note: String = txt(input, "note").trim().chars().take(500).collect();
            ("identity_hold_decide", json!({ "p_actor": me, "p_account": acc, "p_decision": a, "p_note": if note.is_empty() { Value::Null } else { json!(note) }, "p_ban": a == "reject" && is(input, "ban") }))
        }
        "gate" => ("identity_gate_set", json!({ "p_actor": me, "p_mode": a })),
        "evasion" => ("identity_evasion_set", json!({ "p_actor": me, "p_mode": a })),
        _ => ("identity_disposable_set", json!({ "p_actor": me, "p_domain": a, "p_on": input.get("on").and_then(|x| x.as_bool()).unwrap_or(true) })),
    };
    crate::sb_rpc(func, body).await.map_err(|e| {
        eprintln!("[platx] {func}: {}", e.chars().take(200).collect::<String>());
        fail(StatusCode::BAD_GATEWAY, "not_saved", "The decision could not be saved. Nothing was changed. Please try again.")
    })
}

// ── live checks: each one is run now ─────────────────────────────────────────────────────────────────────────────────────────

struct Check { key: &'static str, label: &'static str, category: &'static str, status: &'static str, seen: String, want: String, fix: String, target: String, ms: i64 }

const KEYS: &[&str] = &["database", "mx", "spf", "dkim", "dmarc", "mail_tls", "mail_cert", "smtp", "submission", "imap"];

async fn port_open(port: u16) -> bool {
    matches!(tokio::time::timeout(Duration::from_secs(4), tokio::net::TcpStream::connect((MAIL_HOST, port))).await, Ok(Ok(_)))
}

async fn dkim_selector() -> String {
    match crate::sb_select(&format!("org_domains?select=dkim_selector&domain=eq.{DOMAIN}&limit=1")).await {
        Ok(v) => v.as_array().and_then(|a| a.first()).map(|r| txt(r, "dkim_selector")).filter(|s| !s.is_empty() && s.len() <= 63 && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-')).unwrap_or_else(|| "anexo1".into()),
        Err(_) => "anexo1".into(),
    }
}

async fn txt_check(key: &'static str, label: &'static str, name: String, tag: &'static str, fix: &'static str) -> Check {
    let t = Instant::now();
    let v = crate::secpx_glue::txt(&name).await;
    let hit = v.iter().find(|x| x.trim_start().to_ascii_lowercase().starts_with(&tag.to_ascii_lowercase()));
    Check { key, label, category: "dns", status: if hit.is_some() { "ok" } else { "fail" }, seen: hit.map(|s| s.chars().take(200).collect()).unwrap_or_else(|| "not found".into()),
        want: format!("a record that starts with {tag}"), fix: if hit.is_some() { String::new() } else { fix.into() }, target: name, ms: t.elapsed().as_millis() as i64 }
}

async fn port_check(key: &'static str, label: &'static str, port: u16) -> Check {
    let t = Instant::now();
    let up = port_open(port).await;
    Check { key, label, category: "mail", status: if up { "ok" } else { "fail" }, seen: if up { "connected" } else { "no answer" }.into(), want: "accepts connections".into(),
        fix: if up { String::new() } else { format!("Check that the mail service answers on port {port}.") }, target: format!("{MAIL_HOST}:{port}"), ms: t.elapsed().as_millis() as i64 }
}

async fn run_one(key: &str) -> Option<Check> {
    let t = Instant::now();
    Some(match key {
        "database" => {
            let r = crate::sb_count("admin_health_checks?select=id").await;
            let ms = t.elapsed().as_millis() as i64;
            Check { key: "database", label: "Database", category: "system", status: match &r { Err(_) => "fail", Ok(_) if ms > 1500 => "warn", _ => "ok" }, seen: if r.is_ok() { format!("answered in {ms} ms") } else { "no answer".into() },
                want: "an answer within 1500 ms".into(), fix: if r.is_ok() { String::new() } else { "Check the database connection of the engine.".into() }, target: "database".into(), ms }
        }
        "mx" => {
            let v = crate::secpx_glue::mx(DOMAIN).await;
            let good = v.iter().any(|(_, h)| h.trim_end_matches('.').eq_ignore_ascii_case(MAIL_HOST));
            Check { key: "mx", label: "MX record", category: "dns", status: if good { "ok" } else { "fail" }, seen: if v.is_empty() { "not found".into() } else { v.iter().map(|(p, h)| format!("{p} {h}")).collect::<Vec<_>>().join(", ") },
                want: format!("points at {MAIL_HOST}"), fix: if good { String::new() } else { format!("Point the MX record of {DOMAIN} at {MAIL_HOST}.") }, target: DOMAIN.into(), ms: t.elapsed().as_millis() as i64 }
        }
        "spf" => txt_check("spf", "SPF record", DOMAIN.into(), "v=spf1", "Publish one SPF record that names the mail server.").await,
        "dkim" => { let n = format!("{}._domainkey.{DOMAIN}", dkim_selector().await); txt_check("dkim", "DKIM key", n, "v=DKIM1", "Publish the DKIM public key at this name.").await }
        "dmarc" => txt_check("dmarc", "DMARC policy", format!("_dmarc.{DOMAIN}"), "v=DMARC1", "Publish a DMARC policy at this name.").await,
        "mail_tls" => {
            let r = tokio::task::spawn_blocking(|| crate::secpx_glue::starttls(MAIL_HOST)).await.unwrap_or_else(|_| Err("the check stopped".into()));
            let (status, seen) = match &r { Ok((v, s)) => ("ok", format!("{v}, {s}")), Err(e) => ("fail", e.clone()) };
            Check { key: "mail_tls", label: "Mail encryption", category: "security", status, seen, want: "encrypted, with a certificate valid for this name".into(), fix: if r.is_ok() { String::new() } else { "Check the certificate and STARTTLS of the mail server.".into() }, target: format!("{MAIL_HOST}:25"), ms: t.elapsed().as_millis() as i64 }
        }
        "mail_cert" => {
            let days = crate::techwatch_glue::mail_chain().await.ok().and_then(|v| v.first().and_then(|d| crate::trustx_core::validity(d))).map(|(_, end)| (end - now_s()).div_euclid(86_400));
            Check { key: "mail_cert", label: "Mail certificate", category: "security", status: days.map(c::cert_state).unwrap_or("unknown"), seen: days.map(|d| format!("{d} days left")).unwrap_or_else(|| "could not be read".into()),
                want: "more than 14 days left".into(), fix: if days.map(|d| d > 14).unwrap_or(true) { String::new() } else { "Renew the mail certificate now.".into() }, target: MAIL_HOST.into(), ms: t.elapsed().as_millis() as i64 }
        }
        "smtp" => port_check("smtp", "Incoming mail", 25).await,
        "submission" => port_check("submission", "Sending mail", 587).await,
        "imap" => port_check("imap", "Mailbox access", 993).await,
        _ => return None,
    })
}

async fn run_all() -> Vec<Check> {
    let mut set = tokio::task::JoinSet::new();
    for (i, k) in KEYS.iter().enumerate() { set.spawn(async move { (i, run_one(k).await) }); }
    let mut v = Vec::new();
    while let Some(r) = set.join_next().await { if let Ok((i, Some(x))) = r { v.push((i, x)); } }
    v.sort_by_key(|x| x.0);
    v.into_iter().map(|x| x.1).collect()
}

fn check_row(k: &Check, at: &str) -> Value {
    // Nothing here repairs itself, so nothing is offered as self-healing.
    json!({ "key": k.key, "label": k.label, "category": k.category, "status": k.status, "detail": if k.fix.is_empty() { k.seen.clone() } else { format!("{}. {}", k.seen, k.fix) },
        "can_self_heal": false, "remedy": if k.fix.is_empty() { Value::Null } else { json!(k.fix) }, "heals_24h": 0, "last_healed_at": null, "checked_at": at })
}

async fn health(u: &str, only: Option<Vec<Check>>) -> R {
    let list = match only { Some(v) => v, None => run_all().await };
    let at = iso(now_s());
    let recent = rows("health runs", &format!("admin_health_runs?select=key,action,outcome,created_at&user_id=eq.{u}&order=created_at.desc&limit=12")).await?;
    let states: Vec<&str> = list.iter().map(|k| k.status).collect();
    Ok(json!({ "score": c::score(&states), "self_heals_24h": 0, "last_run": at, "checks": list.iter().map(|k| check_row(k, &at)).collect::<Vec<_>>(), "recent": recent }))
}

/// "heal" = the check is run again and its true result is kept. The old code wrote "ok" without repairing anything.
async fn heal(u: &str, key: &str) -> R {
    let Some(k) = run_one(key).await else { return Err(fail(StatusCode::NOT_FOUND, "check_not_found", "This check does not exist.")); };
    let outcome = match k.status { "ok" => "ok", "unknown" => "skipped", _ => "failed" };
    let proof = json!({ "key": k.key, "status": k.status, "seen": k.seen, "expected": k.want, "at": iso(now_s()) });
    // SQL E289 admin_health_note289: closed list of checks and outcomes, one line per check per ten seconds, written once and never changed
    let v = crate::sb_rpc("admin_health_note289", json!({ "_user": u, "_key": k.key, "_outcome": outcome, "_state": k.status, "_proof": proof })).await.map_err(|e| down("health run", &e))?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return Err(match txt(&v, "why").as_str() {
            "too_soon" => fail(StatusCode::TOO_MANY_REQUESTS, "wait_a_moment", "This check was just run. Please wait a few seconds."),
            _ => fail(StatusCode::BAD_REQUEST, "not_kept", "This check could not be kept."),
        });
    }
    Ok(json!({ "ok": outcome == "ok", "outcome": outcome, "proof": proof }))
}

async fn diagnostics(u: &str) -> R {
    let runs = rows("proof runs", &format!("admin_diagnostic_runs?select=id,started_at,finished_at,scope,passed,failed,proof_hash,export_ready&user_id=eq.{u}&order=started_at.desc&limit=5")).await?;
    let ids: Vec<String> = runs.iter().map(|r| txt(r, "id")).filter(|i| c::uuid_ok(i)).collect();
    if ids.is_empty() { return Ok(json!({ "runs": [], "chain": Value::Null })); }
    let probes = all_rows("proof lines", &format!("admin_diagnostic_probes?select=run_id,probe,target,result,observed,expected,fix,ms&user_id=eq.{u}&run_id=in.({})&order=id.asc", ids.join(","))).await?;
    let out: Vec<Value> = runs.into_iter().map(|mut r| {
        let id = txt(&r, "id");
        r["probes"] = probes.iter().filter(|p| txt(p, "run_id") == id).cloned().collect();
        r
    }).collect();
    let history = crate::sb_rpc("admin_proof_history289", json!({ "_user": u, "_limit": 5 })).await.unwrap_or(Value::Null);
    Ok(json!({ "runs": out, "chain": history }))
}

async fn diagnostics_run(u: &str) -> R {
    // SQL E289 admin_proof_finish289: ONE transaction makes the run, writes every probe, hashes them SHA-256 AND SHA-512 in the database and chains the pack.
    // Before, three separate writes left a half pack that looked finished after a crash, and the hash was made here.
    let list = run_all().await;
    let probes: Vec<Value> = list.iter().map(|k| json!({ "probe": k.label, "target": k.target, "result": match k.status { "ok" | "warn" => "pass", "fail" => "fail", _ => "unknown" },
        "observed": short(&k.seen), "expected": short(&k.want), "fix": if k.fix.is_empty() { Value::Null } else { json!(short(&k.fix)) }, "ms": k.ms.min(120_000) })).collect();
    let v = crate::sb_rpc("admin_proof_finish289", json!({ "_user": u, "_probes": probes })).await.map_err(|e| down("proof pack", &e))?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return Err(match txt(&v, "why").as_str() {
            "too_soon" => fail(StatusCode::TOO_MANY_REQUESTS, "wait_a_minute", "A run was started less than a minute ago. Please wait a moment."),
            _ => fail(StatusCode::BAD_GATEWAY, "not_kept", "The proof pack could not be kept. Nothing half-written was left. Please try again."),
        });
    }
    Ok(json!({ "run": { "id": opt(&v, "run_id"), "scope": "all", "passed": opt(&v, "passed"), "failed": opt(&v, "failed"), "proof_hash": opt(&v, "proof256"),
        "proof512": opt(&v, "proof512"), "seq": opt(&v, "seq"), "export_ready": true, "probes": probes } }))
}

/// A probe text is kept to 300 letters (the database refuses more); cut on a letter boundary.
fn short(t: &str) -> String { t.chars().take(300).collect() }

// ── kept records ─────────────────────────────────────────────────────────────────────────────────────────────────────────────

async fn storage(u: &str) -> R {
    let since = iso(now_s() - 400 * 86_400);
    let v = all_rows("storage", &format!("admin_storage_snapshots?select=day,mailbox,used_bytes,quota_bytes,attachment_bytes,trash_bytes,duplicate_bytes&user_id=eq.{u}&day=gte.{}&order=day.desc,mailbox.asc", &since[..10])).await?;
    let mut by: std::collections::BTreeMap<String, Vec<&Value>> = Default::default();
    for s in &v { by.entry(txt(s, "mailbox")).or_default().push(s); }
    // each mailbox counts with its own newest day: the old code dropped a mailbox that had no line on the very last day
    let mut list: Vec<(i64, Value)> = by.iter().map(|(name, l)| {
        let (new, old) = (l[0], l[l.len() - 1]);
        let days = c::day_no(&txt(new, "day")).unwrap_or(0) - c::day_no(&txt(old, "day")).unwrap_or(0);
        let per = if days > 0 { c::growth(num(new, "used_bytes"), num(old, "used_bytes"), days) } else { 0 };
        let (used, quota) = (num(new, "used_bytes"), num(new, "quota_bytes"));
        (used, json!({ "mailbox": name, "used_bytes": used, "quota_bytes": quota, "growth_bytes_per_day": per, "days_until_full": c::days_until_full(used, quota, per), "reclaimable_bytes": num(new, "trash_bytes") + num(new, "duplicate_bytes") }))
    }).collect();
    list.sort_by_key(|x| std::cmp::Reverse(x.0));
    let sum = |k: &str| by.values().map(|l| num(l[0], k)).sum::<i64>();
    let (used, quota, trash, dup) = (sum("used_bytes"), sum("quota_bytes"), sum("trash_bytes"), sum("duplicate_bytes"));
    let per: i64 = list.iter().map(|x| num(&x.1, "growth_bytes_per_day")).sum();
    Ok(json!({ "used_bytes": used, "quota_bytes": quota, "growth_bytes_per_day": per, "days_until_full": c::days_until_full(used, quota, per), "reclaimable_bytes": trash + dup,
        "mailboxes": list.into_iter().map(|x| x.1).collect::<Vec<_>>(),
        "reclaim": [{ "label": "Trash", "bytes": trash, "safe": true }, { "label": "Duplicate attachments", "bytes": dup, "safe": true }, { "label": "All attachments (needs review)", "bytes": sum("attachment_bytes"), "safe": false }] }))
}

async fn incidents(u: &str) -> R {
    let v = rows("incidents", &format!("admin_incidents?select=id,title,severity,status,surface,started_at,resolved_at,impact,cause,fix,prevention,auto_detected&user_id=eq.{u}&order=started_at.desc&limit=20")).await?;
    let ids: Vec<String> = v.iter().map(|r| txt(r, "id")).filter(|i| c::uuid_ok(i)).collect();
    if ids.is_empty() { return Ok(json!({ "incidents": [] })); }
    let ev = all_rows("incident lines", &format!("admin_incident_events?select=incident_id,at,actor,kind,message&user_id=eq.{u}&incident_id=in.({})&order=at.asc,id.asc", ids.join(","))).await?;
    let out: Vec<Value> = v.into_iter().map(|mut i| {
        let id = txt(&i, "id");
        i["minutes"] = match (c::unix_s(&txt(&i, "started_at")), c::unix_s(&txt(&i, "resolved_at"))) { (Some(a), Some(b)) => json!(((b - a) / 60).max(1)), _ => Value::Null };
        i["events"] = ev.iter().filter(|e| txt(e, "incident_id") == id).cloned().collect();
        i
    }).collect();
    Ok(json!({ "incidents": out }))
}

async fn monitoring(u: &str, input: &Value) -> R {
    let hours = input.get("hours").and_then(|h| h.as_i64()).unwrap_or(24).clamp(1, 72);
    let v = all_rows("delivery", &format!("admin_delivery_events?select=id,at,direction,address,remote,state,reason_code,human_reason,fixable&user_id=eq.{u}&at=gte.{}&order=at.desc,id.asc", c::enc(&iso(now_s() - hours * 3600)))).await?;
    let n = |s: &str| v.iter().filter(|r| txt(r, "state") == s).count() as i64;
    let mut why: std::collections::BTreeMap<String, (String, bool, i64)> = Default::default();
    for r in v.iter().filter(|r| !matches!(txt(r, "state").as_str(), "sent" | "queued")) {
        let code = Some(txt(r, "reason_code")).filter(|s| !s.is_empty()).unwrap_or_else(|| "unknown".into());
        let e = why.entry(code).or_insert_with(|| (Some(txt(r, "human_reason")).filter(|s| !s.is_empty()).unwrap_or_else(|| "The receiving server gave no reason".into()), is(r, "fixable"), 0));
        e.2 += 1;
    }
    let mut reasons: Vec<Value> = why.into_iter().map(|(k, (h, f, n))| json!({ "reason_code": k, "human_reason": h, "fixable": f, "count": n })).collect();
    reasons.sort_by_key(|r| std::cmp::Reverse(num(r, "count")));
    let sent = n("sent");
    // a mail still in the queue has not been decided yet, so it is not counted against the rate
    let done = v.len() as i64 - n("queued");
    Ok(json!({ "window_hours": hours, "sent": sent, "queued": n("queued"), "deferred": n("deferred"), "bounced": n("bounced"), "rejected": n("rejected"), "delivery_rate": c::percent(sent, done), "reasons": reasons, "recent": v.iter().take(40).cloned().collect::<Vec<_>>() }))
}

async fn logs(u: &str, input: &Value) -> R {
    // the level and the words are checked here first (c::log_filter), then searched in the database (SQL E289 admin_log_search289): the words are data, % and _ are plain letters
    if c::log_filter(u, &txt(input, "level"), &txt(input, "q")).is_none() { return Err(bad("bad_level", "Please choose one of the listed levels.")); }
    let v = crate::sb_rpc("admin_log_search289", json!({ "_user": u, "_level": txt(input, "level"), "_q": c::log_words(&txt(input, "q")) })).await.map_err(|e| down("logs", &e))?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) { return Err(bad("bad_level", "Please choose one of the listed levels.")); }
    Ok(json!({ "logs": v.get("logs").cloned().unwrap_or(json!([])) }))
}

async fn reports(u: &str) -> R {
    let v = rows("reports", &format!("admin_reports?select=id,period,title,status,numbers,highlights,created_at&user_id=eq.{u}&order=created_at.desc&limit=12")).await?;
    Ok(json!({ "reports": v }))
}

async fn report_make(u: &str, input: &Value) -> R {
    let period = Some(txt(input, "period")).filter(|p| !p.is_empty()).unwrap_or_else(|| iso(now_s())[..7].to_string());
    if c::month(&period).is_none() { return Err(bad("bad_period", "Please choose a month.")); }
    // SQL E289 admin_report_make289: every number counted in the database inside the month's exact bounds, in one transaction, with SHA-256 AND SHA-512 of the numbers.
    // Before, four separate counts were made here and a count that failed was written as 0.
    let v = crate::sb_rpc("admin_report_make289", json!({ "_user": u, "_period": period })).await.map_err(|e| down("report", &e))?;
    if v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
        return Err(match txt(&v, "why").as_str() {
            "period_in_future" => bad("future_month", "This month has not started yet."),
            _ => bad("bad_period", "Please choose a month."),
        });
    }
    Ok(json!({ "report": opt(&v, "report") }))
}

// ── speed ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────

async fn samples(u: &str, hours: i64) -> Result<Vec<c::Sample>, Resp> {
    let v = all_rows("samples", &format!("perf_samples?select=action,surface,duration_ms,device_fingerprint&user_id=eq.{u}&at=gt.{}&order=at.desc,id.asc", c::enc(&iso(now_s() - hours * 3600)))).await?;
    Ok(v.iter().map(|s| c::Sample { action: txt(s, "action"), surface: s.get("surface").and_then(|x| x.as_str()).map(String::from), ms: num(s, "duration_ms"), device: s.get("device_fingerprint").and_then(|x| x.as_str()).map(String::from) }).collect())
}

fn sorted(l: &[&c::Sample]) -> Vec<i64> { let mut v: Vec<i64> = l.iter().map(|s| s.ms).collect(); v.sort_unstable(); v }

async fn budgets(u: &str) -> Result<(Vec<Value>, Vec<c::Sample>), Resp> {
    let b = rows("budgets", &format!("perf_budgets?select=action,label,budget_ms&user_id=eq.{u}&order=budget_ms.asc")).await?;
    let s = samples(u, 24).await?;
    let out = b.iter().map(|b| {
        let act = txt(b, "action");
        let mine: Vec<&c::Sample> = s.iter().filter(|x| x.action == act).collect();
        let (l, ms) = (sorted(&mine), num(b, "budget_ms"));
        let p95 = c::pct(&l, 0.95);
        json!({ "action": act, "label": txt(b, "label"), "budget_ms": ms, "p50_ms": c::pct(&l, 0.5), "p95_ms": p95, "p99_ms": c::pct(&l, 0.99), "samples": l.len(), "state": c::budget_state(p95, ms), "worst_surface": c::surfaces(&mine).first().map(|x| x.0.clone()) })
    }).collect();
    Ok((out, s))
}

async fn perf_dashboard(u: &str) -> R {
    let since = c::enc(&iso(now_s() - 86_400));
    let (b, s) = budgets(u).await?;
    let pf = all_rows("prefetch", &format!("perf_prefetch_events?select=outcome,saved_ms&user_id=eq.{u}&at=gt.{since}&order=at.desc,id.asc")).await?;
    let cold = count("cold starts", &format!("perf_surface_starts?select=id&user_id=eq.{u}&cold=is.true&at=gt.{since}")).await?;
    let regs = count("regressions", &format!("perf_regressions?select=id&user_id=eq.{u}&state=eq.open")).await?;
    let with: Vec<&Value> = b.iter().filter(|x| txt(x, "state") != "no_data").collect();
    let pass = with.iter().filter(|x| txt(x, "state") == "pass").count() as i64;
    let hits: Vec<&Value> = pf.iter().filter(|e| txt(e, "outcome") == "hit").collect();
    let mut advice: Vec<Value> = with.iter().filter(|x| txt(x, "state") == "fail").take(4).map(|r| {
        let w = txt(r, "worst_surface");
        json!({ "title": format!("{} is over budget", txt(r, "label")), "detail": format!("p95 {} ms against a budget of {} ms{}.", num(r, "p95_ms"), num(r, "budget_ms"), if w.is_empty() { String::new() } else { format!(", worst on {w}") }), "severity": "high" })
    }).collect();
    if with.is_empty() { advice.push(json!({ "title": "Nothing measured yet", "detail": "No timing was recorded in the last 24 hours.", "severity": "low" })); }
    if regs > 0 { advice.push(json!({ "title": "A release made something slower", "detail": "Review the open entries on the Regressions page.", "severity": "medium" })); }
    let mut slow: Vec<&&Value> = with.iter().collect();
    slow.sort_by(|a, b| (num(b, "p95_ms") * num(a, "budget_ms").max(1)).cmp(&(num(a, "p95_ms") * num(b, "budget_ms").max(1))));
    let all = sorted(&s.iter().collect::<Vec<_>>());
    Ok(json!({ "score": c::percent(pass, with.len() as i64).unwrap_or(0), "p95_ms": c::pct(&all, 0.95), "budgets_passing": pass, "budgets_total": b.len(),
        "prefetch_hit_rate": if pf.is_empty() { Value::Null } else { json!(hits.len() as f64 / pf.len() as f64) }, "ms_saved_24h": hits.iter().map(|e| num(e, "saved_ms")).sum::<i64>(),
        "cold_starts_24h": cold, "open_regressions": regs, "advice": advice,
        "slowest": slow.iter().take(5).map(|r| json!({ "action": txt(r, "action"), "p95_ms": num(r, "p95_ms"), "budget_ms": num(r, "budget_ms") })).collect::<Vec<_>>() }))
}

async fn prefetch(u: &str) -> R {
    let since = c::enc(&iso(now_s() - 7 * 86_400));
    let ev = all_rows("prefetch", &format!("perf_prefetch_events?select=surface,outcome,saved_ms&user_id=eq.{u}&at=gt.{since}&order=at.desc,id.asc")).await?;
    let st = all_rows("starts", &format!("perf_surface_starts?select=surface,first_paint_ms,warm_ms,cold&user_id=eq.{u}&at=gt.{since}&order=at.desc,id.asc")).await?;
    let mut by: std::collections::BTreeMap<String, (i64, i64, i64)> = Default::default();
    for e in &ev { let x = by.entry(txt(e, "surface")).or_default(); x.0 += 1; if txt(e, "outcome") == "hit" { x.1 += 1; x.2 += num(e, "saved_ms"); } }
    let mut cm: std::collections::BTreeMap<String, (Vec<i64>, Vec<i64>, i64)> = Default::default();
    for s in &st {
        let x = cm.entry(txt(s, "surface")).or_default();
        if s.get("first_paint_ms").is_some_and(|v| v.is_number()) { x.0.push(num(s, "first_paint_ms")); }
        if s.get("warm_ms").is_some_and(|v| v.is_number()) { x.1.push(num(s, "warm_ms")); }
        if is(s, "cold") { x.2 += 1; }
    }
    let avg = |l: &[i64]| if l.is_empty() { Value::Null } else { json!(l.iter().sum::<i64>() / l.len() as i64) };
    let hits: i64 = by.values().map(|x| x.1).sum();
    let saved: i64 = by.values().map(|x| x.2).sum();
    let mut p: Vec<Value> = by.into_iter().map(|(s, (n, h, ms))| json!({ "surface": s, "predicted": n, "opened": h, "accuracy": h as f64 / n.max(1) as f64, "avg_saved_ms": if h == 0 { 0 } else { ms / h } })).collect();
    p.sort_by_key(|x| std::cmp::Reverse(num(x, "predicted"))); p.truncate(12);
    let mut cs: Vec<Value> = cm.into_iter().map(|(s, (f, w, n))| json!({ "surface": s, "first_paint_ms": avg(&f), "warm_ms": avg(&w), "cold_starts": n })).collect();
    cs.sort_by_key(|x| std::cmp::Reverse(num(x, "cold_starts"))); cs.truncate(12);
    Ok(json!({ "hit_rate": if ev.is_empty() { Value::Null } else { json!(hits as f64 / ev.len() as f64) }, "hits": hits, "misses": ev.len() as i64 - hits, "ms_saved": saved, "predictions": p, "cold_surfaces": cs }))
}

async fn traces(u: &str) -> R {
    let v = rows("traces", &format!("perf_search_traces?select=id,query,at,total_ms,rows_returned,cached,stages&user_id=eq.{u}&order=at.desc&limit=20")).await?;
    Ok(json!({ "traces": v.iter().map(|r| {
        let st = r.get("stages").and_then(|s| s.as_array()).cloned().unwrap_or_default();
        let slow = st.iter().rev().max_by_key(|s| num(s, "ms")).map(|s| txt(s, "stage"));
        json!({ "id": opt(r, "id"), "query": opt(r, "query"), "at": opt(r, "at"), "total_ms": num(r, "total_ms"), "rows": num(r, "rows_returned"), "cached": is(r, "cached"), "stages": st, "slowest_stage": slow })
    }).collect::<Vec<_>>() }))
}

async fn devices(u: &str) -> R {
    let d = rows("devices", &format!("perf_device_profiles?select=id,fingerprint,label,platform,browser,network,downlink_mbps,rtt_ms,last_seen_at&user_id=eq.{u}&order=last_seen_at.desc&limit=50")).await?;
    let s = samples(u, 24 * 7).await?;
    Ok(json!({ "devices": d.into_iter().map(|d| {
        let fp = txt(&d, "fingerprint");
        let mine: Vec<&c::Sample> = s.iter().filter(|x| x.device.as_deref() == Some(fp.as_str())).collect();
        let l = sorted(&mine);
        // the fingerprint itself stays on the server
        let mut o: Map<String, Value> = d.as_object().cloned().unwrap_or_default();
        o.remove("fingerprint");
        o.insert("downlink_mbps".into(), d.get("downlink_mbps").and_then(|x| x.as_f64().or_else(|| x.as_str().and_then(|t| t.parse().ok()))).map(|f| json!(f)).unwrap_or(Value::Null));
        o.insert("p95_ms".into(), json!(c::pct(&l, 0.95)));
        o.insert("samples".into(), json!(l.len()));
        o.insert("slow_surfaces".into(), c::surfaces(&mine).into_iter().take(5).map(|(n, v)| json!({ "surface": n, "p95_ms": v })).collect());
        Value::Object(o)
    }).collect::<Vec<_>>() }))
}

async fn regressions(u: &str) -> R {
    let v = rows("regressions", &format!("perf_regressions?select=id,action,release,previous_release,before_p95_ms,after_p95_ms,delta_pct,state,detected_at,advice&user_id=eq.{u}&order=detected_at.desc&limit=50")).await?;
    Ok(json!({ "regressions": v }))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn platx_time_text_goes_both_ways() {
        for t in [0, 951_782_400, 1_798_430_000, 1_830_297_599] { assert_eq!(c::unix_s(&iso(t)), Some(t), "{}", iso(t)); }
        assert_eq!(iso(1_798_432_496), "2026-12-28T04:34:56Z");
    }
    #[test]
    fn platx_never_offers_a_repair_it_can_not_do() {
        let k = Check { key: "spf", label: "SPF record", category: "dns", status: "fail", seen: "not found".into(), want: "x".into(), fix: "Publish it.".into(), target: DOMAIN.into(), ms: 1 };
        let v = check_row(&k, "t");
        assert_eq!(v["can_self_heal"], json!(false));
        assert_eq!(v["detail"], json!("not found. Publish it."));
    }
    #[test]
    fn platx_reads_numbers_of_every_shape() {
        let v = json!({ "a": 5, "b": "7", "c": 2.6, "d": null });
        assert_eq!((num(&v, "a"), num(&v, "b"), num(&v, "c"), num(&v, "d"), num(&v, "e")), (5, 7, 3, 0, 0));
    }
}
