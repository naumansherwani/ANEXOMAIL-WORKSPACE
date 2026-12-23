// ============================================================================
// setx_glue — Batch D: Settings (Time Machine) + Integrations + founder overviews, Rust PRIMARY (Tokio async; /rpc + /wt/rpc; Rule 52/56/57/59).
//   settings.list{scope} | explain{key} | save{key,value,reason?} | history{key?} | revert{version_id}        (Bun /api/settings/*)
//   integrations.providers | connections | connect | disconnect | migrations | startMigration | controlMigration | delivery | exports | export   (Bun /api/integrations/*)
//   founderSettings.overview | founderIntegrations.overview | founderSecurity.overview                         FOUNDER ONLY (Bun mein har login wala dekh sakta tha — LOOPHOLE band)
// All plans (signed in). Wave B1 (13 Dec 2026, SQL E234): blastRadius, simulate, drift, scheduled, schedule, scheduleCancel are Rust doors; save and revert write through ONE SQL door; schedule_loop is the timer. Leo actions stay out.
// LOOPHOLES band: (1) founder overviews sirf founder_accounts; (2) migration target_mailbox agar kisi aur org ka mailbox hai to 403;
//   (3) host/port/account/domain/scope/format/key/uuid sab validate (PostgREST filter mein kuch bhi nahi jata); (4) oauth connect 501 ki jagah 422 oauth_client_pending (Rule 59).
// ============================================================================

use crate::setx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Map, Value};
use std::collections::HashMap;

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn db_fail(e: &str) -> Resp {
    eprintln!("[setx] db_error: {e}");
    fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", e)
}

fn enc(v: &str) -> String {
    v.bytes()
        .map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') { (b as char).to_string() } else { format!("%{:02X}", b) })
        .collect()
}

fn rows(v: Result<Value, String>) -> Vec<Value> {
    match v {
        Ok(Value::Array(a)) => a,
        _ => vec![],
    }
}

fn first(v: Result<Value, String>) -> Option<Value> {
    rows(v).into_iter().next()
}

fn st(input: &Value, k: &str) -> String {
    input.get(k).and_then(|x| x.as_str()).unwrap_or("").trim().to_string()
}

/// JS String(x) jaisa: null/missing => None.
fn jstr(v: Option<&Value>) -> Option<String> {
    match v {
        None | Some(Value::Null) => None,
        Some(Value::String(s)) => Some(s.clone()),
        Some(Value::Bool(b)) => Some(b.to_string()),
        Some(Value::Number(n)) => Some(n.to_string()),
        Some(o) => Some(o.to_string()),
    }
}

fn pick(row: &Value, cols: &[&str]) -> Value {
    let mut m = Map::new();
    for c in cols {
        m.insert((*c).to_string(), row.get(*c).cloned().unwrap_or(Value::Null));
    }
    Value::Object(m)
}

fn now_secs() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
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

const DEF_COLS: &str = "key,scope,label,help,kind,default_value,recommended,options,affects,reversible";
const JOB_COLS: [&str; 12] = [
    "id", "provider", "source_account", "target_mailbox", "state", "mode", "total", "done", "failed", "eta_minutes", "started_at", "finished_at",
];
const JOB_SEL: &str = "id,provider,source_account,target_mailbox,state,mode,total,done,failed,eta_minutes,started_at,finished_at,last_error";

fn setting_json(d: &Value, v: Option<&Value>) -> Value {
    let vv = v.and_then(|x| x.get("value")).filter(|x| !x.is_null());
    let value = vv.cloned().or_else(|| d.get("default_value").filter(|x| !x.is_null()).cloned()).unwrap_or(Value::Null);
    let rec = jstr(d.get("recommended"));
    let def = jstr(d.get("default_value"));
    let cur = jstr(vv);
    let drift = match c::drift_of(rec.as_deref(), def.as_deref(), cur.as_deref()) {
        Some(x) => json!(x),
        None => Value::Null,
    };
    json!({
        "key": d.get("key"), "scope": d.get("scope"), "label": d.get("label"), "help": d.get("help"), "kind": d.get("kind"),
        "value": value,
        "default_value": d.get("default_value").cloned().unwrap_or(Value::Null),
        "options": d.get("options").cloned().unwrap_or(Value::Null),
        "locked_by_policy": null,
        "drift": drift,
        "updated_at": v.and_then(|x| x.get("updated_at")).cloned().unwrap_or(Value::Null),
        "updated_by": v.and_then(|x| x.get("updated_by")).cloned().unwrap_or(Value::Null),
    })
}

