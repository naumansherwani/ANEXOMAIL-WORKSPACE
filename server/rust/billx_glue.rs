// ============================================================================
// billx_glue — Batch C1: billing padhne/jodne wale 3 raaste, Rust PRIMARY (Tokio async; /rpc + /wt/rpc; Rule 52/56/57/59).
//   billing.state          AUTH {}                 -> {source_of_truth, entitlement, intents[20], log[20]}   (Bun GET /api/billing/state)
//   billing.stateHealth    AUTH FOUNDER {}         -> {health, gaps[50], alerts[50]}                          (Bun GET /api/billing/state-health)
//   billing.settle         AUTH {checkout_id}      -> {settled, state, verifying, waiting_minutes, late}  READ ONLY (B1, Bun POST /api/billing/settle; G11 adds the two waiting fields)
//   billing.claimGuest     AUTH {guest_token}      -> {intent_id, claimed}                                    (Bun POST /api/billing/claim-guest)
//   billing.intent         AUTH {product_key, return_to?} -> {intent_id, checkout_id, url, reused}  (B3, Bun POST /api/billing/intent)
//   billing.changePlan     AUTH {product_key, return_to?} -> {intent_id, checkout_id, url} | {ok, subscription_id, unchanged}  (B5, Bun POST /api/billing/change-plan)
//   billing.receipts       AUTH {}                 -> {receipts[]}  the customer's own payment receipts (E250 7c, every package, signed answer)
//   billing.receipt        AUTH {intent, seq?}     -> line, RFC 9162 proof at the signed head, head body, Polar engine key (E250 7c, signed answer)
// LOOPHOLE FIX: Bun ka state-health har login wale ko poori company ke truth-gaps aur payment alerts dikhata tha;
// Rust mein sirf founder_accounts. Polar ko yahan koi call nahi. Paisa banane wale raaste (intent/change-plan/guest-intent/sync) C2.
// ============================================================================

