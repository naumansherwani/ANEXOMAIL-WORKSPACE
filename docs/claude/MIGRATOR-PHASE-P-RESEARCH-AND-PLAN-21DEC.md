# Migrator (phase P): research, gaps of the old code, the Anexomail design, and the list given to the gates

SIDE: AWAM. Rows 10 and 11, the order of 21 Dec 2026 (rec913): 1 migrator (phase P), 2 P8 closing items, 3 row 12 domain work, 4 Org.
No new phase number: Folder 8, phase P Managed Move-In (R4-11). Name proposal AW-MIGRATOR (to avoid the clash with the Polar sub-phases P1..P8) waits for his word.

His words (21 Dec 2026):
- 20:56 "migrator YEH NEXT HAI YAAD RAKHO"
- 21:10 "LIKHO CODES RESEARCH KERO DEMO MAIN KYA THAY CODES READ KERO, AUR IS MAIN KYA MSSING THA PURI DETAIL READ KERO REPO MAIN OLD CODES READ KERO GATES KO BATAO IS MAIN KYA AYE GA"; "JO BHI LIKHO OLD SQL READ KERO DUNIYA KA ADVANCE SQL LIKHO"
- 21:16 "WEBSEARCH KI COPY NAHI LENI HAI BALKAY HUMNE INSPIRATION LENI HAI LEKIN ORIGINALITY ANEXOMAIL KI HOGI JO KE DUNIYA KI BEST HOGI JAPAN, CHINA, EUROPE SAB DEKHO PHIR SARI INFORMATION GATHERED KERO REPO MAIN LIST BANAO RULE 52 KI ADVANCE TECHNOLOGY ADD KERO PHIR GATES KO DO LIST GATES VERIFY KARAY GA"
- 21:26 "COMMIT SE PEHLE CODES REVIEW KERO AGAR KOI BHI LOOPHOLE MILE SEEDHA AUTOFIX KERO"

## 1. What already existed (read line by line, kept intact)

| Part | File | What it does | Gap found |
|---|---|---|---|
| Copy engine | server/rust/mig_core.rs, mig_imap.rs, mig_mime.rs, mig_run.rs, mig_glue.rs (G30, Oct 2026, installed) | Read-only IMAP (EXAMINE, BODY.PEEK), SHA-256 evidence chain, provider presets, SSRF guard, resume by UIDVALIDITY and UID, app password in memory only | G1 no OAuth (Microsoft 365 can not be read); G2 attachment FILES not copied; G5 the EXISTS count of EXAMINE is thrown away (mig_run.rs `let (validity, _exists)`) |
| Walled garden | docs/cursor-work/sql/E35_migration_walled_garden.sql | The ONLY road a migrated mail takes (migration_ingest, one-use token), per-session chain and seal, dedupe by Message-ID | G3 no contacts, no calendars; G4 no pass idea (before / after the domain switch) |
| Move-In tables | sql/phase37_movein_ops.sql, phase38, phase40, E251-E254 | movein_mailboxes with counts and a result, the 11 steps, signed stage receipts | **G6 nothing ever wrote a row into movein_mailboxes**; no link deal -> mailbox -> copy; no staff queue; **G7 LOOPHOLE: movein_transition('data_verified') passed when the list was EMPTY** |
| Hub demo | admin-desk/demo/HUB-M5-MANAGED-MOVEIN-CARD-DEMO-21DEC.html | Counts only, look inside only after the customer's passkey | the staff queue per move was "needs the migrator" |
| Plan | docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md | One engine for self-serve and managed move, no password by e-mail, every count audited | G8 no daily bandwidth plan; G9 no move-level receipt; G10 no post-switch fetch window; G11 no UK GDPR Art. 28 items |

## 2. Research (INSPIRATION only, own words, nothing copied)

Honest count: in the first half of this work 59 pages were read with content (their links were lost when the chat was compacted). On 21 Dec 2026 at about 21:30 PKT the same sources were searched again (20 searches) to get the real links below; the links are from those result lists. Pages that gave only a title are not counted.

