# Business Max dashboard top: checklist of the approved demo v2 (24 Dec 2026)

Side: AWAM. Phase P10, Business Max look (AW4). His word 24 Dec 2026 00:17 PKT: demo v2 approved, real code, only Business Max, real live data on the "Your day" line, SQL 900+ lines.
Approved demo, kept word for word: docs/claude/anexomail-command-center/admin-desk/demo/AWAM-MAX-DASHBOARD-TOP-DEMO-V2-APPROVED-PRESERVE-24DEC.html (sha1 92e32a8f45d3de71).
Every line below is found in code by the gate (TECH-LAW-GATE.json).

| Line | Demo v2 says | In code | Gate id |
| --- | --- | --- | --- |
| TOP-1 | The big word is the company's own name, never ANEXOMAIL | SQL maxday_title267; crestTitle in src/lib/max-day-pure.ts | BL-AWAM-AUTH-459, 460 |
| TOP-2 | No name: first part of the domain, then "Your company" | same two places, same order | BL-AWAM-AUTH-459, 460 |
| TOP-3 | Long names get smaller letters (11, 20, longer) and may wrap, never cut | crestSize; one more step above 40 letters | BL-AWAM-AUTH-461 |
| TOP-4 | Letters: Montserrat 600, wide spacing, ice gradient, soft glow | Crest in MaxDashTop.tsx (same values) | BL-AWAM-AUTH-462 |
| TOP-5 | Under it a fine line, BUSINESS MAX in spaced capitals, the domain between two A-logo lines | Crest in MaxDashTop.tsx | BL-AWAM-AUTH-462 |
| TOP-6 | No domain: "Domain not connected yet" | domainWords | BL-AWAM-AUTH-461 |
| TOP-7 | Greeting and the approved clock unchanged, clock on the right, under the text on a phone | Greeting.tsx passes MaxDashClock; the clock file is not touched | BL-AWAM-AUTH-463 |
| TOP-8 | "Your day" line: 6 AM to 12 AM, a label every 3 hours, dashed work band 9 to 6, amber NOW | DayLine; hours are data (maxday_rules267) | BL-AWAM-AUTH-464, 465 |
| TOP-9 | Real marks (his added word): meetings as bars, mail waiting as amber dots, work due as green marks | SQL maxday_state267, Rust dashboard.max.day, DayLine | BL-AWAM-AUTH-466, 467, 468 |
| TOP-10 | Empty day: the clean honest line stays, with one plain sentence | daySentence; nothing is made up | BL-AWAM-AUTH-461 |
| TOP-11 | Three chips with counts: Meetings, Mail waiting, Work due | Chip (links to Calendar, Inbox, Work) | BL-AWAM-AUTH-464 |
| TOP-12 | Four cards: Unread, Assigned to me, Meetings today, Work due | WidgetGrid on Max only; other packages keep Waiting and Sent today | BL-AWAM-AUTH-469 |
| TOP-13 | Only Business Max | SQL gate asks E263's Max rule; Rust door; screen mounted only in the Max branch | BL-AWAM-AUTH-470, 463 |
| TOP-14 | The answer is signed and checked in the browser before a number shows | dashboard. is a signed area; rpc only, no older road | BL-AWAM-AUTH-471 |
| TOP-15 | Rules are data with one door and a ledger line; walls and DDL guard | maxday_rule_set267, maxday_ddl267 | BL-AWAM-AUTH-465, 472 |
| TOP-16 | The engine carries the door and the installer installs it | maxday_core.rs, rust-engine-install.sh | BL-AWAM-AUTH-467, 473 |

Differences from the demo, on purpose: the NOW label and marks share the line, so meetings sit at 20 px, mail at 31 px, work at 43 px (the demo line was empty); the line is 72 px high instead of 66;
one more letter size for names above 40 letters; Urdu and Arabic names are not spaced apart; the empty sentence is in English like the rest of the product.
