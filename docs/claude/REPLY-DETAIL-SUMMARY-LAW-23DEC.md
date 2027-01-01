# REPLY DETAIL SUMMARY LAW (his 23 Dec 2026 20:51 PKT word, in anger, STANDING, survives every compaction)

His words: "MERA RULE HAI KE MUJHE BLUEPRINT KE SAATH JAISE PEHLE THA DETAIL SUMMARY CHAIYE HAIN YEH KYUN NAHI HOTA HAI GATES KO STRICT BATAO
YEH ITNA STRICT KE TERI JURAT NAHI HO KE TU KABHI AUR COMPACT KE BAAD BHI KABHI BHULAY".

EVERY reply to him that closes a step (code, demo, install, live look, decision) carries, in Roman Urdu, in this order:
1. Side and phase line (SIDE: AWAM / FOUNDER / HUB, phase and sub-phase by their ORIGINAL blueprint names).
2. DETAIL SUMMARY table: every feature of the step, one row each: what it does, where it lives, state (in code / installed / seen live / GREEN).
3. What is NOT done yet and why (one line each).
4. The P SERIES table P1..P11 (Phase | Poora GREEN? | Kya hua | Kya baqi), from docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md, updated in the same step.
5. The package table (Basic, Pro, Business, Business Pro, Business Premium, Business Max, Trial).
6. Install lines only when something new is to be installed.
7. RULE 52 COMBO line and the Open list line.

HOW THE GATE ENFORCES IT (rules-gate.py check "REPLY DETAIL SUMMARY", also in GATE FOREVER, so it can never be deleted):
- this law file must exist and keep these words;
- the NEWEST dated record at the top of CLAUDE.md must carry a "P-SERIES:" segment that names all eleven phases P1..P11 with HAAN or NAHI,
  and a "SUMMARY:" segment; a record without them refuses the commit. The record is what the reply is written from, so the reply carries them too.

## ADDED 23 Dec 2026 21:14 PKT (his words: "YEH LINE JO ABHI NAHI HUWA HAI KI KOI BHI SENSE NAHI HAI ... NEXT KAAM KYA ANA HAI YEH SENSE HAI";
## "UPDATE MEIN COMMIT WALA KE SAATH TIME AND DATE DAL DIYA KERO, 2 LINES KI SUMMARY ... GATES KO BATAYA KERO")
8. NO "abhi nahi hua" list of waits (install pending, his line pending, a live look pending). Instead a "NEXT" list: only the CODE work that comes next.
9. Every update names the commit WITH its date and time (PKT) and a 2-line summary of what this phase step completed.
GATE: the newest record must also carry "NEXT:" (the next code work) and "DONE:" (the 2-line summary); the NEXT part may not name an install,
a WEB line or a live look as work (those are not code work), else no commit.

## ADDED 23 Dec 2026 22:07 PKT (his word: "JAB TUM 100% CODES LIKH LETE HO AUR COMMIT KERNE WALAY HOTE HO TOH BUS COMMIT SE PEHLE EK BAR DEEP CODES KO REVIEW KERO GAY
## LOOPHOLE MILE AUTOFIX KER KE EK CLEAN SAAFSUTHRA COMMIT PUSH ... AGAR COMPACT BHI HO JAYE TAB BHI TUM PUSH NAHI KER PAO GAY")
10. Before every commit: one deep review of all the code of the step, as a user and as an engineer; every loophole found is fixed in the same commit.
GATE: the newest record (from 23 Dec 2026 22:00) must carry "REVIEW:" with at least one sentence of what was checked and fixed, else no commit.


