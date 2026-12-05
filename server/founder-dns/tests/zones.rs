//! BL-R3A0-MIGRATE MIG-16 / MIG-17: many zones from a zone folder. Real DNS packets in, real packets out.
use founder_dns::{auth, zone::*};
use hickory_proto::op::{Message, MessageType, OpCode, Query, ResponseCode};
use hickory_proto::rr::{Name, RData, RecordType};
use std::{net::{IpAddr, Ipv4Addr}, str::FromStr};

const SEC: [u8; 32] = [9u8; 32];
const F: &str = "founderworkspace.anexomail.com.";
const H: &str = "commandcenteros.anexomail.com.";
const HUB_FILE: &str = "# the Hub name: a name and addresses, nothing else\nZONE=commandcenteros.anexomail.com.\nNS=ns1.anexomail.com.,ns2.anexomail.com.\nHOSTMASTER=hostmaster.anexomail.com.\nSERIAL=2026120501\nV4=62.238.98.98\nV6=2a01:4f9:c014:5df6::1\nALPN=h3\nCAA=letsencrypt.org\nCAA_NOWILD=yes\nTTL=300\n";

fn primary() -> Zone {
    Zone::build(ZoneConfig { origin: F.into(), ns: vec!["ns1.anexomail.com.".into(), "ns2.anexomail.com.".into()], hostmaster: "hostmaster.anexomail.com.".into(), serial: 2026111301,
        v4: vec!["62.238.98.98".parse().unwrap()], v6: vec![], alpn: vec!["h3".into()], caa_issuers: vec![], ttl: 300 }).unwrap()
}
fn hub() -> Zone { let (c, o) = ZoneConfig::from_text(HUB_FILE).unwrap(); Zone::build_opts(c, o).unwrap() }
fn ask(extra: &[Zone], name: &str, t: RecordType) -> Message {
    let mut m = Message::new(); m.set_id(7); m.set_message_type(MessageType::Query); m.set_op_code(OpCode::Query); m.add_query(Query::query(Name::from_str(name).unwrap(), t));
    let o = auth::respond_multi(&primary(), extra, &m.to_vec().unwrap(), IpAddr::V4(Ipv4Addr::new(192, 0, 2, 1)), true, &SEC).unwrap(); Message::from_vec(&o.bytes).unwrap()
}

