
# Calendar: every feature, which package (16 Dec 2026, 07:0x PKT)

His word (16 Dec 2026, 06:58): CALENDER KE JITNE BHI FEATURES HAIN SAB KI TABLE MAIN LIST BANATA PHIR BOLTA KE YEH BASIC MAIN JANA CHAIYE HAIN YEH PRO MAIN JAANA CHAIYE HAIN. CALENDER MAIN WATCH PEHLE WALI RAKHO INTACT.

Read in code: src/components/app/calendar/*.tsx (screen), src/lib/use-pro-calendar.ts (screen gate), server/rust/cal_core.rs pro_only_cal_proc and cost_allowed (server gate), SQL E88 (booking link cap), src/lib/plans.ts (card lines).
Nothing changed in code by this file. The calendar clock (LiveClock in TimeBar.tsx) stays exactly as it is.

| # | Feature | Card line | Basic screen today | Server today | Advice |
|---|---|---|---|---|---|
| 1 | Month, Week, Day, Agenda views | Basic: Calendar | shown | open | Basic |
| 2 | New meeting (title, time, guests, place, repeat) | Basic: Calendar | shown | open | Basic |
| 3 | Find a time for everyone | Basic: Find-a-time | shown | open | Basic |
| 4 | Public booking page | Basic 1 link, Pro 3 links | shown | E88 cap 1 / 3 | Basic (1), Pro (3) |
| 5 | Live clock with city (his photo) | none | shown | none | Basic, stays intact |
| 6 | World clocks, day and night globe, device clock check | none | shown | none | Basic |
| 7 | Auto / 12h / 24h | none | shown | none | Basic |
| 8 | Import and export (ICS file) | none | shown | open | Basic |
| 9 | Outside calendars (follow a Google or Outlook link, read only) | none | shown | open | Basic |
| 10 | Calendar settings (working hours, home city) | none | shown | open | Basic |
| 11 | Guests, answers and invitation history, resend invite | none | shown | open | Basic |
| 12 | Each guest's own local time | none | shown | open | Basic |
| 13 | Reminders | none | shown | open | Basic |
| 14 | Travelling (typed by the person, mail never held) | none | shown | open | Basic |
| 15 | Rooms and resources, a room on a meeting | none | shown | open | Basic |
| 16 | Plan renews line | none | shown | read only | Basic |
| 17 | Classic or Expanded layout | none | shown | none | Basic |
| 18 | Overlap Matrix (team time zones) | Pro | hidden | refused | Pro, already right |
| 19 | Meeting cost (pound meter, rates) | Pro | hidden | refused | Pro, already right |
| 20 | Focus Ring (how full the day is) | Pro | hidden | refused | Pro, already right |
| 21 | Availability rail (free, busy, focus windows) | Pro | SHOWN ("Avail.") | refused (Pro+) | Pro: hide the button on Basic |
| 22 | Meeting load rail (team load) | Pro ("meeting cost" family) | SHOWN ("Load") | open | Pro: hide the button and add the server gate |
| 23 | Files on a meeting | none on Basic | SHOWN | refused (Pro+) | Pro: hide on Basic |
| 24 | Meeting aim and outcome colour | none on Basic | SHOWN | refused (Pro+) | Pro: hide on Basic |

Loophole found (bug list O-69, widened 16 Dec 07:0x): rows 21, 23 and 24 are shown to a Basic person and the server then refuses them with "a Pro+ feature"; row 22 is open on both sides although the Pro card sells it. Proposed fix (his word first, UI law): the four buttons follow useProCalendar like rows 18 to 20, and calendar.load joins pro_only_cal_proc. Rows 1 to 17 stay on Basic and therefore in every package above it.
