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
