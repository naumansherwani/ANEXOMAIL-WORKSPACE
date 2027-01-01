#!/usr/bin/env bash
# ANEXOMAIL — Rust engine: EK build mein naye modules (Calendar v2 + People import) SAFE install, restore-on-fail.
#   git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:docs/cursor-work/server/rust-engine-install.sh)
#
# Kyun: har module ke liye alag script = alag cargo build = alag restart. Yeh script jo modules repo (origin/main) mein hain
# woh SAB ek hi build mein lagata hai: ek backup, ek build, ek restart, ek health check, ek rollback.
#   cal    -> server/rust/cal_core.rs    + cal_glue.rs     (invitations, RSVP, find-a-time)       [pehle E31 SQL chalayen]
#   book   -> server/rust/book_core.rs   + book_glue.rs    (Booking page /book/<handle>: slots, book, cancel/reschedule, mails)  [pehle E59 SQL; cal ke saath]
#   ics    -> server/rust/ics_core.rs + ics_glue.rs (cal_core.rs saath) (bahar ka calendar: ICS subscribe, SIRF padhne ke liye — SSRF-safe fetch, `calendar.sub.*`)  [pehle E73 SQL]
#   rooms   -> server/rust/rooms_core.rs + rooms_glue.rs (meeting rooms: `calendar.rooms.*`; room = pseudo-attendee @rooms.anexomail.com)  [pehle E82 SQL]
#   calfile -> server/rust/calfile_core.rs + calfile_glue.rs (meeting par files: `calendar.files.list|attach|remove`; bytes mail wale attach pipeline se — upload /file/attach, download /file/attach/get)  [pehle E74 SQL; E48 + attach module pehle se]
#   overlap-> server/rust/overlap_core.rs + overlap_glue.rs (Overlap Matrix `calendar.overlap`: team ka green/amber/red waqt)  [pehle E62 SQL; cal ke saath]
#   people -> server/rust/people_core.rs + people_glue.rs  (People / Leads import, move-to-people) [koi nayi SQL nahi]
#   team   -> server/rust/team_core.rs   + team_glue.rs    (team invitations + join link, members, Teams)  [pehle E33 SQL chalayen]
#   security -> server/rust/security_core.rs + security_glue.rs (Security page: asli sessions/devices/logins + live TLS)  [pehle E39 SQL]
#   evidence -> server/rust/evidence_core.rs + evidence_glue.rs (attach_core.rs saath) (appeal ke saboot: screenshots/PDF/docs — tokio stream upload, clamd, allowlist; appeal 20,000 characters; `appeal.device.open`)  [pehle E72 SQL; attach ke saath]
#   dav    -> server/rust/dav_core.rs    + dav_glue.rs    (CalDAV C1 sirf padhna: /dav/*, app password procs + secret calendar link /dav/feed/<key>.ics; Caddy alag: caddy-caldav.sh)  [pehle E80 + E81 SQL + .env CALDAV_PEPPER]
#   ansign  -> server/rust/ansign_core.rs + ansign_glue.rs (P4 AW-R52-A: dashboard answers signed with Ed25519 AND ML-DSA-65, keys at GET /rpc/answer-keys; 2 crates ed25519-dalek + fips204)  [koi SQL nahi]
#   orghead -> server/rust/orghead_core.rs + orghead_glue.rs (ORG-S2: head signer of the company audit chains (Ed25519 AND ML-DSA-65) + witness doors org.head.keys / org.witness.feed / org.witness.cosign; orghead_journal.rs + orghead_sig.rs + merkle_core.rs saath; 2 crates ed25519-dalek + fips204)  [pehle E225 SQL]
#   latency -> server/rust/latency_core.rs + latency_glue.rs (AX9b: p50/p95/p99 middleware, numbers 127.0.0.1:3601/latency)  [koi SQL nahi]
#   secpx  -> server/rust/secpx_core.rs + secpx_glue.rs (wave B2: security.proof, security.runProof; needs dnsauth + security)  [SQL E235 pehle]
#   crmw   -> server/rust/crmw_core.rs + crmw_glue.rs (wave B3: the nine CRM doors of crm.ts, four-eyes approvals)  [SQL E236 pehle]
#   acctx  -> server/rust/acctx_core.rs + acctx_glue.rs (S2 + S3: sign-up, review request, forgot/reset password, sign-in link, me.* account doors; needs loginx, sessx, authx, ansign)  [SQL E233 pehle]
#   dbscx  -> server/rust/dbscx_core.rs + dbscx_glue.rs (T7, 14 Dec 2026: device bound sessions the W3C DBSC way: dbsc.start, dbsc.refresh, the offer on a sign-in answer; OFF until AWAM_DBSC=observe; needs sessx, ansign, ring)  [SQL E239 pehle]
#   loginx -> server/rust/loginx_core.rs + loginx_glue.rs (S1b: auth.login, auth.refresh as public Rust doors, signed Ed25519 AND ML-DSA-65; needs sessx, authx, ansign)  [SQL E233 pehle]
#   wtrpc  -> server/rust/wtrpc_core.rs + wtrpc_glue.rs (WebTransport `/wt/rpc`: WASM kernel ka EK transport, har proc wohi dispatcher se; koi proc nahi rakhta)  [koi SQL nahi]
#   analytics -> server/rust/analytics_core.rs + analytics_glue.rs (Analytics Center: response debt, thread economics, deep work, leaks, promise SLA, forecast, team, founder overview)  [pehle E89 SQL]
#   workx  -> server/rust/workx_core.rs + workx_glue.rs (Pro: work.tasks, work.promises, crm.overview + 27 Oct: work.task.create/update, work.followThrough, work.note(.save), calendar.outcome.post — Bun se Rust, Tokio async; gate Pro+)  [koi SQL nahi]
#   crmx   -> server/rust/crmx_core.rs + crmx_glue.rs (CRM P1+P2: pipelines, custom fields, duplicate merge, web forms; public crm.form.get/submit)  [pehle E92 SQL]
#   trialx -> server/rust/trialx_core.rs + trialx_glue.rs (trial security/events/holds — Bun se Rust)
#   sessx  -> server/rust/sessx_core.rs + sessx_glue.rs (AW-SIGNIN S1, 13 Dec 2026: session.list, session.end; the devices that are really signed in, and ending one deletes the real sign-in session)  [pehle E233 SQL]
#   authx  -> server/rust/authx_core.rs + authx_glue.rs (auth.session: profile+workspace+plan+orgs — har page-load, Bun GET /api/auth/session se Rust)
#   contx  -> server/rust/contx_core.rs + contx_glue.rs (People/Companies/universal search: contacts.*, companies.*, search.universal — sab plans, Bun se Rust)
#   basx   -> server/rust/basx_core.rs + basx_glue.rs (storage x5, support.sla(PUBLIC)/drafts/draftDiscard, workspace.setActive — Bun se Rust; support drafts ka login-loophole band)
#   billpub -> server/rust/billpub_core.rs + billpub_glue.rs (B4: billing.guestIntent, PUBLIC, visitor checkout)
#   billx  -> server/rust/billx_core.rs + billx_glue.rs (Batch C1: billing.state, billing.stateHealth (FOUNDER-only, Bun loophole band), billing.claimGuest — padhne wale; paisa banane wale C2)
#   setx   -> server/rust/setx_core.rs + setx_glue.rs (Batch D: settings.list/explain/save/history/revert, integrations.* 10, founderSettings/founderIntegrations/founderSecurity.overview — founder-only; Business settings + Leo actions Bun par)
#   wsx    -> server/rust/wsx_core.rs + wsx_glue.rs (onboarding: workspace.personal + workspace.organisations — naya user ka workspace, Bun se Rust; invitations = team.invites.create pehle se Rust)
#   promx  -> server/rust/promx_core.rs + promx_glue.rs (compose Business Outcomes, Pro: commit.record/status/list/verify/economics/rate — SQL E97 PEHLE)
#   crmd   -> server/rust/crmd_core.rs + crmd_glue.rs (Pro CRM desk: crm.leads/deals + create/move/convert/work/thread/insights — Bun se Rust)
#   livex  -> server/rust/livex_core.rs + livex_glue.rs (Rule 52 G3 / Rule 56: crm.live radar+timeline+graph (Pro+) aur org.members — Bun se Rust, Tokio async; workx_core + cal_core chahiye)  [koi SQL nahi]
#   mailx  -> server/rust/mailx_core.rs  + mailx_glue.rs  (Pro mail actions: snooze/status/move/labels/assign, templates, Snoozed folder)  [koi SQL nahi]
#   b6     -> server/rust/b6_core.rs     + b6_glue.rs     (billing.portal: Polar customer portal — cancel/card/VAT; chaabi /etc/anexomail/pcp.key)  [koi SQL nahi]
#   b5     -> server/rust/b5_core.rs     + b5_glue.rs     (founder pages: move-in, release gate/lock/roadmap/QA run, revenue pipeline+lead, public status, outbox)  [koi nayi SQL nahi]
#   emoji  -> server/rust/emoji_core.rs + emoji_glue.rs (+ emoji_img.rs)  (Company emoji pack, AWAM ONLY; SQL E193 PEHLE; [OPT-IN: 2 pure-Rust crates image-webp + png]  MODULES=emoji bash <(...))
#   mig    -> server/rust/mig_core.rs    + mig_glue.rs (+ mig_imap.rs mig_mime.rs mig_run.rs)  (purana mailbox copy karna — IMAP App Password)
#             [pehle E35 SQL chalayen] [OPT-IN: default mein NAHI — Cargo.toml mein 2 crate judte hain (rustls, webpki-roots), isliye
#              sirf tab jab aap khud likhen:  MODULES=mig bash <(...)  ]
# Sirf kuch modules chahiye: MODULES="people" bash <(...)   (default: cal people team — jo repo mein hon)
#
# Kya karta hai (sirf anexomail-rust; polar-rust-payment :3400, Brain, web, Cargo.toml, .env ko haath nahi):
#   0. har module ke *_core.rs ke unit tests SERVER PAR chalata hai (std-only, kuch second) — fail => kuch nahi badalta.
#   1. LIVE src/main.rs ko repo se REPLACE nahi karta — har module ke liye chhoti jagah PATCH karta hai (anchor-based, idempotent):
#        `mod X_core; mod X_glue;` + (cal ke liye) public RSVP proc + authenticated procs. Anchor na mile => kuch nahi badalta.
#      Agar live main.rs mein yehi proc-naam pehle se kisi aur code ke paas hon => ruk jata hai (double-handling nahi).
#   2. src aur chalti binary ka backup (.bak.<ts>) pehle.
#   3. `nice cargo build --release` (kuch minute). Build FAIL => src wapas, purani binary chalti rehti hai, errors dikhata hai.
#   4. Build OK => pm2 restart anexomail-rust + /rpc/health; 200 na aaye => purani binary + src wapas.
#   5. Naye procs ka live saboot (nakli token se): Rust ne proc pakda ya nahi.
# Saath mein (alag "membership guard" step, GUARD=0 se band): Rust ki "user kis organisation ka hai" wali reads mein nikale hue
#   (revoked) member ko bahar rakhna — production mail path ka chhota, anchor-based, idempotent patch (founder "haan" 19 Oct 2026).
# Bun (Brain) fallback hamesha rehta hai: Rust 404/501/502/503 de to frontend purane route par girta hai — kuch toot'ta nahi.
set -uo pipefail
REPO="${REPO:-/opt/anexomail-web}"
TARGET="${TARGET:-/opt/anexomail-rust}"
RPC="${RPC:-http://127.0.0.1:3200}"
STAMP="$(date +%s)"
BIN="$TARGET/target/release/anexomail-rust"
LOG="/tmp/anexomail-rust-engine-build-$STAMP.log"
ALL_MODULES="cal book overlap ics calfile rooms people team locale device dnsauth security export attach attachup evidence dav b5 b6 mailx analytics workx crmx livex crmd trialx authx contx basx wsx billx billpub setx calexp promx signx wtrpc latency ansign orgx orgexp wimse2 orghead sessx loginx acctx secpx crmw dbscx meterx calrec wkd maxday photox mtasts livesse filex attroad attvault vaultwit perfq techwatch trustx sshwatch platx faultx consentx pkgx salesx crmset toolx skyx startx wallx"   # default. "mig" opt-in hai (MODULES=mig) kyunki woh Cargo.toml mein crate jodta hai.
# extra files jo kisi module ke core ke saath jaati hain (core unki #[path] se leta hai)
extras_of() { [ "$1" = dnsauth ] && echo "mail_core.rs mail_glue.rs"; case "$1" in attroad|meterx) echo "pace_core.rs";; calrec) echo "cal_core.rs";; maxday) echo "cal_core.rs";; mig) echo "mig_imap.rs mig_mime.rs mig_run.rs";; dnsauth) echo "pqcsig_core.rs pqclock_core.rs";; emoji) echo "emoji_img.rs mail_inline_core.rs";; book) echo "cal_core.rs";; overlap) echo "cal_core.rs";; ics) echo "cal_core.rs";; evidence) echo "attach_core.rs";; orgx) echo "merkle_core.rs";; orghead) echo "merkle_core.rs orghead_journal.rs orghead_sig.rs wimse2_core.rs wimse2_glue.rs wimse2_http.rs";; wimse2) echo "merkle_core.rs orghead_core.rs orghead_sig.rs wimse2_http.rs";; signx) echo "vault_core.rs";; acctx) echo "vault_core.rs passkey_core.rs passkey_glue.rs";; billx) echo "wimse_core.rs wimse_glue.rs";; livesse) echo "events_core.rs events_glue.rs";; attvault) echo "vaultmove_core.rs attvault_pg.rs";; esac; }
EXPLICIT="${MODULES:-}"
WANT="${MODULES:-$ALL_MODULES}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
show() { git -C "$REPO" show "origin/main:$1" 2>/dev/null; }

[ -f "$TARGET/src/main.rs" ] || { echo "FAIL: $TARGET/src/main.rs nahi mili — Rust engine yahan install nahi hai"; exit 2; }
command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"
command -v cargo >/dev/null 2>&1 || { echo "FAIL: cargo nahi mila"; exit 2; }

MODS=""
for m in $WANT; do
  show "server/rust/${m}_core.rs" >"$T/${m}_core.rs"; show "server/rust/${m}_glue.rs" >"$T/${m}_glue.rs"
  have_extra=1
  for x in $(extras_of "$m"); do show "server/rust/$x" >"$T/$x"; [ -s "$T/$x" ] || have_extra=0; done
  if [ -s "$T/${m}_core.rs" ] && [ -s "$T/${m}_glue.rs" ] && [ "$have_extra" -eq 1 ]; then MODS="$MODS $m"
  elif [ -n "$EXPLICIT" ]; then echo "FAIL: repo (origin/main) mein server/rust/${m}_core.rs / ${m}_glue.rs nahi — git fetch hua?"; exit 2
  else echo "   (module '$m' abhi repo mein nahi — chhod diya)"; fi
