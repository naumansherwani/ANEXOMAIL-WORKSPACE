# G4 + WELCOME MAIL FEATURE CHECKLIST (SIDE: AWAM, rows 10 and 11, P8 AW-BILL, 21 Dec 2026)

His words 07:30 (Option C) and 07:52: "HER PACKAGE PLAN PE YEH BANA DO ... HELLO@ANEXOMAIL.COM KI TARF SE WELCOME EMAIL JAYE GI ... YEHI TAREEKA SQL AUR CODES MAIN HO".
The gate looks INTO THE CODE for every line (ids BL-AWAM-BILL-G4-n in docs/claude/TECH-LAW-GATE.json). A line not found in code = no commit.

G4-1 src/lib/plan-setup.ts heading "Setting up your plan" (Option C). (gate id BL-AWAM-BILL-G4-1)
G4-2 src/lib/plan-setup.ts line "We have your payment and are activating your account now.", no time promise, no refund word. (gate id BL-AWAM-BILL-G4-2)
G4-3 src/components/app/PlanSetup.tsx cinematic scene (vignette, grain, key light, three steps); one checkout page serves every package. (gate id BL-AWAM-BILL-G4-3)
G4-4 PlanSetup.tsx the ORIGINAL ANEXOMAIL mark inside a turning ring, green when switched on, reduced motion stops it. (gate id BL-AWAM-BILL-G4-4)
G4-5 src/routes/checkout.done.tsx then the ORIGINAL WorkspaceLoader, then /app with the existing setup. (gate id BL-AWAM-BILL-G4-5)
G4-6 checkout.done.tsx scene wired, G11 late line kept inside it; the false line "A receipt and next steps have been sent to your email." removed. (gate id BL-AWAM-BILL-G4-6)
G4-7 server/rust/polar-payment/mailout.rs welcome mail From hello@anexomail.com through local Postfix. (gate id BL-AWAM-BILL-G4-7)
G4-8 mailout.rs sends the welcome rows SQL phase50 queues in public.polar_mail_outbox (nothing sent them before), FOR UPDATE SKIP LOCKED, sent_at only after Postfix accepts, 8 tries. (gate id BL-AWAM-BILL-G4-8)
G4-9 main.rs one added spawn line, /ready/mailout numbers only, ANEXO_WELCOME_MAIL=off switch. (gate id BL-AWAM-BILL-G4-9)
G4-10 deploy.sh copies mailout.rs (added word only). (gate id BL-AWAM-BILL-G4-10)

## Web search (Rule 52, 21 Dec 2026)
Google Workspace and Zoho welcome mails after sign-up (plain words, from a named hello address, one mail, no marketing); Stripe fulfil-orders page (do not trust the landing page alone, fulfil once from the server). Applied: one welcome mail per address from the server queue, never from the browser.

## Rule 52 advance technology
Rust + Tokio task inside the Polar engine, PostgreSQL row locks (SKIP LOCKED), local Postfix only (no outside mail vendor), screen answers still checked by the Rust WASM kernel (B1 signed billing.settle).
