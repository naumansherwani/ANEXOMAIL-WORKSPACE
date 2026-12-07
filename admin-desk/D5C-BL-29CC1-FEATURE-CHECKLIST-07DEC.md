# D5c (SIDE: ADMIN DESK (RESOLUTION HUB)) FEATURE CHECKLIST, 7 Dec 2026 17:39 PKT
Phase key BL-29CC1-D5C. Written BEFORE code. UI law: demo first, his pick, his word code kero. Founder code is READ and COPIED, never imported (Desk isolation law). Gate ids BL-29CC1-D5C-n are added WITH the code.
Mandatory rule of his (7 Dec): for the Mailboxes phase the web search and the demo are MANDATORY.

## Reading of the founder code (7 Dec): Settings.tsx (221 lines) sections Profile, Home city, Sending, Company-wide behaviour, Who may interrupt you, Tracking and read receipts, This device (Motion and delight), Account (Appearance); SettingsS2.tsx (232 lines) Every setting change reversible, How far you are from safe defaults, Apply later with automatic rollback; Palette.tsx (30 lines) Ctrl/Cmd+K jump to a page, listbox, arrows, Enter, Esc. Hub today: DeskSettings.tsx 36 lines (Appearance only).

## WEB SEARCH 7 Dec (read from pages)
1. W3C WCAG 2.2 what is new: 3.2.6 Consistent Help (help in the same place on every page), 3.3.7 Redundant Entry, 2.4.11 Focus Not Obscured, 2.5.7 Dragging, 2.5.8 Target Size 24x24 minimum (we keep 44), 3.3.8 Accessible Authentication.
2. SAP command palette usage: opens from the header input; prefix modes: none = search, / = navigation, > = actions; results in titled groups; first view shows recent and context suggestions; keyboard footer hints; do not list everything at once.
3. Search result lists of the W3C APG combobox pattern were found but the pattern page itself was not read: nothing quoted from it.

## LINES
- W1..W15 plain words (his 3 Dec list, exactly as written in CLAUDE.md D5c block).
- U1 profile menu and sign out; U2 search and command palette (founder Palette copied, plus SAP prefix modes); U3 notification bell; U4 help and what is new (WCAG 3.2.6 same place on every page); U5 breadcrumbs; U6 tab title per screen; U7 light and dark, Urdu RTL ready; U8 list columns, sort, date range, paging, saved views, bulk actions; U9 detail pages; U10 retry; U11 latency history; U12 setup wizard; U13 export; U14 case work; U15 alerts reach people; U16 roles view; U17, U18 live wire items already GREEN; U19 h2 note; U20 390/820 looks.
- S-1..S-8 Hub Settings pages copied from the founder list: Profile, Home city, Sending defaults (only if Hub has mail), Who may interrupt you, Tracking, This device motion and delight, Account appearance, Every change reversible, Distance from safe defaults, Apply later with rollback. His question to answer: which of these pages.
- Rule 52 hybrid: every Settings read or write answer is checked by the kernel, Ed25519 AND ML-DSA-65, fail closed Data unavailable.
- Own settings law: every moving part has its own switch apart from Animations. Hand cursor law. 44 px targets, 390/820/1200+.

## CODE LINES WRITTEN 7 Dec (gate ids BL-29CC1-D5C-1..9)
- D5C-1 W1-W3 title and sub-line; D5C-2 W4-W9; D5C-3 W10 group names; D5C-4 W11 vault lock; D5C-5 W12-W13 chip and urgent line; D5C-6 W14 words; D5C-7 W14 zone; D5C-8 W15 coming soon; D5C-9 version line in Settings About.

## PART 2 HEADER CODE LINES WRITTEN 7 Dec (gate ids BL-29CC1-D5C-10..17)
- D5C-10 U6 tab title; D5C-11 U5 breadcrumbs; D5C-12 U2 prefix modes + recent first; D5C-13 palette groups; D5C-14 U3 bell (real numbers only); D5C-15 U2/U3/U4 tools in one place; D5C-16 U1 Settings row + tab title; D5C-17 U7 theme and language per device.
- HONEST LIMITS: light theme changes the shell colours, inner screens with fixed dark colours are to be looked at live; Urdu sets right-to-left only, screen words stay English until translated; Profile and Devices rows stay disabled until their screens exist; notifications show only the signed bridge badge numbers.
- D5C-18 U2 wide search box (founder find copy); D5C-19 U3 bell row says where it opens (gate ids BL-29CC1-D5C-18..19).

## PART 3 HUB SETTINGS PAGES CODE LINES WRITTEN 7 Dec (gate ids BL-29CC1-D5C-20..23)
- D5C-20 every founder Settings page except AI is a page of the Hub list (Personal, Workspace, Appearance, Notifications, Privacy, Time machine, Drift and schedule, About); D5C-21 rows stored per device, a stored value is trusted only if the row knows it, every change is logged with its old value; D5C-22 Time machine one click undo and Drift distance from the safe defaults; D5C-23 the Settings screen: list left, open page right, the six old Appearance rows kept, link to the Security Vault.
- HONEST LIMITS: rows are per device (like the other Hub switches), not yet account-wide on the server; the mail rows (undo send, retention, external flag, tracking pixels) are stored and show Works when the Mailboxes screens are built; Apply later and automatic rollback are not built; Devices and sessions stays Coming soon.
