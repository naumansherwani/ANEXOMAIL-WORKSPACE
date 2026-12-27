// ============================================================================
// team_glue.rs — the I/O half of "invite people, manage who is in the organisation, and Teams" (Rust-first).
//
// Procedures (all scoped to the CALLER'S organisation; the browser is never trusted for role or organisation):
//   public    team.invite.lookup       token -> "which organisation, which role" (the join page, before sign-in)
//   signed in team.invite.accept       token -> joins (atomic, SQL function team_invite_accept; role comes from the invitation row)
//             team.invites.mine        pending invitations for the caller's VERIFIED e-mail
//             team.members.list / update / remove
//             team.invites.list / create / revoke / resend
//             team.teams.list / create / delete / members / setMembers
//
// Rules (core: team_core.rs, unit-tested):
//   * owner/admin manage people; an admin cannot create admins or touch other admins; nobody edits an owner or themselves;
//   * an invitation e-mail is a real e-mail through the local Postfix (DKIM signed), never a promise — every address
//     reports sent / failed, the ledger (org_invitations) keeps the link and the SMTP error so "Resend" works;
//   * removing a member deletes the org_members row (every code path that joins org_members stops at once) and logs it;
//   * every people change is written to org_people_log (append-only).
//
// Child module of the crate root (main.rs): it uses `crate::sb`, `crate::sb_rpc`, `crate::auth_user`, `crate::ok`,
// `crate::err`, `crate::env_var`. No new dependency: axum, serde_json, reqwest and tokio are already in main.rs.
// ============================================================================

use crate::team_core as tc;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};
use std::collections::HashSet;
use std::time::Duration;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    matches!(
        proc,
        "team.invite.accept"
            | "team.invites.mine"
            | "team.members.list"
            | "team.members.update"
            | "team.members.remove"
            | "team.invites.list"
            | "team.invites.create"
            | "team.invites.revoke"
            | "team.invites.resend"
            | "team.teams.list"
            | "team.teams.create"
            | "team.teams.delete"
            | "team.teams.members"
            | "team.teams.setMembers"
            | "team.seats"
    )
}

pub fn public_owns(proc: &str) -> bool {
    proc == "team.invite.lookup"
}

fn fail(status: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(status, code, msg).into_response()
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

fn now() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0)
}

fn app_url() -> String {
    let v = crate::env_var("ANEXOMAIL_APP_URL");
    if v.starts_with("https://") {
        v.trim_end_matches('/').to_string()
    } else {
        "https://anexomail.com".to_string()
    }
}

/// System sender for invitation mail (replies go to the inviter).
fn invite_from() -> String {
    let v = crate::env_var("TEAM_INVITE_FROM");
    if tc::valid_email(&v) {
        v.trim().to_lowercase()
    } else {
        "no-reply@anexomail.com".to_string()
    }
}

/* ----------------------------------------------------------------- REST */

/// One PostgREST call with the service key. `prefer` is the Prefer header ("" = none).
async fn rest(
    method: &str,
    path: &str,
    body: Option<Value>,
    prefer: &str,
) -> Result<Value, String> {
    let (url, key) = crate::sb().ok_or_else(|| "supabase_not_configured".to_string())?;
    let client = reqwest::Client::new();
    let target = format!("{url}/rest/v1/{path}");
    let mut req = match method {
        "POST" => client.post(target),
        "PATCH" => client.patch(target),
        "DELETE" => client.delete(target),
        _ => client.get(target),
    }
    .header("apikey", &key)
    .header("authorization", format!("Bearer {key}"));
    if !prefer.is_empty() {
        req = req.header("prefer", prefer);
    }
    if let Some(b) = body {
        req = req.header("content-type", "application/json").json(&b);
    }
    let res = req.send().await.map_err(|e| e.to_string())?;
    let status = res.status();
    let payload: Value = res.json().await.unwrap_or(Value::Null);
    if !status.is_success() {
        return Err(payload.to_string());
    }
    Ok(payload)
}

fn rows(v: &Value) -> Vec<Value> {
    v.as_array().cloned().unwrap_or_default()
}

/// Supabase Auth: id, e-mail and whether that e-mail is CONFIRMED (a stranger who signs up with somebody else's
/// address without confirming it must never see that person's invitations).
async fn auth_verified(token: &str) -> Option<(String, String, bool)> {
    let (url, key) = crate::sb()?;
    let res = reqwest::Client::new()
        .get(format!("{url}/auth/v1/user"))
        .header("apikey", &key)
        .header("authorization", format!("Bearer {token}"))
        .send()
        .await
        .ok()?;
    if !res.status().is_success() {
        return None;
    }
    let body: Value = res.json().await.ok()?;
    let id = st(&body, "id");
    if id.is_empty() {
        return None;
    }
    let email = st(&body, "email").trim().to_lowercase();
    let confirmed =
        !st(&body, "email_confirmed_at").is_empty() || !st(&body, "confirmed_at").is_empty();
    Some((id, email, confirmed))
}

/// Supabase Auth admin: a member's e-mail when org_members.email is empty (old rows). Best effort.
async fn auth_email_of(user_id: &str) -> Option<String> {
    let (url, key) = crate::sb()?;
    let res = reqwest::Client::new()
        .get(format!("{url}/auth/v1/admin/users/{user_id}"))
        .header("apikey", &key)
        .header("authorization", format!("Bearer {key}"))
        .send()
        .await
        .ok()?;
    if !res.status().is_success() {
        return None;
    }
    let body: Value = res.json().await.ok()?;
    let e = st(&body, "email").trim().to_lowercase();
    if e.is_empty() {
        None
    } else {
        Some(e)
    }
}

/* ------------------------------------------------------------------ ctx */

struct Ctx {
    id: String,
    email: String,
    org_id: String,
    org_name: String,
    role: String,
}

/// Who is asking, in which organisation, with which role. Revoked memberships do not count.
async fn ctx(token: &str, input: &Value) -> Result<Ctx, Resp> {
    let (id, email) = match crate::auth_user(token).await {
        Some(x) => x,
        None => {
            return Err(fail(
                StatusCode::UNAUTHORIZED,
                "unauthorized",
                "Session invalid",
            ))
        }
    };
    if !tc::is_uuid(&id) {
        return Err(fail(
            StatusCode::UNAUTHORIZED,
            "unauthorized",
            "Session invalid",
        ));
    }
    let mine = rest(
        "GET",
        &format!("org_members?select=*&user_id=eq.{}", tc::pct(&id)),
        None,
        "",
    )
    .await
    .map_err(|_| {
        fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "server_error",
            "Could not read your workspace",
        )
    })?;
    let live: Vec<Value> = rows(&mine)
        .into_iter()
        .filter(|m| !st(m, "org_id").is_empty() && st(m, "status") != "revoked")
        .collect();
    if live.is_empty() {
        return Err(fail(StatusCode::CONFLICT, "no_workspace", "no_workspace"));
    }
    let requested = st(input, "org_id");
    let pick = live
        .iter()
        .find(|m| !requested.is_empty() && st(m, "org_id") == requested)
        .unwrap_or(&live[0]);
    let org_id = st(pick, "org_id");
    let role = {
        let r = st(pick, "role");
        if r.is_empty() {
            "member".to_string()
        } else {
            r
        }
    };
    let org_name = rest(
        "GET",
        &format!("organisations?select=name&id=eq.{}", tc::pct(&org_id)),
        None,
        "",
    )
    .await
    .ok()
    .and_then(|v| rows(&v).first().map(|o| st(o, "name")))
    .unwrap_or_default();
    Ok(Ctx {
        id,
        email: email.trim().to_lowercase(),
        org_id,
        org_name,
        role,
    })
}

