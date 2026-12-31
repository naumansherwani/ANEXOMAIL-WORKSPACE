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
| CRS-29 | Moment 1 (his 08:27, 08:33, 08:35, 08:37 words): a card is dropped and moves at once; the database moves it and writes its record line in ONE step; the card says Pending until the line was read back and worked out again (SHA-256 AND SHA-512), then Verified; a card that somebody else moved is refused with the stage it has now | demo moveTo(), SQL E293 crm_deal_change293 and crm_line_proof293 | IN DEMO, IN SQL E293 |
| CRS-30 | Moment 2: a deleted deal (with its notes and findings) and a changed value come back; Business Pro 14 days, Business Premium 30, Business Max 90; a newer value is never written over; a person who asked to be forgotten leaves the bin | demo Restore, SQL E293 crm_bin293, crm_restore293, crm_bin_forget293 | IN DEMO, IN SQL E293 |
| CRS-31 | Moment 3: Focus Mode and 2D really stop the 3D (loop stopped, renderer freed, canvas taken away), and the choice is kept for the person, so the screen asks draw_3d before it loads any 3D | demo CRS_3D(), SQL E293 crm_focus293 and crm_screen293 | IN DEMO, IN SQL E293 |
| CRS-32 | ANEXOChat and connections to the apps of other companies stand apart as Coming soon, never counted, never offered | demo box Coming soon, SQL E293 crm_parts293 state soon | IN DEMO, IN SQL E293 |
| CRS-33 | The package table of the CRM parts (his 08:23 word: Business only 1 or 2), held as data with the reason of each line | SQL E293 crm_parts293, crm_has_part293 | IN SQL E293 |
| CRS-34 | Every deal keeps its amount as a whole number of the smallest unit (paisa, cents, fils) with its own currency; the report currency is USD first; a rate change never touches a deal | E293 crm_deal_money293, crm_minor293, crm_money_stands293 | IN CODE, sandbox tested, NOT INSTALLED |
| CRS-35 | A move or change of a deal writes the currency code, the whole amount, the rate and the time of the rate into its record line (SHA-256 AND SHA-512) | E293 crm_deal_money_words293, crm_fx293 | IN CODE, sandbox tested, NOT INSTALLED |
| CRS-36 | Currencies are found by country, code or name; the country of a visitor only suggests; the choice of the company wins | E293 crm_currency_find293, crm_country_currency293 | IN CODE, sandbox tested, NOT INSTALLED |
| CRS-37 | The SQL runs in the database editor as it runs on the server: every new table shows its row wall on one line | E293, sql-editor-adds.py, gate DATABASE EDITOR SAFE |
| CRS-38 | A new deal takes the company's own currency (USD first); a moved card and its record line stand or fall together, on both card roads | crmd_glue.rs, crmx_glue.rs record_move, E293 crm_deal_change293 |
| CRS-39 | A total never adds two currencies as one; deals without a rate are named under it | workx_core.rs to_one_currency, crm.ts moneyTotal and noRateLine |
| CRS-40 | The company's own rate comes first; the daily central bank rate is only for totals and comes with E294; never a guess | E293 crm_rates293; RATE DECISION below |
| CRS-41 | THE OWNER DECIDES WHETHER MONEY IS SEEN ON THE CRM SCREEN: everyone, only owner and admins, or nobody. Only the owner can change it; a hidden amount is not sent to the browser at all (his 20:58 word) | E294 crm_settings294, crm_sees_money294; engine and CRM Settings page |
| CRS-42 | A SETTINGS PAGE INSIDE THE CRM: currency, report currency, rates with their source and day, work days, limits, lost reasons, the rate policy in plain words (his 20:58 word) | E294 crm_settings294, crm_rate_view294; screen |
| CRS-43 | ANEXO CONNECTED APPS stands on that same page later: a person connects Google, Microsoft and other outside apps himself. Coming soon, never counted, never offered (his 20:58 word) | E294 settings answer "soon"; screen |
| CRS-44 | THE REASON OF A LOST DEAL HAS ITS OWN FIELD WHEREVER A DEAL CAN BE LOST: a short list of the company's own reasons and a written line; without it the deal does not move (his 20:58 word: "YEH LAZMI HAI") | E294 crm_lost_reasons294, crm_move294; screen |
| CRS-45 | The daily bank rate: read once a day by our own engine, kept in a chained record, only for totals and reports, never on an invoice; a currency without any rate is shown apart | E294 crm_rate_days294, crm_rates_store294; engine loop |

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
His 08:23 word: "BUSINESS KO IS LIST MAIN SE SIRF 1 YA DO DAI DO FAISLA TUMHARA HAI, KIS KO KYA OFFER VALUE FOR MONEY HAIN WOH DAI DO". My decision, held in SQL E293 table crm_parts293 (each package also has everything of the one below it):
| Package | What it adds | Why it is worth its price |
|---|---|---|
| All four | Board, grid, drag with Pending and Verified, tiles with their time, live calendar | the CRM itself |
| Business (2) | Today list (calls, meetings, tasks); every open deal has a next step with a date, late turns amber | a small team forgets nobody and calls back |
| Business Pro (+6) | Deal room, lost with a reason, stalled deals and work days in a stage, command bar, next meeting in the client's own time, Restore 14 days | many deals per seller, minutes saved on each |
| Business Premium (+4) | Client health from real facts, seller, manager and owner views against target, 3D pipeline with Focus Mode, proof inspector; Restore 30 days | leaders of thousands see the right number for each level, with proof |
| Business Max (+1) | All companies in one owner view; Restore 90 days | a group of companies, with proof |
| Coming soon | ANEXOChat join, connections to apps of other companies | not built; never counted, never offered |
A package without a part sees an offer, never a lock sign. For the Feature Matrix only after each line is seen live (CARD LIVE LAW).

