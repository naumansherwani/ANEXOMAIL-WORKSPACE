# M2-BL-AWAMMOVEIN FEATURE CHECKLIST (21 Dec 2026)

Gate checklist of step M2 (the customer's Move-In page: Step N of 11). SIDE: AWAM. Rows 10 and 11, order 2 line 33. Nothing of the Hub is in it (the Hub card is M5, its own install, on his word). His word 21 Dec 2026 02:57 (capitals): write all 11 steps with every detail at the top of the repo and of CLAUDE.md, write the code without mixing, review it, give the steps to the gates strictly, and tell him only when all 11 are 100 percent GREEN. The steps with all their detail are in docs/claude/MOVE-IN-11-STEPS-21DEC.md.

M2-1 The customer page says Step N of 11 in plain English (his word 02:57). File: src/lib/movein-stage.ts. Gate id: BL-AWAMMOVEIN-M2-1.
M2-2 Step 0 (on hold or cancelled) shows the plain state word, never a number. File: src/lib/movein-stage.ts. Gate id: BL-AWAMMOVEIN-M2-2.
M2-3 A progress bar of eleven segments: done, one current, the rest to come. File: src/lib/movein-stage.ts. Gate id: BL-AWAMMOVEIN-M2-3.
M2-4 The page draws a stage only when it has the real shape: 11 in all, this one 0 to 11, a real title. File: src/lib/movein-stage.ts. Gate id: BL-AWAMMOVEIN-M2-4.
M2-5 The booked month or the place in the queue is said in one plain line. File: src/lib/movein-stage.ts. Gate id: BL-AWAMMOVEIN-M2-5.
M2-6 The Rust brain checks the shape of a step before it reaches a customer. File: server/rust/b5_core.rs. Gate id: BL-AWAMMOVEIN-M2-6.
M2-7 Who the next action belongs to is said in fixed plain words, an unknown value says nothing. File: server/rust/b5_core.rs. Gate id: BL-AWAMMOVEIN-M2-7.
M2-8 The progress count is computed in Rust, step 11 is complete only when nobody is waited on. File: server/rust/b5_core.rs. Gate id: BL-AWAMMOVEIN-M2-8.
M2-9 The Rust door movein.deal adds the stage block from the database function movein_stage251. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M2-9.
M2-10 The stage is attached only after the deal was proven to belong to the caller and the shape passed. File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M2-10.
M2-11 If E251 is missing the page has no stage block and the rest of the answer is unchanged (never a stop). File: server/rust/b5_glue.rs. Gate id: BL-AWAMMOVEIN-M2-11.
M2-12 The data type carries the stage and the old fallback route still type-checks without it. File: src/lib/movein.ts. Gate id: BL-AWAMMOVEIN-M2-12.
M2-13 The Move-In page shows the stage block only for a usable stage. File: src/routes/app.movein.tsx. Gate id: BL-AWAMMOVEIN-M2-13.
M2-14 The current step is announced to screen readers (aria-current step, WCAG current step indicated). File: src/routes/app.movein.tsx. Gate id: BL-AWAMMOVEIN-M2-14.
M2-15 The eleven segments are an ordered list with a label. File: src/routes/app.movein.tsx. Gate id: BL-AWAMMOVEIN-M2-15.
M2-16 Step 1 of 11 as data in the database map: Move-In booked (states LEAD, QUALIFIED). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-16.
M2-17 Step 2 of 11 as data in the database map: Your details (states SCOPE_REQUESTED, SCOPE_CONFIRMED). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-17.
M2-18 Step 3 of 11 as data in the database map: Written plan sent (states WRITTEN_PLAN_SENT). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-18.
M2-19 Step 4 of 11 as data in the database map: Plan accepted (states PLAN_ACCEPTED, DEPOSIT_INVOICED, DEPOSIT_PAID_50). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-19.
M2-20 Step 5 of 11 as data in the database map: Preparing / Ready to copy (states MIGRATION_PREP, PRECHECK_COMPLETE). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-20.
M2-21 Step 6 of 11 as data in the database map: Copying your mail (states DATA_COPY). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-21.
M2-22 Step 7 of 11 as data in the database map: Copy checked (states DATA_VERIFIED). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-22.
M2-23 Step 8 of 11 as data in the database map: Switch date set / Ready to switch (states CUTOVER_SCHEDULED, CUTOVER_READY). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-23.
M2-24 Step 9 of 11 as data in the database map: Switched (states CUTOVER_EXECUTED). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-24.
M2-25 Step 10 of 11 as data in the database map: Checked after the switch (states POST_CUTOVER_VERIFIED, FINAL_50_INVOICED, FINAL_50_PAID). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-25.
M2-26 Step 11 of 11 as data in the database map: Handed over / Complete (states HANDOVER_COMPLETE, CLOSED). File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-26.
M2-27 Step 1 of 11 next text for the customer: We confirm your booking and the planning call by email within one working day.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-27.
M2-28 Step 2 of 11 next text for the customer: Please answer the short questions about your mailboxes, your old provider and your date window.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-28.
M2-29 Step 3 of 11 next text for the customer: Please read the written plan and accept it, or ask us to change it.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-29.
M2-30 Step 4 of 11 next text for the customer: We prepare your new mailboxes. Nothing changes for your team yet.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-30.
M2-31 Step 5 of 11 next text for the customer: We create your mailboxes and check access to your old provider.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-31.
M2-32 Step 6 of 11 next text for the customer: Mail, folders, contacts and calendars are being copied. Your old mailbox keeps working.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-32.
M2-33 Step 7 of 11 next text for the customer: Every mailbox was counted and checked. We agree the switch date with you.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-33.
M2-34 Step 8 of 11 next text for the customer: Your switch is booked overnight in the window you chose.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-34.
M2-35 Step 9 of 11 next text for the customer: New mail now arrives in ANEXOMAIL. We are checking your domain records.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-35.
M2-36 Step 10 of 11 next text for the customer: Your domain records read green. We prepare your handover report.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-36.
M2-37 Step 11 of 11 next text for the customer: Your move is complete. The item-by-item move log is in your account.. File: docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql. Gate id: BL-AWAMMOVEIN-M2-37.
M2-38 A move paid in full shows ONE payment line, Paid in full, never two 50 percent legs (his 21 Dec 02:06 decision; found in the deep audit). File: src/lib/movein-stage.ts. Gate id: BL-AWAMMOVEIN-M2-38.

Web search (pages read 21 Dec 2026, own words): W3C WAI and the eBay and US Web Design System step indicators say the current step must be shown visually AND to a screen reader (aria-current step) and the steps belong in an ordered list; Google Workspace migration planning says the customer must always know the phase, what happens next and who acts, which is the next text and the waiting words here.

Rule 52: S = the 11 steps are DATA behind the E251 chain (SHA-256 AND SHA-512, installed and checked on his server); M = not applicable (no media); L = a wrong or missing step is never drawn (shape guard in Rust and in the screen), a missing E251 never stops the page, and the stage is read only after the deal is proven to be the caller's own.
