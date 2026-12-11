// orghead_journal.rs — ORG-S2 (11 Dec 2026): the append-only journal of a head signer or a witness, a SHA-512 hash chain in a plain file (one JSON object per line). It is the copy that lives OUTSIDE the database:
// the witness mirrors it to the Storage Box, the signer keeps its own. Opening a journal re-checks the whole chain first; a damaged file is refused (never silently continued), because a journal that
// can be rewritten is worth nothing. Rules (the text that is hashed) live in orghead_core.rs. Used by the awam engine (orghead_glue.rs) and by the witness program (server/org-witness) by #[path].
use crate::orghead_core as oc;
use serde_json::{json, Value};
use sha2::{Digest, Sha512};
use std::io::Write;
use std::path::{Path, PathBuf};

pub struct Journal {
    path: PathBuf,
    seq: u64,
    last: Option<String>,
}

fn h512(text: &str) -> String {
    oc::hex_encode(&Sha512::digest(text.as_bytes()))
}

/// Re-check a whole journal file. Ok((lines, hash of the last line)); Err(plain reason) at the first line that does not fit.
pub fn verify_file(path: &Path) -> Result<(u64, Option<String>), String> {
    let txt = match std::fs::read_to_string(path) {
        Ok(t) => t,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => return Ok((0, None)),
        Err(e) => return Err(format!("cannot read the journal: {e}")),
    };
    let mut prev: Option<String> = None;
    let mut n = 0u64;
    for (i, line) in txt.lines().enumerate() {
        let v: Value = serde_json::from_str(line).map_err(|_| format!("line {} is not JSON", i + 1))?;
        let seq = v.get("seq").and_then(|x| x.as_u64()).ok_or_else(|| format!("line {} has no seq", i + 1))?;
        let at = v.get("at").and_then(|x| x.as_i64()).ok_or_else(|| format!("line {} has no time", i + 1))?;
        let kind = v.get("kind").and_then(|x| x.as_str()).ok_or_else(|| format!("line {} has no kind", i + 1))?;
        let body = v.get("body").and_then(|x| x.as_str()).ok_or_else(|| format!("line {} has no body", i + 1))?;
        let hash = v.get("hash").and_then(|x| x.as_str()).ok_or_else(|| format!("line {} has no hash", i + 1))?;
        let claimed_prev = v.get("prev").and_then(|x| x.as_str());
        if seq != n + 1 { return Err(format!("line {} has seq {} (a line is missing or moved)", i + 1, seq)); }
        if claimed_prev != prev.as_deref() { return Err(format!("line {} is not linked to the line before it", i + 1)); }
        let text = oc::journal_text(prev.as_deref(), seq, at, kind, body).ok_or_else(|| format!("line {} has a value that cannot be in a journal", i + 1))?;
        if h512(&text) != hash { return Err(format!("line {} was changed (its SHA-512 does not match)", i + 1)); }
        prev = Some(hash.to_string());
        n += 1;
    }
    Ok((n, prev))
}

impl Journal {
    /// Opens (or starts) the journal after re-checking the chain of the existing file.
    pub fn open(path: &Path) -> Result<Journal, String> {
        if let Some(dir) = path.parent() { std::fs::create_dir_all(dir).map_err(|e| format!("cannot make the journal folder: {e}"))?; }
        let (seq, last) = verify_file(path)?;
        Ok(Journal { path: path.to_path_buf(), seq, last })
    }

    pub fn seq(&self) -> u64 {
        self.seq
    }

    pub fn last_hash(&self) -> Option<&str> {
        self.last.as_deref()
    }