fn need_manage(c: &Ctx) -> Option<Resp> {
    if tc::can_manage(&c.role) {
        None
    } else {
        Some(fail(
            StatusCode::FORBIDDEN,
            "organisation_admin_required",
            "Only an owner or admin can do this.",
        ))
    }
}

/// Append-only people log AND the tamper-evident hash chain (E34 `team_audit`: one call writes both). If E34 is not applied yet the
/// old direct insert into the people log still happens. Never fails the action it describes.
async fn log(c: &Ctx, action: &str, target: &str, detail: Value) {
    let via_db = crate::sb_rpc(
        "team_audit",
        json!({ "p_org": c.org_id, "p_actor": c.email, "p_action": action, "p_target": target, "p_detail": detail.clone() }),
    )
    .await;
    if via_db.is_err() {
        let _ = rest(
            "POST",
            "org_people_log",
            Some(json!({ "org_id": c.org_id, "actor": c.email, "action": action, "target": target, "detail": detail })),
            "return=minimal",
        )
        .await;
    }
}

fn num(v: &Value, k: &str) -> i64 {
    v.get(k).and_then(|x| x.as_i64()).unwrap_or(0)
}

/// Invitation columns. V2 adds the optional work address (E34); an older database answers 400 for them, so every read tries V2 first.
const INV_COLS_V2: &str =
    "id,email,token,role,expires_at,invite_count,mailbox_local,mailbox_domain_id";
const INV_COLS_V1: &str = "id,email,token,role,expires_at,invite_count";

async fn read_invitations(tail: &str) -> Result<Value, String> {
    match rest(
        "GET",
        &format!("org_invitations?select={}&{}", INV_COLS_V2, tail),
        None,
        "",
    )
    .await
    {
        Ok(v) => Ok(v),
        Err(_) => {
            rest(
                "GET",
                &format!("org_invitations?select={}&{}", INV_COLS_V1, tail),
                None,
                "",
            )
            .await
        }
    }
}

/// "sara@acme.com" for an invitation that asks for a work address, "" otherwise (or when the domain cannot be resolved).
async fn workmail_of(org_id: &str, inv: &Value) -> String {
    let local = st(inv, "mailbox_local");
    if local.is_empty() {
        return String::new();
    }
    let dom = if st(inv, "mailbox_domain_id").is_empty() {
        Value::Null
    } else {
        json!(st(inv, "mailbox_domain_id"))
    };
    match crate::sb_rpc(
        "team_invite_domain",
        json!({ "p_org": org_id, "p_domain_id": dom }),
    )
    .await
    {
        Ok(v) => v
            .as_array()
            .and_then(|a| a.first().cloned())
            .map(|d| st(&d, "domain"))
            .filter(|d| !d.is_empty())
            .map(|d| format!("{}@{}", local, d))
            .unwrap_or_default(),
        Err(_) => String::new(),
    }
}

/* ----------------------------------------------------------------- SMTP */

async fn smtp_reply(s: &mut tokio::net::TcpStream) -> Result<(u16, String), String> {
    use tokio::io::AsyncReadExt;
    let mut acc = String::new();
    loop {
        let mut buf = [0u8; 2048];
        let n = tokio::time::timeout(Duration::from_secs(15), s.read(&mut buf))
            .await
            .map_err(|_| "smtp read timeout".to_string())?
            .map_err(|e| e.to_string())?;
        if n == 0 {
            return Err("smtp connection closed".to_string());
        }
        acc.push_str(&String::from_utf8_lossy(&buf[..n]));
        if let Some(code) = tc::smtp_reply_code(&acc) {
            return Ok((code, acc.trim().to_string()));
        }
        if acc.len() > 16_384 {
            return Err("smtp reply too long".to_string());
        }
    }
}

async fn smtp_cmd(
    s: &mut tokio::net::TcpStream,
    line: &str,
    want: &[u16],
) -> Result<String, String> {
    use tokio::io::AsyncWriteExt;
    s.write_all(format!("{}\r\n", line).as_bytes())
        .await
        .map_err(|e| e.to_string())?;
    let (code, text) = smtp_reply(s).await?;
    if want.contains(&code) {
        Ok(text)
    } else {
        Err(format!(
            "{} -> {}",
            line.split(' ').next().unwrap_or(""),
            text
        ))
    }
}

/// Local Postfix (127.0.0.1:25, mynetworks) — the same path Brain's mail/sendmail.ts uses: DKIM signing + delivery by Postfix.
async fn smtp_send(from: &str, rcpt: &str, raw: &str) -> Result<String, String> {
    use tokio::io::AsyncWriteExt;
    let host = {
        let h = crate::env_var("MAIL_SMTP_HOST");
        if h.is_empty() {
            "127.0.0.1".to_string()
        } else {
            h
        }
    };
    let port: u16 = crate::env_var("MAIL_SMTP_PORT").parse().unwrap_or(25);
    let mut sock = tokio::time::timeout(
        Duration::from_secs(8),
        tokio::net::TcpStream::connect((host.as_str(), port)),
    )
    .await
    .map_err(|_| "smtp connect timeout".to_string())?
    .map_err(|e| format!("smtp connect: {}", e))?;
    let (code, greeting) = smtp_reply(&mut sock).await?;
    if code != 220 {
        return Err(format!("greeting -> {}", greeting));
    }
    smtp_cmd(&mut sock, "EHLO anexomail.com", &[250]).await?;
    smtp_cmd(&mut sock, &format!("MAIL FROM:<{}>", from), &[250]).await?;
    smtp_cmd(&mut sock, &format!("RCPT TO:<{}>", rcpt), &[250, 251]).await?;
    smtp_cmd(&mut sock, "DATA", &[354]).await?;
    let body = format!("{}.\r\n", tc::dot_stuff(raw));
    sock.write_all(body.as_bytes())
        .await
        .map_err(|e| e.to_string())?;
    let (code, text) = smtp_reply(&mut sock).await?;
    if code >= 400 {
        return Err(format!("message refused -> {}", text));
    }
    let _ = smtp_cmd(&mut sock, "QUIT", &[221, 250]).await;
    Ok(text)
}

