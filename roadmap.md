> **FOUNDER TECHNOLOGY LAW (CAPITALS, HIS WORD 11 NOV 2026 03:21): BUILT INTO YOUR BROWSER: A RUST WEBASSEMBLY KERNEL, ONE KERNEL FOR THE WHOLE SITE. BACKEND ENGINE: RUST, TOKIO ASYNC RUNTIME, AXUM. ADVANCE NETWORK LAYER: LIVE WEBTRANSPORT OVER UDP, QUIC NATIVE PIPELINE, HTTP/3 (PRIMARY; H2/H1.1 ONLY FALLBACK), MEDIA OVER QUIC (MOQ, IETF STANDARDS TRACK) WITH SEAMLESS CROSS-PROTOCOL HTTP FALLBACK. WEBSITE: REACT 19, TYPESCRIPT, TANSTACK START & ROUTER, VITE 8, TAILWIND CSS 4, RADIX / SHADCN, FRAMER MOTION, GSAP, THREE.JS WITH 3D CINEMATIC FRONTEND. DATA & FILES: POSTGRESQL WITH ROW-LEVEL SECURITY, HETZNER STORAGE BOX FOR ATTACHMENTS, CLAMAV VIRUS SCANNING. POST-QUANTUM ON TOP: X25519MLKEM768 (ML-KEM-768) HYBRID KEY EXCHANGE ON EVERY TLS/QUIC LISTENER, AES-256-GCM ONLY, THEN POST-QUANTUM SIGNATURES (ML-DSA HYBRID WITH ED25519) AND OPENPGP PQC (RFC 9980) WHERE LISTED. NEVER BUILD OLDER TECHNOLOGY THAN THIS; A LISTED ITEM MISSING FROM THE CODE = OPEN GAP, NEVER GREEN. AUDIT: docs/claude/FOUNDER-TECH-AUDIT-11NOV.md.** <!--TECHLAW-->

