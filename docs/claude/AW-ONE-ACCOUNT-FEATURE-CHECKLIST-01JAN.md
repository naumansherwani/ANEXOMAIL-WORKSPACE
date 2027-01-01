# AW-ONE-ACCOUNT, one person, one account, and the stamp of "I agree" (SIDE: AWAM, every package; order row 3c.3d-2)

His words, 1 Jan 2027 03:15: "FAISLA TUMHRA HOGA AKHRI MUJHE BUS DUAL ACCOUNT SE ROKHNA HAI", "MERE PACKAGE CREATE YOUR WORKSPACE MAIN NAHI TA HAI I AGREE WITH PRIVACY POLICIES TERMS ANC CONDITIONS AUR YEH STAMP HOJAYE DATA BASE KE VAULT MAIN SAVE HO JAYE JAISE BAKI KERTE HAIN". 03:25: "KI BHI FAKE AACOUNTS BANYE GA USE KI HASHES SIGNATURES KO MATCH KIYA JAYE GA KYUN KE HER USER TEN FINGERS LENA MUSHKIL HAI LEKIN YEH ABUSE ROKNA BHI HAI TOH IS KE LOOPHOLES TUM EK ENGINER CHIEF BAN KE FAISLA KERNA HAI". 04:17: "ANEXOMAIL KE SYSTEM KO TUM ENGINER KI TARAH DESIGN KERO JO LOHA HOGA", "HACKER KI TARAH SYSTEM PE ATTACKER JO KE LEVEL 10 HEARDEST LEVEL ATTCAKS HO". 05:02: "IS KI SQL DUNIYA KI SAB SE HARDEST BANA DO IS MAIN OLD SQL KE SAATH CONNECT KERO LEKIN DATABASE MAIN CONNECT KERNE SE CONFUSION NAHI PAIDA HO".

Technology: WebTransport primary, HTTP/3 fallback for the doors; Rust + Tokio + Axum the engine; PostgreSQL walls; HMAC-SHA-256 for addresses and codes; SHA-256 AND SHA-512 chains; Ed25519 AND ML-DSA-65 on every answer; the browser kernel checks them.

Web search, 4 pages read: Fingerprint and cside on many accounts of one person; Ironclad on click agreements; OWASP OAT-019. Applied in OA-1, OA-3, OA-8, OA-14 and OA-16.

Joined to the older SQL, and nothing of it is written a second time: E42 (devices), E66 and E70 (signals and blocked people), E224 (roles), E225 (install record), E233 and E269 (sign-in), E295 (card to account), E296 (closed countries). Tried beside E290 to E296: their own checks answer as before.

| Line | What | File | In the code |
|---|---|---|---|
| OA-1 | One question decides a sign-up: same device key, same recovery address, same sign-up running now | docs/cursor-work/sql/E297_one_account.sql | `one_ask297` |
| OA-2 | One recovery address belongs to one account, whatever door writes it: a wall on the table itself | docs/cursor-work/sql/E297_one_account.sql | `aa_one297` |
| OA-3 | The recovery inbox is proved with a code of six digits before the account is made | docs/cursor-work/sql/E297_one_account.sql | `one_code_new297` |
| OA-4 | The engine sends the code and never writes it in its log; only a keyed hash is kept | server/rust/acctx_glue.rs | `fn code_hash(` |
| OA-5 | A new code can be asked for; the old one ends | server/rust/acctx_glue.rs | `input.get("new_code")` |
| OA-6 | Two sign-ups of the same person in one moment: the second waits | docs/cursor-work/sql/E297_one_account.sql | `one_claims297` |
| OA-7 | People a company invites are exempt, and an admin can make team accounts | docs/cursor-work/sql/E297_one_account.sql | `one_invite297` |
| OA-8 | A browser that only looks alike is marked and never refused | docs/cursor-work/sql/E297_one_account.sql | `one_alike297` |
| OA-9 | An account made past our sign-up does not come in, by password, link or social button | server/rust/signx_glue.rs | `one_known297` |
| OA-10 | A changed recovery inbox is proved too, and nobody writes down the address of a stranger | server/rust/acctx_glue.rs | `one_move297` |
| OA-11 | No more than three new companies a day on one owner | docs/cursor-work/sql/E297_one_account.sql | `one_spaces297` |
| OA-12 | Refusals are counted for each day, without a name or an address | docs/cursor-work/sql/E297_one_account.sql | `one_count297` |
| OA-13 | The texts of terms and privacy stand in the database with version, SHA-256 AND SHA-512, chained | docs/cursor-work/sql/E297_one_account.sql | `agree_docs297` |
| OA-14 | The stamp of I agree: who, when, which version, both hashes, chained, never changed | docs/cursor-work/sql/E297_one_account.sql | `agree_stamp297` |
| OA-15 | The database shows that every stamp and every text is whole | docs/cursor-work/sql/E297_one_account.sql | `agree_verify297` |
| OA-16 | Create your workspace has the box; it is never ticked for him | src/routes/create-workspace.tsx | `<AgreeBox id="cw-agree"` |
| OA-17 | No payment page without his yes | server/rust/startx_glue.rs | `agree_visit_ok297` |
| OA-18 | The sign-up has the box, and the yes goes with the sign-up | src/routes/auth.tsx | `agree: await agreedNow()` |
| OA-19 | The page Terms of use; its text is the text in the database, letter for letter | src/routes/terms.tsx | `POLICIES.terms` |
| OA-20 | His three points of 03:15 on the privacy page: the line for a shared office, bold points, the table how long we keep it | src/lib/policies/policy-text.json | `an unverified device used to reach 3 or more accounts` |
| OA-21 | Once a day the heads of the record and the refusals become one line | server/rust/startx_glue.rs | `one_day297` |
| OA-22 | The owner of the database can not open a right or a wall without the guard | docs/cursor-work/sql/E297_one_account.sql | `one_ddl_guard297` |
| OA-23 | 81 attacks on the real engine, sealed with the hashes of every file they tried | docs/cursor-work/server/one-attack/hack.py | `ATTACKS` |
| OA-24 | The answers of the payment page, the invoices and the integrations are signed and checked; seventeen were not | server/rust/ansign_core.rs | `/rpc/billing.guestIntent` |
| OA-25 | The count behind the footer sees a door also when its name stands in a variable | docs/cursor-work/server/footer-truth.py | `def named_doors(` |
| OA-26 | The same file run again in the database editor is taken, whatever line ends the browser keeps | docs/cursor-work/sql/E297_one_account.sql | `the text is the same text` |

Honest limits: another computer, another recovery inbox and another card together can not be recognised with certainty; no company can. The Terms name no legal company, no governing law and no limit of liability, because nobody gave them; a lawyer has to read the page.

Order of install: the SQL line FIRST, then the WEB line. Without E297 the new engine pauses new sign-ups and says so.

State 1 Jan 2027 05:39 PKT: GREEN (WIRED: YES / REAL: YES). His 05:39 pastes: SQL E297 11 of 11 OK, drift 0, both texts on record; WEB INSTALL SUCCESS, src same=1005, engine a4c027af8444. Live Chrome 05:42: the box stands on Create your workspace and is not ticked, /terms and /privacy answer 200, the text of the page has the same SHA-256 as the text in his database. Not seen live: a whole sign-up, because no account is made on the live site without his word.

OA-26: the same file run a second time in the database editor of his browser was refused (his 05:39 words). Cause: that editor keeps other line ends, so the same text looked like another text. Cured 1 Jan 2027 05:5x PKT in agree_publish297; the sandbox now makes that run for every SQL file before its receipt.
