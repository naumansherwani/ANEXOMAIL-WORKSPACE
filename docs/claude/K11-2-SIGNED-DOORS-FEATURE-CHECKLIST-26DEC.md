# K11.2: SIGNED ANSWERS FOR THE 73 AWAM DOORS (FEATURE CHECKLIST, GIVEN TO THE GATE)

## HIS WORDS (26 Dec 2026 10:35 PKT)
"K11.2 SHURU KERO ... RULES SAME HAI GATES KO PHASE KA LIST DI GATES APPROVED KARAY GAY WEBSEARCH KERO PLAN BANAO AUR GATES KO DO HARD KERO"

SIDE: AWAM, every package. PHASE: P7 K11.2 (footer line: Built into your browser: A Rust WebAssembly kernel verifies every answer). ROAD: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.

## WHAT IS OPEN TODAY (footer-truth.py, 26 Dec 2026 10:3x)
73 doors that awam screens call answer without a signature, so the kernel can not check them. They are split below; every name is in docs/claude/state/K11-2-DOORS.json.

- Session doors (59): account.delete.cancel, account.delete.request, account.delete.state, account.export.ticket, account.integrity.appeal, account.integrity.me, account.signup.activate, account.signup.address, account.signup.claim, account.signup.events, account.signup.holds, account.signup.security, account.signup.start, account.signup.state, appeal.evidence.limits, appeal.evidence.list, appeal.evidence.remove, booking.host.cancel, booking.list, booking.page.delete, booking.page.get, booking.page.set, caldav.apppw.create, caldav.apppw.list, caldav.apppw.revoke, caldav.feed.create, caldav.feed.list, caldav.feed.revoke, commit.economics, commit.rate, commit.record, commit.verify, emoji.pack.add, emoji.pack.alt, emoji.pack.get, emoji.pack.list, emoji.pack.remove, locale.pref, locale.pref.set, locale.uipref, locale.uipref.set, migration.cancel, migration.list, migration.providers, migration.resume, migration.start, migration.verify, outbox.send, signx.country.set, signx.phones.add, billing.state, billing.stateHealth, support.sla, auth.session, billing.changePlan, billing.portal, billing.previewChange, billing.saveTax, perf.runQuery
- Public doors, no session (13): booking.public.book, booking.public.page, booking.public.slots, booking.manage.cancel, booking.manage.lookup, booking.manage.reschedule, status.public, locale.bundle, movein.capacity, movein.request, signx.check, signx.policy, signx.token
- Left with a reason (0): none.
- Founder side, not awam (1): billing.markFounderReplySent, the founder reply queue. FIXED 26 Dec 2026 11:5x by his 11:50 word: its hooks moved from src/lib/billing-platform.ts to src/lib/founder-billing.ts, used only by src/routes/app.founder_.billing.tsx; the census counts it with the founder side; a test refuses any awam file that calls or imports it.

## HIS DECISIONS (26 Dec 2026 11:17 PKT)
"auth.session ... (WASM KERNEL BUILTIN CRPTOGRAPHY WITH SIGNATURES HTTPS/3 RUST TOKIO AXUM YEH TOH BUILTIN HAI AUR RAHY GAY JAB TAK ADVANCE TECHNOLOGY NAHI ATI YEH SAMJH LO KE YEH BASE HAI. AGAR IS SE BHI ZEDIA ADVANCE TECHNOLOGY HAI TOH AJJ KI DATE MAIN WEBSEARCH AUR MUJHE BATAO."
"billing ke 5 darwaze ... NO TOUCH KAHAN KA REH GAYA HAI ALREADY TUMNE IS KO GREEN KIYA HAI AB IS MAIN KYA BAQI HAI YEH BATAO?"
"perf.runQuery ... YEH YEHI PE IS KO GREEN KERO."
"BAKI GATES KO LIST DI HAI USE MAIN ADVANCE TECHNOLOGY FEATURE MATRIX KE PAGE PE ADD KERO FOOTER MAIN ADD KERO YEH GATES KO BATAO JO BHI ADVANCE TECHNOLOGY HOGI WEBSEARCH SE MILE GI TUM AUTOMATICALY CODES MAIN ADD KER KE LIVE KERO GAY"
Applied: auth.session is signed like every other session door (the kernel is built in, it is the base); the four awam billing doors already run on Rust (billx_glue, b6_glue) and only their answers get signed, the payment road itself is not changed; billing.markFounderReplySent is a founder door and left the awam code (his 11:50 word); perf.runQuery gets its Rust door in K11.2 and is signed there. Target kernel count: 0.

