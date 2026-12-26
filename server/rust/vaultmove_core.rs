// vaultmove_core.rs — K11.1 LV-14 V14-11, V14-16, V14-17 (his 26 Dec 2026 06:29 word: "V14-11, V14-16 AND V14-17 YEH TEENO ONE GO MAIN GREEN HOGA").
// Pure rules (std only) of the engine half that talks to the database DIRECTLY and moves the stored files:
//   * the signature table of every database door the key copy engine uses (SQL E281, E282, E283), so a direct PostgreSQL call is built with the exact
//     parameter names and types; a door that is not in the table is never called over the direct road;
//   * the size facts of this server and of a backup storage (V14-16): memory from /proc/meminfo, sizes from `df -B1`, the mount source of a mount point;
//   * the copy rules of a new backup storage (V14-17): a stored path is relative and never climbs out of the store.
// The glue (attvault_pg.rs and attvault_glue.rs) does the work; nothing here touches the network, the disk or the database.

/// (door, [(parameter, PostgreSQL type)]) for every door the key copy engine calls; the names are the SQL parameter names (named notation)
pub const DOORS: &[(&str, &[(&str, &str)])] = &[
    ("attach_vault_state281", &[]),
    ("attach_vault_clocks281", &[]),
    ("attach_vault_enroll281", &[("p_secret_hex", "text"), ("p_reason", "text")]),
    ("attach_vault_challenge_new281", &[("p_machine", "uuid"), ("p_purpose", "text")]),
    ("attach_vault_put281", &[("p_machine", "uuid"), ("p_nonce", "text"), ("p_proof", "text"), ("p_version", "integer"), ("p_key_id", "text"),
                              ("p_box_bytes", "integer"), ("p_box_sha256", "text"), ("p_box_sha512", "text"), ("p_salt_hex", "text"),
                              ("p_commit512", "text"), ("p_lock_hex", "text")]),
    ("attach_vault_proven281", &[("p_machine", "uuid"), ("p_nonce", "text"), ("p_proof", "text"), ("p_version", "integer"), ("p_box_sha256", "text"),
                                 ("p_box_sha512", "text"), ("p_key_id", "text")]),
    ("attach_vault_read281", &[("p_machine", "uuid"), ("p_nonce", "text"), ("p_proof", "text"), ("p_purpose", "text")]),
    ("attach_vault_check281", &[("p_machine", "uuid"), ("p_nonce", "text"), ("p_proof", "text"), ("p_server_key_id", "text"), ("p_box_sha256", "text"),
                                ("p_box_sha512", "text")]),
    ("attach_vault_test_done281", &[("p_machine", "uuid"), ("p_version", "integer"), ("p_opened", "boolean"), ("p_key_id", "text")]),
    ("attach_vault_mail_due282", &[("p_limit", "integer")]),
    ("attach_vault_mail_done282", &[("p_id", "bigint"), ("p_sent_to", "integer"), ("p_msg256", "text"), ("p_msg512", "text"), ("p_why", "text")]),
    ("attach_vault_direct_hello283", &[]),
    ("attach_vault_direct_state283", &[]),
    ("attach_vault_size_report283", &[("p_place", "text"), ("p_identity256", "text"), ("p_cores", "integer"), ("p_memory_gb", "integer"),
                                      ("p_disk_gb", "integer"), ("p_used_gb", "integer"), ("p_fs_gb", "integer")]),
    ("attach_vault_move_list283", &[("p_to256", "text"), ("p_after_org", "uuid"), ("p_after_sha", "text"), ("p_limit", "integer")]),
    ("attach_vault_move_put283", &[("p_to256", "text"), ("p_rows", "jsonb")]),
    ("attach_vault_move_close283", &[("p_to256", "text")]),
];

/// the three doors that carry the lock key or the machine secret (SQL E283 attach_vault_lock_doors283)
#[allow(dead_code)]
pub const LOCK_DOORS: &[&str] = &["attach_vault_enroll281", "attach_vault_put281", "attach_vault_read281"];

fn type_ok(t: &str) -> bool {
    matches!(t, "text" | "uuid" | "integer" | "bigint" | "boolean" | "jsonb")
}

/// The SQL of one door call in named notation, every value sent as text and cast on the server (so one parameter type is enough), the answer as text.
/// `present` = which parameters the caller gives (a missing one takes the SQL default). None = not a known door.
pub fn door_sql(door: &str, present: &[&str]) -> Option<(String, Vec<&'static str>)> {
    let (_, params) = DOORS.iter().find(|(d, _)| *d == door)?;
    let mut parts = Vec::new();
    let mut order = Vec::new();
    for (name, ty) in params.iter() {
        if !type_ok(ty) {
            return None;
        }
        if present.contains(name) {
            order.push(*name);
            parts.push(format!("{name} => ${}::text::{ty}", order.len()));
        }
    }
    if present.iter().any(|p| !params.iter().any(|(n, _)| n == p)) {
        return None; // an unknown parameter is never sent
    }
    Some((format!("select public.{door}({})::text", parts.join(", ")), order))
}

