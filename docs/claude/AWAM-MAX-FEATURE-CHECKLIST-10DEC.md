# AWAM BUSINESS MAX FEATURE CHECKLIST (10 Dec 2026). Phase name MX is a proposal; only he names phases. Docs and demo only, no site code yet.
Universal Law: every line is converted into advance CODE; the gate looks INTO the code for each line (ids BL-AWAM-MX-n, reserved, added with the code); web-search lines and Rule 52 technology are part of the same list. Awam and founder and Hub code are never mixed (copy by manifest, never import).
Rule 52 combo for the whole phase: S = yes (Ed25519 AND ML-DSA-65 on every signed record), M = N/A, L = yes (ledger).

## A. Plan and numbers (his decided words)
- MX-1 Plan entry "Business Max", £125,000 per month, flat for the whole company, card says unlimited users. One new entry in src/lib/plans.ts behind a built flag; the four live cards are not touched. Tech: TypeScript, one source of truth.
- MX-2 Strict cap 125,000 users per company in SQL AND Rust (a CHECK plus a guarded add-user door), reviewed per company, raised only by the founder through a signed record. Tech: PostgreSQL forced RLS, append-only cap ledger with SHA-256 chain, Rust Axum door.
- MX-3 Near-cap alerts: 90% yellow, 95% high, never a block; seen in the company admin and sent to the founder side as a counts-only record. Tech: Tokio worker, advisory lock, hybrid-signed record.
- MX-4 Pools shown as pools: storage, monthly transfer, with 70% and 85% admin alerts, slowing (never deleting) at 100%, no surprise bill. Numbers marked * stay off the public page until Hetzner confirms in writing. Tech: SQL meters, Rust.
- MX-5 Own-domain mailboxes created BY THE COMPANY for its users (no @anexomail.com restriction); domain proof with DMARC, MTA-STS, DANE. Tech: Rust, SQL RLS, DNS checks.
- MX-6 Yearly offer: 3 months free, the FIRST months, shown in the billing screen as free months, then paid months. Tech: billing view, SQL.
- MX-7 Named migration and named support: a person card (name, role, how to reach) filled by the founder; no response-time number invented (OPEN: his number).
- MX-8 Enterprise contract form is built on the founder side; the company page shows only its signed state (no mixing).

## B. Everything below it, once, behind one entitlement function
- MX-9 "Everything in Basic, Pro, Business, Business Pro": every feature of those plans is written ONCE behind src/lib/plan-surface.ts; Max gets all of it first, the lower plans get a smaller list later. No feature is written twice.
- MX-10 Footer technology on every Max screen, nothing else: Rust WebAssembly kernel verifies every answer; Rust, Tokio, Axum; WebTransport, QUIC, HTTP/3, Media over QUIC with HTTP Message Signatures (RFC 9421) and WIMSE for ANEXOChat; TLS 1.3 AES-256-GCM with X25519MLKEM768; Ed25519 plus ML-DSA hybrid signatures, OpenPGP PQC (RFC 9980); MTA-STS, DANE, DMARC; passkeys, DBSC; PostgreSQL row-level security, hash chains, Merkle logs (RFC 6962); React 19, TypeScript, TanStack, Vite 8, Tailwind 4, Radix/shadcn, Framer Motion, GSAP, Three.js; Hetzner Storage Box, ClamAV. A listed technology missing = OPEN GAP, never green.