/// One SQL door (E234 setting_write234): the value, its history row and the SHA-256 + SHA-512 ledger line are ONE transaction. `value` None = back to "not set".
async fn write_setting(uid: &str, key: &str, value: Option<&str>, reason: Option<&str>, by: &str, kind: &str) -> Result<Value, Resp> {
    let r = match crate::sb_rpc("setting_write234", json!({ "p_user": uid, "p_key": key, "p_value": value, "p_reason": reason, "p_by": by, "p_kind": kind })).await {
        Ok(v) => v,
        Err(e) => return Err(door_fail("setting_write234", &e)),
    };
    if r.get("ok").and_then(|b| b.as_bool()) != Some(true) {
        return Err(refused(&r, true));
    }
    let def = r.get("def").cloned().unwrap_or(Value::Null);
    Ok(setting_json(&def, r.get("saved").filter(|s| !s.is_null())))
}

/// A SQL door that could not be reached: the reason goes to the engine log (code and message only), the customer gets a plain line.
fn door_fail(func: &str, e: &str) -> Resp {
    eprintln!("[setx] door {func} failed: {}", e.chars().take(300).collect::<String>());
    fail(StatusCode::INTERNAL_SERVER_ERROR, "settings_failed", "This could not be done right now. Please try again.")
}

/// A refusal the SQL door answered as data: its own code, the status of the rule table, plain English words.
fn refused(r: &Value, write: bool) -> Resp {
    let code = r.get("error").and_then(|e| e.as_str()).unwrap_or("refused").to_string();
    let status = StatusCode::from_u16(c::door_status(&code, write)).unwrap_or(StatusCode::UNPROCESSABLE_ENTITY);
    fail(status, &code, c::door_words(&code))
}

async fn door(func: &str, body: Value, write: bool) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) if v.get("ok").and_then(|b| b.as_bool()) == Some(false) => Err(refused(&v, write)),
        Ok(v) => Ok(v),
        Err(e) => Err(door_fail(func, &e)),
    }
}

