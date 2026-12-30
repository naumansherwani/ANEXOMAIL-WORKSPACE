// ============================================================================
// orgx_glue.rs — the I/O half of the Organisation area (P7 AW-MIGRATE, 11 Dec 2026). Rust PRIMARY; the Bun route stays only as the old fallback (Pro) and is never used on Max.
//
// Nineteen procedures the screens call, plus six thin extras for the SQL doors that exist beyond the Lovable code (org.breakGlass.revoke, org.staffAccess, org.evidencePack, org.chainProof, org.membersAsOf, org.riskScan), all scoped to the CALLER'S organisation (the browser is never trusted for role or organisation):
//   reads    org.overview org.roles org.privilegeRadar org.departments org.policies org.sessions org.anomalies org.proof org.compliance org.graph org.breakGlass
//            org.audit (+ head and RFC 9162 Merkle root)   org.audit.verify (+ head and Merkle root)        [audit needs the capability org.audit.read]
//   reads    org.policies.simulate (the policy is always looked up INSIDE the caller's organisation: the Bun code looked it up by id alone)   org.members.blastRadius [org.members.revoke]
//   writes   org.members.revoke  org.policies.toggle  org.sessions.kill  org.breakGlass.grant  org.breakGlass.revoke (ends a grant early: the customer lockbox)
//   reads    org.staffAccess (every Anexomail staff access to this company, from the company's own chain)  org.evidencePack (one read-only answer for an auditor)
//            org.chainProof (a receipt for one admin action, OR the consistency proof between two sizes; RFC 9162)  org.membersAsOf (who was a member with which role at a past moment, or one person's timeline)
//   writes   org.riskScan (opens alerts for impossible travel, an admin without MFA, a dormant admin; one chain line when it opened something)
//            Every write goes through ONE SQL door of E224 (a single transaction: role check under the chain lock, the kill switch, the change, the audit line). The engine never
//            writes the change and the audit line in two steps, so a crash can never leave a change without its line.
// Rules live in orgx_core.rs (unit-tested). The founder god view (/founder/org/*) is founder code and is NOT here. org.members and org.mailboxes.* stay in their own modules.
//
// Child module of the crate root (main.rs): uses `crate::sb`, `crate::sb_rpc`, `crate::sb_count`, `crate::auth_user`, `crate::ok`, `crate::err`.
// merkle_core.rs (awam's own copy of the RFC 9162 tree rule, sha2) is declared by the installer (need_mods). No new dependency.
// ============================================================================

use crate::merkle_core as mk;
use crate::orgx_core as oc;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::collections::HashMap;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    matches!(
        proc,
        "org.overview"
            | "org.roles"
            | "org.privilegeRadar"
            | "org.departments"
            | "org.policies"
            | "org.policies.simulate"
            | "org.policies.toggle"
            | "org.sessions"
            | "org.sessions.kill"
            | "org.anomalies"
            | "org.proof"
            | "org.audit"
            | "org.audit.verify"
            | "org.compliance"
            | "org.graph"
            | "org.breakGlass"
            | "org.breakGlass.grant"
            | "org.members.blastRadius"
            | "org.members.revoke"
            | "org.breakGlass.revoke"
            | "org.staffAccess"
            | "org.evidencePack"
            | "org.chainProof"
            | "org.membersAsOf"
            | "org.riskScan"
            | "org.export.make"
            | "org.export.fetch"
    )
}

fn fail(status: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(status, code, msg).into_response()
}

fn fail_code(code: &str) -> Resp {
    let s = StatusCode::from_u16(oc::error_status(code)).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR);
    fail(s, code, code)
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

/// A string field that is present and not empty.
fn so(v: &Value, k: &str) -> Option<String> {
    let s = st(v, k);
    if s.is_empty() {
        None
    } else {
        Some(s)
    }
}

/// A field as JSON, null when absent.
fn jv(v: &Value, k: &str) -> Value {
    v.get(k).cloned().unwrap_or(Value::Null)
}

/// `a ?? b ?? c` for JSON fields: the first value that is not null.
fn coalesce(v: &Value, keys: &[&str]) -> Value {
    for k in keys {
        if let Some(x) = v.get(*k) {
            if !x.is_null() {
                return x.clone();
            }
        }
    }
    Value::Null
}

/// An integer from a JSON number or a numeric string (the browser sends query values as text); anything else = 0.
fn int_of(v: &Value, k: &str) -> i64 {
    match v.get(k) {
        Some(Value::Number(n)) => n.as_f64().map(|f| f as i64).unwrap_or(0),
        Some(Value::String(s)) => oc::num_of(Some(s)),
        _ => 0,
    }
}

fn rows_of(v: &Value) -> Vec<Value> {
    v.as_array().cloned().unwrap_or_default()
}

fn now_ms() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

/// A table read that never fails the request: a missing table or column means "nothing there" (same as the Bun `safe()`).
async fn sel(path: &str) -> Vec<Value> {
    let (url, key) = match crate::sb() {
        Some(x) => x,
        None => return vec![],
    };
    let res = reqwest::Client::new()
        .get(format!("{url}/rest/v1/{path}"))
        .header("apikey", &key)
        .header("authorization", format!("Bearer {key}"))
        .send()
        .await;
    match res {
        Ok(r) if r.status().is_success() => rows_of(&r.json::<Value>().await.unwrap_or(Value::Null)),
        _ => vec![],
    }
}

fn org_q(table: &str, select: &str, org: &str) -> String {
    format!("{table}?select={select}&org_id=eq.{}", oc::pct(org))
}

/* ------------------------------------------------------------------ ctx */

pub(crate) struct Ctx {
    pub(crate) id: String,
    label: String,
    pub(crate) org: String,
    role: &'static str,
}

