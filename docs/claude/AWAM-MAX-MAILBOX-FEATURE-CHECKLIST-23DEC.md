# Business Max mailbox: checklist of the approved demo v3 (his 23 Dec 2026 00:05 word)

His words: "YEH JO PEHLE WALAY PACKAGES MAIN FEATURES HAIN WOH INTACT RAKHO BAKI DEMO V3 APPROVED HAI. GATES KO LIST DO DEMO V3 KA AUR RULES READ KERO AUR EK EK CODE LIKHO." and 00:19: "EK EK WORD KO MATCH KERO KE DEMO V3 AYA HAI AUR PEHLE WALAY FEATURES INTACT RAHY GAY".

SIDE: AWAM. Phase P10, the mailbox look AW4, Business Max only. Approved demo (preserved, never edited): docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-MAILBOX-DEMO-V3-APPROVED-PRESERVE-23DEC.html.

Rule of this list: one line per part of demo v3. IN CODE lines carry a gate id that the gate finds in the code. PLANNED lines have no gate id until their code exists.

## Slice 1 (IN CODE, written and tested, not installed)

- MBX-1 Starred view (only starred mail, never Trash or Spam). server/rust/dnsauth_core.rs max_view_filter, dnsauth_glue.rs max_mailbox. Gate BL-AWAM-AUTH-274.
- MBX-2 All Mail view (everything except Trash, Spam, Drafts). Gate 275.
- MBX-3 Scheduled view (mail with a send time still ahead). Gate 276.
- MBX-4 OLD PACKAGES INTACT, server: every other folder of mail.threads is handed to the old road (mailx) word for word. Gate 277.
- MBX-5 Business Max only: every other package gets 403 from the Max doors. Gate 278.
- MBX-6 Rail: Inbox, Starred, Snoozed, Sent, Drafts first; More / Less opens Scheduled, All Mail, Assigned to me, Waiting, Archive, Spam, Trash. src/lib/ia.ts, MailRail.tsx. Gate 279.
- MBX-7 OLD PACKAGES INTACT, screen: mailFoldersFor gives Basic and Pro and Business exactly their old lists; the Max views are never in them. Gate 280.
- MBX-8 Create new label (name rule 1 to 40 characters, no double name). MaxLabelTools.tsx, door mail.max.labels.create. Gate 281.
- MBX-9 Manage labels: Rename and Remove (the mail itself is never removed). Doors mail.max.labels.rename and .delete. Gate 282.
- MBX-10 Select menu: All, None, Read, Unread, Starred, Unstarred, with "N selected". MaxListBar.tsx, src/lib/max-mailbox.ts pickIds. Gate 283.
- MBX-11 Refresh with "Up to date.". Gate 284.
- MBX-12 More menu: Mark all as read, Mark as read, Mark as unread, "Select messages to see more actions". Door mail.max.read (own company only, at most 200). Gate 285.
- MBX-13 A box on every row (hidden on a phone, as in the demo) and the star (the star already existed). ThreadList.tsx. Gate 286.
- MBX-14 File chip under a mail that carries a file. Gate 287.
- MBX-15 Phone and tablet: the three Max views are offered above the list (the rail is hidden there). Gate 288.
- MBX-16 A typed Max view on another package shows "This page is not part of your plan". src/lib/plan-surface.ts. Gate 289.
- MBX-17 Tests: src/lib/max-mailbox.test.ts, Rust dnsauth tests. Gate 290.
- MBX-18 Installer: dnsauth needs mailx (plain FAIL line otherwise). Gate 291.

## Planned (no code yet, in this order)

- MBX-P1 Compose: ONE lock switch (Lock when possible, Always lock, Lock off), sending subject and files to mail.pqc.lock; every old compose part stays (language, templates, version history, follow-up, held 30 seconds, schedule send, emoji, word count).
- MBX-P2 N2: "This mail is locked", "Open this mail", "Opened on this device".
- MBX-P3 Purchases and Important folders: need new SQL E263 (the thread table has no column for them today).
- MBX-P4 Manage subscriptions with one-press Unsubscribe: needs E263 and the incoming mail reader to keep the sender's unsubscribe address.
- MBX-P5 "N new" count on Primary, Promotions, Updates: the chips live in src/routes/app.mail.$folder.tsx (CORE FREEZE), his own unfreeze words needed.
- MBX-P6 Storage card (250TB shared storage is part of Business Max).
- MBX-P7 The three-pane Max look of the demo (reader beside the list, phone bar and round button): the page file is CORE FREEZE, his own unfreeze words needed.