use crate::billx_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn enc(v: &str) -> String {
    v.bytes()
        .map(|b| if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') { (b as char).to_string() } else { format!("%{:02X}", b) })
        .collect()
}

fn first(v: &Result<Value, String>) -> Option<Value> {
    v.as_ref().ok().and_then(|r| r.as_array().and_then(|a| a.first().cloned()))
}

fn rows(v: Result<Value, String>) -> Value {
    match v {
        Ok(x) if x.is_array() => x,
        _ => json!([]),
    }
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    let u = enc(&uid);
    match proc {
        "billing.state" => {
            let q_ent = format!("entitlement_state?select=*&user_id=eq.{u}&limit=1");
            let q_int = format!("billing_intents?select=id,kind,plan,band,seats,state,amount_expected,amount_paid,currency,paid_at,created_at,last_error&user_id=eq.{u}&order=created_at.desc&limit=20");
            let q_log = format!("billing_state_log?select=to_state,reason,source,created_at&user_id=eq.{u}&order=created_at.desc&limit=20");
            let (ent, intents, log) = tokio::join!(crate::sb_select(&q_ent), crate::sb_select(&q_int), crate::sb_select(&q_log));
            let entitlement = first(&ent).unwrap_or(json!({
                "plan": null, "seats": 0, "movein_band": null, "support_active": false, "active_until": null, "revision": 0
            }));
            crate::ok(json!({
                "source_of_truth": "supabase",
                "entitlement": entitlement,
                "intents": rows(intents),
                "log": rows(log),
            }))
            .into_response()
        }
        "billing.stateHealth" => {
            let q_f = format!("founder_accounts?select=user_id&user_id=eq.{u}&limit=1");
            let is_founder = first(&crate::sb_select(&q_f).await).is_some();
            if !c::health_allowed(is_founder) {
                return fail(StatusCode::FORBIDDEN, "founder_only", "founder only");
            }
            let q_h = "billing_state_health?select=*&limit=1".to_string();
            let q_g = "billing_truth_gaps?select=*&limit=50".to_string();
            let q_a = "payment_alerts?select=id,severity,kind,message,created_at&resolved_at=is.null&order=created_at.desc&limit=50".to_string();
            let (h, g, a) = tokio::join!(crate::sb_select(&q_h), crate::sb_select(&q_g), crate::sb_select(&q_a));
            crate::ok(json!({
                "health": first(&h).unwrap_or(Value::Null),
                "gaps": rows(g),
                "alerts": rows(a),
            }))
            .into_response()
        }
        "billing.claimGuest" => {
            let raw = input.get("guest_token").and_then(|x| x.as_str()).unwrap_or("");
            if raw.trim().is_empty() {
                return fail(StatusCode::BAD_REQUEST, "guest_token_required", "guest_token required");
            }
            let tok = match c::guest_token_ok(raw) {
                Some(t) => t,
                None => return fail(StatusCode::BAD_REQUEST, "guest_token_invalid", "guest_token invalid"),
            };
            match crate::sb_rpc("billing_guest_intent_claim", json!({ "p_token": tok, "p_user": uid })).await {
                Ok(v) => {
                    let id = match &v {
                        Value::String(s) if !s.is_empty() => Some(s.clone()),
                        Value::Array(a) => a.first().and_then(|x| x.as_str()).map(|s| s.to_string()),
                        _ => None,
                    };
                    crate::ok(json!({ "intent_id": id, "claimed": id.is_some() })).into_response()
                }
                Err(e) => fail(StatusCode::INTERNAL_SERVER_ERROR, "claim_failed", &e),
            }
        }
        "billing.settle" => {
            // B1 (20 Dec 2026): READ ONLY. No billing_intent_confirm (the old door had none of the E250 checks), no Polar call,
            // no Bun fallback. The account is switched on only by the Polar engine (P1 signed message, P3 poll) through E250.
            let cid = match c::checkout_id_ok(input.get("checkout_id").and_then(|x| x.as_str()).unwrap_or("")) {
                Some(v) => v,
                None => return fail(StatusCode::BAD_REQUEST, "checkout_id_required", "checkout_id is required"),
            };
            let q = format!("billing_intents?select=id,state,updated_at&polar_checkout_id=eq.{}&user_id=eq.{u}&limit=1", enc(&cid));
            let row = match crate::sb_select(&q).await {
                Ok(v) => v.as_array().and_then(|a| a.first()).cloned(),
                Err(e) => return fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", &e),
            };
            let row = match row {
                Some(r) => r,
                None => return fail(StatusCode::NOT_FOUND, "intent_not_found", "No such checkout for this account"),
            };
            let state = row.get("state").and_then(|x| x.as_str()).unwrap_or("").to_string();
            let (settled, verifying) = c::settle_view(&state);
            // G11 (21 Dec 2026): how long the engine has owed the switch-on, in whole minutes, ONLY for paid or stuck; "late" from 15 minutes on
            // (the same limit as the engine alert). The page shows its contact line from "late". Numbers and a flag only, never an address.
            let now_epoch = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
            // G11 AUDIT: the first paid signal of THIS intent (append-only, E250) is the start of the wait; only while the engine owes the switch-on
            // (paid or stuck) is it asked, and only with an id of plain uuid shape. A failed read counts from updated_at alone, never a guess.
            let mut first_paid = String::new();
            if verifying && state != "open" {
                if let Some(iid) = row.get("id").and_then(|x| x.as_str()).filter(|s| s.len() == 36 && s.chars().all(|ch| ch.is_ascii_hexdigit() || ch == '-')) {
                    let eq = format!("billing_paid_events250?select=at&intent_id=eq.{iid}&kind=eq.paid&order=at.asc&limit=1");
                    if let Ok(v) = crate::sb_select(&eq).await {
                        if let Some(s) = v.as_array().and_then(|a| a.first()).and_then(|r| r.get("at")).and_then(|x| x.as_str()) {
                            first_paid = s.to_string();
                        }
                    }
                }
            }
            let waiting = c::waiting_minutes_since(&state, row.get("updated_at").and_then(|x| x.as_str()).unwrap_or(""), &first_paid, now_epoch);
            crate::ok(json!({ "settled": settled, "state": state, "verifying": verifying, "waiting_minutes": waiting, "late": c::is_late(waiting) })).into_response()
        }
        "billing.intent" => {
            // B3 (20 Dec 2026, row 10 P7 AW-MIGRATE): the intent row FIRST (price book checked in SQL), then the Polar engine opens
            // Polar's checkout FOR that intent (signed door). After the intent exists no answer may send the browser on to Bun.
            // B5 (21 Dec 2026): the same steps now live in open_checkout() so billing.changePlan uses them too (one copy).
            let key = input.get("product_key").and_then(|x| x.as_str()).unwrap_or("");
            let prod = match c::product(key) {
                Some(p) => p,
                None => return fail(StatusCode::BAD_REQUEST, "product_required", "Please choose a plan."),
            };
            if let Some(r) = rhythm_gate(&uid, &prod).await {
                return r;
            }
            let return_to = input.get("return_to").and_then(|x| x.as_str()).map(str::to_string);
            match open_checkout(&uid, &email, &prod, return_to.as_deref()).await {
                Ok(v) => crate::ok(v).into_response(),
                Err(r) => r,
            }
        }
        "billing.rhythm" => {
            // 22 Dec 2026 (SQL E256, row 11 P8 AW-BILL): the billing page's own dates for EVERY package (day N of M from the purchase day, paid until) and
            // the Business Max rhythm (which period is next, which is blocked, the alert, the plan ahead). Read only; the caller's own account only.
            let tz = c::zone_ok(input.get("tz").and_then(|x| x.as_str()).unwrap_or(""));
            match crate::sb_rpc("billing_rhythm_answer256", json!({ "_user": uid, "_tz": tz })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) && v.get("chain_ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
                Ok(_) => fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", "Data unavailable"),   // a broken chain shows no date at all
                Err(e) => receipt_db_fail(e),
            }
        }
        "billing.receipts" => {
            // 21 Dec 2026: the customer's own payment receipts (every package); E250 re-checks the owner, never a Polar id or an address in the answer
            match crate::sb_rpc("billing_paid_receipts_for250", json!({ "_user": uid })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(json!({ "receipts": v.get("receipts").cloned().unwrap_or(json!([])) })).into_response(),
                Ok(_) => fail(StatusCode::NOT_FOUND, "not_found", "We could not find this receipt in your account."),
                Err(e) => receipt_db_fail(e),
            }
        }
        "billing.receipt" => {
            let intent = input.get("intent").and_then(|x| x.as_str()).unwrap_or("").to_string();
            let seq = input.get("seq").and_then(|x| x.as_i64());
            if !c::intent_id_ok(&intent) || !c::receipt_line_ok(seq) {
                return fail(StatusCode::NOT_FOUND, "not_found", "We could not find this receipt in your account.");
            }
            let mut args = json!({ "_user": uid, "_intent": intent });
            if let Some(n) = seq {
                args["_seq"] = json!(n);
            }
            match crate::sb_rpc("billing_paid_receipt_for250", args).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => {
                    // the head body must be exactly the one the Polar engine signs; anything else is never handed to the browser
                    let h = v.get("head").cloned().unwrap_or(Value::Null);
                    let body = c::polar_head_body(h.get("tree_size").and_then(|x| x.as_i64()).unwrap_or(0), h.get("root").and_then(|x| x.as_str()).unwrap_or(""),
                                                  h.get("last512").and_then(|x| x.as_str()).unwrap_or(""));
                    if h.get("body").and_then(|x| x.as_str()) != Some(body.as_str()) || h.get("path").and_then(|x| x.as_str()) != Some(c::POLAR_HEAD_PATH) {
                        return fail(StatusCode::CONFLICT, "not_signed_yet", "This receipt is being signed. Please try again in a moment.");
                    }
                    crate::ok(v).into_response()
                }
                Ok(v) => {
                    let (s, code, msg) = c::receipt_refusal(v.get("error").and_then(|x| x.as_str()).unwrap_or(""));
                    fail(StatusCode::from_u16(s).unwrap_or(StatusCode::NOT_FOUND), code, msg)
                }
                Err(e) => receipt_db_fail(e),
            }
        }
        "billing.changePlan" => {
            // B5 (21 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0). His rule: the new package in FULL, no credit, the old
            // subscription closed by the engine's replace loop only after the new one is active. NO REFUND offered.
            let key = input.get("product_key").and_then(|x| x.as_str()).unwrap_or("");
            let target = match c::plan_product(key) {
                Some(p) => p,
                None if c::product(key).is_some() => return fail(StatusCode::BAD_REQUEST, "change_plan_plan_products_only", "Only a plan can be changed here."),
                None => return fail(StatusCode::BAD_REQUEST, "product_required", "Please choose a plan."),
            };
            if account_kind(&uid).await.as_deref() == Some("personal") {
                return fail(StatusCode::FORBIDDEN, "convert_to_business_first", "Convert your account to a Business workspace first, then pick this plan.");
            }
            if let Some(r) = rhythm_gate(&uid, &target).await {
                return r;
            }
            let q = format!("polar_subscriptions?select=polar_subscription_id,product_id&user_id=eq.{u}&status=eq.active&order=updated_at.desc&limit=20");
            let active: Vec<(String, String)> = match crate::sb_select(&q).await {
                Ok(Value::Array(a)) => a
                    .iter()
                    .map(|r| (
                        r.get("polar_subscription_id").and_then(|x| x.as_str()).unwrap_or("").to_string(),
                        r.get("product_id").and_then(|x| x.as_str()).unwrap_or("").to_string(),
                    ))
                    .collect(),
                // Unreadable = we cannot know the old plan: refuse (an extra checkout would bill twice).
                _ => return fail(StatusCode::INTERNAL_SERVER_ERROR, "checkout_unavailable", "Checkout is not available right now. Please try again later."),
            };
            let return_to = input.get("return_to").and_then(|x| x.as_str()).map(str::to_string);
            match c::change_step(&target, &active) {
                c::ChangeStep::Unchanged(sid) => crate::ok(json!({ "ok": true, "subscription_id": sid, "unchanged": true })).into_response(),
                // Stack = the other Business Max rhythm while one is running: an ordinary checkout, nothing is replaced, its months start after paid until (E256)
                c::ChangeStep::First | c::ChangeStep::Stack => match open_checkout(&uid, &email, &target, return_to.as_deref()).await {
                    Ok(v) => crate::ok(v).into_response(),
                    Err(r) => r,
                },
                c::ChangeStep::Replace(old_sub) => {
                    let v = match open_checkout(&uid, &email, &target, return_to.as_deref()).await {
                        Ok(v) => v,
                        Err(r) => return r,
                    };
                    let intent_id = v.get("intent_id").and_then(|x| x.as_str()).unwrap_or("").to_string();
                    let checkout_id = v.get("checkout_id").and_then(|x| x.as_str()).unwrap_or("").to_string();
                    // The "replaces" row is written BEFORE the URL is handed out: without it he would pay and keep the old plan too.
                    if record_replacement(&uid, &old_sub, &target, &intent_id, &checkout_id).await {
                        crate::ok(v).into_response()
                    } else {
                        fail(StatusCode::INTERNAL_SERVER_ERROR, "replacement_record_failed", "Your plan change could not be prepared. Please try again.")
                    }
                }
            }
        }
        _ => fail(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc"),
    }
}

// ---------------------------------------------------------------------------
// B3 + B5: one copy of "open a checkout for this product" (intent row first, then the signed engine call).
// ---------------------------------------------------------------------------
async fn open_checkout(uid: &str, email: &str, prod: &c::Product, return_to: Option<&str>) -> Result<Value, Resp> {
    // Two tries at most: an intent whose old checkout expired is abandoned by the engine (D2) and opened afresh once.
    for attempt in 0..2 {
        let opened = crate::sb_rpc("billing_intent_open", json!({
            "p_user": uid, "p_kind": prod.kind, "p_plan": prod.plan, "p_band": prod.band,
            "p_product_key": prod.key, "p_product_id": prod.product_id, "p_seats": 1,
            "p_amount": prod.amount_gbp, "p_currency": "GBP", "p_billing_cycle": prod.cycle,
        })).await;
        let intent_id = match opened {
            Ok(v) => v.as_str().map(str::to_string).or_else(|| v.as_array().and_then(|a| a.first()).and_then(|x| x.as_str()).map(str::to_string)).unwrap_or_default(),
            Err(e) if crate::signx_glue::closed_word(&e) => return Err(fail(StatusCode::FORBIDDEN, "not_available_in_this_country", "ANEXOMAIL is not available in this country yet. Nothing was charged.")),
            Err(e) if e.contains("price_book_mismatch") => return Err(fail(StatusCode::UNPROCESSABLE_ENTITY, "product_mismatch", "This plan cannot be bought right now. Please contact resolved@anexomail.com.")),
            Err(e) if e.contains("rhythm_blocked") => {
                let (st, code, msg) = c::rhythm_refusal(c::rhythm_next_in(&e));
                return Err(fail(StatusCode::from_u16(st).unwrap_or(StatusCode::CONFLICT), code, msg));
            }
            Err(_) => return Err(fail(StatusCode::INTERNAL_SERVER_ERROR, "checkout_unavailable", "Checkout is not available right now. Please try again later.")),
        };
        if !is_uuid(&intent_id) {
            return Err(fail(StatusCode::INTERNAL_SERVER_ERROR, "checkout_unavailable", "Checkout is not available right now. Please try again later."));
        }
        match engine_checkout(&intent_id, return_to, Some(email)).await {
            Ok(v) => return Ok(v),
            Err((_, "checkout_expired", _)) if attempt == 0 => continue,
            Err((st, code, msg)) => return Err(fail(StatusCode::from_u16(c::never_fallback(st)).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR), code, msg)),
        }
    }
    Err(fail(StatusCode::CONFLICT, "checkout_expired", "This checkout has expired. Please choose your plan again."))
}

