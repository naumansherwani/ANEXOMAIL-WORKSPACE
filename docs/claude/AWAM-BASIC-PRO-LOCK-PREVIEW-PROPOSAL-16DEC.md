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
