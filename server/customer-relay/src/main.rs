// ANEXOMAIL customer relay (B13 Z4c-4). THIS STEP: the pure core only (relay_core.rs, tested). The glue (session check, credential lookup, assertion verify, HTTP/3 client, installer) is the next step; until it exists nothing listens and the customer screen says Not available yet.
mod relay_core;
// TEST ONLY: the REAL Control Plane verifier files are compiled in (read-only path includes, never copied) so a test proves that an envelope built here is accepted, once, by the exact code that guards the door.
#[cfg(test)] #[path = "../../../control-plane/src/verify.rs"] #[allow(dead_code)] mod verify;
#[cfg(test)] #[path = "../../../control-plane/src/consent.rs"] #[allow(dead_code)] mod consent;
#[cfg(test)] #[path = "../../../control-plane/src/census.rs"] #[allow(dead_code)] mod census;
#[cfg(test)] #[path = "../../../control-plane/src/customer.rs"] #[allow(dead_code)] mod customer;
fn main() { eprintln!("customer relay: glue not written yet (Z4c-4 step 2); the pure core is tested with cargo test"); std::process::exit(3); }
