
# Basic and Pro look, checklist (16 Dec 2026)

SIDE: AWAM. Phase BL-AWAM-BPS (under the original P10 AW-PREM look line, no new number).

His word, 16 Dec 2026 03:44 PKT: koi bhi loophole mile auto fix kero; pehle Basic aur Pro ko GREEN karenge kyunke in ke colours alag hain aur un mein yeh demo v2 banega; phir Business aur Business Pro ko GREEN karenge jin ke colours same hain; v2 demo ke codes likho Basic aur Pro ke hisab se.

| Line | What | Gate id | State |
|---|---|---|---|
| BPS-1 | Only Basic and Pro wear the look (isBasicProSkin) | BL-AWAM-BPS-1 | in code |
| BPS-2 | An account with no plan yet ("Choose your plan") keeps the plain look | BL-AWAM-BPS-2 | in code |
| BPS-3 | Basic its own line #3B82F6 > #60A5FA > #BFDBFE and its own blue ground | BL-AWAM-BPS-3 | in code |
| BPS-4 | Pro its own line #8B5CF6 > #A78BFA > #DDD6FE and its own violet ground | BL-AWAM-BPS-4 | in code |
| BPS-5 | AppShell mounts BasicProSkin with one line, the attribute is put back on leave | BL-AWAM-BPS-5 | in code |
| BPS-6 | The coloured rail, phone and chat tiles (planTiled = tiled or basicProLook; the BSK line stays word for word) | BL-AWAM-BPS-6 | in code |
| BPS-7 | The greeting emoji art for Basic and Pro (the BSK and Max line stays word for word) | BL-AWAM-BPS-7 | in code |
| BPS-8 | Colours only, nothing moves, no technology word | BL-AWAM-BPS-8 | in code |

Same structure as the approved demo v2 and the Business look: static dark ground, soft corner and bottom glow, glass cards, the header's bottom line, coloured tiles. Only the colours are each package's own. No widget file, no word, no feature changed.

TESTED (16 Dec 2026): bun basic-pro + business + max + plan-surface + rpc 40 pass 0 fail; browser render of the real CSS at 390 and 1280: tokens applied (Basic #050B1C / #3B82F6, Pro #0B0619 / #8B5CF6), glass card, header line, tile 24 px, 0 animations, no sideways scroll.

GREEN only after his ONE WEB line and my live Chrome look of a Basic and a Pro account (the Pro account pro.buyer2 is signed in in his Chrome; a Basic account waits for his word on the test account name).

## 16 Dec 2026 04:16 PKT, his word: colours LOCKED from the colour demo (Pro = B, Basic = C)

- BPS-3 and BPS-4 RE-POINTED openly by his word (the check is as strict as before; it now looks for the locked line colours):
  Basic line #6366F1 / #A5B4FC / #E0E7FF, Pro line #3E7BFA / #8FB8FF / #E6EEFF. The rejected first draft stays only as history in the file header.
- BPS-9: Basic ground graphite #0E1014 / #14171D / #1C2130, glow 129,140,248 (gate BL-AWAM-BPS-9).
- BPS-10: Pro ground Hub navy #060B19 / #0A1730 / #0F3460, glow 120,170,255 (gate BL-AWAM-BPS-10).
- BPS-11, BPS-12: the ambient edge (src/lib/fx.ts PLAN_ORB) wears the locked line colours for Basic and Pro (gates BL-AWAM-BPS-11, 12).
- BPS-13: the colour demo is preserved word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-COLOURS-DEMO-APPROVED-PRESERVE-16DEC.html (sha 7bb287bcfbadf85f, never edited) (gate BL-AWAM-BPS-13).
- BPS-14: basic.test seed: the E24 name-lock left by E126 (reserved_handles reason 'deleted') is released ONLY for a registered test name of the script's list that has no account; system names and real names never (gate BL-AWAM-BPS-14).
- BPS-15: the seed is proven by the account itself (E28 quits with exit 0 when the address claim is refused) (gate BL-AWAM-BPS-15).
- BPS-16: the WEB line carries every FAIL line of the test-account step into the SHORT SUMMARY (gate BL-AWAM-BPS-16).

## 16 Dec 2026 04:4x PKT (his 04:29 WEB paste: Max and Premium "Invalid login credentials", basic.test "Email not confirmed")
- BPS-17: a registered test account of the max-account.sh list (E76 class test) with no confirmed email gets email_confirmed_at, the field E28 and the confirmation link set; real and non-test accounts never touched. Gate id BL-AWAM-BPS-17.
- BPS-18: the login proof tries the typed password ONLY on accounts whose password was set in this run; Max and Premium kept their earlier password, so they are skipped with a plain line (one new password for all: RESET=1). Gate id BL-AWAM-BPS-18.

## BPS-19 (16 Dec 2026 04:5x PKT, his 04:40 and 04:44 words: BASIC NAHI HUWA; LOOPHOLE HAI AUTOFIX KERO)
- BPS-19: my live Chrome look after his basic.test sign-in: data-axplan none, plain look, "Choose your plan", trial state none, address null. Cause: the auth row existed before the seed, so max-account.sh skipped E28 and the account had no profile kind, address, company or plan. Fix: docs/cursor-work/sql/seed-complete-test-account.sql (E28 steps 2-5 for the existing id, test names only, only while no plan entitlement, one transaction) run by max-account.sh. Gate id BL-AWAM-BPS-19.

## BPS-20 (16 Dec 2026, 04:5x PKT) — half-made account: the old name lock
- His WEB paste: `FAIL: basic.test@anexomail.com half-made account complete nahi hua (HANDLE NAHI MILA ...)`.
- Cause (read in code): E126 deleted the old basic.test with the E24 purge, which keeps `reserved_handles` reason `deleted`; max-account.sh releases that lock only when NO auth row exists, and basic.test's auth row exists, so the lock stayed and `trial_claim_address` answered `reserved_handle`.
- Fix: `seed-complete-test-account.sql` step 3 releases ONLY a `deleted` lock of this registered test name (is_test checked), ONLY when no other live trial row holds it; a `system` or any other lock is never touched; a refusal now prints its real reason and the lock reasons. Gate id BL-AWAM-BPS-20.
- Tested on a scratch database with the real claim function: `deleted` lock released and COMPLETED; second run ALREADY COMPLETE; real name refused; a `system` lock left untouched with `HANDLE NAHI MILA ( reserved_handle ; reserved_handles: system )`.

## GREEN 16 Dec 2026 05:0x PKT — the Basic look (option C) seen live (WIRED: YES / REAL: YES)
- His WEB paste: no FAIL line, DONE, build OK, /health 200, src same=686 differ=0.
- My own Chrome tab (read only, closed after; his tab untouched), basic.test signed in by him: body data-axplan basic, --background #0E1014, --primary #6366F1, h1 Workspace dashboard, plan card Basic, no "Choose your plan", no Data unavailable, no sideways scroll; /app/domains: "0 of 1 domain · Basic", "up to 1 domain · 5 mailboxes · aliases are free", Connect a domain.
- So BPS-1..20 are GREEN for Basic and Pro (Pro was seen live 04:5x). Road 1 for Basic (1 company domain) is live too, which closes the Basic half of O-66.