/// Who is asking, in which organisation, with which role. A revoked, removed or suspended membership does not count. No "first organisation" fallback.
pub(crate) async fn ctx(token: &str, input: &Value) -> Result<Ctx, Resp> {
    let (id, email) = match crate::auth_user(token).await {
        Some(x) => x,
        None => return Err(fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized")),
    };
    if !oc::is_uuid(&id) {
        return Err(fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"));
    }
    let mine = sel(&format!("org_members?select=*&user_id=eq.{}", oc::pct(&id))).await;
    let live: Vec<Value> = mine
        .into_iter()
        .filter(|m| {
            let s = st(m, "status").to_ascii_lowercase();
            !st(m, "org_id").is_empty() && s != "revoked" && s != "removed" && s != "suspended"
        })
        .collect();
    if live.is_empty() {
        return Err(fail(StatusCode::CONFLICT, "no_workspace", "no_workspace"));
    }
    let requested = st(input, "org_id");
    let pick = live
        .iter()
        .find(|m| !requested.is_empty() && st(m, "org_id") == requested)
        .unwrap_or(&live[0]);
    let email = email.trim().to_string();
    Ok(Ctx {
        label: if email.is_empty() { id.clone() } else { email },
        id,
        org: st(pick, "org_id"),
        role: oc::role_or_member(&st(pick, "role")),
    })
}

fn need(c: &Ctx, cap: &str) -> Option<Resp> {
    if oc::can(c.role, cap) {
        None
    } else {
        Some(fail(StatusCode::FORBIDDEN, "forbidden", &format!("needs {}", oc::needs(cap).join(", "))))
    }
}

/// ORG-155 (12 Dec 2026): what PostgREST (or the transport) said when a SQL door failed, cut down to the two fields that NAME the cause: its code and its message.
/// Never the details (they can hold row values) and never the request. Until now the engine threw this away and a live 500 had no reason anyone could read.
fn door_reason(raw: &str) -> String {
    let clip = |s: &str, n: usize| -> String { s.chars().filter(|c| !c.is_control()).take(n).collect() };
    match serde_json::from_str::<Value>(raw) {
        Ok(v) if v.is_object() => {
            let code = v.get("code").and_then(|x| x.as_str()).unwrap_or("");
            let msg = v.get("message").and_then(|x| x.as_str()).unwrap_or("");
            if code.is_empty() && msg.is_empty() {
                "an answer with neither a code nor a message".to_string()
            } else {
                format!("code {} message {}", clip(code, 24), clip(msg, 220))
            }
        }
        _ => format!("not a database answer: {}", clip(raw, 140)),
    }
}

/// One SQL door: transport failure = 500, {ok:false,error} = the mapped status, {ok:true} = the JSON.
async fn door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Err(why) => {
            // the reason goes to the engine log (pm2), never to the screen and never with the request
            eprintln!("orgx: door {func} failed: {}", door_reason(&why));
            Err(fail(StatusCode::INTERNAL_SERVER_ERROR, "org_failed", "org_failed"))
        }
        Ok(v) => {
            if v.get("ok").and_then(|x| x.as_bool()) == Some(true) {
                Ok(v)
            } else {
                let code = v.get("error").and_then(|x| x.as_str()).unwrap_or("org_failed");
                Err(fail_code(code))
            }
        }
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let c = match ctx(token, input).await {
        Ok(c) => c,
        Err(r) => return r,
    };
    match proc {
        "org.overview" => overview(&c).await,
        "org.roles" => roles(&c).await,
        "org.privilegeRadar" => privilege_radar(&c).await,
        "org.departments" => departments(&c).await,
        "org.policies" => policies(&c).await,
        "org.policies.simulate" => policy_simulate(&c, input).await,
        "org.policies.toggle" => policy_toggle(&c, input).await,
        "org.sessions" => sessions(&c).await,
        "org.sessions.kill" => session_kill(&c, input).await,
        "org.anomalies" => anomalies(&c).await,
        "org.proof" => proof(&c).await,
        "org.audit" => audit(&c).await,
        "org.audit.verify" => audit_verify(&c).await,
        "org.compliance" => compliance(&c).await,
        "org.graph" => graph(&c, input).await,
        "org.breakGlass" => break_glass_list(&c).await,
        "org.breakGlass.grant" => break_glass_grant(&c, input).await,
        "org.members.blastRadius" => blast_radius(&c, input).await,
        "org.members.revoke" => member_revoke(&c, input).await,
        "org.breakGlass.revoke" => break_glass_revoke(&c, input).await,
        "org.staffAccess" => staff_access(&c).await,
        "org.evidencePack" => evidence_pack(&c).await,
        "org.chainProof" => chain_proof(&c, input).await,
        "org.membersAsOf" => members_as_of(&c, input).await,
        "org.riskScan" => risk_scan(&c).await,
        "org.export.make" => export_make(&c, input).await,
        "org.export.fetch" => export_fetch(&c, input).await,
        _ => fail(StatusCode::NOT_FOUND, "procedure_not_in_rust", proc),
    }
}

/* ----------------------------------------------------------- reads */

/// The people of this list who sign in with a passkey, read in pieces of 150.
async fn passkey_holders(ids: &[String]) -> std::collections::HashSet<String> {
    let mut out = std::collections::HashSet::new();
    for chunk in ids.chunks(150) {
        let q = format!("webauthn_credentials?select=user_id&user_id=in.({})", chunk.join(","));
        for r in sel(&q).await {
            out.insert(st(&r, "user_id"));
        }
    }
    out
}

async fn overview(c: &Ctx) -> Resp {
    let members = sel(&org_q("org_members", "*", &c.org)).await;
    let departments = sel(&org_q("org_departments", "id", &c.org)).await;
    let policies = sel(&org_q("org_policies", "id,enabled", &c.org)).await;
    let proof = sel(&org_q("org_dns_proof", "*", &c.org)).await;
    let anomalies = sel(&org_q("org_anomalies", "id,state", &c.org)).await;
    let o = sel(&format!("organisations?select=*&id=eq.{}&limit=1", oc::pct(&c.org)))
        .await
        .into_iter()
        .next()
        .unwrap_or(Value::Null);
    let status_of = |m: &Value| {
        let s = st(m, "status");
        if s.is_empty() {
            "active".to_string()
        } else {
            s
        }
    };
    let active: Vec<&Value> = members.iter().filter(|m| status_of(m) == "active").collect();
    // Loophole closed 27 Dec 2026 (his 10 Nov word: awam has NO 2FA at all, and his 27 Dec 21:53 "SAB PE HAAN HAI"): the score gave 55 of its
    // 100 points to a second factor that no awam customer can ever turn on, so no company could pass 45. The same 55 points now go to the
    // share of active people who sign in with a passkey (E269 passkey-only sign-in), read from webauthn_credentials in pieces of 150.
    let ids: Vec<String> = active.iter().map(|m| st(m, "user_id")).filter(|u| oc::is_uuid(u)).collect();
    let with_passkey = passkey_holders(&ids).await;
    let passkey_on = ids.iter().filter(|u| with_passkey.contains(*u)).count();
    let dns_green = if proof.is_empty() { None } else { Some(proof.iter().all(|p| st(p, "state") == "ok")) };
    let open_risks = anomalies.iter().filter(|a| st(a, "state") == "open").count();
    let score = oc::overview_score(active.len(), passkey_on, dns_green, open_risks);
    // E237 (his 13 Dec 2026 word: only his note counts): the seats of a company are the seat cap of ITS package (his table: Business 60, Business Pro 570,
    // Business Premium 7000, Business Max unlimited on the card), never the number of people already in it. organisations has no seats column, so the page showed 1/1.
    // Before E237 is installed the old way stays (a seats column if one exists, else the active count).
    let pkg = crate::sb_rpc("package_org_seats237", json!({ "p_org": c.org })).await.unwrap_or(Value::Null);
    let pkg_plan = pkg.get("plan").cloned().unwrap_or(Value::Null);
    let pkg_unlimited = pkg.get("unlimited").and_then(|x| x.as_bool()).unwrap_or(false);
    let seats_total = match pkg.get("seats_total") {
        Some(v) if v.is_number() && !pkg_unlimited => v.clone(),
        Some(_) if pkg_unlimited => Value::Null,
        _ => {
            let v = coalesce(&o, &["seats_paid", "seats"]);
            if v.is_null() {
                json!(active.len())
            } else {
                v
            }
        }
    };
    crate::ok(json!({
        "name": so(&o, "name").unwrap_or_else(|| "ANEXOMAIL Workspace".to_string()),
        "primary_domain": coalesce(&o, &["primary_domain", "domain"]),
        "plan": if pkg_plan.is_null() { jv(&o, "plan") } else { pkg_plan },
        "seats_used": active.len(),
        "seats_total": seats_total,
        "seats_unlimited": pkg_unlimited,
        "members_active": active.len(),
        "members_suspended": members.iter().filter(|m| st(m, "status") == "suspended").count(),
        "departments": departments.len(),
        "policies_active": policies.iter().filter(|p| p.get("enabled").and_then(|x| x.as_bool()) == Some(true)).count(),
        "security_score": score,
        "dns_all_green": dns_green,
        "open_risks": open_risks,
        "last_audit_at": Value::Null
    }))
    .into_response()
}

/// `(row.role ?? "member")` as written in the row.
fn raw_role(m: &Value) -> String {
    match m.get("role") {
        Some(Value::String(s)) => s.clone(),
        _ => "member".to_string(),
    }
}

async fn roles(c: &Ctx) -> Resp {
    let rows = sel(&org_q("org_members", "role", &c.org)).await;
    let count = |r: &str| rows.iter().filter(|x| raw_role(x) == r).count();
    let roles: Vec<Value> = oc::ROLE_CARDS
        .iter()
        .map(|(r, label, desc)| json!({ "role": r, "label": label, "description": desc, "members": count(r) }))
        .collect();
    let caps: Vec<Value> = oc::CAPS.iter().map(|(k, l, rs)| json!({ "key": k, "label": l, "roles": rs })).collect();
    crate::ok(json!({ "roles": roles, "capabilities": caps })).into_response()
}

async fn privilege_radar(c: &Ctx) -> Resp {
    let rows = sel(&org_q("org_members", "*", &c.org)).await;
    let usage = sel(&org_q("org_privilege_usage", "*", &c.org)).await;
    let now = now_ms() / 1000;
    let mut findings: Vec<Value> = vec![];
    for r in rows.iter().filter(|r| oc::is_radar_role(&st(r, "role"))) {
        let uid = st(r, "user_id");
        let last = usage
            .iter()
            .find(|u| st(u, "user_id") == uid)
            .and_then(|u| so(u, "last_used_at"))
            .and_then(|t| oc::parse_iso_epoch(&t));
        let days = oc::days_unused(last, now);
        if days >= 30 {
            let role = st(r, "role");
            findings.push(json!({
                "user_id": uid, "email": st(r, "email"), "role": role, "days_unused": days,
                "recommendation": oc::radar_recommendation(&role, days)
            }));
        }
    }
    crate::ok(json!({ "findings": findings })).into_response()
}

async fn departments(c: &Ctx) -> Resp {
    let rows = sel(&format!("{}&order=name.asc", org_q("org_departments", "*", &c.org))).await;
    let list: Vec<Value> = rows
        .iter()
        .map(|d| {
            json!({
                "id": jv(d, "id"), "name": jv(d, "name"), "shared_address": jv(d, "shared_address"),
                "members": coalesce(d, &["members_count"]).as_i64().unwrap_or(0),
                "sla_minutes": jv(d, "sla_minutes"),
                "escalation_chain": match d.get("escalation_chain") { Some(Value::Array(a)) => Value::Array(a.clone()), _ => json!([]) },
                "budget_monthly": jv(d, "budget_monthly"),
                "currency": so(d, "currency").unwrap_or_else(|| "GBP".to_string()),
                "open_threads": coalesce(d, &["open_threads"]).as_i64().unwrap_or(0),
                "breached_sla": coalesce(d, &["breached_sla"]).as_i64().unwrap_or(0)
            })
        })
        .collect();
    crate::ok(json!({ "departments": list })).into_response()
}

async fn policies(c: &Ctx) -> Resp {
    let rows = sel(&format!("{}&order=name.asc", org_q("org_policies", "*", &c.org))).await;
    let list: Vec<Value> = rows
        .iter()
        .map(|p| {
            json!({
                "id": jv(p, "id"), "name": jv(p, "name"), "kind": so(p, "kind").unwrap_or_else(|| "access".to_string()),
                "description": st(p, "description"),
                "enabled": p.get("enabled").and_then(|x| x.as_bool()) == Some(true),
                "updated_at": jv(p, "updated_at")
            })
        })
        .collect();
    crate::ok(json!({ "policies": list })).into_response()
}

async fn policy_simulate(c: &Ctx, input: &Value) -> Resp {
    let policy_id = st(input, "policy_id");
    if policy_id.is_empty() {
        return fail_code("policy_id_required");
    }
    if !oc::is_uuid(&policy_id) {
        return fail_code("policy_not_found");
    }
    // looked up INSIDE the caller's organisation (the Bun twin looked it up by id alone)
    let pol = sel(&format!("org_policies?select=*&id=eq.{}&org_id=eq.{}&limit=1", oc::pct(&policy_id), oc::pct(&c.org)))
        .await
        .into_iter()
        .next();
    let pol = match pol {
        Some(p) => p,
        None => return fail_code("policy_not_found"),
    };
    let kind = st(&pol, "kind");
    let sk = oc::sim_kind(&kind);
    let mut examples: Vec<String> = vec![];
    let blocked = match sk {
        oc::SimKind::NoPasskey => {
            let m = sel(&org_q("org_members", "*", &c.org)).await;
            let ids: Vec<String> = m.iter().map(|x| st(x, "user_id")).filter(|u| oc::is_uuid(u)).collect();
            let with_passkey = passkey_holders(&ids).await;
            let b: Vec<&Value> = m.iter().filter(|x| !with_passkey.contains(&st(x, "user_id"))).collect();
            for x in b.iter().take(5) {
                examples.push(so(x, "email").or_else(|| so(x, "user_id")).unwrap_or_else(|| "unknown".to_string()));
            }
            b.len()
        }
        oc::SimKind::Country => {
            let s = sel(&org_q("org_sessions", "*", &c.org)).await;
            let allowed = st(&pol, "allowed_country");
            let b: Vec<&Value> = s.iter().filter(|x| oc::country_blocked(&st(x, "country"), &allowed)).collect();
            for x in b.iter().take(5) {
                examples.push(so(x, "email").or_else(|| so(x, "user_id")).unwrap_or_else(|| "unknown".to_string()));
            }
            b.len()
        }
        oc::SimKind::Viewers => {
            let m = sel(&org_q("org_members", "*", &c.org)).await;
            let b: Vec<&Value> = m.iter().filter(|x| raw_role(x) == "viewer").collect();
            for x in b.iter().take(5) {
                examples.push(so(x, "email").or_else(|| so(x, "user_id")).unwrap_or_else(|| "unknown".to_string()));
            }
            b.len()
        }
        oc::SimKind::Nothing => 0,
    };
    crate::ok(json!({
        "policy_id": policy_id,
        "members_blocked": blocked,
        "workflows_broken": if sk == oc::SimKind::Viewers { blocked } else { 0 },
        "examples": examples
    }))
    .into_response()
}

async fn sessions(c: &Ctx) -> Resp {
    let rows = sel(&format!("{}&order=last_seen_at.desc", org_q("org_sessions", "*", &c.org))).await;
    let list: Vec<Value> = rows
        .iter()
        .map(|s| {
            json!({
                "id": jv(s, "id"), "email": st(s, "email"), "ip": jv(s, "ip"), "city": jv(s, "city"), "country": jv(s, "country"),
                "device": jv(s, "device"), "browser": jv(s, "browser"), "current": st(s, "user_id") == c.id,
                "last_seen_at": coalesce(s, &["last_seen_at", "created_at"])
            })
        })
        .collect();
    crate::ok(json!({ "sessions": list })).into_response()
}

async fn anomalies(c: &Ctx) -> Resp {
    let rows = sel(&format!("{}&order=created_at.desc&limit=100", org_q("org_anomalies", "*", &c.org))).await;
    let list: Vec<Value> = rows
        .iter()
        .map(|a| {
            json!({
                "id": jv(a, "id"), "kind": jv(a, "kind"), "email": st(a, "email"), "detail": st(a, "detail"),
                "severity": so(a, "severity").unwrap_or_else(|| "medium".to_string()),
                "state": so(a, "state").unwrap_or_else(|| "open".to_string()), "created_at": jv(a, "created_at")
            })
        })
        .collect();
    crate::ok(json!({ "alerts": list })).into_response()
}

async fn proof(c: &Ctx) -> Resp {
    let rows = sel(&org_q("org_dns_proof", "*", &c.org)).await;
    let o = sel(&format!("organisations?select=*&id=eq.{}&limit=1", oc::pct(&c.org)))
        .await
        .into_iter()
        .next()
        .unwrap_or(Value::Null);
    let tiles: Vec<Value> = rows
        .iter()
        .map(|r| {
            json!({
                "key": jv(r, "key"), "state": so(r, "state").unwrap_or_else(|| "warn".to_string()),
                "detail": st(r, "detail"), "checked_at": jv(r, "checked_at")
            })
        })
        .collect();
    crate::ok(json!({ "tiles": tiles, "domain": coalesce(&o, &["primary_domain", "domain"]), "pdf_url": Value::Null })).into_response()
}

/// The true places, the same as SQL E292 org_data_place292 shows on Data and uptime. The old column defaults "EU (Helsinki)" and "EU (Germany)" were true at most for the
/// programs and the files only: the database is in Singapore (seen live 30 Dec 2026, two pages of the same company said two things).
fn region_words(saved: Option<String>) -> String {
    match saved {
        Some(s) if !s.trim().is_empty() && s.trim() != "EU (Helsinki)" && s.trim() != "EU (Germany)" => s,
        _ => "Programs and files in Helsinki, Finland. Database in Singapore.".to_string(),
    }
}

async fn compliance(c: &Ctx) -> Resp {
    let row = sel(&format!("{}&limit=1", org_q("org_compliance", "*", &c.org)))
        .await
        .into_iter()
        .next()
        .unwrap_or(Value::Null);
    crate::ok(json!({
        "retention_days": jv(&row, "retention_days"),
        "export_enabled": row.get("export_enabled").and_then(|x| x.as_bool()).unwrap_or(true),
        "delete_is_real": row.get("delete_is_real").and_then(|x| x.as_bool()).unwrap_or(true),
        "data_region": region_words(so(&row, "data_region")),
        "dpa_url": jv(&row, "dpa_url"),
        "subprocessors": match row.get("subprocessors") { Some(Value::Array(a)) => Value::Array(a.clone()), _ => json!([]) },
        "evidence_pack_ready": row.get("evidence_pack_ready").and_then(|x| x.as_bool()).unwrap_or(false)
    }))
    .into_response()
}

async fn graph(c: &Ctx, input: &Value) -> Resp {
    let days = oc::clamp_days(int_of(input, "days"));
    let members = sel(&org_q("org_members", "*", &c.org)).await;
    let since = oc::iso_utc_ms(now_ms() - days * 86_400_000);
    let edges = sel(&format!("{}&created_at=gte.{}", org_q("org_graph_edges", "*", &c.org), oc::pct(&since))).await;
    let w_of = |e: &Value| e.get("weight").and_then(|x| x.as_f64()).unwrap_or(1.0);
    let mut weight: HashMap<String, f64> = HashMap::new();
    for e in &edges {
        *weight.entry(st(e, "from_user_id")).or_insert(0.0) += w_of(e);
        *weight.entry(st(e, "to_user_id")).or_insert(0.0) += w_of(e);
    }
    let max = weight.values().cloned().fold(1.0_f64, f64::max);
    let nodes: Vec<Value> = members
        .iter()
        .map(|m| {
            let uid = st(m, "user_id");
            let cen = oc::centrality(weight.get(&uid).cloned().unwrap_or(0.0), max);
            let label = so(m, "display_name").or_else(|| so(m, "email")).unwrap_or_default();
            json!({
                "id": uid, "email": st(m, "email"), "label": label, "role": so(m, "role").unwrap_or_else(|| "member".to_string()),
                "department": jv(m, "department"), "centrality": cen, "bottleneck": oc::bottleneck(cen)
            })
        })
        .collect();
    let edge_list: Vec<Value> = edges
        .iter()
        .map(|e| json!({ "from": jv(e, "from_user_id"), "to": jv(e, "to_user_id"), "weight": e.get("weight").cloned().filter(|x| !x.is_null()).unwrap_or(json!(1)) }))
        .collect();
    crate::ok(json!({ "nodes": nodes, "edges": edge_list, "window_days": days })).into_response()
}

async fn break_glass_list(c: &Ctx) -> Resp {
    let rows = sel(&format!("{}&order=granted_at.desc&limit=50", org_q("org_break_glass", "*", &c.org))).await;
    let now = now_ms() / 1000;
    let list: Vec<Value> = rows
        .iter()
        .map(|g| {
            let exp = so(g, "expires_at").and_then(|t| oc::parse_iso_epoch(&t));
            json!({
                "id": jv(g, "id"), "actor": st(g, "actor"), "reason": st(g, "reason"), "granted_at": jv(g, "granted_at"),
                "expires_at": jv(g, "expires_at"), "state": oc::grant_state(&st(g, "state"), exp, now)
            })
        })
        .collect();
    crate::ok(json!({ "grants": list })).into_response()
}

/* ------------------------------------------------------ audit (+ Merkle) */

/// Every entry hash of the organisation's chain, oldest first, read in pages of 1,000 (the REST layer caps a page). At most 20,000 lines are read.
async fn chain_hashes(org: &str) -> Vec<String> {
    let mut all: Vec<String> = vec![];
    for page in 0..20 {
        let rows = sel(&format!("org_audit_chain?select=hash&org_id=eq.{}&order=seq.asc&limit=1000&offset={}", oc::pct(org), page * 1000)).await;
        let n = rows.len();
        for r in rows {
            all.push(st(&r, "hash"));
        }
        if n < 1000 {
            break;
        }
    }
    all
}

/// RFC 9162 Merkle root over the entry hashes (leaf = sha256(0x00 || hash), node = sha256(0x01 || l || r)). None when a hash is not 64 lowercase hex or there is no entry.
fn merkle_root_hex(hashes: &[String]) -> Option<String> {
    let mut leaves: Vec<mk::H32> = Vec::with_capacity(hashes.len());
    for h in hashes {
        leaves.push(mk::leaf(&mk::from_hex(h)?));
    }
    mk::root_of(&leaves).map(|r| mk::to_hex(&r))
}

/// The database computes the same RFC 9162 root in SQL (E224 org_merkle_root224). Two independent implementations must agree: Some(true) = they do, Some(false) = they do NOT (a bug or tampering), None = nothing to compare.
async fn sql_root_agrees(org: &str, rust_root: &Option<String>) -> Option<bool> {
    let r = rust_root.as_ref()?;
    let v = crate::sb_rpc("org_merkle_root224", json!({ "p_org": org, "p_size": Value::Null })).await.ok()?;
    Some(v.as_str() == Some(r.as_str()))
}

async fn audit(c: &Ctx) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let rows = sel(&format!("{}&order=seq.desc&limit=200", org_q("org_audit_chain", "*", &c.org))).await;
    let entries: Vec<Value> = rows
        .iter()
        .map(|e| {
            json!({
                "id": jv(e, "id"), "seq": jv(e, "seq"), "actor": st(e, "actor"), "action": st(e, "action"), "target": jv(e, "target"),
                "ip": jv(e, "ip"), "hash": st(e, "hash"), "prev_hash": jv(e, "prev_hash"), "created_at": jv(e, "created_at")
            })
        })
        .collect();
    let head = crate::sb_rpc("org_head224", json!({ "p_org": c.org })).await.unwrap_or(Value::Null);
    let size = head.get("tree_size").and_then(|x| x.as_i64()).unwrap_or(0);
    let hashes = chain_hashes(&c.org).await;
    let root = if size > 0 && hashes.len() as i64 == size { merkle_root_hex(&hashes) } else { None };
    let agree = sql_root_agrees(&c.org, &root).await;
    let published = crate::sb_rpc("org_head_latest224", json!({ "p_org": c.org })).await.unwrap_or(Value::Null);
    let witnesses = crate::sb_rpc("org_head_quorum224", json!({ "p_org": c.org, "p_tree_size": Value::Null })).await.unwrap_or(Value::Null);
    // ORG-S2 (additive): the head state of SQL E225 (how far the signed history reaches, who witnessed it, split views). Null while E225 is not installed: the old answer is unchanged.
    let head_state = crate::sb_rpc("org_head_state225", json!({ "p_org": c.org })).await.unwrap_or(Value::Null);
    crate::ok(json!({ "entries": entries, "head": head, "tree_size": size, "merkle_root": root, "merkle_agree": agree, "published_head": published, "witnesses": witnesses, "head_state": head_state })).into_response()
}

