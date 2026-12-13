
# Implementation-order blueprints of the repo, in ONE place (13 Dec 2026, his 20:18 PKT order)

His words: every implementation-order blueprint of the repo is brought to one place, matched with the code, and kept apart: AWAM, FOUNDER, HUB. Nothing in the listed files was changed; this is an index.

**The ONE source of truth for the AWAM side from now on:** `docs/claude/AWAM-IMPLEMENTATION-ORDER-SOURCE-OF-TRUTH-13DEC.md`. Every other awam order file below is history and points to it.

How it was matched with the code: every gate id written in a file (BL-...-n) was compared with `docs/claude/TECH-LAW-GATE.json`. A registered id is one the commit gate looks for INSIDE the code file on every commit and refuses the commit when it is missing (the last commit passed with 0 fail, so every registered id is in the code today). Ids written in a file but not registered are plans or text, not code.

Totals in the gate today: 1,643 ids. AWAM: BL-AWAM-ORG 174, BL-AWAM-MX 150, BL-AWAM-AUTH 64, BL-AWAM-BASE 35. HUB: BL-29CC1-D5C 352, BL-R3A0-MIGRATE 145, other BL-29CC1 and BL-R3A0 lines. FOUNDER: BL-29CC1-F2..F4, FO6, FD5, LIVEWIRE, K-series and older letter phases.

## AWAM (awam website, packages, ANEXOChat) (34 files)

| File | Last change | Gate ids written | Of them in code (gate-verified) | Says superseded |
|---|---|---|---|---|
| `docs/claude/ANEXOCHAT-STANDALONE-PACKAGES-PLAN-13DEC.md` | 2026-12-13 | 0 | 0 |  |
| `docs/claude/AWAM-BLUEPRINT-DIAMOND-10DEC.md` | 2026-12-13 | 0 | 0 |  |
| `docs/claude/AWAM-DONE-AND-REMAINING-ORDER-13DEC.md` | 2026-12-13 | 0 | 0 |  |
| `docs/claude/AWAM-LAUNCH-ORDER-ADVICE-13DEC.md` | 2026-12-13 | 0 | 0 |  |
| `docs/claude/AWAM-LOVABLE-MIGRATION-PLAN-13DEC.md` | 2026-12-13 | 0 | 0 |  |
| `docs/claude/AWAM-PHASE-ORDER-10DEC.md` | 2026-12-13 | 0 | 0 |  |
| `docs/claude/AWAM-HOW-TO-ADD-OR-RAISE-A-PLAN-12DEC.md` | 2026-12-12 | 0 | 0 |  |
| `docs/claude/AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md` | 2026-12-12 | 0 | 0 |  |
| `docs/claude/AWAM-PLAN-LIMITS-MAP-12DEC.md` | 2026-12-12 | 0 | 0 |  |
| `docs/claude/AWAM-BLUEPRINT-ALPHABETIC-20NOV.md` | 2026-12-11 | 0 | 0 |  |
| `docs/claude/AWAM-BLUEPRINT-CLEAN-17NOV.md` | 2026-12-11 | 0 | 0 |  |
| `docs/claude/AWAM-IMPLEMENTATION-ORDER-11DEC.md` | 2026-12-11 | 0 | 0 |  |
| `docs/claude/AWAM-LOOPHOLE-PHASES-24NOV.md` | 2026-12-11 | 0 | 0 |  |
| `docs/claude/AWAM-D4-CLOSE-AND-ORDER-20NOV.md` | 2026-12-10 | 0 | 0 |  |
| `docs/claude/AWAM-MAX-PHASES-NAMED-10DEC.md` | 2026-12-10 | 0 | 0 |  |
| `docs/claude/AWAM-PACKAGE-ORDER-AND-MAX-10DEC.md` | 2026-12-10 | 0 | 0 |  |
| `.lovable/plan/anexochat-compact-tools-and-stable-message-controls-2026-09-20.md` | 2026-12-08 | 0 | 0 |  |
| `.lovable/plan/anexomail-recovery-and-live-proof-plan-2026-09-08.md` | 2026-12-08 | 0 | 0 |  |
| `.lovable/plan/anexomail-workspace-memory-lock-phase-0-2026-08-06.md` | 2026-12-08 | 0 | 0 |  |
| `.lovable/plan/personal-polar-plans-safe-separation-plan-2026-09-16.md` | 2026-12-08 | 0 | 0 |  |
| `anexochat/docs/anexochat-blueprint-original-with-added-features.md` | 2026-12-08 | 0 | 0 | yes |
| `anexochat/docs/anexochat-blueprint-original.md` | 2026-12-08 | 0 | 0 | yes |
| `anexochat/packages/ANEXOCHAT-PACKAGES-PHASEWISE.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ANEXOCHAT-CINEMATIC-VOICE-BLUEPRINT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AWAM-ENGINE-BLUEPRINT-02NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AWAM-LAUNCH-PLAN-19NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AWAM-PARKED-ORDER-02NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AWAM-PASSKEY-ONLY-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AWAM-PROTON-PLUS-PLAN-07NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/LOVABLE-BUN-MIGRATION-PLAN-03NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/PHASE-SUMMARY-WITH-AWAM-08NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/packages/business/ANEXOCHAT-K3-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/packages/crm/CRM-PHASES.md` | 2026-12-08 | 0 | 0 |  |
| `docs/packages/trial/BUILD-PLAN.md` | 2026-12-08 | 0 | 0 |  |

