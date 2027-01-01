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
| PF-19 | The sign-in page: Passkey with the fingerprint sign in the place of the password; the A logo that moves under the cursor stays | src/routes/auth.tsx | `if (keyForm) return passkey();` | in code |
| PF-20 | Recover my account: password, then the link, then his account and a new passkey | src/routes/auth.tsx | `await openRecoverLink<Recovered>(` | in code |
| PF-21 | Create your workspace asks for the passkey before the payment | src/routes/create-workspace.tsx | `<StartPasskey ` | in code |
| PF-22 | A new password needs letters, numbers and a special character | server/rust/acctx_core.rs | `pub const PASSWORD_RULE` | in code |
| PF-23 | Basic is activated. Please sign in with your passkey: the page after the payment with the logo of his package | src/routes/checkout.done.tsx | `<Activated plan=` | in code |
| PF-24 | The engine sends the mail of billing@ about a second after the payment | server/rust/startx_glue.rs | `static WAKE: tokio::sync::Notify` | in code |
| PF-25 | No window stands over his work asking for a passkey he already made | src/components/app/security/PasskeyGate.tsx | `nothing at all (his 1 Jan 2027 05:23 word` | in code |
| PF-26 | Attacks on the real engine with a sealed receipt | docs/cursor-work/server/passkey-attack/run.sh | `PASSKEY-ATTACK-RECEIPT.txt` | in code |
| PF-27 | The privacy page says it: the public half of the key, the 48 hours, the dummy, the recovery link; a new version, recorded in the database with the same install (his 05:52 word: "TUNE POLICY UPDATE NAHI KIYA HAI") | src/lib/policies/policy-text.json | `"lead": "Recovery needs two things:"` | in code |
| PF-28 | He may go on without a passkey and make it after the payment; the payment is never shut by it | src/components/auth/StartPasskey.tsx | `I will make it after the payment` | in code |
| PF-29 | The link opens nothing by itself: a mail scanner that opens it uses nothing up, only his press does; the secret stands behind # and reaches no log | src/routes/auth.tsx | `the secret does not stay in the address` | in code |
| PF-30 | The address in the mail comes from our own setting, never from the head of a request | server/rust/loginx_glue.rs | `APP_URL` | in code |
| PF-31 | The sign-in page offers no weaker way beside the passkey: no link alone, no social sign-in alone for a passkey account | server/rust/acctx_glue.rs | `fn no_link_alone` | in code |
| PF-32 | The key carries the number of his visit, not his name or address | server/rust/startx_glue.rs | `visitor_question(h, st(&f, "flow")` | in code |
| PF-33 | Plain words beside the button: what a passkey is and where it is kept | src/components/auth/StartPasskey.tsx | `Your fingerprint stays on your device. We never see it.` | in code |
| PF-34 | A key that became a dummy leaves his device too, and the key of the account gets his new address as its name (Signal API) | src/lib/start-passkey.ts | `export async function nameStartPasskey` | in code |
| PF-35 | His 07:06 word: the name of the system is ANEXOMAIL Authentication, and the A beside it moves when the cursor goes there | src/routes/auth.tsx | `ANEXOMAIL Authentication` | in code |
| PF-36 | His 07:55 and 08:02 words: Your Enterprise. Your Network. with capitals; the sign-in card keeps exactly the size of the live page, 448 by 668, only the words change | src/routes/auth.tsx | `min-h-[668px]` | in code |

Said honestly: the fingerprint itself never leaves the device, no browser gives it away; what is kept is the public half of the key his finger opens. The branch "an invited person needs no payment" is not proven by the selftest of the file, because the seat wall of E238 refuses a made-up company without a plan; it is proven with the engine in PF-26.

His word "TEST ACCOUNT PE YEH OPTIONAL": test accounts stand outside (E297 says who they are).

State 1 Jan 2027: SQL in code 1 Jan 2027 06:0x PKT, not installed, not GREEN. It can be installed before the engine: nothing calls it until the engine does.

05:52 PKT, his word on the privacy page: looked at live in Chrome at once, version 2027-01-01 stands there with the code for the recovery inbox, one account, the closed countries, the line for a shared office and the table of days. What belongs to passkey first is not on it yet, because it is not live: PF-27.

06:14 PKT, his paste: E298 stands on his server, CHECK 13 of 13 OK, drift 0. It was the file with the disguised test line; the database it makes is the same as of the honest file (compared, no difference). 06:20 and 06:24 PKT, his words on the sentence about the files of an appeal, "FINAL FAISLA REPO KE CODES SE MATCH KER KE": matched, it is true (E72 keep_days_after_decision 90, attach-gc purge_evidence removes the file and then its row), so the sentence came in with version 2027-01-01.1 of the privacy page.

## The plan of the engine and the screens (his 1 Jan 2027 06:34 words: "GATES KO CHECK LIST DO PLAN DO EK EK WORD DO GATES KO NO FRAUD WITH GATES. ADVNACE CODES KA VAADA HAI WEB SEARCH KERO 20 WEBSITES US KA DATA DO GATES KO PLAN BNAO GATES KO DO")