/// MAX RHYTHM: asked before anything is opened. None = go on; Some = the refusal. Fail closed: no answer from the database = no checkout.
async fn rhythm_gate(uid: &str, prod: &c::Product) -> Option<Resp> {
    if !c::is_max_rhythm(prod) {
        return None;
    }
    match crate::sb_rpc("max_rhythm_check256", json!({ "_user": uid, "_cycle": prod.cycle })).await {
        Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => None,
        Ok(v) if v.get("error").and_then(|x| x.as_str()) == Some("rhythm_blocked") => {
            let (st, code, msg) = c::rhythm_refusal(v.get("next").and_then(|x| x.as_str()));
            Some(fail(StatusCode::from_u16(st).unwrap_or(StatusCode::CONFLICT), code, msg))
        }
        _ => Some(fail(StatusCode::INTERNAL_SERVER_ERROR, "checkout_unavailable", "Checkout is not available right now. Please try again later.")),
    }
}

/// The stored workspace kind (None = never stamped). Same read as wsx_glue::current_kind.
fn receipt_db_fail(e: String) -> Resp {
    if e.contains("PGRST202") || e.contains("Could not find the function") {
        return fail(StatusCode::SERVICE_UNAVAILABLE, "not_ready", "This part is not available yet. Please try again a little later.");
    }
    fail(StatusCode::INTERNAL_SERVER_ERROR, "db_error", "Data unavailable")
}