async fn audit_verify(c: &Ctx) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let v = match crate::sb_rpc("org_audit_verify224", json!({ "p_org": c.org })).await {
        Ok(v) => v,
        Err(_) => return fail(StatusCode::INTERNAL_SERVER_ERROR, "verify_failed", "verify_failed"),
    };
    let ok = v.get("ok").and_then(|x| x.as_bool()) == Some(true);
    let head = jv(&v, "head");
    let size = head.get("tree_size").and_then(|x| x.as_i64()).unwrap_or(0);
    let root = if ok && size > 0 {
        let hashes = chain_hashes(&c.org).await;
        if hashes.len() as i64 == size { merkle_root_hex(&hashes) } else { None }
    } else {
        None
    };
    let agree = sql_root_agrees(&c.org, &root).await;
    let heads = crate::sb_rpc("org_heads_verify224", json!({ "p_org": c.org })).await.unwrap_or(Value::Null);
    let heads_ok = heads.get("ok").and_then(|x| x.as_bool()).unwrap_or(true);
    crate::ok(json!({
        // the chain verdict AND the two Merkle implementations agreeing AND every published signed head still matching the chain
        "ok": ok && agree != Some(false) && heads_ok,
        "checked": v.get("checked").and_then(|x| x.as_i64()).unwrap_or(0), "broken_at_seq": jv(&v, "broken_at_seq"),
        "verified_at": oc::iso_utc_ms(now_ms()), "head": head, "tree_size": size, "merkle_root": root, "merkle_agree": agree, "heads": heads
    }))
    .into_response()
}

