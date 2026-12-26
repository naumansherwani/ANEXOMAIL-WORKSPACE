// vaultwit_core.rs — K11.1 LV-14 V14-8 (B-11), his 26 Dec 2026 05:36 word ("Witness b ka dastakhat ... SQL E282 aur witness program").
// Pure rules (std only) shared by the engine doors (vaultwit_glue.rs) and the witness program (server/org-witness, #[path]):
//   * the C2SP tlog-checkpoint body of the E281 key copy record, byte for byte the text of SQL E282 attach_vault_checkpoint_text282 and of the Hub card
//     (AD85 cp.key_copy_checkpoint_text85): origin, size, base64 root, each on its own line;
//   * the C2SP tlog-cosignature text: "cosignature/v1", a time line, then that body (SQL E282 attach_vault_cosig_text282);
//   * the witness decision of C2SP tlog-witness: the server must tell the size and root we hold, a smaller size is never signed, the same size with another
//     root is a split view (kept as evidence, never signed), a larger size is signed only after its consistency proof verified.
// The domain-separation context of the two signatures (Ed25519 AND ML-DSA-65) is COSIG_CTX; a cosignature of another log can never be replayed here.

pub const ORIGIN: &str = "anexomail.com/attachment-key-copy";
pub const COSIG_CTX: &[u8] = b"anexo-awam-keycopycosig-v1";
pub const ED_SIG_HEX: usize = 128;
pub const PQ_SIG_HEX: usize = 6618;

pub fn hex_ok(s: &str, n: usize) -> bool {
    s.len() == n && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

fn unhex(s: &str) -> Option<Vec<u8>> {
    if s.len() % 2 != 0 {
        return None;
    }
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).ok()).collect()
}

/// standard base64 with padding (RFC 4648 section 4), as PostgreSQL encode(..., 'base64') writes it for 32 bytes (no line break)
pub fn b64(data: &[u8]) -> String {
    const T: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity(data.len().div_ceil(3) * 4);
    for c in data.chunks(3) {
        let b = [c[0], *c.get(1).unwrap_or(&0), *c.get(2).unwrap_or(&0)];
        let n = (u32::from(b[0]) << 16) | (u32::from(b[1]) << 8) | u32::from(b[2]);
        out.push(T[(n >> 18) as usize & 63] as char);
        out.push(T[(n >> 12) as usize & 63] as char);
        out.push(if c.len() > 1 { T[(n >> 6) as usize & 63] as char } else { '=' });
        out.push(if c.len() > 2 { T[n as usize & 63] as char } else { '=' });
    }
    out
}

/// C2SP tlog-checkpoint body (SQL E282 attach_vault_checkpoint_text282)
pub fn checkpoint_text(size: u64, root256: &str) -> Option<String> {
    if size == 0 || !hex_ok(root256, 64) {
        return None;
    }
    Some(format!("{ORIGIN}\n{size}\n{}\n", b64(&unhex(root256)?)))
}

/// C2SP tlog-cosignature text (SQL E282 attach_vault_cosig_text282)
pub fn cosig_text(size: u64, root256: &str, ts: i64) -> Option<String> {
    if ts <= 1_700_000_000 || ts >= 10_000_000_000 {
        return None;
    }
    Some(format!("cosignature/v1\ntime {ts}\n{}", checkpoint_text(size, root256)?))
}

/// the short mark for the second channel (SQL E282 attach_vault_mark282 = AD85 cp.key_copy_mark85)
pub fn mark(root256: &str) -> Option<String> {
    if !hex_ok(root256, 64) {
        return None;
    }
    let u = root256[..16].to_ascii_uppercase();
    Some(format!("{} {} {} {}", &u[0..4], &u[4..8], &u[8..12], &u[12..16]))
}