## His words of 08:23 to 08:46 (31 Dec 2026), verbatim
"KIS PACKAGE KO KAUN SA FEATURE MILE GA YEH ADD KERO BUSINESS KO IS LIST MAIN SE SIRF 1 YA DO DAI DO FAISLA TUMHARA HAI, KIS KO KYA OFFER VALUE FOR MONEY HAIN WOH DAI DO, MUJEH BUS BATA DAINA ZAURU SUMMARY MAIN. SQL BHI YEHI HAI" (08:23)
"Demo Mein Jin 3 Cheezon Par Sab Se Pehle Nazar Rakhein 1. 3D-to-2D Budget ... `Focus Mode` waqai 3D loop ko pause/detach kare (sirf hide nahi) ... 2. Drag-and-Drop Audit Latency: Card move karte waqt UI optimistic lage, lekin hash/verification state mein `Pending` → `Verified` ka clear difference dikhe. 3. 14-Day Undo & Client Timezone" (08:27)
"KOI BHI LOOPHOLE ROOT SE FIX KERO. KAL SQL 22HOURS PHANSI THI ABHI DEKH KE KAAM KERO REPO READ KERO" (08:28)
"Demo mein 2–3 killer moments lock rakhein: (1) card drag → optimistic move → `Pending` se `Verified` hash state, (2) 14-day undo recovery, aur (3) `Focus Mode` se 3D detach — saath hi ANEXOChat aur third-party integrations ko saaf "Phase / Coming soon" mein rakhein ... YEH SQL MAIN ADVANCE LEVEL LIKHO CODES KO REVIEW KERO 2 BAR KOI LOOPHOLE MILE SEEDHA AUTOFIX. YEH EK EK LINE GATES KO DO BINA IS KE NO COMMIT." (08:33)
"YEH SQL MAIN ADD KERO GATES YEH LO LIST" (08:35, 08:37)
"HUMLA KERNA KANOON HAI AUR CODES REVIEW KERNA HAI COMMIT SE PEHLE CHECK LIST CODES SE MATCH KERNA HAI ... SARAY SQL READ KERO DEKHO SAB EK DUSRAY SE CONNECTED HAI" (08:46)
His word 31 Dec 2026 09:11, verbatim: "GATE MADARCHOD SAHI KAAM KERO WRONG NAHI." and "EDIT SQL KERO GATES KO BOLO BUSINESS KI OUKAT 2 FEATURES LENE KI HAI KOI BHI DO DAI DO LEKIN BAKI KE MUQBLAY LOW HO."
In code (E293 section 16): crm_parts_ladder293 and the trigger ladder293 (ENABLE ALWAYS, also during an install): Business has 1 or 2 ready parts, every bigger package has more than the one below (now 2, 8, 12, 13); a coming soon line is never counted. CHECK_E293 row 22. The gate counts the same from the E293 seed lines.

His word 31 Dec 2026 09:14, sent again 09:22, verbatim: "Original Currency + Base Reporting Currency (Zero Rounding Loss) ... integer minor units (paisa/cents) mein original currency ke saath save rakhein", "Cryptographic Audit Hash Mein Currency & FX Rate Lock (`CRS-5, CRS-14`)", "quick search-by-country/code ... aur auto-detect visitor currency rule bhi YEH ADD KERO SAB DATABASE MAIN. USD PRIMARY HOTA HAI USE KE HISAB SE CHALO", "EK EK LINE READ KERO GATES KO DO".
Rates are written by the owner or an admin of the company; no outside rate company is asked (his vendor law). A currency without a rate is shown apart and never guessed.