/* ----------------------------------------------------------- writes (SQL doors) */

async fn member_revoke(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.members.revoke") {
        return r;
    }
    let t0 = now_ms();
    let user_id = st(input, "user_id");
    if user_id.is_empty() {
        return fail_code("user_id_required");
    }
    if !oc::is_uuid(&user_id) {
        return fail_code("not_a_member");
    }
    match door("org_member_revoke224", json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label, "p_target": user_id, "p_ip": Value::Null })).await {
        Ok(_) => crate::ok(json!({ "ok": true, "ms": now_ms() - t0 })).into_response(),
        Err(r) => r,
    }
}

async fn policy_toggle(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.policies.write") {
        return r;
    }
    let policy_id = st(input, "policy_id");
    if policy_id.is_empty() {
        return fail_code("policy_id_required");
    }
    if !oc::is_uuid(&policy_id) {
        return fail_code("policy_not_found");
    }
    let enabled = input.get("enabled").and_then(|x| x.as_bool()) == Some(true);
    match door("org_policy_toggle224", json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label, "p_policy": policy_id, "p_enabled": enabled, "p_ip": Value::Null })).await {
        Ok(_) => crate::ok(json!({ "ok": true })).into_response(),
        Err(r) => r,
    }
}

async fn session_kill(c: &Ctx, input: &Value) -> Resp {
    let session_id = st(input, "session_id");
    if session_id.is_empty() {
        return fail_code("session_id_required");
    }
    if !oc::is_uuid(&session_id) {
        return fail_code("session_not_found");
    }
    // the SQL door decides: own session = anyone, somebody else's session = owner or admin
    match door("org_session_kill224", json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label, "p_session": session_id, "p_ip": Value::Null })).await {
        Ok(_) => crate::ok(json!({ "ok": true })).into_response(),
        Err(r) => r,
    }
}

