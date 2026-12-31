# AW-CRM-SCREEN feature checklist (SIDE: AWAM, Business and above by the package table; phase 3c.3d)

His words, 31 Dec 2026 07:24 PKT, verbatim:
"CRM screen ka demo, live calendar ke saath ... DEMO BANAO WEB SEARCH KERO DUNIYA KA SAB SE ADVANCE BANAO SQL LIKHO AUR JO MAINAY PACKAGE CARD KA BOLA HAI US KA BHI SQL MAIN ZIKAR KER KE JODO OLD SQL READ KERO."
"YEH AW SIGNUP-FLOW AUR CRM DEMO AUR COMOLETE GREEN HONE KE BAAD NEXT YEH HOGA" (3c.2 SA-7 comes after both).

Source of the layout: his 31 Dec 05:00 message, kept word for word in docs/claude/LANDING-CLOCK-TRAIN-LAW-31DEC.md (four zones, three engineering rules).

Order: demo first (his look), then Rust doors, then SQL E294 at the advanced level, then screens, then live look. Nothing of this is code yet.

## Lines

| Id | Line | Where it will live | State |
|---|---|---|---|
| CRS-1 | Zone 1 top: pipeline stages as the one 3D overview | demo, then MaxCrm screen | IN DEMO |
| CRS-2 | Zone 2 centre: crisp 2D deal grid and Kanban, drag to the next stage, each move written to the chained company record | demo, salesx doors | IN DEMO |
| CRS-3 | Zone 3 right dock A: live calendar and next meeting countdown, the client's own local time | demo, calendar doors | IN DEMO |
| CRS-4 | Right dock B: account health from real facts (an answer waiting 48 hours turns amber), never a made-up score | demo, SQL E294 | IN DEMO |
| CRS-5 | Right dock C: proof inspector (SHA-512 chain and both signatures checked by the browser kernel) | demo, kernel | IN DEMO |
| CRS-6 | Zone 4 bottom: command bar Ctrl+K / Cmd+K for a new deal, invoice or mail | demo | IN DEMO |
| CRS-7 | Rule: 3D for overview, 2D for execution | demo | IN DEMO |
| CRS-8 | Rule: one shared 3D canvas for every 3D widget | demo | IN DEMO |
| CRS-9 | Rule: Focus Mode button in the top bar folds the 3D away | demo | IN DEMO |
| CRS-10 | Web search findings applied: record header with key facts and actions, attributes left, resizable sections, automation events folded in the timeline (Attio record page 2026); north-star numbers top-left, every tile opens its filtered list, "updated" time on every number, colour never alone (Lazarev) | demo | IN DEMO |
| CRS-11 | SQL E294 joined to E290 (package table and card lines), E291 (sales engine), E292 (company tools): the CRM screen asks the package table which card line allows each zone; a package without the line sees the offer, never a lock sign | SQL E294 | PLANNED |
| CRS-12 | No mock data on the real screen; the demo carries sample data marked as a demo | demo, screens | IN DEMO |
| CRS-13 | His 05:00 Zone 1 detail: major deals (50k and above) as glass nodes moving New, Qualified, Proposal, Negotiation, Won; hover shows the deal value and its audit trail; a Won deal merges with a gold light into the company total; a 2D / 3D switch top right makes the stage a slim header | demo | IN DEMO |
| CRS-14 | His 05:00 Zone 2 detail: no heavy 3D in the grid; fast data grid and Kanban cards with a verified badge; drag with a light magnetic snap; the move writes its audit hash at once | demo, salesx doors | IN DEMO |
| CRS-15 | His 05:00 Zone 3 detail: A live calendar with next-meeting countdown, the client's own time and light, one-click ANEXOChat join (Coming soon until P11); B small health orb per client, calm emerald when active, amber when an answer waits 48 hours; C proof inspector "checked by the browser kernel" with its time | demo | IN DEMO |
| CRS-16 | His 05:00 Zone 4 detail: frosted floating command dock whose rim light follows Subah, Dopahar, Shaam, Raat | demo | IN DEMO |
| CRS-17 | From the search: deal progress bar shows each stage with its day count (Pipedrive Aug 2026); a "time between" stage duration that can skip weekends (HubSpot Mar 2026) | demo, SQL E294 | IN DEMO |
| CRS-18 | From the search: a Stalled deals view (no activity, days in stage) one click from the top (HubSpot Jun 2026, Pipeline CRM) | demo, SQL E294 | IN DEMO |
| CRS-19 | From the search: a work queue of today's tasks, calls and meetings in one list (Zoho Workqueue, Salesforce Sales Workspace) | demo | IN DEMO |
| CRS-20 | From the search: activities made by an automation are marked and folded (Pipedrive Aug 2026, Attio) | demo | IN DEMO |
| CRS-21 | From the search: health score from a few real facts with fixed limits, four bands with a plain action each (healthy, stable, at risk, critical), the trend shown, never one number alone (Pylon, ZoomInfo) | SQL E294 | IN DEMO |
| CRS-22 | From the search: command bar opens with recent items before typing, grouped results, the key shown beside each command, forgiving search, a key hint footer, same key closes it and focus returns (Superhuman, Retool, SaaSFrame, Chameleon) | demo | IN DEMO |
| CRS-23 | From the search: one renderer with scissor regions, never several 3D canvases (three.js forum: browsers cap contexts near 16, each copies textures) | demo | IN DEMO |
| CRS-24 | From the search: 5 to 7 tiles only, role views (rep, manager, owner), coverage of pipeline against target, top deals, overdue tasks (Zendesk, Nutshell, Breakcold) | demo | IN DEMO |
| CRS-25 | Restore a deleted deal or changed field within 14 days (HubSpot Mar 2026), written to the chained record | SQL E294 | IN DEMO |
| CRS-26 | Deal room (my addition on his 08:05 word): one click on a deal opens facts left, next step, promises, people, timeline, with Move and Lost at the foot; no page change | demo, SQL E294 | IN DEMO |
| CRS-27 | Every open deal needs a next step with a date; a deal without one, or late, is marked amber on its card and counted per person | demo, SQL E294 | IN DEMO |
| CRS-28 | A lost deal needs a written reason; the reason goes into the chained record | demo, SQL E294 | IN DEMO |