His word 31 Dec 2026 19:45, verbatim: "JO USER HAPPY HO AUR ANEXOMAIL KE LIYE BEST HO AUR JO TAREEKA SAB SE BEST HO WEB SEARCJ SE TALASH KER KE TUM WOH FAISLA LENA HAI AUR FASILA GATES KO BATNA HAI AUR MUJHE BATNA HAI.", "YEH BHI FIX KERO" (the engine wrote GBP, the rate line was not written), "YEH HISA GREEN HAI SIRF DO TWEAK HAI SQL EDITOR WALA AUR YEH MOBILE WALA AUR YEH EK EK LINE GATES KO DO."
RATE DECISION (Claude, on his order, 31 Dec 2026): (1) a rate the company wrote itself always wins; (2) where it wrote none, the daily reference rate of the European Central Bank (public, free, no contract, about 30 currencies, published each working day about 16:00 CET), read once a day by our own Rust engine, only for totals and reports, never for an invoice, because the bank says it is for information only; built with SQL E294, NOT in code yet; (3) a currency with neither (PKR and AED are not in that list) is shown apart, never guessed, until the company writes its rate; (4) the rate is frozen in the record line when a card moves.
In code: CRS-37 every table of a new SQL file shows its row wall on one line under its create table (gate DATABASE EDITOR SAFE); CRS-38 both card roads of the engine go through crm_deal_change293 (attack run docs/cursor-work/server/deal-attack, receipt docs/claude/state/DEAL-ATTACK-RECEIPT.txt); CRS-39 totals never add two currencies as one, deals without a rate are named under the total; CRS-40 crm_rates293. A lost deal moved from the board of today is written with "No reason was written." because that board has no field for it; the field comes with the E294 screens.

## His words of 20:58 (31 Dec 2026), verbatim

On the rate decision: "HAAN HAI MERI", "OK HAAN HAI", "MAQSAD HAI KE YEH TOGGLE HO OWNER KE PASS WOH SCREEN PE PAISE DEKHNA CHATHA HAI YA NAHI. YEH POWER COMPANY KE OWNER KE PASS HONA LAZMI CHAIYE HAIN. YEH CRM KE ANDAR EK SETTINGS PAGE BANYE GA USE MAIN ADD KERO BAAD MAIN ISI PAGE MAIN ANEXO CONNECTED APPS KE NAAM SE BHI BANYE GA PAGE YAAHAN PE BAHAR KE GOOGLE MICROSOFT APPS SE USER KHUDI CONNECT KARAY GA YEH GATES KO MERA CHAIRMAN KO QANOON BATA DO."
On the currency and rate screen: "YEH DAL DAINA POLICY KE SAATH DALO". On the reason of a lost deal: "TOH YEH KHANA ADD KERO IS KA UI BANANA HAI JAHAN PE ANA HAI WAHAN PE ADD KERO YEH LAZMI HAI GATES KO BATAO MUJHE SUMMARY MAIN GREEN CHAIYE HAIN SAB KUCH."

## End of his words of 08:23

## Code files of SQ-293
docs/cursor-work/sql/E293_crm_company_words.sql and docs/cursor-work/sql/CHECK_E293.sql (lines CRS-29 to CRS-33 and every database line of docs/claude/E293-PLAN-30DEC.md)

## Code files of SQ-294
docs/cursor-work/sql/E294_crm_screen_facts.sql and docs/cursor-work/sql/CHECK_E294.sql (database part of CRS-41 to CRS-45 and the facts behind CRS-1 to CRS-28)

## Code files of SQ-295
docs/cursor-work/sql/E295_signup_flow.sql and docs/cursor-work/sql/CHECK_E295.sql (database part of AW-SIGNUP-FLOW, order row 3c.3c: SUF-1 a visitor who paid waits, SUF-2 the paid plan joins the new account, SUF-3 the welcome waits for its mailbox, SUF-4 an unpaid visitor is forgotten)

## SQL to write (each needs its CHECK file and a sandbox receipt)
| Id | File | What | Lines at least | Joined to | State |
|---|---|---|---|---|---|
| SQ-293 | E293 | every line of docs/claude/E293-PLAN-30DEC.md that belongs to the database | 1000 | E290, E291, E292 | WRITTEN AND SANDBOX TESTED (receipt in docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt), INSTALLED ON HIS SERVER 31 Dec 2026 19:45 (his paste: every CHECK row OK), the 20:1x change waits for his next SQL line; also CRS-29 to CRS-40 |
| SQ-294 | E294 | this CRM screen: health, stage days, stalled, today, restore, tiles, views, package table | 1200 | E290, E291, E292, E293 | WRITTEN AND SANDBOX TESTED 1 Jan 2027 (17 of 17, receipt in docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt), GREEN ON HIS SERVER 1 Jan 2027 00:40 (his paste); engine doors and screens of CRS-41 to CRS-45 are the next code |
| SQ-295 | E295 | the 06:57 flow: card, workspace, checkout, sign up, welcome mail | 400 | the older billing files, E290 | WRITTEN AND SANDBOX TESTED 1 Jan 2027 (11 of 11, receipt in docs/claude/state/E-SQL-SANDBOX-RECEIPT.txt), GREEN ON HIS SERVER 1 Jan 2027 00:40 (his paste); engine and page written, SUF-5 to SUF-9, wait for the WEB line |