async fn break_glass_grant(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.break_glass") {
        return r;
    }
    let reason = st(input, "reason").trim().to_string();
    let minutes = oc::clamp_minutes(int_of(input, "minutes"));
    if reason.chars().count() < 8 {
        return fail_code("reason_too_short");
    }
    match door("org_break_glass_grant224", json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label, "p_reason": reason, "p_minutes": minutes, "p_ip": Value::Null })).await {
        Ok(v) => crate::ok(json!({
            "id": jv(&v, "id"), "actor": jv(&v, "actor"), "reason": jv(&v, "reason"),
            "granted_at": jv(&v, "granted_at"), "expires_at": jv(&v, "expires_at"), "state": "active"
        }))
        .into_response(),
        Err(r) => r,
    }
}

async fn blast_radius(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.members.revoke") {
        return r;
    }
    let user_id = st(input, "user_id");
    if user_id.is_empty() {
        return fail_code("user_id_required");
    }
    if !oc::is_uuid(&user_id) {
        return fail_code("not_a_member");
    }
    let there = sel(&format!("org_members?select=user_id&org_id=eq.{}&user_id=eq.{}&limit=1", oc::pct(&c.org), oc::pct(&user_id))).await;
    if there.is_empty() {
        return fail_code("not_a_member");
    }
    let u = oc::pct(&user_id);
    let threads = crate::sb_count(&format!("mail_threads?select=id&owner_id=eq.{u}")).await.unwrap_or(0);
    let boxes = crate::sb_count(&format!("mailboxes?select=id&owner_id=eq.{u}")).await.unwrap_or(0);
    let appr = crate::sb_count(&format!("crm_approvals?select=id&requested_by=eq.{u}&state=eq.pending")).await.unwrap_or(0);
    let events = crate::sb_count(&format!("calendar_events?select=id&owner_id=eq.{u}")).await.unwrap_or(0);
    let owner = sel(&format!("org_members?select=email&org_id=eq.{}&role=eq.owner&limit=1", oc::pct(&c.org))).await;
    crate::ok(json!({
        "user_id": user_id, "threads_orphaned": threads, "shared_addresses": boxes, "pending_approvals": appr, "calendar_events": events,
        "transfer_to": owner.first().map(|o| jv(o, "email")).unwrap_or(Value::Null)
    }))
    .into_response()
}

