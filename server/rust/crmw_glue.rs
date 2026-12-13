// ============================================================================
// crmw_glue.rs — wave B3 (13 Dec 2026): the nine CRM doors of the Lovable crm.ts, Rust PRIMARY, every one a thin call of ONE SQL door of E236
// (the company filter, the four-eyes rule and the ledger live in the database, so no code path can skip them).
//   crm.evidence      -> crm_evidence_list236       crm.activities   -> crm_activities_list236 {deal_id?}
//   crm.shared        -> crm_shared_list236 {kind?} crm.assignShared -> crm_shared_assign236 {id|item_id, assignee|assigned_to}
//   crm.mentions      -> crm_mentions_list236       crm.approvals    -> crm_approvals_list236 (each row says can_decide for the caller)
//   crm.decideApproval-> crm_approval_decide236 {id|approval_id, decision}
//   crm.audit         -> crm_audit_list236          crm.permissions  -> crm_permissions_list236
// crm. is a signed area: WebTransport first, signed HTTP/3 fallback, four proofs. No founder branch (his D2). Pure rules: crmw_core.rs.
// ============================================================================

use crate::crmw_core as c;
use axum::{http::StatusCode, response::IntoResponse};
use serde_json::{json, Value};

type Resp = axum::response::Response;

pub fn owns(proc: &str) -> bool {
    c::owns_name(proc)
}

fn fail(s: StatusCode, code: &str, msg: &str) -> Resp {
    crate::err(s, code, msg).into_response()
}

fn refused(v: &Value) -> Resp {
    let code = v.get("error").and_then(|e| e.as_str()).unwrap_or("refused").to_string();
    fail(StatusCode::from_u16(c::door_status(&code)).unwrap_or(StatusCode::UNPROCESSABLE_ENTITY), &code, c::door_words(&code))
}

/// An error stays an error (finding C7): the person sees "could not be done", never an empty list that looks like no data.
fn door_fail(func: &str, e: &str) -> Resp {
    eprintln!("[crmw] door {func} failed: {}", e.chars().take(300).collect::<String>());
    fail(StatusCode::INTERNAL_SERVER_ERROR, "crm_failed", "This could not be loaded right now. Please try again.")
}

async fn door(func: &str, body: Value) -> Resp {
    match crate::sb_rpc(func, body).await {
        Ok(v) if v.get("ok").and_then(|b| b.as_bool()) == Some(false) => refused(&v),
        Ok(mut v) => {
            if let Some(m) = v.as_object_mut() {
                if !matches!(func, "crm_shared_assign236" | "crm_approval_decide236") {
                    m.remove("ok");
                }
            }
            crate::ok(v).into_response()
        }
        Err(e) => door_fail(func, &e),
    }
}

fn text<'a>(input: &'a Value, k: &str) -> Option<&'a str> {
    input.get(k).and_then(|x| x.as_str())
}

pub async fn dispatch(proc: &str, token: &str, input: &Value) -> Resp {
    let (uid, _email) = match crate::auth_user(token).await {
        Some(v) => v,
        None => return fail(StatusCode::UNAUTHORIZED, "unauthorized", "unauthorized"),
    };
    match proc {
        "crm.evidence" => door("crm_evidence_list236", json!({ "p_user": uid })).await,
        "crm.activities" => {
            let deal = c::first_text(&[text(input, "deal_id")]);
            if !deal.is_empty() && !c::uuid_ok(deal) {
                return fail(StatusCode::BAD_REQUEST, "bad_request", "This deal does not exist.");
            }
            door("crm_activities_list236", json!({ "p_user": uid, "p_deal": if deal.is_empty() { Value::Null } else { json!(deal) } })).await
        }
        "crm.shared" => {
            let kind = c::first_text(&[text(input, "kind")]);
            door("crm_shared_list236", json!({ "p_user": uid, "p_kind": if kind.is_empty() { Value::Null } else { json!(kind) } })).await
        }
        "crm.assignShared" => {
            let id = c::first_text(&[text(input, "id"), text(input, "item_id")]);
            let who = c::first_text(&[text(input, "assignee"), text(input, "assigned_to")]);
            if !c::uuid_ok(id) || who.is_empty() || who.len() > 320 {
                return fail(StatusCode::BAD_REQUEST, "item_id_and_assignee_required", c::door_words("item_id_and_assignee_required"));
            }
            door("crm_shared_assign236", json!({ "p_user": uid, "p_item": id, "p_assignee": who, "p_ip": Value::Null })).await
        }
        "crm.mentions" => door("crm_mentions_list236", json!({ "p_user": uid })).await,
        "crm.approvals" => door("crm_approvals_list236", json!({ "p_user": uid })).await,
        "crm.decideApproval" => {
            let id = c::first_text(&[text(input, "id"), text(input, "approval_id")]);
            let d = c::first_text(&[text(input, "decision")]);
            if !c::uuid_ok(id) || !c::decision_ok(d) {
                return fail(StatusCode::BAD_REQUEST, "approval_id_and_decision_required", c::door_words("approval_id_and_decision_required"));
            }
            door("crm_approval_decide236", json!({ "p_user": uid, "p_id": id, "p_decision": d, "p_ip": Value::Null })).await
        }
        "crm.audit" => door("crm_audit_list236", json!({ "p_user": uid })).await,
        "crm.permissions" => door("crm_permissions_list236", json!({ "p_user": uid })).await,
        _ => fail(StatusCode::NOT_FOUND, "not_found", "not found"),
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn no_founder_branch_in_an_awam_door() {
        let src = include_str!("crmw_glue.rs");
        let body = &src[..src.find("#[cfg(test)]").unwrap()];
        assert!(!body.contains("founder_accounts") && !body.contains("is_founder"));
        assert!(body.contains("crm_approval_decide236") && body.contains("crm_activities_list236"));
    }
}