## C. From the web search (pages read 10 Dec) and what only Anexomail can add
- MX-11 Company key vault: the company holds the root key of its own data, revoking it deletes the data cryptographically and the company gets a signed deletion receipt (seen at Microsoft Customer Key; Anexomail adds the hybrid ML-KEM key wrap and the receipt checked in the browser). Needs a design before any code; OPEN.
- MX-12 Region record: the company page states in plain words where its data sits (Hetzner) as a signed record, never a number invented. Region choice per unit is NOT promised (Anexomail has no such choice today).
- MX-13 Access transparency: every time staff or the founder side reads or acts on a company's data it lands in the company's own hash-chained ledger with a Merkle head (RFC 6962), checkable in the company's browser by the Rust kernel. Only the company can read it.
- MX-14 Advanced exports: whole-company export in the same ONE-BUTTON way as the personal export (DX-17..23), carried into the company's own private folder on the Storage Box, sealed, link dies after download. The software only carries; the Hub sees counts and signed records.
- MX-15 Many company domains and many addresses per user (Proton Enterprise lists 10+ domains and several addresses per user): Max number OPEN (his word).
- MX-16 Security dashboard for the company admin from its own signed records only (sign-ins, devices, passkeys, refused crossings counted); no invented score.

## D. Cinematic UI (awam colours intact)
- MX-17 The Max card and the Max workspace home get a cinematic layer built on the awam tokens (src/styles.css) using the preserved Premium/Max palette (docs/claude/anexomail-command-center/admin-desk/codes/DESK-PALETTE-PREMIUM-MAX.md: sky #060B19 to #0F3460, accent #5FA8FF/#9CCBFF, amber rim light). Existing awam screens stay untouched; the layer exists only for the Max plan.
- MX-18 A light switch (default on) and the reduced-motion rule stop all motion and keep the colours, like the Settings light switch.
- MX-19 One build for phone, tablet and laptop; seen at 390, 820 and 1200+ before GREEN; 44 px targets; no sideways scroll.
- MX-20 Plain words only, international standard wording, no invented jargon, no sample numbers on a real screen.

## E. Open facts (nothing is guessed)
Response-time number for Max support; number of domains and addresses per user; exact Hetzner limits behind every * figure; key vault design; whether the cap sentence appears on the card (he said the card says unlimited).

## ADDED 10 DEC 2026 01:2x PKT BY HIS WORD (demo AWAM-MAX-WORKSPACE-EVERYTHING-DEMO-10DEC.html APPROVED; gate ids BL-AWAM-MX-21..25 reserved, added with the code)
- MX-21 NO BUN FALLBACK FOR MAX (his word: AB SE MAX KE LIYE BUN BANNED HAI NO FALLBACK). Today src/lib/rpc.ts rpcOrRest falls back to the old REST (Bun) on 404, 501, 502, 503 and 0. For a Max company that fallback is switched off, and every endpoint a Max screen calls must have a GREEN Rust twin first. A Max screen whose Rust twin is not green says plainly that it is not available yet; it never silently uses Bun. Consequence told to him: only the RUST-FIRST areas (169 of 475) can be Max screens first; ANEXOChat, AI, Speed and company Admin wait for their Rust twin.
- MX-22 MAX LOGIN TEST ACCOUNT, same pattern as basic, pro, business, business pro (E28 seed, handle, own domain, plan, password only on his server in /root/test-accounts, chmod 600). Needs a plan id that the SQL accepts: E90 and E94 CHECK plan in (basic, pro, business, business_pro, enterprise), E201 package_fact, team_seat_calc, plans.ts, plan-surface.ts. The id name is OPEN (proposal: business_max, separate from enterprise); the account is made only by his own server command, never by me.
- MX-23 RULE 52 AND ALL RULES THE SAME AS FOUNDER/PRO: kernel pins, hybrid signatures where signed, the awam gate is the same for every package; only UI, colours and what each plan gets differ.
- MX-24 AWAM WEBSITE PROMISES (docs/claude/WEBSITE-PROMISES.md) are kept and never deleted to hide a gap: P2 (TLS 1.3 AES-256 sentence, open until K5b), P3 Managed Move-In prices and proof report, P4 Priority Support (named founder contact, response in 2 business days, quarterly review; terms still to be written; Max named contact is built on it), P8-P17 the BUILT WITH list on /auth (each line closed by its own phase proof).
- MX-25 AWAM INSTALLS ARE SEPARATE FROM THE DESK: awam SQL by sql-run.sh (E-series), awam web by pull.sh; the Desk lines (desk-sql-install.sh, desk-install.sh) are never used for awam.

## ADDED 10 DEC 2026 01:5x PKT: MAX DASHBOARD (his 01:31 + 01:37 orders; gate ids BL-AWAM-MX-n, each found in real code)
- MX-26 Business Max plan id business_max in plan-surface.ts (type, name, rank 5, top-plan helpers). Code: src/lib/plan-surface.ts.
- MX-27 Max keeps the Business Pro set: the old === business_pro checks became isTopPlan, old plans unchanged. Code: src/lib/plan-surface.ts.
- MX-28 NO Bun fallback for Max: rpcOrRest stops at the fallback in Max mode. Code: src/lib/rpc.ts.
- MX-29 Max mode module: mayFallBack is false in Max mode, old statuses unchanged for other plans. Code: src/lib/max-mode.ts.
- MX-30 AppShell sets Max mode from the billed plan while rendering. Code: src/components/app/AppShell.tsx.
- MX-31 Users shown as Unlimited on the page; the strict 125,000 cap stays in backend and SQL (E201) and is never shown to the company (his 01:47 word). Code: src/lib/max-dashboard-pure.ts.
- MX-32 The user count is shown only when it is a real whole number; zero is real. Code: src/lib/max-dashboard-pure.ts.
- MX-33 Launcher list comes from the same rule as the sidebar (railItemVisible). Code: src/lib/max-dashboard-pure.ts.
- MX-34 Approved coloured gradient icons with line glyphs. Code: src/lib/max-dashboard-pure.ts.
- MX-35 Honest readiness read from the real endpoint counts, never says green. Code: src/lib/max-dashboard-pure.ts.
- MX-36 Honest live chip: WebTransport or poll, never a false live. Code: src/lib/max-dashboard-pure.ts.
- MX-37 (re-pointed by his 18:37 word) the Max launcher box is REMOVED from the dashboard; the original dashboard stays intact. Code: src/routes/app.index.tsx. Gate id BL-AWAM-MX-37.
- MX-38 Max sky, light switch, reduced motion stops all motion. Code: src/components/app/dashboard/MaxLauncher.tsx.
- MX-39 The user count reads only the real subscription number. Code: src/components/app/dashboard/MaxLauncher.tsx.
- MX-40 Plain Not available yet words instead of a quiet Bun fallback. Code: src/components/app/dashboard/MaxLauncher.tsx.
- MX-41 Business Max login test account script (E28 seed, plan business_max, password only on his server, one transaction, rolls back on any refusal). Code: docs/cursor-work/server/max-account.sh.
- MX-42 Read-only look before the seed (does the database accept business_max). Code: docs/cursor-work/server/max-account-look.sh.
- MX-47 SQL E219: the plan id business_max is added to the six closed plan lists his look of 10 Dec 02:05 showed refusing it (revenue_accounts, plan_promises, plan_catalog, plan_interop, founder_reply_queue, trial_accounts); lists only widened, one transaction, selftest, nothing else touched. Code: docs/cursor-work/sql/E219_plan_checks_business_max.sql.
- MX-48 CHECK_E219: reads only, seven rows (six lists accept business_max, the three functions untouched on purpose). Code: docs/cursor-work/sql/CHECK_E219.sql.
- MX-50 SQL E220: business_premium added to the same six closed plan lists (E219 did business_max). Code: docs/cursor-work/sql/E220_plan_checks_business_premium.sql.
- MX-51 CHECK_E220: reads only, seven rows. Code: docs/cursor-work/sql/CHECK_E220.sql.
- MX-52 Two test accounts by his word 10 Dec 02:21: business.max.test@anexomail.com (business_max) and business.premium.test@anexomail.com (business_premium), same E28 seed as the other packages, passwords only on his server. Code: docs/cursor-work/server/max-account.sh.
- MX-53 The seed stops with a plain line when E219 or E220 was not run. Code: docs/cursor-work/server/max-account.sh.
- MX-54 WEB pull speed (his word 10 Dec 02:21, under 3 minutes): the manifest sha guard runs in one process with one git cat-file batch, same lines, same guard. Code: docs/cursor-work/server/pull.sh.
- MX-55 WEB pull speed: the docs sync and the server==repo proof hash every file in one process (git hash-object --stdin-paths). Code: docs/cursor-work/server/pull.sh.
- MX-56 WEB pull prints a TIME line (status, docs-sync, manifest, build, proof, total) so the real slow step is seen on his paste, never guessed. Code: docs/cursor-work/server/pull.sh.
- MX-57 The two .test accounts are put in the E76 test registry (register_test_account) before the E28 seed claims the address; a name ending in .test is otherwise refused as handle_reserved. Code: docs/cursor-work/server/max-account.sh.
- MX-58 The seed script says DONE and points to the password file only when both seeds really worked; on a failure it prints KUCH GALAT and exits non-zero. Code: docs/cursor-work/server/max-account.sh.
- MX-59 The test accounts are made by the WEB line at its end (pull.sh runs max-account.sh from origin/main; his 10 Dec 03:23 word: the web install asks the password, twice, like the Hub; the SQL line stays untouched, sql-run.sh has no account step): the awam install stays exactly two lines, SQL then WEB. Code: docs/cursor-work/server/pull.sh.
- MX-60 The test accounts take their password the repo universal way (his 10 Dec 03:11 word): the WEB line (pull.sh) runs max-account.sh, which asks the password TWICE from a silent prompt on the terminal (shown through /dev/tty, so it also shows through | tail), checks both match and are at least 6 characters, never stores it (no file, no history, no repo, no chat). It asks only when an account is missing or its password was not yet given (marker /var/lib/anexomail/max-test-accounts.done holds only the handles, RESET=1 asks again). The old random password files of the first version are removed once the password is set. Code: docs/cursor-work/server/max-account.sh. Gate id BL-AWAM-MX-60.
- MX-61 The password reaches SQL only through stdin (psql \set from stdin, hashed with crypt(), never on the command line or in ps), an existing account gets the new password by an update of the hash, any error text shows <password>, and the proof is the GoTrue password-grant (the website login way), printed without the password. Code: docs/cursor-work/server/max-account.sh. Gate id BL-AWAM-MX-61.
- MX-62 The account step also reads, without any password, what the website asks after login (admin magic-link token like login-probe.sh): Brain /api/auth/session fields, Rust /rpc/billing.subscription fields (plan, state, display_name, price_per_seat, user_cap, seats), Brain /api/auth/passkey/status, Brain /api/trial/state and the E76 account class for both test accounts and for pro.buyer as the known good account, printed without any token or key; it never changes the exit code. Code: docs/cursor-work/server/max-account.sh (function website_look). Gate id BL-AWAM-MX-62.
- MX-63 The proven way to make awam test accounts and their password is saved in docs/claude/AWAM-TEST-ACCOUNT-WAY-10DEC.md (two lines, password at the WEB prompt twice, SQL untouched, how to add the next package, mistakes never to repeat). Gate id BL-AWAM-MX-63.
- MX-64 SQL E221: new function activate_contract_account (business_max and business_premium only, only while entitlement_state holds the same plan and is not expired, only pending_plan or trial rows, service_role only) so the website stops sending the Max and Premium test accounts to the price step. Code: docs/cursor-work/sql/E221_contract_plan_activation.sql. Gate id BL-AWAM-MX-64.
- MX-65 SQL E221: a trigger on entitlement_state so future Max and Premium accounts activate by themselves, never failing the write; backfill of accounts already waiting. Gate id BL-AWAM-MX-65.
- MX-66 CHECK_E221: five rows incl. proof that trial_subscribe and activate_paid_account still refuse Max and Premium. Code: docs/cursor-work/sql/CHECK_E221.sql. Gate id BL-AWAM-MX-66.
- MX-67 THE PRINCIPLE (his words 10 Dec 17:18-17:33): the old awam packages stay intact; Max and Premium are the same pattern with new colours and UI/UX; the real work is migrating the Lovable gold codes to Rule 52 technology, Max first (no Bun fallback), price restrictions last through plan-surface.ts; the Max launcher block stays (his word: the idea is good). Docs only, no gate id.
- MX-68 pure module: the approved Max colour tokens (custom properties only) scoped to body[data-axplan=business_max], plus the tile rule; no widget selector, no content, no technology word. Code: src/lib/max-skin-pure.ts. Gate id BL-AWAM-MX-68.
- MX-69 component sets one body attribute only for Max and removes it again; renders one style block; MaxTile draws the gradient icon tile. Code: src/components/app/MaxSkin.tsx. Gate id BL-AWAM-MX-69.
- MX-70 AppShell mounts the Max look only for business_max (one line) and gives the rail items the coloured tiles; other plans render as before. Code: src/components/app/AppShell.tsx. Gate id BL-AWAM-MX-70.
- MX-71 Max has its OWN plan-card sentence (no Business Pro sentence, no 'Max parts' invention); Business Pro keeps its original sentence; no technology claim. Code: src/components/app/AppShell.tsx. Gate id BL-AWAM-MX-71.
- MX-72 phone navigation takes the same tiles only for Max (one build for all four devices); the ANEXOChat link takes tile = false by default. Code: src/components/app/MobileNav.tsx. Gate id BL-AWAM-MX-72.
- MX-73 the Max launcher Storage card shows only the used amount, never the account limit (a number is written only when the capacity is verified). Code: src/lib/max-dashboard-pure.ts. Gate id BL-AWAM-MX-73.
- MX-74 tests: scope, tokens only, no technology word, tile colours equal the launcher palette, wiring in the real files. Code: src/lib/max-skin-pure.test.ts. Gate id BL-AWAM-MX-74.
- MX-75 on Max the greeting shows the real emoji art (Fluent Emoji, MIT: sunrise, sun, city at dusk, crescent moon, loaded on demand) instead of the emoji; other plans keep the original emoji. Code: src/components/app/dashboard/Greeting.tsx. Gate id BL-AWAM-MX-75.
- MX-76 on Max the original storage strip says the used amount and Unlimited users (no limit number, no bar); other plans unchanged. Code: src/components/app/dashboard/Panels.tsx. Gate id BL-AWAM-MX-76.
- MX-77 on Max the Dashboard rail item wears the Home icon (rail and phone navigation). Code: src/components/app/AppShell.tsx. Gate id BL-AWAM-MX-77.
- MX-78 Max has its own ambient colours (sapphire, thin amber rim) instead of the Basic blue fallback that made the live shimmer look bright blue. Code: src/lib/fx.ts. Gate id BL-AWAM-MX-78.
- MX-79 the four greeting emoji artworks with the MIT notice kept in the file. Code: src/lib/greeting-emoji-art.ts. Gate id BL-AWAM-MX-79.
- MX-80 the two test accounts carry a neutral company domain (maxcompany.example.com, premiumcompany.example.com), never the founder's own company name; an idempotent step fixes accounts made earlier, only while the domain still ends with .axonetis.com, only for the two registered test accounts. Code: docs/cursor-work/server/max-account.sh. Gate id BL-AWAM-MX-80.
- MX-81 the cinematic layer of the approved Max demo is live code, Max scope only: running light along the top, drifting aurora, thin amber rim; it stops with prefers-reduced-motion and with the user's own graphics-off, calm and no-motion switches. Code: src/lib/max-skin-pure.ts. Gate id BL-AWAM-MX-81.