async fn account_kind(uid: &str) -> Option<String> {
    let p = first(&crate::sb_select(&format!("account_profiles?select=preferences&user_id=eq.{}&limit=1", enc(uid))).await)?;
    p.get("preferences")?.get("workspace_kind")?.as_str().map(|k| k.trim().to_ascii_lowercase()).filter(|k| !k.is_empty())
}

/// B5: "this checkout replaces subscription X" (public.polar_plan_replacements, E22). Exactly one pending row per old subscription
/// (unique index). The same checkout clicked twice keeps its row; another checkout's pending row is abandoned first.
/// true = the row for THIS checkout is there.
async fn record_replacement(uid: &str, old_sub: &str, target: &c::Product, intent_id: &str, checkout_id: &str) -> bool {
    if c::sub_id_ok(old_sub).is_none() || !is_uuid(intent_id) || c::checkout_id_ok(checkout_id).is_none() {
        return false;
    }
    let q = format!("polar_plan_replacements?select=id,checkout_id&old_subscription_id=eq.{}&state=eq.pending&limit=1", enc(old_sub));
    let pending_ours = |v: &Result<Value, String>| -> Option<bool> {
        let row = first(v)?;
        Some(row.get("checkout_id").and_then(|x| x.as_str()) == Some(checkout_id))
    };
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
    let existing = crate::sb_select(&q).await;
    if existing.is_err() {
        return false;
    }
    match pending_ours(&existing) {
        Some(true) => return true,
        Some(false) => {
            let id = first(&existing).and_then(|r| r.get("id").and_then(|x| x.as_str()).map(str::to_string)).unwrap_or_default();
            if !is_uuid(&id) {
                return false;
            }
            let patched = crate::sb_patch(
                &format!("polar_plan_replacements?id=eq.{}&state=eq.pending", enc(&id)),
                json!({ "state": "abandoned", "done_at": c::iso_utc(now), "last_error": "replaced_by_new_checkout" }),
            ).await;
            if patched.is_err() {
                return false;
            }
        }
        None => {}
    }
    let inserted = crate::sb_insert("polar_plan_replacements", json!({
        "user_id": uid, "old_subscription_id": old_sub, "target_product_id": target.product_id,
        "target_product_key": target.key, "intent_id": intent_id, "checkout_id": checkout_id,
    })).await;
    if inserted.is_ok() {
        return true;
    }
    // A second click at the same moment: the unique index refused us; fine only if the pending row is OUR checkout.
    pending_ours(&crate::sb_select(&q).await) == Some(true)
}

