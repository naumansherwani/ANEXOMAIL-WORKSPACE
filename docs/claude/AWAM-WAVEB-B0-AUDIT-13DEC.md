# AWAM WAVE B = AW-FOUNDATION (P7-BASE): settings 6, security proof 2, CRM 9. STEP B0 = AUDIT, TECHNOLOGY, LOOK (13 Dec 2026)

SIDE: AWAM main line. Phase: BL-AWAM-BASE (wave B of docs/claude/AWAM-LOVABLE-MIGRATION-PLAN-13DEC.md). His word (13 Dec 2026 17:38 PKT): JALDI NEXT PHASE SHURU KERO, RESUME POINT, WORKING NOW, CLAUDE.md, BLUEPRINT UPDATE KERO. Nothing in the sign-in area is closable by me now (his own try O-44, S4 and DBSC are his word and hands), so the next wave starts. Files READ for this audit, nothing changed: lovable-gold/awam/server/routes/settings.ts (569 lines), security.ts (707), crm.ts (1,418), the screens src/lib/settings.ts, security-platform.ts, crm.ts, and the live shape snapshot docs/cursor-work/live-snapshot/sql/schema-public.sql (8 Dec 2026 15:27, five days old: a read-only look on his server confirms it, see section 5).

## 1. The 17 doors (from docs/claude/ENDPOINT-PACKAGE-MAP.csv, Bun-only today)
| Area | Procedure the screen asks (rpcOrRest, so NO screen change) | Package by the map |
|---|---|---|
| settings 6 | settings.blastRadius, settings.simulate, settings.drift, settings.scheduled, settings.schedule, (cancel of a schedule) | Business and above |
| security 2 | security.proof, security.runProof | Business and above |
| CRM 9 | crm.evidence, crm.activities (map: Business Pro), crm.shared, crm.assignShared, crm.mentions, crm.approvals, crm.decideApproval, crm.audit, crm.permissions (map: Business) | see decision D1 |
The other 21 doors of these three files already have a Rust twin (settings.list, explain, save, history, revert; security 10; CRM 13) and are not touched.

## 2. THE TECHNOLOGY OF WAVE B (B-T1 to B-T8, written BEFORE any code, footer and Rule 52)
B-T1 Rust twins (Tokio, Axum), one door per procedure, writes only through SQL doors. B-T2 the footer road: the three areas join the signed areas (settings. is new; security. and crm. already are), so every answer travels WebTransport first with signed HTTP/3 as the fallback and carries the four proofs (Ed25519, ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal), checked by the Rust WASM kernel. B-T3 steel SQL, one E-file per sub-phase (planned E234 settings, E235 security proof, E236 CRM), SQL Super Advance law: forced RLS, no client write right, one atomic door per change, a SHA-256 AND SHA-512 ledger line for every change, DDL guard, rolled-back selftest with refusals, run twice, reverse test, scratch database built from the real files. B-T4 capability law: a door asks the database what a package may do (package_entitlements230), never a list of plan names. B-T5 tenant isolation in the DATABASE: the company filter is in the SQL door, never in server memory. B-T6 a real timer: scheduled settings are applied by a Rust task inside the engine (the pattern of the head signer), through one SQL door with a claim. B-T7 plain English in every customer sentence (the Lovable file mixes Roman Urdu into product words; world-level law). B-T8 no founder logic inside an awam door (finding A4 of the sign-in audit repeats in CRM).

