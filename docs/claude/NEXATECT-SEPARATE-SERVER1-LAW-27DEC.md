# NEXATECT IS A SEPARATE PRODUCT, IT LEAVES SERVER 2 AND COMES BACK ON SERVER 1 (his word, 27 Dec 2026 03:28 PKT, STANDING)

His words, copied as given:

> YEH NEXATECT KO NIKAL DO IS SERVER MAIN SE YEH MERI PARENT COMPANY HAI AUR YEH ALAG PRODUCT HAI AUR YEH REVIVE HONA HAI AUR YEH SERVER 1 KE CADDY SERVER PE AYE GA YEH BAAT YAAD RAKHO

What this means for every Claude, after every compaction:

1. Nexatect is his parent company and a separate product. It is never mixed with Anexomail (awam, founder or Hub): no shared Caddy block, no shared ACME account, no shared mail domain, no shared env value, no shared code.
2. Nexatect is removed from this server (server 2, the Anexomail server, mail.anexomail.com).
3. Nexatect will be revived later on the Caddy of server 1. Nothing of nexatect is deleted for good: its files and certificates are moved aside with a backup, never destroyed, so the revival on server 1 can start from them.
4. Facts known today (his certificate look, 27 Dec): the global Caddy email on server 2 is admin@nexatect.com (line 5 of his Caddyfile), and Caddy keeps a Let's Encrypt account 3607194731 with contact admin@nexatect.com beside the Anexomail account 3598646591 (admin@anexomail.com).
5. Order (his 03:15 word, read-only first): first docs/cursor-work/server/nexatect-look.sh (READ ONLY) shows every place nexatect still lives on server 2; only after his paste is the removal script written, from those facts, with plan first, a backup, real Caddy validate (gate CADDY REAL VALIDATE) and rollback.
6. The Anexomail Caddy email becomes admin@anexomail.com, so every new or renewed Anexomail certificate uses the Anexomail account only.

His words of 27 Dec 2026 03:41 PKT, copied as given:

> YEH LAW HAI MERA MAIN IN DONO KO MIX NAHI HONE DAITA HOON IS LIYE ALAG ALAG SERVER LETA HOON TAKAY DATA MANAGE KERNA EASY HO
> SERVER 1 AUR SERVER 2 KE BEACH MAIN TUNNEL BNAYE HAI MANAY WOH SYSTEM MAINAY BHUT ADVANCE BNAYA HAI.
> BILKUL SAHI HAI YEH BACKUP BANAO SERVER 1 PE RAHY GA.

7. Separate servers are his own design so the data of each company is managed apart; server 1 and server 2 are joined by his own tunnel. Claude never changes that tunnel and uses it only on his word after a read-only look on both sides.

FACTS FROM HIS READ-ONLY LOOK (27 Dec 2026 03:41): Caddy ACME folder acme/acme-v02.api.letsencrypt.org-directory/users/<nexatect address> exists; nexatect.com A 88.198.208.90 (not server 2, whose addresses are 62.238.98.98 and 2a01:4f9:c014:5df6::1), nexatect.com MX mail.anexomail.com; files naming nexatect: /etc/caddy/Caddyfile (and its old backups), /etc/postfix/recipient_access, /etc/opendkim/keys/nexatect.com/mail.txt; no running program or timer names it; section 1 of the look (Caddyfile lines) was above his tail, so whether a nexatect site block exists is read again by the email plan, which STOPS on one.

ORDER OF THE MOVE (each step its own command, read-only first):
1. nexatect-keep.sh: one bundle of every nexatect file of server 2 in /root/nexatect-keep with SHA-256 AND SHA-512; nothing deleted.
2. caddy-anexo-email.sh plan, then MODE=apply after his paste: the global Caddy email becomes admin@anexomail.com; a nexatect site block on server 2 stops it (it would use the Anexomail account).
3. The bundle goes to server 1 over his tunnel, after a read-only look on server 1, on his word.
4. Mail: nexatect.com MX points at mail.anexomail.com today and opendkim on server 2 signs for nexatect.com, so postfix and opendkim keep nexatect until server 1 receives its mail and the MX is moved at Namecheap by his hands; removing them earlier would lose nexatect mail. HIS WORD NEEDED for that order.
5. Only after 3 and 4 are proven: the nexatect lines, ACME folder and key leave server 2.