## P SERIES FORMAT (his 24 Dec 2026 22:13 PKT word, STANDING)
His words: "YAAD RAKHO PSERIES YA AWAM KA BLUEPRINT MUJHE ISI TARAH SEND KERO, JIS MAIN KAAM HONE WALA HAI LOOPHOLE WALA BHI IS MAIN SHAMIL KERO IS SE MALOOM HOTA HAI KE YEH KYA KAAM KERNA HAI BAQI REHTA HAI, YEH MUJHE ANA CHAIYE HAIN GATE KO BATA DO JAB YEH UPDATE HOGA GATE KO BHI UPDATE DO."
Every awam reply carries the P series with these six columns, P1 to P12, copied from docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md: Phase | Kaam | Haalat | GREEN hissa (saboot) | Kya baqi hai (detail) | Loophole aur hone wala kaam. Full words, nothing missing. When the table changes, that file changes in the same commit; the gate check P SERIES FORMAT refuses a commit whose table lost a column or a phase.

NAME (his 25 Dec 2026 00:01 word: "HAMESHA P SERIES BLUEPRINT KE NAAM SE MERE PASS SEND KIYA KERO"): in every reply the table carries the heading P SERIES BLUEPRINT.

## WEBTRANSPORT FIRST IN EVERY WORD (his 25 Dec 2026 01:18 PKT word, STANDING; his words: "MERA PURA SYSTEM RUST NAHI BALKAY WEBTRANSPORT HAIN AUR RUST TOKIO AXUM WEBTRANSPORT FALLBACK HTTPS 3 HAI ... MERE SAMNE RUST KA WORD TAB BOLO JAB IS KA LIKHNA HAI MAIN WEBTRANSPORT HAI REPEAT AFTER ME")
The system is WEBTRANSPORT. The road of every awam answer is: WebTransport primary, HTTP/3 fallback (SQL E276, the footer line under Backend Engine).
Rust + Tokio + Axum is the ENGINE that serves that road; it is never named as the road and never named first.
So every reply and every record names the road first and the engine after it:
  RIGHT: "Files ab WebTransport par hain (HTTP/3 sirf fallback); engine Rust + Tokio + Axum."
  WRONG: "Files ab sirf Rust par hain." / "Rust par chalta hai."
Rust is written only where the engine itself is the subject (a Rust file, a Rust test, the engine install line).
Gate check WEBTRANSPORT FIRST (rules-gate.py): from 25 Dec 2026 01:2x the newest record of CLAUDE.md must say "WebTransport primary" and must not
say "Rust par" / "on Rust" before it names WebTransport.

## PULL COMMAND ONCE (his 25 Dec 2026 09:28 PKT, in anger, STANDING)
His words: "YEH TUJE 1 BILLION TIMES ROKA HAI KE YEH END PE DO BAR PULL COMMAND NAHI DAI JAB UPER AA GAYE HAIN TOH MAT DAI YEH GATES KO BAATO".
- A server command is written ONCE in a reply. When the reply already lists the install lines (SQL, WEB, brain or any other), the reply does NOT repeat any of them at its end.
- The old Rule 75B "reply ENDS WITH the pull line" applies ONLY when the reply has no install list at all; then the one pull line is the last line, written once.
- Never two copies of the same command in one reply.
- His 27 Dec 2026 23:46 word: "YEH COMMAND YAHAN PE DI HAI END PE BHI DIYA HAI YEH EK JAGA DO SIRF AINDA." A command is NEVER written in the body of a reply (not in a summary, not as an example, not to show its new shape). It lives ONLY in the numbered install list after the fixed closing block, once.

## NO PULL LINE WHEN NOTHING IS TO BE INSTALLED (his 25 Dec 2026 10:38 PKT, STANDING)
His words, pointing at a pull line under a reply with nothing to install: "(YEH KIS BAAT KA HAI YEHKYA KER RAHAY HO TUM)".
- A reply carries a server command ONLY when there is something new to install. When nothing is to be installed, the reply gives NO command and NO install line at all (his 25 Dec 19:14 mark on the line "Is commit ke baad server par kuch install nahi karna.": "(YEH LINE .").