/// E-mails one invitation (a row of org_invitations) and records the outcome on the row.
async fn deliver(c: &Ctx, inv: &Value) -> Result<(), String> {
    let id = st(inv, "id");
    let to = st(inv, "email");
    let tok = st(inv, "token");
    if !tc::valid_email(&to) || !tc::is_uuid(&tok) {
        return Err("invitation row is not valid".to_string());
    }
    let stamp = now();
    let expires = tc::parse_ts(&st(inv, "expires_at")).unwrap_or(stamp + 14 * 86400);
    let link = format!("{}/join?t={}", app_url(), tok);
    let role = st(inv, "role");
    let workmail = workmail_of(&c.org_id, inv).await;
    let invite = tc::Invite {
        org_name: if c.org_name.is_empty() {
            "an organisation"
        } else {
            &c.org_name
        },
        inviter: &c.email,
        role: &role,
        to: &to,
        link: &link,
        expires_epoch: expires,
        workmail: &workmail,
    };
    let from = invite_from();
    let message_id = format!("team.{}.{}@anexomail.com", id.replace('-', ""), stamp);
    let raw = tc::build_invite_mail(&invite, &c.email, &from, &c.email, &message_id, stamp);
    let sent = smtp_send(&from, &to, &raw).await;
    let count = inv
        .get("invite_count")
        .and_then(|v| v.as_i64())
        .unwrap_or(0)
        + 1;
    let patch = match &sent {
        Ok(_) => {
            json!({ "last_sent_at": tc::fmt_iso(stamp), "invite_count": count, "send_error": Value::Null })
        }
        Err(e) => json!({ "send_error": tc::clean_line(e, 300) }),
    };
    let _ = rest(
        "PATCH",
        &format!("org_invitations?id=eq.{}", tc::pct(&id)),
        Some(patch),
        "return=minimal",
    )
    .await;
    sent.map(|_| ())
}

/* ------------------------------------------------------------ dispatch */

pub async fn public(proc: &str, input: &Value) -> Resp {
    match proc {
        "team.invite.lookup" => invite_lookup(input).await,
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", proc),
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    match proc {
        "team.invite.accept" => return invite_accept(token, input).await,
        "team.invites.mine" => return invites_mine(token).await,
        _ => {}
    }
    let c = match ctx(token, input).await {
        Ok(c) => c,
        Err(r) => return r,
    };
    match proc {
        "team.members.list" => members_list(&c).await,
        "team.members.update" => members_update(&c, input).await,
        "team.members.remove" => members_remove(&c, input).await,
        "team.invites.list" => invites_list(&c).await,
        "team.invites.create" => invites_create(&c, input).await,
        "team.invites.revoke" => invites_revoke(&c, input).await,
        "team.invites.resend" => invites_resend(&c, input).await,
        "team.teams.list" => teams_list(&c).await,
        "team.teams.create" => teams_create(&c, input).await,
        "team.teams.delete" => teams_delete(&c, input).await,
        "team.teams.members" => teams_members(&c, input).await,
        "team.teams.setMembers" => teams_set_members(&c, input).await,
        "team.seats" => seats_state(&c).await,
        _ => fail(StatusCode::NOT_FOUND, "procedure_not_in_rust", proc),
    }
}

/* ----------------------------------------------------- join (token) */

fn token_of(input: &Value) -> Option<String> {
    let t = st(input, "token").trim().to_lowercase();
    if tc::is_uuid(&t) {
        Some(t)
    } else {
        None
    }
}

fn join_error(code: &str) -> Resp {
    match code {
        "revoked" => fail(
            StatusCode::GONE,
            "revoked",
            "This invitation was withdrawn by the organisation.",
        ),
        "expired" => fail(
            StatusCode::GONE,
            "expired",
            "This invitation has expired. Ask the organiser to send it again.",
        ),
        "used" => fail(
            StatusCode::CONFLICT,
            "used",
            "This invitation was already used by someone else.",
        ),
        "seats_full" => fail(
            StatusCode::CONFLICT,
            "seats_full",
            "This organisation has no free seat right now. Ask the organiser to add a seat — your invitation stays valid.",
        ),
        _ => fail(
            StatusCode::NOT_FOUND,
            "invite_not_found",
            "This invitation link is not valid.",
        ),
    }
}

async fn invite_lookup(input: &Value) -> Resp {
    let Some(t) = token_of(input) else {
        return join_error("not_found");
    };
    match crate::sb_rpc("team_invite_lookup", json!({ "p_token": t })).await {
        Ok(v) if v.get("error").is_some() => join_error(&st(&v, "error")),
        Ok(v) => crate::ok(v).into_response(),
        Err(_) => fail(
            StatusCode::NOT_IMPLEMENTED,
            "team_v1_sql_missing",
            "Team invitations are not set up on the server yet.",
        ),
    }
}

async fn invite_accept(token: &str, input: &Value) -> Resp {
    let (id, email) = match crate::auth_user(token).await {
        Some(x) => x,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "Session invalid"),
    };
    let Some(t) = token_of(input) else {
        return join_error("not_found");
    };
    match crate::sb_rpc(
        "team_invite_accept",
        json!({ "p_token": t, "p_user_id": id, "p_email": email.trim().to_lowercase() }),
    )
    .await
    {
        Ok(v) if v.get("error").is_some() => join_error(&st(&v, "error")),
        Ok(v) => crate::ok(v).into_response(),
        Err(_) => fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "join_failed",
            "Could not add you to the organisation. Nothing was changed — please try again.",
        ),
    }
}

async fn invites_mine(token: &str) -> Resp {
    let Some((_id, email, verified)) = auth_verified(token).await else {
        return fail(StatusCode::UNAUTHORIZED, "unauthorized", "Session invalid");
    };
    if email.is_empty() || !verified {
        return crate::ok(json!({ "invitations": [], "verified": false })).into_response();
    }
    let q = format!(
        "org_invitations?select=token,role,expires_at,invited_by_email,org_id&email=eq.{}&status=eq.pending&expires_at=gt.{}&order=created_at.desc&limit=20",
        tc::pct(&email),
        tc::pct(&tc::fmt_iso(now()))
    );
    let found = match rest("GET", &q, None, "").await {
        Ok(v) => rows(&v),
        // tables not created yet (E33 not run): an empty list is the truth for the caller
        Err(_) => return crate::ok(json!({ "invitations": [], "verified": true })).into_response(),
    };
    let org_ids: Vec<String> = found
        .iter()
        .map(|r| st(r, "org_id"))
        .filter(|s| tc::is_uuid(s))
        .collect();
    let mut names: Vec<(String, String)> = Vec::new();
    if !org_ids.is_empty() {
        if let Ok(v) = rest(
            "GET",
            &format!(
                "organisations?select=id,name&{}",
                tc::in_filter("id", &org_ids)
            ),
            None,
            "",
        )
        .await
        {
            names = rows(&v)
                .iter()
                .map(|o| (st(o, "id"), st(o, "name")))
                .collect();
        }
    }
    let list: Vec<Value> = found
        .iter()
        .map(|r| {
            let oid = st(r, "org_id");
            let name = names
                .iter()
                .find(|(i, _)| *i == oid)
                .map(|(_, n)| n.clone())
                .unwrap_or_default();
            json!({
                "token": st(r, "token"), "org_name": name, "role": st(r, "role"),
                "invited_by": st(r, "invited_by_email"), "expires_at": st(r, "expires_at"),
            })
        })
        .collect();
    crate::ok(json!({ "invitations": list, "verified": true })).into_response()
}

/* ---------------------------------------------------------- members */

