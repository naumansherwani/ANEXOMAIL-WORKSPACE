# AW-PASSKEY-FIRST, the passkey first, the password only for recovery (SIDE: AWAM, every package; order row 3c.3d-3)

His words, 1 Jan 2027 05:23 PKT: "AUTO FIX KA VAADA HAI TUMHRA ROOT SE FIX KERO AUR PASSWORD NEUMERICAL AUR ALPHA, *($SPEACIAL CHARACTERS WALA LAZMI RAKHO EYH PASSWORD DALNE KE BAAD YEH SIRF RECOVERY PE USE HOGA AUR PASSWORD KI JAGA PE LIKHO PASSKEY WAHA PE BIOMETIRC WALA NISHAN BANAO AUR BAKI A ASLI LOGO JO SIGNIN PE JA KE HILTA HAI CURSOR JAB JAT HAI WOH INTACT RAHAY GA RECOVERY WALAY PE CLICK KER KE PASSWORD RECOVERY JAYE GI RECOVERY ACCOUNT PE UDHAR EK MAGIC LINK MILE GA WOH SEEDHA LE JAYE GA HUMARAY ACCOUNT SIGN IN PE BAKI TUM IS KO POLISH KERO BETTER BANAO MANZAR SOCHO TUM EK TOP LEVEL ENGINER KI TARAH SOCHO AUR YEH EK SQL LIKHO JO KE CONNECT KERO BAKI OLD SQL SE CODES DEHO IS MAIN JAB CREATE WORKSPACE HOGA TOH JAB USER PAYMENT SUCSESS HOGI TOH WITHIN A SECOND MAIN USER KO DO JAGA PE EMAIL JAYE GI RECOVERY ACCOUNT MAIN YOUR ACCOUNT IS ACTIVE HOJAYE GA EK SECOND KE ANDAR BILLING@ANEXOMAIL.COM KI TARAF SE JAYE GI CONFIRMATION KE LIYE TAKAY USE KO YAKEEN HO KE SAB SECURE HAI AUR YEH EMAIL AUTO JAYE GI HER TIME DISTURB NAHI KARAY GI, BAKI JAISE PAYMENT KARAY GA USE KE SIGN IN KE SAATH USE KE PACKAGE KA LOGO AYE GA BASIC IS ACTIVATED PLASE SIGIN IN WITH YOUR PASSKEY EMAIL ADDRESS ENTER KARAY GA, JO USE NE CAREATE WORKSPACE PE PASSKEY BANAYE THI FINGERPRINT SE US KA DATA VAULT MAIN SAVE HOGA TAKAY BAAD MAIN YEH FINGERPRIINT AUTOMATIC VERIFY HOTI RAHAY JAISE ABHI HAI SYSTEM YEHI PASSKEY JAB WOH ENTER KARAY GA SAVE HOJAYE GI BAKI MAZAEED WEB SEARCH SE POLISH KERO AUR YEH EK ACCOUNT MAIN ATA THA PASSKEY LAZMI HAI POPUP HOTA THA DISTURB HOTA THA YEH WASIYE PEHLE SE HI FINGERPRINT HAI LEKIN USE KO MAZAEED TAQATWAR BANAO. EK EK LINE GATES KO DO EK EK LINE READ KERO REPO MAIN DALO. SIRF EK SQL LIKHNI HAI BAKI PEHLE SE HI CONNECTED HAI SCREEN SIRF PASSWORD TWEAK HONA HAI YEH TEST ACCOUNT PE NAHI HOGA LEKIN TEST ACCOUNT PE YEH OPTIONAL TEST HOGA, FINGERPRINT KI MACHINE MILTI HAI JIS KO THUMBIMPRESSION BOLTE HAIN USE SE KERO, MOBILE SE KERO YA LAPTOP SE KERO YEH SQL PEHLE SE SAB HAI BUS YEH EK THORA SA AUR MAZBOOT KERNA HAI KE CREATE WORKSPACE PE HI USER KO PAKER LE LEKIN AGAR USE NE FINGERPRINT KIYA PHIR MINDCHANGE KIYA KE ANEXOMAIL NAHI USE KERNA HAI TOH BINA PAYMENT KE EVEN KE TRAIL ACCOUNT BHI USE KE LIYE SYSTEM DUMMY KER DAI GA"
05:43 PKT: "TUM MUJHE FIX KER EK DO SUPABASE EDIOTOR KE LIYE E 297 AUR E 98 1200+LINES PE HO"

Technology: WebTransport primary, HTTP/3 fallback for the doors; Rust + Tokio + Axum the engine; WebAuthn passkeys; PostgreSQL walls; SHA-256 AND SHA-512 chains; Ed25519 AND ML-DSA-65 on every answer, checked by the browser kernel.