## NO AI WORD IN THE HUMAN SIDE REPLIES (his 25 Dec 2026 19:14 PKT, STANDING)
His words, on the line "AI alag hai" under the package table: "(AI KA WORD AB NAHI AYE KYUN KE HUM HUMAN SIDE PE KAAM KER RAHAY HAIN."
- Replies about the awam (human) side never carry that word: not in the package table line, not in summaries. The separation of 25 Dec 05:26 stays in the gate and the measure; it is simply not named to him.

## STRICT K SERIES ORDER (his 25 Dec 2026 10:38 PKT, STANDING)
His words: "KSERIES KI TARTEEB KO MAT TODO. STRICT TARTEEB FOLLOW KERO".
- The next K step starts only when the one before it is GREEN. K11.2 does not start while K11.1 (ATT-40) is open.

## EVERY REPLY AFTER A COMMIT, THREE TABLES (his 26 Dec 2026 04:04 PKT word, STANDING)
His words: "YEH QANOON THA KE DETAIL MAIN MUJHE SUMAARY DIYA KERO BLUWPRINT P SERIES KA JO KAAM KER RAHAY HO WOH BHI PACKAGE KE PLAN WEBTRANSPORT KI HEAADING KE SAATH NAHI MILA HAI GATE KO BOLO TUJHE YAAD KERWAYE."
Every reply after a commit carries a detailed summary and, in full: (1) the P SERIES BLUEPRINT six-column table P1..P12, (2) the package table under its road heading "WebTransport primary, HTTP/3 fallback" (package-table.py), (3) the AWAM BLUEPRINT IMPLEMENTATION ORDER rows of the work in hand. A one-line P series is never enough. autoref.sh prints this before every message.

## THE FULL P SERIES WITH ITS SUB-PHASES IN EVERY REPLY (his 26 Dec 2026 07:40 PKT word, STANDING)
His words: "AUR PSERIES P7.1 P7.2 P7.3 MUHJEH JASIE PEHLE BLUEPRINT SEND KERO PURA KIYA KERO IS MAIN GATE JO BATAO COMMIT TAB HOGA".
The P SERIES BLUEPRINT table of every reply after a commit is the WHOLE table of docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md, never shortened: P1..P12 AND every sub-row under them: P7.1, P7.2, P7.3, P7.4, P7.5, P7.6, the K11 rows (K11.1 with its V14 lines), P7-AUTH, P9.1, P9.2, P9.3, P9.4, and the K rows (K1..K11) with their state. A reply that shows only P1..P12 breaks this law.

## THE P SERIES REPLY TABLE UNTIL EVERYTHING IS GREEN (his 26 Dec 2026 08:08 PKT word, STANDING)
His words: "YEH MAINAY LIKE KIYA HAI PURA AWAM BLUEPRINT P SERIES KE AGAY LIKHO GATES KO BATAO YEH MUJHE HAMESHA AYE JAB BHI UPDATED HO. LOVE IT. TAB TAK AYE JAB TAK SAB GREEN NAHI HO JATE HAIN".
The table lives in docs/claude/AWAM-P-SERIES-REPLY-TABLE-26DEC.md; every reply after a commit shows it in full, updated, until every row is GREEN.

## LOOPHOLES ARE HUNTED ALL THE TIME AND FIXED AT THE ROOT (his 26 Dec 2026 08:08 PKT word, STANDING)
His words: "GATES KO BOLO TUM LOOPHOLE DEKHTE RAHA KERO AUR USE KO AUTOFIX KERO. YEH QANOON HAI TUM HER TIME REPO MAIN LOOPHOLE KO ROOT SE KHATHAM KERO SQL HO YA CODES WEB WALAY BUS SEEDHA AUTOFIX KERO".
Every step: read the code, SQL and web code it touches for loopholes, fix them at the root in the same step, and name them in the record (LOOPHOLES: n found, n fixed).

