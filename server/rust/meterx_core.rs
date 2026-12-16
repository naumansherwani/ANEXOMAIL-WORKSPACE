// meterx_core — the monthly transfer meter (SQL E245), std only. One read-only door for the signed dashboard area:
//   dashboard.transfer   AUTH {}  -> {month, resets_on, used_bytes, mail_out_bytes, download_bytes, pool_bytes, pool_gb, percent, level, plan, slowed, billed, words}
// The answer travels the footer road like every dashboard.* door: WebTransport first, signed HTTP/3 fallback, Ed25519 AND ML-DSA-65 plus the HMAC and the SHA-512 seal,
// checked by the Rust WASM kernel in the browser before a number is shown. Nothing here writes; the meter is written only by the database (E245 triggers and the download door).

pub const PROCS: [&str; 1] = ["dashboard.transfer"];

pub fn owns_name(p: &str) -> bool {
    PROCS.contains(&p)
}

/// The levels E245 answers; anything else is shown as unknown (never guessed).
pub fn level_ok(l: &str) -> &'static str {
    match l {
        "ok" => "ok",
        "70" => "70",
        "85" => "85",
        "100" => "100",
        _ => "unknown",
    }
}

/// Bytes in the card's unit (decimal GB, one decimal under 10 GB, whole GB above); used by the plain words line.
pub fn gb_words(bytes: i64) -> String {
    if bytes <= 0 {
        return "0 GB".to_string();
    }
    let gb = bytes as f64 / 1_000_000_000.0;
    if gb < 10.0 {
        format!("{:.1} GB", gb)
    } else if gb >= 1000.0 {
        let tb = gb / 1000.0;
        if (tb - tb.round()).abs() < 0.05 { format!("{} TB", tb.round() as i64) } else { format!("{:.1} TB", tb) }
    } else {
        format!("{} GB", gb.round() as i64)
    }
}

/// The one plain sentence the screen shows for a level (no technology word, nothing blocked or billed).
pub fn words(level: &str, used: i64, pool: i64) -> String {
    let base = format!("{} of {} monthly transfer used", gb_words(used), gb_words(pool));
    match level_ok(level) {
        "70" => format!("{base}. Your company has passed 70%."),
        "85" => format!("{base}. Your company has passed 85%."),
        "100" => format!("{base}. Your company has reached its monthly transfer. Nothing is blocked or billed."),
        "ok" => base,
        _ => "Monthly transfer not measured yet".to_string(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names() {
        assert!(owns_name("dashboard.transfer"));
        assert!(!owns_name("dashboard.transfers"));
        assert!(!owns_name("dashboard.summary"));
    }
    #[test]
    fn gb_in_card_units() {
        assert_eq!(gb_words(0), "0 GB");
        assert_eq!(gb_words(1_500_000_000), "1.5 GB");
        assert_eq!(gb_words(250_000_000_000), "250 GB");
        assert_eq!(gb_words(1_000_000_000_000), "1 TB");
        assert_eq!(gb_words(28_500_000_000_000), "28.5 TB");
    }
    #[test]
    fn words_never_promise_a_block() {
        let w = words("100", 260_000_000_000, 250_000_000_000);
        assert!(w.contains("Nothing is blocked or billed"));
        assert!(words("ok", 1_000_000_000, 250_000_000_000).starts_with("1.0 GB of 250 GB"));
        assert_eq!(words("weird", 1, 1), "Monthly transfer not measured yet");
        for l in ["ok", "70", "85", "100", "x"] {
            let w = words(l, 5, 10).to_lowercase();
            for bad in ["quic", "rust", "sql", "http", "webtransport"] {
                assert!(!w.contains(bad), "no technology word");
            }
        }
    }
}