/// GiB rounded UP (a 3.8 GiB machine is a 4 GB machine for the rule; never 0)
pub fn gb_ceil(bytes: u64) -> i64 {
    let g = 1u64 << 30;
    (bytes.div_ceil(g)).max(1) as i64
}

/// GiB rounded DOWN for the used space (used is never reported larger than it is)
pub fn gb_floor(bytes: u64) -> i64 {
    (bytes >> 30) as i64
}

/// MemTotal of /proc/meminfo in bytes
pub fn meminfo_total(text: &str) -> Option<u64> {
    let line = text.lines().find(|l| l.starts_with("MemTotal:"))?;
    let mut it = line.split_whitespace();
    it.next();
    let n: u64 = it.next()?.parse().ok()?;
    (it.next()? == "kB").then_some(n * 1024)
}

/// the last line of `df -B1 --output=size,used <path>`: (size bytes, used bytes)
pub fn df_sizes(text: &str) -> Option<(u64, u64)> {
    let line = text.lines().rev().find(|l| !l.trim().is_empty())?;
    let mut it = line.split_whitespace();
    let size: u64 = it.next()?.parse().ok()?;
    let used: u64 = it.next()?.parse().ok()?;
    (size > 0 && used <= size).then_some((size, used))
}

/// the source of the mount at exactly `mountpoint` in /proc/self/mounts (the last one wins, as the kernel shows it); spaces come as \040
pub fn mount_source(mounts: &str, mountpoint: &str) -> Option<String> {
    let mut found = None;
    for l in mounts.lines() {
        let mut it = l.split(' ');
        let (Some(src), Some(mp)) = (it.next(), it.next()) else { continue };
        if mp.replace("\\040", " ") == mountpoint {
            found = Some(src.replace("\\040", " "));
        }
    }
    found
}

