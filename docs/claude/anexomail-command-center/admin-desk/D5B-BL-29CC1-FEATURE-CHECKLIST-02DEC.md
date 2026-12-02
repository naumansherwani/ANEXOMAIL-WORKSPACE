# BL-29CC1-D5b (SIDE: ADMIN DESK) FEATURE CHECKLIST (his 2 Dec 2026 21:33 + 21:58 orders: Check records, sidebar count badge, the Overview 24 hour bar)
WEB SEARCH (written here at once): (1) status page uptime bars (Atlassian Statuspage historical uptime, Open Status bar, Tabler tracking): one segment per period, a tooltip with the exact amount, periods with no data stay empty and are never invented; (2) transparency-log monitors (RFC 9162, Certificate Transparency): a verify action recomputes the chain and shows the result together with the size and the time; (3) the record behind the bar is the append-only policy ledger already built (AD53 + AD56), so no new store.
HIS START WORD: 2 Dec 2026 (docs/claude/state/PHASE-START.txt). SIDE: ADMIN DESK. SQL AD58 + Rust bridge_screen.rs + DeskBridge.tsx + DeskShell.tsx + desk_bridge_screen_pure.ts. RULE 52 COMBO: S=yes (RFC 9421 + WIMSE on every Desk call) M=N/A L=yes (OWASP: the check writes one audit line, the bar and the badge write nothing).

D5b-1  The 24 hour window bar has its own read door fadm_bridge_avail (staff only).
D5b-2  The bar is computed from the append-only policy rows (the history that already exists), no second store.
D5b-3  Future time is never counted and a legacy row without a lease counts as closed (fail closed).
D5b-4  Check records door fadm_bridge_check.
D5b-5  It recomputes all four chains: crossings, reply record, escalation intake, Desk ledger.
D5b-6  One hash-chained audit line per member per 30 seconds, advisory lock.
D5b-7  Sidebar badge door fadm_bridge_badge: two numbers and the window state, writes nothing.
D5b-8  The badge leaves TEST- cases out.
D5b-9  Rust routes /desk/v1/bridge/avail, /check and /badge registered (any active staff, HTTP/3 only).
D5b-10  Closed answer shapes in Rust for the three doors; no key, touch or signature word.
D5b-11  Strict parsing of the bar answer: 24 cells, open never above observed, else Data unavailable.
D5b-12  The bar on the Overview: 24 hour cells, each a button with the exact words.
D5b-13  The Check records button shows Verified or Broken, true/false per record, row counts and the time.
D5b-14  The Bridge sidebar item reads the badge door every 60 s through the kernel.
D5b-15  The badge shows nothing at zero, the number, red when one is past its answer time, 99+ above 99, spoken words.
D5b-16  Unit tests of the bar, the check and the badge.
D5b-17  SQL selftest with a refusal test: the history behind the bar cannot be edited; one check line per 30 s; stranger refused.
D5b-18  CHECK file proves the three doors installed and closed (SECURITY DEFINER, PUBLIC and anon closed, staff only, read only).
D5b-19  RULE 52 COMBO S=yes M=N/A L=yes and the closed D5b contract line.
D5b-20  RULE 52 HYBRID: the three answers travel through deskCall, which verifies the Desk answer signature in the Rust WASM kernel with the pinned Ed25519 key AND the pinned ML-DSA-65 key (first sight kept, a different key later refused); no unverified answer is shown.
D5b-21  RULE 75 + 75b: no install line before the contract carries 'WIRED TEST: <command> = pass'; then the SQL line and the WEB line are given together in ONE reply by install-line.sh all (SQL first, WEB second, never the web install running SQL).

OPEN (told plainly): the live Chrome look of the bar, the button and the badge after his ONE SQL line then ONE web line; a real window and a TEST- escalation (his hand); the founder Bridge page F4.