## Web search (31 Dec 2026 07:3x, his word: at least 20 sites)
10 searches, 22 pages opened, 21 with usable content, 1 empty (attio.com all-records index page).
1 https://attio.com/changelog/2026/record-page-redesign
2 https://www.lazarev.agency/articles/crm-dashboard-design
3 https://www.salesforce.com/news/stories/spring-2026-product-release-announcement/
4 https://www.salesforceben.com/sales-cloud-top-salesforce-spring-26-features/
5 https://www.hubspot.com/company-news/spring-2026-spotlight
6 https://martech.org/15-hubspot-updates-from-march-2026-managers-and-admins-need-to-know/
7 https://martech.org/hubspots-june-2026-updates-agents-get-more-access-revenue-hub-starts-connecting-the-dots/
8 https://www.pipedrive.com/en/product-updates
9 https://zoho.com/blog/crm/q1-2026-update.html
10 https://close.com/blog/comparing-close-and-folk
11 https://blog.superhuman.com/how-to-build-a-remarkable-command-palette/
12 https://retool.com/blog/designing-the-command-palette
13 https://www.saasframe.io/md/blog/saas-search-modal-ux-examples
14 https://chameleon.io/patterns/cmd-k-search
15 https://www.usepylon.com/blog/b2b-customer-health-score
16 https://pipeline.zoominfo.com/sales/customer-health-score
17 https://discourse.threejs.org/t/how-many-renderers-is-too-many/58774
18 https://www.zendesk.com/blog/sales/crm-dashboard-elements-for-sales-teams/
19 https://www.nutshell.com/no/blog/what-is-a-crm-dashboard
20 https://www.breakcold.com/uk/blog/crm-dashboard
21 https://pipelinecrm.com/blog/customizable-dashboards/
NOT TAKEN, with reason: AI agents that write deals or mails by themselves (Salesforce, HubSpot) because AI is a separate product and never in awam pages; buying signals from outside data companies (HubSpot) because his vendor law; per-lead price (HubSpot) because Anexomail never charges per seat or lead.

