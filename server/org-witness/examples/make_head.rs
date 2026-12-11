// make_head — TEST HELPER of ORG-S2 (never installed on a server): signs a company head with the head-signer code (the same shared files the engine uses) so the end-to-end test
// (server/org-witness/e2e/e2e.py) can publish a REAL head with REAL signatures into a scratch database.
//   make_head <key folder>                         prints the public keys and the key id (the keys are made in the folder if they do not exist)
//   make_head <key folder> <org> <size> <root> <last>   prints the head signatures (hex)
#![allow(dead_code)]
#[path = "../../rust/merkle_core.rs"]
mod merkle_core;
#[path = "../../rust/orghead_core.rs"]
mod orghead_core;
#[path = "../../rust/orghead_journal.rs"]
mod orghead_journal;
#[path = "../../rust/orghead_sig.rs"]
mod orghead_sig;

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let keys = orghead_sig::load_keys_from(std::path::Path::new(&a[1])).expect("keys");
    let (ed_pub, pq_pub) = (orghead_core::hex_encode(&keys.ed_pub), orghead_core::hex_encode(&keys.pq_pub));
    if a.len() == 2 {
        println!("{{\"kid\":\"{}\",\"ed_pub\":\"{}\",\"pq_pub\":\"{}\"}}", keys.kid, ed_pub, pq_pub);
        return;
    }
    let size: u64 = a[3].parse().expect("size");
    let msg = orghead_core::head_message(&a[2], size, &a[4], &a[5], &keys.kid).expect("head text");
    let (es, ps) = orghead_sig::sign_pair(&keys, &msg, orghead_core::HEAD_CTX).expect("sign");
    println!("{{\"kid\":\"{}\",\"ed_sig\":\"{}\",\"pq_sig\":\"{}\"}}", keys.kid, es, ps);
}