done
MODS="${MODS# }"
[ -n "$MODS" ] || { echo "FAIL: koi module nahi mila"; exit 2; }
# ansign (P4-4, the answer HMAC) reads the E90 session key through wtrpc_glue (session_key, host_of): the two modules always go together.
case " $MODS " in *" ansign "*) case " $MODS " in *" wtrpc "*) ;; *) echo "FAIL: module ansign needs module wtrpc (the session key for the answer MAC); install both"; exit 2;; esac;; esac
# AW-PQC N5 (23 Dec 2026): wkd uses orghead (witness login, signature check) and ansign (head signatures).
case " $MODS " in *" wkd "*) for need in orghead ansign; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module wkd needs module $need; install both"; exit 2;; esac; done;; esac
# ORG-S3W (13 Dec 2026): wtrpc signs the answers of verified doors through ansign_glue (sign_for_wt), so the dependency holds both ways.
case " $MODS " in *" wtrpc "*) case " $MODS " in *" ansign "*) ;; *) echo "FAIL: module wtrpc needs module ansign (signed answers over WebTransport); install both"; exit 2;; esac;; esac
# O-71 (17 Dec 2026): device (chat.device.vault) asks sessx_glue::session_trust, so device needs sessx.
# T7 (14 Dec 2026): dbscx (device bound sessions). The sign-in answers (loginx, acctx, the passkey doors) call dbscx_glue::offer and the Devices list (sessx) asks
# dbscx_glue::bound_sids, so these modules travel together; dbscx itself uses sessx_core, the answer signer (the receipt) and the ring crate (ES256).
for pair in "loginx dbscx" "sessx dbscx" "dbscx sessx" "dbscx ansign" "dnsauth ansign" "dnsauth mailx" "dnsauth wkd" "device sessx" "wkd mtasts" "mtasts ansign" "mtasts wkd" "salesx crmset" "crmset salesx"; do set -- $pair; case " $MODS " in *" $1 "*) case " $MODS " in *" $2 "*) ;; *) echo "FAIL: module $1 needs module $2; install both"; exit 2;; esac;; esac; done
case " $MODS " in *" dbscx "*) grep -qE '^ring *=' "$TARGET/Cargo.toml" || { echo "FAIL: module dbscx needs the ring crate in Cargo.toml (the passkey install adds it); nothing was changed"; exit 2; };; esac
# S1b (13 Dec 2026): loginx (the Rust sign-in doors) uses sessx_core (session id, device names) and authx_glue::session_body (the sign-in answer).
# calrec (17 Dec 2026, E249) signs the head of the meeting record with the answer keys (ansign_glue::sign_statement) and reads repeating meetings with cal_core.
# WIMSE (22 Dec 2026): billx signs its Polar engine call with the workload key (wimse_core + wimse_glue, ed25519-dalek from ansign).
case " $MODS " in *" billx "*) case " $MODS " in *" ansign "*) ;; *) echo "FAIL: module billx needs module ansign (ed25519 for the WIMSE workload key); install both"; exit 2;; esac;; esac
# attachup (23 Dec 2026, E265) signs the head of the attachment chain with the answer keys (ansign_glue::sign_statement) and hands the joined file to attach.
case " $MODS " in *" attachup "*) for need in attach ansign evidence attroad; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module attachup needs module $need; install both"; exit 2;; esac; done;; esac
# attroad (K11.1, 25 Dec 2026, SQL E279) signs the manifest of a stored file with the answer keys (ansign_glue::sign_statement), reads the store with the
# attach rules (attach_core) and answers a safe media type with the file rules (filex_core): install them together.
case " $MODS " in *" attroad "*) for need in attach ansign filex attachup; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module attroad needs module $need; install both"; exit 2;; esac; done;; esac
# attvault (K11.1 LV-14, his 26 Dec 2026 03:15 word, SQL E281): the key copy engine uses the vault id and hex of attroad_core and AES-256-GCM of the ring crate.
case " $MODS " in *" attvault "*) case " $MODS " in *" attroad "*) ;; *) echo "FAIL: module attvault needs module attroad; install both"; exit 2;; esac;; esac
# attvault V14-9 (his 26 Dec 2026 05:36 word, SQL E282): the alert mail is signed with the answer keys (ansign) and handed to the local mail server (mail_core of dnsauth).
case " $MODS " in *" attvault "*) for need in ansign dnsauth; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module attvault needs module $need; install both"; exit 2;; esac; done;; esac
# techwatch (K11.2 K2-24 + K2-17, his 27 Dec 2026 01:24 and 11:29 words): the notices are signed with the answer keys (ansign), mailed through the local
# mail server (mail_core of dnsauth), and the served chains are read with rustls and the web roots that the security module puts into Cargo.toml, with
# X25519MLKEM768 first from rustls-post-quantum that the attvault database road puts into Cargo.toml.
# trustx (K11.2 E284 writer, his 28 Dec 2026 02:54 word): receipts and heads are signed with the answer keys (ansign); the domain watch reads CAA, the served
# chain and the Let's Encrypt profiles with the techwatch code (techwatch_core, techwatch_glue).
case " $MODS " in *" trustx "*) for need in ansign techwatch wtrpc; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module trustx needs module $need; install both"; exit 2;; esac; done;; esac
# consentx (K11.3.E): the consent answers are signed and the passkey answer is read with ansign_core.
case " $MODS " in *" consentx "*) case " $MODS " in *" ansign "*) ;; *) echo "FAIL: module consentx needs module ansign; install both"; exit 2;; esac;; esac
# sshwatch (K11.2 ROOT-15, his 28 Dec 2026 04:32 and 04:36 words): the alerts are signed with the answer keys (ansign) and mailed through mail_core (dnsauth).
case " $MODS " in *" sshwatch "*) for need in ansign dnsauth; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module sshwatch needs module $need; install both"; exit 2;; esac; done;; esac
# AW-CLOSED-COUNTRIES (1 Jan 2027): the sign-in, sign-up, checkout and workspace doors ask the closed list (signx_core + signx_glue); the list of closed networks is signed with the answer keys.
for m in acctx loginx billx billpub startx; do case " $MODS " in *" $m "*) case " $MODS " in *" signx "*) ;; *) echo "FAIL: module $m asks the list of closed countries (signx); install both"; exit 2;; esac;; esac; done
case " $MODS " in *" wallx "*) for need in ansign billx; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module wallx needs module $need; install both"; exit 2;; esac; done;; esac
case " $MODS " in *" techwatch "*) for need in ansign dnsauth security attvault; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module techwatch needs module $need; install both"; exit 2;; esac; done;; esac
# vaultwit V14-8 (his 26 Dec 2026 05:36 word, SQL E282): the witness doors use the witness login (orghead_glue) and the two-signature check (orghead_sig).
case " $MODS " in *" vaultwit "*) for need in orghead attvault; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module vaultwit needs module $need; install both"; exit 2;; esac; done;; esac
# K11.1 (his 25 Dec 2026 06:08 words): every reader of the attachment store opens files through the shared opener (attroad_glue::open_*), so the mail
# sender (dnsauth carries mail_glue), the account export and the attach doors need attroad; attroad seals with AES-256-GCM from the ring crate the
# passkey install already put into Cargo.toml (no new crate).
for m in dnsauth export attach evidence; do case " $MODS " in *" $m "*) case " $MODS " in *" attroad "*) ;; *) echo "FAIL: module $m reads the attachment store through the shared opener; install attroad with it"; exit 2;; esac;; esac; done
case " $MODS " in *" attroad "*) grep -qE '^ring *=' "$TARGET/Cargo.toml" || { echo "FAIL: module attroad needs the ring crate in Cargo.toml (the passkey install adds it); nothing was changed"; exit 2; };; esac
case " $MODS " in *" calrec "*) for need in ansign; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module calrec needs module $need; install both"; exit 2;; esac; done;; esac
# K11.4: orghead (the witness login) asks the WIMSE mesh first, so it is never joined without it
case " $MODS " in *" orghead "*) case " $MODS " in *" wimse2 "*) ;; *) echo "FAIL: module orghead needs module wimse2; install both"; exit 2;; esac;; esac
case " $MODS " in *" loginx "*) for need in sessx authx ansign dnsauth; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module loginx needs module $need; install both"; exit 2;; esac; done;; esac
# S2 + S3 (13 Dec 2026): acctx (the account doors) uses loginx_glue (the common end of a sign-in), sessx_glue (forget an ended session) and the answer signer; its
# device key check needs the ring crate, which the passkey install put into Cargo.toml (no new crate is added here).
case " $MODS " in *" acctx "*) for need in loginx sessx authx ansign; do case " $MODS " in *" $need "*) ;; *) echo "FAIL: module acctx needs module $need; install both"; exit 2;; esac; done
  grep -qE '^ring *=' "$TARGET/Cargo.toml" || { echo "FAIL: module acctx needs the ring crate in Cargo.toml (the passkey install adds it); nothing was changed"; exit 2; }
  grep -q 'mod passkey_glue;' "$TARGET/src/main.rs" || { echo "FAIL: module acctx expects the passkey doors to be installed (mod passkey_glue in main.rs); nothing was changed"; exit 2; };; esac
echo "modules: $MODS"

# live Cargo.toml ki edition (2024 upgrade ke baad bhi wahi; na mile to 2021). Live compiler: rust-toolchain.toml (agar hai) — `cd "$TARGET"` se rustc wahi leta hai.
EDITION="$(grep -E '^edition[[:space:]]*=' "$TARGET/Cargo.toml" 2>/dev/null | head -1 | tr -d ' "' | cut -d= -f2)"; EDITION="${EDITION:-2021}"
echo "== 0) pre-flight: unit tests (server par)"
echo "   (rustc $(cd "$TARGET" && rustc --version | cut -d' ' -f2), edition $EDITION)"
# FAST TESTS (his 28 Dec 2026 00:17 word: "YEH SERVER PE WEB INTALLL BHUT TIME LETA HAI YEH BHI FIX KERO"): before, every
# module's core tests were compiled one after another on every Rust install (about 120 rustc runs). Now (1) a core file whose
# exact bytes already passed with the same compiler and edition is NOT compiled again (pass cache keyed by SHA-256 of the file,
# the rustc version and the edition; a changed byte or a new compiler = tested again), and (2) the rest compile in parallel, one per
# core. A failure still stops everything before anything is installed, exactly as before.
RTC="${RUST_TEST_CACHE:-/var/lib/anexomail/rust-core-tests}"; mkdir -p "$RTC" 2>/dev/null; chmod 700 "$RTC" 2>/dev/null
RVER="$(cd "$TARGET" && rustc --version 2>/dev/null)"; RBIN="$(cd "$TARGET" && (rustup which rustc 2>/dev/null || command -v rustc))"
JOBS="$(nproc 2>/dev/null || echo 2)"; [ "$JOBS" -ge 1 ] 2>/dev/null || JOBS=2
T_TESTS=$SECONDS; n_cached=0; n_run=0; todo=""
for m in $MODS; do
  # the key also covers every file the core pulls in (#[path = ".."], include_str!/include_bytes!), so a change there tests again
  inc=""; queue="${m}_core.rs"
  while [ -n "$queue" ]; do   # every file pulled in, also by a pulled-in file (nested), each once
    next=""
    for q in $queue; do
      for f in $(grep -oE '#\[path *= *"[^"]+"\]|include_(str|bytes)!\( *"[^"]+"' "$T/$q" 2>/dev/null | sed -E 's/.*"([^"]+)".*/\1/' | sort -u); do
        case " $inc " in *" $f "*) ;; *) inc="$inc $f"; case "$f" in *.rs) next="$next $f";; esac;; esac
      done
    done
    queue="$next"
  done
  k="$({ cat "$T/${m}_core.rs" 2>/dev/null; for f in $inc; do printf '\n#%s\n' "$f"; cat "$T/$f" 2>/dev/null || echo MISSING; done; printf '%s|%s' "$RVER" "$EDITION"; } | sha256sum | cut -c1-64)"
  if [ -f "$RTC/$m.$k" ]; then n_cached=$((n_cached+1)); else todo="$todo $m:$k"; fi
done
for mk in $todo; do
  m="${mk%%:*}"
  rm -f "$T/rustc-$m.log" "$T/test-$m.log" "$T/rc-$m" "$T/${m}_core_test"
  while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do sleep 0.2; done
  ( cd "$T" && "$RBIN" --edition "$EDITION" --test "${m}_core.rs" -o "${m}_core_test" >"$T/rustc-$m.log" 2>&1 && "./${m}_core_test" >"$T/test-$m.log" 2>&1; echo $? >"$T/rc-$m" ) &
  n_run=$((n_run+1))
done
wait
for mk in $todo; do
  m="${mk%%:*}"; k="${mk#*:}"; trc="$(cat "$T/rc-$m" 2>/dev/null || echo 1)"
  echo "   $m: $(grep -E '^test result' "$T/test-$m.log" 2>/dev/null | head -1)"
  [ "$trc" = 0 ] || { echo "!! $m unit tests FAIL — kuch install nahi hua. Output Claude ko paste karein:"; head -20 "$T/rustc-$m.log" | cut -c1-180; tail -15 "$T/test-$m.log" 2>/dev/null | cut -c1-180; exit 1; }
  : >"$RTC/$m.$k"
done
echo "   tests: $n_run compiled now ($JOBS at a time), $n_cached unchanged and already passed; TIME tests (seconds): $((SECONDS - T_TESTS))"

