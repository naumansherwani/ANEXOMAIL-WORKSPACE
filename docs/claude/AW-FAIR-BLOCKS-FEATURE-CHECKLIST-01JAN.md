# AW-FAIR-BLOCKS, the list in the code (SIDE: AWAM, every package; order row 3c.3d-4)

His words, 1 Jan 2027 06:54 PKT: "IS MAIN SE KYA LOOPHOLES HAI YA NAHI HAI FINAL FASILA TUM KERO GAY AGAR HAI TOH FIX KER DO. EK EK LINE READ KERO"; 07:50 PKT: "SAB FAISLAY PE HAAN HAI JO ANEXOMAIL KE INTEREST MAIN BEST HAI WOH KERO".

The reasons stand in docs/claude/AW-FAIR-BLOCKS-PLAN-01JAN.md. FB-13 waits for his legal company name; FB-14 was no fault.

Technology: WebTransport primary, HTTP/3 fallback for the doors; Rust + Tokio + Axum the engine; PostgreSQL walls; SHA-256 AND SHA-512 over evidence and record; Ed25519 AND ML-DSA-65 on every answer.

Web search, 2 pages read: GDPR article 22, Digital Services Act article 20. Applied in FB-1, FB-2, FB-15, FB-16 and FB-18.

SQL: docs/cursor-work/sql/E299_fair_blocks.sql, CHECK_E299.sql (14 rows).

| Line | What | File | In the code | State |
|---|---|---|---|---|
| FB-1 | Every block can be appealed, and an accepted appeal lifts it | docs/cursor-work/sql/E299_fair_blocks.sql | `new.appealable := true;` | in code |
| FB-2 | Permanent only with a person and written evidence | docs/cursor-work/sql/E299_fair_blocks.sql | `create or replace function public.fair_permanent299(` | in code |
| FB-3 | We are warned on day 7, 14 and 25; on day 30 the person gets a mail | server/rust/startx_glue.rs | `fair_mail_due299` | in code |
| FB-4 | Shared computers, networks and company devices can ask for a review | src/lib/policies/policy-text.json | `shared computers, shared networks, organisation-managed devices` | in code |
| FB-5 | Taking back an own device blocks nobody | docs/cursor-work/sql/E299_fair_blocks.sql | `taking back an own device blocks nobody` | in code |
| FB-6 | The limits of the first week end with a confirmed payment | src/lib/policies/policy-text.json | `or immediately when your payment is confirmed.` | in code |
| FB-7 | Privacy browsers are looked at at sign-up only | src/lib/policies/policy-text.json | `This is looked at when you sign up, not each time you sign in.` | in code |
| FB-8 | The reminder of the last day comes for every time to download | docs/cursor-work/sql/E299_fair_blocks.sql | `interval ''25 hours'') -- fair299` | in code |
| FB-9 | Pseudonymised security identifiers | src/lib/policies/policy-text.json | `pseudonymised security identifier` | in code |
| FB-10 | None of the checks reads the mail | src/lib/policies/policy-text.json | `none of these checks reads the content of your mail` | in code |
| FB-11 | Clock and address ending prove no place | src/lib/policies/policy-text.json | `neither of them proves where you are` | in code |
| FB-12 | Longer than the table only by law, with the reason written | src/lib/policies/policy-text.json | `The reason, the person who decided and the end date are written down first.` | in code |
| FB-15 | An appeal stops the deletion | docs/cursor-work/sql/E299_fair_blocks.sql | `create or replace function public.fair_settle299(` | in code |
| FB-16 | A held person can ask for a review on the sign-in page | src/components/auth/SignupReview.tsx | `held = false` | in code |
| FB-17 | A right passkey on a held account is told why | server/rust/passkey_glue.rs | `return Err("account_pending".into());` | in code |
| FB-18 | The decision is told with its reason | server/rust/startx_core.rs | `if kind == "review_no"` | in code |