/// the device name of the mount at "/" (for the block device size): "/dev/sda1" -> "sda1"; anything that is not a /dev path -> None
pub fn root_device(mounts: &str) -> Option<String> {
    let src = mount_source(mounts, "/")?;
    let name = src.strip_prefix("/dev/")?;
    (!name.is_empty() && name.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')).then(|| name.to_string())
}

/// the identity text of a backup storage: the HOST part of its mount source (the box user and host, e.g. u659696.your-storagebox.de), never the path
/// or a password; a local disk keeps its device path
pub fn storage_identity_text(source: &str) -> Option<String> {
    let s = source.trim();
    if s.is_empty() {
        return None;
    }
    let s = s.trim_start_matches("//");
    let host = s.split(['/', ':']).next().unwrap_or("");
    let host = host.rsplit('@').next().unwrap_or(host);
    (!host.is_empty()).then(|| format!("anexomail-storage|{}", host.to_ascii_lowercase()))
}

/// the identity text of this server: the Hetzner instance id (the same across a rescale, another on a new server), else the machine id
pub fn server_identity_text(instance_id: Option<&str>, machine_id: Option<&str>) -> Option<String> {
    if let Some(i) = instance_id.map(str::trim).filter(|i| !i.is_empty() && i.len() <= 32 && i.bytes().all(|b| b.is_ascii_digit())) {
        return Some(format!("anexomail-server|hetzner|{i}"));
    }
    machine_id.map(str::trim).filter(|m| m.len() == 32 && m.bytes().all(|b| b.is_ascii_hexdigit())).map(|m| format!("anexomail-server|machine|{}", m.to_ascii_lowercase()))
}

/// a stored path is relative, has no empty or dot part and never climbs out of the store
pub fn rel_path_ok(rel: &str) -> bool {
    !rel.is_empty() && rel.len() <= 512 && !rel.starts_with('/') && !rel.contains('\0') && !rel.contains('\\')
        && rel.split('/').all(|p| !p.is_empty() && p != "." && p != "..")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn door_calls_are_built_in_named_notation_from_the_table_only() {
        let (sql, order) = door_sql("attach_vault_read281", &["p_machine", "p_nonce", "p_proof", "p_purpose"]).unwrap();
        assert_eq!(sql, "select public.attach_vault_read281(p_machine => $1::text::uuid, p_nonce => $2::text::text, p_proof => $3::text::text, p_purpose => $4::text::text)::text");
        assert_eq!(order, vec!["p_machine", "p_nonce", "p_proof", "p_purpose"]);
        assert_eq!(door_sql("attach_vault_state281", &[]).unwrap().0, "select public.attach_vault_state281()::text");
        // a missing optional parameter takes the SQL default
        let (sql, _) = door_sql("attach_vault_size_report283", &["p_place", "p_identity256", "p_cores", "p_memory_gb", "p_disk_gb", "p_used_gb"]).unwrap();
        assert!(!sql.contains("p_fs_gb"));
        assert!(door_sql("attach_vault_read281", &["p_machine", "p_evil"]).is_none(), "an unknown parameter");
        assert!(door_sql("pg_sleep", &[]).is_none(), "an unknown door");
        for d in LOCK_DOORS {
            assert!(DOORS.iter().any(|(n, _)| n == d));
        }
    }

    #[test]
    fn the_table_matches_the_sql_files_when_the_repo_is_here() {
        // read the SQL sources (skipped when the files are not next to the test, e.g. on the server build copy)
        let mut text = String::new();
        for f in ["docs/cursor-work/sql/E281_attach_vault_copy.sql", "docs/cursor-work/sql-src/E282_attach_vault_witness.sql", "docs/cursor-work/sql-src/E283_attach_vault_direct_move.sql"] {
            for base in ["", "../", "../../"] {
                if let Ok(t) = std::fs::read_to_string(format!("{base}{f}")) {
                    text.push_str(&t);
                    break;
                }
            }
        }
        if text.is_empty() {
            return;
        }
        for (door, params) in DOORS {
            let start = text.find(&format!("create or replace function public.{door}(")).unwrap_or_else(|| panic!("{door} is not in the SQL"));
            let head = &text[start..start + text[start..].find(')').unwrap()];
            for (p, ty) in params.iter() {
                let want = format!("{p} {}", if *ty == "integer" { "int" } else { ty });
                assert!(head.contains(&want) || head.contains(&format!("{p} {ty}")), "{door}: {p} {ty} not in {head}");
            }
        }
    }

    #[test]
    fn size_facts_are_read_exactly() {
        assert_eq!(meminfo_total("MemTotal:        3913432 kB\nMemFree: 1 kB\n"), Some(3913432 * 1024));
        assert_eq!(meminfo_total("MemFree: 1 kB\n"), None);
        assert_eq!(gb_ceil(3913432 * 1024), 4);
        assert_eq!(gb_ceil(0), 1);
        assert_eq!(gb_floor((5u64 << 30) + 7), 5);
        assert_eq!(df_sizes("     1B-blocks         Used\n 80530636800 21474836480\n"), Some((80530636800, 21474836480)));
        assert_eq!(df_sizes("size used\n10 20\n"), None, "used larger than size");
        let m = "/dev/sda1 / ext4 rw 0 0\n//u659696.your-storagebox.de/backup /mnt/anexomail-box cifs rw 0 0\nu1-sub2@u1.your-storagebox.de:/ /mnt/anexomail-box-next fuse.sshfs rw 0 0\n";
        assert_eq!(root_device(m).as_deref(), Some("sda1"));
        assert_eq!(mount_source(m, "/mnt/anexomail-box").as_deref(), Some("//u659696.your-storagebox.de/backup"));
        assert_eq!(storage_identity_text("//u659696.your-storagebox.de/backup").as_deref(), Some("anexomail-storage|u659696.your-storagebox.de"));
        assert_eq!(storage_identity_text("u1-sub2@u1.your-storagebox.de:/").as_deref(), Some("anexomail-storage|u1.your-storagebox.de"));
        assert_eq!(root_device("overlay / overlay rw 0 0\n"), None);
    }

    #[test]
    fn the_server_identity_prefers_the_hetzner_instance_id() {
        assert_eq!(server_identity_text(Some("12345678"), Some(&"a".repeat(32))).unwrap(), "anexomail-server|hetzner|12345678");
        assert_eq!(server_identity_text(Some("<html>"), Some(&"A".repeat(32))).unwrap(), format!("anexomail-server|machine|{}", "a".repeat(32)));
        assert!(server_identity_text(None, Some("short")).is_none());
    }

    #[test]
    fn a_stored_path_never_climbs_out() {
        for ok in ["org/ab/abcd-nonce", "a/b/c"] {
            assert!(rel_path_ok(ok), "{ok}");
        }
        for bad in ["", "/etc/passwd", "a/../b", "../x", "a//b", "a/./b", "a\\b", "a\0b"] {
            assert!(!rel_path_ok(bad), "{bad}");
        }
    }
}