    /// Appends one line (mode 600, flushed to disk before it returns) and returns its SHA-512.
    pub fn append(&mut self, at: i64, kind: &str, body: &str) -> Result<String, String> {
        let seq = self.seq + 1;
        let text = oc::journal_text(self.last.as_deref(), seq, at, kind, body).ok_or("a value cannot be put in the journal")?;
        let hash = h512(&text);
        let line = json!({ "seq": seq, "at": at, "kind": kind, "body": body, "prev": self.last, "hash": hash }).to_string();
        use std::os::unix::fs::OpenOptionsExt;
        let mut f = std::fs::OpenOptions::new().append(true).create(true).mode(0o600).open(&self.path).map_err(|e| format!("cannot open the journal: {e}"))?;
        f.write_all(format!("{line}\n").as_bytes()).map_err(|e| format!("cannot write the journal: {e}"))?;
        f.sync_all().map_err(|e| format!("cannot flush the journal: {e}"))?;
        self.seq = seq;
        self.last = Some(hash.clone());
        Ok(hash)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tmp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("orghead-journal-{}-{name}", std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        d.join("journal.jsonl")
    }

    #[test]
    fn a_journal_chains_reopens_and_keeps_mode_600() {
        let p = tmp("a");
        let mut j = Journal::open(&p).unwrap();
        assert_eq!(j.seq(), 0);
        let h1 = j.append(1_797_000_000, "pinned", "kid=0011").unwrap();
        let h2 = j.append(1_797_000_001, "cosigned", "org=x size=7").unwrap();
        assert_ne!(h1, h2);
        assert_eq!(h1.len(), 128);
        drop(j);
        let mut j2 = Journal::open(&p).unwrap();
        assert_eq!(j2.seq(), 2);
        assert_eq!(j2.last_hash(), Some(h2.as_str()));
        j2.append(1_797_000_002, "poll", "ok").unwrap();
        assert_eq!(verify_file(&p).unwrap().0, 3);
        use std::os::unix::fs::PermissionsExt;
        assert_eq!(std::fs::metadata(&p).unwrap().permissions().mode() & 0o777, 0o600);
    }

    #[test]
    fn any_change_to_the_file_is_noticed_and_refused() {
        let p = tmp("b");
        let mut j = Journal::open(&p).unwrap();
        for i in 0..4 { j.append(100 + i, "event", &format!("n={i}")).unwrap(); }
        let good = std::fs::read_to_string(&p).unwrap();
        // 1. a changed body
        std::fs::write(&p, good.replacen("n=1", "n=9", 1)).unwrap();
        assert!(verify_file(&p).unwrap_err().contains("was changed"));
        assert!(Journal::open(&p).is_err(), "a damaged journal is not opened");
        // 2. a deleted line
        let lines: Vec<&str> = good.lines().collect();
        std::fs::write(&p, format!("{}\n{}\n{}\n", lines[0], lines[2], lines[3])).unwrap();
        assert!(verify_file(&p).is_err(), "a missing line");
        // 3. two lines swapped
        std::fs::write(&p, format!("{}\n{}\n{}\n{}\n", lines[0], lines[2], lines[1], lines[3])).unwrap();
        assert!(verify_file(&p).is_err(), "swapped lines");
        // 4. a changed time
        std::fs::write(&p, good.replacen("\"at\":101", "\"at\":5", 1)).unwrap();
        assert!(verify_file(&p).unwrap_err().contains("was changed"), "the time is covered by the hash");
        // 5. the tail cut off is still a valid journal (a journal cannot prove what it never held), the copy at the other side shows the difference
        std::fs::write(&p, format!("{}\n{}\n", lines[0], lines[1])).unwrap();
        assert_eq!(verify_file(&p).unwrap().0, 2);
        // 6. not JSON
        std::fs::write(&p, "hello\n").unwrap();
        assert!(verify_file(&p).unwrap_err().contains("not JSON"));
    }

    #[test]
    fn a_value_that_could_forge_a_line_is_refused() {
        let p = tmp("c");
        let mut j = Journal::open(&p).unwrap();
        assert!(j.append(1, "ok", "line one\nline two").is_err());
        assert!(j.append(1, "Not Allowed", "x").is_err());
        assert_eq!(j.seq(), 0, "nothing was written");
    }
}