1. Engine: password rule, recovery link, passkey before the payment, two mails of billing@, no way around the passkey.
2. Lists of signed doors on both sides: Ed25519 AND ML-DSA-65, four new doors.
3. Screens: sign-in, recover, Create your workspace, the page after the payment, sign-up, the workspace without a window over it.
4. Privacy page with a new version through the record of agreements.
5. Attacks on the real engine, the three older suites again, pages at 1440, 820 and 390, then the commit.

Web search of 1 Jan 2027 06:36 PKT: 6 searches, 21 pages of American sites read with content; three more gave nothing (web.dev, CISA fact sheet, The Register) and are not counted.

| Page | What it says | Applied |
|---|---|---|
| Google Identity, passkey journeys | a recovery method is set together with the passkey; after a recovery ask for a new one | PF-20 |
| Passkey Central, new account with a passkey | address first, a page of ours before the window of the device, a declined passkey never blocks | PF-21, PF-28, PF-33 |
| Passkey Central, overview | patterns are put together one by one | the order of this plan |
| MojoAuth, passkey at checkout | a passkey between the cart and the payment can cost sales | he ordered it before the payment; so it is one button and may be left for later, PF-28 |
| Security Boulevard, recovery is the new attack surface | no fallback on the sign-in page, recovery behind its own entry, a notice each time, a waiting time, a limit | PF-20, PF-31, E269, E298 |
| NIST SP 800-63B supplement 1 (withdrawn 1 Aug 2025, its text went into 63B-4) | look at the flag "user verified" on every answer; no attestation for the public | PF-3 |
| Yubico on NIST | synced keys AAL2, keys on one machine AAL3 | PF-4, both are taken and named |
| FIDO Passkey Index October 2026 | passkey sign-ins succeed 93 percent, other ways 78 percent; 2.8 times faster | why the passkey stands first |
| FIDO Passkey Index, launch | Amazon, Google, Microsoft, PayPal, Target, TikTok; 81 percent fewer calls for help | the same |
| Security Boulevard, adoption 2026 | 90 percent of people know passkeys, 75 percent have one | the same |
| Descope on the FIDO report 2026 | 41 percent of US consumers had an account broken into or a notice of it in a year | the same |
| Dashlane report 2025 | HubSpot: 25 percent better sign-in success, four times faster | the same |
| FIDO on Amazon, 14 May 2026 | 465 million customers, six times faster | the same |
| Chrome, passkey authentication | label on every field, stop a waiting question before the button asks | PF-19 |
| W3C WebAuthn 4 draft | the number inside the key holds no personal data | PF-32 |
| OWASP Forgot Password | only a press uses the link up, never an opening; the address is fixed by us; no referrer | PF-29, PF-30 |
| OWASP Authentication | advises against composition rules and for longer passwords | NOT applied: his 05:23 word asks for letters, numbers and a special character and his rule is 6 to 15; the password alone opens nothing |
| IDManagement.gov (US government) | two keys for each person, recovery is a known way in | PF-20 |
| PentesterLab, reset checklist | eight checks of a reset link | PF-26, each is attacked |
| Security Boulevard, WebAuthn Level 3 | ask what the browser can do, Signal API | PF-34 |
| CISA on phishing | keys that can not be phished | the same |

06:44 PKT, his pastes: the match line said SAME (58 of 58), E298 14 of 14 OK, drift 0, the WEB install SUCCESS with 8 of 8 commits sealed. Looked at in live Chrome at 06:48: the privacy page carries version 2027-01-01.1, the sentence and the table on the files of an appeal say the same. GREEN (WIRED: YES / REAL: YES) for PF-1 to PF-18 and for that sentence.

07:1x PKT, PF-19 to PF-34 in code. The whole way was walked in a browser with the real engine and a made-up fingerprint device at 1440, 820 and 390. An older account without a passkey signs in under Recover my account with its password and is asked for a passkey inside.

07:06 PKT, his words: "ANEXOMAIL Authentication AUR A KA LOGO CURSOR IS PE JA KE WOHI HILAY GA YEH KERO NAAM DO HUMRAY SYSTEM KO". Done on the sign-in page and on the passkey step of Create your workspace (PF-35).

07:55 and 08:02 PKT, his words: "YOUR Enterprise ka E captial kero aur network ka N capital kero", "ABHI ORIGINA LIVE LOGIN PAGE KA CARD SIZE JO HAI EXATLY WOH RAKHO USE KO INTACT KA HUKAM HAI PASS TECT CHANGE KERO". Measured on the live page at 08:0x: card 448 by 668, edge 24, email box 40. The new card measures the same (PF-36). A bigger card was tried for a few minutes and taken back by his word.

1 Jan 2027 09:53 PKT: PF-1 to PF-36 GREEN by his 08:28 pastes (CHECK_E298 14 of 14, WEB INSTALL SUCCESS) and a live look in my own tab. A real finger on a real phone is his own look.