## His words of 07:44, 07:46, 07:51, 07:57 and 07:59 (31 Dec 2026), verbatim
"TUMNE KUCH ADD KERNA HAI KOI MANZAR ADD KERNA HAI AUR YEH KIST APPROVED HAI DEMO MAIN YEH ORIGINAL CRM SE BANANA LAW AUR USE KE ANDAR YEH CRS KI SARI LIST DO GATES KO PEHLE DO EK EK CODE GATES DEKHAY GA"
"YEH KIS PACKAGE KO DAINA HAI KAUN SA YEH TABLE BANAO PHIR Feature Matrix by Plan MAIN ADD HOGA LEKIN SIRF WOH MOAT WALAY WOH TUM KHUDI DEKH LENA. EK EK LINE GATES KO DO EK BHI WORD MISS NAHI HO SHURU KERO. DEMO ORIGINAL CRM HER PACKAGE KE SAATH SQL MAIN YEH SAB ADD KERO 800+LINES FOOTER KI TECHNOLOGY YAAD RAKHO MANZAR BANAO"
"YAAD AYA HAI KE DEMO PACKAGES KA BANA HUWA HAI YEH UN SE CONNECT HOGA WOH DEMO HER PACKAGE KA NIKALO SAMNE RAKHO USE MAIN ADD KERO."
"DO SQL LIKHO 3c.3 SQL E293 JO PENDING HAI AUR YEH WALI CRM KI SQL 294 YEH DONO SERVER PE AAH JAYE KAAM EASY HO JAYE GA."
"YEH GATES KO LIST DO KE DO SQL LIKHNI HAI REPO MAIN DEKHO SQL 293 KIS SE RELATED THI 1000+LINES PE LIKHO AUR SQL E294 CRM DEMO AUR PHASE KA SAB DALO 1200+ FOOTER TECHNOLOGY YEH DONO SQL KO JODO E 290 291, 292, 293 294 REFERENCE DO. BILLING WALI JO BATYE THI US KI BHI SQL ALAG HI LIKHO E295 400+LINES AUR JODO OLD SQL BILLING WALAY PATTERN SE, ALL RULE 52 FOOTER TECHNOLOGY MAIN, ABHI TUMNE WEBSEARCH KIYA HAI WOH AUTO JANA HAI RULE 52 MAIN GATES COMMIT NAHI HONE DAI GAY. EK EK LINE GATES KO DO. MAINAY BILLING WALA PATTERN BATYA THA YAAD HAI WOH REPO MAIN TUMNE THORAY HOURS PPEHLE LIKHA THA YEH WOH KERNA HAI"
"FAISLA KERO KHUDI. PREMIUM KE COLOURS ANDAR SE MAX WALAY HAIN YEH FIX KERO PREMIUM KE COLOURS LEKE AAO"
"YEH DEKHO ANDAR BLUE HAI KAHIN PE BHI BLUE NAHI HO PREMIUM KE COLOURS KI JAANCH KI JAYE. KAAM JARI RAKHO" (08:01)
"HER PACKAGE KI JAANCH KI JAYE DEEPLY HER PACKAGE KA APNA COLOUR HOGA KISI DUSRAY KA EK BHI COLOUR MATCH NAHI HOGA, KAAM JARI RAKHO" (08:03)
"TUMNE IS MAIN KOI FEATURE ADD KERNA HAI JO TUM SOCHTE HO PRACTICAL HAI AUR ANEXOMAIL KE PASS HONA LAZMI HAII" (08:05)
"DEMO MAIN MATCH KERO EK EK WORD LINE KAUN SA KAHA PE HAI." (08:08)
## End of his words

## Law of the demo
The CRM screen is built inside the approved demo of each package (Business V3, Business Pro V6, Business Premium V2, Business Max V5). Those four files stay byte for byte; the new versions are made by docs/claude/awam-demo/crm-screen-src/build.py. Inside, each package wears its own colours: Business steel navy with violet, Business Pro its four hours of the day, Business Premium copper and charcoal, Business Max its night and gold; no colour stands in two packages (palette.py refuses it). Never Max colours in Premium.