/// One Settings Center door: a refusal keeps the plain sentence and the setting the database named; a missing E270 is "not ready", never a made-up answer.
async fn center_door(func: &str, body: Value) -> Result<Value, Resp> {
    match crate::sb_rpc(func, body).await {
        Ok(v) if v.get("ok").and_then(|b| b.as_bool()) == Some(true) => Ok(v),
        Ok(v) => {
            let code = v.get("error").and_then(|e| e.as_str()).unwrap_or("refused").to_string();
            let status = StatusCode::from_u16(c::door_status(&code, true)).unwrap_or(StatusCode::UNPROCESSABLE_ENTITY);
            let words = v.get("message").and_then(|m| m.as_str()).unwrap_or_else(|| c::door_words(&code)).to_string();
            Err(fail(status, &code, &words))
        }
        Err(e) if e.contains("PGRST202") || e.contains("Could not find the function") => {
            Err(fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This page is not available yet. Please try again a little later."))
        }
        Err(e) => Err(door_fail(func, &e)),
    }
}

fn center_answer(r: Result<Value, Resp>) -> Resp {
    match r {
        Ok(v) => crate::ok(v).into_response(),
        Err(r) => r,
    }
}

/// The signed head of the person's own setting history: Ed25519 AND ML-DSA-65 over the exact text of the database, kept once per size.
async fn signed_head(uid: &str) -> Value {
    let Ok(now) = crate::sb_rpc("setting_head_now270", json!({ "p_user": uid })).await else { return Value::Null };
    let size = now.get("tree_size").and_then(|x| x.as_i64()).unwrap_or(0);
    let g = |k: &str| now.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string();
    let (root, last512, mut sig) = (g("root"), g("last512"), g("sig"));
    if size <= 0 || !c::is_hex(&root, 64) || !c::is_hex(&last512, 128) {
        return Value::Null;
    }
    let text = c::head_text(size, &root, &last512);
    if g("text") != text {
        eprintln!("[setx] the head text of the database differs from the engine's; no head is signed");
        return Value::Null;
    }
    let nonce = root[..32].to_string();
    if sig.is_empty() {
        sig = crate::ansign_glue::sign_statement(c::HEAD_PATH, &nonce, text.as_bytes()).unwrap_or_default();
        if sig.is_empty() {
            return Value::Null;
        }
        match crate::sb_rpc("setting_head_store270", json!({ "p_user": uid, "p_size": size, "p_root": root, "p_last512": last512, "p_sig": sig })).await {
            Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {}
            _ => return Value::Null, // another change came in between; the next look signs the newer head
        }
    }
    json!({ "tree_size": size, "root": root, "last512": last512, "text": text, "sig": sig, "nonce": nonce, "path": c::HEAD_PATH })
}

/// THE TIMER (finding W4): the engine applies due scheduled changes itself, every 30 seconds, through ONE SQL door that claims each row once.
/// SETTINGS_TIMER=off switches it off. A failed round is logged and tried again; it never stops the engine.
pub async fn schedule_loop() {
    if std::env::var("SETTINGS_TIMER").map(|v| v == "off").unwrap_or(false) {
        eprintln!("[setx] settings timer OFF by SETTINGS_TIMER");
        return;
    }
    eprintln!("[setx] settings timer ON, every 30s");
    let mut tick = tokio::time::interval(std::time::Duration::from_secs(30));
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    let mut warned = false;
    loop {
        tick.tick().await;
        match crate::sb_rpc("setting_schedule_run234", json!({ "p_limit": 50 })).await {
            Ok(v) => {
                warned = false;
                let n = |k: &str| v.get(k).and_then(|x| x.as_i64()).unwrap_or(0);
                if n("applied") + n("rolled_back") + n("rollback_skipped") + n("failed") > 0 {
                    eprintln!("[setx] timer: applied {} rolled_back {} rollback_skipped {} failed {}", n("applied"), n("rolled_back"), n("rollback_skipped"), n("failed"));
                }
            }
            Err(e) => {
                if !warned {
                    eprintln!("[setx] timer round failed (SQL E234 installed?): {}", e.chars().take(200).collect::<String>());
                    warned = true;
                }
            }
        }
    }
}

fn c_iso() -> String {
    c::iso_utc(now_secs())
}

async fn is_founder(uid: &str) -> bool {
    first(crate::sb_select(&format!("founder_accounts?select=user_id&user_id=eq.{}&limit=1", enc(uid))).await).is_some()
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, _email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    if c::founder_only(proc) && !is_founder(&uid).await {
        return fail(StatusCode::FORBIDDEN, "founder_only", "founder only");
    }
    let u = enc(&uid);
    match proc {
        // ------------------------------------------------------------ settings
        "settings.list" => {
            let scope = st(input, "scope");
            if !c::scope_ok(&scope) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "unknown_scope", "unknown scope");
            }
            let q_d = format!("setting_defs?select={DEF_COLS}&scope=eq.{}", enc(&scope));
            let q_v = format!("setting_values?select=key,value,updated_at,updated_by&user_id=eq.{u}");
            let (d, v) = tokio::join!(crate::sb_select(&q_d), crate::sb_select(&q_v));
            if let Err(e) = &d {
                return db_fail(e);
            }
            let vals: HashMap<String, Value> =
                rows(v).into_iter().filter_map(|r| r.get("key").and_then(|k| k.as_str()).map(|k| (k.to_string(), r.clone()))).collect();
            let settings: Vec<Value> = rows(d)
                .iter()
                .map(|def| setting_json(def, def.get("key").and_then(|k| k.as_str()).and_then(|k| vals.get(k))))
                .collect();
            crate::ok(json!({ "settings": settings })).into_response()
        }
        "settings.explain" => {
            let key = st(input, "key");
            if !c::key_ok(&key) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "unknown_setting", "unknown setting");
            }
            let k = enc(&key);
            let q_c = format!("setting_explanations?select=key,plain,example,tradeoff,source&key=eq.{k}&limit=1");
            if let Some(cached) = first(crate::sb_select(&q_c).await) {
                return crate::ok(cached).into_response();
            }
            let q_d = format!("setting_defs?select=key,label,help,recommended,risk_if_off,affects&key=eq.{k}&limit=1");
            let def = match first(crate::sb_select(&q_d).await) {
                Some(d) => d,
                None => return fail(StatusCode::UNPROCESSABLE_ENTITY, "unknown_setting", "unknown setting"),
            };
            let affects: Vec<String> = def
                .get("affects")
                .and_then(|a| a.as_array())
                .map(|a| a.iter().filter_map(|x| x.as_str().map(|s| s.to_string())).collect())
                .unwrap_or_default();
            let example = if affects.is_empty() { "It changes only your own account.".to_string() } else { format!("It changes: {}.", affects.join(", ")) };
            crate::ok(json!({
                "key": key, "plain": def.get("help").cloned().unwrap_or(Value::Null), "example": example,
                "tradeoff": def.get("risk_if_off").cloned().unwrap_or(Value::Null), "source": "server"
            }))
            .into_response()
        }
        "settings.save" => {
            let key = st(input, "key");
            if key.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "key_required", "key required");
            }
            if !c::key_ok(&key) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "unknown_setting", "unknown setting");
            }
            if c::center_only(&key) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "use_the_settings_center", c::door_words("use_the_settings_center"));
            }
            let value = match jstr(input.get("value")) {
                Some(v) => v,
                None => return fail(StatusCode::BAD_REQUEST, "value_required", "value required"),
            };
            let reason = jstr(input.get("reason")).filter(|r| !r.trim().is_empty());
            match write_setting(&uid, &key, Some(&value), reason.as_deref(), "self", "save").await {
                Ok(s) => crate::ok(s).into_response(),
                Err(r) => r,
            }
        }
        "settings.history" => {
            let key = st(input, "key");
            let mut q = format!(
                "setting_versions?select=id,key,from_value,to_value,changed_by,changed_at,reason,reverted&user_id=eq.{u}&order=changed_at.desc&limit=200"
            );
            if !key.is_empty() {
                if !c::key_ok(&key) {
                    return fail(StatusCode::BAD_REQUEST, "key_invalid", "key invalid");
                }
                q.push_str(&format!("&key=eq.{}", enc(&key)));
            }
            match crate::sb_select(&q).await {
                Ok(v) => crate::ok(json!({ "versions": if v.is_array() { v } else { json!([]) } })).into_response(),
                Err(e) => db_fail(&e),
            }
        }
        "settings.revert" => {
            let vid = st(input, "version_id");
            if vid.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "version_id_required", "version_id required");
            }
            if !c::uuid_ok(&vid) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "unknown_version", "unknown version");
            }
            let q = format!("setting_versions?select=id,key,from_value&user_id=eq.{u}&id=eq.{vid}&limit=1");
            let ver = match crate::sb_select(&q).await {
                Ok(v) => match first(Ok(v)) {
                    Some(r) => r,
                    None => return fail(StatusCode::UNPROCESSABLE_ENTITY, "unknown_version", "unknown version"),
                },
                Err(e) => return db_fail(&e),
            };
            let key = ver.get("key").and_then(|k| k.as_str()).unwrap_or("").to_string();
            // A first change has no "from" value (the default applied until then): revert puts the setting back to "not set", so the default applies again.
            let from = jstr(ver.get("from_value"));
            let out = match write_setting(&uid, &key, from.as_deref(), Some(&format!("revert of {vid}")), "revert", "revert").await {
                Ok(s) => s,
                Err(r) => return r,
            };
            if let Err(e) = crate::sb_patch(&format!("setting_versions?id=eq.{vid}&user_id=eq.{u}"), json!({ "reverted": true })).await {
                eprintln!("[setx.revert] {e}");
            }
            crate::ok(out).into_response()
        }
        // ---- wave B1 (13 Dec 2026, SQL E234): the six doors that were Bun-only. Reads and writes go through SQL doors; the company filter is in the database.
        "settings.blastRadius" => {
            let key = st(input, "key");
            if key.is_empty() || !c::key_ok(&key) {
                return fail(StatusCode::NOT_FOUND, "unknown_setting", c::door_words("unknown_setting"));
            }
            match door("setting_blast234", json!({ "p_user": uid, "p_key": key }), false).await {
                Ok(mut v) => {
                    if let Some(o) = v.as_object_mut() {
                        o.remove("ok");
                    }
                    crate::ok(v).into_response()
                }
                Err(r) => r,
            }
        }
        "settings.simulate" => {
            let key = st(input, "key");
            if key.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "key_required", c::door_words("key_required"));
            }
            if !c::key_ok(&key) {
                return fail(StatusCode::NOT_FOUND, "unknown_setting", c::door_words("unknown_setting"));
            }
            let value = jstr(input.get("value")).unwrap_or_default();
            // simulate answers ok:false when it has warnings, so it does not go through door() (that would read it as a refusal)
            match crate::sb_rpc("setting_simulate234", json!({ "p_user": uid, "p_key": key, "p_value": value })).await {
                Ok(v) if v.get("error").is_some() => refused(&v, false),
                Ok(v) => crate::ok(json!({ "ok": v.get("ok"), "warnings": v.get("warnings"), "blast": v.get("blast") })).into_response(),
                Err(e) => door_fail("setting_simulate234", &e),
            }
        }
        "settings.drift" => match crate::sb_rpc("setting_drift234", json!({ "p_user": uid })).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => door_fail("setting_drift234", &e),
        },
        "settings.scheduled" => match crate::sb_rpc("setting_schedule_list234", json!({ "p_user": uid })).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => door_fail("setting_schedule_list234", &e),
        },
        "settings.schedule" => {
            let key = st(input, "key");
            let to = jstr(input.get("to_value"));
            let at = st(input, "apply_at");
            if key.is_empty() || to.is_none() || at.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "key_to_value_apply_at_required", c::door_words("key_to_value_apply_at_required"));
            }
            if c::center_only(&key) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "use_the_settings_center", c::door_words("use_the_settings_center"));
            }
            if !c::key_ok(&key) {
                return fail(StatusCode::NOT_FOUND, "unknown_setting", c::door_words("unknown_setting"));
            }
            let mins = match c::rollback_minutes_text(&jstr(input.get("auto_rollback_minutes")).unwrap_or_default()) {
                Ok(m) => m,
                Err(()) => return fail(StatusCode::UNPROCESSABLE_ENTITY, "rollback_minutes_out_of_range", c::door_words("rollback_minutes_out_of_range")),
            };
            match door("setting_schedule_add234", json!({ "p_user": uid, "p_key": key, "p_to": to, "p_apply_at": at, "p_rollback_minutes": mins }), false).await {
                Ok(v) => crate::ok(v.get("change").cloned().unwrap_or(Value::Null)).into_response(),
                Err(r) => r,
            }
        }
        "settings.scheduleCancel" => {
            let id = st(input, "id");
            if id.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "id_required", c::door_words("id_required"));
            }
            if !c::uuid_ok(&id) {
                return fail(StatusCode::NOT_FOUND, "not_scheduled", c::door_words("not_scheduled"));
            }
            match door("setting_schedule_cancel234", json!({ "p_user": uid, "p_id": id }), false).await {
                Ok(v) => crate::ok(v.get("change").cloned().unwrap_or(Value::Null)).into_response(),
                Err(r) => r,
            }
        }
        // ---- 24 Dec 2026, SQL E270: the Business Max Settings Center (approved demo v4) ----
        "settings.center" => center_answer(center_door("setting_page270", json!({ "p_user": uid })).await),
        "settings.centerSave" => {
            let n = input.get("changes").and_then(|x| x.as_array()).map(|a| a.len()).unwrap_or(0);
            if !c::changes_count_ok(n) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "nothing_to_save", "Nothing has changed yet.");
            }
            let r = center_door("setting_save270", json!({ "p_user": uid, "p_changes": input.get("changes"), "p_reason": st(input, "reason") })).await;
            if r.is_ok() {
                // the head is signed off the answer path: a slow or failed signature never holds the save
                let u2 = uid.clone();
                tokio::spawn(async move { let _ = signed_head(&u2).await; });
            }
            center_answer(r)
        }
        "settings.centerReset" => {
            let apply = input.get("apply").and_then(|x| x.as_bool()).unwrap_or(false);
            center_answer(center_door("setting_reset270", json!({ "p_user": uid, "p_tab": st(input, "tab"), "p_reason": st(input, "reason"), "p_apply": apply })).await)
        }
        "settings.privacyRecord" => center_answer(center_door("setting_privacy_record270", json!({ "p_user": uid, "p_limit": 50 })).await),
        "settings.privacyTips" => center_answer(center_door("setting_privacy_tips270", json!({ "p_user": uid })).await),
        "settings.tipIgnore" => center_answer(center_door("setting_tip_ignore270", json!({ "p_user": uid, "p_tip": st(input, "tip") })).await),
        "settings.clock" => {
            let ms = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as i64).unwrap_or(0);
            crate::ok(json!({ "server_ms": ms, "clock_allowance_ms": 120000 })).into_response()
        }
        "settings.head" => crate::ok(json!({ "head": signed_head(&uid).await })).into_response(),
        "settings.receipt" => {
            let seq = input.get("seq").and_then(|x| x.as_i64()).unwrap_or(0);
            let _ = signed_head(&uid).await;
            center_answer(center_door("setting_receipt270", json!({ "p_user": uid, "p_seq": seq })).await)
        }
        "founderSettings.overview" => {
            let now = now_secs();
            let (s24, s7) = (c::iso_utc(now - 24 * 3600), c::iso_utc(now - 7 * 24 * 3600));
            let q1 = format!("setting_versions?select=id&changed_at=gte.{}", enc(&s24));
            let q2 = format!("setting_versions?select=id&reverted=eq.true&changed_at=gte.{}", enc(&s7));
            let q3 = "setting_schedules?select=id&state=eq.scheduled".to_string();
            let q4 = format!("setting_versions?select=key,user_id&changed_at=gte.{}&limit=2000", enc(&s7));
            let (a, b, p, r) = tokio::join!(crate::sb_count(&q1), crate::sb_count(&q2), crate::sb_count(&q3), crate::sb_select(&q4));
            let recent = rows(r);
            let keys: Vec<String> = recent.iter().filter_map(|x| x.get("key").and_then(|k| k.as_str()).map(|s| s.to_string())).collect();
            let mut tenants: Vec<&str> = recent.iter().filter_map(|x| x.get("user_id").and_then(|k| k.as_str())).collect();
            tenants.sort_unstable();
            tenants.dedup();
            let most: Vec<Value> = c::top_keys(&keys, 8).into_iter().map(|(key, changes)| json!({ "key": key, "changes": changes })).collect();
            crate::ok(json!({
                "tenants": tenants.len(), "changes_24h": a.unwrap_or(0), "reverts_7d": b.unwrap_or(0),
                "risky_tenants": [], "most_changed": most, "pending_scheduled": p.unwrap_or(0),
            }))
            .into_response()
        }

        // -------------------------------------------------------- integrations
        "integrations.providers" => {
            match crate::sb_select("integration_providers?select=id,label,kind,can_migrate,can_sync,can_send,notes,available&order=sort_order.asc").await {
                Ok(v) => crate::ok(json!({ "providers": if v.is_array() { v } else { json!([]) } })).into_response(),
                Err(e) => db_fail(&e),
            }
        }
        "integrations.connections" => {
            let q = format!("integration_connections?select=id,provider,account,state,scopes,last_sync_at,synced_threads,error,created_at&user_id=eq.{u}&order=created_at.desc");
            match crate::sb_select(&q).await {
                Ok(v) => crate::ok(json!({ "connections": if v.is_array() { v } else { json!([]) } })).into_response(),
                Err(e) => db_fail(&e),
            }
        }
        "integrations.connect" => {
            let provider = st(input, "provider");
            if provider.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "provider_required", "provider required");
            }
            if !c::provider_ok(&provider) {
                return fail(StatusCode::BAD_REQUEST, "provider_unavailable", "provider unavailable");
            }
            let q = format!("integration_providers?select=id,kind,available&id=eq.{}&limit=1", enc(&provider));
            let p = match crate::sb_select(&q).await {
                Ok(v) => first(Ok(v)),
                Err(e) => return db_fail(&e),
            };
            let p = match p {
                Some(p) if p.get("available").and_then(|a| a.as_bool()).unwrap_or(false) => p,
                _ => return fail(StatusCode::BAD_REQUEST, "provider_unavailable", "provider unavailable"),
            };
            // OAuth (Google/Microsoft/Zoho): client credentials ke bagair start nahi hota — sachchi 422 (501 nahi: client Bun par na gire).
            if p.get("kind").and_then(|k| k.as_str()) == Some("oauth") {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "oauth_client_pending", &format!("{provider} oauth client pending"));
            }
            let account = st(input, "account");
            if account.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "account_required", "account required");
            }
            if !c::account_ok(&account) {
                return fail(StatusCode::BAD_REQUEST, "account_invalid", "account invalid");
            }
            let host = match input.get("host") {
                None | Some(Value::Null) => Value::Null,
                Some(Value::String(h)) if h.trim().is_empty() => Value::Null,
                Some(Value::String(h)) if c::host_ok(h) => json!(h.trim().to_lowercase()),
                _ => return fail(StatusCode::BAD_REQUEST, "host_invalid", "host invalid"),
            };
            let port = match input.get("port") {
                None | Some(Value::Null) => Value::Null,
                Some(v) => match v.as_i64().or_else(|| v.as_str().and_then(|s| s.trim().parse::<i64>().ok())) {
                    Some(n) if c::port_ok(n) => json!(n),
                    _ => return fail(StatusCode::BAD_REQUEST, "port_invalid", "port invalid"),
                },
            };
            // credentials request body se nahi, server vault se aate hain => state needs_reauth
            let body = json!({ "user_id": uid, "provider": provider, "account": account, "host": host, "port": port, "state": "needs_reauth", "updated_at": c_iso() });
            match crate::sb_upsert("integration_connections", "user_id,provider,account", body).await {
                Ok(v) => match first(Ok(v)) {
                    Some(r) => crate::ok(json!({ "id": r.get("id"), "state": r.get("state"), "redirect_url": null })).into_response(),
                    None => db_fail("connect: empty"),
                },
                Err(e) => db_fail(&e),
            }
        }
        "integrations.disconnect" => {
            let id = st(input, "id");
            if id.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "id_required", "id required");
            }
            if !c::uuid_ok(&id) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "connection_not_found", "connection not found");
            }
            match delete(&format!("integration_connections?user_id=eq.{u}&id=eq.{id}")).await {
                Ok(()) => crate::ok(json!({ "ok": true })).into_response(),
                Err(e) => db_fail(&e),
            }
        }
        "integrations.migrations" => {
            let q = format!("integration_migrations?select={JOB_SEL}&user_id=eq.{u}&order=created_at.desc&limit=50");
            match crate::sb_select(&q).await {
                Ok(v) => crate::ok(json!({ "jobs": if v.is_array() { v } else { json!([]) } })).into_response(),
                Err(e) => db_fail(&e),
            }
        }
        "integrations.startMigration" => {
            let (cid, target) = (st(input, "connection_id"), st(input, "target_mailbox"));
            if cid.is_empty() || target.is_empty() {
                return fail(StatusCode::BAD_REQUEST, "connection_and_target_required", "connection and target required");
            }
            if !c::uuid_ok(&cid) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "connection_not_found", "connection not found");
            }
            if !c::email_ok(&target) {
                return fail(StatusCode::BAD_REQUEST, "target_invalid", "target mailbox invalid");
            }
            let target = target.to_lowercase();
            let q_c = format!("integration_connections?select=id,provider,account&user_id=eq.{u}&id=eq.{cid}&limit=1");
            let conn = match crate::sb_select(&q_c).await {
                Ok(v) => match first(Ok(v)) {
                    Some(r) => r,
                    None => return fail(StatusCode::UNPROCESSABLE_ENTITY, "connection_not_found", "connection not found"),
                },
                Err(e) => return db_fail(&e),
            };
            // LOOPHOLE: dusre ki mailbox mein import nahi. Mailbox maujood hai to uski org ka member hona lazmi; maujood nahi (team banayegi) to ijazat.
            if let Some(mb) = first(crate::sb_select(&format!("mail_accounts?select=org_id&address=eq.{}&limit=1", enc(&target))).await) {
                if let Some(org) = mb.get("org_id").and_then(|o| o.as_str()) {
                    let q_m = format!("org_members?select=org_id&user_id=eq.{u}&org_id=eq.{}&limit=1", enc(org));
                    if first(crate::sb_select(&q_m).await).is_none() {
                        return fail(StatusCode::FORBIDDEN, "mailbox_not_yours", "target mailbox is not in your workspace");
                    }
                }
            }
            let mode = if input.get("mode").and_then(|m| m.as_str()) == Some("mirror") { "mirror" } else { "copy" };
            let body = json!({
                "user_id": uid, "connection_id": conn.get("id"), "provider": conn.get("provider"), "source_account": conn.get("account"),
                "target_mailbox": target, "mode": mode, "state": "queued"
            });
            match crate::sb_insert("integration_migrations", body).await {
                Ok(v) => match first(Ok(v)) {
                    Some(r) => crate::ok(pick(&r, &[&JOB_COLS[..], &["last_error"][..]].concat())).into_response(),
                    None => db_fail("startMigration: empty"),
                },
                Err(e) => db_fail(&e),
            }
        }
        "integrations.controlMigration" => {
            let (id, action) = (st(input, "id"), st(input, "action"));
            let (state, clear_err, finish, err_txt) = match c::control_action(&action) {
                Some(a) if !id.is_empty() => a,
                _ => return fail(StatusCode::BAD_REQUEST, "bad_request", "bad request"),
            };
            if !c::uuid_ok(&id) {
                return fail(StatusCode::UNPROCESSABLE_ENTITY, "job_not_found", "job not found");
            }
            let q_x = format!("integration_migrations?select=id&user_id=eq.{u}&id=eq.{id}&limit=1");
            match crate::sb_select(&q_x).await {
                Ok(v) => {
                    if v.as_array().map(|a| a.is_empty()).unwrap_or(true) {
                        return fail(StatusCode::UNPROCESSABLE_ENTITY, "job_not_found", "job not found");
                    }
                }
                Err(e) => return db_fail(&e),
            }
            let mut patch = json!({ "state": state });
            if clear_err {
                patch["last_error"] = Value::Null;
            }
            if let Some(t) = err_txt {
                patch["last_error"] = json!(t);
            }
            if finish {
                patch["finished_at"] = json!(c_iso());
            }
            if let Err(e) = crate::sb_patch(&format!("integration_migrations?user_id=eq.{u}&id=eq.{id}"), patch).await {
                return db_fail(&e);
            }
            let q = format!("integration_migrations?select={JOB_SEL}&user_id=eq.{u}&id=eq.{id}&limit=1");
            match first(crate::sb_select(&q).await) {
                Some(r) => crate::ok(r).into_response(),
                None => fail(StatusCode::UNPROCESSABLE_ENTITY, "job_not_found", "job not found"),
            }
        }
        "integrations.delivery" => {
            let d = st(input, "domain").to_lowercase();
            let domain = if d.is_empty() { "anexomail.com".to_string() } else { d };
            if !c::host_ok(&domain) {
                return fail(StatusCode::BAD_REQUEST, "domain_invalid", "domain invalid");
            }
            let q_c = format!("delivery_checks?select=key,state,detail,fix,checked_at&domain=eq.{}", enc(&domain));
            let q_l = format!("delivery_blocklists?select=name,listed&domain=eq.{}", enc(&domain));
            let (checks, lists) = tokio::join!(crate::sb_select(&q_c), crate::sb_select(&q_l));
            if let Err(e) = &checks {
                return db_fail(e);
            }
            let checks = rows(checks);
            let ok_n = checks.iter().filter(|r| r.get("state").and_then(|s| s.as_str()) == Some("ok")).count();
            let score = if checks.is_empty() { 0 } else { ((ok_n as f64 / checks.len() as f64) * 100.0).round() as i64 };
            let reputation = if checks.is_empty() { "unknown" } else if score >= 90 { "good" } else if score >= 70 { "watch" } else { "poor" };
            crate::ok(json!({ "domain": domain, "score": score, "checks": checks, "blocklists": rows(lists), "reputation": reputation })).into_response()
        }
        "integrations.exports" => {
            let q = format!("integration_exports?select=id,scope,format,state,size_bytes,url,expires_at,created_at&user_id=eq.{u}&order=created_at.desc&limit=30");
            match crate::sb_select(&q).await {
                Ok(v) => crate::ok(json!({ "jobs": if v.is_array() { v } else { json!([]) } })).into_response(),
                Err(e) => db_fail(&e),
            }
        }
        "integrations.export" => {
            let scope = { let s = st(input, "scope"); if s.is_empty() { "everything".to_string() } else { s } };
            let format = { let s = st(input, "format"); if s.is_empty() { "mbox".to_string() } else { s } };
            if !c::export_scope_ok(&scope) {
                return fail(StatusCode::BAD_REQUEST, "bad_scope", "bad scope");
            }
            if !c::export_format_ok(&format) {
                return fail(StatusCode::BAD_REQUEST, "bad_format", "bad format");
            }
            match crate::sb_insert("integration_exports", json!({ "user_id": uid, "scope": scope, "format": format, "state": "queued" })).await {
                Ok(v) => match first(Ok(v)) {
                    Some(r) => crate::ok(pick(&r, &["id", "scope", "format", "state", "size_bytes", "url", "expires_at", "created_at"])).into_response(),
                    None => db_fail("export: empty"),
                },
                Err(e) => db_fail(&e),
            }
        }

        // ------------------------------------------------------ founder views
        "founderIntegrations.overview" => match crate::sb_rpc("founder_integrations_overview", json!({})).await {
            Ok(v) => crate::ok(v).into_response(),
            Err(e) => db_fail(&e),
        },
        "founderSecurity.overview" => match crate::sb_rpc("founder_security_overview", json!({})).await {
            Ok(d) => {
                let n = |k: &str| d.get(k).and_then(|x| x.as_i64()).unwrap_or(0);
                crate::ok(json!({
                    "tenants": n("tenants"), "devices_blocked": n("devices_blocked"), "open_anomalies": n("open_anomalies"),
                    "frozen_accounts": n("frozen_accounts"), "failed_logins_24h": n("failed_logins_24h"), "kill_switches_30d": n("kill_switches_30d"),
                    "worst_tenants": d.get("worst_tenants").filter(|w| w.is_array()).cloned().unwrap_or(json!([])),
                }))
                .into_response()
            }
            Err(e) => db_fail(&e),
        },
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}
