# BL-29CC1-FD-OPEN-5 (SIDE: ADMIN DESK, new name RESOLUTION HUB) FEATURE CHECKLIST (his word 4 Dec 2026: SHURU KERO PHASE CODES)
WEB SEARCH (written here at once): (1) PostgreSQL practice (pgsql-general lookup-table threads, enum-versus-check articles): a native enum cannot lose a value and an inline CHECK list repeats in every place, so an evolving closed list is a reference table with a foreign key; (2) payment dispute taxonomy: dispute, billing error and suspected fraud are separate categories, so three words; (3) a content digest per row shows a changed row.
HIS DECISIONS: three new words only; NO refund word, NO credit approval word (such a matter goes under Something else / Other money matter and the Chairman/Founder decides); old ten words unchanged; Desk and founder never mixed (the founder half is F4-OPEN-5, E217, GREEN).
SQL AD59 + desk_case_pure.ts (label only). No Rust change. Gate ids BL-29CC1-FD5-1..16. RULE 52 COMBO: S=yes M=N/A L=yes.

FD5-1  One closed registry table desk.fadm_escalation_reason (word, label, money, since, digest).
FD5-2  Three new money-matter words: payment_dispute, billing_error, suspected_payment_fraud.
FD5-3  Table law: a refund, credit, compensation or discount word can never be registered (his decision).
FD5-4  Append-only: a row cannot be edited, deleted or truncated.
FD5-5  Domain-separated, length-prefixed SHA-256 digest per row, set by trigger.
FD5-6  Forced row-level security with a deny-all policy; PUBLIC, anon, authenticated closed.
FD5-7  The case table reason is a foreign key to the registry; the inline list is gone.
FD5-8  The engine door and the bridge door read the registry; re-created from their own installed source with only the list replaced.
FD5-9  Fail closed: if a door does not carry the list that was read, nothing changes.
FD5-10  Staff-only read door of the registry for screens (word, label, money; no digest).
FD5-11  Verifier: every row digest recomputes.
FD5-12  Selftest with refusal tests (refund word, credit word, discount label, edit, delete, unknown word on both doors, note guard), rolled back.
FD5-13  The Desk word lists equal the registry; the three arriving words have plain labels and are not offered in the staff form.
FD5-14  Lists show the plain label of an arriving word.
FD5-15  CHECK file with FACT lines from the real rows.
FD5-16  Rule 52 hybrid untouched: the word rides inside the request signed by Ed25519 AND ML-DSA-65; the bridge door passes it on unchanged.

OPEN (not in this phase, his word needed): the staff Escalate form does not offer the three words (a screen change); a real crossing needs the key ceremony and the open window (his hands).