## 23 Dec 2026 01:2x PKT: MBX-P1..P7 ARE NOW CODE (his 00:37 word "SAB PE NFREEZE HAI MERI HAAN", 01:12 word "JO VAADA KIYA HAI ... SAB MILE GA")
- MBX-P1 IN CODE: one lock switch in compose (LockSwitch.tsx, compose-lock.ts, ComposeStudio.tsx), Premium and Max only, subject and files go to mail.pqc.lock. Gate BL-AWAM-AUTH-294..296.
- MBX-P2 IN CODE: N2, a locked mail opens on this device inside the one Rust WASM kernel (module mailkey@1, kernel 0.31.0; LockedMailBody.tsx, mail-device-key.ts). Gate 297..300.
- MBX-P3 IN CODE: Purchases and Important (E263 signal, flag door, Rust dnsauth doors, rail folders). Gate 301, 302.
- MBX-P4 IN CODE: Manage subscriptions with one-press Unsubscribe (E263 table and door, MaxSubscriptions.tsx). Gate 303, 304.
- MBX-P5 IN CODE: "N new" on Primary, Promotions, Updates (mail_max_counts263, MaxMailbox.tsx). Gate 305, 306.
- MBX-P6 IN CODE: storage card "X of 250 TB", pool from package_fact (mail_max_storage263, MaxMailbox.tsx). Gate 307, 308.
- MBX-P7 IN CODE: the three-pane demo v3 look (MaxMailbox.tsx, max-mailbox-css.ts; the route renders it only for Business Max, every other package keeps its old screen). Gate 309, 310.
- MAX CARD PROMISES: mail_max_promise263 reads every Max card line from the data that keeps it; CHECK_E263 fails if one has no data. Gate 311. Signed heads 312, property sweep 313.
- NEW SQL FILE OF THIS PHASE: docs/cursor-work/sql/E263_max_mailbox_views.sql with docs/cursor-work/sql/CHECK_E263.sql (MBX-P3..P6, the Max card promises, signed heads).
- NEW KERNEL MODULE OF THIS PHASE: web-wasm/src/mailkey.rs (mailkey@1, MBX-P2).

## Compose window look (his 23 Dec 2026 01:46 word): IN CODE
- MBX-C1 Every package: the compose window is a solid colour (ComposeOverlay bg-popover); the page behind no longer shows through. Gate id BL-AWAM-AUTH-314.
- MBX-C2 Every package: the send bar is solid, no glass (ComposeStudio bg-popover). Gate id BL-AWAM-AUTH-315.
- MBX-C3 Business Max: the compose takes the clean founder pattern (rows with the label on the left, borderless fields, message without a box, solid footer, blue Send), CSS in max-skin-pure.ts maxComposeCss. Gate id BL-AWAM-AUTH-316.
- MBX-C4 Every compose feature stays (test compose-look.test.ts). Gate id BL-AWAM-AUTH-317.