# live main.rs par patch (idempotent) — pre-flight aur asli dono mein yehi
patch_main() { python3 - "$1" "$MODS" <<'PY'
import sys,re
p=sys.argv[1]; mods=sys.argv[2].split(); s=open(p).read()
CFG={
 "cal":    {"public": True,  "label": "calendar",  "procs": ['"calendar.create"','"calendar.availability"','"calendar.focus"']},
 # book (B7c): Booking page anexomail.com/book/<handle> — slots, booking, cancel/reschedule, mails. SQL E59 PEHLE. cal module ke saath (cal_core.rs share).
 "book":   {"public": True,  "label": "booking",   "need_mods": ["signx_core"], "procs": ['"booking.page.get"','"booking.page.set"','"booking.public.book"'],
            "public_call": "public(&proc, &input, &headers)"},
 # overlap (W1 / calendar #4b): `calendar.overlap` — team ke working hours + OOO + free/busy se green/amber/red matrix aur best times. SQL E62 PEHLE. cal module ke saath (cal_core.rs share).
 "overlap": {"public": False, "label": "overlap",   "procs": ['"calendar.overlap"']},
 # ics (#4c): bahar ka calendar. calendar.sub.add/list/update/remove/refresh/events. Server khud fetch karta hai (https:443, public IP pin, 5 MB, 10 s). SQL E73 PEHLE. cal_core.rs saath (extras).
 "ics":    {"public": False, "label": "ics-subscribe", "procs": ['"calendar.sub.add"','"calendar.sub.list"','"calendar.sub.update"','"calendar.sub.remove"','"calendar.sub.refresh"','"calendar.sub.events"']},
 # calfile (#5): meeting par files. calendar.files.list/attach/remove. Upload/download mail wale attach routes (/file/attach, /file/attach/get). SQL E74 PEHLE (E48 ke baad).
 "calfile": {"public": False, "label": "calfile",   "procs": ['"calendar.files.list"','"calendar.files.attach"','"calendar.files.remove"']},
 # rooms (#8): meeting rooms/resources. calendar.rooms.list|create|archive|state|book|release|schedule. SQL E82 PEHLE (E31 ke baad). Room address (@rooms.anexomail.com) par invite mail kabhi nahi (cal_glue skip).
 "rooms":  {"public": False, "label": "rooms",     "procs": ['"calendar.rooms.list"','"calendar.rooms.create"','"calendar.rooms.archive"','"calendar.rooms.state"','"calendar.rooms.book"','"calendar.rooms.release"','"calendar.rooms.schedule"'],
            "need_mods": ["cal_core", "cal_glue"]},
 "people": {"public": False, "label": "people",    "procs": ['"people.import"','"crm.leadsImport"','"crm.leadsMoveToPeople"']},
 "team":   {"public": True,  "label": "team",      "procs": ['"team.members.list"','"team.invites.create"','"team.invite.accept"'],
            # K10 (25 Dec 2026): a Viewer reads mail but does not send it. Guard right after the token, before EVERY module hook (also the frozen mail door).
            "guard_marker": "team_glue::viewer_block(",
            "guard_code": '    // K10 — a Viewer does not send mail (team_glue::viewer_block)\n    if let Some(r) = team_glue::viewer_block(&proc, &token, &input).await {\n        return r;\n    }\n\n'},
 # emoji (QC1e D4A, AWAM ONLY): Company emoji pack `emoji.pack.*`. SQL E193 PEHLE. OPT-IN (2 pure-Rust crates: image-webp + png). emoji_img.rs glue ke andar #[path] se judti hai.
 "emoji":  {"public": False, "label": "emoji",     "procs": ['"emoji.pack.list"','"emoji.pack.add"','"emoji.pack.quota"']},
 "mig":    {"public": False, "label": "migration", "procs": ['"migration.start"','"migration.providers"','"migration.verify"']},
 "locale": {"public": True,  "label": "locale",    "procs": ['"locale.pref"','"locale.bundle"','"locale.pref.set"']},
 # device: procs khaali JAAN-BOOJH kar — chat arm mein wohi naam hain (dead fallback rehta hai); yeh module unhein chat gate se PEHLE har plan ke liye pakadta hai.
 "device": {"public": False, "label": "device",    "procs": []},
 # dnsauth (D2): `mail.domains.verify` ko mail dispatch se PEHLE pakadta hai (authoritative NS); main.rs wala DoH arm dead fallback.
 "dnsauth": {"public": False, "label": "dnsauth",   "procs": [], "need_mods": ["pqcsig_core", "pqclock_core"],
           # E271 (24 Dec 2026): the mail retention timer (MAIL_RETENTION_TIMER=off switches it off); moves old conversations to Trash through ONE SQL door
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // E271 — mail retention timer: the window the company owner chose, Trash only, through SQL E271\n    tokio::spawn(dnsauth_glue::retention_loop());\n',
              'main: mail retention timer', 'dnsauth_glue::retention_loop')]},
 # security (E39): Security page sach — auth.sessions / device_vault / audit log / live TLS. Pehle E39 SQL chalayen.
 "security": {"public": False, "label": "security",  "procs": ['"security.dashboard"','"security.sessions"']},
 # export (G36): asli data export (ZIP stream) + apni integrity halat. Extra HTTP route: GET /file/account-export?t=<ticket> (/file/download ke baad). SQL E44 PEHLE.
 "export": {"public": False, "label": "export",    "procs": ['"account.export.ticket"','"account.integrity.me"','"account.integrity.appeal"'],
            "route_marker": "export_glue::download",
            "route_after": '.route("/file/download", get(file_download))',
            "route_add": '.route("/file/account-export", get(export_glue::download))',
            # G37: blocked account guard — token ke foran baad, SAB module hooks se pehle
            "guard_marker": "export_glue::blocked(",
            "guard_code": '    // G37 — blocked/purged account: sirf export / halat / apna delete (export_glue::blocked)\n    if let Some(r) = export_glue::blocked(&proc, &token).await {\n        return r;\n    }\n\n'},
 # evidence (E72): appeal ke saboot. POST /file/appeal-evidence (tokio stream, per-user ek upload, server par 8 tak), GET /file/appeal-evidence/get?id= (malik ya reviewer).
 # `appeal.device.open` = device appeal (20..20,000 characters) + files EK transaction mein. Blocked user ko yeh procs allowed (export_core). SQL E72 PEHLE. attach_core.rs saath chahiye (need_mods).
 "evidence": {"public": False, "label": "appeal-evidence", "procs": ['"appeal.evidence.limits"','"appeal.evidence.remove"','"appeal.evidence.list"','"appeal.device.open"'],
            "need_mods": ["attach_core"],
            "route_marker": "evidence_glue::upload",
            "route_after": '.route("/file/download", get(file_download))',
            "route_add": '.route("/file/appeal-evidence", post(evidence_glue::upload))\n        .route("/file/appeal-evidence/get", get(evidence_glue::download))'},
 # dav (#6 CalDAV C1, sirf padhna): GET/PROPFIND/REPORT /dav/* (Basic + app password) + procs caldav.apppw.create|list|revoke. SQL E80 PEHLE. Env CALDAV_PEPPER (24+ akshar) .env mein — na ho to DAV 503.
 # Routes Caddy ke peeche (caddy-caldav.sh). cal_core.rs ka `mod` chahiye (need_mods).
 "dav":    {"public": False, "label": "caldav", "procs": ['"caldav.apppw.create"','"caldav.apppw.list"','"caldav.apppw.revoke"','"caldav.feed.create"','"caldav.feed.list"','"caldav.feed.revoke"'],
            "need_mods": ["cal_core"],
            "route_marker": "dav_glue::handle",
            "route_after": '.route("/file/download", get(file_download))',
            "route_add": '.route("/dav", axum::routing::any(dav_glue::handle))\n        .route("/dav/", axum::routing::any(dav_glue::handle))\n        .route("/dav/{*rest}", axum::routing::any(dav_glue::handle))'},
 # b5 (G40): founder pages ki Bun-only calls Rust par — move-in, release gate/lock/roadmap, revenue pipeline/lead, public status, offline outbox. Koi nayi SQL nahi.
 # Public procs ko request headers chahiye (revenue.lead ki IP rate-limit) — isliye public_call alag.
 "b5":     {"public": True,  "label": "founder-pages", "need_mods": ["signx_core"], "procs": ['"movein.capacity"','"revenue.lead"','"status.public"','"founder.release.run"'],
            "public_call": "public(&proc, &input, &headers)"},
 # b6 (G16): `billing.portal` — Polar customer portal (cancel/card/VAT). Polar engine :3400 ko MUHAR-band call; chaabi /etc/anexomail/pcp.key (polar-control-plane-install.sh banata hai). Koi SQL nahi.
 "b6":     {"public": False, "label": "billing-portal", "procs": ['"billing.portal"']},
 # mailx (M1/M2): Pro mail actions Rust PRIMARY — snooze/status/move/labels/assign, templates save/delete, `mail.threads` (inbox hides snoozed, folder "snoozed").
 # `mail.threads` live main.rs mein pehle se hai (dispatch_mail) — mailx_glue::owns usay jaan-boojh kar pehle pakadta hai aur main.rs ka `mail_query_threads` hi chalata hai (list ka code dobara nahi likha). Koi SQL nahi.
 "mailx":  {"public": False, "label": "mail-pro-actions", "procs": ['"mail.snooze"','"mail.status"','"mail.move"','"mail.labels.update"','"mail.assign"','"mail.templates.save"','"mail.templates.delete"']},
 # analytics (Phase 24 / E89): Analytics Center ka asli backend. Package gate Rust mein (debt har plan, economics+deep work Pro+, baqi Business+). SQL E89 PEHLE.
 # workx: Work tasks + promise inbox + CRM overview (Pro+). Pehle Bun-only the (kernel_status_404 fallback). Gate Rust mein; koi SQL nahi.
 "workx": {"public": False, "label": "workx", "procs": ['"work.tasks"','"work.promises"','"crm.overview"','"work.task.create"','"work.task.update"','"work.followThrough"','"work.note"','"work.note.save"','"calendar.outcome.post"']},
 # crmx (Pro CRM P1+P2, founder "haan" 26 Oct): pipelines/fields/forms/merge. Gate Pro+ Rust mein; cap SQL function mein (race-free). SQL E92 PEHLE. Public: crm.form.get/submit (bina login).
 "crmx": {"public": True, "label": "crmx", "procs": ['"crm.pipelines.list"','"crm.pipelines.save"','"crm.pipelines.delete"','"crm.fields.list"','"crm.fields.save"','"crm.fields.delete"','"crm.custom.set"','"crm.dups.list"','"crm.merge"','"crm.forms.list"','"crm.forms.save"','"crm.forms.delete"','"crm.form.get"','"crm.form.submit"']},
 # livex (Rule 52 G3, Rule 56): crm.live (Pro+) + org.members. Pehle Bun-only the (kernel_status_404). Koi SQL nahi. workx_core (plan gate) + cal_core (parse_ts) chahiye.
 "livex": {"public": False, "label": "livex", "procs": ['"crm.live"','"org.members"'], "need_mods": ["crmx_core", "crmx_glue", "cal_core", "workx_core"]},
 # orgx (P7 AW-MIGRATE, 11 Dec 2026, Org area): the 19 Org procedures the screens call + 6 thin extras (breakGlass.revoke, staffAccess, evidencePack, chainProof, membersAsOf, riskScan); ORG-S3 (12 Dec 2026, SQL E231): org.export.make and org.export.fetch. org.members / org.mailboxes.* stay in livex / mail. Writes go ONLY through the E224 SQL doors, so SQL E224 PEHLE.
 # merkle_core.rs (awam's own copy of the RFC 9162 rule, sha2 already in Cargo.toml) comes as an extra file; the founder god view is founder code and is not here.
 "orgx": {"public": False, "label": "orgx", "procs": ['"org.overview"','"org.roles"','"org.privilegeRadar"','"org.departments"','"org.policies"','"org.policies.simulate"','"org.policies.toggle"','"org.sessions"','"org.sessions.kill"','"org.anomalies"','"org.proof"','"org.audit"','"org.audit.verify"','"org.compliance"','"org.graph"','"org.breakGlass"','"org.breakGlass.grant"','"org.members.blastRadius"','"org.members.revoke"','"org.breakGlass.revoke"','"org.staffAccess"','"org.evidencePack"','"org.chainProof"','"org.membersAsOf"','"org.riskScan"','"org.export.make"','"org.export.fetch"'], "need_mods": ["merkle_core"]},
 # orghead (ORG-S2, phase BL-AWAM-ORG, 11 Dec 2026): the Rust head signer of the company audit chains + the three public doors for witnesses and the head keys. SQL E225 PEHLE (needs E224).
 # public doors (the caller is a witness program with its own login, not a person): org.head.keys, org.witness.feed, org.witness.cosign. ONE hook in main(): the signer loop is spawned next to the other workers.
 # merkle_core.rs (RFC 9162) and orghead_journal.rs (SHA-512 journal) come as extra files; no new crate beyond ed25519-dalek + fips204 (same as ansign).
 # wkd (AW-PQC N5, his 23 Dec 2026 08:35 word): Business Max public key directory (WKD draft-22: GET/HEAD /.well-known/openpgpkey/...) + directory head signer
 # (Ed25519 AND ML-DSA-65) + witness doors wkd.witness.feed / wkd.witness.cosign of the key log (C2SP tlog-witness). Needs orghead (witness login, verify) and ansign. SQL E266 PEHLE.
 "wkd":    {"public": True, "label": "wkd", "procs": ['"wkd.witness.feed"','"wkd.witness.cosign"'], "public_call": "public(&proc, &input, &headers)",
            "route_marker": "wkd_glue::serve",
            "route_after": '.route("/file/download", get(file_download))',
            "route_add": '.route("/.well-known/openpgpkey/{*rest}", get(wkd_glue::serve))\n        .route("/wkd/tls-ask", get(wkd_glue::tls_ask))',
            "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // AW-PQC N5: Business Max key directory head signer (Ed25519 AND ML-DSA-65), WKD_HEAD_SIGNING=off switches it off\n    tokio::spawn(wkd_glue::signer_loop());\n',
              'main: wkd head signer loop', 'wkd_glue::signer_loop')
           ]},
 "orghead": {"public": True, "label": "orghead", "procs": ['"org.head.keys"','"org.witness.feed"','"org.witness.cosign"'], "public_call": "public(&proc, &input, &headers)", "need_mods": ["merkle_core", "orghead_journal", "orghead_sig", "wimse2_http", "wimse2_core", "wimse2_glue"],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // ORG-S2 — head signer of the company audit chains (Ed25519 AND ML-DSA-65), default ON, ORG_HEAD_SIGNING=off switches it off\n    tokio::spawn(orghead_glue::signer_loop());\n',
              'main: head signer loop', 'orghead_glue::signer_loop')
           ]},
 # crmd (Rule 52/56, Pro CRM desk): crm.leads/deals list + createLead/createDeal/moveDeal/convertLead/dealWork/dealThread/insights — Pehle Bun-only (browser POST /api/crm/leads). Koi SQL nahi. Gate Pro+ Rust mein.
 "crmd": {"public": False, "label": "crmd", "procs": ['"crm.leads"','"crm.deals"','"crm.createLead"','"crm.createDeal"','"crm.moveDeal"','"crm.convertLead"','"crm.dealWork"','"crm.dealThread"','"crm.insights"','"work.promise.commit"','"work.promise.dismiss"','"crm.memory"'], "need_mods": ["crmx_core", "crmx_glue", "cal_core", "workx_core"]},
 # trialx (Rule 52/56): trial lifecycle ke baaqi 3 procs (security/events/holds) — state/start/claim/address/activate pehle se Rust par. Sirf login (har plan). Koi SQL nahi.
 # wsx (Rule 52/56): onboarding workspace banana (personal/organisations), sab plans (login). Koi SQL nahi. Bun twin fallback.
 "wsx": {"public": False, "label": "wsx", "procs": ['"workspace.personal"','"workspace.organisations"']},
 # billx (Batch C1, Rule 52/56/57): billing padhne wale 3 raaste, Polar ko call nahi. stateHealth founder-only. Koi SQL nahi.
 # wimse2 (K11.4, SQL E286, his 28 Dec 2026 word): the WIMSE mesh of our own programs: door wimse.wit (a witness proves itself with its
 # registered keys and gets a workload identity), one middleware over the six witness doors (both request signatures, one-time nonce,
 # chained proof line, signed answer). The old witness token closes for a witness once it proved itself (the ratchet, in the database).
 "wimse2": {"public": True, "label": "wimse2", "procs": ['"wimse.wit"'], "public_call": "public(&proc, &input, &headers)", "need_mods": ["merkle_core", "orghead_core", "orghead_sig", "wimse2_http"],
           "late_replace": [
             ('        .layer(cors);\n',
              '        .layer(axum::middleware::from_fn(wimse2_glue::mw))\n        .layer(cors);\n',
              'router: WIMSE proof of our own programs', 'wimse2_glue::mw'),
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // K11.4: the WIMSE auto audit (WIMSE_AUDIT=off stops it)\n    tokio::spawn(wimse2_glue::audit_loop());\n',
              'main: WIMSE auto audit loop', 'wimse2_glue::audit_loop')
           ]},
 "billx": {"public": False, "label": "billx", "procs": ['"billing.state"','"billing.stateHealth"','"billing.claimGuest"','"billing.settle"','"billing.intent"','"billing.changePlan"','"billing.receipts"','"billing.receipt"','"billing.rhythm"'], "need_mods": ["wimse_core", "wimse_glue"]},
 # billpub (B4, 20 Dec 2026, row 10 P7 AW-MIGRATE): checkout for a VISITOR (no sign-in). PUBLIC; headers for the brake per network address.
 # Uses billx_core (product list) and billx_glue (the signed Polar engine call), so billx comes first in ALL_MODULES. Koi SQL nahi.
 "billpub": {"public": True, "label": "billpub", "need_mods": ["signx_core"], "procs": ['"billing.guestIntent"','"billing.checkoutStatus"'],
             "public_call": "public(&proc, &input, &headers)"},
 # meterx (SQL E245, his 16 Dec 2026 06:30 word: O-59 close it now): the monthly transfer meter, read only, every package; dashboard.* = a signed and kernel-verified answer.
 "meterx": {"public": False, "label": "meterx", "procs": ['"dashboard.transfer"'], "need_mods": ["pace_core"]},
 # filex (P7.1 P7 wave D, his 25 Dec 2026 00:27 word): the ten file.* doors, input checked before SQL, no raw database text, browser evidence only the human steps.
 # procs khaali JAAN-BOOJH kar (device/dnsauth jaisa): live main.rs ke chat arm mein wohi naam hain; yeh module unhein chat gate se PEHLE pakadta hai.
 # orgexp (P7.2 AW-DX, SQL E277, his 25 Dec 2026 01:38 word): the Org one-click export. Road WebTransport primary, HTTP/3 fallback; the engine only streams.
 # org.export.ticket in the signed org. area; GET /rpc/org.export.download?t= one-use ticket, ZIP page by page, manifest SHA-256 + SHA-512, receipt Ed25519 + ML-DSA-65.
 "orgexp": {"public": False, "label": "orgexp", "procs": ['"org.export.ticket"'], "need_mods": ["export_core", "orgx_core", "orgx_glue"],
           "late_replace": [
             ('        .layer(cors);\n',
              '        .layer(axum::middleware::from_fn(orgexp_glue::mw))\n        .layer(cors);\n',
              'router: org export download middleware cors se andar', 'orgexp_glue::mw')
           ]},
 # attroad (K11.1 ATTACHMENT ROAD, SQL E279, his 25 Dec 2026 05:50 and 06:08 words): the verified download. Road WebTransport primary (/wt/attachdown, one stream
 # per part), HTTP/3 fallback (GET /file/attach/part); file.attach.plan and file.attach.done in the signed file. area. Every part is hashed again (SHA-256 AND
 # SHA-512) and proven inside the signed RFC 9162 root before it leaves; the browser checks it again before it keeps it.
 "attroad": {"public": False, "label": "attroad", "procs": ['"file.attach.plan"','"file.attach.done"','"file.attach.upload.state"'], "need_mods": ["attach_core", "filex_core", "attachup_core", "pace_core"],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // K11.1 ATT-27: the background sealer (works only while the E279 switch is ON; ATTACH_SEALER=off stops it)\n    tokio::spawn(attroad_glue::seal_loop());\n',
              'main: attachment sealer loop', 'attroad_glue::seal_loop'),
             ('        .layer(cors);\n',
              '        .layer(axum::middleware::from_fn(attroad_glue::mw))\n        .layer(cors);\n',
              'router: attachment part road middleware cors se andar', 'attroad_glue::mw'),
             ('    let Ok(request) = incoming.await else { return };\n',
              '    let Ok(request) = incoming.await else { return };\n    if attroad_glue::wt_wants(request.path()) {\n        return attroad_glue::wt_serve(request).await;\n    }\n',
              'wt_session: /wt/attachdown ko attroad_glue ko do', 'attroad_glue::wt_wants(request.path())')
           ]},
 # attvault (K11.1 LV-14, his 26 Dec 2026 03:15 word "GATES NEXT CHAIMRAN KA HUKAM SHURU KERO HUB KA KAAM", SQL E281): the engine half of the
 # automatic key copy. No browser door (procs empty); one Tokio loop: enroll once, make the key once, put, write to the backup storage, read back,
 # open in memory, prove; daily check (B-7), monthly open test (B-7, B-8), automatic recovery, random source health tests (B-13).
 "attvault": {"public": False, "label": "attvault", "procs": [], "need_mods": ["attroad_core", "vaultmove_core", "attvault_pg"],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // K11.1 LV-14: the key copy engine (ATTACH_VAULT_ENGINE=off stops it)\n    tokio::spawn(attvault_glue::vault_loop());\n',
              'main: key copy engine loop', 'attvault_glue::vault_loop')
           ]},
 # vaultwit (K11.1 LV-14 V14-8, his 26 Dec 2026 05:36 word "Witness b ka dastakhat ... SQL E282 aur witness program"): the two witness doors of the key
 # copy record; only a registered witness reaches them (E225 login); both signatures are checked here before SQL E282 attach_vault_cosign282.
 "vaultwit": {"public": True, "label": "vaultwit", "procs": ['"attvault.witness.feed"','"attvault.witness.cosign"'], "public_call": "public(&proc, &input, &headers)",
              "need_mods": ["orghead_sig"]},
 "filex": {"public": False, "label": "filex", "procs": [],
           # his 25 Dec 2026 00:44 word: the byte roads join Rust at the advanced level, then the Bun files.ts fallback is archived.
           # ONE middleware layer (POST /file/chunk, GET /file/download answered before the old main.rs handlers, whose text stays) and
           # the WebTransport road /wt/filechunk (one QUIC stream per chunk, Rust + Tokio).
           "late_replace": [
             ('        .layer(cors);\n',
              '        .layer(axum::middleware::from_fn(filex_glue::mw))\n        .layer(cors);\n',
              'router: file byte roads middleware cors se andar', 'filex_glue::mw'),
             ('    let Ok(request) = incoming.await else { return };\n',
              '    let Ok(request) = incoming.await else { return };\n    if filex_glue::wt_wants(request.path()) {\n        return filex_glue::wt_serve(request).await;\n    }\n',
              'wt_session: /wt/filechunk ko filex_glue ko do', 'filex_glue::wt_wants(request.path())')
           ]},
 # photox (SQL E272, his 24 Dec 2026 07:00 word): the profile photo vault at Hub level and above, every package and every member: two sizes (720 + 192) read again from their own
 # bytes, ClamAV on both (fail closed, Tokio join), SHA-256 AND SHA-512, the designation under the photo. me.* = signed, kernel-verified answers.
 "photox": {"public": False, "label": "photox", "procs": ['"me.photo.put"','"me.photo.remove"','"me.photo.get"','"me.photo.meta"','"me.photo.team"','"me.photo.receipt"','"me.photo.history"','"me.photo.export"','"me.designation.set"','"me.designation.history"']},
 # techwatch (K11.2 K2-24 + K2-17, his 27 Dec 2026 01:24 and 11:29 words "her new world main jo bhi naya aye ga seedha security@anexomail.com pe alert aye ga"):
 # no browser door (procs empty); one Tokio loop: every 6 hours the Let's Encrypt production directory, the CAA of anexomail.com, the IETF state of the
 # Merkle Tree Certificates draft and the served chains (a P-256 CA before 15 March 2027); a notice signed with Ed25519 AND ML-DSA-65 to security@.
 "techwatch": {"public": False, "label": "techwatch", "procs": [],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // K11.2 K2-24 + K2-17: the technology watch (TECHWATCH=off stops it)\n    tokio::spawn(techwatch_glue::watch_loop());\n',
              'main: technology watch loop', 'techwatch_glue::watch_loop')
           ]},
 # sshwatch (K11.2 ROOT-15, his 28 Dec 2026 04:32 and 04:36 words "security@anexomail.com main server ek second main email ker dai ga alert send ker dai ga ip ke saath
 # aur countries" and "5 LAYER SECURITY"): no browser door (procs empty); one Tokio loop every 15 s: trusted sshd journal lines, whois place, the kernel guard,
 # SQL E287 decides bans (layers 2 and 3) and makes the alert texts, the engine puts the bans into nftables and mails signed alerts to security@. SSHWATCH=off stops it.
 "sshwatch": {"public": False, "label": "sshwatch", "procs": [],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // K11.2 ROOT-15: the sign-in watch (SSHWATCH=off stops it)\n    tokio::spawn(sshwatch_glue::watch_loop());\n',
              'main: sign-in watch loop', 'sshwatch_glue::watch_loop')
           ]},
 # trustx (K11.2 E284 writer, his 28 Dec 2026 02:54 word "3b.2 E284 Rust writer ... ONE GO MAIN"): no browser door (procs empty); one Tokio loop: the receipt
 # worker behind the ansign hook (both roads), signed heads every 5 minutes, the domain watch every 30 minutes; TRUST_WRITER=off stops it.
 "trustx": {"public": False, "label": "trustx", "procs": [],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // K11.2 E284 writer: receipts, signed heads, domain watch (TRUST_WRITER=off stops it)\n    tokio::spawn(trustx_glue::writer_loop());\n',
              'main: E284 writer loop', 'trustx_glue::writer_loop')
           ]},
 # perfq (K11.2 K2-13, 26 Dec 2026 11:17 word): the query lab, founder account only; signed answer (SIGNED_EXACT_K2); no new SQL.
 "perfq": {"public": False, "label": "perfq", "procs": ['"perf.runQuery"']},
 # consentx (K11.3.E, his 29 Dec 2026 02:18 word): the consent page; one loopback call to the customer relay with the person own sign-in; signed answers (SIGNED_EXACT_K3); no new SQL.
 "consentx": {"public": False, "label": "consentx", "procs": ['"consent.inbox"','"consent.issue"','"consent.decide"','"consent.revoke"'], "need_mods": ["ansign_core", "ansign_glue", "mail_core"],
              # SA-5, SA-6: the two signatures of every line and the mail to the owners and admins (CONSENT_LOOP=off stops it). SQL E290 PEHLE.
              "late_replace": [('    tokio::spawn(start_safety_worker());\n', '    tokio::spawn(start_safety_worker());\n    // Support access: signed lines and the mail to the admins\n    tokio::spawn(consentx_glue::support_loop());\n', 'main: support access loop spawn', 'consentx_glue::support_loop')]},
 # platx (K11.3.D, his 28 Dec 2026 10:50 word): admin.*, perf.* (founder account only) and the four identity decisions of E70; no new SQL.
 "platx": {"public": False, "label": "platx", "procs": ['"admin.health"','"admin.heal"','"admin.storage"','"admin.incidents"','"admin.monitoring"','"admin.logs"','"admin.reports"','"admin.generateReport"','"admin.diagnostics"','"admin.runDiagnostics"','"perf.dashboard"','"perf.budgets"','"perf.prefetch"','"perf.search"','"perf.devices"','"perf.regressions"','"account.integrity.identity.hold"','"account.integrity.identity.gate"','"account.integrity.identity.evasion"','"account.integrity.identity.domain"'], "need_mods": ["secpx_glue", "techwatch_glue", "trustx_core"]},
 # faultx (K11.3.D): the page fault reporter, PUBLIC with a brake per address; before it called the old server past the census.
 "faultx": {"public": True, "label": "faultx", "procs": ['"fault.report"','"fault.trigger"'], "need_mods": ["signx_core"], "public_call": "public(&proc, &input, &headers)"},
 # skyx (31 Dec 2026 05:45 word): the live weather of the visitor city for the public pages, PUBLIC, signed, one question for a city.
 # wallx (AW-CLOSED-COUNTRIES, 1 Jan 2027): no browser door; one Tokio loop checks and signs the list of closed networks (COUNTRY_WALL=off stops it).
 "wallx": {"public": False, "label": "wallx", "procs": [], "need_mods": ["billx_core", "ansign_core", "ansign_glue"],
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // AW-CLOSED-COUNTRIES: the list of closed networks is checked and signed (COUNTRY_WALL=off stops it)\n    tokio::spawn(wallx_glue::wall_loop());\n',
              'main: closed networks loop', 'wallx_glue::wall_loop')
           ]},
 "startx": {"public": True, "label": "startx", "procs": ['"signup.plans"','"signup.join"','"signup.first"'], "need_mods": ["signx_core", "billx_core", "billx_glue", "mail_core"], "public_call": "public(&proc, &input, &headers)",
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // AW-SIGNUP-FLOW: the welcome mails that wait and the daily cleaning (SIGNUP_LOOP=off stops it)\n    tokio::spawn(startx_glue::clock_loop());\n',
              'main: sign-up welcome loop', 'startx_glue::clock_loop')
           ]},
 # crmset (SQL E294, his 31 Dec 20:58 and 1 Jan 00:40 words): the CRM Settings page and the daily bank rate for totals. crm.* = signed, kernel-verified.
 "crmset": {"public": False, "label": "crmset", "procs": ['"crm.settings.view"','"crm.settings.save"'], "need_mods": ["salesx_core", "salesx_glue"],
            "late_replace": [
              ('    tokio::spawn(start_safety_worker());\n',
               '    tokio::spawn(start_safety_worker());\n    // AW-CRM-SCREEN: the published bank rate once a working day and client health (CRM_RATES=off stops the rate)\n    tokio::spawn(crmset_glue::clock_loop());\n',
               'main: CRM rate and health loop', 'crmset_glue::clock_loop')
            ]},
 "skyx": {"public": True, "label": "skyx", "procs": ['"sky.weather"'], "need_mods": ["signx_core"], "public_call": "public(&proc, &input, &headers)"},
 # maxday (SQL E267, his 24 Dec 2026 00:17 word): the top of the Business Max dashboard: the company's own name and the real "Your day" line. dashboard.* = signed, kernel-verified.
 "maxday": {"public": False, "label": "maxday", "procs": ['"dashboard.max.day"'], "need_mods": ["cal_core"]},
 # pkgx (SQL E290 AW-PACKAGE-TRUTH, his 29 Dec 2026 08:26 and 09:06 words): what a company has, from the one package table. workspace.* = signed, kernel-verified.
 "pkgx": {"public": False, "label": "pkgx", "procs": ['"workspace.package"']},
 # salesx (SQL E291 AW-CRM-SALES, his 29 Dec 2026 10:02 word): the sales doors of the CRM, the customer page doors, the minute clock and the mail sender. crm.* = signed, kernel-verified.
 "salesx": {"public": True, "label": "salesx", "procs": ['"crm.timeline.all"','"crm.quotes.list"'], "need_mods": ["signx_core", "mail_core", "ics_core", "ics_glue", "crmx_core", "crmx_glue", "crmset_core"],
            "public_call": "public(&proc, &input, &headers)",
            "late_replace": [
              ('        .layer(cors);\n',
               '        .layer(axum::middleware::from_fn(salesx_glue::mw))\n        .layer(cors);\n',
               'router: the stop page and the form page middleware cors se andar', 'salesx_glue::mw'),
              ('    tokio::spawn(start_safety_worker());\n',
               '    tokio::spawn(start_safety_worker());\n    // AW-CRM-SALES: the minute clock and the mail sender (CRM_CLOCK=off, CRM_MAIL=off stop them)\n    tokio::spawn(salesx_glue::clock_loop());\n    tokio::spawn(salesx_glue::mail_loop());\n',
               'main: sales clock and mail loops spawn', 'salesx_glue::clock_loop')
            ]},
 # toolx (SQL E292 AW-COMPANY-TOOLS, his 29 Dec 2026 10:18 word): office networks, sealed fields, keys, event calls, own logo, holds, keeping time, own objects, the centre. Needs salesx.
 "toolx": {"public": True, "label": "toolx", "procs": ['"org.networks.list"','"crm.center"'], "need_mods": ["signx_core", "salesx_core", "salesx_glue", "crmx_core", "crmx_glue", "ics_core", "ics_glue", "attroad_core", "attroad_glue", "export_core"],
          "public_call": "public(&proc, &input, &headers)", "auth_call": "dispatch(&proc, &token, &input, &headers)",
          # the office networks are asked right after the sign-in is read, before any door
          "guard_marker": "toolx_glue::network_block(",
          "guard_code": '    // E292 — office networks (toolx_glue::network_block)\n    if let Some(r) = toolx_glue::network_block(&proc, &token, &headers).await {\n        return r;\n    }\n\n',
          "late_replace": [
            ('        .layer(cors);\n', '        .layer(axum::middleware::from_fn(toolx_glue::mw))\n        .layer(cors);\n', 'router: reading by key (GET /rpc/org.api.read) cors se andar', 'toolx_glue::mw'),
            ('    tokio::spawn(start_safety_worker());\n', '    tokio::spawn(start_safety_worker());\n    // AW-COMPANY-TOOLS: the minute clock and the event calls (ENT_CLOCK=off, ENT_EVENTS=off stop them)\n    tokio::spawn(toolx_glue::clock_loop());\n    tokio::spawn(toolx_glue::event_loop());\n', 'main: company tools clock and event loops spawn', 'toolx_glue::clock_loop')
          ]},
 # mtasts (SQL E273, his 24 Dec 2026 07:39 + 07:45 words): MTA-STS for every package, DANE for Business Pro and above. GET /.well-known/mta-sts.txt by Host
 # mta-sts.<domain>; doors mail.trust.state / set / receipt / packages on the signed mail. area; the head signer (Ed25519 AND ML-DSA-65), the mail server key
 # reader (TLSA 3 1 1) and the DANE look run in ONE Tokio loop next to the other workers. wkd_glue::tls_ask asks it for mta-sts.<domain>. Needs ansign. SQL E273 PEHLE.
 "mtasts": {"public": False, "label": "mtasts", "procs": ['"mail.trust.state"','"mail.trust.set"','"mail.trust.receipt"','"mail.trust.packages"'],
            "route_marker": "mtasts_glue::serve",
            "route_after": '.route("/file/download", get(file_download))',
            "route_add": '.route("/.well-known/mta-sts.txt", get(mtasts_glue::serve))',
            "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // SQL E273 mail trust: head signer + mail server key (TLSA 3 1 1) + DANE look; MAIL_TRUST_HEADS=off / MAIL_TRUST_WATCH=off\n    tokio::spawn(mtasts_glue::watch_loop());\n',
              'main: mail trust loop', 'mtasts_glue::watch_loop')
           ]},
 # calrec (SQL E249, his 17 Dec 2026 02:34 word): C4 the signed meeting record (receipt, RFC 9162 inclusion and consistency proofs, the head signed Ed25519 AND
 # ML-DSA-65) and C5 the company meeting cost report. ONLY Business Premium and Business Max (checked here and in SQL). calendar.* = signed, kernel-verified answers.
 "calrec": {"public": False, "label": "calrec", "procs": ['"calendar.record.list"','"calendar.record.receipt"','"calendar.record.consistency"','"calendar.record.verify"','"calendar.cost.report"'],
            "need_mods": ["cal_core"]},
 # setx (Batch D, Rule 52/56/57): settings 5 + integrations 10 + founder overviews 3 (founder-only). Sab plans (login). Koi SQL nahi. Business settings (blast/simulate/drift/schedule) aur Leo actions Bun par.
 # mail_identity (27 Oct): >1 membership par user ka active workspace (account_profiles.preferences.active_organisation_id) maano, ids[0] nahi. Anchor-based, idempotent (calexp ke saath lagta hai).
 "calexp": {"public": False, "label": "calexp", "procs": ['"calendar.export"'], "need_mods": ["cal_core"],
            "replace": [
              ("""    let org_id = if !requested_org.is_empty() && ids.iter().any(|o| o == requested_org) {
        requested_org.to_string()
    } else {
        ids[0].clone()
    };
""", """    let org_id = if !requested_org.is_empty() && ids.iter().any(|o| o == requested_org) {
        requested_org.to_string()
    } else if ids.len() > 1 {
        // Ek se zyada workspace (apna + kisi team ka): user ka chuna hua "active" workspace maano (auth.session wahi dikhata hai),
        // pehle wali arbitrary row nahi. Ek workspace wale users par ye extra query chalti hi nahi.
        let preferred = sb_select(&format!("account_profiles?select=preferences&user_id=eq.{id}&limit=1"))
            .await
            .ok()
            .and_then(|v| {
                v.as_array()
                    .and_then(|a| a.first().cloned())
                    .and_then(|r| r.get("preferences").cloned())
                    .and_then(|p| p.get("active_organisation_id").and_then(|x| x.as_str().map(|s| s.to_string())))
            })
            .filter(|o| ids.iter().any(|i| i == o));
        preferred.unwrap_or_else(|| ids[0].clone())
    } else {
        ids[0].clone()
    };
""", 'mail_identity: active workspace', 'active_organisation_id").and_then'),
            ]},
 "setx": {"public": False, "label": "setx", "procs": ['"settings.list"','"settings.explain"','"settings.save"','"settings.history"','"settings.revert"','"founderSettings.overview"','"integrations.providers"','"integrations.connections"','"integrations.connect"','"integrations.disconnect"','"integrations.migrations"','"integrations.startMigration"','"integrations.controlMigration"','"integrations.delivery"','"integrations.exports"','"integrations.export"','"founderIntegrations.overview"','"founderSecurity.overview"','"settings.blastRadius"','"settings.simulate"','"settings.drift"','"settings.scheduled"','"settings.schedule"','"settings.scheduleCancel"'],
           # wave B1 (13 Dec 2026, SQL E234): the timer that applies due scheduled settings changes (SETTINGS_TIMER=off switches it off)
           "late_replace": [
             ('    tokio::spawn(start_safety_worker());\n',
              '    tokio::spawn(start_safety_worker());\n    // wave B1 — settings timer: due scheduled changes are applied by the engine through SQL E234 (one claim per row)\n    tokio::spawn(setx_glue::schedule_loop());\n',
              'main: settings schedule timer', 'setx_glue::schedule_loop')]},
 # basx (Rule 52/56): Basic-baaqi chhote endpoints (storage/support/setActive), sab plans. PUBLIC proc: support.sla (landing SLA). Koi SQL nahi.
 "basx": {"public": True, "label": "basx", "procs": ['"storage.state"','"storage.preflight"','"storage.reserve"','"storage.commit"','"storage.release"','"support.sla"','"support.drafts"','"support.draftDiscard"','"workspace.setActive"'],
          "public_call": "public(&proc, &input)"},
 # contx (Rule 52/56): People/Companies/search — Basic+Pro dono (PP1 #10,#17,#31,#34), koi plan gate nahi. Koi SQL nahi.
 "contx": {"public": False, "label": "contx", "procs": ['"contacts.list"','"contacts.tags"','"contacts.get"','"contacts.update"','"contacts.tag"','"contacts.timeline"','"companies.list"','"companies.get"','"companies.timeline"','"search.universal"']},
 # promx (Rule 52/56, compose Business Outcomes, Pro): wada (promise) HMAC-sealed ledger + thread economics. SQL E97 PEHLE. Gate Pro+ Rust mein.
 "promx": {"public": False, "label": "promx", "procs": ['"commit.record"','"commit.status"','"commit.list"','"commit.verify"','"commit.economics"','"commit.rate"','"commit.rateSet"','"file.context"']},
 # signx (PX2b, founder 2 Nov 2026, "bun banned"): sign-up / create-account doors — Gmail-style red/green for ANEXOMAIL name + outside e-mail (HMAC door token, rate window), country wall AF/IL/KP (country, +93/+972/+850, timezone), country + many phone numbers. Rust ONLY, no Bun twin. SQL E127 + E128 PEHLE. Public procs need headers (client address).
 "signx": {"public": True, "label": "signx", "procs": ['"signx.policy"','"signx.token"','"signx.check"','"signx.country.set"','"signx.phones.list"','"signx.phones.add"','"signx.phones.remove"','"signx.phones.primary"'], "need_mods": ["vault_core"],
          "public_call": "public(&proc, &input, &headers)"},
 # authx (Rule 52/56): `auth.session` — har page-load par chalne wali session/profile read. Sirf login. Koi SQL nahi. Login/refresh/logout Bun par (alag migration).
 "authx": {"public": False, "label": "authx", "procs": ['"auth.session"']},
 # sessx (P7-AUTH AW-SIGNIN S1, 13 Dec 2026, SQL E233): the sign-in session doors. Rust ONLY (no Bun fallback). Their answers are signed (area /rpc/session. in ansign_core.rs).
 "sessx": {"public": False, "label": "sessx", "procs": ['"session.list"','"session.end"','"session.signout"']},
 # dbscx (P7-AUTH AW-SIGNIN T7, 14 Dec 2026, SQL E239): device bound sessions. Two PUBLIC doors the BROWSER itself calls (no bearer token: the proof is the credential):
 # dbsc.start and dbsc.refresh. OFF by default: without AWAM_DBSC=observe both answer unknown_proc and no sign-in answer carries the header.
 "dbscx": {"public": True, "label": "dbscx", "procs": ['"dbsc.start"','"dbsc.refresh"'],
           "public_call": "public(&proc, &input, &headers)"},
 "loginx": {"public": True, "label": "loginx", "procs": ['"auth.login"','"auth.refresh"','"auth.recovery.password"','"auth.recovery.link"'],
            "public_call": "public(&proc, &input, &headers)"},
 # acctx (P7-AUTH AW-SIGNIN S2 + S3, 13 Dec 2026, SQL E233): the account doors. Before sign-in: sign-up, review request, forgot and reset password, sign-in link
 # (signed with Ed25519 AND ML-DSA-65, exact paths in ansign_core.rs). After sign-in: me.* (password change, profile, onboarding, recovery inbox, address claim; four proofs).
 # Needs loginx (the common end of a sign-in), sessx, ansign and vault_core. Its extras bring the passkey files, whose sign-in now writes ONE row per sign-in session.
 # secpx (wave B2, 13 Dec 2026, SQL E235): Security ownership proof — only a VERIFIED domain of the caller's company, live DNS through the server's own resolver, STARTTLS to the domain's OWN mail server, one transaction. Needs dnsauth and security (their core files).
 "secpx": {"public": False, "label": "secpx", "procs": ['"security.proof"','"security.runProof"']},
 # crmw (wave B3, 13 Dec 2026, SQL E236): the nine CRM doors of the Lovable crm.ts; company filter, four-eyes approvals and the ledger live in the SQL doors; no founder branch.
 "crmw": {"public": False, "label": "crmw", "procs": ['"crm.evidence"','"crm.activities"','"crm.shared"','"crm.assignShared"','"crm.mentions"','"crm.approvals"','"crm.decideApproval"','"crm.audit"','"crm.permissions"']},
 "acctx": {"public": True, "label": "acctx", "procs": ['"auth.signup"','"auth.signup.appeal"','"auth.forgot"','"auth.reset"','"auth.link.send"','"auth.link.verify"','"auth.oauth.callback"','"me.password.change"','"me.profile.update"','"me.onboarding.complete"','"me.recovery.get"','"me.recovery.set"','"me.address.claim"'], "need_mods": ["signx_core", "vault_core"],
           "public_call": "public(&proc, &input, &headers)"},
 "trialx": {"public": False, "label": "trialx", "procs": ['"account.signup.security"','"account.signup.events"','"account.signup.holds"']},
 "analytics": {"public": False, "label": "analytics", "procs": ['"analytics.responseDebt"','"analytics.threadEconomics"','"analytics.deepWork"','"analytics.attentionLeaks"','"analytics.promiseSla"','"analytics.forecast"','"analytics.team"','"founderAnalytics.overview"','"billing.revenueTruth"','"kernel.ticket"','"kernel.report"']},
 # wtrpc (Rule 52): `/wt/rpc` — WASM kernel (web-wasm rpc@1) ka ek QUIC session, har call ek bidi stream => wohi dispatch() jo /rpc/<proc> chalata hai.
 # Koi proc nahi (isliye procs khali, owns() false); wt_session ke andar sirf path dekh kar is module ko de deta hai. Koi SQL nahi.
 "wtrpc": {"public": False, "label": "wt-rpc", "procs": [],
           "late_replace": [
             ('    let Ok(request) = incoming.await else { return };\n',
              '    let Ok(request) = incoming.await else { return };\n    if wtrpc_glue::wants(request.path()) {\n        return wtrpc_glue::serve(request).await;\n    }\n',
              'wt_session: /wt/rpc ko wtrpc_glue ko do', 'wtrpc_glue::wants(request.path())')
           ]},
 # latency (AX9b, founder 2 Nov 2026): p50 / p95 / p99 of every /rpc/* and /file/* request — ONE axum middleware layer + std-only core. Rust only. Koi proc, koi SQL nahi.
 # Numbers module khud localhost-only 127.0.0.1:3601/latency par deta hai (`anexomail_latency_us{probe,quantile}`). main.rs mein SIRF EK anchor (`.layer(cors);`); na mile to build se PEHLE ruk jata hai (kuch nahi badalta).
 "latency": {"public": False, "label": "latency", "procs": [],
           "late_replace": [
             ('        .layer(cors);\n',
              '        .layer(axum::middleware::from_fn(latency_glue::mw))\n        .layer(cors);\n',
              'router: latency middleware cors se andar', 'latency_glue::mw')
           ]},
 # ansign (P4 AW-R52-A, Rule 52, 11 Dec 2026): the answers of the dashboard doors are signed with Ed25519 AND ML-DSA-65 (header x-ax-sig), the browser kernel checks BOTH.
 # ONE axum middleware layer (same anchor as latency, placed in front of it) + std-only core; GET /rpc/answer-keys serves the public keys. No proc, no SQL. Seeds are made at first start in /var/lib/anexomail/answer-keys (chmod 600).
 "ansign": {"public": False, "label": "ansign", "procs": [],
           "late_replace": [
             ('        .layer(cors);\n',
              '        .layer(axum::middleware::from_fn(ansign_glue::mw))\n        .layer(cors);\n',
              'router: answer signing middleware cors se andar', 'ansign_glue::mw')
           ]},
 # attachup (his 23 Dec 2026 02:18 list, 02:5x word): POST /file/attach/part = the 250 MB upload in parts of 8 MiB with resume; the joined
 # file goes through attach_glue::upload (same cap, type policy, ClamAV, SHA-256, register). Needs the attach module first. Koi SQL nahi.
 "attachup": {"public": False, "label": "attachup", "procs": [], "need_mods": ["attach_core"],
              "late_replace": [
             ('    let Ok(request) = incoming.await else { return };\n',
              '    let Ok(request) = incoming.await else { return };\n    if attachup_glue::wt_wants(request.path()) {\n        return attachup_glue::wt_serve(request).await;\n    }\n',
              'wt_session: /wt/upload ko attachup_glue ko do', 'attachup_glue::wt_wants(request.path())')
           ],
              "route_marker": "attachup_glue::part",
              "route_after": '.route("/file/attach/get", get(attach_glue::download))',
              "route_add": '.route("/file/attach/part", post(attachup_glue::part))'},
 # livesse (P5, his 24 Dec 2026 21:27 word): GET /rpc/live.stream = the HTTP/3 event stream used ONLY when WebTransport cannot open
 # (old browser, UDP blocked). Same org hub as the WebTransport road (events_glue, brought as extras with its epoch + ring for resume by
 # Last-Event-ID), Bearer sign-in (never a token in the URL), 25 s comment pings, resync frame on a gap. No proc, no SQL.
 "livesse": {"public": False, "label": "livesse", "procs": [], "need_mods": ["events_core", "events_glue"],
             "route_marker": "livesse_glue::stream",
             "route_after": '.route("/rpc/health", get(health).post(health))',
             "route_add": '.route("/rpc/live.stream", get(livesse_glue::stream))'},
 # attach (G38): bheji jane wali mail ke attachments (stream upload, org-ke-andar SHA-256 dedup, clamd, quota). SQL E48 PEHLE.
 # Routes: POST /file/attach (upload), GET /file/attach/get?id= (download). Thread read ka `url` (jo server ka disk_path de deta tha) band + `stored` flag.
 "attach": {"public": False, "label": "attach",    "procs": ['"mail.attach.limits"','"mail.attach.remove"'],
            "route_marker": "attach_glue::upload",
            "route_after": '.route("/file/download", get(file_download))',
            "route_add": '.route("/file/attach", post(attach_glue::upload))\n        .route("/file/attach/get", get(attach_glue::download))',
            "replace": [
              ('                                                    .or_else(|| a.get("disk_path"))\n', '', 'server ka disk_path client ko nahi jata'),
              ('                                                    "size_bytes": a.get("size_bytes").and_then(|v| v.as_i64()).unwrap_or(0),\n',
               '                                                    "size_bytes": a.get("size_bytes").and_then(|v| v.as_i64()).unwrap_or(0),\n                                                    "stored": a.get("sha256").map(|v| !v.is_null()).unwrap_or(false),\n                                                    "blocked": a.get("scan").and_then(|v| v.get("clamd")).and_then(|v| v.as_str()) == Some("found"),\n', 'stored + blocked flag', '"stored": a.get("sha256")'),
              ('                                                    "stored": a.get("sha256").map(|v| !v.is_null()).unwrap_or(false),\n',
               '                                                    "stored": a.get("sha256").map(|v| !v.is_null()).unwrap_or(false),\n                                                    "blocked": a.get("scan").and_then(|v| v.get("clamd")).and_then(|v| v.as_str()) == Some("found"),\n', 'blocked flag (virus mila: bytes nahi rakhe)', '"blocked": a.get("scan")'),
            ]},
}
changed=[]
for m in mods:
    c=CFG[m]; g=m+"_glue"
    for ent in c.get("replace", []):
        fnd, rep, why = ent[0], ent[1], ent[2]
        unless = ent[3] if len(ent) > 3 else (rep or None)   # pehle se lagi ho to dobara nahi (har dafa chalane par duplicate nahi)
        if unless and unless in s:
            continue
        if fnd in s:
            s=s.replace(fnd, rep, 1); changed.append(c["label"]+" ("+why+")")
        elif rep and rep not in s:
            print("   (dhyan: main.rs mein '%s' wala hissa seedha nahi mila — yeh chhota sudhar chhoot gaya, baqi install chalta hai)"%why)
    have_mod=("mod %s;"%g) in s
    have_auth=(g+"::owns(") in s
    have_pub=(not c["public"]) or ((g+"::public_owns(") in s)
    have_route=(not c.get("route_marker")) or (c["route_marker"] in s)
    have_guard=(not c.get("guard_marker")) or (c["guard_marker"] in s)
    # NEED-MODS ON AN INSTALLED MODULE (22 Dec 2026, root fix of the AW-WIMSE build fail): a module that is already
    # joined may later need a new helper module (billx -> wimse_core + wimse_glue). Before, the `mod` lines of need_mods
    # were added ONLY on the first install, so the build broke with "unresolved crate::wimse_glue". Now every missing
    # need_mods line is added right above `mod <m>_core;` also when the module itself is already joined (idempotent).
    if have_mod:
        miss=[n for n in c.get("need_mods", []) if ("mod %s;"%n) not in s]
        if miss:
            anc=re.search(r'^mod %s_core;'%re.escape(m), s, re.M) or re.search(r'^mod %s;'%re.escape(g), s, re.M)
            if not anc: print("PATCH FAIL: `mod %s_core;` nahi mila (need_mods ke liye)"%m); sys.exit(4)
            s=s[:anc.start()]+"".join("mod %s;\n"%n for n in miss)+s[anc.start():]
            changed.append(c["label"]+" (need_mods: "+", ".join(miss)+")")
    if have_mod and have_auth and have_pub and have_route and have_guard:
        print("main.rs: %s pehle se judi hai"%c["label"]); continue
    only_extras = have_mod and have_auth and have_pub and (not have_route or not have_guard)
    if only_extras:
        d=re.search(r'^(?:pub )?async fn dispatch\(\s*Path\(proc\)', s, re.M)
        if not d: print("PATCH FAIL: `async fn dispatch(Path(proc)...` nahi mila"); sys.exit(4)
        if not have_guard:
            bm=re.compile(r'^    let token = match bearer\(&headers\) \{', re.M).search(s, d.start())
            if not bm: print("PATCH FAIL: dispatch mein `let token = match bearer(&headers)` nahi mila"); sys.exit(4)
            e=s.find("\n    };\n", bm.start())
            if e<0: print("PATCH FAIL: token match ka end nahi mila"); sys.exit(4)
            e+=len("\n    };\n")
            s=s[:e]+"\n"+c["guard_code"].rstrip("\n")+"\n"+s[e:]
        if not have_route:
            ra=s.find(c["route_after"])
            if ra<0: print("PATCH FAIL: route anchor nahi mila: "+c["route_after"]); sys.exit(4)
            ra+=len(c["route_after"])
            s=s[:ra]+"\n        "+c["route_add"]+s[ra:]
        changed.append(c["label"]+" (guard/route)")
        continue
    if have_mod or (g+"::") in s:
        print("PATCH FAIL: main.rs mein %s adhoori judi hai — haath se dekhna padega"%c["label"]); sys.exit(4)
    for pr in c["procs"]:
        if pr in s:
            print("PATCH FAIL: live main.rs mein %s pehle se maujood hai — double-handling se bachne ke liye ruk gaya. Claude ko batayen."%pr); sys.exit(4)
    a=re.search(r'^const PORT: u16 = 3200;', s, re.M)
    if not a: print("PATCH FAIL: `const PORT: u16 = 3200;` anchor nahi mila"); sys.exit(4)
    need="".join("mod %s;\n"%n for n in c.get("need_mods", []) if ("mod %s;"%n) not in s)
    own="".join("mod %s;\n"%n for n in (m+"_core", g) if ("mod %s;"%n) not in s+need)   # a module an earlier module already joined as its need is never written twice
    s=s[:a.start()]+need+own+"\n"+s[a.start():]
    d=re.search(r'^(?:pub )?async fn dispatch\(\s*Path\(proc\)', s, re.M)
    if not d: print("PATCH FAIL: `async fn dispatch(Path(proc)...` nahi mila"); sys.exit(4)
    if c["public"]:
        bm=re.compile(r'^    let token = match bearer\(&headers\) \{', re.M).search(s, d.start())
        if not bm: print("PATCH FAIL: dispatch mein `let token = match bearer(&headers)` nahi mila"); sys.exit(4)
        b=bm.start()
        pub=('    // %s — public proc (token se; bearer nahi chahiye). Token = DB ka random uuid.\n'
             '    if %s::public_owns(&proc) {\n        return %s::%s.await;\n    }\n\n')%(c["label"],g,g,c.get("public_call","public(&proc, &input)"))
        s=s[:b]+pub+s[b:]
    w=s.find('    if proc == "whoami" {', d.start())
    if w<0:
        w=s.find('    // 8o — founder-only expiry watch', d.start())
    if w<0: print("PATCH FAIL: whoami / 8o anchor nahi mila"); sys.exit(4)
    auth=('    // %s — Rust PRIMARY (exact-match procs). Bun route sirf fallback (Rust 404/501/502/503 par).\n'
          '    if %s::owns(&proc) {\n        return %s::%s.await;\n    }\n\n')%(c["label"],g,g,c.get("auth_call","dispatch(&proc, &token, &input)"))
    s=s[:w]+auth+s[w:]
    if c.get("route_marker"):
        ra=s.find(c["route_after"])
        if ra<0: print("PATCH FAIL: route anchor nahi mila: "+c["route_after"]); sys.exit(4)
        ra+=len(c["route_after"])
        s=s[:ra]+"\n        "+c["route_add"]+s[ra:]
    if c.get("guard_marker"):
        d2=re.search(r'^(?:pub )?async fn dispatch\(\s*Path\(proc\)', s, re.M)
        bm=re.compile(r'^    let token = match bearer\(&headers\) \{', re.M).search(s, d2.start())
        if not bm: print("PATCH FAIL: guard ke liye token match nahi mila"); sys.exit(4)
        e=s.find("\n    };\n", bm.start())
        if e<0: print("PATCH FAIL: token match ka end nahi mila"); sys.exit(4)
        e+=len("\n    };\n")
        s=s[:e]+"\n"+c["guard_code"].rstrip("\n")+"\n"+s[e:]
    changed.append(c["label"])
