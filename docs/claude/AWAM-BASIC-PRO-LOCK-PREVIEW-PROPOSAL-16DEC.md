# Basic calendar: the Pro lock as a crisp outcome preview (PROPOSAL, NOT BUILT)
SIDE: AWAM. Phase: BL-AWAM-BPS (Basic first) under P10. Written 16 Dec 2026 22:4x PKT.
His 22:36 word: instead of a boring "Upgrade" popup, a click on Avail., Load, Files on a meeting
or Meeting aim shows ONE line of real benefit plus a small preview and a button "Unlock in Pro";
web search 50 sites (Japan, China, Europe); discuss; write every line in the repo.

## What is already in code (his 16 Dec 07:29 word, installed and GREEN 16 Dec 21:0x)
- src/lib/calendar-plan-pure.ts CAL_PRO_PREVIEW: one plain line per tool (no Upgrade popup today).
- src/components/app/calendar/ProLock.tsx: visible lock, one line, link "See the Pro plan" to /app/billing.
- Server: calendar.load and the other Pro calendar doors are refused for Basic (cal_core.rs).

## His proposal, line by line (his words kept)
1. No generic "Upgrade to Pro to unlock this feature" popup.
2. A small inline card / popover next to the button, not a modal, not a banner.
3. One line of outcome: what this button solves in his meeting or his day.
4. A real mini-preview from the user's own schedule.
5. One button: "Unlock in Pro".
6. His four lines:
   - Avail.: "Send your exact free slots in one click—no back-and-forth emails." (2 free slots shown)
   - Load: "See when your week hits overload before burnout happens." (week load bar)
   - Files on a meeting: "Keep decks and briefs pinned directly inside the invite—zero lost attachments."
   - Meeting aim: "Define the decision before the call starts so meetings end on time."
7. Fits the dark slate look; no big modal or marketing banner.

## What the web says (16 Dec 2026; 5 searches, about 90 result links, 6 pages read; NOT 50 pages read)
- SaaSUI (paywall patterns): lock badge with one line, a visible preview of the locked value, gate at the
  moment the user reaches for it, job-focused copy, upgrade in place and return to the same action;
  avoid a bare padlock, shaming copy, full-screen modals, sending the user to a generic pricing page.
  No conversion numbers given.
- Chameleon (upsell tooltip): benefit heading, specific line tied to the workflow, one clear button,
  next to the feature without blocking the page; frequency cap and "don't show again".
- Appcues (Grammarly, Dropbox, Spotify, Slack): prompt at the moment of need, let the user feel the value.
- Japan (a Chatwork add-on): plan tab with prices in plain sight and a usage meter that turns yellow then red.
- China (a DingTalk page): limits listed plainly (members, storage, recording), upgrade sold by "warning signs";
  vendor marketing, no user data.
- Europe: proposed Digital Fairness Act (Commission proposal 11 Nov 2026, not law yet): bans manipulative
  interfaces, fake scarcity, fake notifications, making a choice hard to refuse or change.
- No page gives a number for "conversion doubles"; that claim is NOT written as a fact.

## Claude's view (his word decides)
- AGREE: outcome line, small popover on click only (user intent, never by itself), one button, no modal.
- AGREE with a guard on the mini-preview (his law: no mock data):
  - Avail.: show the user's OWN next 2 free slots (Find-a-time is already Basic, so nothing Pro leaks).
  - Load: the server refuses load for Basic, so NO real numbers; a plain drawn bar shape with no figures.
  - Files and Aim: no preview needed, the line is enough.
- WORDING (proposal): Load "before burnout happens" -> "before your week gets too full" (no health claim);
  Files "zero lost attachments" -> "so nobody hunts for the right file" (no absolute promise).
- BUTTON: "Unlock in Pro" opens the plan page and comes BACK to the calendar (return path kept).
- EUROPE: no countdown, no fake scarcity, Close always visible, never shown by itself, at most on each click.

## State
NOT BUILT. UI law: demo first in the real Basic look, code only after his word.

## 17 Dec 2026 00:1x PKT: his word "not traditional, the world's futuristic way", demo built (NOT BUILT AS SITE CODE)

His 00:07 words: MERI BAAT SAMJH AYE HAIN? JO SAMJH AYE HAIN WOH BANAO; MUJHE TRADITIONAL NAHI BANANA; JO BASIC MAIN FEATURE NAHI HAI WOH DUNIYA KA FUTURISTIC TAREEKA BATAO, DISCUSS KERO.