/* ---------------------------------------------- beyond the Lovable code (E224 section 5 and 8) */

async fn break_glass_revoke(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.break_glass") {
        return r;
    }
    let grant_id = st(input, "grant_id");
    if !oc::is_uuid(&grant_id) {
        return fail_code("grant_not_found");
    }
    // ending a grant is a safety action: the SQL door works even when the kill switch has writes off
    match door("org_break_glass_revoke224", json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label, "p_grant": grant_id, "p_ip": Value::Null })).await {
        Ok(v) => crate::ok(json!({ "id": jv(&v, "id"), "state": "revoked" })).into_response(),
        Err(r) => r,
    }
}

/// Every time Anexomail staff touched this company's data (the lines "staff.access:<scope>" on the company's own chain).
async fn staff_access(c: &Ctx) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    match crate::sb_rpc("org_staff_access_log224", json!({ "p_org": c.org, "p_limit": 100 })).await {
        Ok(v) => crate::ok(json!({ "entries": if v.is_array() { v } else { json!([]) } })).into_response(),
        Err(_) => fail(StatusCode::INTERNAL_SERVER_ERROR, "org_failed", "org_failed"),
    }
}

/// One read-only answer for an auditor: chain verdict, Merkle root (SQL and Rust side by side), last signed head, people, policies, grants, alerts, actions by kind.
async fn evidence_pack(c: &Ctx) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let mut pack = match crate::sb_rpc("org_evidence_pack224", json!({ "p_org": c.org })).await {
        Ok(v) => v,
        Err(_) => return fail(StatusCode::INTERNAL_SERVER_ERROR, "org_failed", "org_failed"),
    };
    let size = pack.pointer("/chain/head/tree_size").and_then(|x| x.as_i64()).unwrap_or(0);
    let hashes = if size > 0 { chain_hashes(&c.org).await } else { vec![] };
    let rust_root = if size > 0 && hashes.len() as i64 == size { merkle_root_hex(&hashes) } else { None };
    let sql_root = pack.pointer("/chain/merkle_root").and_then(|x| x.as_str()).map(|s| s.to_string());
    let agree = match (&rust_root, &sql_root) {
        (Some(a), Some(b)) => Some(a == b),
        _ => None,
    };
    if let Some(obj) = pack.as_object_mut() {
        obj.insert("merkle_root_rust".to_string(), json!(rust_root));
        obj.insert("merkle_agree".to_string(), json!(agree));
    }
    crate::ok(pack).into_response()
}