# late_replace: module (mod + dispatch) judne ke BAAD lagne wale chhote hooks (jinmein module ka naam aata hai). Idempotent.
for m in mods:
    c=CFG[m]
    for ent in c.get("late_replace", []):
        fnd, rep, why = ent[0], ent[1], ent[2]
        unless = ent[3] if len(ent) > 3 else (rep or None)
        if unless and unless in s:
            continue
        if fnd in s:
            s=s.replace(fnd, rep, 1); changed.append(c["label"]+" ("+why+")")
        else:
            print("PATCH FAIL: %s — '%s' anchor live main.rs mein nahi mila"%(c["label"], why)); sys.exit(4)
open(p,"w").write(s)
print("main.rs: judi -> "+(", ".join(changed) if changed else "(kuch nahi badla)"))
PY
}

echo "== 1) live main.rs par patch laga sakte hain? (copy par try, kuch badla nahi)"
cp "$TARGET/src/main.rs" "$T/main.rs.try"
patch_main "$T/main.rs.try"; prc=$?
[ "$prc" -eq 0 ] || { echo "!! patch nahi lag sakta — kuch install nahi hua. Output Claude ko paste karein."; exit 4; }

# Membership guard (founder "haan" 19 Oct 2026): Brain "revoke" sirf org_members.status='revoked' likhta hai, par Rust ki "ye user kis
# organisation ka hai" wali reads us ko nahi dekhti thin — nikala hua member mail khol sakta tha. Guard sirf un string-literals mein
# `&or=(status.is.null,status.neq.revoked)` jodta hai (code ko nahi). Kuch bhi safe tareeqe se patch na ho to ruk jata hai, kuch nahi badalta.
# Band karna ho: GUARD=0 bash <(...)
if [ "${GUARD:-1}" = "1" ]; then
  show docs/cursor-work/server/membership_guard.py >"$T/membership_guard.py"
  [ -s "$T/membership_guard.py" ] || { echo "FAIL: repo (origin/main) mein docs/cursor-work/server/membership_guard.py nahi — git fetch hua?"; exit 2; }
  python3 -I "$T/membership_guard.py" "$T/main.rs.try"; grc=$?
  [ "$grc" -eq 0 ] || { echo "!! membership guard safe tareeqe se nahi lag sakta — kuch install nahi hua. Upar wali lines Claude ko paste karein."; exit 4; }