#[test] fn mig17_hub_zone_serves_https_h3_a_aaaa_soa_ns_caa() {
    let e = [hub()];
    let r = ask(&e, H, RecordType::HTTPS); assert_eq!(r.response_code(), ResponseCode::NoError); assert!(r.authoritative()); assert!(!r.recursion_available());
    let RData::HTTPS(h) = r.answers()[0].data() else { panic!("not HTTPS") }; assert_eq!(h.0.svc_priority(), 1); assert!(h.0.target_name().is_root());
    let s = format!("{}", h.0); assert!(s.contains("h3") && !s.contains("h2"), "{s}");
    assert_eq!(ask(&e, H, RecordType::A).answers().len(), 1); assert_eq!(ask(&e, H, RecordType::AAAA).answers().len(), 1);
    assert_eq!(ask(&e, H, RecordType::NS).answers().len(), 2); assert_eq!(ask(&e, H, RecordType::SOA).answers().len(), 1);
    let caa = ask(&e, H, RecordType::CAA); assert_eq!(caa.answers().len(), 2, "issue + issuewild");
    let txt: String = caa.answers().iter().map(|a| format!("{} | ", a.data())).collect(); assert!(txt.contains("letsencrypt.org") && txt.contains("issuewild"), "{txt}");
    // the SOA of an answer under the Hub zone is the HUB zone's own SOA, never the founder zone's
    let nx = ask(&e, "nope.commandcenteros.anexomail.com.", RecordType::A); assert_eq!(nx.response_code(), ResponseCode::NXDomain);
    assert_eq!(nx.name_servers()[0].name().to_ascii().to_lowercase(), H);
}
#[test] fn mig16_the_old_zone_answers_exactly_as_before_with_and_without_the_folder() {
    for e in [vec![], vec![hub()]] {
        let r = ask(&e, F, RecordType::HTTPS); assert_eq!(r.response_code(), ResponseCode::NoError); assert_eq!(r.answers().len(), 1);
        assert_eq!(ask(&e, F, RecordType::A).answers().len(), 1); assert_eq!(ask(&e, F, RecordType::CAA).answers().len(), 0);
    }
}
#[test] fn mig16_without_the_folder_the_hub_name_is_refused_and_other_names_always_are() {
    assert_eq!(ask(&[], H, RecordType::A).response_code(), ResponseCode::Refused);
    let e = [hub()];
    for n in ["anexomail.com.", "admindesk.anexomail.com.", "example.com.", "."] { let r = ask(&e, n, RecordType::A); assert_eq!(r.response_code(), ResponseCode::Refused, "{n}"); assert!(!r.authoritative() && r.answers().is_empty()); }
}
#[test] fn mig16_a_bad_zone_file_is_refused() {
    let bad = |from: &str, to: &str| ZoneConfig::from_text(&HUB_FILE.replace(from, to)).is_err();
    assert!(bad("ALPN=h3", "ALPN=h3,h2"), "h2 may never be advertised");
    assert!(bad("ALPN=h3", "ALPN=http/1.1"));
    assert!(bad("ZONE=commandcenteros.anexomail.com.", "ZONE=anexomail.com."), "never a whole registered domain");
    assert!(bad("ZONE=commandcenteros.anexomail.com.", "ZONE=commandcenteros.anexomail.com"), "trailing dot");
    assert!(bad("ZONE=commandcenteros.anexomail.com.", "ZONE=CommandCenterOS.anexomail.com."));
    assert!(bad("V4=62.238.98.98", "V4=127.0.0.1")); assert!(bad("V4=62.238.98.98", "V4=0.0.0.0")); assert!(bad("V4=62.238.98.98", "V4="));
    assert!(bad("TTL=300", "TTL=5")); assert!(bad("SERIAL=2026120501", "SERIAL=0")); assert!(bad("CAA_NOWILD=yes", "CAA_NOWILD=maybe"));
    assert!(bad("TTL=300\n", "TTL=300\nTTL=600\n"), "a key twice");
    assert!(bad("TTL=300\n", "TTL=300\nDOOR=/desk/v1\n"), "unknown key: a zone file holds a name and addresses only");
    assert!(bad("TTL=300\n", "TTL=300\njunk\n"));
    assert!(ZoneConfig::from_text(HUB_FILE).is_ok());
}
#[test] fn mig16_overlapping_or_equal_zones_are_refused() {
    assert!(check_set(&primary(), &[hub()]).is_ok());
    assert!(check_set(&primary(), &[hub(), hub()]).is_err(), "the same zone twice");
    let (c, o) = ZoneConfig::from_text(&HUB_FILE.replace("ZONE=commandcenteros.anexomail.com.", "ZONE=x.founderworkspace.anexomail.com.")).unwrap();
    assert!(check_set(&primary(), &[Zone::build_opts(c, o).unwrap()]).is_err(), "a zone inside another zone");
}
#[test] fn mig16_zone_folder_rules() {
    let d = std::env::temp_dir().join(format!("fdns-zones-{}", std::process::id())); let _ = std::fs::remove_dir_all(&d); std::fs::create_dir_all(&d).unwrap();
    assert_eq!(load_dir(&d).unwrap().len(), 0, "an empty folder = no extra zone");
    std::fs::write(d.join("commandcenteros.anexomail.com.zone"), HUB_FILE).unwrap(); std::fs::write(d.join(".keep"), "").unwrap();
    let z = load_dir(&d).unwrap(); assert_eq!(z.len(), 1); assert_eq!(z[0].cfg.origin, H);
    std::fs::write(d.join("wrongname.zone"), HUB_FILE).unwrap(); assert!(load_dir(&d).is_err(), "the file name must be the zone it declares"); std::fs::remove_file(d.join("wrongname.zone")).unwrap();
    std::fs::write(d.join("notes.txt"), "x").unwrap(); assert!(load_dir(&d).is_err(), "no other file"); std::fs::remove_file(d.join("notes.txt")).unwrap();
    std::fs::write(d.join("big.anexomail.com.zone"), "#".repeat(5000)).unwrap(); assert!(load_dir(&d).is_err(), "too large"); std::fs::remove_file(d.join("big.anexomail.com.zone")).unwrap();
    std::fs::create_dir(d.join("sub.anexomail.com.zone")).unwrap(); assert!(load_dir(&d).is_err(), "no folder"); std::fs::remove_dir(d.join("sub.anexomail.com.zone")).unwrap();
    assert!(load_dir(&d.join("missing")).is_err(), "a missing folder stops the start");
    assert_eq!(load_dir(&d).unwrap().len(), 1); let _ = std::fs::remove_dir_all(&d);
}
#[test] fn mig20_isolation_a_zone_file_has_no_place_for_code_keys_tables_or_doors() {
    assert_eq!(ZONE_KEYS, ["ZONE", "NS", "HOSTMASTER", "SERIAL", "V4", "V6", "ALPN", "CAA", "CAA_NOWILD", "TTL"]);
    let src = [include_str!("../src/zone.rs"), include_str!("../src/auth.rs"), include_str!("../src/net.rs"), include_str!("../src/main.rs")].concat();
    for w in ["fadm_", "/desk/v1", "anexo.desk.session", "desk_app", "postgres", "DATABASE_URL"] { assert!(!src.contains(w), "the DNS program must not know {w}"); }
}