### Japan
- LINE WORKS: IMAP migration per user started by an API call; import of external mail by the user. [mail migration IMAP API](https://developers.worksmobile.com/en/docs/mail-migration-imap-create), [import external mail](https://help.worksmobile.com/en/use-guides/mail/settings/import-external-mail/)
- Cybozu Garoon: keep the old server until sending and receiving are confirmed; mbox / eml import. [Migrating Mail Server](https://jp.cybozu.help/g/en/admin/application/mail/migration.html), [メールサーバーの移行](https://jp.cybozu.help/g/ja/admin/application/mail/migration.html)
- Taken as inspiration: start a copy per mailbox; never cut the old server before the new one is proven.

### China
- Alibaba Mail: three ways (batch with passwords, batch WITHOUT passwords where each employee signs in himself, self-service); per-account states incl. "pending user login", "authentication failed", "completed" after quiet days; incremental while in progress. [Mailbox migration](https://help.aliyun.com/en/document_detail/36730.html), [Migration complete](https://www.alibabacloud.com/help/en/alibaba-mail/latest/migrationcomplete), [From Tencent Mail](https://help.aliyun.com/en/document_detail/473489.html), [Email migration FAQs](https://help.aliyun.com/en/document_detail/2878292.html)
- Lark / Feishu: admin migration, what to do when data is missing after migration. [Lark Mail admin migration](https://larksuite.com/hc/en-US/articles/910401651785-lark-mail-administrator-activation-guide), [missing data after migration](https://www.feishu.cn/hc/en-US/articles/033997299851-what-can-i-do-if-some-members-email-data-is-missing-after-email-migration)
- Zoho China article on migration problems. [邮箱迁移](https://www.zoho.com.cn/mail/articles/mailCN.html)
- Taken as inspiration: the customer connects his own mailbox (staff never hold a password); a clear "authentication failed" state.

### Europe (UK, Switzerland, Germany)
- Proton (CH) Easy Switch: time range, newest first, import report, login details deleted after the import. [Easy Switch](https://proton.me/support/easy-switch), [import reports](https://proton.me/support/import-reports)
- Infomaniak (CH): copy external mail by IMAP. [Import external mail data](https://www.infomaniak.com/en/support/faq/837/import-external-mail-data-to-infomaniak)
- IONOS (DE): migration tool, status, delta after the domain move. [IONOS email migration tool](https://www.ionos.co.uk/help/email/email-migration-service/using-the-ionos-email-migration-tool/), [domain transfer and mail](https://www.ionos.co.uk/help/email/email-migration-service/domain-transfer-to-ionos-moving-emails-and-folders-to-an-ionos-email-account/)
- UK ICO / UK GDPR Article 28: a processor acts only on documented instructions and deletes or returns data at the end. [What needs to be in the contract](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/accountability-and-governance/contracts-and-liabilities-between-controllers-and-processors-multi/what-needs-to-be-included-in-the-contract/)
- Taken as inspiration: a report the customer can read; delete what is not needed; a pass after the switch.

### USA
- Microsoft: IMAP migration moves mail only, 35 MB per item, optimizing tips (MX TTL); basic auth retired, OAuth needed for IMAP. [IMAP mailboxes](https://docs.microsoft.com/en-us/Exchange/mailbox-migration/migrating-imap-mailboxes/migrating-imap-mailboxes), [optimizing](https://learn.microsoft.com/en-ie/exchange/mailbox-migration/migrating-imap-mailboxes/optimizing-imap-migrations), [basic auth deprecation](https://learn.microsoft.com/en-us/exchange/clients-and-mobile-in-exchange-online/deprecation-of-basic-authentication-exchange-online), [IMAP with OAuth](https://learn.microsoft.com/en-us/exchange/client-developer/legacy-protocols/how-to-authenticate-an-imap-pop-smtp-application-by-using-oauth)
- Google Workspace: 2,500 MB a day IMAP download; the import report counts imported and failed items and folders that could not be read. [bandwidth limits](https://knowledge.workspace.google.com/admin/gmail/gmail-bandwidth-limits), [import reports](https://knowledge.workspace.google.com/admin/migrate/understand-email-data-import-reports)
- BitTitan MigrationWiz: per-mailbox statuses, statistics per folder, strategies pre-stage then delta. [Statuses](https://help.bittitan.com/hc/en-us/articles/360043039973), [Statistics](https://help.bittitan.com/hc/en-us/articles/360042167494), [Strategies](https://help.bittitan.com/hc/en-us/articles/115015201588)
- Quest: migrated + skipped + other must equal the total; how to find items causing a mismatch. [mismatch](https://support.quest.com/on-demand-migration-for-email/kb/157290/how-to-identify-items-causing-a-mismatch), [migrated + skipped not equal to total](https://support.quest.com/kb/4313574/nm-migration-log-migrated-messages-skipped-messages-not-equal-to-total-messages)
- Fastmail: import per folder with counts. [Import your mail](https://www.fastmail.help/hc/en-us/articles/360058753594)
- Zoho: IMAP migration per user, retry, sync. [POP/IMAP migration](https://www.zoho.com/mail/help/pop-imap-migration.html)
- imapsync and Dovecot: Message-ID dedupe, flags, keep UIDs. [imapsync manual](https://man.archlinux.org/man/imapsync.1.en), [Dovecot migrating mailboxes](https://doc.dovecot.org/2.3/admin_manual/migrating_mailboxes/)
- DNS cutover practice: lower TTL first, final sync after the switch, keep the old system some days. [InMotion DNS migration](https://www.inmotionhosting.com/blog/complete-dns-migration-guide/), [ISC bind-users on MX](https://lists.isc.org/pipermail/bind-users/2023-January/107161.html), [NHI playbook](https://nhimg.org/email-platform-migration-playbook)

## 3. The Anexomail design (original; what nobody in the list does)

1. **Every count is a signed fact.** Every listed mailbox, every tied copy, every folder count and every verdict is a line on the move chain (SHA-256 AND SHA-512, checked by the database); its head is signed Ed25519 AND ML-DSA-65; the customer gets an RFC 9162 receipt his own device checks. None of the researched products gives the customer a signed, checkable migration record.
2. **The database judges, not the worker.** Per folder: source (what the old server said) = copied + already there + too large + failed. The source number is kept once and never changed; the other four are counted from the item rows of the walled garden. A folder the copy planned but never counted is never verified.
3. **Staff never hold the old password.** The customer connects each mailbox on the existing import page; the copy is tied to his move by the database.
4. **The staff queue names no company and no address**: case number, mailbox number, state, clock.
5. **A move can never be called data verified with an empty or unverified list**, and can not jump past that step.

## 4. What is in code now (E255) and what comes next

| # | Feature | In code | Rule 52 |
|---|---|---|---|
| P-1 | Pure rules: states, passes, folder verdict, queue clocks | E255 section 1 | pure, property sweep 1,800 cases |
| P-2 | Move chain SHA-256 AND SHA-512, one writer, verify | E255 section 2 | S, L |
| P-3 | Mailbox list door (owner, paid move, own mailbox, band cap) | movein_mig_mailbox_add255 | L |
| P-4 | Copy tied to its move by itself, never blocks a copy | movein_mig_watch255, movein_mig_link255 | L |
| P-5 | Source count per folder, kept once | movein_mig_folder_report255 | L |
| P-6 | Refresh: per-folder verdict, real counts into movein_mailboxes | movein_mig_refresh255 | S, L |
| P-7 | Staff queue (case + mailbox number + clock) and assign by hash | movein_mig_queue255, movein_mig_assign255 | L |
| P-8 | Customer board, too-large confirmation | movein_mig_board255, movein_mig_large_told255 | L |
| P-9 | Data-verified wall (closes G7) | movein_mig_verified_wall255 | L |
| P-10 | Signed heads and RFC 9162 receipt | movein_mig_head_store255, movein_mig_receipt255 | S |
| P-11 | Drift census, self-audit, DDL guard, selftest, install line | E255 sections 7-11 | L |
| next | Rust: report EXISTS per folder, call refresh, sign heads | planned (Rust step) | S |
| next | Attachment files, contacts (CardDAV), calendars (CalDAV) | planned | |
| next | Gmail daily budget planner, post-switch fetch window | planned | |
| next | Hub staff queue screen | planned (Hub lane, demo first) | |
| his word | Microsoft 365 by OAuth (needs a Microsoft app registration) | not started | vendor law question |
