# MAX SETTINGS CENTER, APPROVED DEMO V4: THE LIST (SIDE: AWAM, P10 Max look AW4, Business Max)

His words 24 Dec 2026 03:44 PKT: "YEH MERI HAAN V4 IS KE CODES SARAY KE SARAY GATES KO DAI DO. YEH LIST REPO MAIN BANAO TOP PE RAKHO HER 2MINS BAAD GATES KO BOLO TUMHAY YAAD KERWAYE KE YEH DEMI KE CODES REAL LIKHNE HAIN".
Approved demo, never edited: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-SETTINGS-IMPROVEMENTS-DEMO-V4-APPROVED-PRESERVE-24DEC.html (sha1 8bc5a4c886fc63be).
SQL: docs/cursor-work/sql/E270_max_settings_center.sql + docs/cursor-work/sql/CHECK_E270.sql. RUST: server/rust/setx_core.rs, server/rust/setx_glue.rs.
REMINDER: rules-read.py prints every line below that is still PLANNED on every run, and the gate prints the same on every commit, until none is left.
STATE: CODE = in code with a gate id; PLANNED = still to write (no gate id until its code exists). RULE: a setting is drawn on the page only when it really does something.

| # | Feature of demo v4 | State | Gate id |
|---|---|---|---|
| V4-1 | Ten tabs in the approved order, as data (setting_tabs270, setting_layout270) | CODE | BL-AWAM-AUTH-494 |
| V4-2 | Twenty new settings in the scope only Business Max reads; other packages unchanged | CODE | BL-AWAM-AUTH-495 |
| V4-3 | One line of meaning under every tab (from the server) | CODE | BL-AWAM-AUTH-496 |
| V4-4 | Save asks why, all changes or none (setting_save270 on top of setting_write234) | CODE | BL-AWAM-AUTH-497 |
| V4-5 | Reset this tab, dry run first (setting_reset270) | CODE | BL-AWAM-AUTH-498 |
| V4-6 | Privacy record: who opened the account, when, why; no address | CODE | BL-AWAM-AUTH-499 |
| V4-7 | Privacy tips from facts, stop after two ignores | CODE | BL-AWAM-AUTH-500 |
| V4-8 | One rule for what may interrupt (security, pause, repeat, Focus, quiet, VIP) | CODE | BL-AWAM-AUTH-501 |
| V4-9 | Signed head and receipt of the setting history, Ed25519 AND ML-DSA-65 (RFC 9162) | CODE | BL-AWAM-AUTH-502 |
| V4-10 | Rust doors settings.center, centerSave, centerReset, privacyRecord, privacyTips, tipIgnore, clock, head, receipt | CODE | BL-AWAM-AUTH-503 |
| V4-11 | A new Max setting is saved only through its own door (old save and schedule doors refuse it) | CODE | BL-AWAM-AUTH-504 |
| V4-12 | DDL guard, census, forced row level security, selftest with refusals | CODE | BL-AWAM-AUTH-505 |
| V4-13 | Settings page: ten tabs in one row, group headings, the approved look | CODE | BL-AWAM-AUTH-506 |
| V4-14 | Find a setting, with the / key | CODE | BL-AWAM-AUTH-507 |
| V4-15 | Save bar with Why did you change this, and Undo | CODE | BL-AWAM-AUTH-508 |
| V4-16 | Reset this tab with an in-page confirm | CODE | BL-AWAM-AUTH-509 |
| V4-17 | Personal: display name, photo link, language, undo send, send check | CODE | BL-AWAM-AUTH-510 |
| V4-18 | Time and clock: device clock check with a red line over two minutes | CODE | BL-AWAM-AUTH-511 |
| V4-19 | Time and clock: automatic zone, ask when travelling, manual zone | CODE | BL-AWAM-AUTH-512 |
| V4-20 | Time and clock: home city, home clock when away | CODE | BL-AWAM-AUTH-513 |
| V4-21 | Time and clock: three extra zones with labels, world clock with order | CODE | BL-AWAM-AUTH-514 |
| V4-22 | Time and clock: time format, date format, week start | CODE | BL-AWAM-AUTH-515 |
| V4-23 | Time and clock: working hours, reminders follow local time | CODE | BL-AWAM-AUTH-516 |
| V4-24 | Notifications: Focus, people in Focus, start by itself, mailbox in Focus, repeat senders | CODE | BL-AWAM-AUTH-517 |
| V4-25 | Notifications: pause, quiet hours, VIP only | CODE | BL-AWAM-AUTH-518 |
| V4-26 | Notifications: priority on top, new mail sound, meeting reminders, security always on | CODE | BL-AWAM-AUTH-519 |
| V4-27 | Appearance: eye comfort, level, schedule, greyscale after hours | CODE | BL-AWAM-AUTH-520 |
| V4-28 | Appearance: text size, transitions, slim sidebar, running light, icon tiles | CODE | BL-AWAM-AUTH-521 |
| V4-29 | Privacy: record and tips on the page | CODE | BL-AWAM-AUTH-522 |
| V4-30 | Privacy: location and device details removed from photos sent | PLANNED (the setting saves; the strip itself needs his unfreeze line for the CORE FREEZE file src/lib/mail-attachments.ts) | |
| V4-31 | Privacy: read receipts and tracking pixels really followed by the mail reader | PLANNED (tracking pixels ARE followed: SafeMailBody reads privacy.link_tracking; read receipts: Anexomail never sends one, so Off is kept; On needs a server door that sends the receipt) | |
| V4-32 | Drift and schedule: Cancel on a scheduled change | CODE | BL-AWAM-AUTH-523 |
| V4-33 | Setting history: Receipt checked on this device by the kernel | CODE | BL-AWAM-AUTH-524 |
| V4-34 | NO AI tab, ever (his 24 Dec 2026 04:30 word: AI is a separate product, never in the awam workspace; SQL E270 removes the tab, the old address opens Personal) | CODE | BL-AWAM-AUTH-525 |