## Business Max compose, founder-inspired window and world compose features (his 23 Dec 2026 01:55, 01:57, 01:59, 02:06 words)
- MBX-C5 The compose is its own window: drag by the title, resize from the edges and corners, minimise, maximise, the size is remembered (src/components/app/mail/max/MaxComposeWindow.tsx, src/lib/max-compose-window.ts). Gate id BL-AWAM-AUTH-318.
- MBX-C6 Rich text with bold, italic, underline, lists, code, quote and links, through an allow-list in the browser (src/lib/rich-mail-pure.ts, MaxRichBody.tsx) and again on the server (mail_html_clean in server/rust/mail_glue.rs). Gate id BL-AWAM-AUTH-319.
- MBX-C7 Send later in one press: Later today, Tonight, Tomorrow, Monday, Custom (src/lib/schedule-presets.ts). Gate id BL-AWAM-AUTH-320.
- MBX-C8 Discard asks once more and removes the saved draft (mail.drafts.delete). Gate id BL-AWAM-AUTH-321.
- MBX-C9 Forgotten attachment reminder (src/lib/compose-checks.ts). Gate id BL-AWAM-AUTH-322.
- MBX-C10 The formatted part rides the 30 second undo hold: SQL E264 (docs/cursor-work/sql/E264_mail_rich_html_hold.sql, CHECK_E264.sql): column body_html with CHECK and ENABLE ALWAYS wall, SHA-256 AND SHA-512 stamped by the database, per-company formatted-mail ledger (stored, sent, undone, cleaned), receipt for the sender, signed heads door, repair door dry run, drift census, DDL guard. Gate id BL-AWAM-AUTH-323.
- MBX-C11 Shimmer send: a light runs across the card, then it flies out; the 30 second Undo note stays (ComposeOverlay.tsx, max-skin-pure.ts). Gate id BL-AWAM-AUTH-324.

## His 23 Dec 2026 02:18 list (in code, not installed)
- MBX-C12 Look-alike (spoof) warning and outside-company banner in the Max compose (compose-checks.ts lookalikeOf, outsideRecipients; MaxComposeGuards.tsx). Gate ids BL-AWAM-AUTH-325, 326.
- MBX-C13 Internal notes [[note: ...]] removed from the words and the formatted part on send (stripNotes in withHtml and the lock text). Gate id BL-AWAM-AUTH-327.
- MBX-C14 Lock state for each recipient (key found / no key; "always lock" says it will not be sent), asked from mail.pqc.lookup, at most 20 people. Gate id BL-AWAM-AUTH-328.
- MBX-C15 The same draft open in another tab of this browser is named (BroadcastChannel); other devices: not covered. Gate id BL-AWAM-AUTH-329.
- MBX-C16 Company footer (legal words): E264 table mail_company_footer264, door mail_footer_set264 (owner or admin, dry run first), get door, SHA-256 AND SHA-512 history chain; the engine adds it after the hold (with_footer), never inside a lock; shown read-only in compose. Gate ids BL-AWAM-AUTH-330, 331.
- MBX-C17 Send-later times show the time zone (zoneLabel). Gate id BL-AWAM-AUTH-332.
- Already in code before: forgotten-attachment reminder, undo send 30 s hold, From row, rich text, send-later presets.
- NOT in code: the "/" block palette (tables, callouts, checklists), chunked upload above the current limit, S/MIME and PGP badges, a no-reply nudge after 3 days, a screen to set the footer (the door exists).