## 3. FINDINGS OF THE LOVABLE FILES (read, nothing copied; each is fixed in the twin, not carried over)
SETTINGS (settings.ts)
- W1 blast-radius and simulate count org_members, mailboxes and automation_rules of the WHOLE PLATFORM (safeCount has no company filter): a customer is told that a change affects thousands of people of other companies, severity is wrong, and platform size leaks. Fix: count only the caller's company.
- W2 customer words mix Roman Urdu ("Yeh change wapas nahi ho sakta"): plain English only.
- W3 schedule validates nothing: an invalid date throws inside the handler, a date in the past, a key that does not exist and any rollback minutes (negative, huge) are accepted. Fix: the SQL door refuses each as data.
- W4 a scheduled change is applied only when someone opens the Scheduled list (no timer): a change planned for 03:00 happens whenever the page is next opened. Fix: B-T6.
- W5 auto-rollback restores "the newest version's from_value": if the person changed the setting again after the schedule, the rollback undoes HIS later change. Fix: roll back only while the current value still equals the scheduled value, otherwise mark rollback_skipped with the reason.
- W6 two opens of the page at the same time can apply one schedule twice (no claim). Fix: one statement claims the row (state scheduled to applying) under an advisory lock.
- W7 save writes the value and its version as two statements: a failure between them leaves a change without history. Fix: one transaction.
- W8 no ledger line with SHA-256 AND SHA-512 for a settings change (Universal Law).
SECURITY PROOF (security.ts, the two doors)
- S1 the person types ANY domain and the server looks up its DNS: the "ownership proof" proves nothing about ownership and a customer can show a green proof for someone else's domain. Fix: only a domain that is `verified` in org_domains of the caller's company (or the platform's own) is accepted, otherwise refused in plain words.
- S2 the TLS check always probes OUR mail host (port 465), whatever domain was typed, and prints it as the domain's TLS: misleading. Fix: probe the host the domain's MX record names and say which host was probed.
- S3 the ledger chain is read-then-insert with no lock: two runs at once fork the chain; one chain per person. Fix: SQL door, advisory lock, SHA-256 AND SHA-512.
- S4 no brake: unlimited runs make free DNS lookups and TLS handshakes. Fix: a brake per company, refused as data.
- S5 proof, its checks and the ledger line are three statements: a failure leaves half a proof. Fix: one transaction.
- S6 the proof belongs to a person, the company cannot see its own people's proofs. Decision with B2.
CRM (crm.ts, the nine doors)
- C1 /crm/activities reads the newest 200 rows of ALL companies and filters by email in server memory: other companies' rows pass through the server, and because the 200 cap comes BEFORE the filter a busy platform pushes a company's own rows out (the page looks empty). The table has org_id (snapshot). Fix: filter by company in the database, then limit.
- C2 the audit and permissions doors have a founder branch (isFounderUser reads every company) inside an awam door. It is NOT copied (B-T8). CONSEQUENCE, TOLD: the founder CRM page (app.founder_.crm.tsx) calls these two awam endpoints; after the twin it would show only the founder's own company until a founder-lane door exists (founder code, his own word, decision D2).
- C3 approvals/decide: any Business member can decide any approval of the company, the request can be decided by the person who made it, a decided approval can be flipped again and again (no state = pending condition), the column crm_permissions.can_approve exists and is NEVER looked at. Fix: one SQL door: only pending, not by the requester, only a person with can_approve or an owner or admin, one ledger line (decision D3).
- C4 shared/assign: the "workspace owners" list adds the caller's own email even if he is not in the company; assigning has only a plain crm_audit insert whose failure is ignored. Fix: a SQL door and a ledger line.
- C5 audit and permissions are guarded at Business Pro in the code but listed at Business in the map; evidence is guarded at Pro in the code and listed at Business Pro in the map (decision D1).
- C6 the plain audit table has no chain: it can be edited. Fix: ledger line with SHA-256 AND SHA-512 per company.
- C7 `safe()` turns EVERY database error into an empty list, so a broken table looks like "no data". Fix: the twin answers an error as an error.

## 4. SUB-PHASES (his order of the migration plan: settings, security, CRM)
B0 this step (audit, technology, look, checklist). B1 settings 6 (SQL E234 + Rust + the timer). B2 security proof 2 (SQL E235 + Rust). B3 CRM 9 (SQL E236 + Rust). Each: his install lines (SQL when a new E-file, ONE WEB line), my live Chrome look, then GREEN only as WIRED: YES / REAL: YES.

## 5. THE LOOK (read only, his one line, numbers and names only)
docs/cursor-work/server/wave-b-look.sh asks his live database: which of the 14 tables exist, rows, row level security, which of them know a company (org_id), who may write them, due but never applied schedules, how many CRM rows have NO company (a company filter would hide them), how many people have can_approve, which domain tables exist, and whether package_entitlements230 is there. Tested on a scratch database built from the real snapshot shapes.

## 6. DECISIONS THAT NEED HIS WORD (proposals; nothing is built on them yet)
D1 Which package gets crm.evidence, audit, permissions, activities: the Lovable code guards and the endpoint map disagree. My proposal: the code guards (the spec) until P10 sets the final table.
D2 The founder view of CRM audit and permissions needs its own founder-lane door; proposal: leave it on the old road until his word.
D3 Approvals: the requester may not decide his own request; the decider needs can_approve or an owner or admin role. It changes today's behaviour (today anyone decides).
D4 Security proof: only a domain the company has verified (org_domains) may be proven; proposal yes.