/// 25 Dec 2026 (audit K10): a Viewer reads mail but does not send it (the Roles table, orgx_core CAPS "Send mail").
/// Called by the guard the installer puts right after the sign-in check, before every module hook, so it also holds in front of the
/// frozen mail door. Only mail.send and mail.schedule are looked at; a lookup that fails lets the request go on to the mail door,
/// which checks the session itself.
pub async fn viewer_block(proc: &str, token: &str, input: &Value) -> Option<Resp> {
    if !tc::is_send_proc(proc) {
        return None;
    }
    let requested = st(input, "org_id");
    let me = crate::mail_identity(token, &requested).await.ok()?;
    if !tc::is_uuid(&me.id) || !tc::is_uuid(&me.org_id) {
        return None;
    }
    let found = rest(
        "GET",
        &format!(
            "org_members?select=role,status&org_id=eq.{}&user_id=eq.{}",
            tc::pct(&me.org_id),
            tc::pct(&me.id)
        ),
        None,
        "",
    )
    .await
    .ok()?;
    let viewer = rows(&found)
        .iter()
        .any(|m| st(m, "status") != "revoked" && tc::viewer_may_not_send(&st(m, "role")));
    if viewer {
        return Some(fail(StatusCode::FORBIDDEN, "viewer_cannot_send", tc::VIEWER_SEND_WORDS));
    }
    None
}

async fn members_list(c: &Ctx) -> Resp {
    let found = match rest(
        "GET",
        &format!("org_members?select=*&org_id=eq.{}", tc::pct(&c.org_id)),
        None,
        "",
    )
    .await
    {
        Ok(v) => rows(&v),
        Err(_) => {
            return fail(
                StatusCode::INTERNAL_SERVER_ERROR,
                "server_error",
                "Could not read members",
            )
        }
    };
    let mut out: Vec<(u8, String, Value)> = Vec::new();
    let mut healed = 0usize;
    for m in found.iter().filter(|m| st(m, "status") != "revoked") {
        let uid = st(m, "user_id");
        if uid.is_empty() {
            continue;
        }
        let mut email = st(m, "email").trim().to_lowercase();
        if email.is_empty() && healed < 25 {
            healed += 1;
            if let Some(e) = auth_email_of(&uid).await {
                // heal the row so the next call does not need Auth
                let _ = rest(
                    "PATCH",
                    &format!(
                        "org_members?org_id=eq.{}&user_id=eq.{}",
                        tc::pct(&c.org_id),
                        tc::pct(&uid)
                    ),
                    Some(json!({ "email": e })),
                    "return=minimal",
                )
                .await;
                email = e;
            }
        }
        let role = {
            let r = st(m, "role");
            if r.is_empty() {
                "member".to_string()
            } else {
                r
            }
        };
        let joined = ["created_at", "joined_at"]
            .iter()
            .map(|k| st(m, k))
            .find(|s| !s.is_empty());
        out.push((
            tc::rank(&role),
            email.clone(),
            json!({
                "id": uid, "user_id": uid, "email": email, "name": Value::Null, "role": role,
                "status": if st(m, "status").is_empty() { "active".to_string() } else { st(m, "status") },
                "joined_at": joined, "is_you": uid == c.id,
            }),
        ));
    }
    out.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.cmp(&b.1)));
    let members: Vec<Value> = out.into_iter().map(|(_, _, v)| v).collect();
    crate::ok(json!({ "members": members })).into_response()
}

async fn target_member(c: &Ctx, input: &Value) -> Result<(String, String), Resp> {
    let id = st(input, "id").trim().to_lowercase();
    if !tc::is_uuid(&id) {
        return Err(fail(
            StatusCode::BAD_REQUEST,
            "bad_member",
            "Say which member.",
        ));
    }
    let found = rest(
        "GET",
        &format!(
            "org_members?select=user_id,role,status&org_id=eq.{}&user_id=eq.{}",
            tc::pct(&c.org_id),
            tc::pct(&id)
        ),
        None,
        "",
    )
    .await
    .map_err(|_| {
        fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "server_error",
            "Could not read the member",
        )
    })?;
    match rows(&found)
        .into_iter()
        .find(|m| st(m, "status") != "revoked")
    {
        Some(m) => {
            let r = st(&m, "role");
            Ok((
                id,
                if r.is_empty() {
                    "member".to_string()
                } else {
                    r
                },
            ))
        }
        None => Err(fail(
            StatusCode::NOT_FOUND,
            "member_not_found",
            "That person is not in this organisation.",
        )),
    }
}

fn change_refused(code: &str) -> Resp {
    match code {
        "cannot_edit_self" => fail(
            StatusCode::FORBIDDEN,
            code,
            "You cannot change or remove yourself here.",
        ),
        "owner_is_fixed" => fail(
            StatusCode::FORBIDDEN,
            code,
            "The owner cannot be changed or removed.",
        ),
        "role_not_allowed" => fail(StatusCode::FORBIDDEN, code, "You cannot give that role."),
        _ => fail(
            StatusCode::FORBIDDEN,
            "not_allowed",
            "You are not allowed to change this member.",
        ),
    }
}

async fn members_update(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let Some(new_role) =
        tc::parse_assignable(&st(input, "role")).filter(|_| !st(input, "role").trim().is_empty())
    else {
        return fail(
            StatusCode::BAD_REQUEST,
            "bad_role",
            "Choose admin, member or viewer.",
        );
    };
    let (uid, target_role) = match target_member(c, input).await {
        Ok(x) => x,
        Err(r) => return r,
    };
    if let Err(code) = tc::check_member_change(&c.role, &c.id, &target_role, &uid, Some(new_role)) {
        return change_refused(code);
    }
    if target_role == new_role {
        return crate::ok(json!({ "ok": true, "role": new_role, "changed": false }))
            .into_response();
    }
    // 25 Dec 2026 (audit K6): the role is changed ONLY through the E232 door, never by a direct write to org_members. The door
    // checks the kill switch and the rules again, applies the insider brake (10 in 10 minutes), records who did it and
    // writes the line on the company's own audit chain in the same transaction. A door that cannot be reached changes nothing.
    let answer = crate::sb_rpc(
        "org_member_role_set232",
        json!({ "p_org": c.org_id, "p_actor": c.id, "p_actor_label": c.email, "p_target": uid, "p_role": new_role, "p_ip": Value::Null }),
    )
    .await;
    let v = answer.unwrap_or(Value::Null);
    match tc::role_door(
        v.get("ok").and_then(|x| x.as_bool()),
        v.get("changed").and_then(|x| x.as_i64()).unwrap_or(0),
        v.get("error").and_then(|x| x.as_str()).unwrap_or(""),
    ) {
        Ok(changed) => {
            if !changed {
                return crate::ok(json!({ "ok": true, "role": new_role, "changed": false }))
                    .into_response();
            }
        }
        Err((status, code, text)) => {
            return fail(
                StatusCode::from_u16(status).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR),
                code,
                text,
            )
        }
    }
    // account layer: best effort (its role check has no 'viewer')
    let _ = rest(
        "PATCH",
        &format!(
            "account_org_members?org_id=eq.{}&user_id=eq.{}",
            tc::pct(&c.org_id),
            tc::pct(&uid)
        ),
        Some(json!({ "role": if new_role == "viewer" { "member" } else { new_role } })),
        "return=minimal",
    )
    .await;
    log(
        c,
        "member.role",
        &uid,
        json!({ "from": target_role, "to": new_role }),
    )
    .await;
    crate::ok(json!({ "ok": true, "role": new_role, "changed": true })).into_response()
}