## FOUNDER (39 files)

| File | Last change | Gate ids written | Of them in code (gate-verified) | Says superseded |
|---|---|---|---|---|
| `docs/claude/FINAL-FOUNDER-BLUEPRINT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-BLUEPRINT-CLEAN-14NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-BUILD-PLAN-28OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-COMPOSE-PLAN-17NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-DEADLINE-25NOV-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-DEVICES-SESSIONS-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-F-SERIES-ORDER-16NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-FINANCE-POLAR-LIVE-PLAN-02NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-FULL-ORDER-STATUS-01NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-HEARTBEAT-PLAN-01DEC.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-MAILBOX-MOULD-PLAN-13NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-MAILBOX-PHASES-18NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-MAILBOX-PLAN-12NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-MAILBOX-Q-BLUEPRINT-13NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-MAILBOX-REAL-BUILD-PLAN-13NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-MASTER-ORDER-28OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-NEEDS-ORDER-28OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-NEXT-ORDER-07NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-PHASES-TECH-STATUS-11NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-PORT-ORDER-30OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-RED-ZONE-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-SECURITY-VAULT-PLAN-01DEC.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-WAKEUP-ORDER-11NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-WORKSPACE-ORDER-01NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FOUNDER-WORKSPACE-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-2B-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-D1-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-D2-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-D2B-PLAN-11NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-D2B5-PLAN-11NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-D3-PLAN-11NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-S2-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/G-MIX-S6-PLAN-10NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/PHASE-L-PLAN-12NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/founder/CODES/06-ORDER.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/founder/orders/00-FOUNDER-TECH-RULE.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/founder/orders/2026-10-28-1310-mail-chat-bridge-VERBATIM.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/founder/plan-experience-2026-10-17.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/founder/plan-surface-matrix.md` | 2026-12-08 | 0 | 0 |  |

## HUB (Resolution Hub / Admin Desk / Command Center) (99 files)