## 23 Dec 02:5x (codes mein hai, install baqi)
- MBX-C18 runner stops on a text FAIL row — `docs/cursor-work/server/sql-run.sh` (BL-AWAM-AUTH-333)
- MBX-C19 no client write right on the scheduled hold — `docs/cursor-work/sql/E264_mail_rich_html_hold.sql` (BL-AWAM-AUTH-334)
- MBX-C20 3 day no reply door — `docs/cursor-work/sql/E264_mail_rich_html_hold.sql` (BL-AWAM-AUTH-335)
- MBX-C21 nudge door in the engine — `server/rust/dnsauth_glue.rs` (BL-AWAM-AUTH-336)
- MBX-C22 footer set door, Business Max — `server/rust/mail_glue.rs` (BL-AWAM-AUTH-337)
- MBX-C23 footer screen — `src/components/app/mail/max/MaxFooterSettings.tsx` (BL-AWAM-AUTH-338)
- MBX-C24 nudge strip — `src/components/app/mail/max/MaxNudges.tsx` (BL-AWAM-AUTH-339)
- MBX-C25 slash block menu — `src/lib/slash-blocks.ts` (BL-AWAM-AUTH-340)
- MBX-C26 S/MIME and PGP badges — `src/lib/mail-security-badges.ts` (BL-AWAM-AUTH-341)
- MBX-C27 upload over WebTransport — `server/rust/attachup_glue.rs` (BL-AWAM-AUTH-342)
- MBX-C28 every part checked with SHA-256 — `server/rust/attachup_glue.rs` (BL-AWAM-AUTH-343)
- MBX-C29 chunked upload from Business only — `server/rust/attachup_core.rs` (BL-AWAM-AUTH-344)
- MBX-C30 installer joins /wt/upload — `docs/cursor-work/server/rust-engine-install.sh` (BL-AWAM-AUTH-345)
- MBX-C31 browser sends parts over QUIC — `src/lib/chunked-upload.ts` (BL-AWAM-AUTH-346)
- MBX-C32 Basic and Pro keep the single upload — `src/lib/mail-attachments.ts` (BL-AWAM-AUTH-347)
- MBX-C33 ambient light behind the content — `src/lib/max-skin-pure.ts` (BL-AWAM-AUTH-348)
- MBX-C34 per part SHA-256 AND SHA-512 manifest — `docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql` (BL-AWAM-AUTH-349)
- MBX-C35 RFC 9162 root of the parts — `docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql` (BL-AWAM-AUTH-350)
- MBX-C36 company chain of uploads — `docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql` (BL-AWAM-AUTH-351)
- MBX-C37 signed heads only grow — `docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql` (BL-AWAM-AUTH-352)
- MBX-C38 Business and above send in parts — `docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql` (BL-AWAM-AUTH-353)
- MBX-C39 receipt with inclusion proof — `docs/cursor-work/sql/E265_attach_parts_manifest_merkle.sql` (BL-AWAM-AUTH-354)
- MBX-C40 engine records each part with both hashes — `server/rust/attachup_glue.rs` (BL-AWAM-AUTH-355)
- MBX-C41 head signed Ed25519 AND ML-DSA-65 — `server/rust/attachup_glue.rs` (BL-AWAM-AUTH-356)
- MBX-C42 engine recomputes the root — `server/rust/attachup_glue.rs` (BL-AWAM-AUTH-357)
- MBX-C43 Rust root equals SQL root — `server/rust/attachup_core.rs` (BL-AWAM-AUTH-358)
- MBX-C44 browser kernel recomputes the root — `src/lib/attach-manifest.ts` (BL-AWAM-AUTH-359)
- MBX-C45 browser checks both head signatures — `src/lib/attach-manifest.ts` (BL-AWAM-AUTH-360)
- MBX-C46 upload stops on a manifest mismatch — `src/lib/chunked-upload.ts` (BL-AWAM-AUTH-361)
- MBX-C47 attachup needs attach and ansign — `docs/cursor-work/server/rust-engine-install.sh` (BL-AWAM-AUTH-362)
- MBX-C48: attachup_core.rs std only (own SHA-256, FIPS 180-4 vectors), passes the installer's standalone rustc test (BL-AWAM-AUTH-363, 364).
- MBX-C49: E265 joined with E264 inside E265: attach_mail_census265, attach_mail_drift265, attach_mail_audit265; E265 refuses without E264 (BL-AWAM-AUTH-365, 366).
- MBX-C50: CHECK_E265 rows for the join (BL-AWAM-AUTH-367).
- MBX-C51: Max cinematic colours demo A/B/C (demo only, code after his word) (BL-AWAM-AUTH-368).
- MBX-C52: approved demo v4 preserved; the real Max look carries the original demo v4 (ground, vignette, aurora strengths behind the content, header running light, amber rim only on the bottom edge) (BL-AWAM-AUTH-369, 370, 372).
- MBX-C53: pricing matrix row for the large attachment upload, Business packages, Coming soon until the engine install is seen live (BL-AWAM-AUTH-371).
- MBX-C54: attachup_glue.rs owns() and dispatch() for the installer's rpc hook (build error E0425 of his 04:10 log) (BL-AWAM-AUTH-373).
- MBX-C55: the real Max mailbox shows the demo v4 ground and aurora (the app shell no longer paints a solid colour over them), the storage bar always shows its start, the Storage update card shows again (BL-AWAM-AUTH-374).
- MBX-C56: storage bar moves in whole 1 percent steps (1 percent = 2.5 TB of 250 TB), no fill below 1 percent; Max top bar in the founder Dual-OS Command Bridge colours (#1a2748, #2c4f93, #4a3a9a, rgba(11,13,18,.92), blur) (BL-AWAM-AUTH-375, 376).
- MBX-C57 (his 23 Dec 04:44 word) The Max top bar wears EXACTLY the founder Dual-OS connection box colours (founder-web dx.css .dx-card glass rgba(18,20,27,.55) with its ::before spotlight radial-gradient(420px circle at 50% -20%,rgba(107,155,242,.16),transparent 60%), border rgba(255,255,255,.085), blur 18px saturate 140%); the violet #4a3a9a glow is removed from the top bar. Gate id BL-AWAM-AUTH-376 re-pointed (as strict). STATE: GREEN 23 Dec 2026 (his WEB paste and live Chrome).
- MBX-C58 (his 23 Dec 04:47 word) Every Max page (Dashboard, Mail, People, Calendar, Work, CRM, Org, Analytics, Domains, Safety, Settings, Billing, Account) wears the Max ground and aurora, not the flat navy #060B19 that Pro also wears: the Max tokens --background rgba(6,11,25,.58) and --sidebar rgba(7,14,32,.62) are frosted; dialogs stay solid #0A1730. Gate id BL-AWAM-AUTH-377. STATE: GREEN 23 Dec 2026 (his WEB paste and live Chrome).
- MBX-C59 (his 23 Dec 05:02 word, demo approved) Max violet glow soft: .50 to .18, saturation 1.05; sapphire, ice and deep blue unchanged. Gate id BL-AWAM-AUTH-378. STATE: seen live 23 Dec 2026 (his WEB paste).
- MBX-C60 The sidebar edge light on Business Max (ice, sky, sapphire, amber, 2 px, 4 s), stops with Reduce motion and the Settings motion switches, own switch in Settings > Appearance > Business Max look. Gate ids BL-AWAM-AUTH-379, 381. STATE: seen live 23 Dec 2026 (his WEB paste).
- MBX-C61 The Max dashboard clock where New email was (its own design, no seconds, follows Auto / 12h / 24h). Gate id BL-AWAM-AUTH-380. STATE: seen live 23 Dec 2026 (his WEB paste).
- MBX-C62 Max compose window: the scroll bar is inset from the right and bottom resize grips, so dragging the size never catches the scroll bar (his 05:17 photo). STATE: in code, not installed.
- MBX-C63 (his 23 Dec 05:18 word) Code and Quote switch off on the second press; Link asks inside the window (no browser pop-up), https or mailto only, Enter never sends. Gate ids BL-AWAM-AUTH-383, 384. STATE: in code, not installed.
- MBX-C64 A smaller browser window shrinks and moves the compose so Send stays visible. Gate id BL-AWAM-AUTH-385. STATE: in code, not installed.
- MBX-C65 (his 23 Dec 05:27 word): Pricing row "Large attachments sent in checked parts that resume" says Included for Business, Business Pro, Premium and Max, because the 20 MB upload was seen live (3 WebTransport parts, virus-checked). Gate id BL-AWAM-AUTH-386.
- MBX-C66 (his 23 Dec 05:27 word): a test mail sent from the Max account did not show in Sent or Scheduled; read-only look mail-send-look.sh prints the held mail state, outbox lines, Sent rows and worker log lines. Gate id BL-AWAM-AUTH-387. OPEN until his paste.
- MBX-C67 (his 23 Dec 05:31 word): the Max mailbox is no longer squeezed into one screen height: on tablet and computer it is at least 920 px tall, the folder rail needs no inner scroll, the mail list is taller, and the page scrolls with the scroll bar on the side (founder mailbox pattern, read only). Gate id BL-AWAM-AUTH-388.
- MBX-C68 (his 23 Dec 05:31 word): "Moving from Gmail, Outlook or Zoho?" and "Import old mail" removed from every mail screen (InboxWelcome, MailRail, MaxMailbox); the Integrations "Copy my mail" button says Coming soon; /app/import shows the Managed Migration to Anexomail Coming soon page; ImportMailPage stays in its file, unmounted. Gate id BL-AWAM-AUTH-389.
- MBX-C69 (his 23 Dec 05:36 word): pricing Feature Matrix has its own group "Email and attachments": attachment size per package, virus check (all), large files in checked parts (four Business packages), undo send 30 s (all), and the Max compose lines (own window, formatting and send-later, outside and look-alike warnings, company footer by the server and notes removed). Every card names the virus check; the four Business cards name the parts; the Max card names its compose. Gate ids BL-AWAM-AUTH-390, 391.
- MBX-C70 (his 23 Dec 05:44 word "WAJA ROOT SE FIX KERO"): cause read from his look paste: the test address hostflowaibuilder@anexomail.com does not exist on the mail server (550 5.1.1 User unknown) and the old sender stopped at the first refused address, so the right Cc got nothing and the sender saw nothing. Now: compose refuses an unknown address before the hold in plain words; the worker delivers to every accepted address; a "Not delivered" notice from Mail Delivery reaches the sender's inbox naming each refused address. Gate ids BL-AWAM-AUTH-392..394.
- MBX-C71 (his 23 Dec 06:05 word): on tablet and computer the Max folder list sticks at one screen height and scrolls inside itself with its own thin scroll bar; the page scroll bar stays for the inbox side (max-mailbox-css.ts, gate BL-AWAM-AUTH-395).
- MBX-C72 (his 23 Dec 06:05 word "SIRF MOAT AUR WOW"): pricing rows for parts upload, undo send, compose window, formatting, address warnings and company footer taken off the page and the cards; attachment size and virus check stay (gates 371 and 386 re-pointed openly).
- MBX-C73 (found live 23 Dec 06:1x): an empty mail under "Lock when possible" is sent as usual, "Always lock" asks for a message in plain words (compose-lock.ts, gate 396); mail-send-look.sh sections 6 to 8 show the mail server's answer for one outside address (gate 397).
- MBX-C74 (his 23 Dec 06:30 word, the Gmail way, every package): a reply that arrives in a conversation you started brings it back to the Inbox (from Sent or Archive, never out of Spam, Trash or Drafts, never migrated mail) and marks it unread; Sent keeps every conversation you wrote in (mail_threads.has_sent, SQL E263 section 6l, Rust sent_view_path; gates BL-AWAM-AUTH-398..400).
- MBX-C75 (found in live Chrome 23 Dec 06:5x as a buyer): a conversation you started and someone answered shows that person in the mail list (not your own address), every package (SQL E263 section 6l with a one-time repair; gate BL-AWAM-AUTH-401); the hidden page heading of an open mail says "Conversation", never the internal id (AppShell pageHeading; gate BL-AWAM-AUTH-402).
- MBX-C76 (found live 23 Dec 07:1x as a buyer, every package): the Drafts folder lists the drafts you saved (mail_drafts_versions, newest version once, own company and own user; Rust drafts_threads), a draft opens in the writer again with its recipient, subject and text and keeps its id, a sent or scheduled draft leaves Drafts; every empty folder says its own purpose; the page heading says CRM (gates BL-AWAM-AUTH-403..406).
- MBX-C77 (his 07:06 + 07:13 words, every package): thread law (reply stays in its conversation, In-Reply-To and References sent), Gmail conversation view (older one line, newest open, N older messages, Expand all), Show trimmed content, simple mail on the dark pane with Turn on the lights, open flat reader in Max, subject on its own line, no dead chat button. Gate ids BL-AWAM-AUTH-407..413.
- MBX-C78 (his 07:36 words): New email stays fixed at the top of the folder list, the last folder is never cut (room and a soft fade), the thread actions wrap onto a second line with no arrows over the words (every package). Gate ids BL-AWAM-AUTH-414..416. Code, tested, seen as a live preview in my own tab, not installed.
- MBX-C79 (his 08:04 word, option B approved): New email in the top bar left of the search on tablet and computer (Business Max), out of the folder list; the phone keeps the round button; one event opens compose from any page. Gate ids BL-AWAM-AUTH-417..419. Code, tested, not installed.
- MBX-C80 AW-MAILMENU (his 07:52 / 08:04 words, every package): three-dot menu on every message: Reply, Reply all, Forward (of that message), Delete conversation, Mark unread from here (Max door), Report spam, Report phishing, Find mail from this sender, Print (only that message), Message source, Download message (.eml). Gate ids BL-AWAM-AUTH-420..423. Code, tested, not installed. NOT in code: Translate on our own engine (AW-TRANSLATE), filter rules that act on new mail (AW-MAILRULES), deleting one message out of a conversation, Mark unread on the other packages.
- MBX-C81 (his 08:14 word, photo): on the phone the floating New email button covered the mail being read; the phone now takes the approved mobile pattern of the other packages (Pro): a Compose button in the list header, nothing floats over the mail; the Pro mailbox layout itself is untouched (CORE FREEZE 0 changed). Also from the audit of my own code: Find mail from this sender searched for "from:address", which the search turns into nothing (it keeps only letters, digits, @ . - _); it now searches the address; the compose listener no longer re-attaches on every render. Gate id BL-AWAM-AUTH-424. Code, tested, not installed.
- MBX-C82 (his 23 Dec 09:19 word, photo): New email sits in the top bar search row, right beside the search box (option B), never next to the logo; data-ax-beside-search; gate id BL-AWAM-AUTH-442.
- MBX-C83 (his 23 Dec 09:29 and 09:35 words, founder mailbox photo): inside the mailbox New email is the big button at the top of the folder column above FOLDERS, full width, glowing edge, C key, steady while folders scroll; the top bar copy steps aside there and stays beside the search on other pages; gate ids BL-AWAM-AUTH-418 (re-pointed) and 443.
- MBX-C84 (his 23 Dec 10:05 word): Midnight Gold New email fills the whole black area at the top of the folder panel (62 px, edge to edge, over the panel border at the top corners with the panel radius, hairline on the Inbox head line), layered gold light with soft grain, nothing moves; C chip removed; folders scroll in their own box (mxv3-rscroll); approved demo preserved as AWAM-MAX-NEW-EMAIL-CINEMATIC-DEMO-V4-PRESERVE-23DEC.html; gate id BL-AWAM-AUTH-418 re-pointed.
- MBX-C85 (his 23 Dec 10:34 word): New email colour changed from Midnight Gold to Sapphire Night (deep sapphire, ice light top left, warm amber bottom right, amber hairline, ice pen #CFE3FF); size, corners, place unchanged; the inbox header demo of 10:3x was not liked and is not built.
- MBX-C86 (his 23 Dec 10:35 word): the approved search glow of the inbox header demo: sapphire ring on hover, thin gold inner line on focus, search icon turns gold; nothing travels; gate id BL-AWAM-AUTH-444.
- MBX-C87 (his 23 Dec 10:36 word): folder title at the top of the list in style 3 Sapphire Glow (white Sora 600 with a still blue halo) for every folder; Sora loads only with the Max mailbox; gate id BL-AWAM-AUTH-445.
- MBX-C88: royal caps folder title (ivory Sora caps, wide spacing), side lines in the original A logo colours (option 1 silver over steel), Primary underline Steel to Silver; his 23 Dec 10:53 and 11:02 words; gate BL-AWAM-AUTH-446; IN CODE, not installed.
MBX-C89 | his 23 Dec 11:11 word | INBOX folder title letters = style 6 Ice caps (Montserrat 600 15px caps, .3em, #9CCBFF) with the A logo side lines; his 11:13 word: exactly the last demo, so the Steel to Silver underline of MBX-C88 stays; the rest stays as live | code | BL-AWAM-AUTH-446 (re-pointed)
MBX-C90 | his 24 Dec 00:17 word | Business Max dashboard top (approved demo v2): the company's own name and the real "Your day" line; SQL E267_max_dashboard_top.sql (+ CHECK_E267.sql), Rust maxday_core.rs and maxday_glue.rs (door dashboard.max.day); the full line-by-line list is docs/claude/AWAM-MAX-DASHBOARD-TOP-CHECKLIST-24DEC.md (TOP-1..16) | code, not installed | BL-AWAM-AUTH-459..473