async fn members_remove(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let (uid, target_role) = match target_member(c, input).await {
        Ok(x) => x,
        Err(r) => return r,
    };
    if let Err(code) = tc::check_member_change(&c.role, &c.id, &target_role, &uid, None) {
        return change_refused(code);
    }
    // 25 Dec 2026 (audit K7): the member leaves ONLY through the E224 door org_member_revoke224, never by a direct write to org_members.
    // The door checks the kill switch and the rules again, applies the insider brake (five in ten minutes, an alert on the sixth), ends
    // the person's company sessions and writes the line member.revoke on the company's own audit chain in the same transaction.
    // The member row is kept with status revoked (the history of who was who stays whole); a door that cannot be reached changes nothing.
    let answer = crate::sb_rpc(
        "org_member_revoke224",
        json!({ "p_org": c.org_id, "p_actor": c.id, "p_actor_label": c.email, "p_target": uid, "p_ip": Value::Null }),
    )
    .await;
    let v = answer.unwrap_or(Value::Null);
    if let Err((status, code, text)) = tc::revoke_door(
        v.get("ok").and_then(|x| x.as_bool()),
        v.get("error").and_then(|x| x.as_str()).unwrap_or(""),
    ) {
        return fail(
            StatusCode::from_u16(status).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR),
            code,
            text,
        );
    }
    let soft = true;
    let _ = rest(
        "DELETE",
        &format!(
            "account_org_members?org_id=eq.{}&user_id=eq.{}",
            tc::pct(&c.org_id),
            tc::pct(&uid)
        ),
        None,
        "return=minimal",
    )
    .await;
    // out of this organisation's teams too
    if let Ok(t) = rest(
        "GET",
        &format!("org_teams?select=id&org_id=eq.{}", tc::pct(&c.org_id)),
        None,
        "",
    )
    .await
    {
        let ids: Vec<String> = rows(&t)
            .iter()
            .map(|r| st(r, "id"))
            .filter(|s| tc::is_uuid(s))
            .collect();
        if !ids.is_empty() {
            let _ = rest(
                "DELETE",
                &format!(
                    "org_team_members?user_id=eq.{}&{}",
                    tc::pct(&uid),
                    tc::in_filter("team_id", &ids)
                ),
                None,
                "return=minimal",
            )
            .await;
        }
    }
    log(
        c,
        "member.removed",
        &uid,
        json!({ "role": target_role, "soft": soft }),
    )
    .await;
    crate::ok(json!({ "ok": true, "removed": true })).into_response()
}

/* -------------------------------------------------------- invitations */

fn invite_row(r: &Value, t: i64) -> Value {
    let expires = st(r, "expires_at");
    let expired = tc::parse_ts(&expires).map(|e| e < t).unwrap_or(false);
    json!({
        "id": st(r, "id"), "email": st(r, "email"), "role": st(r, "role"), "expires_at": expires,
        "created_at": st(r, "created_at"), "last_sent_at": r.get("last_sent_at").cloned().unwrap_or(Value::Null),
        "send_error": r.get("send_error").cloned().unwrap_or(Value::Null),
        "invited_by": st(r, "invited_by_email"), "expired": expired,
    })
}

async fn invites_list(c: &Ctx) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let q = format!(
        "org_invitations?select=id,email,role,expires_at,created_at,last_sent_at,send_error,invited_by_email&org_id=eq.{}&status=eq.pending&order=created_at.desc&limit=200",
        tc::pct(&c.org_id)
    );
    match rest("GET", &q, None, "").await {
        Ok(v) => {
            let t = now();
            let list: Vec<Value> = rows(&v).iter().map(|r| invite_row(r, t)).collect();
            crate::ok(json!({ "invitations": list })).into_response()
        }
        Err(_) => fail(
            StatusCode::NOT_IMPLEMENTED,
            "team_v1_sql_missing",
            "Team invitations are not set up on the server yet.",
        ),
    }
}