## HIS WORDS (26 Dec 2026 11:50 PKT)
"FIX KERO YEH LOOPHOLE GATES CHAIRMAN KA ORDER HAI YEH KAAM ZARURI HAI AWAM AUR FOUNDER AUR HUB KABHI MIX NAHI HO SAKTAY FORERVER SIRF APAS MAIN KISI KAAM KE LIYE JOD SAKAY HAIN KYUN KE AWAM KE LIYE KHIDMAT KERTI HAI HUB. AUR SECUIRTY VAULT MAIN DESK KA WORD NIKAL DO YEH YAHAN PE RESOULTION HUB AYE GA."
"YEH JAWAB MAIN JO SIGNATURE LENA HAI WOH ADVANCE RAKHO."
"YEH MAIN LAGUN GA SERVER PE AUR CADDY PE YEH REMINDER LAGA DO JIS DIN YEH TECHNOLOGY AYE GI SAB SE PEHLE ANEXOMAIL ADOPT KARAY GI YEH ANEXOCHAT MAIN JAYE GI AUR KAHAN PE AYE GI YEH BATAO."
"YEH QANOON HAI AB YEH TECHNOLOGY ADD KERO GATES KO YEH TECHNOLOGY BATAO AUR AWAM KE LIYE EK SQL LIKHO 1000+LINES MAIN USE MAIN YEH ADD KER DO TAKAY EK HI SQL SE TECHNOLOGY ADVANCE AWAM KO MIL JAYE LEKIN ONLY BUSINESS PRO BUISNESS PREMIUM AUR BUSINESS MAX KE LIYE"
"LOOPHOLE TALASH KER KER KE DHUND KE NIKALO AUR USI WAQAT AUTOFIX YEH KAAM RUKNA NAHI CHAIYE HAI, LOOPHOLE PEHLE DEKHO KYUN HAI OLD CODES NEW CODES REPO READ KERO SOCHO PEHLE PHIR USE KO USE KE MUTABIQ AUTOFIX KERO"
His own certificate look (11:50): anexomail.com TLS 1.3, issued by YE1, certificate key ECDSA P-256, quantum-safe certificate not yet, X25519MLKEM768 accepted, no CAA record, no DNSSEC.

## WEB SEARCH (26 Dec 2026)
- Let's Encrypt certificate profiles (letsencrypt.org/docs/profiles, read 27 Dec 2026): classic 90 days (default), tlsserver 45 days (new), shortlived 160 hours, mtcshortlived = Merkle Tree Certificates, Staging only for tests today. Applied: K2-23 takes the newest production profile and watches mtcshortlived reach production.
- ACME CAA extensions RFC 8657 (accounturi, validationmethods) become mandatory for every CA from March 2027 (CA/Browser Forum ballot SC098v2), already enforced at Let's Encrypt. Applied: K2-22 binds our CAA to our own Let's Encrypt account.
- RFC 9421 HTTP Message Signatures: response signatures cover @status, content-digest and the request line with ;req, so an answer is bound to the call it answers (already the shape of AW-HTTPSIG; applied to K2 lines K2-7).
- IETF LAMPS draft-ietf-lamps-pq-composite-sigs (ML-DSA-65 with a classic key): the two signatures are each checked and BOTH must pass; separate context strings stop one being replayed as the other (applied: K2 keeps the two independent members with their own contexts; no new algorithm).
- Merkle Tree Certificates (draft-ietf-plants-merkle-tree-certs-09, 2 Dec 2026): Chrome's post-quantum website certificates; no public issuance yet (Let's Encrypt aims for early February 2027, Google Trust Services test January 2027). Applied: written as a watched line K2-17, taken into the edge the day a CA issues them (his auto-add law).
- Chrome from 15 March 2027 stops trusting chains that include a CA with an ECDSA P-256 key (Chrome root policy, Dec 2026). Applied: line K2-17 checks our served chains before that date.
- draft-ietf-wimse-http-signature: response binding by nonce and created/expires window (applied: the 120 s window and the one-call nonce of every K2 answer).

## LINES (each has its gate id BL-AWAM-K112-n; a line is in code only when the gate finds its text in its file)

