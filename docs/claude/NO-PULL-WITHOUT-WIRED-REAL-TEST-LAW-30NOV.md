# NO PULL COMMAND WITHOUT A REAL WIRE, A REAL GATE AND A REAL TEST (his 30 Nov 2026 00:1x PKT, STRICT, every phase and sub-phase, founder, awam and Desk)
His words: no phase, no sub-phase gets a pull command unless it is really wired, really working, with a real gate and a real test done in the sandbox first.

## The rule
1. Before ANY pull command (SQL line or WEB line) is given to him, the phase must be WIRED END TO END in the sandbox: every piece calls the next piece for real (SQL door <- Rust <- sealed route <- screen), no mock, no stub, no "written, not connected".
2. The proof is a REAL TEST run in the sandbox against the real pieces (scratch PG16 for SQL, `cargo test` / `bun test` / `tsc` for code, and for a Rust-to-SQL link a test against a real scratch database). A unit test of one piece alone is not a wire test.
3. The newest contract in docs/claude/tech-contracts/CURRENT.md MUST carry a line `WIRED TEST: <exact command> = pass (<date PKT>)`. `install-line.sh` REFUSES to print a line when that line is missing or the contract says `WIRED: NO`.
4. If a piece that must call this phase does not exist yet (a caller in a later folder), Claude says so in plain words BEFORE giving the pull command, writes it in the contract as `HONEST LIMIT:`, and lets him decide. Never a hidden gap, never a fake green.
5. The gate stays the final authority (GATE-FINAL-AUTHORITY-LAW-24NOV.md): Claude never loosens a gate to pass.

## Gates told (TECH-LAW-GATE.json id WIRED-RULE): scripts/install-line.sh must contain the WIRED TEST refusal.

## 75b (his 30 Nov 2026 01:17 PKT)
All install lines of a phase whose parts all passed their real sandbox tests are sent TOGETHER in one reply, numbered in order: 1 SQL, 2 WEB, 3 MAIL (only those the phase needs). `bash install-line.sh all` prints them. The earlier one-command-per-reply rule is replaced for this case by his word. Rule 75 itself (no line without a WIRED TEST line) is unchanged.
