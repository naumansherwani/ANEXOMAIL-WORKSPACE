# AD86 rescale rule + plain words on the key copy card: FEATURE CHECKLIST (SIDE: AWAM database with the Hub door; phase BL-HUB-RESCALE, under P7 K11.1 LV-13)

His words (26 Dec 2026 02:30 PKT): "BACKNED KA KUCH BH TEXT BANNED HAI TUJHE MALLOM NAHI HAI REMOVE KERO. NO MOCK DATA KA RULE READ KERO. STROAGE BOX KE SAATH CONNECT KERO JAB BHI STORAGE BOX HETZNER RESALE KERNA HO TOH HUB MERA USE KO AUTO ACCEPT KARAY SAMJHAY YEHI HETZNER PE BHI HAI KAL KO MERE PASS USER ZEDIA AYA TOH MAIN STORAGE BOX AUR SERVER KO RESCALE KER SAKTA HOON. TEENO MAIN SQL EK LIKHO OLD SQL SE CONNECT KERO OLD SQL RETIRED NAHI HAI WOH IN KE SAATH MIL KE EK LOHA BANAO DUNIYA KI ADVANCE SQL LIKHO 400+LINES KI ABHI KE ABHI."
(02:36) "WEB SEARCH ADD KERO USE KO SAMNE RAKH KE ADD KERO DUNIYA KI SAB SE ADVANCE SQL LIKHO GATES KO LIST DO, EK EK WORD GATS KO DO." (02:41) "CODES REVIEW KERO DETAIL MAIN KOI BHI LOOPHOLE MILE AUTOFIX KERO".

Files named by this checklist: docs/claude/anexomail-command-center/admin-desk/sql/AD86.sql, docs/claude/anexomail-command-center/admin-desk/sql/checks/AD86-check.sql, admin-desk/sql/AD86.sql, admin-desk/sql/checks/AD86-check.sql, docs/claude/anexomail-command-center/admin-desk/scripts/awam-sql.sh, founder-web/src/desk/desk_keycopy_pure.ts, founder-web/src/desk/DeskKeyCopy.tsx, founder-web/src/desk/desk_keycopy_screen.test.tsx.

R86-1 A bigger server or backup storage of the same identity is accepted by itself (grew). Gate BL-HUB-RESCALE-3.
R86-2 A swap (another server, another box) is never a rescale: held apart, critical. Gate BL-HUB-RESCALE-1.
R86-3 A smaller server disk cannot be (the provider allows only equal or larger): held, critical. Gate BL-HUB-RESCALE-2.
R86-4 After a rescale the Hub shows when the usable space is still the old size; one accepted line when it grows (resized). Gate BL-HUB-RESCALE-4.
R86-5 Every size line chained by SHA-256 AND SHA-512, checked by the database as it is written; walls ENABLE ALWAYS; forced RLS; DDL guard. Gate BL-HUB-RESCALE-5.
R86-6 Only the engine reports, only the Hub reads; identity only as SHA-256 (never an IP, never a sub-account). Gate BL-HUB-RESCALE-6.
R86-7 CHECK file 19 rows; AD84 and AD85 CHECKs still true. Gate BL-HUB-RESCALE-7.
R86-8 The Hub SQL line runs AD86 and prints its PROOF line. Gate BL-HUB-RESCALE-8.
R86-9 No backend word on the card screen: a list the screen test reads. Gate BL-HUB-RESCALE-9.
R86-10 The screen test draws the real card and refuses every backend word. Gate BL-HUB-RESCALE-10.
R86-11 No mock alarms: only signals on now; the 17 watched things under What we watch. Gate BL-HUB-RESCALE-11.
R86-12 Benchmark rows in plain words on the screen; the sealed rows unchanged. Gate BL-HUB-RESCALE-12.

WEB SEARCH (26 Dec 2026, 6 searches, 7 pages read, each one applied):
- docs.hetzner.com/cloud/servers/faq: rescale up and down; disk only equal or larger; CPU type may change; partition grown by hand. -> R86-2, R86-3, R86-4.
- docs.ansible.com hetzner.hcloud server module: the numeric id identifies a server; upgrade_disk. -> identity = SHA-256 of the server id.
- docs.hetzner.com/storage/storage-box/faq/faq: an upgrade keeps all data, no downtime; boxes can move between projects. -> R86-1.
- docs.hetzner.com/storage/storage-box/general: the box name uXXXXX, IP addresses can change, sub-accounts share space, snapshots use space. -> R86-6, used size counts snapshots.
- csf.tools NIST SP 800-53 CM-3 and CM-3 enhancements (1) and (5): controlled change types documented, decisions recorded, automated prohibition and response. -> kinds as data, chained record, held changes.
- tenable.com CM-8(3): unauthorized components detected and kept apart. -> a swap never becomes the accepted place.

RULE 52 advance technology in this phase: append-only record with SHA-256 AND SHA-512 chain checked as written, ENABLE ALWAYS walls, forced row level security with RESTRICTIVE deny, DDL event guard, drift census, one hashed answer for the Hub, the browser kernel check of the card unchanged (Ed25519 AND ML-DSA-65).

CLOSED BY HIS 26 Dec 2026 03:41 WORD (AD86 edited, the move): "Bilkul nayi machine lena (swap) ... Hub ke liye yeh ek anjaan machine hai LEKIN SYSTEM USE KO QABOOL KARAY GA DATA MIGRATE HOJAYE GA HASHES KE SAATH ... SAB KUCH AUTO CHALAY GA JAHAN BHI JAUN GA SYSTEM AUTO RAHY GA YEH FASILA HAI CHABI AUTO CHALY GI. JIS MARZI SERVER YA DATABASE MAIN JAYE GI."
R86-13 A new server is accepted BY ITSELF when a machine enrolled after it was seen, waited its hold, and its daily check showed the SAME key, box and lock (E281 record). Gate BL-HUB-RESCALE-13.
R86-14 A new storage is accepted BY ITSELF when a copy was written to it, read back and proven, with the SAME key, AND the engine copied and checked every stored file the database itself counts (SHA-256 AND SHA-512 per file, one root fingerprint). Gate BL-HUB-RESCALE-14.
R86-15 The move record: append-only, SHA-256 AND SHA-512 chain checked as written, a proven line only when the rule says proven from the E281 record right now (a forged acceptance is refused). Gate BL-HUB-RESCALE-15.
R86-16 The Hub sees each waiting move in plain words with files checked of files total; a move with another key never passes. Gate BL-HUB-RESCALE-16.
WEB SEARCH for the move (applied): NIST SP 800-53 CM-3(5) and CM-8(3) (quarantine until authorized, here authorized only by proof); NIST SP 800-57 Part 1 key states (a moved key keeps its identity); NIST SP 800-88 and ISO/IEC 27040 storage migration (moved data checked against its recorded hashes).
Database move: the key copy follows any database by itself (no copy there -> the engine puts a fresh copy with a fresh lock).
Open (next code, not a decision): the engine sends the size lines and copies and checks the files to a new storage (V14 next step).