async fn invites_create(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let Some(role) = tc::parse_assignable(&st(input, "role")) else {
        return fail(
            StatusCode::BAD_REQUEST,
            "bad_role",
            "Choose admin, member or viewer.",
        );
    };
    if !tc::can_assign(&c.role, role) {
        return fail(
            StatusCode::FORBIDDEN,
            "role_not_allowed",
            "Only the owner can invite admins.",
        );
    }
    let raw: Vec<String> = input
        .get("emails")
        .and_then(|v| v.as_array())
        .map(|a| {
            a.iter()
                .filter_map(|x| x.as_str().map(|s| s.to_string()))
                .collect()
        })
        .unwrap_or_default();
    if raw.is_empty() {
        return fail(
            StatusCode::BAD_REQUEST,
            "emails_required",
            "At least one e-mail address is required.",
        );
    }
    // optional work address (E34): "sara" -> sara@<verified domain>, created for them when they join
    let mailbox_raw = st(input, "mailbox");
    let mailbox_local: Option<String> =
        if mailbox_raw.trim().is_empty() {
            None
        } else {
            match tc::clean_local_part(&mailbox_raw) {
                Some(l) => Some(l),
                None => return fail(
                    StatusCode::BAD_REQUEST,
                    "bad_mailbox",
                    "A work address can use letters, numbers, dots, dashes and underscores only.",
                ),
            }
        };
    let want_domain = st(input, "domain_id").trim().to_lowercase();
    if !want_domain.is_empty() && !tc::is_uuid(&want_domain) {
        return fail(
            StatusCode::BAD_REQUEST,
            "bad_domain",
            "Choose one of your verified domains.",
        );
    }
    let org = tc::pct(&c.org_id);

    // who is already in / already invited
    let members: HashSet<String> = match rest(
        "GET",
        &format!("org_members?select=email,status&org_id=eq.{org}"),
        None,
        "",
    )
    .await
    {
        Ok(v) => rows(&v)
            .iter()
            .filter(|m| st(m, "status") != "revoked")
            .map(|m| st(m, "email").trim().to_lowercase())
            .filter(|e| !e.is_empty())
            .chain(std::iter::once(c.email.clone()))
            .collect(),
        Err(_) => {
            return fail(
                StatusCode::INTERNAL_SERVER_ERROR,
                "server_error",
                "Could not read members",
            )
        }
    };
    let pending: HashSet<String> = match rest(
        "GET",
        &format!("org_invitations?select=email&org_id=eq.{org}&status=eq.pending&limit=1000"),
        None,
        "",
    )
    .await
    {
        Ok(v) => rows(&v).iter().map(|r| st(r, "email")).collect(),
        Err(_) => {
            return fail(
                StatusCode::NOT_IMPLEMENTED,
                "team_v1_sql_missing",
                "Team invitations are not set up on the server yet.",
            )
        }
    };
    let mut plan = tc::plan_invites(&raw, &members, &pending);

    // seats (E34). The database counts; unknown / unlimited / SQL not applied => no limit here (a guess never blocks a paying customer).
    // The hard stop is team_invite_accept (inside a lock) — this only tells the organiser before an e-mail is wasted.
    let seat = crate::sb_rpc("team_seat_state", json!({ "p_org": c.org_id }))
        .await
        .ok();
    let free = seat.as_ref().and_then(|v| {
        tc::seats_free(
            v.get("enforced").and_then(|x| x.as_bool()).unwrap_or(false),
            num(v, "seats"),
            num(v, "used"),
            num(v, "pending"),
        )
    });
    let over_seats = tc::apply_seat_cap(&mut plan, free);
    let todo = plan.fresh.len() + plan.resend.len();
    if todo == 0 && over_seats > 0 {
        let seats = seat.as_ref().map(|v| num(v, "seats")).unwrap_or(0);
        return fail(
            StatusCode::CONFLICT,
            "seats_full",
            &format!(
                "All {} seat{} are in use (people plus invitations waiting). Remove someone or add seats in Billing, then invite again.",
                seats,
                if seats == 1 { "" } else { "s" }
            ),
        );
    }

    // work address: one person, a verified domain, and E34 on the database — otherwise it could never be created when they join
    let mut workmail = String::new();
    let mut domain_used = String::new();
    if let Some(l) = &mailbox_local {
        if todo != 1 {
            return fail(
                StatusCode::BAD_REQUEST,
                "mailbox_needs_one_person",
                "A work address is created for one person at a time — invite that person on their own.",
            );
        }
        let dom_arg = if want_domain.is_empty() {
            Value::Null
        } else {
            json!(want_domain)
        };
        match crate::sb_rpc(
            "team_invite_domain",
            json!({ "p_org": c.org_id, "p_domain_id": dom_arg }),
        )
        .await
        {
            Err(_) => {
                return fail(
                    StatusCode::NOT_IMPLEMENTED,
                    "team_v2_sql_missing",
                    "Work addresses on invitations need the latest server update.",
                )
            }
            Ok(v) => match v.as_array().and_then(|a| a.first().cloned()) {
                Some(d) if !st(&d, "domain").is_empty() => {
                    workmail = format!("{}@{}", l, st(&d, "domain"));
                    domain_used = st(&d, "id");
                }
                _ => return fail(
                    StatusCode::CONFLICT,
                    "no_verified_domain",
                    "Connect and verify a domain first (Domains), then invite with a work address.",
                ),
            },
        }
    }

    // daily cap on invitation e-mails (abuse guard), counted from the ledger
    if todo > 0 {
        let since = tc::fmt_iso(now() - 86400);
        let sent_today = rest(
            "GET",
            &format!(
                "org_invitations?select=id&org_id=eq.{org}&last_sent_at=gte.{}&limit=1000",
                tc::pct(&since)
            ),
            None,
            "",
        )
        .await
        .map(|v| rows(&v).len() as i64)
        .unwrap_or(0);
        if sent_today + todo as i64 > tc::DAILY_INVITE_CAP {
            return fail(
                StatusCode::TOO_MANY_REQUESTS,
                "daily_limit",
                &format!(
                    "At most {} invitation e-mails a day per organisation. Try again tomorrow.",
                    tc::DAILY_INVITE_CAP
                ),
            );
        }
    }

    let t = now();
    let expires = tc::fmt_iso(t + 14 * 86400);
    let mut inserted = 0usize;
    let mut seat_refused: Option<String> = None;
    let mut not_saved: Vec<String> = Vec::new();
    // an address that was mailed less than a minute ago is not mailed again (the same gap as the Resend button)
    let mut just_sent: Vec<String> = Vec::new();
    if !plan.resend.is_empty() {
        let q = format!(
            "org_invitations?select=email,last_sent_at&org_id=eq.{org}&status=eq.pending&{}",
            tc::in_filter("email", &plan.resend)
        );
        if let Ok(v) = rest("GET", &q, None, "").await {
            for r in rows(&v) {
                if tc::resend_wait(&st(&r, "last_sent_at"), t).is_some() {
                    just_sent.push(st(&r, "email"));
                }
            }
        }
    }
    let mut resend: Vec<String> = plan.resend.iter().filter(|e| !just_sent.contains(e)).cloned().collect();
    for e in &plan.fresh {
        let row_email = e.clone();
        let mut row = json!({
            "org_id": c.org_id, "email": e, "role": role, "invited_by": c.id,
            "invited_by_email": c.email, "expires_at": expires,
        });
        if let (Some(l), Some(o)) = (&mailbox_local, row.as_object_mut()) {
            o.insert("mailbox_local".to_string(), json!(l));
            o.insert("mailbox_domain_id".to_string(), json!(domain_used));
        }
        // a parallel request may have created it a moment ago: the pending-unique index refuses, the refresh below covers it.
        // O-65: a refusal of the E238 seat guard is no longer swallowed; the organiser gets one plain sentence and nothing is mailed.
        match rest("POST", "org_invitations", Some(row), "return=minimal").await {
            Ok(_) => inserted += 1,
            Err(e) => {
                if let Some((code, words)) = tc::seat_refusal(&e) {
                    if inserted == 0 && resend.is_empty() {
                        return fail(StatusCode::CONFLICT, code, &words);
                    }
                    // some invitations were already made: they are mailed below, the rest stop here and the organiser is told why
                    seat_refused = Some(words);
                    break;
                }
                // any other fault is said, never swallowed (a duplicate means a parallel request already made it)
                if !tc::is_duplicate(&e) {
                    not_saved.push(row_email);
                }
            }
        }
    }
    let mut not_renewed: Vec<String> = Vec::new();
    if !resend.is_empty() {
        let mut patch = json!({ "role": role, "expires_at": expires, "invited_by": c.id, "invited_by_email": c.email });
        if let (Some(l), Some(o)) = (&mailbox_local, patch.as_object_mut()) {
            o.insert("mailbox_local".to_string(), json!(l));
            o.insert("mailbox_domain_id".to_string(), json!(domain_used));
        }
        let patched = rest(
            "PATCH",
            &format!(
                "org_invitations?org_id=eq.{org}&status=eq.pending&{}",
                tc::in_filter("email", &resend)
            ),
            Some(patch),
            "return=minimal",
        )
        .await;
        // reviving an expired invitation takes a seat: when the database says no, nothing is mailed for it
        if let Err(e) = patched {
            match tc::seat_refusal(&e) {
                Some((code, words)) => {
                    if inserted == 0 {
                        return fail(StatusCode::CONFLICT, code, &words);
                    }
                    seat_refused = Some(words);
                }
                None => not_renewed = resend.clone(),
            }
            resend.clear();
        }
    }
    let all: Vec<String> = plan
        .fresh
        .iter()
        .chain(resend.iter())
        .cloned()
        .collect();
    let mut sent: Vec<String> = Vec::new();
    let mut resent: Vec<String> = Vec::new();
    let mut failed: Vec<Value> = Vec::new();
    for a in &not_saved {
        failed.push(json!({ "email": a, "error": "The invitation could not be saved. Please try again." }));
    }
    for a in &not_renewed {
        failed.push(json!({ "email": a, "error": "The invitation could not be renewed. Please try again." }));
    }
    for a in &just_sent {
        failed.push(json!({ "email": a, "error": "Sent less than a minute ago. Please wait a moment." }));
    }
    if !all.is_empty() {
        let q = format!(
            "org_id=eq.{org}&status=eq.pending&{}",
            tc::in_filter("email", &all)
        );
        let invs = match read_invitations(&q).await {
            Ok(v) => rows(&v),
            Err(_) => {
                return fail(
                    StatusCode::INTERNAL_SERVER_ERROR,
                    "server_error",
                    "Could not read the invitations",
                )
            }
        };
        for inv in &invs {
            let addr = st(inv, "email");
            match deliver(c, inv).await {
                Ok(()) => {
                    if resend.contains(&addr) {
                        resent.push(addr);
                    } else {
                        sent.push(addr);
                    }
                }
                Err(e) => failed.push(json!({ "email": addr, "error": tc::clean_line(&e, 200) })),
            }
        }
        log(
            c,
            "invite.sent",
            &format!("{} address{}", sent.len() + resent.len(), if sent.len() + resent.len() == 1 { "" } else { "es" }),
            json!({ "role": role, "sent": sent.len(), "resent": resent.len(), "failed": failed.len(), "over_seats": over_seats, "work_address": workmail }),
        )
        .await;
    }
    crate::ok(json!({
        "ok": true,
        "role": role,
        "invited": sent,
        "resent": resent,
        "failed": failed,
        "already_member": plan.already_member,
        "invalid": plan.invalid,
        "duplicate": plan.duplicate,
        "over_cap": plan.over_cap,
        "over_seats": over_seats,
        "seat_refused": seat_refused,
        "work_address": if workmail.is_empty() { Value::Null } else { json!(workmail) },
    }))
    .into_response()
}