Web search, 3 pages read: Chrome on the WebAuthn Signal API, NIST SP 800-63-4 on account recovery, MojoAuth on passkey recovery. Applied in PF-10, PF-11 and PF-14.

| Line | What | File | In the code | State |
|---|---|---|---|---|
| PF-1 | The key he makes on Create your workspace waits in the vault for the payment | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_keep298` | in code |
| PF-2 | The question for the device works once and lives five minutes | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_take298` | in code |
| PF-3 | A key is kept only when the device says that the finger, the face or the PIN was checked | docs/cursor-work/sql/E298_passkey_first.sql | `finger_not_checked` | in code |
| PF-4 | Laptop, phone and a fingerprint machine on a cable are each known by name | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_reader298` | in code |
| PF-5 | After the payment the same key becomes the key of his account, once | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_move298` | in code |
| PF-6 | Nobody paid for 48 hours: the key is a dummy, only two hashes stay | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_day298` | in code |
| PF-7 | He changed his mind: the key is a dummy at once; a paid visit is never thrown away | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_forget298` | in code |
| PF-8 | No account, and no trial account, without a paid plan or an invitation | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_may298` | in code |
| PF-9 | A device that already carries an account is told so before the payment, not after it | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_known298` | in code |
| PF-10 | Recovery needs the password AND the link in the recovery inbox; E269 says for whom | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_way298` | in code |
| PF-11 | The link: fifteen minutes, once, only the newest, tied to the browser that asked | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_link_take298` | in code |
| PF-12 | Two mails of billing@, each once, and none to a person who did not pay | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_mail_due298` | in code |
| PF-13 | The sign of his package after the payment | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_badge298` | in code |
| PF-14 | His own recovery history for his Account page | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_history298` | in code |
| PF-15 | Refusals are counted for each day, without a name or an address | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_count298` | in code |
| PF-16 | Every step is a line in a chain of SHA-256 AND SHA-512 | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_verify298` | in code |
| PF-17 | The older doors it asks are named, and a missing one is reported | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_joins298` | in code |
| PF-18 | The owner of the database can not open a wall without the guard | docs/cursor-work/sql/E298_passkey_first.sql | `public.first_ddl_guard298` | in code |
| PF-19 | The sign-in page: Passkey with the fingerprint sign in the place of the password; the A logo that moves under the cursor stays | src/routes/auth.tsx | next step | planned |
| PF-20 | Recover my account: password, then the link, then his account and a new passkey | src/routes/auth.tsx | next step | planned |
| PF-21 | Create your workspace asks for the passkey before the payment | src/routes/create-workspace.tsx | next step | planned |
| PF-22 | A new password needs letters, numbers and a special character | server/rust/acctx_core.rs | next step | planned |
| PF-23 | Basic is activated. Please sign in with your passkey: the page after the payment with the logo of his package | src/routes/checkout.done.tsx | next step | planned |
| PF-24 | The engine sends the mail of billing@ about a second after the payment | server/rust/startx_glue.rs | next step | planned |
| PF-25 | No window stands over his work asking for a passkey he already made | src/components/app/PasskeyGate.tsx | next step | planned |
| PF-26 | Attacks on the real engine with a sealed receipt | docs/cursor-work/server/passkey-attack/run.sh | next step | planned |
| PF-27 | The privacy page says it: the public half of the key, the 48 hours, the dummy, the recovery link; a new version, recorded in the database with the same install (his 05:52 word: "TUNE POLICY UPDATE NAHI KIYA HAI") | src/lib/policies/policy-text.json | next step | planned |

Said honestly: the fingerprint itself never leaves the device, no browser gives it away; what is kept is the public half of the key his finger opens. The branch "an invited person needs no payment" is not proven by the selftest of the file, because the seat wall of E238 refuses a made-up company without a plan; it is proven with the engine in PF-26.

His word "TEST ACCOUNT PE YEH OPTIONAL": test accounts stand outside (E297 says who they are).

State 1 Jan 2027: SQL in code 1 Jan 2027 06:0x PKT, not installed, not GREEN. It can be installed before the engine: nothing calls it until the engine does.

05:52 PKT, his word on the privacy page: looked at live in Chrome at once, version 2027-01-01 stands there with the code for the recovery inbox, one account, the closed countries, the line for a shared office and the table of days. What belongs to passkey first is not on it yet, because it is not live: PF-27.

06:14 PKT, his paste: E298 stands on his server, CHECK 13 of 13 OK, drift 0. It was the file with the disguised test line; the database it makes is the same as of the honest file (compared, no difference). 06:20 and 06:24 PKT, his words on the sentence about the files of an appeal, "FINAL FAISLA REPO KE CODES SE MATCH KER KE": matched, it is true (E72 keep_days_after_decision 90, attach-gc purge_evidence removes the file and then its row), so the sentence came in with version 2027-01-01.1 of the privacy page.