| File | Last change | Gate ids written | Of them in code (gate-verified) | Says superseded |
|---|---|---|---|---|
| `admin-desk/ALL-PHASES-IN-ORDER-24NOV.md` | 2026-12-13 | 170 | 166 |  |
| `docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md` | 2026-12-13 | 170 | 166 |  |
| `DESK-D-SERIES-BLUEPRINT-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/B12-ONE-BY-ONE-ORDER-30NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/BLUEPRINT-ADMIN-DESK.md` | 2026-12-08 | 1 | 1 |  |
| `admin-desk/BLUEPRINT-STATUS-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/BRIDGE-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D5-PLAN-CONTEXT-SCREEN-LIST-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D5-SUBPHASES-22NOV.md` | 2026-12-08 | 0 | 0 | yes |
| `admin-desk/D6-B12-STEP-G3B-KEY-CUSTODY-PLAN-30NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D6-B12-STEP-G3V-SEALED-VAULT-PLAN-30NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D6-B13-T4-MANUAL-EXCEPTION-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D6-B13-T4E-TENANT-EXISTS-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D6-B13-T4I-REGISTRATION-NUMBERS-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/D6-B13-Z4-CUSTOMER-APPROVAL-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DASHBOARD-CARDS-CLICK-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DASHBOARD-FOLDER-ORDER-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DATES-15DEC-PLAN-29NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DATES-5DEC-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DBSC-PHASE-LIST-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/DESK-PHASES-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/EMPLOYEE-ACCOUNTS-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/FEATURE-FEED-AND-EMPLOYEE-ACCOUNTS-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 | yes |
| `admin-desk/FOLDER-PHASES-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/FOUNDER-ESCALATION-INBOX-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/FOUR-DAY-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/MAILBOX-ROLES-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/MASTER-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/ML-DSA-HYBRID-GAP-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/NEXT-CODES-ORDER-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/NEXT-PHASE-B9-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/OS-IMPORT-CONNECT-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/OS-INHERIT-AWAM-FOUNDER-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/OVERVIEW-S4-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/PHASE-TECH-SQL-MAP-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/PLAN-CONTEXT-AND-RUNBOOKS-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/PLAN-DESK-UI-COPY-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/RAIL-KEYS-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/RESEARCH-IN-BLUEPRINT-LAW-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/TOPBAR-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/docs/BLUEPRINT-ABC-01NOV.COPY-21NOV-0825.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/docs/PLAN-PREMIUM-MAX-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `admin-desk/state/PHASES.md` | 2026-12-08 | 0 | 0 |  |
| `control-plane/00-FOUNDER-TECH-RULE.md` | 2026-12-08 | 0 | 0 |  |
| `control-plane/contract/00-FOUNDER-TECH-RULE.md` | 2026-12-08 | 0 | 0 |  |
| `control-plane/src/00-FOUNDER-TECH-RULE.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-2DAY-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-3DAY-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-PHASES-AND-EMPLOYEE-ISOLATION-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-R3-FOUNDER-ORDER-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-R3-R4-RESEARCH-AND-PHASES-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-R3A0-R3A2-PHASE-DETAIL-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ADMIN-DESK-UI-AND-TECH-PER-PHASE-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/POLAR-CONTROL-PLANE-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/COMMAND-CENTER-OS-PHASES-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/B12-ONE-BY-ONE-ORDER-30NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/BLUEPRINT-ADMIN-DESK.md` | 2026-12-08 | 1 | 1 |  |
| `docs/claude/anexomail-command-center/admin-desk/BLUEPRINT-STATUS-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/BRIDGE-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D5-PLAN-CONTEXT-SCREEN-LIST-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D5-SUBPHASES-22NOV.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3B-KEY-CUSTODY-PLAN-30NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3V-SEALED-VAULT-PLAN-30NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D6-B13-T4-MANUAL-EXCEPTION-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D6-B13-T4E-TENANT-EXISTS-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D6-B13-T4I-REGISTRATION-NUMBERS-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/D6-B13-Z4-CUSTOMER-APPROVAL-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DASHBOARD-CARDS-CLICK-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DASHBOARD-FOLDER-ORDER-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DATES-15DEC-PLAN-29NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DATES-5DEC-PLAN-25NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DBSC-PHASE-LIST-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DESK-D-SERIES-BLUEPRINT-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/DESK-PHASES-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/EMPLOYEE-ACCOUNTS-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/FEATURE-FEED-AND-EMPLOYEE-ACCOUNTS-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/claude/anexomail-command-center/admin-desk/FOLDER-PHASES-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/FOUNDER-ESCALATION-INBOX-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/FOUR-DAY-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/MAILBOX-ROLES-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/MASTER-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/ML-DSA-HYBRID-GAP-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/NEXT-CODES-ORDER-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/NEXT-PHASE-B9-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/OS-IMPORT-CONNECT-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/OS-INHERIT-AWAM-FOUNDER-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/OVERVIEW-S4-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/PHASE-TECH-SQL-MAP-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/PLAN-CONTEXT-AND-RUNBOOKS-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/PLAN-DESK-UI-COPY-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/RAIL-KEYS-PLAN-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/RESEARCH-IN-BLUEPRINT-LAW-23NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/TOPBAR-PLAN-22NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/docs/BLUEPRINT-ABC-01NOV.COPY-21NOV-0825.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/docs/PLAN-PREMIUM-MAX-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/anexomail-command-center/admin-desk/state/PHASES.md` | 2026-12-08 | 0 | 0 |  |
| `founder-web/src/desk/modules/admin-desk/plans/00-FOUNDER-TECH-RULE.md` | 2026-12-08 | 0 | 0 |  |
| `founder-web/src/desk/modules/admin-desk/plans/README.md` | 2026-12-08 | 0 | 0 |  |