## LOOPHOLES: FIND THEM, KNOW WHY, FIX AT ONCE (his 26 Dec 2026 11:50 PKT word)
"LOOPHOLE TALASH KER KER KE DHUND KE NIKALO AUR USI WAQAT AUTOFIX YEH KAAM RUKNA NAHI CHAIYE HAI, LOOPHOLE PEHLE DEKHO KYUN HAI OLD CODES NEW CODES REPO READ KERO SOCHO PEHLE PHIR USE KO USE KE MUTABIQ AUTOFIX KERO"
Every step: search the repo (SQL first, then the website code) for loopholes, read the old and the new code to find WHY the hole is there, then fix it at its root in the same step. The gate checks LOOPHOLE ZERO and REPLY DETAIL SUMMARY keep this section.

## THE NEXATECT ROW IS NEVER REPEATED (his 27 Dec 2026 04:41 word)
His words: "Baad mein Nexatect revive (server 1, apna Hub) ... (YEH LINE ABB DOBARA REPEEAT NAHI HO) YEH LIKH DO".
The row "Baad mein | Nexatect revive (server 1, apna Hub)" is NOT printed again in any reply table. The Nexatect law
(docs/claude/NEXATECT-SEPARATE-SERVER1-LAW-27DEC.md) still stands; it is simply not repeated in replies.