fi
for h in 'fn sb()' 'fn sb_select(' 'fn sb_insert(' 'fn sb_patch(' 'fn sb_rpc(' 'fn auth_user(' 'fn ok(' 'fn err('; do
  grep -qF "$h" "$TARGET/src/main.rs" || echo "   (dhyan: live main.rs mein '$h' seedha nahi dikha — build isko pakad lega; fail hua to restore ho jayega)"
done

# Cargo.toml — SIRF mig ke liye (2 crate: rustls, webpki-roots; founder ki ijazat G30, 19 Oct 2026). Copy par try; asli file backup ke baad badalti hai.
NEED_CARGO=0
NEED_EMOJI=0
case " $MODS " in *" mig "*|*" security "*) NEED_CARGO=1;; esac
case " $MODS " in *" emoji "*) NEED_CARGO=1; NEED_EMOJI=1;; esac
case " $MODS " in *" ansign "*|*" orghead "*|*" wimse2 "*) NEED_CARGO=1; NEED_ANSIGN=1;; esac   # ansign: ed25519-dalek + fips204 (pure Rust)   # emoji: image-webp + png (pure Rust, no unsafe, no C)   # security bhi rustls/webpki-roots (wohi 2 crate) istemal karta hai
# FAST BUILD (his 10 Dec 2026 20:58 PKT word: FIX THE COMPILE TIME): the release profile (opt-level z + fat LTO + 1 codegen unit) made one build ~257 s.
# cargo_fast_profile.py sets opt-level 2, thin LTO, 16 codegen units on the COPY (idempotent); the normal Cargo.toml backup, install and rollback below carry it.
NEED_CARGO=1
cp "$TARGET/Cargo.toml" "$T/Cargo.toml.try"
if [ "$NEED_CARGO" -eq 1 ]; then
  echo "== 1b) Cargo.toml: build profile tez (opt 2, thin LTO, 16 units) + mig/security/emoji ke crate jahan maange hon — copy par try"
  show docs/cursor-work/server/cargo_migration_deps.py >"$T/cargo_migration_deps.py"
  [ -s "$T/cargo_migration_deps.py" ] || { echo "FAIL: repo (origin/main) mein docs/cursor-work/server/cargo_migration_deps.py nahi — git fetch hua?"; exit 2; }
  # mig/security wale 2 crate sirf tab jab un modules mein se koi maanga ho; emoji ke 2 crate alag (argument "emoji")
  crc=0
  case " $MODS " in *" mig "*|*" security "*) python3 -I "$T/cargo_migration_deps.py" "$T/Cargo.toml.try"; crc=$?;; esac
  if [ "$crc" -eq 0 ] && [ "$NEED_EMOJI" -eq 1 ]; then python3 -I "$T/cargo_migration_deps.py" "$T/Cargo.toml.try" emoji; crc=$?; fi
  if [ "$crc" -eq 0 ] && [ "${NEED_ANSIGN:-0}" -eq 1 ]; then python3 -I "$T/cargo_migration_deps.py" "$T/Cargo.toml.try" ansign; crc=$?; fi
  # AW-PQC N3 (22 Dec 2026): dnsauth checks the key's own signatures (pqcsig_core.rs): sha3 + ed448 and ML-DSA-87 in fips204 (all pure Rust). After ansign, so the fips204 line exists.
  case " $MODS " in *" dnsauth "*) if [ "$crc" -eq 0 ]; then python3 -I "$T/cargo_migration_deps.py" "$T/Cargo.toml.try" pqcsig; crc=$?; fi;; esac
  # AW-PQC N4 (22 Dec 2026): dnsauth locks mail with the recipient's key (pqclock_core.rs): ML-KEM, X25519, X448, AES key wrap, OCB, HKDF (all pure Rust).
  case " $MODS " in *" dnsauth "*) if [ "$crc" -eq 0 ]; then python3 -I "$T/cargo_migration_deps.py" "$T/Cargo.toml.try" pqclock; crc=$?; fi;; esac
  # K11.1 LV-14 V14-11 (his 26 Dec 2026 06:29 word): the key copy engine talks to the database directly (attvault_pg.rs): tokio-postgres over rustls TLS 1.3, pure Rust.
  case " $MODS " in *" attvault "*) if [ "$crc" -eq 0 ]; then python3 -I "$T/cargo_migration_deps.py" "$T/Cargo.toml.try" pgdirect; crc=$?; fi;; esac
  if [ "$crc" -eq 0 ]; then
    show docs/cursor-work/server/cargo_fast_profile.py >"$T/cargo_fast_profile.py"
    [ -s "$T/cargo_fast_profile.py" ] || { echo "FAIL: repo (origin/main) mein docs/cursor-work/server/cargo_fast_profile.py nahi — git fetch hua?"; exit 2; }
    python3 -I "$T/cargo_fast_profile.py" "$T/Cargo.toml.try"; crc=$?
  fi
  [ "$crc" -eq 0 ] || { echo "!! Cargo.toml safe tareeqe se nahi badal sakta — kuch install nahi hua. Upar wali lines Claude ko paste karein."; exit 4; }