// ---------------------------------------------------------------------------
// B3 + B4: the one signed call to the Polar engine (same canonical text and key as b6 / pcp.rs).
// ---------------------------------------------------------------------------
static CTR: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(1);

pub(crate) fn is_uuid(s: &str) -> bool {
    let b = s.as_bytes();
    b.len() == 36 && b.iter().enumerate().all(|(i, ch)| if matches!(i, 8 | 13 | 18 | 23) { *ch == b'-' } else { ch.is_ascii_hexdigit() })
}

fn pcp_key() -> Vec<u8> {
    let path = std::env::var("PCP_KEY_FILE").unwrap_or_else(|_| "/etc/anexomail/pcp.key".into());
    if let Ok(s) = std::fs::read_to_string(&path) {
        let t = s.trim();
        if !t.is_empty() {
            return t.as_bytes().to_vec();
        }
    }
    crate::env_var("PCP_KEY").trim().as_bytes().to_vec()
}

fn engine_url() -> String {
    let u = crate::env_var("POLAR_ENGINE_URL");
    let u = if u.trim().is_empty() { "http://127.0.0.1:3400".to_string() } else { u };
    u.trim_end_matches('/').to_string()
}

const UNAVAILABLE: (u16, &str, &str) = (500, "checkout_unavailable", "Checkout is not available right now. Please try again later.");

