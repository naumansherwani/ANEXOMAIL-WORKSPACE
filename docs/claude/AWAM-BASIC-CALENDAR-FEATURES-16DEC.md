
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

## FINAL SPLIT, HIS WORD 16 Dec 2026 07:29 PKT (this table wins over the proposal above; every line is given to the gates)

| # | Feature | Package (his word) | Why (his words) | In code |
|---|---|---|---|---|
| F1 | Month, Week, Day, Agenda | Basic | Core calendar foundation | unchanged, open on every package |
| F2 | New meeting (time, guests, place, repeat) | Basic | Daily scheduling | unchanged |
| F3 | Find a time for everyone | Basic | Viral growth loop | unchanged |
| F4 | Booking link | Basic 1, Pro 2 | Basic gets the habit with 1 link; several event types need Pro, so Pro gets 2 | SQL E246 (rule booking_link_cap246, three places, walled); plans.ts and plans.tsx say 2; plan-surface.ts bookingLinkCap |
| F5 | Calendar clock, world clocks, globe, 12h/24h | Basic | The visual signature of the calendar | unchanged, calendar clock intact |
| F6 | Import and export, Google and Outlook view | Basic | Removes switching friction | unchanged |
| F7 | Settings, guest replies, resend invite | Basic | Standard hygiene | unchanged |
| F8 | Every guest's own local time | Basic | Utility for global users | unchanged |
| F9 | Reminders and Travelling (buffer and travel time) | Basic | Personal productivity | unchanged |
| F10 | Rooms | NOT Basic, NOT Pro; Business and above | Rooms are an office and organisation tool, the straight road to a business upgrade | screen: plan-surface.ts showCalendarRooms, EventRoom.tsx and RoomsSettings.tsx show nothing on Basic and Pro; server: rooms_core.rs plan_allows_rooms, rooms_glue.rs answers feature_not_available |
| F11 | Overlap Matrix | Pro | Power tool for teams in several time zones | unchanged (already Pro) |
| F12 | Meeting cost | Pro | Shows the return of a meeting | unchanged (already Pro) |
| F13 | Focus Ring | Pro | Deep work and time protection | unchanged (already Pro) |
| F14 | "Avail." button | Pro, visible lock on Basic | One-click availability sharing | ProLock.tsx ProLockButton in app.calendar.tsx and CalendarClassic.tsx; server already refuses (cal_core.rs) |
| F15 | "Load" button | Pro, visible lock on Basic | Workload indicator | ProLockButton; SERVER STILL OPEN: calendar.load needs cal_core.rs (CORE FREEZE), his unfreeze line (bug list O-70) |
| F16 | Files on a meeting | Pro, visible lock on Basic | Meeting documents, team work | ProLockSection in EventDetail.tsx; server already refuses |
| F17 | Meeting aim | Pro, visible lock on Basic | Agenda and outcome tracking | ProLockSection in EventDetail.tsx; server already refuses |
| F18 | Lock preview | Basic | On a click: ONE crisp line of what the tool changes in the meeting, never a boring Upgrade pop-up | src/lib/calendar-plan-pure.ts CAL_PRO_PREVIEW (four lines, one sentence each, no technology word) |
| F19 | Basic plan card | Basic | A Calendar heading, then bullet points of what the calendar holds | plans.ts planHeading(BASIC_CALENDAR_HEADING) + BASIC_CALENDAR_LINES; PlanFeatureList.tsx renders the heading |

His correction in the same message: the line "Rooms: Pro (or Basic max 1)" was a slip; rooms go to NEITHER Basic NOR Pro.