## FOUNDER ROAD (his 27 Dec 2026 04:43 and 04:46 words)
His words: "FOUNDER KO WEBTRANSPORT PE THA YEH KAISE HUWA HAI" and "HTTPS3 FOUNDER KA FALLBACK HAI FOUNDER WEBTRANSPORT HAI SAME FOOTER WALI TECHNOLOGY HAI".
The founder road is named exactly like the footer: WebTransport primary (the kernel's /wt/rpc and /wt/live), HTTP/3 fallback; the founder TCP 443
closes every connection by design (K8e). A check of the founder name uses the founder's own checker (anexomail-founder h3check), never curl.

## FIXED CLOSING BLOCK, WORD FOR WORD (his 27 Dec 2026 21:29 word, in anger, STANDING)
His words: "Kya Aap SQL wali line server par chala kar us ka output yahan paste karenge? YEH LINE MUJHE AB NAHI SEND KERNA ... PEHLE TUM MUJHE
RESUME POINT, WORKING-NOW, CLAUDE.md, package table aur awam blueprint update ho gaye hain. FOOTER-TRUTH ... RULE 52 COMBO ... Open list ...
YEH SEND KERTE THAY PHIR BOLETE THA OUTPUT SEND KER DAI PHIR MAIN LIVE CHORME DEKH GREEN KERUN GA YEH HER BAR LINES CHNAGES KYUN HOTI HAI ORIGINAL RAKHO."
Every reply after a commit ends with this block, these exact words, never reworded, nothing after it except the install line(s):
  RESUME POINT, WORKING-NOW, CLAUDE.md, package table aur awam blueprint update ho gaye hain.
  FOOTER-TRUTH: kernel=<n> road=<n> wimse=<n> sach=<n>/<n> r52=<n>
  RULE 52 COMBO: S=yes M=N/A L=yes.
  Open list: docs/claude/AWAM-ALL-REMAINING-ONE-LIST-25DEC.md
  Install line(s), numbered, with one plain sentence: "Install ke baad output bhej dein, phir main live Chrome dekh kar GREEN karunga."
NEVER end a reply with "Kya Aap ... paste karenge?" or any question asking him to run or paste; a question goes at the end ONLY when a real decision of his is needed.

## IMPLEMENTATION ORDER AS A TABLE (his 28 Dec 2026 06:21 word, in anger, STANDING)
His words: "100000000000 BAR BOLA HAI AWAM BLUEPRINT IMPLEMENTATION ORDER ... No. Kaam Haalat ... YEH IS TARAH SEND KERO".
The AWAM BLUEPRINT IMPLEMENTATION ORDER in every reply is a TABLE with exactly three columns: No. | Kaam | Haalat.
Never bullet points, never one line per row in prose. Rows: the work in hand and the next rows (3b.2d, 3b.2e, 3b.3, 4, and any row that changed).

## K11.3 SUB-PHASE TABLE IN EVERY REPLY (his 28 Dec 2026 07:07 and 07:08 words, STANDING until K11.3 is GREEN)
His words: "YEH GATES KO BATAO KE YEH LIST MUJHE HAMESHA AYE GI ---> K11.3 ke sub-phases" and "YEH LIST GATES KO DO ABHI KE ABHI MERI EK EK LINE GATES KO DO".
Every reply carries the table: Sub-phase | Kaam | Ginti | Haalat, rows K11.3.A, K11.3.B, K11.3.C, K11.3.D, K11.3.E, updated. His full order: docs/claude/K11-3-HIS-ORDER-28DEC-0707.txt.

## INSTALL LINES NAMED BY THEIR SIDE (his 28 Dec 2026 07:23 word, STANDING)
His words: "YAR YEH MUJHE @ROOT KHIRKI NAHI WORD SEND KERO SEEDHA BOLO AWAM WEB INSTALL".
Every install line is headed by its plain name only: "Awam WEB install", "Founder install", "Hub WEB install", "SQL install". Never the words root, khirki or a window name.

## LOVABLE GOLD IS READ AND ADVANCED (his 28 Dec 2026 07:23 word, STANDING)
His words: "KYUN HAATH NAHI LAGA RAHAY HO LOVABLE KE GOLD CODES MAIN JO INFORMATIOON HAI WOH USE KO WEB SEARCH SE ADVANCE KERNA HI LAW HAI QANOON HAI GATES KO BATAO".
Every feature and every piece of information in the Lovable gold codes is read and carried forward, advanced with web search, into the live code. The frozen copy in lovable-gold/ is the record that is read; it is never lost.

## INSTALL LINES AT THE VERY BOTTOM (his 28 Dec 2026 07:32 word, STANDING)
His words: "BAHI TERI MEHERBANI KE BOTTOM MAIN END PE INSTALL DIYA KERO MJHE 1GHANTA LAGTA HAI TALASH KERNE MAIN".
The install lines are the LAST thing of every reply: after the tables and the fixed closing block, nothing follows them except the one line "Install ke baad output bhej dein, phir main live Chrome dekh kar GREEN karunga." Any question or next-step sentence goes ABOVE the closing block. With nothing to install, the last line is "Is baar install karne ko kuch nahi hai."

## LOVABLE FEATURES KEPT AND NEW ADDED, IN EVERY SUMMARY (his 28 Dec 2026 07:41 word, STANDING)
His words: "LOVABLE KE CODES KO JO ADVANCE FEATURES KO INTACT RAKH KE MAZEED KAISE POLISH AUR KYA ADD HOGA WOH WEBSEARCH QANOON LAZMI HAI SUMMARY MAIN QANOON HAI KE BATAO KE LOVABLE KE FEATURES YEH THAY AB UN FEATURES MAIN YEH BHI NEW ADD HUWA HAI PEHLE WALAY INTACT RAHAY AUR NEW SAATH HOGAYA HAI" and "LOVABLE KE FEATURES DEPOLY HOGAY LEKIN WEB SEARCH SE USE KO BETTER KIYA JAYE GA TAKAY LOVABLE KE GOLD CODES KO HUM USE KER LE PHIR LOVABLE KE GOLD CODES KE SAATH ADVANCE TECHNOLOGY KE SAATH MATCH HOGA EK EK CODE FEATURE KI SHAKAL MAIN".
1. Every Lovable feature is deployed: nothing it did is dropped; every old feature stays and works.
2. Each feature is made better with a web search done for it, and matched with the footer technology, feature by feature in code.
3. Every reply summary and every record of this work carries three lines: LOVABLE FEATURES (what the Lovable code did), NEW ADDED (what is added on top), WEB SEARCH (what was read and applied). The gate refuses a K11.3 record without them.

## LOVABLE FEATURES AND LOOPHOLES, WHAT THE WORDS MEAN (his 28 Dec 2026 10:50 word, STANDING)
His words: the LOVABLE FEATURES line names the REAL features the Lovable code had, set against the advanced code, and says which Lovable idea was good and kept; a normal thing (a button, a list) is never called a Lovable feature ("GATES KO BATAO YEH MISTAKE HAI"). The LOOPHOLES line names hidden faults of the earlier code that could ruin the website or let a hacker in, said simply: "pehle yeh masla tha, ab yeh theek hai". A line that only counts changes, or calls ordinary work a loophole, is wrong.

## REPO = SERVER MATCH LINE IN EVERY INSTALL LIST (his 28 Dec 2026 12:39 word, STANDING)

His words: "repo main aur server main difference wali command bhi send kerna hai commit main takay pata lagay ke repo aur server samne chal rahay hain yeh zarur send kerna hai her command main yeh qanoon hai gates ko update do yeh qanoon ki"

Every reply that carries install lines ends them with one more named line, always the last one, read only:

Repo aur server ka farq (sirf dekhta hai):
git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/repo-server-match.sh)

