# K11.2: E284 Rust writer, strict CSP, and the root threat (one phase, 28 Dec 2026)

SIDE: AWAM (the E284 writer: Business Pro, Business Premium and Business Max only; the CSP: every page of the awam site; the root work: the whole server, founder, awam and Hub programs, code never mixed).
ROAD: WebTransport primary, HTTP/3 fallback; Rust + Tokio + Axum only the engine.

His words, 28 Dec 2026 02:54 PKT: "(ROOT SE FIX KERO HAMESHA KE LIYE IS KO FIX KERO YEH GATES KO BATAO) AUR SAATH MAIN YEH BHI KERO 3b.2 E284 Rust writer aur CSP Agla ONE GO MAIN DONO GREEN KERO KOI LOOPHOLE MILE SEEDHA AUTOFIX KERO GEATS CHECK LIST DO JAB TAK GATES APPROVED NAHI KRAY NO COMMIT, AUR TAB TAK COMMIT NAHI HOGA JAB TAK LOOPHOLES 0 NAHI HOGAY."
His words, 28 Dec 2026 02:55 PKT: "Root wala khatra ... YEH BHI FIX KERO YEH BHI GATES KO LIST DO".

## Web search (read before code)

- web.dev, strict CSP: a nonce or hash based `script-src` with `'strict-dynamic'`, `object-src 'none'`, `base-uri 'none'`; roll out with `Content-Security-Policy-Report-Only` first, then enforce.
- makerkit, TanStack Start CSP: Start reads a per-request nonce from its request context, prints it in a `csp-nonce` meta tag and on its own scripts (`router.options.ssr.nonce`); own inline scripts need the nonce attribute.
- TanStack router PR 5981: a whitespace fix in the script injection when a nonce is used (the nonce road exists in the router).
- man7, systemd-creds: `--with-key=tpm2` binds a secret to the TPM chip of this machine; `auto` uses the TPM and the host key together; with no TPM the host key file is readable by root, so a host-key seal does not stop root.
- Linux Yama: `kernel.yama.ptrace_scope=3` refuses ptrace for every process, root included, and cannot be lowered until a reboot; `/proc/<pid>/mem` needs ptrace access, so root can no longer read the memory of a running program.

## Gate ids

One phase, one prefix: BL-AWAM-TRW-1..9 = TRW-1..9, BL-AWAM-TRW-10 = TRW-1 on the WebTransport road, BL-AWAM-TRW-11..14 = CSP-1..4, BL-AWAM-TRW-15..19 = ROOT-1..5, BL-AWAM-TRW-20 = ROOT-7, BL-AWAM-TRW-21 = ROOT-8, BL-AWAM-TRW-22 = ROOT-9, BL-AWAM-TRW-23 = ROOT-10, BL-AWAM-TRW-24 = ROOT-11, BL-AWAM-TRW-25 = ROOT-12, BL-AWAM-TRW-26 = ROOT-13, BL-AWAM-TRW-27 = ROOT-14, BL-AWAM-TRW-28..37 = ROOT-15..24, BL-AWAM-TRW-38..47 = ROOT-25..34 (ROOT-6 is the honest limit, no code id).

## E284 writer (TRW)

