# BL-29CC1-EXECWORD (SIDE: ADMIN DESK (RESOLUTION HUB)): THE STAFF HIERARCHY, FEATURE CHECKLIST (4 Dec 2026)
His word: write the hierarchy in code in detail so the future is bullet proof; world advanced SQL; Rule 52 hybrid; use Tokio the most; Claude decides which technology fits where; the gates approve.

## WEB SEARCH (written at once, read from the pages)
1. NIST RBAC FAQ (csrc.nist.gov, ANSI INCITS 359): core RBAC is the minimum; hierarchical RBAC adds a role hierarchy (a partial order), a user gets permissions only through roles he is assigned or inherits; static separation of duty = relations among roles with respect to user assignments; dynamic separation of duty concerns roles active in a session. USED: lines 1, 2, 6, 11.
2. Role best practices of a large identity platform (learn.microsoft.com, Entra roles best practices): least privilege; time-limited privileged access; keep the highest role to very few people; few privileged assignments; recurring access reviews; strong sign-in for administrators. USED: lines 11, 12, 15, 16.
3. Standard staff roles of a large help desk (support.zendesk.com article 4408883763866): agent handles cases and has no settings or security; admin = an agent with more rights; ONE account owner. USED: the three levels and line 12.
4. Tokio documentation (tokio.rs graceful shutdown topic; docs.rs tokio join and try_join sources): tasks wait in select, timeouts bound every wait, join runs futures together, channels carry the newest state. USED: lines 19 to 22.
5. RFC 9162 (Merkle tree, inclusion proof), already in the Hub (AD54). USED: line 18.

## WHICH TECHNOLOGY WHERE (Claude's decision, his word)
- The RULES live in SQL (PostgreSQL): tables, triggers, forced RLS, hash chain, Merkle proof. Reason: a rule in the database holds even if a program is wrong.
- The CARRYING lives in Rust on Tokio: timeout, join, watch channel, semaphore, background task. Reason: speed and never a hanging request.
- The PROOF OF WHO lives in the hardware passkey touch (WebAuthn) and the open Security Vault.
- The PROOF OF THE ANSWER lives in the Rule 52 hybrid envelope (Ed25519 AND ML-DSA-65), checked by the browser kernel, over HTTP/3 only.

## CHECKLIST (every line is in REAL code; gate ids BL-29CC1-EXECWORD-1..30)

