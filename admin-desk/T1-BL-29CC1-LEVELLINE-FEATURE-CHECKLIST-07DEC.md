# P2 T1 LEVEL LINE (SIDE: ADMIN DESK (RESOLUTION HUB)) FEATURE CHECKLIST (his word 7 Dec 2026: demo is world class, MERI HAAN HAI)
WEB SEARCH (written here at once): (1) SAP Fiori user menu: name, then unique identifier (email), then optional role; (2) W3C WCAG 4.1.3 Status Messages: busy = status, error = alert, focus never moves; (3) UK government 10 steps managing user privileges: least privilege, privileged accounts reviewed more often; showing a confirmed level to the user is our own decision. Demo: demo/T1-LEVEL-LINE-DEMO-07DEC.html (Version 3). Gate ids BL-29CC1-T1LV-1..8. RULE 52 COMBO: S=yes M=N/A L=yes.

T1-1  The account menu draws the level line component and no longer the stored role word.
T1-2  The level comes only from POST /desk/v1/level/me through deskCall (kernel checks Ed25519 AND ML-DSA-65, fail closed).
T1-3  Pure parser accepts only why ok plus a known level word; anything else shows no level.
T1-4  Plain words: Chairman, Executive Lead, Executive, each with one sentence; no rank number, no banned word.
T1-5  Checking state: calm placeholder, role status and aria-busy (WCAG 4.1.3).
T1-6  Not confirmed state: Level not shown, role alert, Try again button of 44 px.
T1-7  Confirmed state: the word Confirmed beside the tick, detail only in the tooltip.
T1-8  Unit tests keep parser, words and the menu mount.