/// One signed POST to our checkout engine: the pcp HMAC (who holds the shared key) AND the WIMSE proof (WHICH program calls). The mesh
/// proof (two signatures, SQL E286) is used when its keys are there; the older single-signature proof stays as the second way, so a key
/// fault can never stop a customer's checkout. None = no pcp key.
fn signed_engine_post(body: String) -> Option<reqwest::RequestBuilder> {
    use hmac::{Hmac, Mac};
    use sha2::{Digest, Sha256};
    let key = pcp_key();
    if key.len() < 32 {
        return None;
    }
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default();
    let ts = now.as_secs() as i64;
    let nonce = c::nonce(now.as_nanos(), CTR.fetch_add(1, std::sync::atomic::Ordering::Relaxed));
    let canon = c::canonical("POST", c::INTENT_PATH, ts, &nonce, &c::hex(&Sha256::digest(body.as_bytes())));
    let mut mac = Hmac::<Sha256>::new_from_slice(&key).ok()?;
    mac.update(canon.as_bytes());
    let sig = c::hex(&mac.finalize().into_bytes());
    let mut rq = crate::http()
        .post(format!("{}{}", engine_url(), c::INTENT_PATH))
        .header("content-type", "application/json")
        .header("x-pcp-ts", ts.to_string())
        .header("x-pcp-nonce", &nonce)
        .header("x-pcp-sig", sig);
    // WIMSE (22 Dec 2026, mesh since 28 Dec 2026): which program calls, proven by a Workload Identity Token + RFC 9421 signatures.
    if let Some(headers) = crate::wimse2_glue::checkout_headers(c::INTENT_PATH, body.as_bytes()) {
        for (name, value) in headers {
            rq = rq.header(name, value);
        }
    } else if let Some(wh) = crate::wimse_glue::headers(c::INTENT_PATH, body.as_bytes()) {
        rq = rq.header("workload-identity-token", wh.wit).header("content-digest", wh.digest)
            .header("signature-input", wh.input).header("signature", wh.signature);
    }
    Some(rq.body(body))
}