fi

same=1
for m in $MODS; do
  for k in core glue; do cmp -s "$T/${m}_$k.rs" "$TARGET/src/${m}_$k.rs" 2>/dev/null || same=0; done
  for x in $(extras_of "$m"); do cmp -s "$T/$x" "$TARGET/src/$x" 2>/dev/null || same=0; done
done
cmp -s "$T/main.rs.try" "$TARGET/src/main.rs" || same=0
cmp -s "$T/Cargo.toml.try" "$TARGET/Cargo.toml" || same=0

if [ "$same" -eq 1 ]; then
  echo "   pehle se install hai (files same) — build ki zaroorat nahi."
else
  echo "== 2) backup + install"
  cp -p "$TARGET/src/main.rs" "$TARGET/src/main.rs.bak.$STAMP"
  for m in $MODS; do for k in core glue; do f="${m}_$k.rs"; [ -f "$TARGET/src/$f" ] && cp -p "$TARGET/src/$f" "$TARGET/src/$f.bak.$STAMP"; done
    for x in $(extras_of "$m"); do [ -f "$TARGET/src/$x" ] && cp -p "$TARGET/src/$x" "$TARGET/src/$x.bak.$STAMP"; done; done
  if [ "$NEED_CARGO" -eq 1 ]; then
    cp -p "$TARGET/Cargo.toml" "$TARGET/Cargo.toml.bak.$STAMP"
    [ -f "$TARGET/Cargo.lock" ] && cp -p "$TARGET/Cargo.lock" "$TARGET/Cargo.lock.bak.$STAMP"
  fi
  [ -f "$BIN" ] && cp -p "$BIN" "$BIN.bak.$STAMP"
  restore_src() {
    cp -p "$TARGET/src/main.rs.bak.$STAMP" "$TARGET/src/main.rs"
    for m in $MODS; do for k in core glue; do
      f="${m}_$k.rs"
      if [ -f "$TARGET/src/$f.bak.$STAMP" ]; then cp -p "$TARGET/src/$f.bak.$STAMP" "$TARGET/src/$f"; else rm -f "$TARGET/src/$f"; fi
    done
      for x in $(extras_of "$m"); do
        if [ -f "$TARGET/src/$x.bak.$STAMP" ]; then cp -p "$TARGET/src/$x.bak.$STAMP" "$TARGET/src/$x"; else rm -f "$TARGET/src/$x"; fi
      done
    done
    if [ "$NEED_CARGO" -eq 1 ]; then
      [ -f "$TARGET/Cargo.toml.bak.$STAMP" ] && cp -p "$TARGET/Cargo.toml.bak.$STAMP" "$TARGET/Cargo.toml"
      [ -f "$TARGET/Cargo.lock.bak.$STAMP" ] && cp -p "$TARGET/Cargo.lock.bak.$STAMP" "$TARGET/Cargo.lock"
    fi
  }
  for m in $MODS; do cp "$T/${m}_core.rs" "$TARGET/src/${m}_core.rs"; cp "$T/${m}_glue.rs" "$TARGET/src/${m}_glue.rs"
    for x in $(extras_of "$m"); do cp "$T/$x" "$TARGET/src/$x"; done; done
  cp "$T/main.rs.try" "$TARGET/src/main.rs"
  [ "$NEED_CARGO" -eq 1 ] && cp "$T/Cargo.toml.try" "$TARGET/Cargo.toml"

  echo "== 3) cargo build --release (kuch minute lagte hain; server par load kam rakhne ke liye nice; log: $LOG)"
  ( cd "$TARGET" && nice -n 10 cargo build --release >"$LOG" 2>&1 ); brc=$?
  if [ "$brc" -ne 0 ]; then
    restore_src
    echo "!! BUILD FAIL — src wapas kar diya, purani binary chal rahi hai (kuch restart nahi hua). Pehle errors:"
    grep -E '^error' -A9 "$LOG" | head -70 | cut -c1-200
    echo "   (poora log: $LOG) — upar wale lines chat mein Claude ko paste karein."
    exit 1
  fi
  echo "   build OK ($(tail -1 "$LOG" | cut -c1-100))"

  echo "== 4) pm2 restart + health"
  pm2 restart anexomail-rust --update-env >/dev/null 2>&1 || echo "!! pm2 restart fail"
  pm2 save >/dev/null 2>&1
  sleep 3
  code="$(curl -s -m 8 -o /dev/null -w '%{http_code}' "$RPC/rpc/health" 2>/dev/null)"
  if [ "$code" != "200" ]; then
    echo "!! naye build par /rpc/health = $code — PURANI binary + src wapas laga raha hoon"
    [ -f "$BIN.bak.$STAMP" ] && cp -p "$BIN.bak.$STAMP" "$BIN.new.$STAMP" && mv -f "$BIN.new.$STAMP" "$BIN"   # chalti binary par seedha cp = "Text file busy"
    restore_src
    pm2 restart anexomail-rust --update-env >/dev/null 2>&1; pm2 save >/dev/null 2>&1
    sleep 3
    echo "   ab health: $(curl -s -m 8 -o /dev/null -w '%{http_code}' "$RPC/rpc/health" 2>/dev/null)"
    exit 1
  fi