Demo: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-LOCK-FUTURE-DEMO-17DEC.html (private artifact), Basic option C colours, his four lines as the main line, Claude's wording behind a switch, Unlock in Pro, no mock data ({placeholders} and empty shapes). Tested 390, 820, 1280: no sideways scroll, no button under 44 px, no page error, all four cards inside the screen.

The futuristic way, one line each (his word decides):
- F1 A look at the person's OWN calendar, worked out on this device (nothing sent): Avail. = own next free times; Load = shape of own week with no numbers; Files and Aim = own next meeting by name. Screen code only.
- F2 One real try a month: a Basic person really uses one Pro tool once on one meeting, then it locks again (the Headspace idea of keeping a little real value open). Needs his word AND a server change (cal_core.rs is CORE FREEZE, his unfreeze line).
- F3 Unlock and come back: after Pro the page returns to the same meeting with the clicked tool already open. Screen code only.
- F4 Quiet hint at the moment of need: a small dot on Load when the person's own week is very full (worked out on this device); nothing opens by itself. His word (UI).
- F5 Fair by design: no countdown, no "only today", no fake numbers, close always visible, at most once a day per tool after a close (EU Digital Fairness Act proposal of 11 Nov 2026).
- F6 The price line appears only from the signed server answer checked on this device (Rule 52 road already live); otherwise the card shows the outcome and the button only.

Web (17 Dec): Amplitude on reverse trials (paid features for a time, then the free plan; its figures are the author's estimates, no study); RevenueCat on hard and soft paywalls (Headspace kept some items free; Rootd made its paywall dismissible; numbers belong to those companies, not to us). No page gives a number that this card doubles conversion.
STATE: demo only, NOT BUILT, NOT GREEN. Code only after his word code kero.

## 17 Dec 2026 00:2x PKT: demo v2, every package in its original colours (his 00:14 word), v1 kept intact
v1 PRESERVED word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-LOCK-FUTURE-DEMO-V1-PRESERVE-17DEC.html (sha 0385be4da6ed40f2), never edited.
v2 (same artifact, version 2): a package switch with the ORIGINAL colours read from the code: Basic option C (basic-pro-skin-pure.ts), Pro option B (same file), Business and Business Pro the Hub colours (business-skin-pure.ts, the same by his 16 Dec word), Business Max sapphire with the amber rim (max-skin-pure.ts). Business Premium has NO colours of its own in the code yet: the demo shows the plain default look a Premium account shows today (styles.css .dark) and says so; its own colours need his demo and word (P10).
LOOPHOLES FOUND IN MY OWN DEMO AND FIXED: (1) Pro and above already have Avail., Load, Files and Aim, so the card must NEVER open there: on those packages a click opens the tool straight away (a switch shows the card's colour look only, with a line saying a real person here never sees it); (2) the try button said "on this meeting" for Avail. and Load too: now each tool has its own words; (3) the hint dot had no words for a screen reader: added.
TESTED 390, 820, 1280: no sideways scroll, no button under 44 px, no page error, the card opens only on Basic, background colour checked for each package.

## 17 Dec 2026 00:2x PKT: DEMO V2 APPROVED BY HIS WORD (00:19: "YEH DEMO APPROVED HAI CODES PERSERVE KERO REPO MAIN")
PRESERVED word for word, never edited: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-BASIC-PRO-LOCK-FUTURE-DEMO-V2-APPROVED-PRESERVE-17DEC.html (sha 41dfa7b52576aa7a). v1 stays in its own preserve file (sha 0385be4da6ed40f2).
The DEMO is approved. Which F lines become site code (F1, F3, F5, F6 screen only; F2 needs his word and a CORE FREEZE server change; F4 needs his word) is still HIS decision; nothing is coded before it. NOT BUILT, NOT GREEN.

## 17 Dec 2026 00:4x PKT: HIS FINAL WORD, STRICT TIER ISOLATION, ZERO PREVIEWS (supersedes everything above)

His words (00:38): F2 (a free try) refused for good, F4 (a hint dot) refused, no lock card, no preview: each package sees only its own features. The lock-card demos v1 and v2 stay only as history (preserve files never edited, never built). The plan is docs/claude/AWAM-STRICT-TIER-ISOLATION-PLAN-17DEC.md. Standing rule: never propose a free try, a nudge, a dot, a locked button or a preview of a higher package again.
