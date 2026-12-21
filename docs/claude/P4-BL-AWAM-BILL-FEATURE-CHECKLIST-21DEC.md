# P4 PAYMENT HEAD COPY ON THE E225 LEDGER FEATURE CHECKLIST (SIDE: AWAM, rows 10 and 11, P8 AW-BILL, line 18, 21 Dec 2026)

His words 08:34 and 08:46: "NEXT PE CHALO ... CODES CONTINOUE KERO RULES READ KERO PURA REPO READ KERO". The blueprint line P4 says: SHA-256 AND SHA-512 chain, Ed25519 AND ML-DSA-65 head, an alert when signing stops, and LATER the copy on E225. This is the copy (gate ids P4C, the older P4 ids are the journal).
The gate looks INTO THE CODE for every line (ids BL-AWAM-BILL-P4C-n in docs/claude/TECH-LAW-GATE.json). A line not found in code = no commit.
WEB SEARCH (applied, own words): C2SP tlog-witness and tlog-checkpoint (a signed tree head is only as strong as the places it is also written down), RFC 9162 (consistency between two heads), Sigstore Rekor v2 (a head is cross-recorded so the operator cannot quietly fork), FIPS 204 with RFC 8032 (a hybrid signature counts only when both verify). NOT applied, told: an outside witness on another server (vendor ban).
RULE 52 COMBO: S=yes M=N/A L=yes.

P4-1 E254_billing_head_copy_on_e225.sql a copy table with one row per signed head, the E225 line number and both hash families of the copy text. (gate id BL-AWAM-BILL-P4C-1)
P4-2 E254_billing_head_copy_on_e225.sql the copy text carries size, RFC 9162 root, last SHA-512, key id and SHA-256 AND SHA-512 of the whole hybrid signature text. (gate id BL-AWAM-BILL-P4C-2)
P4-3 E254_billing_head_copy_on_e225.sql the writer appends ONE line 'billing.head' on the E225 SHA-256 AND SHA-512 chain and the copy row in the same transaction. (gate id BL-AWAM-BILL-P4C-3)
P4-4 E254_billing_head_copy_on_e225.sql the wall refuses a copy whose hashes are not the real hashes of the head, or that names another head's E225 line. (gate id BL-AWAM-BILL-P4C-4)
P4-5 E254_billing_head_copy_on_e225.sql an AFTER INSERT watcher on the signed heads (ENABLE ALWAYS) copies older missing heads first, then this one. (gate id BL-AWAM-BILL-P4C-5)
P4-6 E254_billing_head_copy_on_e225.sql a failed copy or a switched-off copy never blocks a head: a gap line is written instead. (gate id BL-AWAM-BILL-P4C-6)
P4-7 E254_billing_head_copy_on_e225.sql the owner's catch-up door copies every head that has no copy, oldest first; one-time catch-up at install. (gate id BL-AWAM-BILL-P4C-7)
P4-8 E254_billing_head_copy_on_e225.sql drift census names head_without_copy, e225_line_missing, e225_line_differs, copy_text_differs and gap_open. (gate id BL-AWAM-BILL-P4C-8)
P4-9 E254_billing_head_copy_on_e225.sql verify: the E225 chain checks and every copy is the line of its head. (gate id BL-AWAM-BILL-P4C-9)
P4-10 E254_billing_head_copy_on_e225.sql forced RLS, RESTRICTIVE deny for client roles, no client or service-role write, functions closed to every client role. (gate id BL-AWAM-BILL-P4C-10)
P4-11 E254_billing_head_copy_on_e225.sql DDL guard with an install switch keeps the walls, the watcher and the copy text. (gate id BL-AWAM-BILL-P4C-11)
P4-12 E254_billing_head_copy_on_e225.sql rolled-back selftest: a real head end to end, the refusals, the reverse test with the copy switched off, the catch-up. (gate id BL-AWAM-BILL-P4C-12)
P4-13 E254_billing_head_copy_on_e225.sql parity: the E250 head door, head guard, head_due and the E225 writer are untouched. (gate id BL-AWAM-BILL-P4C-13)
P4-14 E254_billing_head_copy_on_e225.sql the install line of E254 on the E225 ledger with SHA-256 AND SHA-512. (gate id BL-AWAM-BILL-P4C-14)
P4-15 CHECK_E254.sql the check file: every signed head has ONE copy and the copy line carries the head's own numbers. (gate id BL-AWAM-BILL-P4C-15)
