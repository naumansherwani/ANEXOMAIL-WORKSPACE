# CF: CLEAN FOUNDER MAILBOX, FEATURE CHECKLIST (27 Dec 2026, SIDE: FOUNDER, phase Q)

His words (27 Dec 05:28): "MERE INBOX MAIN KAL KO MAIL AYE GI PROFFESSSIONAL COMPANIES KI ... GAMIL KI TARAH MERA SAAF SUTHRA HONA CHAIYE HAIN MUJHE MEHSSOS KE YEH MERA HAI AUR SQL MAIN FOUNDER KI INBOX YA KOI BHI KAAM KI LIMIT NAHI HOGI".
His words (27 Dec 05:46): "FOUNDER UNLIMITED HAI WOH JITNI MARZI SPACE LE STORAGE BOX MAIN JAYE GI", "REPORT WALI EMAIL security@anexomail.com ka kaam hai lekin filkal reports ke naam se folder mailbox main bana do ... inbox main sirf kaam ki mails personal and proffessinnal jaye gi gnail ki tarah", "demo waisye banao jaise real screen hoti hai gates ko batao", "blueprint aur backend engine ka kuch nahi ata hai".
His words (27 Dec 05:49): "WEB SEARCH MAIN ADVANCE TECHNOLOLOGY BHI SEARCH KERO AUR SAATH MAIN COLOURS ICONS BHI SHAMIL KERO". His words (05:53): "REPORT KA FOLDER NAHI ADD KIYA HIA?" (it was hidden low in the list). His words (05:54): "REPORTS KO END PE RAKHO AUR YEH ICON REPORTS KA COLOURS BANAO AUR LOGO ORIGINAL AB KA BANAO WEB SEARCH SE" (final place: the last folder, after Trash, with its own colour icon).

State: IN CODE since 27 Dec 2026 06:5x by his 06:07 word "DEMO V1 IS APPROVED CODES LIKHO" (all 16 lines found in code by the gate); NOT INSTALLED, NOT GREEN until his install lines and the live look. Demo: docs/claude/anexomail-command-center/admin-desk/demo/FOUNDER-MAILBOX-CLEAN-FOLDERS-DEMO-27DEC.html (sample people, never real data).
Road: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine. Founder code only: awam Max mailbox is the pattern, never an import; Hub code never touched.
E-SERIES to read first: E167, E168, E169, E171, E177, E183, E186, E187, E195, E196; the new SQL E285 stands on top of E169 and E183 (E284 stays kept for K2-21).

