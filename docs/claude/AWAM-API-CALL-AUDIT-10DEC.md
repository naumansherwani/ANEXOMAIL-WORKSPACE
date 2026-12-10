# AWAM API CALL AUDIT (read only, 10 Dec 2026 23:5x PKT) = FIRST STEP OF THE ORG PHASE

Why: his rule is that "Max is Bun-free" is written ONLY after a per-area table shows which screen calls reach Bun. Method: grep of src (tests excluded) for the three ways a screen talks to the server. This is a first honest count, taken from the code, not from memory. It changes nothing.

## The three ways a screen calls the server (src/lib/rpc.ts, chat-transport.ts, team.ts)
1. rpc()/rpcOrRest(procedure, rest): Rust first; on a Rust 404/502/503/0 it falls to the Bun REST path. On Business Max (isMaxMode) the fallback is OFF: the screen shows "Not available yet" (501). So a Max screen that uses this way works only when the Rust twin exists.
2. Direct api("/api/..."): goes to Bun ONLY, on every package including Max (no Rust way at all).
3. chatCall(procedure, fallback): ANEXOChat way, WebTransport then Rust then Bun; ANEXOChat shows "Not available yet" on Max today.

## Direct api() calls (Bun only, even on Max), non-test src
| Area | Calls | Where (screen files) |
|---|---|---|
| auth | 25 | auth.tsx (login, session, magic-link, forgot/reset password, mfa verify), auth_.callback.tsx (oauth, magic-link verify), app.account.tsx (profile, recovery, sessions, change-password), onboarding.tsx, claim.tsx, lib/auth.tsx (logout), TwoStepCard.tsx (mfa, enroll, confirm, disable), SignupReview.tsx, ConvertToBusiness.tsx |
| consent | 3 | app.consent.tsx |
| leo | 2 | lib/compose.ts (/api/leo/chat, /api/leo/escalate) |
| billing | 1 | checkout.done.tsx |
| variable path | 2 | lib/movein.ts, components/site/PlanCheckoutButton.tsx (path built at run time; to be read when that area starts) |
Reading: the Basic foundation (auth 23 + billing-sync 5 + trial 2; Polar untouched) is where a Max or Business screen still reaches Bun directly. This is the real "foundation" work of P7.

## rpcOrRest procedure calls by area (203 call lines in 49 files; Rust twin or Bun fallback)
workspace 7, account 7, security 6, contacts 6, mail 5, calendar 5, storage 3, locale 3, billing 3, auth 3, ai 3, admin 3, movein 2, companies 2, work 1, support 1, status 1, search 1, perf 1, people 1, crm 1, founder 12 (founder code, never touched). The fallback path lists show where Bun is still the backup: chat 142, mail 33, ai 25, workspace 16, calendar 11, auth 11, work 8, trial 8, locale 7, contacts 7, billing 7, security 6, knowledge 5, public 5, storage 3, companies 3, admin 3, account-deletion 3, crm 2. (Counts are by path literal; some calls use a helper, so this is a first pass, not a final number.)

## ORG (the area now starting)
All Org screens go through lib/org.ts, which calls rpcOrRest only (no direct api() in any Org screen file; frontend needs NO change). The awam Org procedures the screens ask for (20): org.overview, org.members, org.members.blastRadius, org.members.revoke, org.roles, org.privilegeRadar, org.departments, org.policies, org.policies.simulate, org.policies.toggle, org.sessions, org.sessions.kill, org.anomalies, org.proof, org.audit, org.audit.verify, org.compliance, org.graph, org.breakGlass, org.breakGlass.grant. Plus org.mailboxes.list and org.mailboxes.create (already Rust twins, with org.members). So 19 procedures have NO Rust twin today and answer "Not available yet" on Max. (The four founder.org.* calls are founder code and are never touched.)
Spec: lovable-gold/awam/server/routes/org.ts (725 lines, frozen) with server/lib/org-authz.ts (guardCap). Existing awam Rust to extend: server/rust/team_core.rs, team_glue.rs and the sb_rpc glue in main.rs.

## What this table does and does not allow
It does NOT yet allow the sentence "Max is Bun-free": the direct api() calls above (auth, consent, leo, billing) still reach Bun on Max, and the variable-path calls are unread. It DOES give the order of the foundation work (auth first), and shows Org needs only its 19 Rust twins on the frontend side.
Also seen: TwoStepCard (two-step sign-in) is still mounted in app.account.tsx, although his 10 Nov word is NO 2FA at all in awam; the decision about that card is his, nothing is changed here.