## SHARED or OLD (laws, older master plans; read for history, never as the awam order) (75 files)

| File | Last change | Gate ids written | Of them in code (gate-verified) | Says superseded |
|---|---|---|---|---|
| `docs/claude/BLUEPRINT-ABC-01NOV.md` | 2026-12-13 | 178 | 173 |  |
| `docs/claude/BLUEPRINT-SOURCE-OF-TRUTH-LAW-01DEC.md` | 2026-12-13 | 170 | 165 |  |
| `roadmap.md` | 2026-12-13 | 0 | 0 |  |
| `docs/BLUEPRINT-SUPERSEDE-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/MASTER-BUILD-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/anexomail-blueprint.md` | 2026-12-08 | 0 | 0 |  |
| `docs/anexomail-security-blueprint.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AUDIT-EVERY-3-PHASES.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/AX-P11-ANEXOSUITE-TECH-PLAN-07NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/B12-FINAL-PLAN-01DEC.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/BATCH-PLAN-27OCT.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/claude/BILLING-PORTAL-BLUEPRINT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/BLUEPRINT-LIVE-MATCH-03NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/CALDAV-BLUEPRINT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/CALENDAR-BLUEPRINT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/CEO-DECISIONS-AND-FIX-PHASES-26OCT.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/claude/DK-KERNEL-MAIL-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/EVENING-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/claude/FRONTEND-TECHNOLOGY-PLAN-27OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/FV-14-RECOVERY-RESEARCH-AND-PLAN-01DEC.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/NEXT-ORDER-09NOV-K5B-TO-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ONE-ORDER-27OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/ONE-PHASE-LAW-02DEC.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/PERSONAL-PLANS-REMOVAL-PLAN-02NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/PHASE-NOW.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/PREMIUM-MAX-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/PRICING-AND-PLANS-PHASE-26OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q-CONTACTS-KERNEL-PLAN-18NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q-FIX-ORDER-13NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q-MASTER-PLAN-15NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q-ORDER-AND-TECH-13NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q1B4-MASTER-PLAN-17NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q1B4-UI-PLAN-17NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/Q1D-PLAN-16NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC1C-F8-5-RESEARCH-PLAN-19NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC1C-LOOPHOLES-PLAN-19NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC1C-RUST-UI-QTLS-PLAN-18NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC1E-D2-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC1E-D4-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC1E-EMOJI-RESEARCH-PLAN-19NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC2-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC3-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC4-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC8-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC8A-QC8B-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC8B-B3-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC8B-B4-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QC8B-B5-PLAN-21NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QCONNECT-PLAN-20NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QLIVE-PLAN-18NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QPERF-PLAN-15NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/QUI-H4-PLAN-15NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/SQL-ORDER-E1-E160.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/SYS-LIVE-HEARTBEAT-PLAN-16NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/T-SERIES-BLUEPRINT.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/claude/TLS-AES256-PLAN-01NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/TODAY-PLAN-19NOV.md` | 2026-12-08 | 0 | 0 |  |
| `docs/claude/WORLD-CLOCK-BLUEPRINT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/ATTACH-LATEST-TECH-PLAN-27OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/AUTH-MIGRATION-PLAN.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/CALENDAR-ROADMAP.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/GREEN-BOARD/02-PLAN-P1-P9-vs-REPO.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/MASTER-GREEN-PLAN.md` | 2026-12-08 | 0 | 0 | yes |
| `docs/cursor-work/MIGRATION-PHASES-24OCT.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/MIGRATION-PHASES-RUST-PRIMARY.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/PLAN-3D-PARKED.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/frontend/e21-plan-kind-filter.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/frontend/f3b-plan-feel.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/server/PLAN-order-2026-10-11.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/server/e20-personal-plan-pending.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/server/e22-plan-replacement.md` | 2026-12-08 | 0 | 0 |  |
| `docs/cursor-work/server/security-blueprint.md` | 2026-12-08 | 0 | 0 |  |
| `docs/wire/02-sql-phase-by-phase.md` | 2026-12-08 | 0 | 0 |  |
| `docs/wire/27-blueprint-match-1-31a.md` | 2026-12-08 | 0 | 0 |  |