K2-1 Engine signs the 53 session doors: exact list SIGNED_EXACT_K2 in server/rust/ansign_core.rs, joined to is_signed_path (Ed25519 AND ML-DSA-65 over the browser nonce, HMAC-SHA512 mac and SHA-256 + SHA-512 seal with the session key) | server/rust/ansign_core.rs | BL-AWAM-K112-1
K2-2 Engine signs the 13 public doors (no session): exact list SIGNED_EXACT_K2P, both signatures over the browser nonce, no mac (the S1b way) | server/rust/ansign_core.rs | BL-AWAM-K112-2
K2-3 Key page says "k2":1 only when the engine carries both lists, so an older engine never makes a browser show Data unavailable | server/rust/ansign_glue.rs | BL-AWAM-K112-3
K2-4 Browser lists K2_VERIFIED and K2P_VERIFIED equal to the engine lists (a test keeps them equal) | src/lib/answer-verify.ts | BL-AWAM-K112-4
K2-5 rpc(): a K2 session door goes through rpcVerified when the engine says k2; an answer that failed its check is Data unavailable and a write is never repeated on another road | src/lib/rpc.ts | BL-AWAM-K112-5
K2-6 rpc(): a K2 public door goes through the public verified road (both signatures over the nonce) when the engine says k2 | src/lib/answer-verify.ts | BL-AWAM-K112-6
K2-7 Every K2 answer also carries the RFC 9421 members (two labels, Ed25519 and ML-DSA-65) and the RFC 9530 Content-Digest sha-256 and sha-512 when asked | server/rust/ansign_core.rs | BL-AWAM-K112-7
K2-8 rpcOrRest callers reach the same verified road first (booking, migration, caldav, locale, status), the old road only when the check can not be tried | src/lib/rpc.ts | BL-AWAM-K112-8
K2-9 footer-truth.py reads both new lists; the kernel line falls from 73 to 7 and the ledger only goes down | docs/cursor-work/server/footer-truth.py | BL-AWAM-K112-9
K2-10 No awam door is left unsigned (target 0); the founder door billing.markFounderReplySent is named founder_side and lives only in founder files; named in docs/claude/state/K11-2-DOORS.json; the gate refuses a door that is neither signed nor named | docs/claude/state/K11-2-DOORS.json | BL-AWAM-K112-10
K2-11 Tests: engine unit tests (every K2 path signed, a non-K2 path not), browser tests (a changed body, a wrong nonce, a missing header are refused; an older engine falls back) | src/lib/k2-verified.test.ts | BL-AWAM-K112-11
K2-12 Live proof in my own Chrome tab: a session door and a public door answer with x-ax-sig, the kernel accepts them, no Data unavailable on Account, Booking, Calendar sharing, Migration, Settings language | docs/claude/K11-2-SIGNED-DOORS-FEATURE-CHECKLIST-26DEC.md | BL-AWAM-K112-12

K2-13 perf.runQuery gets its own Rust door (the query lab, real samples only, no mock) and is signed like the other session doors | server/rust/perfq_glue.rs | BL-AWAM-K112-13
K2-14 auth.session (read on every page load) is signed with the session ticket and checked by the built-in kernel, by his 11:17 word | server/rust/ansign_core.rs | BL-AWAM-K112-14
K2-15 The four awam billing doors (changePlan, portal, previewChange, saveTax) get signed answers; the payment road and Polar are not changed | server/rust/ansign_core.rs | BL-AWAM-K112-15
K2-16 Every technology K11.2 brings is a row of the stack registry, shown on the feature matrix page and in the footer only when it is in code (his 11:17 auto-add word; the existing registry and its gate TECH STACK REGISTRY) | docs/claude/TECH-STACK-REGISTRY.json | BL-AWAM-K112-16
K2-17 Watch line: our served certificate chains carry no CA with an ECDSA P-256 key before 15 March 2027, and Merkle Tree Certificates are taken in the day a CA issues them | docs/cursor-work/server/cert-chain-look.sh | BL-AWAM-K112-17

