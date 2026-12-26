// vaultwit_glue.rs — K11.1 LV-14 V14-8 (B-11), his 26 Dec 2026 05:36 word ("Witness b ka dastakhat ... SQL E282 aur witness program").
// The two witness doors of the key copy record. Only a witness of the E224 registry reaches them (the E225 witness login: name + token, the
// server keeps only the token's SHA-512), so they are "public" for the dispatcher but never open to a browser or a person.
//   attvault.witness.feed    -> SQL E282 attach_vault_witness_feed282: the newest checkpoint of the E281 record, the size this witness holds and the
//                               consistency proof from it (SHA-256 AND SHA-512).
//   attvault.witness.cosign  -> both signatures (Ed25519 AND ML-DSA-65, context COSIG_CTX) are checked HERE with the keys of the registry over the exact
//                               C2SP cosignature text, BEFORE SQL E282 attach_vault_cosign282 is called; the database then works the roots out again
//                               from the record itself, keeps the held size rule (409) and split-view evidence.
// Pure rules (texts, the witness decision): vaultwit_core.rs.

use crate::vaultwit_core as wc;
use axum::{
    http::{HeaderMap, StatusCode},
    response::IntoResponse,
};
use serde_json::{json, Value};

type Resp = axum::response::Response;

/// The rpc hook of the installer: nothing here for a signed-in person.
pub fn owns(_proc: &str) -> bool {
    false
}

pub async fn dispatch(_proc: &str, _token: &str, _input: &Value) -> Resp {
    crate::err(StatusCode::NOT_FOUND, "unknown_proc", "This door is not here.").into_response()
}

pub fn public_owns(proc: &str) -> bool {
    matches!(proc, "attvault.witness.feed" | "attvault.witness.cosign")
}

fn st(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}

fn status_of(code: i64) -> StatusCode {
    StatusCode::from_u16(code as u16).ok().filter(|s| [200, 400, 403, 404, 409, 422].contains(&s.as_u16())).unwrap_or(StatusCode::INTERNAL_SERVER_ERROR)
}

pub async fn public(proc: &str, input: &Value, headers: &HeaderMap) -> Resp {
    match proc {
        "attvault.witness.feed" => {
            let (name, _) = match crate::orghead_glue::witness_login(headers).await {
                Ok(x) => x,
                Err(r) => return r,
            };
            match crate::sb_rpc("attach_vault_witness_feed282", json!({ "p_witness": name })).await {
                Ok(v) if v.get("ok").and_then(|x| x.as_bool()) == Some(true) => crate::ok(v).into_response(),
                Ok(v) => crate::err(StatusCode::NOT_FOUND, &st(&v, "reason"), "nothing to cosign").into_response(),
                Err(_) => crate::err(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again").into_response(),
            }
        }
        "attvault.witness.cosign" => {
            let (name, _) = match crate::orghead_glue::witness_login(headers).await {
                Ok(x) => x,
                Err(r) => return r,
            };
            let (old, size, ts) = (input.get("old").and_then(|x| x.as_u64()), input.get("size").and_then(|x| x.as_u64()), input.get("time").and_then(|x| x.as_i64()));
            let (Some(old), Some(size), Some(ts)) = (old, size, ts) else {
                return crate::err(StatusCode::BAD_REQUEST, "bad_input", "old, size and time are needed").into_response();
            };
            let (root, ed, pq) = (st(input, "root"), st(input, "ed_sig"), st(input, "pq_sig"));
            if size == 0 || old > size || !wc::hex_ok(&root, 64) {
                return crate::err(StatusCode::BAD_REQUEST, "bad_input", "a value has the wrong shape").into_response();
            }
            if !wc::hex_ok(&ed, wc::ED_SIG_HEX) || !wc::hex_ok(&pq, wc::PQ_SIG_HEX) {
                return crate::err(StatusCode::FORBIDDEN, "bad_signature_shape", "a signature has the wrong size").into_response();
            }
            let Some(msg) = wc::cosig_text(size, &root, ts) else {
                return crate::err(StatusCode::BAD_REQUEST, "bad_input", "the time has the wrong shape").into_response();
            };
            let keys = match crate::sb_rpc("org_witness_keys225", json!({ "p_witness": name })).await {
                Ok(k) if k.is_object() => k,
                Ok(_) => return crate::err(StatusCode::NOT_FOUND, "unknown_witness", "unknown witness").into_response(),
                Err(_) => return crate::err(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again").into_response(),
            };
            if keys.get("retired").and_then(|x| x.as_bool()) == Some(true) {
                return crate::err(StatusCode::FORBIDDEN, "retired_witness", "this witness is retired").into_response();
            }
            // both signatures must verify with the registered keys over the exact text (domain separated); one alone is never enough
            if !crate::orghead_sig::verify_pair(&st(&keys, "ed_pub"), &st(&keys, "pq_pub"), &msg, &ed, &pq, wc::COSIG_CTX) {
                return crate::err(StatusCode::FORBIDDEN, "bad_signature", "the cosignature does not verify with the registered keys").into_response();
            }
            match crate::sb_rpc("attach_vault_cosign282", json!({ "p_witness": name, "p_old": old, "p_size": size, "p_root256": root, "p_ts": ts,
                                                                  "p_sig_ed": ed, "p_sig_pq": pq, "p_key_fp": st(&keys, "key_fp") })).await {
                Ok(v) => {
                    let code = v.get("status").and_then(|x| x.as_i64()).unwrap_or(500);
                    (status_of(code), axum::Json(v)).into_response()
                }
                Err(_) => crate::err(StatusCode::SERVICE_UNAVAILABLE, "unavailable", "try again").into_response(),
            }
        }
        _ => crate::err(StatusCode::NOT_FOUND, "not_found", "unknown procedure").into_response(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_two_witness_doors_are_here() {
        assert!(public_owns("attvault.witness.feed") && public_owns("attvault.witness.cosign"));
        for p in ["attvault.witness", "attvault.witness.feed2", "org.witness.feed", "wkd.witness.cosign", ""] {
            assert!(!public_owns(p), "{p}");
        }
        assert!(!owns("attvault.witness.feed"));
    }

    #[test]
    fn the_status_of_the_database_answer_is_kept_closed() {
        assert_eq!(status_of(409), StatusCode::CONFLICT);
        assert_eq!(status_of(200), StatusCode::OK);
        assert_eq!(status_of(302), StatusCode::INTERNAL_SERVER_ERROR);
        assert_eq!(status_of(-1), StatusCode::INTERNAL_SERVER_ERROR);
    }
}