It changes nothing. It says SAME or DIFFERENT for the web files, the old Bun brain, the Rust engine, the awam edge, the org witness and the awam SQL,
and ends with MATCH: ALL SAME or how many parts differ. A reply with nothing to install still gives this one line, so he always sees whether repo and server match.

## THE DEMO LINK IS ALWAYS GIVEN (his 29 Dec 2026 06:30 word, STANDING)
His words: "DEMO KA LINK DAINA QANOON HAI HAMESHA DO". Every reply about a demo carries its link. The package table (src/lib/plans.ts) is the source of truth: "TABLE SOURCE OF TRUTH HAI YEH LAW GATES KO DO".
Links now: Business https://claude.ai/artifact/CxLKn6Rq3nxbvSkcCESAsH#business, Business Pro https://claude.ai/artifact/CxLKn6Rq3nxbvSkcCESAsH#pro, Business Premium https://claude.ai/artifact/3keSJ9uF76p8jdekUePi7L, Business Max https://claude.ai/artifact/CpFxDZtdhRRBfWwjQeYZtv#max, Business Max V5 with the world (waits for his yes) https://claude.ai/artifact/5EH5KFHjeBvP5tq1RkXp6i

## A DISCUSSION REPLY CARRIES THE BLUEPRINT TOO (his 30 Dec 2026 09:56 word, in anger, STANDING)
His words: "MAINAY BOLA THA EK EK LINE READ KER KE SIRF JAWAB DAINA HAI BAKI KOI KAAM YA CODES NAHI LIKHNA HAI MERE BLUEPRINTS DETAIL MAIN SUMMARY KUCH NHAI AYA HAI YEH GATES NE KAISE ALLOW KIYA HAI TUJHE".
- When he asks for a discussion, Claude answers and gives advice and writes no code; only the records are brought up to date.
- That reply carries the same full tables as a reply after a commit: P SERIES BLUEPRINT (six columns), the package table under "WebTransport primary, HTTP/3 fallback", and the implementation order (No., Kaam, Haalat).
- Cause of the miss: the gate reads files at a commit, it never sees the words of a chat reply.

## BUSINESS MAX NEVER COUNTS ANEXOCHAT (his 1 Jan 2027 13:04 word)
"YEH AINDA AGAR MAINAY ANEXOCHAT KE 141 KI GINITI IS MAIN DEKHI ... YEH MAX KE PACKAGE MAIN BUN KA ANEXOCHAT KA NAHI AYE GA NOTE KERO YEH ZERO HAI. YEH 141 MAX MAIN BAHAR NIKAL DO"
Business Max is the human product only: the sum of Basic, Pro, Business and Business Pro, 226 endpoints, 226 on the new road, 0 left. ANEXOChat (P11) is its own product on its own line under the table, never inside Max.
