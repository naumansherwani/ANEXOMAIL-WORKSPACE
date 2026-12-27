# K11.6 S5: large downloads slower at 100 percent of the monthly transfer (AWAM, every package)

His words: 27 Dec 2026 21:53 PKT "SAB KUCH UNFREEZE HAI SAB PE HAAN HAI MERI"; 23:54 PKT "3b.6 K11.6: S5 SHURU KERO ... KOI BHI LOOPHOLE MILE AUTOFIX KERO KAAM."
His rule (docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md, Bandwidth rule): at 100% big transfers and calls are slowed; nothing is refused, nothing is billed.
Road: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine. No new SQL: the meter is SQL E245 transfer_state245 (live, GREEN).

## Web search (Rule 52)
- Token bucket shaper: rate r, depth B, a slice waits until the bucket holds its bytes, long-run average never above r (Peter Dordal, An Introduction to Computer Networks, "Token Bucket Rate Limiting", https://intronetworks.cs.luc.edu/current/html/tokenbucket.html). Applied at once: one bucket per company, depth one second.
- Rust shapers read (docs.rs search results: tokio-rate-limit, rperf3-rs token_bucket.rs, rs3gw throttle.rs): reservation with debt so parallel streams queue fairly. Applied at once in pace_core Bucket::take.

## Lines (each is found in code by the gate)
| Line | What | Where | Gate id |
|---|---|---|---|
| S5-1 | One rule: only level 100 and a file of 25 MB or more is slowed; unknown never slows | server/rust/pace_core.rs `pub fn slowed` | BL-AWAM-S5-1 |
| S5-2 | Company token bucket, depth one second, reservation with debt, one slice never waits past 20 s | server/rust/pace_core.rs `pub fn take(&mut self` | BL-AWAM-S5-2 |
| S5-3 | One bucket per company shared by every road; at most 4096 buckets, idle first removed | server/rust/pace_core.rs `MAX_BUCKETS` | BL-AWAM-S5-3 |
| S5-4 | The engine decides the key from the database's own company and meter, never from the browser; level trusted one minute | server/rust/attroad_glue.rs `pub async fn pace_key` | BL-AWAM-S5-4 |
| S5-5 | WebTransport parts road paced slice by slice | server/rust/attroad_glue.rs `pace_wait(k, b - a).await;` in wt_stream | BL-AWAM-S5-5 |
| S5-6 | HTTP/3 parts road paced (stream of slices) | server/rust/attroad_glue.rs `Body::from_stream(paced_stream(pace, bytes))` | BL-AWAM-S5-6 |
| S5-7 | Old single download door paced, company from the mail identity when the answer names none | server/rust/attach_glue.rs `crate::attroad_glue::pace_key(&uid, &org, want)` | BL-AWAM-S5-7 |
| S5-8 | The meter says slowed at 100 percent in plain words, nothing refused or billed | server/rust/meterx_glue.rs `"slowed": level == "100"` | BL-AWAM-S5-8 |
| S5-9 | Installer copies pace_core.rs and joins it for attroad and meterx | docs/cursor-work/server/rust-engine-install.sh `attroad|meterx) echo "pace_core.rs";;` | BL-AWAM-S5-9 |

## State
IN CODE 28 Dec 2026 00:1x PKT, NOT INSTALLED, NOT GREEN. Live proof needs a company at 100 percent; until one exists the proof is the engine tests (a 3 MB paced stream took 1.43 s = the company rate, every byte in order).