K2-18 Merkle Tree Certificates watch: the day a public CA issues them, they go first on every name of his server (anexomail.com and www, anexochat.anexomail.com, commandcenteros.anexomail.com, the founder name, mta-sts and openpgpkey names) through Caddy and the Rust edges; until then the gate prints the reminder on every commit | docs/cursor-work/server/rules-gate.py | BL-AWAM-K112-18
K2-19 Certificate keys: the served leaf keys move from ECDSA P-256 to P-384 (Caddy key_type), and the served chain is checked for any CA with a P-256 key before 15 March 2027; this is Caddy, not the database, so it needs his fresh read-only look first | docs/cursor-work/server/cert-chain-look.sh | BL-AWAM-K112-19
K2-20 CAA record for anexomail.com (only Let's Encrypt may issue, iodef to security@anexomail.com) at Namecheap, by his hands or by my hands only with his yes | docs/cursor-work/server/cert-chain-look.sh | BL-AWAM-K112-20
K2-21 SQL E284 (1000+ lines) for Business Pro, Business Premium and Business Max only: the advanced trust package of a company's own domain (RFC 9421 signed answer receipts of the company kept in a SHA-256 AND SHA-512 chain with signed heads, the certificate key policy P-384, the CAA and MTC readiness facts of the company domain, the package rule as data so Basic, Pro and Business never get it), joined to E238, E242, E243, E266, E273 | docs/cursor-work/sql/E284_trust_package_business_pro_up.sql | BL-AWAM-K112-21
K2-22 CAA account binding (RFC 8657, mandatory for CAs from March 2027): after his read-only certificate look, the CAA issue value names our own Let's Encrypt account (accounturi) and the challenge Caddy uses (validationmethods), so even a stolen DNS answer can not get a certificate from another account | docs/cursor-work/server/cert-chain-look.sh | BL-AWAM-K112-22
K2-23 Newest certificate: the served certificates move to the newest Let's Encrypt production profile (shortlived, 160 hours) with P-384 keys (K2-19) through Caddy after his look; Merkle Tree Certificates (profile mtcshortlived, Staging only today) are taken the day Let's Encrypt offers them in production | docs/cursor-work/server/cert-chain-look.sh | BL-AWAM-K112-23
K2-24 New technology alert: a Rust watch every 6 hours reads the Let's Encrypt production directory, the CAA of anexomail.com and the IETF state of the MTC draft, and mails a signed alert to security@anexomail.com when something new appears or the CAA drifts | server/rust/techwatch_glue.rs | BL-AWAM-K112-24

STATE: PLANNED (26 Dec 2026 10:4x). K11.2 is GREEN only when every line is ok, the kernel line of the footer reads 0 and the live proof line stands.

## HIS WORDS (27 Dec 2026 01:24 PKT)
"YEH SARAY KE SARAY POINTS GATES KO DO YEH GATES KI ZIMIDARI HAI KE TUMHAY BATYE KE YEH TECHNOLOGY ANEXOMAIL MAIN ADD HONA HAI." On MTC: "YEH FIRST ANEXOMAIL BANYE GA REPO MAIN YEH TOP LIKH DO GATES KO BATAO". On CAA: "YEH SAB SE IMPORTANT HAI YEH MERA FAILED AYA YAHAN PE https://fullyqualified.eu/ IS MAIN YEH FAILED HAI CAA WALA YEH SAB SE DUNIYA KA LAST JO SIRF ABHI AYA HAI WOH WALA CERTIFICATE ANEXOMAIL KO MILNA HAI YEH MUJHE KER KE DO AUR YEH BHUT ala bnaya hai ke her new world main jo bhi naya aye ga seedha security@anexomail.com pe alert aye ga yeh system design kerna hai." "laga do agar lagna hai lekin mujhe sab se latest wala chaiye hai. HAAN HAI MERI."
- LIVE PROOF K2-20: 27 Dec 2026 01:3x PKT, by his 01:24 yes, Claude saved at Namecheap (Advanced DNS of anexomail.com, nothing else touched): CAA @ 0 issue "letsencrypt.org" and CAA @ 0 iodef "mailto:security@anexomail.com" (both seen saved). Only Let's Encrypt may issue; a refused request is reported to security@anexomail.com.
- DESIGN K2-24 (new technology alert): one Rust watch on the engine every 6 hours reads (a) the Let's Encrypt production ACME directory profiles, (b) the CAA of anexomail.com through the server's own resolver, (c) the IETF state of draft-ietf-plants-merkle-tree-certs; it keeps the last seen facts with SHA-256 AND SHA-512, and the moment something new appears (a new profile such as mtcshortlived in production, the draft becoming an RFC) or the CAA drifts, it sends a mail signed with Ed25519 AND ML-DSA-65 to security@anexomail.com through the local mail server (the same road as the key copy notices).
