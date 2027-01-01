// ============================================================================
// wsx_glue — Onboarding: naya user ka workspace, Rust PRIMARY (Tokio async; /rpc + /wt/rpc; Rule 52/56/57). Sab plans (login).
//   workspace.personal {}                       -> {id, kind:"personal", existing?}    (Bun POST /api/workspace/personal)
//   workspace.organisations {name, domain}      -> {id, name, slug, domain, kind}      (Bun POST /api/workspace/organisations)
// Hu-ba-hu Bun workspace.ts: organisations(+owner_id retry) -> org_members(+status retry, fail => rollback) -> account_organisations
// + account_org_members -> orgs (best effort) -> mail_accounts attach -> account_profiles.preferences.workspace_kind + onboarded.
// POST /workspace/invitations alag proc nahi: Rust `team.invites.create` (team_glue) pehle se hai. Hisaab wsx_core.rs (3 tests).
// Domain errors 400/409 (Rule 59); country_required 400 (a new account must have a country); koi bhi fail => Bun fallback client par sirf 502/503/404 par.
// ============================================================================

use crate::wsx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

fn enc(v: &str) -> String {
    v.bytes()
        .map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') { (b as char).to_string() } else { format!("%{:02X}", b) })
        .collect()
}

fn first(v: Result<Value, String>) -> Option<Value> {
    v.ok().and_then(|r| r.as_array().and_then(|a| a.first().cloned()))
}

/// The company this person already owns (the oldest one, or the one with this short name); only his own rows are asked.
async fn owned(uid: &str, slug: Option<&str>) -> Result<Option<Value>, String> {
    let more = slug.map(|s| format!("&slug=eq.{}", enc(s))).unwrap_or_default();
    let rows = crate::sb_select(&format!("organisations?select=id,name,slug,domain&owner_id=eq.{}&deleted_at=is.null{more}&order=created_at.asc&limit=1", enc(uid))).await?;
    Ok(first(Ok(rows)).filter(|r| r.get("id").is_some()).map(|r| json!({ "id": r["id"], "name": r["name"], "slug": r["slug"], "domain": r["domain"], "kind": "business", "existing": true })))
}

/// The company that already stands is given back whole: what a cut-off first press left undone is done now.
async fn again(o: Value, uid: &str, mail: &str) -> Resp {
    let t = |k: &str| o.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    let (id, name, slug, domain) = (t("id"), t("name"), t("slug"), t("domain"));
    if !seat_owner(&id, &name, &slug, Some(domain.as_str()).filter(|d| !d.is_empty()), uid, mail).await {
        return fail(StatusCode::SERVICE_UNAVAILABLE, "try_again", "We could not reach your account just now. Please press Continue again.");
    }
    stamp_kind(uid, mail, "business").await;
    crate::ok(o).into_response()
}

async fn delete(path_and_query: &str) -> Result<(), String> {
    let (url, key) = crate::sb().ok_or_else(|| "supabase_not_configured".to_string())?;
    let r = crate::http()
        .delete(format!("{url}/rest/v1/{path_and_query}"))
        .header("apikey", &key)
        .header("authorization", format!("Bearer {key}"))
        .send()
        .await
        .map_err(|e| e.to_string())?;
    if r.status().is_success() { Ok(()) } else { Err(r.text().await.unwrap_or_default()) }
}

async fn patch_only(path_and_query: &str, body: Value) -> Result<(), String> {
    crate::sb_patch(path_and_query, body).await.map(|_| ())
}

/// Profile mein pehle se likha workspace_kind (None = kabhi stamp nahi hua).
async fn current_kind(uid: &str) -> Option<String> {
    let p = first(crate::sb_select(&format!("account_profiles?select=preferences&user_id=eq.{}&limit=1", enc(uid))).await)?;
    p.get("preferences")?.get("workspace_kind")?.as_str().filter(|k| !k.is_empty()).map(|k| k.to_string())
}

/// account_profiles.preferences.workspace_kind = kind, onboarded = true.
/// Profile row na ho (NOT NULL email/legal_name/display_name) to Bun ka upsert chup-chaap fail hota tha — yahan row bana dete hain.
async fn stamp_kind(uid: &str, email: &str, kind: &str) {
    // BUG FIX (live test 03:40): upsert mojooda row par bhi INSERT-tuple banata hai, aur account_profiles ke NOT NULL
    // (email/legal_name/display_name) us mein khali hote hain => poora upsert chup-chaap fail. Isliye: row hai => PATCH, nahi => poori INSERT.
    let prof = first(crate::sb_select(&format!("account_profiles?select=preferences&user_id=eq.{}&limit=1", enc(uid))).await);
    match prof {
        Some(p) => {
            let mut prefs = p.get("preferences").cloned().filter(|x| x.is_object()).unwrap_or(json!({}));
            prefs["workspace_kind"] = json!(kind);
            let _ = crate::sb_patch(&format!("account_profiles?user_id=eq.{}", enc(uid)), json!({ "preferences": prefs, "onboarded": true })).await;
        }
        None => {
            let local = email.split('@').next().unwrap_or("").to_string();
            let _ = crate::sb_insert(
                "account_profiles",
                json!({ "user_id": uid, "email": email, "legal_name": local, "display_name": local, "preferences": { "workspace_kind": kind }, "onboarded": true }),
            )
            .await;
        }
    }
}