## Where each line stands in the demo (his 08:08 word; each was opened and tried in the browser)
| Line | Where to look | Seen working |
|---|---|---|
| CRS-1, 13 | Top glass stage, 22 percent of the screen | five floors; hover shows value, stage days and record line; Won flies as gold light into Won this month; 2D / 3D button top right |
| CRS-2, 14 | Centre, buttons Board and Grid | drag snaps to the next stage; the card says verified; the record line is written at once |
| CRS-3, 15A | Right, box Next meeting | countdown, client's own time and light, ANEXOChat join says Coming soon |
| CRS-4, 15B, 21 | Right, box Client health | light, band, fact, trend and one button for each client; Healthy, Stable, At risk, Critical |
| CRS-5, 15C | Right, box Proof | SHA-256, SHA-512, a real Ed25519 check in the browser, time and milliseconds; ML-DSA-65 is checked only on the real screen; Change one letter is caught |
| CRS-6, 16, 22 | Bottom dock, Ctrl+K | recent items first, groups, keys, "staled deels" finds Stalled deals, same key closes; rim light follows the hour |
| CRS-7, 8, 23 | Whole screen | 3D only at the top; one canvas counted |
| CRS-9 | Top, button Focus Mode | the 3D stage folds away |
| CRS-10 | Five tiles, and a deal's own room | every tile has its updated time and opens its list; facts on the left |
| CRS-12 | Demo bar | marked as a demo; the real screen starts empty |
| CRS-17 | Deal room, line of stages | work days in the present stage, weekends not counted |
| CRS-18 | Button Stalled | deals with no answer or too long in a stage |
| CRS-19 | Button Today | calls, meetings and tasks in one list |
| CRS-20 | Deal room, Timeline, "3 steps made by rules" | folded, opens on click |
| CRS-24 | Top, Rep / Manager / Owner | Rep sees own deals; Manager sees each person; Owner sees the largest deals; Coverage tile |
| CRS-25 | Button Restore | a deleted deal and a changed value come back, days left shown |
| CRS-26, 27, 28 | Click on any deal | next step with date, promises, people, Lost asks for a reason |
| CRS-11 | Not in the demo | belongs to SQL E294 |

## Which package gets what
| Lines | Business | Business Pro | Business Premium | Business Max |
|---|---|---|---|---|
| Board, grid, drag, stalled, today, tiles (CRS-2, 7, 10, 14, 17 to 20) | Yes | Yes | Yes | Yes |
| Live calendar, client's own time (CRS-3, 15) | Yes | Yes | Yes | Yes |
| Proof of every change (CRS-5) | Yes | Yes | Yes | Yes |
| Command bar (CRS-6, 22) | Yes | Yes | Yes | Yes |
| Client health from real facts (CRS-4, 21) | Offer | Yes | Yes | Yes |
| Restore within 14 days (CRS-25) | Offer | Yes | Yes | Yes |
| Rep, manager, owner views (CRS-24) | Own view | Yes | Yes | Yes |
| 3D pipeline, Focus Mode (CRS-1, 8, 9, 13, 23) | Offer | Offer | Yes | Yes |
| Dock light that follows the hour, in the colours of the package (CRS-16) | Yes | Yes | Yes | Yes |
| Deal room, next step, lost with a reason (CRS-26 to 28) | Yes | Yes | Yes | Yes |
For the Feature Matrix, only after each is seen live (CARD LIVE LAW): proof of every deal change checked in the browser; the 3D pipeline with Focus Mode; client health from facts, never a guessed score.

## SQL to write (each needs its CHECK file and a sandbox receipt)
| Id | File | What | Lines at least | Joined to | State |
|---|---|---|---|---|---|
| SQ-293 | E293 | every line of docs/claude/E293-PLAN-30DEC.md that belongs to the database | 1000 | E290, E291, E292 | PLANNED |
| SQ-294 | E294 | this CRM screen: health, stage days, stalled, today, restore, tiles, views, package table | 1200 | E290, E291, E292, E293 | PLANNED |
| SQ-295 | E295 | the 06:57 flow: card, workspace, checkout, sign up, welcome mail | 400 | the older billing files, E290 | PLANNED |