HIS DECISION, 27 Dec 2026 03:56 PKT, copied as given (it settles step 4 and replaces it):

> JO KERNA HAI KERO, BUS MAINAY NEXATECT KI EMAILS ANEXOMAIL PE LAND KARAY GI YEH MAINAY IS KE LIYE ALAG ACCOUNT BANANA HAI YEH MERA ANEXOMAIL COMPLETE KERNE KE BAAD NEXATECT KO REVIEVE KERNA HAI WOH BHIKAR GAYA HAI GITHHUB PE 3 REPO ALAG BANYE SE KAAM BHUT ZEDIA HAI. MERI BAAT SAMJAO NEXATECT KI EMAILS AYE GI JAISE HUB BANA HAI WASIA SAME NEXATECT KA BHI HUB BNAYE GA SAMJHAY

8. NEXATECT MAIL STAYS ON ANEXOMAIL. nexatect.com mail keeps landing on the Anexomail mail server (MX mail.anexomail.com), as a customer of Anexomail with its OWN separate account (made later by his hands). postfix and opendkim keep nexatect.com; they are NEVER removed from server 2. What leaves server 2 is only the web side of nexatect (the Caddy email and the nexatect ACME account), never its mail.
9. REVIVAL ORDER: Anexomail is completed first. Only then is nexatect revived (its three scattered GitHub repos brought together), on server 1, with its own Hub built the same way as the Resolution Hub. Until his word, no nexatect code is written and nothing of it is mixed into Anexomail code, the Hub or the founder side.
10. The ACME account folder of nexatect stays on server 2 untouched (it is already in the backup bundle); Caddy simply stops using it once the email line is the Anexomail address.

DONE BY HIS PASTES (27 Dec 2026 03:56): step 1 bundle /root/nexatect-keep/nexatect-server2-20261226-224730.tar.gz, 12 entries, SHA-256 83c87b1a1685584f..., SHA-512 f302a225f783b6c9...; step 2 plan: no nexatect site block, real validate OK, every name moves from the nexatect email to the Anexomail email and nothing else changes (the Hub block has no email of its own on his live file, so it also moves to the Anexomail company account; its policy is otherwise unchanged).

Status: bundle MADE; email APPLIED 27 Dec 2026 04:09 by his paste (backup /etc/caddy/Caddyfile.bak.anexoemail-20261226-230547, all 26 names email now Anexomail, every name answers as before); mail stays by his word; revival parked until Anexomail is complete.

HIS WORD, 31 Dec 2026 00:44 PKT, copied as given:

> NEXATECT KE CODES REPO MAIN SAVE KERO AUR MERE SERVER PE PULL KERWAO

11. THE LOGO FILES ONLY. The Nexatect logo in code stands in docs/claude/nexatect-brand/ and goes to /root/nexatect-keep/logo on server 2 with docs/cursor-work/server/nexatect-logo-save.sh. No Anexomail code reads that folder; rule 1 (never mixed) and rule 9 (revival after Anexomail) stay as they are.
12. THE A OF THE LOGO. His words of 31 Dec 2026: 02:01 "ORIGINAL NEXATECT KE A KA CUT SIXE DEKHO ... NATRAL NAHI HAI YEH BANO"; 02:17 "YANI BUS CHU RAHA HO NATURAL LAGAY YEH HALKA SA NEECHAY SE A KA DANDA CHOTA KERNA HAI"; 02:24 "DONO SIDE PE A KA DANDA MATCH KERO DEKHO ZOOM KER KE". So: the foot of the A has the same slanted cut at both ends, touches the N at one point and the ground line at one point, keeps the same space to the N as the top; the two arms of the top mirror each other.
13. THE LOGO IS APPROVED. His word, 31 Dec 2026 02:34 PKT: "YEH SAVE KERO AUR YEH APPROVED HAI IS KO REPO MAIN SAVE KERO MUHE PULL COMMAND DAINA MERE SERVER KE FOLDER MAIN SAVE HO JAYE IS KE CODES." The full logo is kept by the gate and changes only on his new word.
