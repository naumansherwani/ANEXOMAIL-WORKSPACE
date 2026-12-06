# REAL ACCOUNT METHOD (his 21 Nov 2026 10:41: "yeh real hai ... database se supabase bante hain, tareeka repo ke andar hai, woh tareeka gold codes main save kero")
Saved 21 Nov 2026 10:44 PKT. These are the ONLY ways accounts are made, all with the password TYPED ON HIS SERVER (never chat, never a file, never argv).

## 1. Admin Desk owner (admindesk@anexomail.com) - Desk's own table, NOT Supabase auth
- Table: desk.fadm_owner (AD1), pw_hash = ARGON2ID only (CHECK pw_hash LIKE '$argon2id$%').
- Script: admin-desk/scripts/desk-owner.sh. Reads password twice with read -s, `anexomail-desk hashpw` (admin-desk/server/src/auth.rs, argon2id m=64MiB t=3 p=1) turns stdin into a hash, psql inserts via /etc/anexomail-desk/db.env, one ledger line. Env: OWNER_EMAIL, OWNER_NAME, OWNER_ROLE.
- Line: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:admin-desk/scripts/desk-owner.sh)

## 2. Company addresses are ALIASES (his 21 Nov 10:52 word), NOT customer accounts
hello@, moveyourbusiness@, resolved@, billing@, noreply@, leo@, postmaster@, abuse@, dmarc@, naumansherwani.founder@ and admindesk@ are his OWN company's aliases. They are NOT made by the E28 customer signup seed (that was my mistake, script desk-business-account.sh removed 10:5x). How they exist today = read-only look first: admin-desk/scripts/desk-alias-look.sh, then his word.

## Isolation
The Desk binary never reads auth.users or any awam table. Account 2 is awam data made by awam's own seed.

## 3. Replace the sign-in address of the SAME owner row (6 Dec 2026, BL-R3A0-MIGRATE MIG-23, his word: only the email is replaced, the password is typed twice on the server)
- Why not desk-owner.sh: it would make a NEW owner row for a new address and lose the passkeys, sessions, level and ledger identity. A preserved copy of the gold code is codes/GOLD-desk-owner.sh.
- SQL: AD65 (door desk.fadm_owner_email_set, installer only, append-only record desk.fadm_owner_email_change). Script: admin-desk/scripts/desk-owner-email.sh (password twice, ARGON2ID, one transaction, safe to run twice).
- Line: git -C /opt/anexomail-web fetch -q origin main && bash <(git -C /opt/anexomail-web show origin/main:admin-desk/scripts/desk-owner-email.sh)

## 4. THE WHOLE METHOD IN ONE PLACE, PRESERVED BY HIS WORD (6 Dec 2026: "naya email address database se banana aur phir server pe password banana, yeh sab tareeqa preserve kero"; proven by his real sign-in the same day)
Order, always: (a) the ADDRESS is made or replaced INSIDE THE DATABASE by an installer-only SQL door (AD65 desk.fadm_owner_email_set, same owner row, append-only record, ledger line); (b) the PASSWORD is typed TWICE ON HIS SERVER by his hands (desk-owner-email.sh: no echo, `anexomail-desk hashpw` ARGON2ID, one transaction, never printed, never in a file, never in argv); (c) the DISPLAY NAME of the row is set by desk-owner-name.sh (no password; shows Command Head, never Admin Desk); (d) he signs in on commandcenteros.anexomail.com/adminlogin; (e) Claude looks live in Chrome.
- Lines (each alone, from origin/main): scripts/desk-owner-email.sh, scripts/desk-owner-name.sh. A brand-new account still uses the gold code desk-owner.sh (codes/GOLD-desk-owner.sh). Never invent a name or address he did not give.