| Line | What | Code | State |
|---|---|---|---|
| TRW-1 | Every signed answer of a signed-in caller is offered to the receipt writer without slowing the answer (one try, never waits), on BOTH roads: the HTTP/3 layer and the WebTransport frames | server/rust/ansign_glue.rs `RECEIPT_HOOK`, server/rust/wtrpc_glue.rs `offer_receipt` | IN CODE |
| TRW-2 | The company of the caller from the session (cache 60 s), the package from the database rule only (`trust_entitled284`); a refusal `not_in_plan` is remembered 10 minutes | server/rust/trustx_glue.rs `fn org_of`, `fn entitled` | IN CODE |
| TRW-3 | The receipt carries its own ONE-member RFC 9421 Signature-Input over `@status` and `content-digest` (created, keyid, the call nonce, tag), the RFC 9530 sha-256 and sha-512 digest of the same bytes, SHA-256 AND SHA-512 of the body, and Ed25519 AND ML-DSA-65 signatures over exactly that RFC 9421 base (the answer's own two-member input covers `"@method";req`, which the E284 rule does not take, so the receipt never claims a signature it does not carry) | server/rust/trustx_glue.rs `fn write_one` | IN CODE |
| TRW-4 | Bounded queue (8192); a full queue is counted and logged once a minute, never silent | server/rust/trustx_glue.rs `DROPPED` | IN CODE |
| TRW-5 | Signed heads: the head text is rebuilt in Rust and must equal the database text, signed with Ed25519 AND ML-DSA-65 (`sign_statement`), stored through `trust_head_store284` (never shrinks, root recomputed) | server/rust/trustx_glue.rs `fn head_round` | IN CODE |
| TRW-6 | Domain watch of each verified Business Pro and above domain: CAA through `/etc/resolv.conf` only, the DNSSEC bit, the key and lifetime of the `mta-sts.<domain>` certificate this server serves, whether Let's Encrypt offers MTC in production | server/rust/trustx_glue.rs `fn domain_round` | IN CODE |
| TRW-7 | Pure rules with tests: key name, certificate lifetime read from DER, profile from lifetime, head text, request id | server/rust/trustx_core.rs | IN CODE |
| TRW-8 | Installer module `trustx` (needs ansign, techwatch; one loop, joined once) | docs/cursor-work/server/rust-engine-install.sh | IN CODE |
| TRW-9 | `TRUST_WRITER=off` stops the loops and the hook | server/rust/trustx_glue.rs | IN CODE |

## Strict CSP (CSP)

| Line | What | Code | State |
|---|---|---|---|
| CSP-1 | The strict policy text in one place: `script-src 'self' 'wasm-unsafe-eval'`, `object-src 'none'`, `base-uri 'self'`, `frame-ancestors 'self'`, `form-action 'self' https://polar.sh` | src/lib/csp-policy.ts | IN CODE |
| CSP-2 | Every HTML answer of the site carries it as `Content-Security-Policy-Report-Only` (nothing can break) with a report address | src/server.ts | IN CODE |
| CSP-3 | Reports are counted by directive and blocked origin only (no path, no query, no person), at most one log line per kind an hour | src/server.ts `cspReport` | IN CODE |
| CSP-4 | ENFORCE: the same policy as `Content-Security-Policy` with the TanStack nonce on every script | src/lib/csp-policy.ts | PLANNED: the site build tools can not be installed in Claude's workspace (its package registry is refused), so an enforced policy can not be tried before it reaches customers; enforce follows the counted live reports |

## The root threat (ROOT)

| Line | What | Code | State |
|---|---|---|---|
| ROOT-1 | Read-only look: TPM chip, which user runs each program, owner and mode of every key file, ptrace scope, kernel lockdown, root SSH login | docs/cursor-work/server/root-look.sh | IN CODE |
| ROOT-2 | Every key file only for its own program user (0600 or 0400, folder 0700); a file owned by another user is shown, never moved blind | docs/cursor-work/server/root-harden.sh `keys_fix` | IN CODE |
| ROOT-3 | `kernel.yama.ptrace_scope=3`: root can not read the memory of a running program (keys in memory) until a reboot; written to `/etc/sysctl.d` so it holds after a reboot too | docs/cursor-work/server/root-harden.sh `ptrace_fix` | IN CODE |
| ROOT-4 | Whether this machine has a TPM chip, said plainly; sealing a key to it with systemd-creds needs the engine under systemd (ROOT-5); without a chip nothing is sealed (a host-key seal would be readable by root) | docs/cursor-work/server/root-harden.sh `tpm_plan` | IN CODE (the look); the seal follows ROOT-5 |
| ROOT-5 | The main engine stops running as root (own user, systemd sandbox) | planned | PLANNED: needs the facts of ROOT-1 (which files and ports the engine touches) before a safe move |
| ROOT-6 | Honest limit: root on a running machine can still replace a program or read a key file at rest when there is no TPM chip; the only full cure is a hardware key store, which is a purchase and a vendor choice | his word | HIS WORD NEEDED |
| ROOT-7 | Nobody can become root from the internet with a password: root signs in only with a key (PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no); applies only when root has a key AND the last root sign-in was with a key; reload keeps sessions; sshd -t refusal removes the file | docs/cursor-work/server/root-harden.sh `ssh_fix` | IN CODE (his 28 Dec 03:29 word: "MAN NAHI KHAREED SAKTA HOON TOH YEH MASLA SOLVE KERO KE KOI BHI NAHI PHER SAKAY") |
| ROOT-8 | The settings files with the database and service keys (.env) are readable only by their owner; public certificates are left as they are | docs/cursor-work/server/root-harden.sh `env_fix` | IN CODE |
| ROOT-9 | A settings file that a program under another user must read keeps a named reader list (POSIX ACL, at once, no restart) and every other user of the server is shut out; each reader is proven to still read it, else the file is put back; rollback removes the list | docs/cursor-work/server/root-harden.sh `setfacl -m` | IN CODE |
| ROOT-10 | While root still signs in with a password: a brake on guessing (PermitEmptyPasswords no, LoginGraceTime 30, PerSourcePenalties where this sshd offers it) that can never lock him out; own file, sshd -t refusal removes it, rollback removes it | docs/cursor-work/server/root-harden.sh `ssh_brake` | IN CODE |
| ROOT-11 | Before a .env file changes, a read test as each program user shows who can reach it TODAY (a folder above may already shut them out); only those keep a reader list; when none can, the file becomes 600 (only root) with nobody losing it; when the test itself can not run, the file is kept | docs/cursor-work/server/root-harden.sh `runuser -u` | IN CODE |
| ROOT-12 | Sign-in guard in the kernel firewall (own nftables table inet anexo_guard, port 22 only): every address with 20 or more failed tries in 30 days and no good sign-in is dropped for 30 days; more than 6 new connections a minute from one address = dropped 24 hours by the kernel itself; his own addresses (this session and every good sign-in) are never dropped; dry check before the load, plan by default, rollback, kept after a reboot | docs/cursor-work/server/ssh-guard.sh `add @ban4 { ip saddr timeout 24h }` | IN CODE |
| ROOT-13 | The reader test OPENS the file as that user (reads nothing) instead of a mode-bit test that does not see a reader list | docs/cursor-work/server/root-harden.sh `can_read()` | IN CODE |
| ROOT-14 | Sign-in lines are counted ONCE (journal, or the log files only when the journal is empty), and failed tries on root are counted apart from every other name | docs/cursor-work/server/root-harden.sh `sshlog()` and root-look.sh | IN CODE |
| ROOT-15 | SQL E287: every attack on the sign-in door kept in a SHA-256 AND SHA-512 chained record, checked when written; batches idempotent; walls ENABLE ALWAYS, forced row security, DDL guard | docs/cursor-work/sql/E287_ssh_watch_alerts.sql | IN CODE |
| ROOT-16 | Five layers: 1 kernel guard, 2 address bans (ladder 30, 180, 1080 days, at most 10 years), 3 network bans (/24, /64 after 3 bad neighbours), 4 sign-in door brake and key only, 5 the watch itself; never his own address or network | E287 `ssh_watch_decide287`, `ssh_watch_layers287`; ssh-guard.sh `netban4`, `netban6` | IN CODE |
| ROOT-17 | A signed alert (Ed25519 AND ML-DSA-65) to security@anexomail.com in the same round (15 s) for every good sign-in, with address, country, network, owner and abuse contact; foreign or unknown place = CRITICAL | server/rust/sshwatch_glue.rs `send_one`, E287 `ssh_watch_note287` | IN CODE |
| ROOT-18 | The journal is believed only from the real sshd (journald trusted fields _COMM, _EXE, _UID); the address is read from the END of the line, so a forged line or a crafted user name can never ban his address or hide an attacker (CVE-2026-109786 class) | server/rust/sshwatch_core.rs `trusted_entry`, `ip_after_from` | IN CODE |
| ROOT-19 | A good sign-in after 5 or more failed tries from the same address in one hour = CRITICAL brute success, never trusted, still bannable | E287 `ssh_watch_note287` brute, `ssh_watch_may_ban287` | IN CODE |
| ROOT-20 | Password spray: one user name tried by 10 or more addresses in one hour = HIGH alert (MITRE ATT&CK T1110.003) | E287 `ssh_watch_spray287` | IN CODE |
| ROOT-21 | After a break-in: a change of /root/.ssh/authorized_keys, /etc/ld.so.preload or a second root account = CRITICAL (MITRE ATT&CK T1098.004, T1574.006, T1136) | sshwatch_glue.rs integrity, E287 `integrity_change` | IN CODE |
| ROOT-22 | Every critical alert opens an incident (NIST SP 800-61r3), closed only with a written reason, states only forward | E287 `ssh_watch_incidents287`, `ssh_watch_incident_move287` | IN CODE |
| ROOT-23 | Daily heads: the RFC 9162 Merkle root of each PKT day (the E265 tree), chained SHA-256 AND SHA-512; any line provable | E287 `ssh_watch_head_make287`, `ssh_watch_event_proof287` | IN CODE |
| ROOT-24 | Flood brake (one alert per kind and address in 10 minutes, critical always passes) and a daily summary to security@ with countries, top addresses, heads and open incidents; the DDL guard never asks a data fact | E287 `ssh_watch_alert_add287`, `ssh_watch_digest287`, `ssh_watch_drift287(false)` | IN CODE |
| ROOT-25 | Loophole closed: A forged log line: only the exact sshd program paths are believed (a loader under /usr/lib or a renamed program is refused) | server/rust/sshwatch_core.rs | IN CODE |
| ROOT-26 | Loophole closed: A KEY sign-in was invisible to the watch (its line ends with the key print); a good sign-in is now read from its fixed places | server/rust/sshwatch_core.rs | IN CODE |
| ROOT-27 | Loophole closed: Trust needs the address range too: a network owner can write any name and country into his registry record | docs/cursor-work/sql/E287_ssh_watch_alerts.sql | IN CODE |
| ROOT-28 | Loophole closed: A mail server down for minutes lost an alert for ever: backoff, a critical alert is tried for ever | docs/cursor-work/sql/E287_ssh_watch_alerts.sql | IN CODE |
| ROOT-29 | Loophole closed: A daily head made at midnight could miss a late line and stay broken: made 15 minutes later under the rounds' lock | docs/cursor-work/sql/E287_ssh_watch_alerts.sql | IN CODE |
| ROOT-30 | Loophole closed: A flood could make journald drop lines, the good sign-in among them: the limit is off for the sign-in service | docs/cursor-work/server/ssh-guard.sh | IN CODE |
| ROOT-31 | Loophole closed: A stopped watch was silent: a system timer mails security@ without engine or database | docs/cursor-work/server/ssh-guard.sh | IN CODE |
| ROOT-32 | Loophole closed: An attacker could put himself on the never-dropped list with a user name or a guessed password: lines read from fixed places, only his own ranges with fewer than 5 fails | docs/cursor-work/server/ssh-guard.sh | IN CODE |
| ROOT-33 | Loophole closed: A user name could fake a key sign-in and make the harden turn passwords off, locking Aap out: lines anchored, only the real sshd | docs/cursor-work/server/root-harden.sh | IN CODE |
| ROOT-34 | Loophole closed: Fewer password tries per connection | docs/cursor-work/server/root-harden.sh | IN CODE |

## Proof in Claude's workspace (28 Dec 2026)

- trustx_core: 5 tests pass (RFC 5280 times, validity and profile from a real DER shape, the head text equal to SQL, the receipt member shape).
- The whole engine compiles with the installer patch (trustx joined once, a second patch run changed nothing); the writer's tests compile (the engine test run stops on the old book and overlap tests of this workspace, known before).
- A receipt made by the real ansign_core and trustx_core code with an Ed25519 and an ML-DSA-65 key was written into a scratch PostgreSQL 16 copy of the E284 state: accepted (line 1), the same again answered replayed, a second line 2, the chain verifies; a Basic company refused (not_in_plan), a signature older than a day refused (stale_signature), a changed body refused (digest_not_body).
- A signed head over the two lines stored (size 2), again replayed, a smaller head and a wrong root refused, nothing more due.
- A domain reading written the way the writer sends it: CAA lines, ecdsa-p384, tlsserver: verdicts best and newest; the same facts in another order: unchanged; no certificate yet: unknown.
- CSP: 4 policy tests and 3 tests of the real src/server.ts wrapper pass (HTML gets the report-only header and keeps its body and headers, JSON untouched, a report answers 204, a huge one 413).
- root-harden.sh: plan, apply and rollback tried on sample files (a world-readable seed became 0600, a public value file 0644, a group-shared key 0640, the rollback put every mode back).

## Live proof and his server facts, 28 Dec 2026 03:3x PKT
- WEB line: engine 8ea0d52d9e9f -> 6d6625292372 installed (trustx inside), /rpc/health 200, src same=883, BRAIN MATCH same=65.
- My own Chrome tab: HTML answers carry Content-Security-Policy-Report-Only (script-src 'self' 'wasm-unsafe-eval' ...) and Reporting-Endpoints; a JSON answer does not; POST /csp-report = 204; a 20,000 byte report = 413. CSP-1..3 GREEN.
- root-look facts: ptrace_scope 1; permitrootlogin yes AND passwordauthentication yes (a password sign-in to root from the whole internet: the real open road to root); /opt/anexomail-web/.env and /opt/anexomail/.env mode 644 (every user can read the keys); no TPM chip; the engine runs as root on ports 3200, 3500, 3600, 3601, 3443, 3501. The harden plan did not list the .env files and wanted to close public certificates: both fixed (ROOT-8).

## His plan paste, 28 Dec 2026 03:41 PKT

- ROOT-8 kept both .env files because programs run under other users (anexomail-awam, control, customer, desk, founder services): fixed by ROOT-9 (reader list).
- ROOT-7: keys for root 1, sign-ins with a key 0, with a password 96, the last one password: the key-only rule WAITS (it would lock him out); ROOT-10 brake applies meanwhile. HIS WORD NEEDED: one sign-in with a key.
- His 03:43 word: "MUJHE ROOT SE SARAY ONE GO MAI LOOPHOLES JITNE BHI HAI WOH FIX CHAIYE HAIN YEH MERA GATES KO AUR TUMHAY HUKAM HAI".
- ROOT-5 (engine off root): root-look section 6 now prints who starts the engine and owner and mode of every path it uses (no secret); the code is written from those facts, never from a guess (his 0.1 percent doubt law).

## His apply paste, 28 Dec 2026 03:51 PKT

- ROOT-3 GREEN: ptrace scope 3, kept after a reboot; PROOF the engine's memory can not be opened, even by root.
- ROOT-10 GREEN: PROOF brake logingracetime 30, permitemptypasswords no, persourcepenalties authfail:5 grace-exceeded:10 max:600; failed password tries on root: 22,861 in 7 days, 35,411 in 30 days.
- Health: engine, web and old server 200 -> 200.
- ROOT-9: every reader failed the read test after the change, so both files were put back at once (the safety worked): the eight program users could not reach the files before either; fixed by ROOT-11.
- ROOT-7 waits: 96 root sign-ins with a password, 0 with a key.
- ROOT-5 facts: PM2 (as root) starts the engine from /opt/anexomail-rust; it reads the Caddy key of anexochat (root 600), the Caddy folder of anexovideocall (caddy 700), /etc/anexomail keys (root 600), mail.env (root:vmail 640), the Storage Box and the inbound spool (vmail), and writes its logs under /root/.pm2.

## His paste 04:14 (28 Dec) and the correction
- journalctl counted once: failed password tries ON ROOT in 30 days = 12,394 (the earlier 35,411 counted every name and may have counted lines twice; corrected). Good root sign-ins: 48 from 15 addresses, every one in the 182.178, 182.185, 39.37 and 119.155 ranges, his own session 182.185.150.190 among them. Top attacker 2.57.121.25 = UNMANAGED LTD, GB (his whois).
- The second apply put both .env files back again: all eight users passed the test before (mode 644) and failed it after the reader list. The likely cause is a test that reads mode bits only; ROOT-13 opens the file for real, which is right in either case.
- His 04:14 and 04:17 words: "AB YEH ITNA TOUGH KERNA HAI KE YEH POOCNH NAHI SAKTA HAI, KOI BHI PASSWORD YA SSH KUCH BHI REPO MAIN NAHI HOGA SIRF PULL COMMAND HOGI", "JITNI BHI IPS KA IN KO BLOCKED KER DO. TECHNOLOGY LEKE AAO, HACKERS CONTROL KERNE KE LIYE" = ROOT-12.
- Repo scan 28 Dec 04:2x: no .env, no ssh key file and no real private key is tracked; the 13 files that carry the words of a private key block are scanners, tests with filler letters and the vendored OpenPGP parser.


## His words 04:32 and 04:36 (28 Dec) = ROOT-15..24
- "YEH DUNIYA KA SAB SE ZEDIA SECURITY LAGA DO YEH secuirty@anexomail.com main server ek second main email ker dai ga alert send ker dai ga ip ke saath aur countries sab kuch likha hoga ek sql banao server ke rules do jo ke bhut strict ho jaye."
- "SQL DUNIYA KI SAB SE HARDEST BANAO SQL YEH WEB SEARCH SE TALASH KERO KAISE IS KO STRONG KERO HER TECHNOLOGY SQL MAIN DALO YEH HAWA MAIN HI HACKERS KO 5 LAYER SECURITY DEAD KER DAI YEH 1200+LINES"
- His paste 04:32: sign-in guard applied (343 known attackers dropped 30 days, his 15 addresses never dropped, kept after reboot, every engine 200) = ROOT-12 GREEN; both .env files 640 with the reader list, every reader proven = ROOT-9, ROOT-11, ROOT-13 GREEN; all 15 good sign-in addresses are PTCL / PTCLBB-PK in PK (his word: "YEH MERA NET HAI").
- Web search applied: Elastic rules (successful SSH brute force, password spray via SSH), journald trusted fields, fail2ban CVE-2026-109786 (crafted user name), MITRE ATT&CK T1098.004 / T1574.006 / T1136 / T1110.003, NIST SP 800-61r3, RFC 9162, RFC 3834, CrowdSec duration_expr, nftables interval sets.

## Loophole review 28 Dec 05:0x (his 05:03 word: "LOOPHOLE TALASH KERO EK BHI MILE SEEDHA AUTOFIX KERO SOCH KE SAMJH KE READ KERO PLAN KERO KE AGAR HACKER AYE GA KAISE 5 X LAYER SECUITY HOGI")
- TRW-27 re-pointed openly to the anchored count line; TRW-34 re-pointed openly to the key list that now covers every account.
- How an attacker is met: 1 kernel guard (6 new connections a minute, known attackers dropped), 2 address bans (30, 180, 1080 days), 3 network bans (/24, /64), 4 the sign-in door (brake, 4 tries a connection, key only when he signs in with his key), 5 the watch (signed alert in the same round, incident, daily head, dead man timer).
- Guard test with crafted lines on a real kernel: a user name carrying "Accepted password for x from ..." or his address whitelisted nobody and counted nothing against him; a guessed password and a stolen key from abroad stayed off the never-dropped list.
- Still open, his hands: ROOT-7 one key sign-in, after which password sign-in is switched off (that ends password guessing completely).