- [x] SERVER NOW: actual Rust SFU media forwarding :3500 TCP / :3501 UDP banana, deploy karna, aur live packet-forward proof gate dena (sandbox par asli forwarding test GREEN)
- [ ] Add AV1→VP9→H.264→VP8 codec ladder and 3-layer simulcast
- [ ] Add Opus DTX/FEC SDP settings
- [ ] Add truthful P2P/TURN relay badge UI
- [ ] Add Phase 31A features to Business, Business Pro, AI Pro, AI Business, AI Executive package cards
- [ ] Verify Phase 31A and re-check roadmap
- [x] Page audit pass 2 — 21 lib features jo page par nahi thay ab wired (`docs/wire/27` "Page audit" table): MessageTruth drawer · ConversationTruthBar · DiscussInChat · CallConnectReport · Email this decision — READY, DONE sirf live proof par
- [x] READY (repo): file download manifest+stream (Phase 31C) · ThreadRescue · QuoteInChat — live proof baqi (docs/wire/26)
- [ ] Phase 31B translation layer: wrap public site pages (landing, plans, security, ownership, move-in, anexochat, auth, footer) with t()
- [ ] Phase 31B: wrap /app/* workspace panels with t()
- [ ] Phase 31B: run server/i18n/translate.py on Hetzner for all 29 locales, review RTL output

## WIRE (sirf copy-paste — koi edit nahi)

- [x] SERVER NOW: Storage Box registration se ghalat Founder JWT dependency hata kar protected SUPABASE4 service RPC lagana
- [ ] SERVER VERIFY: `SUPABASE4_*` protected values se mail pipe auto-sync, sender/recipient order aur queued mail retry ka live GREEN output
- [x] SERVER NOW: mail queue failure ko self-diagnosing/self-retry banana aur final mail gate GREEN karna
- [x] SERVER NOW: har real service port ko one-command deploy + truthful protocol gate dena; SFU ko jhoota DONE/200 na kehna
- [x] SERVER NOW: Postfix implicit TLS :465 aur Rust private readiness/metrics :3600 real listeners deploy karna
- [x] Phase 34 ko repeated runner se hata kar SQL-editor-only single source banana
- [x] Mail deploy/gate mein exact SPF, DKIM local-vs-DNS aur strict DMARC alignment green karna
- [x] Storage Box username har command mein `u659696` fix karna
- [x] Frontend runtime Hetzner + Bun only rakhna; external editor runtime calls na hon
- [x] docs/wire/01-sql-all.md — ek command se saari 59 SQL apply (`bash sql/apply-all.sh`)
- [x] docs/wire/02-sql-phase-by-phase.md — har phase ka apna copy-paste command
- [x] docs/wire/03-verify.md — DB verify (tables · functions · RLS · GRANT)
- [ ] SERVER: apply-all ka output GREEN=59 RED=0
- [ ] SERVER: verify.sh ka output — RLS OFF = 0, NO GRANT = 0
- [ ] NEXT: frontend + Caddy, founder side, ANEXOChat, ANEXOVideoCall — isi copy-paste format mein
- [x] SQL runner: shared DB failure ko 59 jhoote RED ki bajaye preflight par rokna aur asli error foran dikhana
- [x] SQL connection: hidden prompt, login verify ke baad hi protected env save; shell history/repo mein secret nahi
- [x] SQL runner: verified `/root/.anexomail.env` ko purani app env se pehle use karna
- [ ] SERVER: corrected runner se database preflight aur 59 SQL phases GREEN
- [ ] SQL ko ek-command self-healing apply mein wire karna; har purana conflicting function/table safely reconcile ho aur `GREEN=59 RED=0` live proof aaye

## AUDIT 8 Sep 2026 (poora repo)

- [x] Poore repo ke 1876 code errors 0 par — type-check + build green
- [x] Har page ka apna browser/search title (55 pages jo khali the)
- [x] CRM ke dono host repo-managed (`aicrm` + AI-free `crm`) — deploy khud wire karta hai
- [x] web-gate: CRM do host · AI host ke andar ke pages · har host par HTTP/3 · har awam host par founder-leak check
- [ ] SERVER: `bash server/caddy/deploy-sites.sh` + `bash server/gates/web-gate.sh` ka GREEN output (CRM hosts ke A record ke baad)
- [ ] SERVER: mail 13 addresses — SQL + `deploy-mail.sh` + `mail-gate.sh` GREEN

## WIRE GATES (sirf copy-paste — tarteeb se)

- [x] docs/wire/04-rust-engine.md — deploy + gate (/rpc/* asli response, HTTP/3, WT sach)
- [x] docs/wire/05-caddy-frontend.md — frontend build + Caddy sync + har route 200 gate (awam · founder · AI)
- [x] docs/wire/06-mail.md — server/mail/deploy-mail.sh (Postfix+Dovecot+DKIM) + round-trip gate; sirf DNS manual
- [x] docs/wire/07-payments.md — polar-payment deploy + webhook/DB gate
- [x] docs/wire/08-anexochat.md — feature-by-feature gate (message · file · search · receipts · timeline · provenance …)
- [x] docs/wire/09-anexovideocall.md — signaling · ICE · coturn relay · recording gate
- [x] docs/wire/10-final-audit.md — server/gates/all-gates.sh (7 blocks, ek command)
- [ ] SERVER: gate 2..7 ka asli output GREEN (jab tak nahi, ledger mein READY)
- [ ] SERVER: `bash server/deploy-all.sh` live output GREEN; blocker: Hetzner server par founder command run karega

## Founder single inbox (8 Sep 2026) — READY

- [ ] `sql/phase55_founder_single_inbox.sql` — founder inbox truth + recovery `anexomail27@gmail.com`
- [ ] `server/mail/deploy-mail.sh` — ek password (`FOUNDER_MAIL_PASSWORD`) + har address ki copy founder inbox mein
- [ ] verify: `docs/wire/19-founder-single-inbox.md` step 3 green

## 8 Sep 2026 — FINAL ADDRESS LIST (Phase 56)

- [x] `sql/phase56_mailbox_final.sql` — backup table, `nauman@`/`support@`/`trials@` delete,
      `postmaster@`/`abuse@`/`dmarc@` sirf forward -> `resolved@`, family accounts
      (`humzasherwani@`, `raanasherwani@`) business_pro + ai_executive 10,000 credits.
- [x] `server/mail/deploy-mail.sh` — final MAILBOXES/ALIASES, family ka apna password,
      founder copy sirf company addresses par, deleted maildirs backup + root delete.
- [x] `src/lib/founder-plan.ts` + `/app/founder` — sirf asli addresses + family group.
- [ ] Server par run + gate green (READY tak) — `docs/wire/20-final-addresses.md`
- [x] Founder short paths (`/mail` `/calendar` `/chat` `/anexochat` `/anexovideocall` …) — `docs/wire/21-founder-short-paths.md`
- [x] Local sweep: 144 pages sab 200/307, koi blank nahi
- [ ] Launch today proof order — `docs/wire/23-launch-today.md`
- [ ] Mail queue fix — `sql/phase57_mail_schema_heal.sql` + `docs/wire/22-mail-queue-fix.md` (READY)
- [x] mail-gate final list par sach bolta hai (12 addresses, spf_result column dot)
- [ ] ANEXOChat live proof — `bash server/gates/chat-gate.sh` output chahiye
- [x] Live `mb.org_id` + `cc_addrs` drift ka non-destructive final contract repo mein — `sql/phase58_mail_contract_final.sql`
- [ ] SERVER: phase58 ke baad `postqueue -p` empty + `mail-gate.sh` PASS-only
- [ ] AUTH: full user profile signup + password visibility + forgot/reset/change password real proof
- [ ] PRODUCT: awam/founder surfaces alag karke har real page/feature ka authenticated browser proof
- [x] READY (repo): login full-session handoff + operational workspace membership bridge; `no_workspace`/redirect-jolt regression live proof baqi (`docs/wire/26`)
- [x] READY (repo): Dovecot 143 listener gate protocol-safe + DKIM TXT sirf nayi key ya `SHOW_DKIM_TXT=1`; server gate proof baqi
- [x] READY (repo): Brain har deploy par `/opt/anexomail/.env` fresh load karta hai; account script website ke asli login ko test karta hai
- [x] READY (repo): founder + Humza + Raana shared ANEXOChat workspace aur do direct conversations; live browser message proof baqi

## Current request — 13 Dec 2026

- [x] Fix the preview typecheck: add the missing Business Max label entry to the existing FeatureGate plan metadata; no package limits or entitlements changed.
- [x] Keep Business Max/Premium extension guidance chat-only; no package implementation requested.

## Personal Polar products (16 Sep 2026)

- [x] Personal Basic £17/£187, Personal Pro+ £83/£913, Personal Premium £1,850/£18,500 ke 6 alag Polar product contracts banana
- [x] Personal checkout ko account-kind bound rakhna; existing Business products, prices aur entitlements unchanged
- [x] Personal Billing par sirf 3 cards, full yearly totals aur matching features dikhana
- [x] Personal product copy/metadata/ID placeholders aur E-series database wiring document karna
- [x] Focused payment tests 4/4 aur changed-file lint/format pass
- [ ] Project-wide typecheck ke unrelated existing errors aur signed-in Personal browser proof; live payment proof tak status READY

## ANEXOChat compact tools (20 Sep 2026)

- [x] READY (repo): tasks, promises, decisions aur file engine ko default-open chat flow se hata kar composer ke compact `+` tools panel mein rakhna
- [x] READY (repo): message hover actions ko fixed overlay banana; hover par bubble/footer width aur provenance text stretch band karna
- [ ] LIVE: authenticated desktop/mobile browser par `+` panel, upload/task controls aur message hover stability ka proof
