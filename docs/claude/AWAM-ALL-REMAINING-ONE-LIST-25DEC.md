

**29 Dec 2026: what remains after the package, CRM and company tools commits is in docs/claude/AWAM-REMAINING-29DEC.md (REM-1..REM-13).**
# AWAM: SAB BAQI KAAM, EK HI LIST (25 Dec 2026 04:5x PKT)

His 04:45 word: "MUJHE EK HI BAR MAIN BATAO KE KITNE SURPRISES MERE LIYE AUR HAIN".
How it was made: every line of the awam footer (SiteFooter.tsx, printed by tech-first.sh) was matched against the code
today, and every line of docs/claude/AWAM-OPEN-GAPS-BUG-LIST-11DEC.md was checked again. That old list is an append log
with many closed lines in it; for the CURRENT state this file wins. ANEXOChat (and Media over QUIC) comes in its own
turn (P11) by his word and is not counted as a surprise.

## A. Footer ka vaada jo code mein abhi poora nahi (Claude ka kaam) = 5

| No. | Kya | Asal haalat | Kab |
|---|---|---|---|
| S1 | K11: purane server ka raasta | 583 jagah, 119 files (gate count, sirf neeche ja sakta hai). Seedhi purani calls: sign-in session (auth.tsx /api/auth/session), checkout status (checkout.done.tsx), support access page (app.consent.tsx), glitch report | 3b, agla |
| S2 | BAND (25 Dec 09:2x live): files ka download ab WebTransport primary (/wt/attachdown), HTTP/3 fallback, har tukda SHA-256 AND SHA-512 aur RFC 9162 saboot ke saath (K11.1, meri live Chrome jaanch) | - | Ho gaya |
| S3 | "Kernel har jawab jaanchta hai" har jawab par nahi | Signed: dashboard, org, mail, calendar, crm, work, people, analytics, team, security, contacts, workspace, storage, companies, search, file, session, me, settings, sign-in doors, 5 billing doors, movein. Bina signature: booking, account, caldav, signx, emoji, commit, locale, appeal, support, status, perf, aur baqi billing doors (state, invoices, methods, portal, intent, changePlan, tax) | K11 ke saath |
| S4 | IETF WIMSE | Sirf do engines ke beech checkout call par, aur woh bhi observe mode mein (sirf likhta hai, rokta nahi) | K11 ke baad |
| S5 | 100% transfer par slow-down | CODE MEIN 28 Dec 00:1x (pace_core + attroad_glue + attach_glue + meterx): 100% par 25 MB aur bari files company ke liye 10 Mbit/s, teeno raaston par; kuch band ya bill nahi | WEB line, phir live jaanch |
| S6 | Lock wali mail device par kholna (N2) (REMINDER, his 27 Dec 21:53 word: rokta nahi) | Code install hai, live kabhi nahi dekha, kyun ke test account ke paas verified domain par company mailbox nahi | Pehli asli company mailbox par |

## B. Chhoti screen ki baatein jo khuli hain = 3

| No. | Kya | Kis par ruka |
|---|---|---|
| S7 | O-65: seat "held" ho to invite par saada jumla nahi, general error aata hai | IN CODE 27 Dec 2026 22:0x (team_core seat_refusal), install baqi |
| S8 | O-50: Outbox ka jumla "until the server confirms delivery" | IN CODE 27 Dec 2026 22:0x by his unfreeze haan, refrozen; install baqi |
| S9 | O-52: Security centre ka score 100 se shuru hota hai | IN CODE 27 Dec 2026 22:0x: score 0 se kamaya jata hai; install baqi |

## C. Sirf aap ke haath = 4
Firefox aur Safari ki look; aap ki apni 390/820 looks; Storage Box ke automatic snapshots (0 of 10); test account par passkey ka step (O-14, aap ka faisla).

## D. Pehle se order mein (surprise nahi)
P7.3 role button (demo v2 tayyar), P7.4, P7.5, P7.6, P9.2 to P9.4, P8 raseed aur grace mails, P10 baqi (Translate, filter rules, Premium skin, AW-LIMITS), P11 ANEXOChat aur MoQ.

## E. Footer ki lines jo aaj sach hain (dekha hua)
TLS 1.3 AES-256-GCM aur X25519MLKEM768 (P6); Ed25519 + ML-DSA (answers par, P4); OpenPGP PQC keys aur key log; MTA-STS aur DMARC; passkeys aur DBSC; PostgreSQL 16 (aap ka 17.6), RLS, hash chains, Merkle RFC 9162; website: React 19, TypeScript, TanStack Router, Vite 8, Tailwind 4, Radix, Framer Motion (12 files), GSAP (2 files), Three.js (11 files); Storage Box par attachments aur ClamAV.

## Total
Surprise (A + B) = 8 (S2 band hua 25 Dec 09:2x). Is ke ilawa koi cheez baad mein nikli to woh Claude ki ghalti hai; S1 ka count gate har commit par ginta hai.

## HIS 25 Dec 2026 05:19 WORD: EMAIL ATTACHMENT TECHNOLOGY (STANDING)
"SQL MAIN YAAD KERO MERE WORDS EMAIL ATTACHMENT WEBTRANSPORT, TOKIO, AXUM, RUST, HASHES AUR JITNE BHI WEBSEARCH MAIN THAY SAB WOH USE PE EMAIL ATTACHMENT HOGA."
The pattern is already written: docs/claude/FOUNDER-MAILBOX-PLAN-12NOV.md row "Attachment transfer (his strict word)" (Tokio + Rust + WebTransport, one stream
per chunk, parallel, resumable, HTTP/3 fallback, chunk hashes) and its Q2/Q3 steps; the awam part that is already in code: E265 (parts over /wt/upload,
SHA-256 AND SHA-512, RFC 9162 root, signed head, Business and above) and P7.1 (chat file chunks over /wt/filechunk, every chunk checked by SHA-256).
For the awam mail attachment the open part is: (1) a WebTransport download door with the same per-chunk checks, (2) the single upload of every
package on the same WebTransport road, (3) appeal evidence the same. Awam, founder and Hub code stay apart: the pattern is copied, never imported.
Gate FOOTER TRUTH counts it (Backend Engine line, http_only_file_roads = 3 today).

## HIS 25 Dec 2026 05:26 WORD: AI ALAG (STANDING)
"AI KO SAB SE PEHLE ALAG KER DO. YEH HUMAN PRODUCT MAIN NAHI ATA HAI ... AINDA YEH HUMAN MAIN COUNT NAHI HO."
Done (K11.0): the AI product files are named in docs/claude/AI-PRODUCT-FILES.json (17 files, 63 old paths) and are counted apart by footer-truth.py
and package-table.py; the human (awam) old road is now 405 (S1), the K11 line 520 = 405 awam + 115 ANEXOChat. The gate refuses a human file in that list.
The K11 work rows K11.0 to K11.6 are in docs/claude/AWAM-PHASE-STATUS-TABLE-22DEC.md (order row 3b).