| # | Feature | Advance technology | File |
|---|---|---|---|
| LV-1 | Closed registry of the three levels in one total order (executive 1, executive_lead 2, chairman 3); two levels can never share a rank | NIST RBAC (ANSI INCITS 359) hierarchical RBAC; SQL UNIQUE rank | AD60.sql |
| LV-2 | Closed registry of fourteen rights, each stored once with the lowest rank that holds it; higher levels inherit | Hierarchical RBAC inheritance; SQL foreign key to the level rank | AD60.sql |
| LV-3 | Append-only, SHA-256 hash-chained record of every level change | OWASP logging; SQL hash chain | AD60.sql |
| LV-4 | Domain-separated, length-prefixed grant hash (two different rows can never give the same bytes) | SQL SHA-256, domain separation | AD60.sql |
| LV-5 | Chain trigger: one writer at a time (advisory lock), number, previous hash and hash are computed by the database, never by the app | PostgreSQL advisory lock + trigger | AD60.sql |
| LV-6 | Static separation of duty: the chairman level only for the owner role, the staff levels only for the agent role | NIST RBAC static separation of duty; SQL trigger law | AD60.sql |
| LV-7 | Only the active chairman grants; nobody grants himself | Privilege-escalation rule; SQL CHECK + trigger | AD60.sql |
| LV-8 | All three tables: forced RLS, no edit, no delete, no truncate, nothing for PUBLIC, anon, authenticated | PostgreSQL forced row level security + append-only triggers | AD60.sql |
| LV-9 | Nobody is without a level: with no grant the level comes from the fixed role (owner = chairman, agent = executive) | SQL derived default, nothing seeded | AD60.sql |
| LV-10 | AS-OF history: the level a member had at any past moment | Bitemporal read in SQL | AD60.sql |
| LV-11 | The ONE question every door and later screen asks: fadm_level_can(member, right); unknown or inactive member or unknown right = no (fail closed) | Least privilege, fail closed; SQL SECURITY DEFINER | AD60.sql |
| LV-12 | The chairman level can never be granted: a second chairman cannot be made | One account owner rule; SQL door | AD60.sql |
| LV-13 | Rate limit: at most ten level changes a minute | Abuse limit in SQL | AD60.sql |
| LV-14 | Every refusal is a closed word and its own ledger line; every change is one ledger line without a name | OWASP logging, hash-chained Desk ledger | AD60.sql |
| LV-15 | A change burns ONE fresh hardware passkey touch; the touch digest is bound to this exact change; the app role never gets the raw door | WebAuthn hardware touch (AD50), phishing-resistant sign-in for privileged changes | AD60.sql |
| LV-16 | Access review: raised levels older than 90 days are listed for the chairman | Recurring access review (identity platform best practice); SQL | AD60.sql |
| LV-17 | Self-audit: every registry digest and every chain link recomputes, numbers have no gap, every grant still obeys the laws | SQL verifier | AD60.sql |
| LV-18 | RFC 9162 Merkle root over the record and an inclusion proof for one change; the door proves its own answer before it leaves | RFC 9162 Merkle tree in SQL | AD60.sql |
| LV-19 | TOKIO 1: every database question runs under a timeout; a slow database answers data_unavailable, never a hanging request | Rust Tokio time::timeout | level.rs |
| LV-20 | TOKIO 2: own level and the matrix are asked at the same time on one connection | Rust Tokio join! (pipelined queries) | level.rs |
| LV-21 | TOKIO 3: a background task recomputes the record every 5 minutes and publishes the newest result to every door; a broken record stops every change | Rust Tokio spawn + interval + sync::watch | level.rs |
| LV-22 | TOKIO 4: one level change at a time; a second one is told busy at once | Rust Tokio sync::Semaphore | level.rs |
| LV-23 | Closed answer shapes and closed outcome words; strict bodies (unknown field refused); the chairman level cannot even be asked for | Rust serde deny_unknown_fields, closed lists | level.rs |
| LV-24 | Chairman doors stand behind the open Security Vault (hybrid Ed25519 + ML-DSA-65 unlock); every answer leaves in the envelope signed by Ed25519 AND ML-DSA-65, HTTP/3 only | Rule 52 hybrid, HTTP/3 (h3.rs), Axum | level.rs |
| LV-25 | Seven doors are routed and the watcher is started with the service | Axum router + Tokio spawn | main.rs |
| LV-26 | Read-only CHECK file: sixteen facts from the real rows and rights | SQL CHECK file | AD60-check.sql |

| LV-27 | Every door behind the Security Vault also asks the hierarchy: the fixed owner role AND the right vault.open must both say yes; a silent database keeps the door shut | Rust Tokio timeout + SQL fadm_level_can (fail closed) | vault_gate.rs |
| LV-28 | The four Bridge window doors (open, close, emergency stop, status) ask the right bridge.window | Rust + SQL fadm_level_can | bridge_lease.rs |
| LV-29 | One Rust gate for every right: closed list of fourteen words equal to the SQL registry, unknown word = no before any database call | Rust closed list, Tokio timeout | level.rs |
| LV-30 | Screen words: the word Administrator is gone from the Bridge screen; the three lines say Chairman, the role labels are Chairman and Executive; a test keeps it | React 19 TypeScript pure module + bun test | desk_bridge_screen_pure.ts |

## HONEST LIMITS
- No screen is added or changed (UI law: his demo first). The three screen lines that say Administrator are NOT changed in this phase step.
- The older doors (vault, bridge window, staff) still ask the fixed role owner directly; that equals the chairman level today. Moving them onto fadm_level_can is a later step on his word.
- Executive Lead exists in code but nobody holds it until the chairman grants it.

RULE 52 COMBO: S=yes M=N/A L=yes.
