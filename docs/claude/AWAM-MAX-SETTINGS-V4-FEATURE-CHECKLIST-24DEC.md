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
| V4-13 | Settings page: ten tabs in one row, group headings, the approved look | PLANNED | |
| V4-14 | Find a setting, with the / key | PLANNED | |
| V4-15 | Save bar with Why did you change this, and Undo | PLANNED | |
| V4-16 | Reset this tab with an in-page confirm | PLANNED | |
| V4-17 | Personal: display name, photo link, language, undo send, send check | PLANNED | |
| V4-18 | Time and clock: device clock check with a red line over two minutes | PLANNED | |
| V4-19 | Time and clock: automatic zone, ask when travelling, manual zone | PLANNED | |
| V4-20 | Time and clock: home city, home clock when away | PLANNED | |
| V4-21 | Time and clock: three extra zones with labels, world clock with order | PLANNED | |
| V4-22 | Time and clock: time format, date format, week start | PLANNED | |
| V4-23 | Time and clock: working hours, reminders follow local time | PLANNED | |
| V4-24 | Notifications: Focus, people in Focus, start by itself, mailbox in Focus, repeat senders | PLANNED | |
| V4-25 | Notifications: pause, quiet hours, VIP only | PLANNED | |
| V4-26 | Notifications: priority on top, new mail sound, meeting reminders, security always on | PLANNED | |
| V4-27 | Appearance: eye comfort, level, schedule, greyscale after hours | PLANNED | |
| V4-28 | Appearance: text size, transitions, slim sidebar, running light, icon tiles | PLANNED | |
| V4-29 | Privacy: record and tips on the page | PLANNED | |
| V4-30 | Privacy: location and device details removed from photos sent | PLANNED | |
| V4-31 | Privacy: read receipts and tracking pixels really followed by the mail reader | PLANNED | |
| V4-32 | Drift and schedule: Cancel on a scheduled change | PLANNED | |
| V4-33 | Setting history: Receipt checked on this device by the kernel | PLANNED | |
| V4-34 | AI settings last, Coming soon | PLANNED | |

## Web pages read on 24 Dec 2026 (settings seen, own words, nothing copied)
Google Clock help, Google Workspace Updates 25 Sep 2026 (three time zones in Calendar), Slack time zone help, Huawei dual clocks, Outlook time zone and calendar settings, Apple date and time (HT203483),
Google Calendar settings, Huawei eye comfort and privacy pages, iPhone notifications and Focus guides, Android Modes and Digital Wellbeing help. 10 searches, 14 useful pages.
