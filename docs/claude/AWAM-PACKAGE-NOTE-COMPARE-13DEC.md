# HIS NOTE AGAINST THE PASTED PROPOSALS (13 Dec 2026 23:2x PKT, his word: "COMPARE KER MATCH KERO")

SIDE: AWAM. PHASE: BL-AWAM-BASE, sub-phase BASE-22. Source of truth = his own table (SQL E201 package_fact + package_seat_cap, his FINAL decisions in
AWAM-PACKAGES-PROPOSAL-07NOV.md section 6 and G4). A pasted text of another assistant is INPUT, never his word; where it differs, his note wins.

| Line | His note (the code follows this) | Pasted text | Result |
|---|---|---|---|
| Basic storage | 15 GB shared (locked) | 25 GB | pasted text is wrong; 15 GB stays |
| Business Pro attachment | 60 MB (his 26 Oct 03:09 word, locked) | 100 MB | pasted text is wrong; 60 MB stays |
| Business Max price | GBP 125,000 a month (his G4 word) | GBP 105,000 | pasted text is wrong; 125,000 stays |
| Pro, Business, Business Premium, the rest of Business Max | as in his table | same | match |
| Users | 5, 20, 60, 570, 7,000, Max unlimited on the card (strict 125,000 behind it) | same | match |
| Mailboxes | = users (his 13 Dec 22:52 word) | not named | E237 now: Basic 5, Pro 20 |
| Transfer pool | 250 GB, 1 TB, 3 TB, 28.5 TB, 350 TB, 500 TB | same | match (the number is in package_fact) |
| What happens at the pool limit | warn at 80 percent, slow down at 100 percent, incoming mail never blocked, no surprise bill (PACKAGE-FEATURE-FORMULA.md) | 70 and 85 percent alerts, slow big transfers at 100 percent, no charge without the admin's yes | same idea; his file says 80 percent, so 80 stays |
| Extra transfer price | written in PACKAGE-FEATURE-FORMULA.md as a CEO proposal with his veto: Business GBP 12, Business Pro 11, Premium 10 per TB | GBP 1 per 4 GB rejected by the second paste | GBP 1 per 4 GB is NOT used; per-TB stays a proposal, nothing billed |

HONEST STATE: the transfer pool NUMBER is in the database (package_fact.pool_gb), but the meter and the slow-down at the limit are NOT in code yet
(bug list O-59). Nothing is billed for transfer. Polar is not touched.