#[derive(Debug, PartialEq, Eq)]
pub enum Plan {
    /// sign this head (first head, or a larger head whose consistency proof the caller must verify first: `need_proof`)
    Cosign { size: u64, root: String, need_proof: bool },
    /// already signed exactly this head; nothing to do
    Same,
    /// the same size with another root: a split view, kept as evidence, never signed
    SplitView { size: u64, seen_root: String },
    /// never sign; `alarm` = worth a person's attention
    Skip { reason: &'static str, alarm: bool },
}

/// The witness decision over one feed answer. `seen` = what this witness signed last (its own state, never the server's word).
/// `old` and `old_root` = what the server says we hold; `size` and `root` = the head offered.
pub fn decide(seen: Option<(u64, &str)>, old: u64, old_root: Option<&str>, size: u64, root: &str) -> Plan {
    if size == 0 || !hex_ok(root, 64) {
        return Plan::Skip { reason: "malformed_head", alarm: true };
    }
    match seen {
        None => {
            if old != 0 {
                return Plan::Skip { reason: "server_invents_our_past", alarm: true };
            }
            Plan::Cosign { size, root: root.to_string(), need_proof: false }
        }
        Some((s, r)) => {
            if old != s || old_root != Some(r) {
                return Plan::Skip { reason: "server_rewrites_our_past", alarm: true };
            }
            if size < s {
                return Plan::Skip { reason: "rollback", alarm: true };
            }
            if size == s {
                return if root == r { Plan::Same } else { Plan::SplitView { size, seen_root: r.to_string() } };
            }
            Plan::Cosign { size, root: root.to_string(), need_proof: true }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn texts_are_byte_for_byte_the_sql_texts() {
        // the same vectors as the E282 selftest (checkpoint and cosignature of size 3 over a zero root)
        let z = "0".repeat(64);
        assert_eq!(checkpoint_text(3, &z).unwrap(), "anexomail.com/attachment-key-copy\n3\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\n");
        assert_eq!(cosig_text(3, &z, 1_798_000_000).unwrap(), "cosignature/v1\ntime 1798000000\nanexomail.com/attachment-key-copy\n3\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\n");
        assert_eq!(mark(&"ab".repeat(32)).unwrap(), "ABAB ABAB ABAB ABAB");
        // RFC 4648 test vectors
        for (i, o) in [("", ""), ("f", "Zg=="), ("fo", "Zm8="), ("foo", "Zm9v"), ("foob", "Zm9vYg=="), ("fooba", "Zm9vYmE="), ("foobar", "Zm9vYmFy")] {
            assert_eq!(b64(i.as_bytes()), o);
        }
    }

    #[test]
    fn bad_shapes_give_no_text() {
        assert!(checkpoint_text(0, &"0".repeat(64)).is_none());
        assert!(checkpoint_text(1, &"0".repeat(63)).is_none());
        assert!(checkpoint_text(1, &"G".repeat(64)).is_none());
        assert!(checkpoint_text(1, &"A".repeat(64)).is_none(), "upper case is not the database form");
        assert!(cosig_text(1, &"0".repeat(64), 5).is_none(), "a time before 2023 is refused");
    }

    #[test]
    fn the_witness_rule_of_c2sp() {
        let a = "a".repeat(64);
        let b = "b".repeat(64);
        assert_eq!(decide(None, 0, None, 3, &a), Plan::Cosign { size: 3, root: a.clone(), need_proof: false });
        assert_eq!(decide(None, 2, Some(&a), 3, &a), Plan::Skip { reason: "server_invents_our_past", alarm: true });
        assert_eq!(decide(Some((3, &a)), 3, Some(&a), 3, &a), Plan::Same);
        assert_eq!(decide(Some((3, &a)), 3, Some(&a), 3, &b), Plan::SplitView { size: 3, seen_root: a.clone() });
        assert_eq!(decide(Some((3, &a)), 3, Some(&a), 2, &b), Plan::Skip { reason: "rollback", alarm: true });
        assert_eq!(decide(Some((3, &a)), 2, Some(&a), 5, &b), Plan::Skip { reason: "server_rewrites_our_past", alarm: true });
        assert_eq!(decide(Some((3, &a)), 3, Some(&b), 5, &b), Plan::Skip { reason: "server_rewrites_our_past", alarm: true });
        assert_eq!(decide(Some((3, &a)), 3, Some(&a), 5, &b), Plan::Cosign { size: 5, root: b.clone(), need_proof: true });
        assert_eq!(decide(None, 0, None, 0, &a), Plan::Skip { reason: "malformed_head", alarm: true });
    }
}