/// Seats at a glance (E34): who may see it = any member; the numbers come from the database, never from a guess. Without E34 it says so.
async fn seats_state(c: &Ctx) -> Resp {
    let mut v = match crate::sb_rpc("team_seat_state", json!({ "p_org": c.org_id })).await {
        Ok(v) => v,
        Err(_) => {
            json!({ "enforced": false, "known": false, "unlimited": false, "seats": Value::Null, "used": Value::Null,
                          "pending": 0, "free": Value::Null, "sql_missing": true })
        }
    };
    // verified domains, so the invite form can offer "create a work address"
    let domains = rest(
        "GET",
        &format!(
            "org_domains?select=id,domain&org_id=eq.{}&status=eq.verified&order=domain",
            tc::pct(&c.org_id)
        ),
        None,
        "",
    )
    .await
    .map(|d| rows(&d))
    .unwrap_or_default();
    if let Some(o) = v.as_object_mut() {
        o.insert("domains".to_string(), json!(domains));
    }
    crate::ok(v).into_response()
}

async fn pending_by_id(c: &Ctx, input: &Value) -> Result<Value, Resp> {
    let id = st(input, "id").trim().to_lowercase();
    if !tc::is_uuid(&id) {
        return Err(fail(
            StatusCode::BAD_REQUEST,
            "bad_invitation",
            "Say which invitation.",
        ));
    }
    let found = read_invitations(&format!(
        "id=eq.{}&org_id=eq.{}&status=eq.pending",
        tc::pct(&id),
        tc::pct(&c.org_id)
    ))
    .await
    .map_err(|_| {
        fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "server_error",
            "Could not read the invitation",
        )
    })?;
    rows(&found).into_iter().next().ok_or_else(|| {
        fail(
            StatusCode::NOT_FOUND,
            "invite_not_found",
            "That invitation is no longer pending.",
        )
    })
}

async fn invites_revoke(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let inv = match pending_by_id(c, input).await {
        Ok(v) => v,
        Err(r) => return r,
    };
    let q = format!(
        "org_invitations?id=eq.{}&org_id=eq.{}&status=eq.pending",
        tc::pct(&st(&inv, "id")),
        tc::pct(&c.org_id)
    );
    if rest(
        "PATCH",
        &q,
        Some(json!({ "status": "revoked" })),
        "return=minimal",
    )
    .await
    .is_err()
    {
        return fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "revoke_failed",
            "The invitation was not revoked.",
        );
    }
    log(c, "invite.revoked", &st(&inv, "email"), json!({})).await;
    crate::ok(json!({ "ok": true })).into_response()
}

async fn invites_resend(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let inv = match pending_by_id(c, input).await {
        Ok(v) => v,
        Err(r) => return r,
    };
    let last = rest(
        "GET",
        &format!("org_invitations?select=last_sent_at&id=eq.{}&limit=1", tc::pct(&st(&inv, "id"))),
        None,
        "",
    )
    .await
    .ok()
    .and_then(|v| rows(&v).into_iter().next())
    .map(|r| st(&r, "last_sent_at"))
    .unwrap_or_default();
    if let Some(wait) = tc::resend_wait(&last, now()) {
        return fail(
            StatusCode::TOO_MANY_REQUESTS,
            "too_soon",
            &format!("This invitation was just sent. You can send it again in {wait} seconds."),
        );
    }
    let expires = tc::fmt_iso(now() + 14 * 86400);
    let patched = rest(
        "PATCH",
        &format!("org_invitations?id=eq.{}", tc::pct(&st(&inv, "id"))),
        Some(json!({ "expires_at": expires })),
        "return=minimal",
    )
    .await;
    if let Err(e) = patched {
        return match tc::seat_refusal(&e) {
            Some((code, words)) => fail(StatusCode::CONFLICT, code, &words),
            None => fail(
                StatusCode::INTERNAL_SERVER_ERROR,
                "server_error",
                "The invitation could not be renewed. Please try again.",
            ),
        };
    }
    let mut fresh = inv.clone();
    if let Some(o) = fresh.as_object_mut() {
        o.insert("expires_at".to_string(), json!(expires));
    }
    match deliver(c, &fresh).await {
        Ok(()) => {
            log(c, "invite.resent", &st(&inv, "email"), json!({})).await;
            crate::ok(json!({ "ok": true, "sent": true })).into_response()
        }
        Err(e) => fail(
            StatusCode::BAD_GATEWAY,
            "send_failed",
            &format!(
                "The e-mail could not be sent ({}). The invitation is still valid — try again.",
                tc::clean_line(&e, 160)
            ),
        ),
    }
}

/* ------------------------------------------------------------- teams */

async fn team_ids_of(c: &Ctx) -> Result<Vec<Value>, Resp> {
    rest(
        "GET",
        &format!(
            "org_teams?select=id,name,slug,created_at&org_id=eq.{}&order=name.asc&limit=500",
            tc::pct(&c.org_id)
        ),
        None,
        "",
    )
    .await
    .map(|v| rows(&v))
    .map_err(|_| {
        fail(
            StatusCode::NOT_IMPLEMENTED,
            "team_v1_sql_missing",
            "Teams are not set up on the server yet.",
        )
    })
}

async fn teams_list(c: &Ctx) -> Resp {
    let teams = match team_ids_of(c).await {
        Ok(t) => t,
        Err(r) => return r,
    };
    let ids: Vec<String> = teams
        .iter()
        .map(|t| st(t, "id"))
        .filter(|s| tc::is_uuid(s))
        .collect();
    let mut counts: std::collections::HashMap<String, usize> = std::collections::HashMap::new();
    if !ids.is_empty() {
        if let Ok(v) = rest(
            "GET",
            &format!(
                "org_team_members?select=team_id&{}&limit=20000",
                tc::in_filter("team_id", &ids)
            ),
            None,
            "",
        )
        .await
        {
            for r in rows(&v) {
                *counts.entry(st(&r, "team_id")).or_insert(0) += 1;
            }
        }
    }
    let list: Vec<Value> = teams
        .iter()
        .map(|t| {
            let id = st(t, "id");
            json!({ "id": id, "name": st(t, "name"), "slug": st(t, "slug"), "member_count": counts.get(&id).copied().unwrap_or(0) })
        })
        .collect();
    crate::ok(json!({ "teams": list })).into_response()
}

