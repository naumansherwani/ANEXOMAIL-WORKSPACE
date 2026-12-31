// ============================================================================
// billpub_glue — B4 (20 Dec 2026, row 10 P7 AW-MIGRATE, Basic Bun 0): checkout for a VISITOR, Rust PRIMARY.
//   billing.guestIntent   PUBLIC {product_key, email?, return_to?} -> {intent_id, guest_token, checkout_id, url, reused}
//   billing.checkoutStatus PUBLIC {checkout_id} -> {status} (K11.3.D: open | expired | confirmed | succeeded | failed | unknown)
// The guest intent row FIRST (billing_guest_intent_open: price book in SQL, random token, 2 hour life), then the Polar engine
// opens Polar's checkout FOR that intent (billx_glue::engine_checkout, signed). After sign-in billing.claimGuest joins it to
// the account. A brake per network address and for the whole site (the Bun route had none). Bun route untouched (NO TOUCH).
// ============================================================================
use crate::billpub_core as c;
use crate::billx_core as bx;
use axum::{http::{HeaderMap, StatusCode}, response::IntoResponse};
use serde_json::{json, Value};
use std::sync::{Mutex, OnceLock};

type Resp = axum::response::Response;
static BRAKE: OnceLock<Mutex<c::Brake>> = OnceLock::new();
static STATUS_BRAKE: OnceLock<Mutex<c::StatusBrake>> = OnceLock::new();

pub fn public_owns(proc: &str) -> bool {
    c::owns_name(proc)
}

/// No signed-in procedure lives here.
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", "unknown proc").into_response()
}

fn fail(st: u16, code: &str, msg: &str) -> Resp {
    crate::err(StatusCode::from_u16(st).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR), code, msg).into_response()
}

fn now_ms() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_millis() as u64).unwrap_or(0)
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    if proc == "billing.checkoutStatus" {
        // K11.3.D: the page after payment asks the state of its checkout (a visitor has no sign-in yet). Its own brake; a closed list of states.
        let addr = crate::signx_core::net_key(&c::client_addr(headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or("")));
        let refused = STATUS_BRAKE.get_or_init(|| Mutex::new(c::StatusBrake::default())).lock().map(|mut b| b.refused(&addr, now_ms())).unwrap_or(true);
        if refused {
            return fail(429, "too_many_requests", "Please wait a moment and try again.");
        }
        return match crate::billx_glue::engine_checkout_status(input.get("checkout_id").and_then(|x| x.as_str()).unwrap_or("")).await {
            Ok(st) => crate::ok(json!({ "status": st })).into_response(),
            Err((st, code, msg)) => fail(st, code, msg),
        };
    }
    if proc != "billing.guestIntent" {
        return fail(404, "unknown_proc", "unknown proc");
    }
    let key = input.get("product_key").and_then(|x| x.as_str()).unwrap_or("");
    let Some(prod) = bx::product(key) else {
        return fail(400, "product_required", "Please choose a plan.");
    };
    // His 22 Dec 2026 05:12 word: a visitor's Business Max checkout goes straight to Polar like every other package (no signup page first).
    // A visitor has no history; when the paid intent is claimed by an account, the switch-on (E256 max_rhythm_apply256) still refuses a broken alternation.
    let addr = crate::signx_core::net_key(&c::client_addr(headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()).unwrap_or("")));
    let refused = BRAKE.get_or_init(|| Mutex::new(c::Brake::default())).lock().map(|mut b| b.refused(&addr, now_ms())).unwrap_or(true);
    if refused {
        return fail(429, "too_many_checkouts", "Too many checkouts were opened. Please wait a few minutes and try again.");
    }
    let word = |n: &str| input.get(n).and_then(|x| x.as_str()).unwrap_or("");
    if let Some(b) = crate::signx_core::closed_visitor(word("country"), word("zone"), word("email")) {
        crate::signx_glue::closed_note("checkout", b);
        return fail(403, "not_available_in_this_country", "ANEXOMAIL is not available in this country yet. Nothing was charged.");
    }
    let email = input.get("email").and_then(|x| x.as_str()).map(str::trim).filter(|e| e.contains('@') && e.len() <= 254).map(str::to_string);
    let return_to = input.get("return_to").and_then(|x| x.as_str()).map(str::to_string);
    let opened = crate::sb_rpc("billing_guest_intent_open", json!({
        "p_kind": prod.kind, "p_plan": prod.plan, "p_band": prod.band,
        "p_product_key": prod.key, "p_product_id": prod.product_id, "p_seats": 1,
        "p_amount": prod.amount_gbp, "p_currency": "GBP", "p_email": email,
    })).await;
    let row = match opened {
        Ok(v) => if v.is_array() { v.as_array().and_then(|a| a.first()).cloned().unwrap_or(Value::Null) } else { v },
        Err(e) if crate::signx_glue::closed_word(&e) => return fail(403, "not_available_in_this_country", "ANEXOMAIL is not available in this country yet. Nothing was charged."),
        Err(e) if e.contains("price_book_mismatch") => return fail(422, "product_mismatch", "This plan cannot be bought right now. Please contact resolved@anexomail.com."),
        Err(_) => return fail(500, "checkout_unavailable", "Checkout is not available right now. Please try again later."),
    };
    let intent_id = row.get("intent_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
    let guest_token = row.get("guest_token").and_then(|v| v.as_str()).unwrap_or("").to_string();
    if !crate::billx_glue::is_uuid(&intent_id) || bx::guest_token_ok(&guest_token).is_none() {
        return fail(500, "checkout_unavailable", "Checkout is not available right now. Please try again later.");
    }
    match crate::billx_glue::engine_checkout(&intent_id, return_to.as_deref(), email.as_deref()).await {
        Ok(mut v) => {
            v["guest_token"] = json!(guest_token);
            crate::ok(v).into_response()
        }
        Err((st, code, msg)) => fail(bx::never_fallback(st), code, msg),
    }
}