/// A receipt for one chain line (input seq) or the proof that an older chain is a prefix of a newer one (input from + to). RFC 9162; the SQL checks its own proof before it answers.
async fn chain_proof(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let seq = int_of(input, "seq");
    let (from, to) = (int_of(input, "from"), int_of(input, "to"));
    let (func, body) = if seq > 0 {
        ("org_receipt224", json!({ "p_org": c.org, "p_seq": seq }))
    } else if from > 0 && to > 0 {
        ("org_consistency_proof224", json!({ "p_org": c.org, "p_first": from, "p_second": to }))
    } else {
        return fail_code("bad_input");
    };
    match crate::sb_rpc(func, body).await {
        Err(_) => fail(StatusCode::INTERNAL_SERVER_ERROR, "org_failed", "org_failed"),
        Ok(v) => {
            if v.get("error").is_some() && v.get("ok").and_then(|x| x.as_bool()) != Some(true) {
                fail_code(v.get("error").and_then(|x| x.as_str()).unwrap_or("org_failed"))
            } else {
                crate::ok(v).into_response()
            }
        }
    }
}

/// The people of the company as they were at a moment (input at, an ISO time; default now), or one person's whole timeline (input user_id).
async fn members_as_of(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let user = st(input, "user_id");
    if !user.is_empty() {
        if !oc::is_uuid(&user) {
            return fail_code("not_a_member");
        }
        return match crate::sb_rpc("org_role_timeline224", json!({ "p_org": c.org, "p_user": user })).await {
            Ok(v) => crate::ok(json!({ "user_id": user, "events": v })).into_response(),
            Err(_) => fail(StatusCode::INTERNAL_SERVER_ERROR, "org_failed", "org_failed"),
        };
    }
    let at = st(input, "at");
    let ms = if at.is_empty() {
        now_ms()
    } else {
        match oc::parse_iso_epoch(&at) {
            Some(s) => s * 1000,
            None => return fail_code("bad_input"),
        }
    };
    match crate::sb_rpc("org_members_as_of224", json!({ "p_org": c.org, "p_at": oc::iso_utc_ms(ms) })).await {
        Ok(v) => crate::ok(v).into_response(),
        Err(_) => fail(StatusCode::INTERNAL_SERVER_ERROR, "org_failed", "org_failed"),
    }
}