| No. | Part | Code file | Must be in the code | What he gets | Taken from |
|---|---|---|---|---|---|
| CF-1 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_views285` | Folders as data: Inbox, Reports, Starred, Snoozed, Sent, Drafts, Important, Scheduled, All Mail, Spam, Trash; Quarantine and Vault stay under Protected; no Purchases, no Manage subscriptions | IANA mailbox attributes, RFC 6154, RFC 8457, RFC 9979; Gmail |
| CF-2 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_route285` | Reports folder: a machine mail is filed there when it arrives, decided in the database by one pure rule | HEY Paper Trail, Zoho Smart Filters (headers only), Outlook Focused |
| CF-3 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_reports_sweep285` | The monitor mails already in the Inbox move to Reports, dry run first, nothing deleted, one signed ledger line | Tuta reapply rules, Yandex apply to existing mail |
| CF-4 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_sender_rule285` | Block sender in one click, and Always send to Reports or Inbox for a sender, with undo | Proton block sender, Apple Categorize Sender, Outlook Always move |
| CF-5 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_bulk285` | One door for many mails: delete, read, unread, star, unstar, important, move, spam; all or nothing, undo by the batch | Gmail toolbar, JMAP keywords RFC 8621 |
| CF-6 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_select_all285` | Select all conversations in a folder, beyond the page | Gmail select all conversations banner |
| CF-7 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_unlimited285` | No limit for the founder on mailbox size, mail count, folders or selection; the 100 row page is only a page | his 27 Dec 05:28 and 05:46 words |
| CF-8 | SQL | docs/cursor-work/sql/E285_founder_mail_clean_folders.sql | `fmail_folder_ledger285` | Every filing, rule and bulk act in a SHA-256 AND SHA-512 chained record; forced RLS, ENABLE ALWAYS walls, DDL guard, drift census, selftest with refusals | SQL SUPER ADVANCE LAW |
| CF-9 | Rust | server/founder/src/fmail_folders.rs | `machine_mail` | Header facts at arrival (Auto-Submitted RFC 3834, List-Id RFC 2919, List-Unsubscribe RFC 8058, own monitor address), never the content | Zoho headers rule, RFC 3834 |
| CF-10 | Rust | server/founder/src/fmail_folders.rs | `bulk_ep` | Signed founder doors for views, bulk, rule, sweep over WebTransport primary, HTTP/3 fallback | ONE TECHNOLOGY THREE SIDES |
| CF-11 | Screen | founder-web/src/mail_folders_pure.ts | `selectKind` | Select menu All, None, Read, Unread, Starred, Unstarred; tri-state checkbox; Ctrl+A; Shift range | Gmail, WAI-ARIA APG checkbox and grid, Tuta multi-select |
| CF-12 | Screen | founder-web/src/MailFolders.tsx | `MailFolders` | The folder list with its icons and the founder's own colours, Reports the last folder after Trash with its own original colour icon (his 05:54 word) | his photo, Petal Mail minimal list |
| CF-13 | Screen | founder-web/src/MailBulkBar.tsx | `MailBulkBar` | Bar for the chosen mails with Undo | Gmail toolbar |
| CF-14 | Screen | founder-web/src/mail_pure.ts | `is not on this device` | A mail whose key is not in this browser says so in plain words, never 'does not verify'; a really broken seal keeps its warning | found live 27 Dec 05:2x |
| CF-15 | Screen | founder-web/src/MailNewsletters.tsx | `MailNewsletters` | Newsletters in one place inside All Mail, unsubscribe by RFC 8058 on click; no Manage subscriptions item in the sidebar | Proton Newsletters view |
| CF-16 | Script | docs/cursor-work/server/expiry-watch/anexomail-expiry-watch.py | `security@anexomail.com` | Monitor and certificate programs send their report to security@ (Hub) and carry Auto-Submitted: auto-generated, so anything that still reaches the founder goes to Reports | his 05:46 word |

## WEB SEARCH (27 Dec 2026): 23 searches, 59 pages opened, 55 with useful content
Honest count: 59 pages, from about 30 different sites; not 50 different sites. Four gave little: Yandex letter-works, Google 15263077, Huawei UK 15819360, RFC 8621 (read in part).
- Proton (newsletters view, block sender, categories, blog), It's FOSS on Proton: one place for lists, one click block.
- Tuta (inbox rules, spam filter, hidden features, organising, how-to, signatures, post-quantum page: X25519 with Kyber-1024), AlternativeTo.
- Google (toolbar, right-click menu, sender rules, design update), 9to5Google Material 3 (one rounded container, filled buttons), Incogni and groovyPost (select all, the banner).
- Huawei Petal Mail (features, manage emails), Huawei Central, XDA (minimal menu: Inbox, Starred, Draft, Sent, Trash, Spam).
- Microsoft Focused Inbox, Sweep, organise; Apple iCloud categories, 9to5Mac Categorize Sender; Fastmail; HEY Screener, Feed, Paper Trail; Superhuman (three pages, one on TechCrunch); Spark (three pages); Zoho (three pages); Yandex filters and categories; mailbox.org Sieve; Lifehacker Japan smart folders.
- Standards: IANA mailbox attributes, RFC 9979 (Snoozed, Scheduled, $canunsubscribe), its draft, RFC 8579, RFC 8621, one-click unsubscribe pages (Valimail, Mailgun), Precedence and Auto-Submitted (Suped), WAI-ARIA APG checkbox and grid, arXiv 2612.10319 (hybrid key exchange on incoming mail: the sender must offer the hybrid group first).
- Icons (05:54): Dezeen on the Microsoft 365 icon change, Apple WWDC25 session 220 on app icons, Fluent 2 iconography. The Reports icon is Anexomail's own drawing: two layers, rounded corners, blue to violet, three bars, one green dot.
RULE 52: already ours: X25519MLKEM768 first, ML-DSA-65 signatures (Tuta says its own signatures are classical only). New for this phase: RFC 9979 names, header-only machine mail rule, tri-state select.

## HIS 06:02 WORD (27 Dec 2026)
"ORIGINAL SIGNS IN KO DEKH AWAM KO BHI YEHI SIGNS KO DO LEKIN AWAM SIRF AWAM KA BHI ADD KER LENA ... BAKI YEH DEMO V1 KE CODES KO SAVE KERO MUJHE SIRF IDEA DO KE YEH MAZAEED CINEMATIC KAISE HO SAKTA HAI IDEAS DO 6 AUR 7 SIRF DESIGNS ... YEH MERE SAATH MIX NAHI KERNA HAI"
- Demo v1 kept word for word: FOUNDER-MAILBOX-CLEAN-FOLDERS-DEMO-V1-PRESERVE-27DEC.html.
- Seven cinematic designs, ideas only: FOUNDER-MAILBOX-CINEMATIC-IDEAS-27DEC.html (1 Aurora, 2 Crimson Core, 3 Sky Clock, 4 Director's Focus, 5 Glass Depth, 6 Obsidian and Gold, 7 Constellation). His pick decides CF-12; the founder screen takes the same familiar signs in its own copy.
- Awam folder signs are awam code (src/components/app/mail/MailFolderSigns.tsx), never imported by the founder.

## HIS 06:06 WORD (27 Dec 2026): "ALL REJECTED"
All seven cinematic designs are REJECTED. None of them is built, shown again or mixed into the founder mailbox. The preserved demo v1 is the base until he names a new direction.

## IN CODE (27 Dec 2026, his 06:07 word "DEMO V1 IS APPROVED CODES LIKHO"; his 06:30 word "ONE GO MAIN BANA HAI ... DEMO KE CODES GATES KO DO, WEBSEARCH KA SAB KUCH GATES KO DO")
- SQL: docs/cursor-work/sql/E285_founder_mail_clean_folders.sql (920 lines, one statement install; source docs/cursor-work/sql-src/) and CHECK_E285.sql (15 rows). New arrival door fmail_deliver285 stores AND files in one transaction; the old doors are untouched and proven equal for the ten older folders.
- Engine: server/founder/src/fmail_folders.rs; nine new signed doors: mail/folders, mail/folder, mail/bulk, mail/bulk/undo, mail/rule, mail/reports/sweep, mail/newsletters, mail/unsubscribe, mail/snooze.
- Screen: founder-web/src/MailFolders.tsx, MailBulkBar.tsx, MailNewsletters.tsx, mail_folder_signs.tsx, mail_folders.ts, mail_folders_pure.ts, and the live page MailBox.tsx.
- Scripts: expiry watch and mail certificate reports go to security@anexomail.com and carry Auto-Submitted: auto-generated.
- DECIDED BY CLAUDE, TOLD TO HIM: (1) only OUR OWN machine mail (monitor address, automatic mail of our own domain) is filed in Reports by itself; an automatic mail of another company (a bank notice, a sign-in code, a receipt) stays in the Inbox until he says Always send to Reports, so nothing important can hide; (2) Block sends that sender's mail to Trash, read, so a wrong block loses nothing; (3) Trash is not emptied by a timer: the sentence of the demo "removed for good after 30 days" is NOT shown, because no such timer exists and a screen never promises what the code does not do; (4) Undo takes back only mails that are still where the act left them.

## GREEN (27 Dec 2026 07:1x PKT, his word "YEH HISA GREEN HAI TUM LIVE CHORME SE TASALI KERO")
- LIVE PROOF CF: his pastes 07:06 (CHECK_E285 15 of 15 OK, E179 info none; founder install SPA 200, doors 401, healthz 200; awam WEB same=877; expiry watch and mail certificate to security@anexomail.com) and my live Chrome (folders in his order, Reports last, Protected group; "Touch your key to see it"; Reports dry run "39 older reports are still in your Inbox. Move here"; select menu six choices; Unread chose 43, bar with seven actions; Esc cleared; no sideways scroll). WIRED: YES / REAL: YES. Commits 8065007fa, 9aaa05657, 9b976fc52, 8e73c208d, 63649a735.
- The move of the 39 older reports is his own click ("Move here"); nothing was moved by me.

## NEW LAYOUT DEMO, NO SITE CODE (27 Dec 2026 07:14 and 07:16 PKT, waits for his word)
- His words: "MAIN APNE UI UX SE SATISFIED NAHI HOON MUJHE IS KO THORA UPER LEKE JAO YEH LATKA HUWA HAI", "DEMO BANAO", "IN COLOURS MAIN INTACT RAKHO AUR IS MAIN DESIGN BANAO", "SOCHO EK BUSINESSMAN KA KYA MAILBOX HOGA UI UX".
- Found from his photo: the mailbox floats in the page with empty bands on both sides, an extra name band pushes it down, and the reading side is empty.
- Demo: demo/FOUNDER-MAILBOX-COMMAND-LAYOUT-DEMO-27DEC.html. Starts under the top bar and fills the screen; sidebar collapsed on Mail; name band joined to the top bar; the empty reading side shows what needs him; mail splits Board, Team, Money; a sealed letter opens with one key touch. His folder order, folder signs, select menu and colours stay.
- NOT in the backend yet, told to him: the splits and the "needs you" list. The layout itself needs no new SQL.

## DEMO V2: FIVE DESIGNS (27 Dec 2026 07:21 and 07:24 PKT, waits for his pick)
- His words: "CODES KO PERSERVE KERO YEH DEMO KA LEKIN MUJHE 5 DESIGNS AUR BANAO ALAG ALAG AUR YEH NISHAN LAGYA HAI LINE INTACT RAKHY YEH DESIGN INTACT LIVE CHORME PE DEKHO"; "SAB SAHI HAI MAINAY MOVE KIYA HAI AUR TUMNE SEARCH MAIL WALA BHI NAHI ADD KIYA HAI DEMO MAIN ... DEMO V2 BANAO DEMO 1 CODES PERSERVE KERO".
- Demo v1 preserved byte for byte: demo/FOUNDER-MAILBOX-COMMAND-LAYOUT-DEMO-V1-PRESERVE-27DEC.html (sha256 2f06f0cc37d32abf...).
- LAW FOR THIS SCREEN: the marked line (A mark, ANEXOMAIL, his address, FOUNDER / CHAIRMAN chip) is never removed, joined or redrawn; its look is taken from mailbox.css (.mbx-top, .mbx-brand, .mbx-role) and measured live (62 px high, 16 px corners). Only its width follows the mailbox.
- Demo v2: demo/FOUNDER-MAILBOX-FIVE-DESIGNS-DEMO-27DEC.html: 1 Statement, 2 Front page, 3 People, 4 One at a time, 5 Three lanes. Every design has the Search mail box, his folder order and signs, the select menu, delete with Undo and the key touch.
- NOT in the backend yet, told to him: the Board, Team, Money word (1), the short headlines (2), the needs you and waiting lanes (5). Designs 3 and 4 need the least new backend.
- FOUND LIVE AND FIXED IN CODE (not installed): the folder title sat about 9 px lower than its select box because the page rule .pg h2 (dx.css) reached it; mailbox.css wins again, test mailbox_title_line.test.ts.

## DEMO V3: GLASS MAILBOX IN THE DUAL-OS COLOURS (27 Dec 2026 07:4x PKT)
His 07:36 words: "CINEMATIC EK DESGIN BHI BANAO JIS MAIN MAILBOX COLLAPSE BHI HO YA KUCH SOCHO ORIGINAL YEH DEMO INTACT RAKHO CODES PERSERVE KERO ... YEH DEMO V2 KA LINK DO YEH OPEN NAHI HOTA HAI PURA. DUAL OS WALAY COLORS MAIN BNAO DEMO V3 BILKUL CINEMATIC GLASS YET CLASSIC AND SIMPLE MODERN. V2 DEMO CODES SAVE".
- V2 preserved word for word: demo/FOUNDER-MAILBOX-FIVE-DESIGNS-DEMO-V2-PRESERVE-27DEC.html (sha256 8d9bab8817fd45c8...).
- V2 working copy: the page no longer locks its height (html overflow hidden, 100dvh), so the viewer shows it whole; at least 640 px tall, the page scrolls below that.
- V3 demo/FOUNDER-MAILBOX-GLASS-DEMO-V3-27DEC.html: colours from founder command_center.css (navy #1b2f66, blue #2c4f93 and #4a76c4, violet #6d5bd0 and #4a3a9a, text #eaf2ff and #a7b8d6, teal #5eead4, amber #fbbf24); glass panes with blur and a light along the top edge; slow aurora behind the glass (off for reduced motion); the marked line copied with its own literal values; collapse in three ways: Full, Spine (the list becomes a strip of faces with the unread mark), Reader (folders and list fold away, the letter takes the whole width), folders alone fold to icons ([ key), \ key cycles the layout; the empty reader shows the Command Center ring with the real unread count; search, select menu, bulk bar, Delete with Undo, Move, sealed letter, reply box and compose kept; phone and small tablet one pane at a time with folder chips.
- Not in the backend: nothing new is needed for V3; the layout choice lives in this browser only.

## DEMO V4: THE STATEMENT IN DUAL-OS GLASS (27 Dec 2026 08:1x PKT)
His 07:57 and 08:01 words: "MUJHE UPER JO MAILBOX YEH NAHI LIKE KIYA HAI MUJHE SIDE WALA PASAND HAI ... IMAGE 2 KA SEARCH AR COLORS I LOVE IT FULL SPINE WALA CONCEPT I LOVE IT AB MUJHE STATEMENT WALA AUR YEH WALA DONO KO MILA KE SOCHO ... JO MERA ORIGINAL WALA COMPOSE KI WINDOW ATI HAI USE KO CODES MAIN INTACT RAKHO USE KO NO TOUCH ... DEMO V3 CODES SAVE KERO"; "STATEMENT WALA MUJHE PASAND HAI LEKIN UPER JO INBOX LINE MAIN KIYA HAI WOH NAHI PASAND HAI".
- V3 preserved: demo/FOUNDER-MAILBOX-GLASS-DEMO-V3-PRESERVE-27DEC.html (sha256 602e1fe9700da25d...).
- V4: demo/FOUNDER-MAILBOX-STATEMENT-GLASS-DEMO-V4-27DEC.html. LIKED AND KEPT: the marked line, the statement rows, the V3 search and colours, Full / Spine / Reader. REMOVED: the folder line on top, the folder title beside the search, the icon-only folder strip.
- New behaviour: opening a mail in Full folds the statement into Spine, closing it unfolds; Spine shows name, time and subject, not faces only; Reader has previous and next.
- COMPOSE LAW: his compose window (MailCompose.tsx, its CSS, the inline reply panel) is never changed by the redesign. The demo shows the live component's own markup and rules.
- Not in the backend: the Board / Team / Money words at the end of a row are sample only.

## DEMO V5: ONE JOINED SURFACE, STATEMENT COLOURS WITH V4 LIGHT (27 Dec 2026 08:3x PKT, waits for his word)
His 08:21 words: "STATEMENT WALA IMAGE MUJHE PASAND HAI AUR COLOURS BHI MUJHE STATEMENT WALAY PASAND HAI ... SEARCH BAR KO WAHIN RAKHO JAISE STATMENT WALA HAI SIZE HAI LEKIN CENTER MAIN RAKHO ... INBOX SIDE PE JO BANA HAI USE KO UPER LEKE JAO ... MAIL PE CLICK KERUN MUJHE ACHA KHASA WIDTH ... V4 KE COLORS AUR AJJ KE ORIGINAL COLOURS KO MILE KA BANAO DEMO ... FULL AUR READER RAKHO SPINE KO NAHI RAKHO ... V4 DEMO CODES SAVE KERO".
- V4 preserved: demo/FOUNDER-MAILBOX-STATEMENT-GLASS-DEMO-V4-PRESERVE-27DEC.html (sha256 336b973278d848ef...). Its look is locked for the Hub: docs/claude/HUB-MAILBOX-GLASS-DESIGN-LOCK-27DEC.md.
- V5: demo/FOUNDER-MAILBOX-JOINED-STATEMENT-DEMO-V5-27DEC.html. Folders, search and statement are one surface; the folders start right under the marked line; the search is 400 px, in the centre, in the same line as the folder name, so the statement starts higher; ground colours of the live founder screen, V4 light only on the search ring, New mail, the chosen folder, unread mark and the layout switch.
- Spine is gone. A mail opens in the place of the statement at full width; Reader hides the folders as well.
- The marked line and his compose window are unchanged. Board / Team / Money are sample words, not in the backend.

## DEMO V6 (27 Dec 2026 08:3x PKT, his 08:29, 08:31, 08:34 words; demo only, not built)
- V5 approved by his word ("SAB KUCH BEST HAI V5 APPROVED HAI"), kept word for word: FOUNDER-MAILBOX-JOINED-STATEMENT-DEMO-V5-APPROVED-PRESERVE-27DEC.html.
- V6 FOUNDER-MAILBOX-SEARCH-IN-BAND-DEMO-V6-27DEC.html: Search mail sits in the centre of the ANEXOMAIL line (400 px wide, as in his first V6 picture; 320 px up to 1240, 240 px up to 1000, own row on a phone).
- Scroll bar: the founder's own rule (founder-web/src/styles.css: hidden until the pointer is over a list, then blue), with a soft glow in the middle that fades to both sides.
- Collapse: the app sidebar folds to its signs, and the folders fold to their signs with a "Fold folders" button (unread count stays as a small badge; remembered on this device).
- Shimmer: the founder sidebar edge light copied from founder-web/src/cinema.css (.sb::after, sbtravel) runs on the sidebar edge and on the folders edge, nothing under the text; stops when the device asks for less motion.
- His compose window and the marked line look unchanged.
- 08:4x his words "V6 IS APPROVED SIRF SHIMMER NOT LIKE IT": the shimmer is removed from the folders edge and kept on the sidebar edge; the folders list no longer scrolls on a 730 px high screen (the edge light made it twice as long) and the Fold button no longer covers Quarantine (now a small button beside New mail); Reader with folded folders now takes the whole width; the search sits 5 px lower with a very faint light line down to the mailbox (his 08:43 word).

## DEMO V7 (his 27 Dec 08:55, 08:58 and 09:02 words)
- His words: "YEH JO ORIGINAL KE CODES HAI IN KO INTACT RAKHO ... SEARCH BAR ORIGINAL WALA COLORS STATIC MAIN AUR DEMO V6 WALA HOGA JAB CURSOR CLCIK HOGA"; "YEH DEMO V6 CODES PERSERVE KERO BHUT KUCH LENE HAI MAINAY HUB KELIYE ... NEW MAIL COMPOSE WALAY COLOURS HUB KO JAYE ... FOUNDER KA ORIGINAL COLOURS HAI NEW MAIL COMPOSE WALA INTACT RAHAY GA"; "YEH DOUBLE COLORS BURA LAGH RAHA HAI KHUDI DEKH LO FAISLA KERO".
- V6 kept word for word: FOUNDER-MAILBOX-SEARCH-IN-BAND-DEMO-V6-APPROVED-PRESERVE-27DEC.html (sha256 ccea865c869ea00c...). RESERVED FOR THE HUB: the V6 New mail button colours (linear-gradient 135deg #4a76c4 to #6d5bd0, shadow rgba(109,91,208,.3)) and other V6 parts he picks later.
- V7 = V6 with: search at rest = the founder's own box (mailbox.css .mbx-sin, .mbx-glow idle ring); on click = the V6 colours only, the ring off (one glow, his 09:02 word); the founder search list under it (Searched inside your browser, is:unread, has:file, is:starred, is:thread) that really filters; New mail = the founder's own button (.mbx-new + .sa-navy + .mbx-glow idle); the sidebar word mark = the founder .wm (gradient letters, WORKSPACE spread). Backup branch of the founder code before the real build: backup/founder-before-mailbox-v7-20261227.
- 09:09 his word "YEH DEMO 7 SAVE KERO GATES KO DO YEH APPROVED HAI": V7 APPROVED, kept word for word as FOUNDER-MAILBOX-SEARCH-GLOW-DEMO-V7-APPROVED-PRESERVE-27DEC.html (sha256 c3404515c622ce03...), locked by the gate check FOUNDER MAILBOX V7 APPROVED (in GATE FOREVER). The real founder mailbox is built from V7; MailCompose untouched.

## V7 IN REAL CODE (his 27 Dec 2026 09:58 words: "founder ke demo jo approved hai use ke codes likho sirf ui ux change huwa ai founder ka baki sab kuch same hai use ko connenct ker do existing ke saath founder ka")
- founder-web/src/mailbox_v7.css (new, every rule under .mbx.v7) and founder-web/src/MailBox.tsx: the search moved into the top band (founder box at rest, V7 colours and one glow on click, the faint line down, the / key); one joined surface; a mail opens in the place of the list; Full / Reader (Reader hides the folders); Fold folders to icons with count badges; statement rows on laptop and tablet, the phone row unchanged; the founder scroll bar with a soft glow. Every door, folder, bulk action, Undo, key, live feed and the compose window are the existing code, untouched. Test founder-web/src/mailbox_v7.test.ts. Backup branch backup/founder-before-mailbox-v7-20261227.