struct Made {
    id: String,
    name: String,
    slug: String,
    domain: Option<String>,
    kind: &'static str,
}

async fn create_org(uid: &str, name: &str, email: &str, kind: &'static str, domain: Option<String>) -> Result<Made, String> {
    let slug = if kind == "personal" { c::personal_slug(uid) } else { c::slugify(name, uid) };
    let domain = if kind == "business" { domain } else { None };

    // the company is made WITH its owner and the first refusal is the one that is told: a second try without the owner hid "this domain is taken" and "too many" behind another fault (1 Jan 2027)
    let mut row = json!({ "name": name, "slug": slug, "owner_id": uid });
    if let Some(d) = &domain {
        row["domain"] = json!(d);
    }
    let made = crate::sb_insert("organisations", row).await.map_err(|e| if e.is_empty() { "operational_workspace_failed".to_string() } else { e })?;
    let id = first(Ok(made))
        .and_then(|r| r.get("id").and_then(|x| x.as_str()).map(|s| s.to_string()))
        .ok_or_else(|| "operational_workspace_failed".to_string())?;

    if !seat_owner(&id, name, &slug, domain.as_deref(), uid, email).await {
        let _ = delete(&format!("organisations?id=eq.{}", enc(&id))).await;
        return Err("operational_membership_failed".into());
    }
    Ok(Made { id, name: name.to_string(), slug, domain, kind })
}