fi

echo "== 5) live saboot (nakli token se — kuch nahi badalta)"
probe() { curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H "authorization: Bearer not-a-real-token" -H 'content-type: application/json' -d "$2" "$RPC/rpc/$1" 2>/dev/null; }
for m in $MODS; do
  case "$m" in
    cal)
      r1="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{"token":"00000000-0000-0000-0000-000000000000"}}' "$RPC/rpc/calendar.rsvp.lookup" 2>/dev/null)"
      echo "   calendar.rsvp.lookup (nakli uuid): $r1"
      echo "   calendar.create (nakli token): $(probe calendar.create '{"input":{}}')"
      echo "   calendar.meta.set (nakli token): $(probe calendar.meta.set '{"input":{}}')"
      case "$r1" in
        *calendar_v2_sql_missing*) echo "   -> Rust ne calendar proc pakda, par E31 SQL abhi nahi lagi — docs/cursor-work/sql/E31_calendar_v2.sql chalayen";;
        *"not valid"*) echo "   -> calendar: Rust ne proc pakda aur E31 SQL lagi hui hai (nakli link par 'not valid' = theek)";;
        *) echo "   -> calendar: jawab upar dekhein";;
      esac;;
    team)
      r1="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{"token":"00000000-0000-0000-0000-000000000000"}}' "$RPC/rpc/team.invite.lookup" 2>/dev/null)"
      echo "   team.invite.lookup (nakli uuid): $r1"
      echo "   team.members.list (nakli token): $(probe team.members.list '{"input":{}}')"
      case "$r1" in
        *team_v1_sql_missing*) echo "   -> team: Rust ne proc pakda, par E33 SQL abhi nahi lagi — docs/cursor-work/sql/E33_team_invites.sql chalayen";;
        *invite_not_found*) echo "   -> team: Rust ne proc pakda aur E33 SQL lagi hui hai (nakli link par 'not valid' = theek)";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> team: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> team: jawab upar dekhein";;
      esac;;
    export)
      r="$(probe account.export.ticket '{"input":{}}')"
      echo "   account.export.ticket (nakli token): $r"
      r2="$(curl -s -m 8 -w ' [HTTP %{http_code}]' "$RPC/file/account-export?t=00000000000000000000000000000000000000000000dead" 2>/dev/null)"
      echo "   /file/account-export (nakli ticket): $r2"
      case "$r$r2" in
        *'"unauthorized"'*invalid_ticket*|*invalid_ticket*'"unauthorized"'*) echo "   -> export: Rust ne proc bhi pakda aur download route bhi (bina asli login/ticket ke 401 = theek). SQL E44 chala hona lazmi.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> export: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> export: jawab upar dekhein";;
      esac;;
    attach)
      r="$(probe mail.attach.limits '{"input":{}}')"
      echo "   mail.attach.limits (nakli token): $r"
      r2="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'authorization: Bearer not-a-real-token' --data-binary 'x' "$RPC/file/attach" 2>/dev/null)"
      echo "   POST /file/attach (nakli token): $r2"
      r3="$(curl -s -m 8 -w ' [HTTP %{http_code}]' "$RPC/file/attach/get?id=00000000-0000-0000-0000-000000000000" 2>/dev/null)"
      echo "   GET /file/attach/get (bina token): $r3"
      case "$r$r2$r3" in
        *'"unauthorized"'*'"unauthorized"'*'"unauthorized"'*) echo "   -> attach: Rust ne proc, upload route aur download route teeno pakde (bina asli login ke 401 = theek). SQL E48 chala hona lazmi. Storage/scan ka haal: bash docs/cursor-work/server/attach-check.sh";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> attach: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> attach: jawab upar dekhein";;
      esac;;
    evidence)
      r="$(probe appeal.evidence.limits '{"input":{}}')"
      echo "   appeal.evidence.limits (nakli token): $r"
      r2="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'authorization: Bearer not-a-real-token' --data-binary 'x' "$RPC/file/appeal-evidence" 2>/dev/null)"
      echo "   POST /file/appeal-evidence (nakli token): $r2"
      r3="$(curl -s -m 8 -w ' [HTTP %{http_code}]' "$RPC/file/appeal-evidence/get?id=00000000-0000-0000-0000-000000000000" 2>/dev/null)"
      echo "   GET /file/appeal-evidence/get (bina token): $r3"
      case "$r$r2$r3" in
        *'"unauthorized"'*'"unauthorized"'*'"unauthorized"'*) echo "   -> evidence: Rust ne proc, upload route aur download route teeno pakde (bina asli login ke 401 = theek). SQL E72 chala hona lazmi.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> evidence: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> evidence: jawab upar dekhein";;
      esac;;
    emoji)
      r="$(probe emoji.pack.list '{"input":{}}')"
      echo "   emoji.pack.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> emoji: Rust ne proc pakda (bina asli login ke 401 = theek). SQL E193 pehle chal chuki honi chahiye (asli test: Settings > Company emoji).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> emoji: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> emoji: jawab upar dekhein";;
      esac;;
    mig)
      r="$(probe migration.providers '{"input":{}}')"
      echo "   migration.providers (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> mig: Rust ne proc pakda (bina asli login ke 401 = theek)";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> mig: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> mig: jawab upar dekhein";;
      esac
      if [ -r /etc/anexomail/sync.env ]; then
        has="$( ( . /etc/anexomail/sync.env 2>/dev/null; psql "$WORKING_URL" -tAc "select to_regprocedure('public.migration_ingest(text,jsonb)') is not null" 2>/dev/null ) | tr -d ' \r\n' )"
        case "$has" in
          t) echo "   -> mig: E35 SQL lagi hui hai";;
          f) echo "   -> mig: E35 SQL abhi NAHI lagi — docs/cursor-work/sql/E35_migration_walled_garden.sql chalayen (jab tak nahi, migration shuru nahi hogi)";;
          *) echo "   -> mig: E35 SQL ka check nahi ho saka (psql / sync.env) — E35 chala hua ho to theek";;
        esac
      fi
      if timeout 6 bash -c 'exec 3<>/dev/tcp/imap.gmail.com/993' 2>/dev/null; then echo "   -> mig: server se bahar ka IMAP raasta khula hai (imap.gmail.com:993)"
      else echo "   -> mig: server imap.gmail.com:993 tak nahi pahunch raha — firewall / outbound 993 dekhein (nahi to copy shuru hi nahi hogi)"; fi;;
    dnsauth)
      r="$(probe mail.domains.verify '{"input":{"domain_id":"x"}}')"
      echo "   mail.domains.verify (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> dnsauth: Rust ne proc pakda (nakli login 401 = theek)";;
        *) echo "   -> dnsauth: jawab upar dekhein";;
      esac
      for h in 1.1.1.1 8.8.8.8; do
        if timeout 4 bash -c "exec 3<>/dev/udp/$h/53" 2>/dev/null; then echo "   -> server se $h:53 (UDP) ka raasta khula"; else echo "   -> $h:53 tak raasta nahi — authoritative check public DoH par wapas chalega"; fi
      done;;
    security)
      r="$(probe security.dashboard '{"input":{}}')"
      echo "   security.dashboard (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> security: Rust ne proc pakda (nakli login 401 = theek)";;
        *) echo "   -> security: jawab upar dekhein";;
      esac
      has="$( ( . /etc/anexomail/sync.env 2>/dev/null; psql "$WORKING_URL" -tAc "select to_regprocedure('public.sec_dashboard(uuid,uuid)') is not null" 2>/dev/null ) | tr -d ' \r\n' )"
      case "$has" in
        t) echo "   -> security: E39 SQL lagi hui hai";;
        f) echo "   -> security: E39 SQL abhi NAHI lagi — tab tak page purane Bun route par chalta hai (toot-ta nahi). docs/cursor-work/sql/E39_security_truth.sql chalayen";;
        *) echo "   -> security: E39 ka check nahi ho saka (psql / sync.env)";;
      esac
      for hp in "anexomail.com 443" "mail.anexomail.com 993"; do
        set -- $hp
        v="$(echo | timeout 6 openssl s_client -connect 127.0.0.1:$2 -servername "$1" -verify_return_error 2>/dev/null | grep -E '^ *(Protocol|Verify return code)' | tr -s ' ' | tr '\n' ' ')"
        echo "   -> TLS $1:$2 => ${v:-jawab nahi}"
      done;;
    device)
      r="$(probe chat.device.trust.list '{"input":{}}')"
      echo "   chat.device.trust.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> device: Rust ne proc chat gate se PEHLE pakda (nakli login 401 = theek; asli Basic login ab 403 nahi)";;
        *chat_not_entitled*) echo "   -> device: abhi bhi chat gate — patch/build dobara dekhein";;
        *) echo "   -> device: jawab upar dekhein";;
      esac;;
    locale)
      r1="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{"tag":"ur-PK"}}' "$RPC/rpc/locale.bundle" 2>/dev/null)"
      r2="$(probe locale.pref '{"input":{}}')"
      echo "   locale.bundle ur-PK (public): $(printf '%s' "$r1" | cut -c1-110)"
      echo "   locale.pref (nakli token): $r2"
      r3="$(probe locale.uipref '{"input":{}}')"
      echo "   locale.uipref (nakli token): $r3"
      case "$r3" in
        *'"unauthorized"'*) echo "   -> locale.uipref: Rust ne proc pakda (nakli login 401 = theek). SQL E57 chala hona lazmi.";;
        *procedure_not_in_rust*) echo "   -> locale.uipref: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> locale.uipref: jawab upar dekhein";;
      esac
      case "$r1$r2" in
        *'"tag":"ur-PK"'*'"unauthorized"'*) echo "   -> locale: Rust ne dono proc pakde (bundle 200, nakli login 401 = theek) — browser ke 404 band";;
        *procedure_not_in_rust*) echo "   -> locale: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> locale: jawab upar dekhein";;
      esac
      # W4: public server clock (device-clock badge). Sirf server ka waqt (ms) lautata hai, kuch padhta/likhta nahi.
      r4="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":null}' "$RPC/rpc/time.now" 2>/dev/null)"
      echo "   time.now (public): $(printf '%s' "$r4" | cut -c1-110)"
      case "$r4" in
        *'"ms":'*) echo "   -> time.now: Rust ne server ka waqt diya (device-clock badge chalega).";;
        *procedure_not_in_rust*) echo "   -> time.now: Rust ne proc NAHI pakda — Rust install dobara dekhein";;
        *) echo "   -> time.now: jawab upar dekhein";;
      esac;;
    b5)
      r1="$(curl -s -m 10 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{}}' "$RPC/rpc/status.public" 2>/dev/null)"
      r2="$(curl -s -m 10 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{}}' "$RPC/rpc/movein.capacity" 2>/dev/null)"
      r3="$(probe founder.release.run '{"input":{}}')"
      r4="$(probe founder.revenue.pipeline '{"input":{}}')"
      r5="$(probe founder.brain.command '{"input":{}}')"
      echo "   status.public (public): $(printf '%s' "$r1" | cut -c1-150)"
      echo "   movein.capacity (public): $(printf '%s' "$r2" | cut -c1-110)"
      echo "   founder.release.run (nakli token): $r3"
      echo "   founder.revenue.pipeline (nakli token): $r4"
      echo "   founder.brain.command (nakli token): $r5"
      case "$r1$r3$r4$r5" in
        *'"state"'*'"unauthorized"'*'"unauthorized"'*'"unauthorized"'*) echo "   -> b5: Rust ne public status bhi diya aur founder procs (command center samet) bhi pakde (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> b5: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> b5: jawab upar dekhein";;
      esac;;
    mailx)
      r1="$(probe mail.snooze '{"input":{}}')"; r2="$(probe mail.templates.save '{"input":{}}')"; r3="$(probe mail.threads '{"input":{"folder":"snoozed"}}')"
      echo "   mail.snooze (nakli token): $r1"; echo "   mail.templates.save (nakli token): $r2"; echo "   mail.threads snoozed (nakli token): $r3"
      case "$r1$r2$r3" in
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> mailx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> mailx: Rust ne pakda (nakli login par 401 = theek). Asli test: Chrome mein Snooze, Snoozed folder, Templates.";;
      esac;;
    b6)
      r="$(probe billing.portal '{"input":{}}')"
      echo "   billing.portal (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> b6: Rust ne billing.portal pakda (bina asli login ke 401 = theek). Asli test: billing page par Manage billing button.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> b6: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> b6: jawab upar dekhein";;
      esac;;
    book)
      r1="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{"handle":"zz-no-such-page"}}' "$RPC/rpc/booking.public.page" 2>/dev/null)"
      r2="$(probe booking.page.get '{"input":{}}')"
      r3="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'content-type: application/json' -d '{"input":{"token":"00000000-0000-4000-8000-000000000000"}}' "$RPC/rpc/booking.manage.lookup" 2>/dev/null)"
      echo "   booking.public.page (nakli handle): $(printf '%s' "$r1" | cut -c1-140)"
      echo "   booking.page.get (nakli token): $r2"
      echo "   booking.manage.lookup (nakli token): $(printf '%s' "$r3" | cut -c1-140)"
      case "$r1$r2$r3" in
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> book: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *booking_sql_missing*) echo "   -> book: Rust ne proc pakda par SQL E59 nahi lagi — pehle: E59_booking_page CHECK_E59";;
        *'"not_found"'*'"unauthorized"'*'"not_found"'*) echo "   -> book: Rust ne public + login-wale dono procs pakde aur E59 SQL lagi hui hai (nakli handle/link par not_found, nakli login 401 = theek).";;
        *) echo "   -> book: jawab upar dekhein";;
      esac;;
    ics)
      r="$(probe calendar.sub.list '{"input":{}}')"
      echo "   calendar.sub.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> ics: Rust ne calendar.sub.* pakda (nakli login 401 = theek). SQL E73 chala hona lazmi (asli test: Settings > Calendar > Outside calendars mein ek ICS link).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> ics: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> ics: jawab upar dekhein";;
      esac;;
    calfile)
      r="$(probe calendar.files.list '{"input":{}}')"
      echo "   calendar.files.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> calfile: Rust ne calendar.files.* pakda (nakli login 401 = theek). SQL E74 chala hona lazmi (asli test: meeting kholo > Files > Add file).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> calfile: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> calfile: jawab upar dekhein";;
      esac;;
    orghead)
      echo "   -> orghead: head signer ON (key id in the engine log: journalctl -u anexomail-rust | grep orghead); keys: curl -s -X POST http://127.0.0.1:3200/rpc/org.head.keys ; journal: /var/lib/anexomail/org-head-journal.jsonl."
      ;;
    ansign)
      echo "   -> ansign: dashboard jawab par x-ax-sig laga. Keys: curl -s http://127.0.0.1:3200/rpc/answer-keys  (alg ed25519+ml-dsa-65, kid)."
      ;;
    latency)
      echo "   -> latency: middleware /rpc/* par laga. Numbers: curl -s http://127.0.0.1:3601/latency  (kuch requests ke baad p50/p95/p99 aate hain)."
      ;;
    wtrpc)
      echo "   -> wtrpc: WebTransport (udp/3443) par chalta hai — HTTP probe nahi. Asli test: browser kernel (Settings > About ya console: anexoKernel.rpcUp)."
      ;;
    workx)
      r="$(probe work.tasks '{"input":{}}')"
      echo "   work.tasks (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> workx: Rust ne work.tasks/work.promises/crm.overview pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> workx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> workx: jawab upar dekhein";;
      esac;;
    livex)
      r="$(probe crm.live '{"input":{}}')"
      echo "   crm.live (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> livex: Rust ne crm.live/org.members pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> livex: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> livex: jawab upar dekhein";;
      esac;;
    promx)
      r="$(probe commit.list '{"input":{}}')"
      echo "   commit.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> promx: Rust ne commit.* pakda (nakli login 401 = theek). SQL E97 chala hona lazmi (asli test: Compose mein 'I will send it by Friday' likho)";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> promx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> promx: jawab upar dekhein";;
      esac;;
    signx)
      r="$(probe signx.policy '{"input":{}}')"
      echo "   signx.policy (public): $r"
      case "$r" in
        *blocked_countries*) echo "   -> signx: Rust ne signx.* pakda (policy: AF, IL, KP). Agla: signx.token + signx.check, SQL E127/E128 chala hona lazmi.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> signx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> signx: jawab upar dekhein";;
      esac
      r="$(probe signx.check '{"input":{"kind":"handle","value":"test","token":"x","nonce":"x","ts":1}}')"
      echo "   signx.check (nakli token): $r"
      case "$r" in
        *bad_token*) echo "   -> signx: nakli HMAC token 401 bad_token (theek).";;
        *) echo "   -> signx: jawab upar dekhein";;
      esac;;
    crmd)
      r="$(probe crm.leads '{"input":{}}')"
      echo "   crm.leads (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> crmd: Rust ne crm.leads/deals/createLead... pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> crmd: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> crmd: jawab upar dekhein";;
      esac;;
    wsx)
      r="$(probe workspace.personal '{"input":{}}')"
      echo "   workspace.personal (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> wsx: Rust ne workspace.personal/organisations pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> wsx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> wsx: jawab upar dekhein";;
      esac;;
    calrec)
      r="$(probe calendar.cost.report '{"input":{}}')"
      echo "   calendar.cost.report (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> calrec: Rust ne calendar.cost.report pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> calrec: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> calrec: jawab upar dekhein";;
      esac;;
    attachup)
      r3="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -X POST -H 'authorization: Bearer not-a-real-token' --data-binary 'x' "$RPC/file/attach/part" 2>/dev/null)"
      echo "   POST /file/attach/part (nakli token): $r3"
      case "$r3" in
        *'[HTTP 401]'*) echo "   -> attachup: Rust ne /file/attach/part pakda (nakli login 401 = theek).";;
        *) echo "   -> attachup: jawab upar dekhein";;
      esac;;
    livesse)
      r4="$(curl -s -m 8 -w ' [HTTP %{http_code}]' -H 'authorization: Bearer not-a-real-token' "$RPC/rpc/live.stream" 2>/dev/null)"
      echo "   GET /rpc/live.stream (nakli token): $r4"
      case "$r4" in
        *'[HTTP 401]'*) echo "   -> livesse: Rust ne /rpc/live.stream pakda (nakli login 401 = theek).";;
        *'[HTTP 404]'*live_off*) echo "   -> livesse: route hai, lekin EVENTS=off hai (live updates band).";;
        *) echo "   -> livesse: jawab upar dekhein";;
      esac;;
    mtasts)
      r="$(probe mail.trust.packages '{"input":{}}')"
      echo "   mail.trust.packages (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> mtasts: Rust ne mail.trust.packages pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> mtasts: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> mtasts: jawab upar dekhein";;
      esac;;
    photox)
      r="$(probe me.photo.meta '{"input":{}}')"
      echo "   me.photo.meta (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> photox: Rust ne me.photo.meta pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> photox: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> photox: jawab upar dekhein";;
      esac
      ;;
    consentx)
      r="$(probe consent.inbox '{"input":{}}')"
      echo "   consent.inbox (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> consentx: Rust ne consent.inbox pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> consentx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> consentx: jawab upar dekhein";;
      esac
      ;;
    platx)
      r="$(probe admin.health '{"input":{}}')"
      echo "   admin.health (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> platx: Rust ne admin.health pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> platx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> platx: jawab upar dekhein";;
      esac
      ;;
    faultx)
      r="$(probe fault.report '{"input":{"kind":"none"}}')"
      echo "   fault.report (galat shakal): $r"
      case "$r" in
        *'"bad_report"'*) echo "   -> faultx: Rust ne fault.report pakda (galat shakal 400 = theek, kuch nahi likha).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> faultx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> faultx: jawab upar dekhein";;
      esac
      ;;
    startx)
      r="$(probe signup.state '{"input":{"key":"x"}}')"
      echo "   signup.state (galat chabi): $r"
      case "$r" in
        *'"bad_key"'*) echo "   -> startx: Rust ne signup.* pakda (galat chabi 410 = theek, kuch nahi likha).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> startx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> startx: jawab upar dekhein";;
      esac
      ;;
    crmset)
      r=$(curl -s -m 10 -H 'content-type: application/json' -X POST http://127.0.0.1:3200/rpc/crm.settings.view -d '{"input":{}}')
      case "$r" in
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> crmset: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *unauthorized*|*oken*|*ign\ in*) echo "   -> crmset: Rust ne crm.settings.* pakda (bina sign in 401 = theek).";;
        *) echo "   -> crmset: jawab upar dekhein: $(printf '%s' "$r" | head -c 120)";;
      esac;;
    skyx)
      r="$(probe sky.weather '{"input":{"zone":"none"}}')"
      echo "   sky.weather (jagah list mein nahi): $r"
      case "$r" in
        *'"place_unknown"'*) echo "   -> skyx: Rust ne sky.weather pakda (bahar kuch nahi poocha).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> skyx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> skyx: jawab upar dekhein";;
      esac
      ;;
    perfq)
      r="$(probe perf.runQuery '{"input":{"query":"a"}}')"
      echo "   perf.runQuery (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> perfq: Rust ne perf.runQuery pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> perfq: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> perfq: jawab upar dekhein";;
      esac
      ;;
    toolx)
      r="$(probe crm.center '{"input":{}}')"
      echo "   crm.center (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> toolx: Rust ne crm.center pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> toolx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> toolx: jawab upar dekhein";;
      esac
      ;;
    salesx)
      r="$(probe crm.quotes.list '{"input":{}}')"
      echo "   crm.quotes.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> salesx: Rust ne crm.quotes.list pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> salesx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> salesx: jawab upar dekhein";;
      esac
      ;;
    pkgx)
      r="$(probe workspace.package '{"input":{}}')"
      echo "   workspace.package (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> pkgx: Rust ne workspace.package pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> pkgx: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> pkgx: jawab upar dekhein";;
      esac
      ;;
    maxday)
      r="$(probe dashboard.max.day '{"input":{"tz":"UTC"}}')"
      echo "   dashboard.max.day (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> maxday: Rust ne dashboard.max.day pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> maxday: Rust ne proc NAHI pakda, patch/build dobara dekhein";;
        *) echo "   -> maxday: jawab upar dekhein";;
      esac
      ;;
    filex)
      r="$(probe file.versions '{"input":{}}')"
      echo "   file.versions (nakli token): $r"
      case "$r" in
        *'Please sign in again.'*) echo "   -> filex: Rust ne file.* pakda (nakli login 401 = theek).";;
        *'"unauthorized"'*) echo "   -> filex: purana chat arm ne jawab diya, filex NAHI juda — patch/build dobara dekhein";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> filex: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> filex: jawab upar dekhein";;
      esac
      ;;
    meterx)
      r="$(probe dashboard.transfer '{"input":{}}')"
      echo "   dashboard.transfer (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> meterx: Rust ne dashboard.transfer pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> meterx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> meterx: jawab upar dekhein";;
      esac
      ;;
    billx)
      r="$(probe billing.state '{"input":{}}')"
      echo "   billing.state (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> billx: Rust ne billing.state/stateHealth/claimGuest pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> billx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> billx: jawab upar dekhein";;
      esac;;
    billpub)
      r="$(probe billing.guestIntent '{"input":{"product_key":"x"}}')"
      echo "   billing.guestIntent (galat product): $r"
      case "$r" in
        *'"product_required"'*) echo "   -> billpub: Rust ne billing.guestIntent pakda (galat product 400 = theek, kuch nahi likha).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> billpub: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> billpub: jawab upar dekhein";;
      esac;;
    setx)
      r="$(probe settings.list '{"input":{"scope":"personal"}}')"
      echo "   settings.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> setx: Rust ne settings.*/integrations.*/founder*.overview pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> setx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> setx: jawab upar dekhein";;
      esac;;
    basx)
      r="$(probe storage.state '{"input":{}}')"
      echo "   storage.state (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> basx: Rust ne storage/support/ai-usage/setActive pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> basx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> basx: jawab upar dekhein";;
      esac;;
    contx)
      r="$(probe contacts.list '{"input":{}}')"
      echo "   contacts.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> contx: Rust ne contacts.*/companies.*/search.universal pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> contx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> contx: jawab upar dekhein";;
      esac;;
    sessx)
      r="$(probe session.list '{"input":{}}')"
      echo "   session.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> sessx: Rust ne session.list pakda (nakli login 401 = theek). SQL E233 pehle chali honi chahiye.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> sessx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> sessx: jawab upar dekhein";;
      esac;;
    dbscx)
      r="$(probe dbsc.start '{"input":{}}')"
      echo "   dbsc.start (no proof): $r"
      case "$r" in
        *proof_required*) echo "   -> dbscx: device binding is ON (AWAM_DBSC=observe or enforce) and the door asks for a proof (400 = right).";;
        *unknown_proc*) echo "   -> dbscx: device binding is OFF (the default; AWAM_DBSC is not set). Nothing is offered to any browser.";;
        *procedure_not_in_rust*) echo "   -> dbscx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> dbscx: jawab upar dekhein";;
      esac;;
    loginx)
      r="$(probe auth.refresh '{"input":{}}')"
      echo "   auth.refresh (khali token): $r"
      case "$r" in
        *refresh_token_required*) echo "   -> loginx: Rust ne auth.refresh pakda (khali token 400 = theek). Sign-in ka Rust darwaza zinda.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> loginx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> loginx: jawab upar dekhein";;
      esac;;
    acctx)
      r="$(probe auth.reset '{"input":{"password":"x"}}')"
      echo "   auth.reset (too short a password): $r"
      case "$r" in
        *"6 to 15"*) echo "   -> acctx: Rust ne auth.reset pakda (chhota password 400 = theek). Account ke Rust darwaze zinda.";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> acctx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> acctx: jawab upar dekhein";;
      esac;;
    authx)
      r="$(probe auth.session '{"input":{}}')"
      echo "   auth.session (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> authx: Rust ne auth.session pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> authx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> authx: jawab upar dekhein";;
      esac;;
    trialx)
      r="$(probe account.signup.events '{"input":{}}')"
      echo "   account.signup.events (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> trialx: Rust ne account.signup.security/events/holds pakda (nakli login 401 = theek).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> trialx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> trialx: jawab upar dekhein";;
      esac;;
    crmx)
      r="$(probe crm.pipelines.list '{"input":{}}')"
      echo "   crm.pipelines.list (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> crmx: Rust ne crm.* pakda (nakli login 401 = theek). SQL E92 chala hona lazmi (asli test: CRM > Setup).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> crmx: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> crmx: jawab upar dekhein";;
      esac
      r2="$(probe crm.form.get '{"input":{"slug":"0000000000000000"}}')"
      echo "   crm.form.get (public, nakli slug): $r2";;
    analytics)
      r="$(probe analytics.responseDebt '{"input":{}}')"
      echo "   analytics.responseDebt (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> analytics: Rust ne analytics.* pakda (nakli login 401 = theek). SQL E89 chala hona lazmi (asli test: Analytics > Response debt).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> analytics: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> analytics: jawab upar dekhein";;
      esac;;
    overlap)
      r="$(probe calendar.overlap '{"input":{"addresses":[]}}')"
      echo "   calendar.overlap (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> overlap: Rust ne calendar.overlap pakda (nakli login 401 = theek). SQL E62 chala hona lazmi (asli test: calendar mein Find a time / team overlay).";;
        *procedure_not_in_rust*|*unknown_proc*) echo "   -> overlap: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> overlap: jawab upar dekhein";;
      esac;;
    people)
      r="$(probe people.import '{"input":{"rows":[]}}')"
      echo "   people.import (nakli token): $r"
      case "$r" in
        *'"unauthorized"'*) echo "   -> people: Rust ne proc pakda (bina asli login ke 401 = theek)";;
        *procedure_not_in_rust*) echo "   -> people: Rust ne proc NAHI pakda — patch/build dobara dekhein";;
        *) echo "   -> people: jawab upar dekhein";;
      esac;;
  esac