/// Run the risk scan now (owner or admin). The SQL door checks the role again and respects the kill switch.
async fn risk_scan(c: &Ctx) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    match door("org_risk_scan224", json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label })).await {
        Ok(v) => crate::ok(json!({ "opened": jv(&v, "opened"), "by_kind": jv(&v, "by_kind") })).into_response(),
        Err(r) => r,
    }
}

/* ------------------------------------------------------------------ ORG-S3 export (12 Dec 2026, SQL E231) */

/// Make an export of the company's own ledger lines (input: format csv or json, filter {kinds, result, q, from, to}, ttl_minutes). The SQL door re-checks the role, writes the chain line "export.make",
/// keeps SHA-256 AND SHA-512 of the canonical text, limits ten exports in ten minutes and sets the expiry. This function only shapes the input and builds the file text from the lines the database gives back.
async fn export_make(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let format = st(input, "format").to_ascii_lowercase();
    if !oc::export_format_ok(&format) {
        return fail_code("bad_format");
    }
    let filter = input.get("filter").cloned().unwrap_or_else(|| json!({}));
    if !filter.is_object() {
        return fail_code("bad_input");
    }
    let ttl = match int_of(input, "ttl_minutes") {
        n if n <= 0 => 120,
        n => n.clamp(5, 1440),
    };
    let made = match door(
        "org_export_make231",
        json!({ "p_org": c.org, "p_actor": c.id, "p_actor_label": c.label, "p_format": format, "p_filter": filter, "p_ip": Value::Null, "p_ttl_minutes": ttl }),
    )
    .await
    {
        Ok(v) => v,
        Err(r) => return r,
    };
    export_file(c, &st(&made, "id")).await
}

/// Download an export again while its link lives (input export_id). The SQL door refuses an expired link and a changed chain.
async fn export_fetch(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need(c, "org.audit.read") {
        return r;
    }
    let id = st(input, "export_id");
    if !oc::is_uuid(&id) {
        return fail_code("export_not_found");
    }
    export_file(c, &id).await
}

async fn export_file(c: &Ctx, id: &str) -> Resp {
    let v = match door("org_export_fetch231", json!({ "p_org": c.org, "p_actor": c.id, "p_id": id })).await {
        Ok(v) => v,
        Err(r) => return r,
    };
    let rows = rows_of(&jv(&v, "rows"));
    let format = st(&v, "format");
    let filename = match oc::export_filename(&format, id) {
        Some(f) => f,
        None => return fail_code("bad_format"),
    };
    let content = if format == "csv" {
        let mut out = oc::csv_line(&oc::EXPORT_COLUMNS);
        for r in &rows {
            let seq = int_of(r, "seq").to_string();
            let cells = [seq.as_str(), &st(r, "at"), &st(r, "actor"), &st(r, "action"), &st(r, "target"), &st(r, "ip"), &st(r, "result"), &st(r, "kind"), &st(r, "hash")];
            out.push_str("\r\n");
            out.push_str(&oc::csv_line(&cells));
        }
        out.push_str("\r\n");
        out
    } else {
        serde_json::to_string_pretty(&Value::Array(rows.clone())).unwrap_or_else(|_| "[]".to_string())
    };
    crate::ok(json!({
        "export_id": id, "format": format, "filename": filename, "content": content, "rows": rows.len(),
        "sha256": jv(&v, "sha256"), "sha512": jv(&v, "sha512"), "expires_at": jv(&v, "expires_at"), "line_seq": jv(&v, "line_seq")
    }))
    .into_response()
}

#[cfg(test)]
mod door_reason_tests {
    use super::door_reason;

    #[test]
    fn a_postgrest_error_gives_its_code_and_message_only() {
        let raw = r#"{"code":"42883","details":"Key (secret)=(row value)","hint":"No function matches","message":"function public.org_export_make231(uuid) does not exist"}"#;
        let r = door_reason(raw);
        assert!(r.contains("code 42883"), "{r}");
        assert!(r.contains("org_export_make231"), "{r}");
        assert!(!r.contains("row value") && !r.contains("secret"), "details must never be logged: {r}");
        assert!(!r.contains("No function matches"), "{r}");
    }

    #[test]
    fn a_long_or_odd_answer_is_cut_and_has_no_control_characters() {
        let raw = format!(r#"{{"code":"P0001","message":"{}\nline two"}}"#, "x".repeat(900));
        let r = door_reason(&raw);
        assert!(r.chars().count() < 280, "{}", r.chars().count());
        assert!(!r.chars().any(|c| c.is_control()), "{r:?}");
        let t = door_reason("error sending request for url (https://h.example/rest/v1/rpc/f)\n\u{7}tail");
        assert!(t.starts_with("not a database answer: "), "{t}");
        assert!(!t.chars().any(|c| c.is_control()), "{t:?}");
    }

    #[test]
    fn an_object_without_code_or_message_and_a_non_object_are_named_plainly() {
        assert_eq!(door_reason("{}"), "an answer with neither a code nor a message");
        assert!(door_reason("[1,2]").starts_with("not a database answer: "));
        assert!(door_reason("supabase_not_configured").contains("supabase_not_configured"));
    }
}