/// The owner sits in his company and his mailbox belongs to it. Every step may run again without harm, so a company that was cut off half way is finished by the next press (1 Jan 2027).
async fn seat_owner(id: &str, name: &str, slug: &str, domain: Option<&str>, uid: &str, email: &str) -> bool {
    // org_members — status ke saath, fail to bina; dono fail => organisations rollback
    let mut member = json!({ "org_id": id, "user_id": uid, "role": "owner", "status": "active" });
    if !email.is_empty() {
        member["email"] = json!(email);
    }
    let mut ok = crate::sb_upsert("org_members", "org_id,user_id", member.clone()).await.is_ok();
    if !ok {
        if let Some(o) = member.as_object_mut() {
            o.remove("status");
        }
        ok = crate::sb_upsert("org_members", "org_id,user_id", member).await.is_ok();
    }
    if !ok {
        return false;
    }

    // account layer (UI session)
    let acc = crate::sb_upsert(
        "account_organisations",
        "id",
        json!({ "id": id, "name": name, "slug": slug, "domain": domain, "created_by": uid }),
    )
    .await;
    if acc.is_ok() {
        let _ = crate::sb_upsert("account_org_members", "org_id,user_id", json!({ "org_id": id, "user_id": uid, "role": "owner" })).await;
    }
    // legacy orgs — best effort
    let _ = crate::sb_upsert("orgs", "id", json!({ "id": id, "name": name })).await;

    // mailbox attach
    if !email.is_empty() {
        let q = format!("address=ilike.{}", enc(&c::ilike_literal(email)));
        let existing = first(crate::sb_select(&format!("mail_accounts?select=address&{q}&limit=1")).await);
        if existing.is_some() {
            let _ = patch_only(&format!("mail_accounts?{q}"), json!({ "org_id": id })).await;
        } else {
            let _ = crate::sb_insert("mail_accounts", json!({ "org_id": id, "address": email })).await;
        }
    }
    true
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "Session invalid"),
    };
    let mail = if email.is_empty() { String::new() } else { email.clone() };
    match proc {
        "workspace.personal" => {
            // BL-AWAM-BPS-24 (16 Dec 2026): personal packages are retired (his 2 Nov word). A personal workspace is made or kept
            // ONLY for an account whose profile already says personal; every other account (a new Basic or Pro buyer included) is
            // refused with plain words and takes the company way. The three entry points ask this door only for a stored personal kind.
            if !c::personal_workspace_allowed(current_kind(&uid).await.as_deref()) {
                return fail(StatusCode::CONFLICT, "personal_retired", "Personal workspaces are no longer offered. Continue with your company workspace.");
            }
            if let Some(m) = first(crate::sb_select(&format!("org_members?select=org_id&user_id=eq.{}&limit=1", enc(&uid))).await) {
                if let Some(oid) = m.get("org_id").and_then(|x| x.as_str()) {
                    // LOOPHOLE FIX (27 Oct 04:3x): pehle yahan HAMESHA "personal" stamp hota tha — company wale account (pro.buyer) par probe/login
                    // chalne se workspace_kind business -> personal ho gaya aur sidebar "Personal Pro+" dikhane laga. Ab mojooda kind ko CHHUA nahi jata;
                    // sirf tab "personal" likhte hain jab profile mein kind hai hi nahi.
                    let kind = match current_kind(&uid).await {
                        Some(k) => k,
                        None => {
                            stamp_kind(&uid, &mail, "personal").await;
                            "personal".to_string()
                        }
                    };
                    return crate::ok(json!({ "id": oid, "kind": kind, "existing": true })).into_response();
                }
            }
            match create_org(&uid, "Personal mail", &mail, "personal", None).await {
                Ok(m) => {
                    stamp_kind(&uid, &mail, "personal").await;
                    crate::ok(json!({ "id": m.id, "name": m.name, "slug": m.slug, "domain": m.domain, "kind": m.kind })).into_response()
                }
                Err(e) => {
                    eprintln!("[wsx] a personal mailbox was not made: {e}");
                    fail(StatusCode::INTERNAL_SERVER_ERROR, "personal_workspace_failed", "We could not open your mailbox just now. Please try again in a minute.")
                }
            }
        }
        "workspace.organisations" => {
            let mut name = st(input, "name").trim().to_string();
            if name.is_empty() {
                name = c::default_org_name(&mail); // optional: blank name -> "<Name> workspace"
            }
            if !c::org_name_ok(&name) {
                return fail(StatusCode::BAD_REQUEST, "bad_name", "Organisation name is required.");
            }
            // Domain is optional: a person without a company domain still gets a working workspace on the ANEXOMAIL address.
            let domain = match c::normalize_org_domain_optional(&st(input, "domain")) {
                Ok(d) => d,
                Err(m) => return fail(StatusCode::BAD_REQUEST, "bad_domain", m),
            };
            // Country is MANDATORY for a new account (founder 2 Nov): the sign-up form asks for it, and the SERVER enforces it here too, so a changed client cannot skip it.
            // Only accounts that have no organisation yet reach this point (everyone else already onboarded); the onboarding screen then shows a country box.
            // a database that gives no answer for a moment is not a missing country (1 Jan 2027): the person is asked to press again, never for what he already wrote
            let row = match crate::sb_select(&format!("account_profiles?select=country_iso2&user_id=eq.{}&limit=1", enc(&uid))).await {
                Ok(r) => first(Ok(r)),
                Err(_) => return fail(StatusCode::SERVICE_UNAVAILABLE, "try_again", "We could not reach your account just now. Please press Continue again."),
            };
            let has_country = row.and_then(|p| p.get("country_iso2").and_then(|x| x.as_str()).map(|c| c.len() == 2)).unwrap_or(false);
            if !has_country {
                return fail(StatusCode::BAD_REQUEST, "country_required", "Choose your country to continue.");
            }
            // his first company is made once (1 Jan 2027): a lost answer, a second press or a second window gets the company that already stands, never another one
            if input.get("first").and_then(|x| x.as_bool()) == Some(true) {
                match owned(&uid, None).await {
                    Ok(Some(o)) => return again(o, &uid, &mail).await,
                    Ok(None) => {}
                    Err(_) => return fail(StatusCode::SERVICE_UNAVAILABLE, "try_again", "We could not reach your account just now. Please press Continue again."),
                }
            }
            let slug = c::slugify(&name, &uid);
            match create_org(&uid, &name, &mail, "business", domain).await {
                Err(e) if e.contains("organisations_slug_key") => match owned(&uid, Some(&slug)).await {
                    Ok(Some(o)) => again(o, &uid, &mail).await, // two presses in the same moment: the other one made it
                    _ => fail(StatusCode::CONFLICT, "bad_name", "Please choose a different organisation name."),
                },
                Ok(m) => {
                    stamp_kind(&uid, &mail, "business").await;
                    crate::ok(json!({ "id": m.id, "name": m.name, "slug": m.slug, "domain": m.domain, "kind": m.kind })).into_response()
                }
                Err(e) => match c::map_org_error(&e) {
                    Some((code, ecode, msg)) => fail(StatusCode::from_u16(code).unwrap_or(StatusCode::BAD_REQUEST), ecode, msg),
                    None => {
                        eprintln!("[wsx] a company was not made: {}", e.chars().take(200).collect::<String>());
                        fail(StatusCode::INTERNAL_SERVER_ERROR, "operational_workspace_failed", "We could not open your workspace just now. Nothing is lost. Please press Continue again.")
                    }
                },
            }
        }
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}