done
pm2 describe anexomail-rust 2>/dev/null | grep -E "status|restarts|uptime" | sed 's/^/   /' | head -4
echo "OK — Rust par: $MODS. (polar-rust-payment :3400 aur Brain ko haath nahi lagaya; Bun routes fallback ke taur par jaisi thin waisi hain)"
if [ "$same" -eq 1 ]; then
  echo "   (kuch badla nahi — wapas lene ki zaroorat nahi)"
else
  # Sahi rollback: har file apne .bak se wapas (bak na ho to sirf wahi file hatao jo is install ne nayi rakhi thi). Shared extras (jaise cal_core.rs)
  # kabhi seedhe delete nahi hote. Backup binary ho to build ki zaroorat nahi (turant wapas); na ho to hi cargo build.
  RB="/root/rust-rollback-$STAMP.sh"
  {
    echo '#!/bin/bash'
    echo 'set -u'
    echo 'command -v cargo >/dev/null 2>&1 || export PATH="$HOME/.cargo/bin:$PATH"'
    echo "S=\"$TARGET/src\"; STAMP=\"$STAMP\""
    echo 'cp -p "$S/main.rs.bak.$STAMP" "$S/main.rs" || { echo "main.rs backup nahi mili — ruk gaya"; exit 1; }'
    for m in $MODS; do
      for f in ${m}_core.rs ${m}_glue.rs $(extras_of "$m"); do
        echo "if [ -f \"\$S/$f.bak.\$STAMP\" ]; then cp -p \"\$S/$f.bak.\$STAMP\" \"\$S/$f\"; else rm -f \"\$S/$f\"; fi"
      done
    done
    if [ "$NEED_CARGO" -eq 1 ]; then
      echo "cp -p \"$TARGET/Cargo.toml.bak.$STAMP\" \"$TARGET/Cargo.toml\"; [ -f \"$TARGET/Cargo.lock.bak.$STAMP\" ] && cp -p \"$TARGET/Cargo.lock.bak.$STAMP\" \"$TARGET/Cargo.lock\""
    fi
    echo "if [ -f \"$BIN.bak.$STAMP\" ]; then cp -p \"$BIN.bak.$STAMP\" \"$BIN.new.$STAMP\" && mv -f \"$BIN.new.$STAMP\" \"$BIN\"; else (cd \"$TARGET\" && cargo build --release) || { echo 'build fail'; exit 1; }; fi"
    echo 'pm2 restart anexomail-rust --update-env && pm2 save >/dev/null 2>&1'
    echo "sleep 3; echo \"health: \$(curl -s -m 8 -o /dev/null -w '%{http_code}' $RPC/rpc/health)\""
  } >"$RB" 2>/dev/null
  chmod +x "$RB" 2>/dev/null
  echo "   wapas lene ke liye (sirf yeh ek command): bash $RB"
fi
