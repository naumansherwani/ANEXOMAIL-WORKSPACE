# THE 11 MOVE-IN STEPS (21 Dec 2026, SIDE: AWAM, rows 10 and 11, order 2 line 33, steps M1 and M2)

His word 21 Dec 2026 02:57 (capitals): write all 11 steps with all their detail at the TOP of the repo and of CLAUDE.md, in ONE place, code without mixing, review, give them to the gates strictly, and tell him when all 11 are 100% GREEN with not one dot or code missed.

WHAT THE CUSTOMER SEES: on his Move-In page (src/routes/app.movein.tsx) a block with the heading `Step N of 11`, a progress bar of eleven segments (done, current, to come), the step title, the next text, who the next action belongs to (Waiting for you / We are working on this / Nothing is waiting) and one line about the booked month or the place in the queue. Step 0 (on hold or cancelled) shows the plain state word instead of a number.

WHERE THE STEPS LIVE (data, not code): table movein_stage_map251 in docs/cursor-work/sql/E251_movein_paid_deal_opens_itself.sql (M1, installed and checked on his server 21 Dec 2026, CHECK_E251 20 of 20 true). The database function movein_stage251(deal) builds the answer; movein_my_stage251() is the signed-in customer's own newest deal.

HOW IT REACHES THE SCREEN (M2): Rust door movein.deal (server/rust/b5_glue.rs customer_deal) proves the deal belongs to the caller, reads movein_customer_view as before and adds a `stage` block from movein_stage251; the shape is checked by pure Rust (server/rust/b5_core.rs stage_shape_ok, waiting_text, steps_done; 24 tests pass); the screen reads it through src/lib/movein-stage.ts (stageUsable, stageHeading, stageSegments, slotLine; 4 tests pass). If E251 is missing or a row is out of shape the page simply shows no stage block; the old Bun fallback has none. Nothing of the Hub is in any of these files.

| Step | Title on screen | Database states | Waiting on | What the customer reads |
|---|---|---|---|---|
| 1 of 11 | Move-In booked | LEAD, QUALIFIED | anexomail | We confirm your booking and the planning call by email within one working day.  (QUALIFIED, after full payment: We email you a few short questions about your mailboxes and a date window that suits you.) |
| 2 of 11 | Your details | SCOPE_REQUESTED, SCOPE_CONFIRMED | customer (then anexomail) | Please answer the short questions about your mailboxes, your old provider and your date window.  (SCOPE_CONFIRMED, Details received: Our engineers are writing your move plan.) |
| 3 of 11 | Written plan sent | WRITTEN_PLAN_SENT | customer | Please read the written plan and accept it, or ask us to change it. |
| 4 of 11 | Plan accepted | PLAN_ACCEPTED, DEPOSIT_INVOICED, DEPOSIT_PAID_50 | anexomail | We prepare your new mailboxes. Nothing changes for your team yet. |
| 5 of 11 | Preparing / Ready to copy | MIGRATION_PREP, PRECHECK_COMPLETE | anexomail | We create your mailboxes and check access to your old provider.  (PRECHECK_COMPLETE, Ready to copy: Checks passed. Copying your mail starts next.) |
| 6 of 11 | Copying your mail | DATA_COPY | anexomail | Mail, folders, contacts and calendars are being copied. Your old mailbox keeps working. |
| 7 of 11 | Copy checked | DATA_VERIFIED | anexomail | Every mailbox was counted and checked. We agree the switch date with you. |
| 8 of 11 | Switch date set / Ready to switch | CUTOVER_SCHEDULED, CUTOVER_READY | anexomail | Your switch is booked overnight in the window you chose.  (CUTOVER_READY, Ready to switch: All checks are clear. We switch on the booked night.) |
| 9 of 11 | Switched | CUTOVER_EXECUTED | anexomail | New mail now arrives in ANEXOMAIL. We are checking your domain records. |
| 10 of 11 | Checked after the switch | POST_CUTOVER_VERIFIED, FINAL_50_INVOICED, FINAL_50_PAID | anexomail | Your domain records read green. We prepare your handover report. |
| 11 of 11 | Handed over / Complete | HANDOVER_COMPLETE, CLOSED | nobody | Your move is complete. The item-by-item move log is in your account. |

Step 0 (outside the eleven): ON_HOLD = `On hold`, Your move is paused. We have emailed you what is needed to continue.; CANCELLED = `Cancelled`, This move was cancelled. Write to moveyourbusiness at anexomail.com with any question.

WHO MOVES A MOVE FROM ONE STEP TO THE NEXT: the existing phase 37 state machine (movein_transition, staff side). The customer page only READS. A paid Move-In opens its deal by itself (E251, M1) at step 1 (LEAD) or 1 (QUALIFIED).

STATUS (honest, 21 Dec 2026): the 11 steps as DATA = GREEN on his server (E251 CHECK 20 of 20). The Rust door and the screen block (M2) are WRITTEN AND TESTED in the sandbox, NOT INSTALLED, so M2 is NOT GREEN until his WEB install line and my live Chrome look. NOT BUILT: M3 (the customer's few questions and date window, the Accept / Ask for a change buttons of step 2 and 3), M4 (signed stage receipts Ed25519 AND ML-DSA-65), M5 (Hub card, only on his word, own install).

GATES: checklist docs/claude/M2-BL-AWAMMOVEIN-FEATURE-CHECKLIST-21DEC.md; gate ids BL-AWAMMOVEIN-M2-1..N in docs/claude/TECH-LAW-GATE.json; each id is found by rules-gate.py in a real code line (not a comment).