/// K11.3.D: the state of one checkout, read from OUR checkout engine (GET /api/v1/checkout/{id}, signed with the pcp HMAC over an empty body; the engine
/// itself asks the payment company). Only the closed state comes back to the page; the payment company's own answer never leaves this function.
pub(crate) async fn engine_checkout_status(id: &str) -> Result<&'static str, (u16, &'static str, &'static str)> {
    use hmac::{Hmac, Mac};
    use sha2::{Digest, Sha256};
    let Some(id) = c::checkout_id_ok(id) else { return Err((400, "checkout_id_required", "This checkout link is not complete.")) };
    let key = pcp_key();
    if key.len() < 32 { return Err(UNAVAILABLE); }
    let path = format!("/api/v1/checkout/{id}");
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default();
    let ts = now.as_secs() as i64;
    let nonce = c::nonce(now.as_nanos(), CTR.fetch_add(1, std::sync::atomic::Ordering::Relaxed));
    let canon = c::canonical("GET", &path, ts, &nonce, &c::hex(&Sha256::digest(b"")));
    let Ok(mut mac) = Hmac::<Sha256>::new_from_slice(&key) else { return Err(UNAVAILABLE) };
    mac.update(canon.as_bytes());
    let sig = c::hex(&mac.finalize().into_bytes());
    let sent = crate::http().get(format!("{}{}", engine_url(), path)).header("x-pcp-ts", ts.to_string()).header("x-pcp-nonce", &nonce).header("x-pcp-sig", sig)
        .timeout(std::time::Duration::from_secs(10)).send().await;
    let Ok(r) = sent else { return Err(UNAVAILABLE) };
    if !r.status().is_success() { return Err(UNAVAILABLE); }
    let v: Value = r.json().await.unwrap_or(Value::Null);
    Ok(crate::billpub_core::checkout_status(v.get("status").and_then(|x| x.as_str()).unwrap_or("")))
}

/// The probe body (the checkout engine answers it before reading any order, so the payment company is never called).
pub const WIMSE_PROBE: &str = "{\"wimse_probe\":true}";

/// One probe of the checkout road. Some("ok") = our two-signature proof verified there; Some(code) = refused or not yet proven that way;
/// None = nothing to say (no key, engine not reachable, or an engine that does not know the probe yet).
pub async fn checkout_probe() -> Option<String> {
    let resp = signed_engine_post(WIMSE_PROBE.to_string())?.timeout(std::time::Duration::from_secs(8)).send().await.ok()?;
    let status = resp.status().as_u16();
    let j: Value = resp.json().await.ok()?;
    if status == 200 && j.get("probe").is_some() {
        return Some(match j.get("way").and_then(|v| v.as_str()) { Some("mesh") => "ok".to_string(), _ => "wimse_unavailable".to_string() });
    }
    let code = j.get("error").and_then(|v| v.as_str()).unwrap_or("");
    if status == 401 && code.starts_with("wimse_") { Some(code.to_string()) } else { None }
}

/// Ask the Polar engine to open (or give back) Polar's checkout for ONE intent. Err = (status, code, plain words), never a fallback status.
pub(crate) async fn engine_checkout(intent_id: &str, return_to: Option<&str>, email: Option<&str>) -> Result<Value, (u16, &'static str, &'static str)> {
    let body = json!({ "intent_id": intent_id, "return_to": return_to, "email": email }).to_string();
    let Some(rq) = signed_engine_post(body) else { return Err(UNAVAILABLE) };
    let sent = rq
        .timeout(std::time::Duration::from_secs(45))
        .send()
        .await;
    let Ok(resp) = sent else { return Err(UNAVAILABLE) };
    let status = resp.status().as_u16();
    let j: Value = resp.json().await.unwrap_or(Value::Null);
    if status == 200 {
        let url = j.get("url").and_then(|v| v.as_str()).unwrap_or("");
        let cid = j.get("checkout_id").and_then(|v| v.as_str()).unwrap_or("");
        if !c::checkout_url_ok(url) || c::checkout_id_ok(cid).is_none() {
            return Err(UNAVAILABLE);
        }
        return Ok(json!({
            "intent_id": intent_id, "checkout_id": cid, "url": url,
            "reused": j.get("reused").and_then(|v| v.as_bool()).unwrap_or(false),
        }));
    }
    let code = j.get("error").and_then(|v| v.as_str()).unwrap_or("");
    Err(c::engine_refusal(code))
}
