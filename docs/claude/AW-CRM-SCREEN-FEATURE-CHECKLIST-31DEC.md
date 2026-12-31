# AW-CRM-SCREEN feature checklist (SIDE: AWAM, Business and above by the package table; phase 3c.3d)

His words, 31 Dec 2026 07:24 PKT, verbatim:
"CRM screen ka demo, live calendar ke saath ... DEMO BANAO WEB SEARCH KERO DUNIYA KA SAB SE ADVANCE BANAO SQL LIKHO AUR JO MAINAY PACKAGE CARD KA BOLA HAI US KA BHI SQL MAIN ZIKAR KER KE JODO OLD SQL READ KERO."
"YEH AW SIGNUP-FLOW AUR CRM DEMO AUR COMOLETE GREEN HONE KE BAAD NEXT YEH HOGA" (3c.2 SA-7 comes after both).

Source of the layout: his 31 Dec 05:00 message, kept word for word in docs/claude/LANDING-CLOCK-TRAIN-LAW-31DEC.md (four zones, three engineering rules).

Order: demo first (his look), then Rust doors, then SQL E294 at the advanced level, then screens, then live look. Nothing of this is code yet.

## Lines

| Id | Line | Where it will live | State |
|---|---|---|---|
| CRS-1 | Zone 1 top: pipeline stages as the one 3D overview | demo, then MaxCrm screen | PLANNED |
| CRS-2 | Zone 2 centre: crisp 2D deal grid and Kanban, drag to the next stage, each move written to the chained company record | demo, salesx doors | PLANNED |
| CRS-3 | Zone 3 right dock A: live calendar and next meeting countdown, the client's own local time | demo, calendar doors | PLANNED |
| CRS-4 | Right dock B: account health from real facts (an answer waiting 48 hours turns amber), never a made-up score | demo, SQL E294 | PLANNED |
| CRS-5 | Right dock C: proof inspector (SHA-512 chain and both signatures checked by the browser kernel) | demo, kernel | PLANNED |
| CRS-6 | Zone 4 bottom: command bar Ctrl+K / Cmd+K for a new deal, invoice or mail | demo | PLANNED |
| CRS-7 | Rule: 3D for overview, 2D for execution | demo | PLANNED |
| CRS-8 | Rule: one shared 3D canvas for every 3D widget | demo | PLANNED |
| CRS-9 | Rule: Focus Mode button in the top bar folds the 3D away | demo | PLANNED |
| CRS-10 | Web search findings applied: record header with key facts and actions, attributes left, resizable sections, automation events folded in the timeline (Attio record page 2026); north-star numbers top-left, every tile opens its filtered list, "updated" time on every number, colour never alone (Lazarev) | demo | PLANNED |
| CRS-11 | SQL E294 joined to E290 (package table and card lines), E291 (sales engine), E292 (company tools): the CRM screen asks the package table which card line allows each zone; a package without the line sees the offer, never a lock sign | SQL E294 | PLANNED |
| CRS-12 | No mock data on the real screen; the demo carries sample data marked as a demo | demo, screens | PLANNED |
| CRS-13 | His 05:00 Zone 1 detail: major deals (50k and above) as glass nodes moving New, Qualified, Proposal, Negotiation, Won; hover shows the deal value and its audit trail; a Won deal merges with a gold light into the company total; a 2D / 3D switch top right makes the stage a slim header | demo | PLANNED |
| CRS-14 | His 05:00 Zone 2 detail: no heavy 3D in the grid; fast data grid and Kanban cards with a verified badge; drag with a light magnetic snap; the move writes its audit hash at once | demo, salesx doors | PLANNED |
| CRS-15 | His 05:00 Zone 3 detail: A live calendar with next-meeting countdown, the client's own time and light, one-click ANEXOChat join (Coming soon until P11); B small health orb per client, calm emerald when active, amber when an answer waits 48 hours; C proof inspector "checked by the browser kernel" with its time | demo | PLANNED |
| CRS-16 | His 05:00 Zone 4 detail: frosted floating command dock whose rim light follows Subah, Dopahar, Shaam, Raat | demo | PLANNED |
| CRS-17 | From the search: deal progress bar shows each stage with its day count (Pipedrive Aug 2026); a "time between" stage duration that can skip weekends (HubSpot Mar 2026) | demo, SQL E294 | PLANNED |
| CRS-18 | From the search: a Stalled deals view (no activity, days in stage) one click from the top (HubSpot Jun 2026, Pipeline CRM) | demo, SQL E294 | PLANNED |
| CRS-19 | From the search: a work queue of today's tasks, calls and meetings in one list (Zoho Workqueue, Salesforce Sales Workspace) | demo | PLANNED |
| CRS-20 | From the search: activities made by an automation are marked and folded (Pipedrive Aug 2026, Attio) | demo | PLANNED |
| CRS-21 | From the search: health score from a few real facts with fixed limits, four bands with a plain action each (healthy, stable, at risk, critical), the trend shown, never one number alone (Pylon, ZoomInfo) | SQL E294 | PLANNED |
| CRS-22 | From the search: command bar opens with recent items before typing, grouped results, the key shown beside each command, forgiving search, a key hint footer, same key closes it and focus returns (Superhuman, Retool, SaaSFrame, Chameleon) | demo | PLANNED |
| CRS-23 | From the search: one renderer with scissor regions, never several 3D canvases (three.js forum: browsers cap contexts near 16, each copies textures) | demo | PLANNED |
| CRS-24 | From the search: 5 to 7 tiles only, role views (rep, manager, owner), coverage of pipeline against target, top deals, overdue tasks (Zendesk, Nutshell, Breakcold) | demo | PLANNED |
| CRS-25 | Restore a deleted deal or changed field within 14 days (HubSpot Mar 2026), written to the chained record | SQL E294 | PLANNED |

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