async fn teams_create(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let Some(name) = tc::clean_team_name(&st(input, "name")) else {
        return fail(
            StatusCode::BAD_REQUEST,
            "name_required",
            "Give the team a name.",
        );
    };
    let existing = match team_ids_of(c).await {
        Ok(t) => t,
        Err(r) => return r,
    };
    if existing.len() >= tc::MAX_TEAMS_PER_ORG {
        return fail(
            StatusCode::CONFLICT,
            "too_many_teams",
            "This organisation has reached its limit of teams.",
        );
    }
    if existing
        .iter()
        .any(|t| st(t, "name").to_lowercase() == name.to_lowercase())
    {
        return fail(
            StatusCode::CONFLICT,
            "team_exists",
            "A team with that name already exists.",
        );
    }
    let taken: HashSet<String> = existing.iter().map(|t| st(t, "slug")).collect();
    let slug = tc::unique_slug(&tc::slugify(&name), &taken);
    let made = rest(
        "POST",
        "org_teams?select=id,name,slug",
        Some(json!({ "org_id": c.org_id, "name": name, "slug": slug, "created_by": c.id })),
        "return=representation",
    )
    .await;
    match made {
        Ok(v) => {
            let team = rows(&v).into_iter().next().unwrap_or(Value::Null);
            log(c, "team.created", &name, json!({})).await;
            crate::ok(json!({ "ok": true, "team": team })).into_response()
        }
        Err(_) => fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "team_not_created",
            "The team was not created.",
        ),
    }
}

async fn team_of(c: &Ctx, input: &Value) -> Result<String, Resp> {
    let id = st(input, "id").trim().to_lowercase();
    if !tc::is_uuid(&id) {
        return Err(fail(StatusCode::BAD_REQUEST, "bad_team", "Say which team."));
    }
    let found = rest(
        "GET",
        &format!(
            "org_teams?select=id&id=eq.{}&org_id=eq.{}",
            tc::pct(&id),
            tc::pct(&c.org_id)
        ),
        None,
        "",
    )
    .await
    .map_err(|_| {
        fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "server_error",
            "Could not read the team",
        )
    })?;
    if rows(&found).is_empty() {
        return Err(fail(
            StatusCode::NOT_FOUND,
            "team_not_found",
            "That team does not exist.",
        ));
    }
    Ok(id)
}

async fn teams_delete(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let id = match team_of(c, input).await {
        Ok(i) => i,
        Err(r) => return r,
    };
    let q = format!(
        "org_teams?id=eq.{}&org_id=eq.{}",
        tc::pct(&id),
        tc::pct(&c.org_id)
    );
    if rest("DELETE", &q, None, "return=minimal").await.is_err() {
        return fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "team_not_deleted",
            "The team was not deleted.",
        );
    }
    log(c, "team.deleted", &id, json!({})).await;
    crate::ok(json!({ "ok": true })).into_response()
}

async fn teams_members(c: &Ctx, input: &Value) -> Resp {
    let id = match team_of(c, input).await {
        Ok(i) => i,
        Err(r) => return r,
    };
    match rest(
        "GET",
        &format!(
            "org_team_members?select=user_id&team_id=eq.{}&limit=1000",
            tc::pct(&id)
        ),
        None,
        "",
    )
    .await
    {
        Ok(v) => {
            let ids: Vec<String> = rows(&v).iter().map(|r| st(r, "user_id")).collect();
            crate::ok(json!({ "team_id": id, "user_ids": ids })).into_response()
        }
        Err(_) => fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "server_error",
            "Could not read the team's people",
        ),
    }
}

/// Replaces the team's people with exactly the given user ids — only people who really are in this organisation.
async fn teams_set_members(c: &Ctx, input: &Value) -> Resp {
    if let Some(r) = need_manage(c) {
        return r;
    }
    let id = match team_of(c, input).await {
        Ok(i) => i,
        Err(r) => return r,
    };
    let asked: Vec<String> = input
        .get("user_ids")
        .and_then(|v| v.as_array())
        .map(|a| {
            a.iter()
                .filter_map(|x| x.as_str().map(|s| s.to_string()))
                .collect()
        })
        .unwrap_or_default();
    let (wanted, over) = tc::clean_uuid_list(&asked, tc::MAX_TEAM_MEMBERS);

    // only active members of THIS organisation can be in its teams
    let org_people: HashSet<String> = match rest(
        "GET",
        &format!(
            "org_members?select=user_id,status&org_id=eq.{}&limit=5000",
            tc::pct(&c.org_id)
        ),
        None,
        "",
    )
    .await
    {
        Ok(v) => rows(&v)
            .iter()
            .filter(|m| st(m, "status") != "revoked")
            .map(|m| st(m, "user_id").to_lowercase())
            .collect(),
        Err(_) => {
            return fail(
                StatusCode::INTERNAL_SERVER_ERROR,
                "server_error",
                "Could not read members",
            )
        }
    };
    let keep: Vec<String> = wanted
        .iter()
        .filter(|u| org_people.contains(*u))
        .cloned()
        .collect();
    let ignored = wanted.len() - keep.len();

    let current: HashSet<String> = match rest(
        "GET",
        &format!(
            "org_team_members?select=user_id&team_id=eq.{}&limit=5000",
            tc::pct(&id)
        ),
        None,
        "",
    )
    .await
    {
        Ok(v) => rows(&v)
            .iter()
            .map(|r| st(r, "user_id").to_lowercase())
            .collect(),
        Err(_) => {
            return fail(
                StatusCode::INTERNAL_SERVER_ERROR,
                "server_error",
                "Could not read the team's people",
            )
        }
    };
    let want: HashSet<String> = keep.iter().cloned().collect();
    let to_add: Vec<String> = keep
        .iter()
        .filter(|u| !current.contains(*u))
        .cloned()
        .collect();
    let to_remove: Vec<String> = current
        .iter()
        .filter(|u| !want.contains(*u))
        .cloned()
        .collect();

    if !to_remove.is_empty()
        && rest(
            "DELETE",
            &format!(
                "org_team_members?team_id=eq.{}&{}",
                tc::pct(&id),
                tc::in_filter("user_id", &to_remove)
            ),
            None,
            "return=minimal",
        )
        .await
        .is_err()
    {
        return fail(
            StatusCode::INTERNAL_SERVER_ERROR,
            "team_not_saved",
            "The team was not saved.",
        );
    }
    if !to_add.is_empty() {
        let body = Value::Array(
            to_add
                .iter()
                .map(|u| json!({ "team_id": id, "user_id": u, "added_by": c.id }))
                .collect(),
        );
        if rest(
            "POST",
            "org_team_members?on_conflict=team_id,user_id",
            Some(body),
            "resolution=ignore-duplicates,return=minimal",
        )
        .await
        .is_err()
        {
            return fail(
                StatusCode::INTERNAL_SERVER_ERROR,
                "team_not_saved",
                "The team was not saved.",
            );
        }
    }
    if !to_add.is_empty() || !to_remove.is_empty() {
        log(
            c,
            "team.members",
            &id,
            json!({ "added": to_add.len(), "removed": to_remove.len() }),
        )
        .await;
    }
    crate::ok(json!({
        "ok": true, "added": to_add.len(), "removed": to_remove.len(),
        "ignored": ignored, "over_cap": over, "count": keep.len(),
    }))
    .into_response()
}
