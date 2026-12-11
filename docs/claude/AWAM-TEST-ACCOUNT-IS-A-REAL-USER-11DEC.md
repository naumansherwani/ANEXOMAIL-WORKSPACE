# A TEST ACCOUNT IS A REAL USER (his word, 11 Dec 2026 20:24 and 20:37 PKT, STANDING, for every Claude after every compaction)

His words: "Mock data and fake data I hate. This test account was made out of a real account. When a user makes an account he finds everything EMPTY and a WORKING LIVE WIRE; the user fills it with his own data."
And: "TREAT THE TEST ACCOUNT AS A REAL USER'S ACCOUNT. The ONLY difference is that it logs in without paying. Everything else is the same as a real user. Lock this mindset in the repo."

## THE RULE
1. A test account (business.max.test, business.premium.test and the older test names) is a real user's account in every respect. It has NO special screen, NO special code path, NO sample numbers, NO seeded rows, NO "demo company". What it shows is exactly what a new real user of that package sees: an EMPTY workspace and a live, working wire. The user brings the data.
2. NEVER create fake, mock, sample or "proof" rows in a test account (or in any company) to make a screen, a proof or a test look alive. A proof that needs data waits for real use, or uses a scratch database that is thrown away, never his live database.
3. A problem seen on a test account is a problem for every real user of that package: it is fixed in the product, never worked around for the test account.
4. The look of an empty state is the real design of the empty state (plain words, a clear next step), never filled with invented content.

## THE ONLY DIFFERENCES (read in the repo on 11 Dec 2026; each one is written so it can be compared with the code)
- **No payment.** The account is activated by the entitlement written by the E28 seed and SQL E221 (activate_contract_account) instead of a payment (Business Max and Business Premium are sold by contract).
- **Passkey step skipped (his word needed if it should change).** SQL E76 wall 3 and server/rust/passkey_glue.rs (auth.passkey.status) mark a REGISTERED test account as exempt from the passkey requirement, because the test accounts sign in with email and password. This is a second difference from a real user; it is written here so it is not a surprise. If he wants test accounts to sign in with a passkey like everybody, the exemption is removed and he registers a passkey on them (his hands).
- **Invisible to the user, needed for honest numbers:** the account class "test" keeps these accounts out of money and census numbers (SQL E76, E222, E223: real_customer_accounts, real_revenue_accounts, real_plan_counts222). No screen of the user shows this.
Anything else that treats a test account differently is a BUG to remove, not a feature.

## WHAT THIS MEANS FOR WORK
- Live checks of Org, signed heads, receipts and the like use REAL actions by a real person (his own use of the test account), or a scratch database in the sandbox. The sandbox is where rolled-back selftests and end-to-end tests with throw-away data live.
- Claude does not click write buttons in his test account and does not seed it. Read-only looks only, unless he asks for an action.
- New code never branches on "is this a test account" for behaviour the user can see. Counting and money walls are the only allowed uses (listed above).
- A read-only PROOF line that says "nothing to show yet, no real action has happened" is the honest answer. Showing something made up is never allowed.

Related files: docs/claude/AWAM-TEST-ACCOUNT-WAY-10DEC.md (how the accounts are made), docs/claude/AWAM-MAX-TABLE-11DEC.md (Max rules), docs/claude/AWAM-PHASE-ORDER-10DEC.md (order), docs/cursor-work/server/org-heads-proof.sh (the read-only proof that says so).

## DECISION (11 Dec 2026 21:0x PKT, his words: "BUSINESS MAX TEST HI KO REAL CONSIDER KERNA HAI FASILA TUMHARA HAI")
The two test accounts STAY class "test" in the database and are treated as real users everywhere a person can see. Reason: if they were class "real" their zero rows would be counted in customer numbers and, one day, any real action of his in them (a paid test, a break-glass grant) would sit inside the money and census numbers that real customers are judged by; the class is only a label for the numbers, the screens never read it. What a real signup gets: an empty workspace and a live wire, no sample rows, no seed (checked in the code: the dashboard, mail, people and calendar sources say "no mock" in their own headers, and the seed script max-account.sh creates only the account, its company name and its entitlement). A real user can never get the test treatment: the class comes from the registry (register_test_account) and the reserved-name wall of SQL E76, so only an address he registered himself can be "test"; the read-only look class-wall-look.sh (section 4) proves the classes on the live database.
## LIVE LOOK 11 Dec 2026 21:0x PKT (own Chrome tab, read only, nothing clicked that writes)
Dashboard (all zeros, "Nothing scheduled", Joined event = the real sign-up of the account itself), Mail (empty inbox, own address, the import offer), People ("No people yet"), Calendar ("Your calendar is clear"), Analytics (zeros), Domains (0 domains, own domain waiting to be connected, 0 of 3 mailboxes), Org Members (one row, the owner). NO mock, sample or seeded row anywhere. The wall messages on Work, CRM and Safety are logged in the AW-LIMITS register (docs/claude/AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md).