## Web pages read on 24 Dec 2026 (settings seen, own words, nothing copied)
Google Clock help, Google Workspace Updates 25 Sep 2026 (three time zones in Calendar), Slack time zone help, Huawei dual clocks, Outlook time zone and calendar settings, Apple date and time (HT203483),
Google Calendar settings, Huawei eye comfort and privacy pages, iPhone notifications and Focus guides, Android Modes and Digital Wellbeing help. 10 searches, 14 useful pages.

## 24 Dec 2026 04:5x, his word "EK BHI LOVBALE KA CODE BUN PE NAHI HOGA ... 2 SE 4 ... FIX CHAIYE": the settings that did nothing get their real effect
| V4-35 | O-83 Quiet hours, Only VIPs, new mail sound, pause and Focus decide the new mail notice (src/lib/max-mail-alerts.ts, MaxMailAlerts.tsx) | CODE | BL-AWAM-AUTH-526..528 |
| V4-36 | O-84 Retention window moves old conversations to Trash (SQL docs/cursor-work/sql/E271_mail_retention_read_receipts.sql, Rust retention_loop) | CODE | BL-AWAM-AUTH-529..531 |
| V4-37 | O-85 Read receipts sent only on request, only to the sender, only when on (E271, deliver_bin, mail.receipts.send) | CODE | BL-AWAM-AUTH-532..536 |
| V4-38 | The incoming mail program installs inside the one web line | CODE | BL-AWAM-AUTH-537 |

| V4-39 | One Max switch on every Max settings page, demo v4 .sw values, knob inside the track (MaxSwitch.tsx) | CODE | BL-AWAM-AUTH-538, 542, 543 |
| V4-40 | Settings look = demo v4: one 1160px column, demo tabs with the Steel to Silver line, search with /, meaning line with Reset this tab, groups inside one card (max-settings-look.ts) | CODE | BL-AWAM-AUTH-539..541 |
| V4-41 | The Rust installer patch script is compiled by a test before any push | CODE | BL-AWAM-AUTH-544 |
| V4-42 | Photos sent on Business Max lose location (and device details) by the two privacy settings, cleaned in the browser before upload (O-86) | CODE | BL-AWAM-AUTH-545..547 |
| V4-43 | Shared switches outside Settings (World clocks, Domains sign-in, shared toggle) use the one Max switch on Business Max (O-87) | CODE | BL-AWAM-AUTH-548..551 |
| V4-44 | iPhone HEIC, HEIF and AVIF photos cleaned in place; PNG and WebP location-only keep the device details; the gate refuses a commit that loses any of it | CODE | BL-AWAM-AUTH-552..554 |
| V4-45 | Time & clock: Automatic, 12 hour, 24 hour with the real time; city and area found by themselves; Detect my city | CODE | BL-AWAM-AUTH-555..557 |
| V4-46 | Settings Center package table for P10 (docs/claude/AWAM-SETTINGS-CENTER-PACKAGE-TABLE-24DEC.md) | DOC | BL-AWAM-AUTH-558 |
